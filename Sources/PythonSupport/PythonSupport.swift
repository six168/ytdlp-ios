import CPythonSupport
import Foundation

public enum PythonSupportError: LocalizedError {
  case resourcesMissing(URL)
  case initializationFailed(String)

  public var errorDescription: String? {
    switch self {
    case .resourcesMissing(let url):
      return "Python 3.14 resources are missing at \(url.path)."
    case .initializationFailed(let message):
      return "Python 3.14 failed to initialize: \(message)"
    }
  }
}

public enum PythonSupport {
  private static let lock = NSLock()

  public static var certificateBundleURL: URL? {
    Bundle.module.url(
      forResource: "cacert",
      withExtension: "pem",
      subdirectory: "certificates"
    )
  }

  public static var isInitialized: Bool {
    YTDLPPythonIsInitialized() != 0
  }

  public static func initialize() throws {
    lock.lock()
    defer { lock.unlock() }

    guard let resourceURL = Bundle.module.resourceURL else {
      throw PythonSupportError.resourcesMissing(Bundle.module.bundleURL)
    }
    guard let certificateBundleURL else {
      throw PythonSupportError.resourcesMissing(
        resourceURL.appendingPathComponent("certificates/cacert.pem")
      )
    }
    guard setenv("SSL_CERT_FILE", certificateBundleURL.path, 1) == 0 else {
      throw PythonSupportError.initializationFailed(
        "Unable to configure the bundled TLS root certificates."
      )
    }

    guard !isInitialized else { return }

    let stdlibURL = resourceURL.appendingPathComponent("python-stdlib", isDirectory: true)
    let dynamicLibraryURL = stdlibURL.appendingPathComponent("lib-dynload", isDirectory: true)
    guard FileManager.default.fileExists(atPath: stdlibURL.path),
      FileManager.default.fileExists(atPath: dynamicLibraryURL.path)
    else {
      throw PythonSupportError.resourcesMissing(stdlibURL)
    }

    var errorPointer: UnsafePointer<CChar>?
    let result = resourceURL.path.withCString { home in
      stdlibURL.path.withCString { stdlib in
        dynamicLibraryURL.path.withCString { dynamicLibraries in
          YTDLPInitializePython(home, stdlib, dynamicLibraries, &errorPointer)
        }
      }
    }
    guard result == 0 else {
      let message = errorPointer.map(String.init(cString:)) ?? "Unknown initialization error"
      throw PythonSupportError.initializationFailed(message)
    }
  }

  /// Runs one synchronous Python C API scope with an attached thread state.
  /// Python-backed values must not escape the operation.
  public static func withGIL<Result>(
    _ operation: () throws -> Result
  ) rethrows -> Result {
    let state = YTDLPAcquirePythonGIL()
    defer { YTDLPReleasePythonGIL(state) }
    return try operation()
  }
}
