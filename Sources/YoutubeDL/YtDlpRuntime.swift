import CryptoKit
import Darwin
import Foundation

public struct YoutubeDLRuntimeConfiguration {
  public enum UpdatePolicy {
    case automatic(checkInterval: TimeInterval)
    case disabled
  }

  public var updatePolicy: UpdatePolicy
  public var releaseAPIURL: URL
  public var requestTimeout: TimeInterval
  public var maximumDownloadSize: Int

  public init(
    updatePolicy: UpdatePolicy = .automatic(checkInterval: 24 * 60 * 60),
    releaseAPIURL: URL = URL(
      string: "https://api.github.com/repos/yt-dlp/yt-dlp/releases/latest"
    )!,
    requestTimeout: TimeInterval = 15,
    maximumDownloadSize: Int = 32 * 1024 * 1024
  ) {
    self.updatePolicy = updatePolicy
    self.releaseAPIURL = releaseAPIURL
    self.requestTimeout = requestTimeout
    self.maximumDownloadSize = maximumDownloadSize
  }
}

public enum YoutubeDLRuntimeError: LocalizedError {
  case bootstrapMissing
  case invalidBootstrap
  case invalidResponse(URL, Int?)
  case invalidReleaseMetadata
  case invalidChecksumManifest
  case checksumMismatch(expected: String, actual: String)
  case invalidModule
  case fileOperationFailed(String)

  public var errorDescription: String? {
    switch self {
    case .bootstrapMissing:
      return "The bundled yt-dlp bootstrap is missing."
    case .invalidBootstrap:
      return "The bundled yt-dlp bootstrap failed its SHA-256 check."
    case .invalidResponse(let url, let status):
      return
        "Invalid HTTP response from \(url.absoluteString) (status: \(status.map(String.init) ?? "none"))."
    case .invalidReleaseMetadata:
      return "The yt-dlp release metadata is incomplete."
    case .invalidChecksumManifest:
      return "The yt-dlp SHA2-256SUMS file does not contain a checksum for yt-dlp."
    case .checksumMismatch(let expected, let actual):
      return "The yt-dlp SHA-256 checksum does not match (expected \(expected), got \(actual))."
    case .invalidModule:
      return "The downloaded file is not a valid standalone yt-dlp module."
    case .fileOperationFailed(let message):
      return "Unable to install yt-dlp atomically: \(message)"
    }
  }
}

struct YtDlpRuntimeSnapshot {
  let url: URL
  let version: String
  let sha256: String
}

private struct BootstrapManifest: Codable {
  let version: String
  let sha256: String
}

private struct RuntimeMetadata: Codable {
  var activeVersion: String?
  var activeSHA256: String?
  var previousVersion: String?
  var previousSHA256: String?
  var pendingVersion: String?
  var pendingSHA256: String?
  var lastSuccessfulUpdateCheck: Date?
}

private struct GitHubRelease: Decodable {
  struct Asset: Decodable {
    let name: String
    let browserDownloadURL: URL
    let size: Int
    let digest: String?

    enum CodingKeys: String, CodingKey {
      case name
      case browserDownloadURL = "browser_download_url"
      case size
      case digest
    }
  }

  let tagName: String
  let assets: [Asset]

  enum CodingKeys: String, CodingKey {
    case tagName = "tag_name"
    case assets
  }
}

