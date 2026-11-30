import XCTest
@testable import MarkLookCore

final class JiraRendererTests: XCTestCase {
    private func jira(_ s: String) -> String { JiraRenderer().render(s) }

    func testHeadingGetsAnchor() {
        XCTAssertEqual(jira("h2. Tech spec"), "<h2 id=\"tech-spec\">Tech spec</h2>\n")
    }

    func testMonospaceKeepsEscapedBraces() {
        let html = jira(#"{{concurrency: deploy-$\{\{ github.ref_name \}\}}}"#)
        XCTAssertTrue(html.contains("<code>concurrency: deploy-${{ github.ref_name }}</code>"), html)
    }

    func testMonospaceEscapesHTML() {
        XCTAssertTrue(jira("{{a <b> c}}").contains("<code>a &lt;b&gt; c</code>"))
    }

    func testBoldItalicAndNoFalseStrike() {
        let html = jira("*Workflow:* re-enable web-staging with {{--no-cache}} -- now _Verify: {{/api/health}}._")
        XCTAssertTrue(html.contains("<strong>Workflow:</strong>"), html)
        XCTAssertTrue(html.contains("re-enable web-staging"), html)
        XCTAssertTrue(html.contains("<code>--no-cache</code>"), html)
        XCTAssertTrue(html.contains("&ndash; now"), html)
        XCTAssertTrue(html.contains("<em>Verify: <code>/api/health</code>.</em>"), html)
        XCTAssertFalse(html.contains("<del>"), html)
    }

    func testSnakeCaseIsNotItalic() {
        XCTAssertFalse(jira("set ref_name and cache_to here").contains("<em>"))
    }

    func testTableWithHeaderRowAndEmptyCell() {
        let html = jira("||Step||Seconds||\n|Push|20|\n|Deploy| |")
        XCTAssertTrue(html.contains("<tr><th>Step</th><th>Seconds</th></tr>"), html)
        XCTAssertTrue(html.contains("<tr><td>Push</td><td>20</td></tr>"), html)
        XCTAssertTrue(html.contains("<tr><td>Deploy</td><td></td></tr>"), html)
    }

    func testTableCellKeepsLinkAndMonospacePipes() {
        let html = jira("|[Run|https://x.test/a]|{{a|b}}|")
        XCTAssertTrue(html.contains("<td><a href=\"https://x.test/a\">Run</a></td>"), html)
        XCTAssertTrue(html.contains("<td><code>a|b</code></td>"), html)
    }

    func testRowWithoutTrailingPipeTakesContinuationAndNoformat() {
        let html = jira("|*Probe*|Run on QA:\n{noformat}\ncurl x | jq .\n{noformat}\n|*Next*|done|")
        XCTAssertTrue(html.contains("<th>") == false, html)
        XCTAssertTrue(html.contains("<pre class=\"noformat\">curl x | jq .</pre>"), html)
        XCTAssertTrue(html.contains("<td><strong>Next</strong></td><td>done</td>"), html)
        XCTAssertEqual(html.components(separatedBy: "<tr>").count - 1, 2, html)
    }

    func testNestedMixedLists() {
        let html = jira("* one\n** nested\n* two\n# first\n#* sub")
        XCTAssertTrue(html.contains("<ul><li>one<ul><li>nested</li></ul>\n</li><li>two</li></ul>"), html)
        XCTAssertTrue(html.contains("<ol><li>first<ul><li>sub</li></ul>"), html)
    }

    func testBoldLineIsNotAList() {
        XCTAssertTrue(jira("*Measured:*").hasPrefix("<p><strong>Measured:</strong></p>"))
    }

    func testNoformatAndCodeBlocks() {
        let html = jira("{noformat}\n<tag> *not bold*\n{noformat}\n{code:bash}\necho $HOME\n{code}")
        XCTAssertTrue(html.contains("<pre class=\"noformat\">&lt;tag&gt; *not bold*</pre>"), html)
        XCTAssertTrue(html.contains("<pre class=\"code\"><code class=\"language-bash\">echo $HOME</code></pre>"), html)
    }

    func testTextBeforeBlockMacroOnSameLine() {
        let html = jira("Probe:{noformat}\nls\n{noformat}")
        XCTAssertTrue(html.contains("<p>Probe:</p>"), html)
        XCTAssertTrue(html.contains("<pre class=\"noformat\">ls</pre>"), html)
    }

    func testPanelQuoteAndColor() {
        let html = jira("{panel:bgColor=#fffae6}\n*Hold*\n{panel}\n{quote}\nsaid it\n{quote}\n{color:#bf2600}FAIL{color}")
        XCTAssertTrue(html.contains("<div class=\"panel panel-warning\"><div class=\"panel-body\"><p><strong>Hold</strong></p>"), html)
        XCTAssertTrue(html.contains("<blockquote><p>said it</p>\n</blockquote>"), html)
        XCTAssertTrue(html.contains("<span style=\"color:#bf2600\">FAIL</span>"), html)
    }

    func testLinksMentionsAndIssueKeys() {
        let config = Config(jiraBaseURL: "https://example.atlassian.net/", people: ["abc123": "Ada Lovelace"])
        let html = JiraRenderer(config: config).render("[~accountid:abc123] see [PR|https://github.com/x/y/pull/1] and [ENG-123] or https://example.com/a_b.")
        XCTAssertTrue(html.contains("<span class=\"mention\" title=\"accountid:abc123\">@Ada Lovelace</span>"), html)
        XCTAssertTrue(html.contains("<a href=\"https://github.com/x/y/pull/1\">PR</a>"), html)
        XCTAssertTrue(html.contains("<a href=\"https://example.atlassian.net/browse/ENG-123\">ENG-123</a>"), html)
        XCTAssertTrue(html.contains("<a href=\"https://example.com/a_b\">https://example.com/a_b</a>."), html)
    }

    func testWithoutConfigMentionsAndKeysStayPlain() {
        let html = JiraRenderer().render("[~accountid:abc123] and [ENG-1]")
        XCTAssertTrue(html.contains("@user</span>"), html)
        XCTAssertTrue(html.contains("[ENG-1]"), html)
    }

    func testImageUsesResolverOrPlaceholder() {
        let none = JiraRenderer().render("!shot 1.png|thumbnail!")
        XCTAssertTrue(none.contains("<span class=\"attachment\">🖼 shot 1.png</span>"), none)
        let found = JiraRenderer(resolveImage: { "cid:\($0)" }).render("!a.png|thumbnail!")
        XCTAssertTrue(found.contains("<img class=\"jira-image thumb\" src=\"cid:a.png\""), found)
        XCTAssertTrue(JiraRenderer().render("Done! Next!").contains("Done! Next!"))
    }

    func testParagraphLinesBreakAndEmoticons() {
        XCTAssertEqual(jira("line one\nline two (/)"), "<p>line one<br>\nline two <span class=\"emoticon\">✅</span></p>\n")
    }

    func testUnclosedMacroDoesNotHang() {
        XCTAssertTrue(jira("{noformat}\nopen forever").contains("open forever"))
        XCTAssertTrue(jira("{panel}\nx").contains("x"))
    }
}

final class FormatDetectorTests: XCTestCase {
    func testJiraTicket() {
        XCTAssertEqual(FormatDetector.detect("h2. Overview\n\nUse {{main}}.\n# AC1. x"), .jira)
    }

