import Foundation
import PythonKit
import PythonSupport

private struct LossyKeyedDecodingContainer<Key: CodingKey> {
  let base: KeyedDecodingContainer<Key>

  func decodeIfPresent<T: Decodable>(
    _ type: T.Type,
    forKey key: Key
  ) throws -> T? {
    try? base.decodeIfPresent(type, forKey: key)
  }
}

public struct Info: Codable {
  public var id: String
  public var title: String
  public var formats: [Format]
  public var description: String?
  public var upload_date: String?
  public var uploader: String?
  public var uploader_id: String?
  public var uploader_url: String?
  public var channel_id: String?
  public var channel_url: String?
  public var duration: TimeInterval?
  public var view_count: Int?
  public var average_rating: Double?
  public var age_limit: Int?
  public var webpage_url: String?
  public var categories: [String]?
  public var tags: [String]?
  public var playable_in_embed: Bool?
  public var is_live: Bool?
  public var was_live: Bool?
  public var live_status: String?
  public var release_timestamp: Int?

  public struct Chapter: Codable {
    public var title: String?
    public var start_time: TimeInterval?
    public var end_time: TimeInterval?
  }

  public var chapters: [Chapter]?
  public var like_count: Int?
  public var channel: String?
  public var availability: String?
  public var __post_extractor: String?
  public var original_url: String?
  public var webpage_url_basename: String
  public var extractor: String?
  public var extractor_key: String?
  public var playlist: [String]?
  public var playlist_index: Int?
  public var thumbnail: String?
  public var display_id: String?
  public var fulltitle: String?
  public var duration_string: String?
  public var requested_subtitles: [String]?
  public var __has_drm: Bool?
  public var language: String?
  public var media_type: String?
  public var subtitles: [String: [Ext]]
  public var url: String?

  public init(from decoder: Decoder) throws {
    let values = LossyKeyedDecodingContainer(
      base: try decoder.container(keyedBy: CodingKeys.self)
    )
    id = try values.decodeIfPresent(String.self, forKey: .id) ?? ""
    title = try values.decodeIfPresent(String.self, forKey: .title) ?? ""
    formats = try values.decodeIfPresent([Format].self, forKey: .formats) ?? []
    description = try values.decodeIfPresent(String.self, forKey: .description)
    upload_date = try values.decodeIfPresent(String.self, forKey: .upload_date)
    uploader = try values.decodeIfPresent(String.self, forKey: .uploader)
    uploader_id = try values.decodeIfPresent(String.self, forKey: .uploader_id)
    uploader_url = try values.decodeIfPresent(String.self, forKey: .uploader_url)
    channel_id = try values.decodeIfPresent(String.self, forKey: .channel_id)
    channel_url = try values.decodeIfPresent(String.self, forKey: .channel_url)
    duration = try values.decodeIfPresent(TimeInterval.self, forKey: .duration)
    view_count = try values.decodeIfPresent(Int.self, forKey: .view_count)
    average_rating = try values.decodeIfPresent(Double.self, forKey: .average_rating)
    age_limit = try values.decodeIfPresent(Int.self, forKey: .age_limit)
    webpage_url = try values.decodeIfPresent(String.self, forKey: .webpage_url)
    categories = try values.decodeIfPresent([String].self, forKey: .categories)
    tags = try values.decodeIfPresent([String].self, forKey: .tags)
    playable_in_embed = try values.decodeIfPresent(Bool.self, forKey: .playable_in_embed)
    is_live = try values.decodeIfPresent(Bool.self, forKey: .is_live)
    was_live = try values.decodeIfPresent(Bool.self, forKey: .was_live)
    live_status = try values.decodeIfPresent(String.self, forKey: .live_status)
    release_timestamp = try values.decodeIfPresent(Int.self, forKey: .release_timestamp)
    chapters = try values.decodeIfPresent([Chapter].self, forKey: .chapters)
    like_count = try values.decodeIfPresent(Int.self, forKey: .like_count)
    channel = try values.decodeIfPresent(String.self, forKey: .channel)
    availability = try values.decodeIfPresent(String.self, forKey: .availability)
    __post_extractor = try values.decodeIfPresent(String.self, forKey: .__post_extractor)
    original_url = try values.decodeIfPresent(String.self, forKey: .original_url)
    webpage_url_basename =
      try values.decodeIfPresent(
        String.self,
        forKey: .webpage_url_basename
      ) ?? ""
    extractor = try values.decodeIfPresent(String.self, forKey: .extractor)
    extractor_key = try values.decodeIfPresent(String.self, forKey: .extractor_key)
    playlist = try values.decodeIfPresent([String].self, forKey: .playlist)
    playlist_index = try values.decodeIfPresent(Int.self, forKey: .playlist_index)
    thumbnail = try values.decodeIfPresent(String.self, forKey: .thumbnail)
    display_id = try values.decodeIfPresent(String.self, forKey: .display_id)
    fulltitle = try values.decodeIfPresent(String.self, forKey: .fulltitle)
    duration_string = try values.decodeIfPresent(String.self, forKey: .duration_string)
    requested_subtitles = try values.decodeIfPresent([String].self, forKey: .requested_subtitles)
    __has_drm = try values.decodeIfPresent(Bool.self, forKey: .__has_drm)
    language = try values.decodeIfPresent(String.self, forKey: .language)
    media_type = try values.decodeIfPresent(String.self, forKey: .media_type)
    subtitles = try values.decodeIfPresent([String: [Ext]].self, forKey: .subtitles) ?? [:]
    url = try values.decodeIfPresent(String.self, forKey: .url)
  }
}

