import Foundation

public enum SourceFormat: String {
    case jira
    case markdown
}

public enum FormatDetector {
    private struct Signal {
        let regex: NSRegularExpression
        let weight: Int
        init(_ pattern: String, _ weight: Int) {
            regex = try! NSRegularExpression(pattern: pattern)
            self.weight = weight
        }
        func hit(_ line: String) -> Bool {
            regex.firstMatch(in: line, range: NSRange(location: 0, length: (line as NSString).length)) != nil
        }
    }

    private static let jiraSignals = [
        Signal(#"^h[1-6]\.\s"#, 5),
        Signal(#"^\{(noformat|code|quote|panel)(:[^}]*)?\}"#, 3),
        Signal(#"^\|\|"#, 3),
        Signal(#"^bq\.\s"#, 2),
        Signal(#"\[~accountid:"#, 2),
        Signal(#"\[[^\]|]+\|(https?://|mailto:)"#, 2),
        Signal(#"\{color:[^}]+\}"#, 2),
        Signal(#"![^\s!][^!]*\.(png|jpe?g|gif)(\|[^!]*)?!"#, 2),
        Signal(#"\{\{[^}]+\}\}"#, 1),
        Signal(#"^\*[^*\s][^*]*\*"#, 1),
    ]

    private static let markdownSignals = [
        Signal(#"^#{2,6}\s"#, 2),
        Signal(#"\[[^\]]+\]\([^)\s]+\)"#, 2),
        Signal(#"^\|?\s*:?-{3,}:?\s*\|"#, 3),
        Signal(#"\*\*[^*\s][^*]*\*\*"#, 1),
        Signal(#"`[^`]+`"#, 1),
        Signal(#"^[-*+]\s+\[[ xX]\]\s"#, 1),
        Signal(#"^>\s"#, 1),
    ]

    public static func detect(_ text: String) -> SourceFormat {
        var jira = 0
        var markdown = 0
        var inFence = false
        var sawTitle = false
        for (n, raw) in text.split(separator: "\n", omittingEmptySubsequences: false).prefix(3000).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") || line.hasPrefix("~~~") {
                markdown += 3
                inFence.toggle()
                continue
            }
            if inFence || line.isEmpty { continue }
            if n == 0 && line == "---" { markdown += 2 }
            if line.hasPrefix("# ") {
                if sawTitle { jira += 1 } else { markdown += 1 }
                sawTitle = true
            }
            for s in jiraSignals where s.hit(line) { jira += s.weight }
            for s in markdownSignals where s.hit(line) { markdown += s.weight }
        }
        return jira > markdown ? .jira : .markdown
    }
}