    func testMarkdownReadme() {
        XCTAssertEqual(FormatDetector.detect("---\nkey: x\n---\n# Title\n\n## What\n\n- `TICKET.md` - body"), .markdown)
    }

    func testMarkdownWithTemplateBraces() {
        XCTAssertEqual(FormatDetector.detect("## Deploy\n\n```yaml\nref: ${{ github.ref }}\n```"), .markdown)
    }
}

final class MarkdownRendererTests: XCTestCase {
    func testGFMTableTaskAndFrontmatter() {
        let html = MarkdownRenderer.render("---\nkey: x\n---\n| a | b |\n|---|---|\n| 1 | 2 |\n\n- [x] done")
        XCTAssertTrue(html.contains("<span class=\"k\">key:</span>"), html)
        XCTAssertTrue(html.contains("<table>"), html)
        XCTAssertTrue(html.contains("checked=\"\""), html)
    }

    func testFooterIsOneLine() {
        let doc = MarkLook.render(text: "# T", fileURL: nil, footer: "MarkLook Preview, version 1.0 (1)", config: Config())
        XCTAssertTrue(doc.html.contains("<footer class=\"ml-footer\">MarkLook Preview, version 1.0 (1)</footer>"))
    }
}

final class HybridTicketTests: XCTestCase {
    func testMarkdownTitleThenJiraBody() {
        let text = "# MAR-1 — Title\n\n_Draft. Branch `x-y`._\n\nh2. Overview\n\n# *First* item\n# Second with **both** and [docs](https://x.test)"
        XCTAssertEqual(FormatDetector.detect(text), .jira)
        let html = JiraRenderer().render(text)
        XCTAssertTrue(html.hasPrefix("<h1 id=\"mar-1-title\">MAR-1 — Title</h1>"), html)
        XCTAssertTrue(html.contains("<em>Draft. Branch <code>x-y</code>.</em>"), html)
        XCTAssertTrue(html.contains("<ol><li><strong>First</strong> item</li><li>Second with <strong>both</strong> and <a href=\"https://x.test\">docs</a></li></ol>"), html)
    }

    func testFirstLineNumberedListStaysAList() {
        XCTAssertTrue(JiraRenderer().render("# one\n# two").hasPrefix("<ol><li>one</li><li>two</li>"))
    }

    func testBoldLabelTicketIsJira() {
        XCTAssertEqual(FormatDetector.detect("MAR-1  Title\nStatus: Backlog\n\n*Overview:* text\n\n*Acceptance criteria:*\n\n# one\n# two\n# three"), .jira)
    }
}

final class HybridBlockTests: XCTestCase {
    func testMarkdownHeadingQuoteAndRuleInJiraFile() {
        let html = JiraRenderer().render("intro\n\n> **Warning:** two\n> lines\n\n---\n\n## Summary\n\nh2. Scope\n# a\n## nested")
        XCTAssertTrue(html.contains("<blockquote><p><strong>Warning:</strong> two<br>\nlines</p>\n</blockquote>"), html)
        XCTAssertTrue(html.contains("<hr>"), html)
        XCTAssertTrue(html.contains("<h2 id=\"summary\">Summary</h2>"), html)
        XCTAssertTrue(html.contains("<ol><li>a<ol><li>nested</li></ol>"), html)
    }
}