extension Info {
  public var safeTitle: String {
    String(
      title[
        ..<(title.index(title.startIndex, offsetBy: 40, limitedBy: title.endIndex)
          ?? title.endIndex)]
    ).replacingOccurrences(of: "/", with: "_")
  }
}

public struct Format: Codable {
  public var asr: Int?
  public var filesize: Int?
  public var format_id: String
  public var format_note: String?
  public var fps: Double?
  public var height: Int?
  public var quality: Double?
  public var tbr: Double?
  public var url: String
  public var width: Int?
  public var language: String?
  public var language_preference: Int?
  public var ext: String
  public var vcodec: String?
  public var acodec: String?
  public var dynamic_range: String?
  public var abr: Double?
  public var vbr: Double?

  public struct DownloaderOptions: Codable {
    public var http_chunk_size: Int

    public init(from decoder: Decoder) throws {
      let values = LossyKeyedDecodingContainer(
        base: try decoder.container(keyedBy: CodingKeys.self)
      )
      http_chunk_size = try values.decodeIfPresent(Int.self, forKey: .http_chunk_size) ?? 0
    }
  }

  public var downloader_options: DownloaderOptions?
  public var container: String?
  public var `protocol`: String
  public var audio_ext: String
  public var video_ext: String
  public var format: String
  public var resolution: String?
  public var http_headers: [String: String]

  public init(from decoder: Decoder) throws {
    let values = LossyKeyedDecodingContainer(
      base: try decoder.container(keyedBy: CodingKeys.self)
    )
    asr = try values.decodeIfPresent(Int.self, forKey: .asr)
    filesize = try values.decodeIfPresent(Int.self, forKey: .filesize)
    format_id = try values.decodeIfPresent(String.self, forKey: .format_id) ?? ""
    format_note = try values.decodeIfPresent(String.self, forKey: .format_note)
    fps = try values.decodeIfPresent(Double.self, forKey: .fps)
    height = try values.decodeIfPresent(Int.self, forKey: .height)
    quality = try values.decodeIfPresent(Double.self, forKey: .quality)
    tbr = try values.decodeIfPresent(Double.self, forKey: .tbr)
    url = try values.decodeIfPresent(String.self, forKey: .url) ?? ""
    width = try values.decodeIfPresent(Int.self, forKey: .width)
    language = try values.decodeIfPresent(String.self, forKey: .language)
    language_preference = try values.decodeIfPresent(Int.self, forKey: .language_preference)
    ext = try values.decodeIfPresent(String.self, forKey: .ext) ?? ""
    vcodec = try values.decodeIfPresent(String.self, forKey: .vcodec)
    acodec = try values.decodeIfPresent(String.self, forKey: .acodec)
    dynamic_range = try values.decodeIfPresent(String.self, forKey: .dynamic_range)
    abr = try values.decodeIfPresent(Double.self, forKey: .abr)
    vbr = try values.decodeIfPresent(Double.self, forKey: .vbr)
    downloader_options = try values.decodeIfPresent(
      DownloaderOptions.self,
      forKey: .downloader_options
    )
    container = try values.decodeIfPresent(String.self, forKey: .container)
    `protocol` = try values.decodeIfPresent(String.self, forKey: .protocol) ?? ""
    audio_ext = try values.decodeIfPresent(String.self, forKey: .audio_ext) ?? ""
    video_ext = try values.decodeIfPresent(String.self, forKey: .video_ext) ?? ""
    format = try values.decodeIfPresent(String.self, forKey: .format) ?? ""
    resolution = try values.decodeIfPresent(String.self, forKey: .resolution)
    http_headers = try values.decodeIfPresent([String: String].self, forKey: .http_headers) ?? [:]
  }
}

