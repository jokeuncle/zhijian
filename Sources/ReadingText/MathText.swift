import AppKit
import SwiftUI
import LaTeXSwiftUI

/// The one read-only text path for dictionary content. Editing and export retain TeX.
public struct MathText: View {
    let source: String
    let font: NSFont

    public init(_ source: String, font: NSFont = .systemFont(ofSize: 16)) {
        self.source = source
        self.font = font
    }

    @MainActor public static func configureCaches() {
        LaTeX.dataCache.countLimit = 1024
        LaTeX.imageCache.countLimit = 512
    }

    public var body: some View {
        if !MathMarkup.expressions(in: source).isEmpty {
            LaTeX(source)
                .parsingMode(.onlyEquations)
                .renderingStyle(.redactedOriginal)
                .errorMode(.original)
                .ignoreStringFormatting()
                .script(.cjk)
                .equationFont(font)
                .font(Font(font))
                .id(source)
        } else {
            Text(source).font(Font(font))
        }
    }

}
