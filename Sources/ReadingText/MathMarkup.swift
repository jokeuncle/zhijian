import Foundation
import LaTeXSwiftUI

public enum MathMarkup {
    public struct Expression: Hashable, Sendable {
        public let source: String
        public let latex: String
    }

    public static func expressions(in source: String) -> [Expression] {
        LaTeX.equationSources(in: source).map { Expression(source: $0.source, latex: $0.latex) }
    }
}