actor YtDlpRuntimeStore {
  static let shared = YtDlpRuntimeStore()

  private let fileManager = FileManager.default
  private var attemptedUpdateURLs: Set<URL> = []
  private var preparedModuleURLs: Set<URL> = []

  func prepare(
    activeURL: URL,
    configuration: YoutubeDLRuntimeConfiguration,
    allowsAutomaticUpdate: Bool
  ) async throws -> YtDlpRuntimeSnapshot {
    if !preparedModuleURLs.contains(activeURL) {
      try activatePendingModuleIfAvailable(at: activeURL)
    }
    let snapshot = try ensureActiveModule(at: activeURL)
    preparedModuleURLs.insert(activeURL)

    guard allowsAutomaticUpdate,
      shouldCheckForUpdate(activeURL: activeURL, configuration: configuration),
      !attemptedUpdateURLs.contains(activeURL)
    else {
      return snapshot
    }

    attemptedUpdateURLs.insert(activeURL)
    Task { [weak self] in
      do {
        try await self?.stageLatestRelease(
          activeURL: activeURL,
          configuration: configuration
        )
      } catch {
        // Updating is best-effort. A network, API, or checksum failure must never
        // make a previously usable bundled/installed yt-dlp unavailable.
      }
    }
    return snapshot
  }

  func latestVersion(configuration: YoutubeDLRuntimeConfiguration) async throws -> String {
    try await fetchRelease(configuration: configuration).tagName.removingLeadingV
  }

  func installCustomModule(
    from url: URL,
    activeURL: URL,
    configuration: YoutubeDLRuntimeConfiguration
  ) async throws -> YtDlpRuntimeSnapshot {
    let data = try await fetchData(
      from: url,
      timeout: configuration.requestTimeout,
      maximumSize: configuration.maximumDownloadSize
    )
    guard Self.isPlausibleModule(data) else {
      throw YoutubeDLRuntimeError.invalidModule
    }
    let digest = Self.sha256(data)
    var metadata = readMetadata(for: activeURL)
    let version = "custom-\(digest.prefix(12))"
    if preparedModuleURLs.contains(activeURL) {
      try stage(data, at: activeURL)
      metadata.pendingVersion = version
      metadata.pendingSHA256 = digest
      try writeMetadata(metadata, for: activeURL)
      return .init(url: Self.pendingURL(for: activeURL), version: version, sha256: digest)
    }
    try install(
      data,
      at: activeURL,
      version: version,
      sha256: digest,
      previousMetadata: metadata,
      preserveActiveAsPrevious: true
    )
    return .init(url: activeURL, version: version, sha256: digest)
  }

  func rollback(activeURL: URL) throws -> YtDlpRuntimeSnapshot {
    let metadata = readMetadata(for: activeURL)
    let previousURL = Self.previousURL(for: activeURL)

    if let data = try? Data(contentsOf: previousURL), Self.isPlausibleModule(data) {
      let digest = Self.sha256(data)
      let version = metadata.previousVersion ?? "rollback-\(digest.prefix(12))"
      try install(
        data,
        at: activeURL,
        version: version,
        sha256: digest,
        previousMetadata: .init(),
        preserveActiveAsPrevious: false
      )
      return .init(url: activeURL, version: version, sha256: digest)
    }

    let bootstrap = try loadBootstrap()
    try install(
      bootstrap.data,
      at: activeURL,
      version: bootstrap.manifest.version,
      sha256: bootstrap.manifest.sha256,
      previousMetadata: .init(),
      preserveActiveAsPrevious: false
    )
    return .init(
      url: activeURL,
      version: bootstrap.manifest.version,
      sha256: bootstrap.manifest.sha256
    )
  }

  private func stageLatestRelease(
    activeURL: URL,
    configuration: YoutubeDLRuntimeConfiguration
  ) async throws {
    let release = try await fetchRelease(configuration: configuration)
    let version = release.tagName.removingLeadingV
    guard let moduleAsset = release.assets.first(where: { $0.name == "yt-dlp" }),
      let checksumsAsset = release.assets.first(where: { $0.name == "SHA2-256SUMS" }),
      moduleAsset.size > 0,
      moduleAsset.size <= configuration.maximumDownloadSize
    else {
      throw YoutubeDLRuntimeError.invalidReleaseMetadata
    }

    var metadata = readMetadata(for: activeURL)
    if metadata.activeVersion == version,
      metadata.activeSHA256 != nil,
      isPlausibleModule(at: activeURL)
    {
      metadata.lastSuccessfulUpdateCheck = Date()
      try writeMetadata(metadata, for: activeURL)
      return
    }

    async let moduleDataTask = fetchData(
      from: moduleAsset.browserDownloadURL,
      timeout: configuration.requestTimeout,
      maximumSize: configuration.maximumDownloadSize
    )
    async let checksumsDataTask = fetchData(
      from: checksumsAsset.browserDownloadURL,
      timeout: configuration.requestTimeout,
      maximumSize: 128 * 1024
    )
    let (moduleData, checksumsData) = try await (moduleDataTask, checksumsDataTask)

    guard moduleData.count == moduleAsset.size, Self.isPlausibleModule(moduleData) else {
      throw YoutubeDLRuntimeError.invalidModule
    }
    guard
      let assetDigest = moduleAsset.digest?.lowercased().removingSHA256Prefix,
      let checksumsAssetDigest = checksumsAsset.digest?.lowercased().removingSHA256Prefix
    else {
      throw YoutubeDLRuntimeError.invalidReleaseMetadata
    }
    let actualChecksumsDigest = Self.sha256(checksumsData)
    guard checksumsAssetDigest == actualChecksumsDigest else {
      throw YoutubeDLRuntimeError.checksumMismatch(
        expected: checksumsAssetDigest,
        actual: actualChecksumsDigest
      )
    }
    guard let checksumText = String(data: checksumsData, encoding: .utf8),
      let expectedDigest = Self.ytDlpDigest(from: checksumText)
    else {
      throw YoutubeDLRuntimeError.invalidChecksumManifest
    }

    let actualDigest = Self.sha256(moduleData)
    guard actualDigest == expectedDigest else {
      throw YoutubeDLRuntimeError.checksumMismatch(
        expected: expectedDigest,
        actual: actualDigest
      )
    }
    if assetDigest != actualDigest {
      throw YoutubeDLRuntimeError.checksumMismatch(
        expected: assetDigest,
        actual: actualDigest
      )
    }

    try stage(moduleData, at: activeURL)
    metadata.pendingVersion = version
    metadata.pendingSHA256 = actualDigest
    metadata.lastSuccessfulUpdateCheck = Date()
    try writeMetadata(metadata, for: activeURL)
  }

  private func activatePendingModuleIfAvailable(at activeURL: URL) throws {
    var metadata = readMetadata(for: activeURL)
    let pendingURL = Self.pendingURL(for: activeURL)
    guard let pendingVersion = metadata.pendingVersion,
      let pendingSHA256 = metadata.pendingSHA256,
      let data = try? Data(contentsOf: pendingURL, options: .mappedIfSafe),
      Self.isPlausibleModule(data),
      Self.sha256(data) == pendingSHA256
    else {
      try? fileManager.removeItem(at: pendingURL)
      if metadata.pendingVersion != nil || metadata.pendingSHA256 != nil {
        metadata.pendingVersion = nil
        metadata.pendingSHA256 = nil
        try writeMetadata(metadata, for: activeURL)
      }
      return
    }

    try install(
      data,
      at: activeURL,
      version: pendingVersion,
      sha256: pendingSHA256,
      previousMetadata: metadata,
      preserveActiveAsPrevious: true
    )
    try? fileManager.removeItem(at: pendingURL)
  }

  private func stage(_ data: Data, at activeURL: URL) throws {
    let directory = activeURL.deletingLastPathComponent()
    try fileManager.createDirectory(
      at: directory,
      withIntermediateDirectories: true,
      attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
    )
    let stagingURL = directory.appendingPathComponent(".\(UUID().uuidString).pending")
    defer { try? fileManager.removeItem(at: stagingURL) }
    try data.write(to: stagingURL)
    guard isPlausibleModule(at: stagingURL) else {
      throw YoutubeDLRuntimeError.invalidModule
    }
    try atomicRename(from: stagingURL, to: Self.pendingURL(for: activeURL))
  }

  private func fetchRelease(
    configuration: YoutubeDLRuntimeConfiguration
  ) async throws -> GitHubRelease {
    var request = URLRequest(url: configuration.releaseAPIURL)
    request.timeoutInterval = configuration.requestTimeout
    request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    request.setValue("YoutubeDL-iOS/2", forHTTPHeaderField: "User-Agent")
    let data = try await fetchData(
      request: request,
      maximumSize: 2 * 1024 * 1024
    )
    return try JSONDecoder().decode(GitHubRelease.self, from: data)
  }

  private func fetchData(
    from url: URL,
    timeout: TimeInterval,
    maximumSize: Int
  ) async throws -> Data {
    var request = URLRequest(url: url)
    request.timeoutInterval = timeout
    request.setValue("YoutubeDL-iOS/2", forHTTPHeaderField: "User-Agent")
    return try await fetchData(request: request, maximumSize: maximumSize)
  }

  private func fetchData(request: URLRequest, maximumSize: Int) async throws -> Data {
    let (data, response) = try await URLSession.shared.compatibilityData(for: request)
    let statusCode = (response as? HTTPURLResponse)?.statusCode
    guard let statusCode,
      (200..<300).contains(statusCode),
      data.count <= maximumSize
    else {
      throw YoutubeDLRuntimeError.invalidResponse(
        request.url!,
        statusCode
      )
    }
    return data
  }

  private func shouldCheckForUpdate(
    activeURL: URL,
    configuration: YoutubeDLRuntimeConfiguration
  ) -> Bool {
    guard case .automatic(let interval) = configuration.updatePolicy else {
      return false
    }
    guard let lastCheck = readMetadata(for: activeURL).lastSuccessfulUpdateCheck else {
      return true
    }
    return Date().timeIntervalSince(lastCheck) >= max(0, interval)
  }

  private func ensureActiveModule(at activeURL: URL) throws -> YtDlpRuntimeSnapshot {
    let metadata = readMetadata(for: activeURL)
    if isPlausibleModule(at: activeURL) {
      let digest: String
      if let activeDigest = metadata.activeSHA256 {
        digest = activeDigest
      } else {
        digest = try Self.sha256(contentsOf: activeURL)
      }
      return .init(
        url: activeURL,
        version: metadata.activeVersion ?? "installed-\(digest.prefix(12))",
        sha256: digest
      )
    }

    let bootstrap = try loadBootstrap()
    try install(
      bootstrap.data,
      at: activeURL,
      version: bootstrap.manifest.version,
      sha256: bootstrap.manifest.sha256,
      previousMetadata: .init(),
      preserveActiveAsPrevious: false
    )
    return .init(
      url: activeURL,
      version: bootstrap.manifest.version,
      sha256: bootstrap.manifest.sha256
    )
  }

  private func loadBootstrap() throws -> (data: Data, manifest: BootstrapManifest) {
    guard
      let moduleURL = Bundle.module.url(
        forResource: "yt-dlp",
        withExtension: nil,
        subdirectory: "bootstrap"
      ),
      let manifestURL = Bundle.module.url(
        forResource: "manifest",
        withExtension: "json",
        subdirectory: "bootstrap"
      )
    else {
      throw YoutubeDLRuntimeError.bootstrapMissing
    }

    let data = try Data(contentsOf: moduleURL)
    let manifest = try JSONDecoder().decode(
      BootstrapManifest.self,
      from: Data(contentsOf: manifestURL)
    )
    guard Self.isPlausibleModule(data), Self.sha256(data) == manifest.sha256.lowercased() else {
      throw YoutubeDLRuntimeError.invalidBootstrap
    }
    return (data, manifest)
  }

  private func install(
    _ data: Data,
    at activeURL: URL,
    version: String,
    sha256: String,
    previousMetadata: RuntimeMetadata,
    preserveActiveAsPrevious: Bool
  ) throws {
    let directory = activeURL.deletingLastPathComponent()
    try fileManager.createDirectory(
      at: directory,
      withIntermediateDirectories: true,
      attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]
    )

    if preserveActiveAsPrevious, isPlausibleModule(at: activeURL) {
      let previousURL = Self.previousURL(for: activeURL)
      let previousStagingURL = directory.appendingPathComponent(".\(UUID().uuidString).previous")
      defer { try? fileManager.removeItem(at: previousStagingURL) }
      try fileManager.copyItem(at: activeURL, to: previousStagingURL)
      try atomicRename(from: previousStagingURL, to: previousURL)
    }

    let stagingURL = directory.appendingPathComponent(".\(UUID().uuidString).yt-dlp")
    defer { try? fileManager.removeItem(at: stagingURL) }
    try data.write(to: stagingURL)
    guard isPlausibleModule(at: stagingURL) else {
      throw YoutubeDLRuntimeError.invalidModule
    }
    try atomicRename(from: stagingURL, to: activeURL)

    var metadata = RuntimeMetadata()
    metadata.activeVersion = version
    metadata.activeSHA256 = sha256
    if preserveActiveAsPrevious {
      metadata.previousVersion = previousMetadata.activeVersion
      metadata.previousSHA256 = previousMetadata.activeSHA256
    }
    metadata.pendingVersion = nil
    metadata.pendingSHA256 = nil
    metadata.lastSuccessfulUpdateCheck = previousMetadata.lastSuccessfulUpdateCheck
    try writeMetadata(metadata, for: activeURL)
  }

  private func atomicRename(from source: URL, to destination: URL) throws {
    let result = source.path.withCString { sourcePath in
      destination.path.withCString { destinationPath in
        Darwin.rename(sourcePath, destinationPath)
      }
    }
    guard result == 0 else {
      throw YoutubeDLRuntimeError.fileOperationFailed(String(cString: strerror(errno)))
    }
  }

  private func readMetadata(for activeURL: URL) -> RuntimeMetadata {
    guard let data = try? Data(contentsOf: Self.metadataURL(for: activeURL)) else {
      return RuntimeMetadata()
    }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return (try? decoder.decode(RuntimeMetadata.self, from: data)) ?? RuntimeMetadata()
  }

  private func writeMetadata(_ metadata: RuntimeMetadata, for activeURL: URL) throws {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(metadata)
    try data.write(to: Self.metadataURL(for: activeURL), options: .atomic)
  }

  private func isPlausibleModule(at url: URL) -> Bool {
    guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
      return false
    }
    return Self.isPlausibleModule(data)
  }

  private static func isPlausibleModule(_ data: Data) -> Bool {
    guard (512 * 1024...32 * 1024 * 1024).contains(data.count) else {
      return false
    }
    let prefix = data.prefix(64)
    let zipHeader = Data([0x50, 0x4b, 0x03, 0x04])
    let endOfCentralDirectory = Data([0x50, 0x4b, 0x05, 0x06])
    return prefix.range(of: zipHeader) != nil
      && data.suffix(65_557).range(of: endOfCentralDirectory) != nil
  }

  static func ytDlpDigest(from checksums: String) -> String? {
    for line in checksums.split(whereSeparator: \.isNewline) {
      let fields = line.split(whereSeparator: \.isWhitespace)
      guard fields.count >= 2 else { continue }
      let filename = fields.last!.trimmingCharacters(in: CharacterSet(charactersIn: "*"))
      if filename == "yt-dlp" {
        let digest = String(fields[0]).lowercased()
        return digest.count == 64 ? digest : nil
      }
    }
    return nil
  }

  static func sha256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
  }

  static func sha256(contentsOf url: URL) throws -> String {
    sha256(try Data(contentsOf: url, options: .mappedIfSafe))
  }

  private static func previousURL(for activeURL: URL) -> URL {
    activeURL.appendingPathExtension("previous")
  }

  private static func metadataURL(for activeURL: URL) -> URL {
    activeURL.appendingPathExtension("metadata.json")
  }

  private static func pendingURL(for activeURL: URL) -> URL {
    activeURL.appendingPathExtension("pending")
  }
}

extension URLSession {
  fileprivate func compatibilityData(for request: URLRequest) async throws -> (Data, URLResponse) {
    try await withCheckedThrowingContinuation { continuation in
      dataTask(with: request) { data, response, error in
        if let error {
          continuation.resume(throwing: error)
        } else if let data, let response {
          continuation.resume(returning: (data, response))
        } else {
          continuation.resume(throwing: URLError(.unknown))
        }
      }.resume()
    }
  }
}

extension String {
  fileprivate var removingLeadingV: String {
    hasPrefix("v") ? String(dropFirst()) : self
  }

  fileprivate var removingSHA256Prefix: String {
    hasPrefix("sha256:") ? String(dropFirst("sha256:".count)) : self
  }
}