extension Format {
  public var urlRequest: URLRequest? {
    guard let url = URL(string: url) else { return nil }
    var request = URLRequest(url: url)
    for (field, value) in http_headers {
      request.addValue(value, forHTTPHeaderField: field)
    }
    return request
  }

  public var isAudioOnly: Bool { vcodec == "none" }
  public var isVideoOnly: Bool { acodec == "none" }
}

public struct Ext: Codable {
  public var ext: String?
  public var url: String?
  public var name: String?
}

private func makeDefaultOptions() -> PythonObject {
  [
    "format": "bestvideo,bestaudio[ext=m4a]/best",
    "verbose": false,
  ]
}

@available(*, deprecated, message: "Configure options through YoutubeDL.init.")
public var defaultOptions: PythonObject {
  makeDefaultOptions()
}

public enum YoutubeDLError: LocalizedError {
  case noPythonModule
  case canceled
  case applicationSupportUnavailable
  case pythonException(String)

  public var errorDescription: String? {
    switch self {
    case .noPythonModule:
      return "No usable yt-dlp Python module is available."
    case .canceled:
      return "The yt-dlp operation was canceled."
    case .applicationSupportUnavailable:
      return "The application support directory is unavailable."
    case .pythonException(let message):
      return message
    }
  }
}

private struct PythonModuleImportFailure: Error {
  let message: String
}

private actor PythonExecutionGate {
  static let shared = PythonExecutionGate()

  func run<Result>(_ operation: () throws -> Result) throws -> Result {
    try PythonSupport.withGIL {
      do {
        return try operation()
      } catch let error as PythonModuleImportFailure {
        throw error
      } catch let error as YoutubeDLError {
        throw error
      } catch {
        throw YoutubeDLError.pythonException(String(describing: error))
      }
    }
  }
}

open class YoutubeDL: NSObject {
  public typealias PythonConfigurator = (PythonObject) throws -> Void

  public static let latestDownloadURL = URL(
    string: "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp"
  )!

  @available(*, deprecated, message: "Mirrors are no longer used; official releases are verified.")
  public static let latestDownloadMirrorURL = latestDownloadURL

  public static var runtimeConfiguration = YoutubeDLRuntimeConfiguration()

  private static var legacyPythonModuleConfigurator: PythonConfigurator?

  /// Runs immediately after `yt_dlp` imports and before a `YoutubeDL` Python
  /// object is created. Apps can install a supported JS runtime provider here.
  @available(*, deprecated, message: "Pass pythonModuleConfigurator to YoutubeDL.init instead.")
  public static var pythonModuleConfigurator: PythonConfigurator? {
    get { legacyPythonModuleConfigurator }
    set { legacyPythonModuleConfigurator = newValue }
  }

