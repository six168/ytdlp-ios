import Foundation
import PythonKit

public enum PythonDecoderError: LocalizedError {
  case invalidJSONString

  public var errorDescription: String? {
    switch self {
    case .invalidJSONString:
      return "Python returned a value that could not be represented as JSON."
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
    let serialized = try json.dumps.throwing.dynamicallyCall(
      withKeywordArguments: [
        "": pythonObject,
        "ensure_ascii": false,
        "allow_nan": false,
        "default": Python.builtins.str,
      ]
    )
    guard let string = String(serialized), let data = string.data(using: .utf8) else {
      throw PythonDecoderError.invalidJSONString
    }
    return try JSONDecoder().decode(T.self, from: data)
  }
}
