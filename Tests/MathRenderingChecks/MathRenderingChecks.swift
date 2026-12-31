import AppKit
import SwiftUI
import Foundation
import DictionaryCore
import ReadingText
import LaTeXSwiftUI
import MathJaxSwift

@main struct MathRenderingChecks {
    @MainActor static func main() throws {
        let cases = [
            #"$\hat{p} \pm z \cdot SE$（95% 置信水平取 $z=1.96$）。"#,
            #"$\frac{a_1+b^2}{\sqrt{n}}$"#,
            #"$p^{10}+W_{02}+x^{n+1}$"#,
            #"\(\boldsymbol{x}^{\top}\mathbf{A}\boldsymbol{x}\)"#,
            #"\[\int_0^1 x^2\,dx=\frac13\]"#,
            #"$$\begin{pmatrix}a&b\\c&d\end{pmatrix}$$"#,
            #"\begin{cases}x&x\geq0\\-x&x<0\end{cases}"#,
            #"中文 🧠 $p=0.95$ 与代码 `p_hat`。"#,
            #"价格 $5 和 $10；公式 $p^{10}$，代码 `$x$`。"#
        ]
        for source in cases {
            let expected = MathMarkup.expressions(in: source).count
            let images = LaTeX.renderToImages(source, xHeight: 13, errorMode: .original)
            guard expected > 0 && images.count == expected && images.allSatisfy({ $0.size.width > 0 && $0.size.height > 0 }) else {
                fputs("FAIL expected \(expected), rendered \(images.count): \(source)\n", stderr)
                exit(1)
            }
        }
        for source in ["普通中文，不含公式。", "单次价格 $0.04。", "价格 $5 和 $10。", #"转义 \$100 和路径 C:\temp。"#, "$unclosed", #"代码 `$x$` 和 ```$y$```。"#] {
            precondition(MathMarkup.expressions(in: source).isEmpty, "Literal mistaken for math")
        }
        print("PASS native inline/block math, hats, fractions, scripts, matrices, CJK and currency")

        if let file = CommandLine.arguments.dropFirst().first {
            let archive = try LibraryJSON.decoder().decode(LibraryArchive.self, from: Data(contentsOf: URL(fileURLWithPath: file)))
            let mathjax = try MathJax(preferredOutputFormats: [.svg])
            let options = TeXInputProcessorOptions()
            options.loadPackages = TeXInputProcessorOptions.Packages.all.filter { !["noerrors", "noundefined"].contains($0) }
            var expressions = Set<MathMarkup.Expression>(), fields = 0, entries = Set<String>()
            var failures: [String] = []
            for entry in archive.entries where entry.deletedAt == nil {
                let c = entry.content
                let content = [c.title, c.english, c.summary, c.analogy, c.details, c.caveat, c.sourceExcerpt, c.personalNote]
                for source in content {
                    let parsed = MathMarkup.expressions(in: source)
                    guard !parsed.isEmpty else { continue }
                    fields += 1; entries.insert(entry.id); expressions.formUnion(parsed)
                    let images = LaTeX.renderToImages(source, xHeight: 13, errorMode: .original)
                    if images.count != parsed.count { failures.append("\(c.title): expected \(parsed.count) equations, rendered \(images.count)") }
                }
            }
            for expression in expressions {
                do { _ = try mathjax.tex2svg(expression.latex, inputOptions: options) }
                catch { failures.append("\(expression.source): \(error)") }
            }
            failures.forEach { print("FAIL \($0)") }
            print("AUDIT \(archive.entries.count) entries; \(entries.count) math entries; \(fields) fields; \(expressions.count) unique expressions; \(failures.count) failures")
            if !failures.isEmpty { exit(1) }
        }
    }
}
