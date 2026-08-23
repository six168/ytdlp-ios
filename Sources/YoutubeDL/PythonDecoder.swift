import Foundation
import PythonKit

public enum PythonDecoderError: LocalizedError {
  case invalidJSONString
  case stringConverterUnavailable

  public var errorDescription: String? {
    switch self {
    case .invalidJSONString:
      return "Python returned a value that could not be represented as JSON."
    case .stringConverterUnavailable:
      return "Python's string converter is unavailable."
    }
  }
}

open class PythonDecoder {
  public init() {}

  open func decode<T: Decodable>(
    _ type: T.Type,
    from pythonObject: PythonObject
  ) throws -> T {
    let json = try Python.attemptImport("json")
    let builtins = try Python.attemptImport("builtins")
    guard let stringConverter = builtins.checking.str else {
      throw PythonDecoderError.stringConverterUnavailable
    }
    let serialized = try json.dumps.throwing.dynamicallyCall(
      withKeywordArguments: [
        "": pythonObject,
        "ensure_ascii": false,
        "allow_nan": false,
        "default": stringConverter,
      ]
    )
    guard let string = String(serialized), let data = string.data(using: .utf8) else {
      throw PythonDecoderError.invalidJSONString
    }
    return try JSONDecoder().decode(T.self, from: data)
  }
}
