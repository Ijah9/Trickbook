import AppKit
import SwiftMath
import SwiftUI

// MARK: - Native LaTeX view

struct MathView: NSViewRepresentable {
    var latex: String
    var fontSize: CGFloat = 15
    var display: Bool = false

    func makeNSView(context: Context) -> MTMathUILabel {
        let view = MTMathUILabel()
        view.textAlignment = .left
        view.setContentHuggingPriority(.required, for: .horizontal)
        view.setContentHuggingPriority(.required, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    func updateNSView(_ view: MTMathUILabel, context: Context) {
        view.latex = latex
        let font = MTFontManager.manager.font(withName: MathFont.latinModernFont.rawValue, size: fontSize)
        font?.fallbackFont = NSFont.systemFont(ofSize: fontSize)
        view.font = font
        view.textColor = NSColor.labelColor
        view.textAlignment = .left
        view.labelMode = display ? .display : .text
        view.contentInsets = NSEdgeInsets(top: 1, left: 0, bottom: 1, right: 0)
        view.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: MTMathUILabel, context: Context) -> CGSize? {
        if let width = proposal.width, width.isFinite, width > 0 {
            nsView.preferredMaxLayoutWidth = width
            return nsView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        }
        return nsView.intrinsicContentSize
    }
}

// MARK: - Tokenizing

struct MathToken: Identifiable, Hashable {
    enum Kind: Hashable {
        case text(String)
        case math(String, display: Bool)
    }

    let id: Int
    let kind: Kind

    var isDisplayMath: Bool {
        if case .math(_, let display) = kind { return display }
        return false
    }
}

enum MathTextParser {
    static func tokenize(_ text: String) -> [MathToken] {
        // Forgiving input: a string with no delimiters that is clearly LaTeX
        // (commands, superscripts, subscripts) renders entirely as math.
        if !text.contains("$"), text.contains(where: { $0 == "\\" || $0 == "^" || $0 == "_" }) {
            return [MathToken(id: 0, kind: .math(text, display: false))]
        }

        var tokens: [MathToken] = []
        var plain = ""
        var index = 0

        func flushPlain() {
            guard !plain.isEmpty else { return }
            for chunk in chunks(of: plain) {
                tokens.append(MathToken(id: index, kind: .text(chunk)))
                index += 1
            }
            plain = ""
        }

        var i = text.startIndex
        while i < text.endIndex {
            let ch = text[i]
            if ch == "$" {
                let after = text.index(after: i)
                if after < text.endIndex, text[after] == "$" {
                    let searchStart = text.index(after: after)
                    if let range = text.range(of: "$$", range: searchStart..<text.endIndex) {
                        flushPlain()
                        let latex = String(text[searchStart..<range.lowerBound])
                        tokens.append(MathToken(id: index, kind: .math(latex, display: true)))
                        index += 1
                        i = range.upperBound
                        continue
                    }
                } else if let end = text[after...].firstIndex(of: "$") {
                    flushPlain()
                    let latex = String(text[after..<end])
                    tokens.append(MathToken(id: index, kind: .math(latex, display: false)))
                    index += 1
                    i = text.index(after: end)
                    continue
                }
            }
            plain.append(ch)
            i = text.index(after: i)
        }
        flushPlain()
        return tokens
    }

    /// Splits plain prose into word-sized chunks (trailing whitespace kept with
    /// the word) so inline math can flow between them.
    private static func chunks(of text: String) -> [String] {
        var result: [String] = []
        var current = ""
        for ch in text {
            current.append(ch)
            if ch.isWhitespace {
                result.append(current)
                current = ""
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }
}

// MARK: - Rich text

struct MathRichText: View {
    let text: String
    var fontSize: CGFloat = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .paragraph(let tokens):
                    tokenFlow(tokens)
                case .bullet(let tokens):
                    HStack(alignment: .top, spacing: 7) {
                        Text("•").font(.system(size: fontSize)).foregroundStyle(.secondary)
                        tokenFlow(tokens)
                    }
                case .heading(let title):
                    Text(title).font(.headline)
                case .mathBlock(let latex):
                    MathView(latex: latex, fontSize: fontSize + 2, display: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func tokenFlow(_ tokens: [MathToken]) -> some View {
        FlowLayout(spacing: 3, lineSpacing: 6) {
            ForEach(tokens) { token in
                switch token.kind {
                case .text(let string):
                    Text(string).font(.system(size: fontSize))
                case .math(let latex, let display):
                    MathView(latex: latex, fontSize: fontSize, display: display)
                }
            }
        }
    }

    enum Block {
        case paragraph([MathToken])
        case bullet([MathToken])
        case heading(String)
        case mathBlock(String)
    }

    var blocks: [Block] {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let paragraphs = normalized.components(separatedBy: "\n\n")
        var result: [Block] = []
        for raw in paragraphs {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if trimmed.hasPrefix("# ") {
                result.append(.heading(String(trimmed.dropFirst(2))))
                continue
            }
            let lines = trimmed.components(separatedBy: "\n")
            if lines.allSatisfy({ $0.hasPrefix("- ") }) {
                for line in lines {
                    let tokens = MathTextParser.tokenize(String(line.dropFirst(2)))
                    result.append(.bullet(tokens))
                }
                continue
            }
            let joined = lines.joined(separator: " ")
            let tokens = MathTextParser.tokenize(joined)
            if tokens.count == 1, case .math(let latex, true) = tokens[0].kind {
                result.append(.mathBlock(latex))
            } else {
                result.append(.paragraph(tokens))
            }
        }
        return result
    }
}

// MARK: - Flow layout

/// Wraps subviews like words in a paragraph. Each token keeps its intrinsic
/// size; math tokens wider than the line are re-measured with a width proposal.
struct FlowLayout: Layout {
    var spacing: CGFloat = 4
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var widest: CGFloat = 0

        for subview in subviews {
            let size = measure(subview, maxWidth: maxWidth)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = measure(subview, maxWidth: bounds.width)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(
                at: CGPoint(x: x, y: y),
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }

    private func measure(_ subview: LayoutSubview, maxWidth: CGFloat) -> CGSize {
        let ideal = subview.sizeThatFits(.unspecified)
        guard ideal.width > maxWidth, maxWidth.isFinite, maxWidth > 0 else { return ideal }
        return subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
    }
}
