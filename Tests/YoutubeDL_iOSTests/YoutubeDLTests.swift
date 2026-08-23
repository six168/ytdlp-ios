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

  func testPython314ImportsBundledYtDlpAndConfiguresTLSWithoutNetwork() async throws {
    let temporaryDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(
      UUID().uuidString,
      isDirectory: true
    )
    defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

    YoutubeDL.pythonModuleURL = temporaryDirectory.appendingPathComponent("yt_dlp")
    YoutubeDL.runtimeConfiguration = .init(updatePolicy: .disabled)

    let youtubeDL = YoutubeDL()
    let module = try await youtubeDL.loadPythonModule(downloadPythonModule: false)
    let platform = try Python.attemptImport("platform")
    let ssl = try Python.attemptImport("ssl")
    let paths = ssl.get_default_verify_paths()
    let context = ssl.create_default_context()
    let certificateStats = context.cert_store_stats()

    XCTAssertTrue(PythonSupport.isInitialized)
    XCTAssertTrue((String(platform.python_version()) ?? "").hasPrefix("3.14."))
    XCTAssertEqual(String(module.version.__version__), "2026.08.19")
    XCTAssertTrue(FileManager.default.fileExists(atPath: YoutubeDL.pythonModuleURL.path))
    XCTAssertEqual(String(paths.cafile), PythonSupport.certificateBundleURL?.path)
    XCTAssertGreaterThan(Int(certificateStats["x509_ca"]) ?? 0, 100)
  }

  static var allTests: [(String, (YoutubeDL_iOSTests) -> () throws -> Void)] = [
    ("testChecksumManifestParsing", testChecksumManifestParsing),
    ("testInfoDecodingDefaultsMissingCollections", testInfoDecodingDefaultsMissingCollections),
  ]
}
