import Foundation

extension LaTeX {
  /// Use the same delimiter/code/currency parser for preflight and rendering.
  nonisolated public static func equationSources(in source: String) -> [(source: String, latex: String)] {
    Parser.parse(source).filter { $0.type.isEquation }.map { ($0.originalText, $0.text) }
  }
}