  public static var pythonModuleURL: URL = {
    let fileManager = FileManager.default
    let baseURL =
      fileManager.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
      ).first ?? fileManager.temporaryDirectory
    let directory = baseURL.appendingPathComponent(
      "io.github.six168.ytdlp-ios",
      isDirectory: true
    )
    try? fileManager.createDirectory(
      at: directory,
      withIntermediateDirectories: true,
      attributes: nil
    )
    return directory.appendingPathComponent("yt_dlp")
  }()

  public private(set) var version: String?
  private let moduleConfigurator: PythonConfigurator?
  private let optionsConfigurator: PythonConfigurator?

  public override convenience init() {
    self.init(
      pythonModuleConfigurator: nil,
      pythonOptionsConfigurator: nil
    )
  }

  public init(
    pythonModuleConfigurator: PythonConfigurator?,
    pythonOptionsConfigurator: PythonConfigurator? = nil
  ) {
    moduleConfigurator = pythonModuleConfigurator
    optionsConfigurator = pythonOptionsConfigurator
    super.init()
  }

  func withPythonModule<Result>(
    downloadPythonModule: Bool = true,
    operation: @escaping (PythonObject) throws -> Result
  ) async throws -> Result {
    try PythonSupport.initialize()

    let snapshot = try await YtDlpRuntimeStore.shared.prepare(
      activeURL: Self.pythonModuleURL,
      configuration: Self.runtimeConfiguration,
      allowsAutomaticUpdate: downloadPythonModule
    )

    do {
      return try await PythonExecutionGate.shared.run {
        try self.performPythonOperation(
          from: snapshot,
          operation: operation
        )
      }
    } catch is PythonModuleImportFailure {
      let rollback = try await YtDlpRuntimeStore.shared.rollback(
        activeURL: Self.pythonModuleURL
      )
      do {
        return try await PythonExecutionGate.shared.run {
          try self.evictYtDlpModules()
          return try self.performPythonOperation(
            from: rollback,
            operation: operation
          )
        }
      } catch let error as PythonModuleImportFailure {
        throw YoutubeDLError.pythonException(error.message)
      }
    }
  }

  private func performPythonOperation<Result>(
    from snapshot: YtDlpRuntimeSnapshot,
    operation: (PythonObject) throws -> Result
  ) throws -> Result {
    let module: PythonObject
    do {
      module = try importPythonModule(from: snapshot)
    } catch {
      throw PythonModuleImportFailure(message: String(describing: error))
    }
    try (moduleConfigurator ?? Self.legacyPythonModuleConfigurator)?(module)
    return try operation(module)
  }

  private func importPythonModule(
    from snapshot: YtDlpRuntimeSnapshot
  ) throws -> PythonObject {
    let sys = try Python.attemptImport("sys")
    let paths: [String] = Array(sys.path) ?? []
    if !paths.contains(snapshot.url.path) {
      sys.path.insert(0, snapshot.url.path)
    }
    let importlib = try Python.attemptImport("importlib")
    importlib.invalidate_caches()

    let module = try Python.attemptImport("yt_dlp")
    version = String(module.version.__version__) ?? snapshot.version
    return module
  }

  private func evictYtDlpModules() throws {
    let sys = try Python.attemptImport("sys")
    let keys: [String] = Array(sys.modules.keys()) ?? []
    for key in keys where key == "yt_dlp" || key.hasPrefix("yt_dlp.") {
      _ = sys.modules.pop(key, Python.builtins["None"])
    }
    let paths: [String] = Array(sys.path) ?? []
    for (index, path) in paths.enumerated().reversed() where path == Self.pythonModuleURL.path {
      sys.path.pop(index)
    }
  }

  public static func fetchLatestVersion() async throws -> String {
    try await YtDlpRuntimeStore.shared.latestVersion(configuration: runtimeConfiguration)
  }

  open func getInfo(url: URL) async throws -> Info {
    try await withPythonModule { pythonModule in
      let resolvedOptions = makeDefaultOptions()
      try self.optionsConfigurator?(resolvedOptions)
      let object = pythonModule.YoutubeDL(resolvedOptions)
      let info = try object.extract_info.throwing.dynamicallyCall(
        withKeywordArguments: [
          "": url.absoluteString,
          "download": false,
          "process": true,
        ]
      )
      return try PythonDecoder().decode(Info.self, from: info)
    }
  }

  public static func downloadPythonModule(
    from url: URL = latestDownloadURL,
    completionHandler: @escaping (Swift.Error?) -> Void
  ) {
    Task {
      do {
        try await downloadPythonModule(from: url)
        completionHandler(nil)
      } catch {
        completionHandler(error)
      }
    }
  }

  public static func downloadPythonModule(from url: URL = latestDownloadURL) async throws {
    _ = try await YtDlpRuntimeStore.shared.installCustomModule(
      from: url,
      activeURL: pythonModuleURL,
      configuration: runtimeConfiguration
    )
  }
}

public func removeItem(at url: URL) {
  do {
    try FileManager.default.removeItem(at: url)
  } catch let error as NSError
    where error.domain != NSCocoaErrorDomain
    || error.code != CocoaError.fileNoSuchFile.rawValue
  {
    print(#function, error)
  } catch {}
}

public final class StopWatch {
  private let start = Date()
  private let name: String

  public init(name: String = #function) {
    self.name = name
  }

  public func report(item: String? = nil) {
    print(Date(), item ?? name, "took", Date().timeIntervalSince(start), "seconds")
  }
}
