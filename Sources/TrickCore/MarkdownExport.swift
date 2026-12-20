import Foundation

public extension Trick {
    /// A portable Markdown rendering, keeping LaTeX as `$…$` so it pastes
    /// cleanly into notes apps, GitHub, or a future web view.
    func markdown() -> String {
        var lines: [String] = []
        lines.append("# \(title)")
        lines.append("")
        lines.append("*\(CategoryCatalog.info(for: category).name)* · Difficulty \(difficulty)/5")
        if !tags.isEmpty {
            lines.append(tags.map { "`\($0)`" }.joined(separator: " "))
        }
        lines.append("")

        if !statement.isEmpty {
            lines.append("## The Trick")
            lines.append("")
            lines.append(statement)
            lines.append("")
        }

        if !examples.isEmpty {
            lines.append("## Examples")
            lines.append("")
            for example in examples {
                lines.append("- **\(example.prompt)**")
                if !example.work.isEmpty {
                    lines.append("  - \(example.work)")
                }
                lines.append("  - Answer: \(example.answer)")
            }
            lines.append("")
        }

        if !tutorial.isEmpty {
            lines.append("## Tutorial")
            lines.append("")
            for (index, step) in tutorial.enumerated() {
                lines.append("### \(index + 1). \(step.title)")
                lines.append("")
                lines.append(step.body)
                lines.append("")
            }
        }

        if !pitfalls.isEmpty {
            lines.append("## Watch Out")
            lines.append("")
            for pitfall in pitfalls {
                lines.append("- \(pitfall)")
            }
            lines.append("")
        }

        if let source, !source.isEmpty {
            lines.append("---")
            lines.append("")
            lines.append("Source: \(source)")
        }

        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }
}

public extension Array where Element == Trick {
    /// Whole library as one Markdown document, separated by rules.
    func markdown() -> String {
        map { $0.markdown() }.joined(separator: "\n---\n\n")
    }
}
