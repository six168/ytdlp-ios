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

  public static var isInitialized: Bool {
    YTDLPPythonIsInitialized() != 0
  }

  public static func initialize() throws {
    lock.lock()
    defer { lock.unlock() }

    guard !isInitialized else { return }

    guard let resourceURL = Bundle.module.resourceURL else {
      throw PythonSupportError.resourcesMissing(Bundle.module.bundleURL)
    }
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
}
