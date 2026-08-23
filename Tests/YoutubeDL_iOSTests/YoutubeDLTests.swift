import PythonKit
import PythonSupport
import XCTest

@testable import YoutubeDL

final class YoutubeDL_iOSTests: XCTestCase {
  func testChecksumManifestParsing() {
    let manifest = """
      abcdef  unrelated-file
      1fa6733c37ea6fb51c99ad8fe785e7b7e5f3246c9b980230329d4fb72ed8d4d6  yt-dlp
      """

    XCTAssertEqual(
      YtDlpRuntimeStore.ytDlpDigest(from: manifest),
      "1fa6733c37ea6fb51c99ad8fe785e7b7e5f3246c9b980230329d4fb72ed8d4d6"
    )
  }

  func testInfoDecodingDefaultsMissingCollections() throws {
    let data = Data(
      #"{"id":"video-id","title":"A title","__post_extractor":{"unexpected":true},"playlist":"Playlist name"}"#
        .utf8
    )
    let info = try JSONDecoder().decode(Info.self, from: data)

    XCTAssertEqual(info.id, "video-id")
    XCTAssertEqual(info.title, "A title")
    XCTAssertEqual(info.formats.count, 0)
    XCTAssertEqual(info.subtitles.count, 0)
    XCTAssertEqual(info.webpage_url_basename, "")
    XCTAssertNil(info.__post_extractor)
    XCTAssertNil(info.playlist)
  }

  func testPython314ImportsBundledYtDlpWithoutNetwork() async throws {
    let temporaryDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString,
      isDirectory: true
    )
    defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

    YoutubeDL.pythonModuleURL = temporaryDirectory.appendingPathComponent("yt_dlp")
    YoutubeDL.runtimeConfiguration = .init(updatePolicy: .disabled)

    let youtubeDL = YoutubeDL()
    let runtime = try await youtubeDL.withPythonModule(
      downloadPythonModule: false
    ) { module in
      let platform = try Python.attemptImport("platform")
      return (
        pythonVersion: String(platform.python_version()) ?? "",
        moduleVersion: String(module.version.__version__) ?? ""
      )
    }

    XCTAssertTrue(PythonSupport.isInitialized)
    XCTAssertTrue(runtime.pythonVersion.hasPrefix("3.14."))
    XCTAssertEqual(runtime.moduleVersion, "2026.08.19")
    XCTAssertTrue(FileManager.default.fileExists(atPath: YoutubeDL.pythonModuleURL.path))
  }

  func testPythonExceptionDoesNotPoisonNextInvocation() async throws {
    let youtubeDL = YoutubeDL()

    do {
      _ = try await youtubeDL.withPythonModule(
        downloadPythonModule: false
      ) { _ in
        let operators = try Python.attemptImport("operator")
        return try operators.truediv.throwing.dynamicallyCall(
          withArguments: 1,
          0
        )
      }
      XCTFail("Expected the Python exception to be returned to Swift.")
    } catch {
      let message = "\(error.localizedDescription) \(String(describing: error))"
      XCTAssertTrue(message.contains("division by zero"), message)
    }

    let certificateState = try await YoutubeDL().withPythonModule(
      downloadPythonModule: false
    ) { _ in
      let ssl = try Python.attemptImport("ssl")
      let paths = ssl.get_default_verify_paths()
      let context = ssl.create_default_context()
      let certificateStats = context.cert_store_stats()
      return (
        caFile: String(paths.cafile) ?? "",
        authorityCount: Int(certificateStats["x509_ca"]) ?? 0
      )
    }

    XCTAssertEqual(certificateState.caFile, PythonSupport.certificateBundleURL?.path)
    XCTAssertGreaterThan(certificateState.authorityCount, 100)

    let info = try await YoutubeDL().withPythonModule(
      downloadPythonModule: false
    ) { _ in
      let builtins = try Python.attemptImport("builtins")
      let payload = builtins.dict()
      payload["id"] = "video-after-error"
      payload["title"] = "Recovered"
      return try PythonDecoder().decode(Info.self, from: payload)
    }

    XCTAssertEqual(info.id, "video-after-error")
    XCTAssertEqual(info.title, "Recovered")
  }

  static var allTests: [(String, (YoutubeDL_iOSTests) -> () throws -> Void)] = [
    ("testChecksumManifestParsing", testChecksumManifestParsing),
    ("testInfoDecodingDefaultsMissingCollections", testInfoDecodingDefaultsMissingCollections),
  ]
}
