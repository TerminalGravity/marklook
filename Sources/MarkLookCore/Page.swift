enum Page {
    static func wrap(body: String, format: SourceFormat, footer: String?) -> String {
        var html = """
        <!doctype html>
        <html><head><meta charset="utf-8"><meta name="color-scheme" content="light dark">
        <style>\(css)</style></head>
        <body class="fmt-\(format.rawValue)"><article class="doc">

        """
        html += body
        if let footer {
            html += "<footer class=\"ml-footer\">\(HTML.escape(footer))</footer>\n"
        }
        html += "</article></body></html>\n"
        return html
    }

    static let css = """
    :root {
      --bg: #ffffff; --fg: #1f2328; --muted: #59636e; --border: #d1d9e0; --soft: #f6f8fa;
      --code-bg: rgba(129,139,152,.14); --link: #0969da; --th: #f0f3f6;
      --mention-bg: #ddf4ff; --mention-fg: #0550ae; --key: #cf222e; --val: #0a3069;
      --info: #deebff; --info-b: #4c9aff; --warn: #fffae6; --warn-b: #ffab00;
      --err: #ffebe6; --err-b: #ff5630; --ok: #e3fcef; --ok-b: #36b37e; --note: #eae6ff; --note-b: #6554c0;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: #0d1117; --fg: #e6edf3; --muted: #9198a1; --border: #3d444d; --soft: #151b23;
        --code-bg: rgba(101,108,118,.25); --link: #4493f8; --th: #161b22;
        --mention-bg: #12263f; --mention-fg: #79c0ff; --key: #ff7b72; --val: #a5d6ff;
        --info: #0c2244; --info-b: #388bfd; --warn: #2e2306; --warn-b: #d29922;
        --err: #3a1414; --err-b: #f85149; --ok: #0d2a1c; --ok-b: #3fb950; --note: #221a3d; --note-b: #a371f7;
      }
    }
    html { background: var(--bg); }
    body { margin: 0; background: var(--bg); color: var(--fg);
      font: 15px/1.6 -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif; -webkit-font-smoothing: antialiased; }
    .doc { max-width: 920px; margin: 0 auto; padding: 28px 40px 40px; }
    h1, h2, h3, h4, h5, h6 { line-height: 1.25; margin: 1.5em 0 .6em; font-weight: 600; }
    h1 { font-size: 1.85em; padding-bottom: .3em; border-bottom: 1px solid var(--border); }
    h2 { font-size: 1.4em; padding-bottom: .3em; border-bottom: 1px solid var(--border); }
    h3 { font-size: 1.18em; } h4 { font-size: 1em; } h5, h6 { font-size: .9em; color: var(--muted); }
    .doc > :first-child { margin-top: 0; }
    p { margin: 0 0 1em; }
    a { color: var(--link); text-decoration: none; } a:hover { text-decoration: underline; }
    ul, ol { margin: 0 0 1em; padding-left: 1.8em; }
    li { margin: .2em 0; } li > ul, li > ol { margin: .2em 0; }
    li.bare { list-style: none; }
    code, pre, .frontmatter { font-family: ui-monospace, "SF Mono", Menlo, monospace; }
    code { font-size: .86em; background: var(--code-bg); padding: .12em .38em; border-radius: 5px; }
    pre { font-size: 12.5px; line-height: 1.5; background: var(--soft); border: 1px solid var(--border);
      border-radius: 8px; padding: 12px 14px; overflow-x: auto; margin: 0 0 1em; }
    pre code { background: none; padding: 0; font-size: inherit; }
    .code-title { font: 600 12px/1.4 -apple-system, sans-serif; color: var(--muted); margin: 0 0 -1px;
      padding: 6px 14px; background: var(--th); border: 1px solid var(--border); border-radius: 8px 8px 0 0; }
    .code-title + pre { border-top-left-radius: 0; border-top-right-radius: 0; }
    .frontmatter { white-space: pre-wrap; }
    .frontmatter .k { color: var(--key); } .frontmatter .v { color: var(--val); }
    blockquote { margin: 0 0 1em; padding: .1em 1em; color: var(--muted); border-left: 4px solid var(--border); }
    blockquote > :last-child { margin-bottom: 0; }
    hr { border: 0; border-top: 1px solid var(--border); margin: 1.6em 0; }
    .table-wrap { overflow-x: auto; margin: 0 0 1em; }
    table { border-collapse: collapse; font-size: 14px; margin: 0 0 1em; }
    .table-wrap > table { margin: 0; }
    th, td { border: 1px solid var(--border); padding: 6px 11px; vertical-align: top; text-align: left; }
    th { background: var(--th); font-weight: 600; }
    td > :last-child, th > :last-child { margin-bottom: 0; }
    td > pre, td .panel { margin: .4em 0; }
    .panel { border: 1px solid var(--border); border-left-width: 4px; border-radius: 6px; padding: 10px 14px; margin: 0 0 1em; background: var(--soft); }
    .panel-title { font-weight: 600; margin-bottom: .4em; }
    .panel-body > :last-child { margin-bottom: 0; }
    .panel-info { background: var(--info); border-color: var(--info-b); }
    .panel-warning { background: var(--warn); border-color: var(--warn-b); }
    .panel-error { background: var(--err); border-color: var(--err-b); }
    .panel-success { background: var(--ok); border-color: var(--ok-b); }
    .panel-note { background: var(--note); border-color: var(--note-b); }
    .mention { background: var(--mention-bg); color: var(--mention-fg); border-radius: 10px; padding: .05em .45em; font-size: .93em; white-space: nowrap; }
    .attachment { font-size: .9em; color: var(--muted); border: 1px dashed var(--border); border-radius: 5px; padding: .05em .4em; }
    img { max-width: 100%; }
    .jira-image { display: block; margin: .5em 0; border: 1px solid var(--border); border-radius: 6px; }
    .jira-image.thumb { max-width: min(100%, 520px); }
    li:has(> input[type=checkbox]) { list-style: none; }
    li > input[type=checkbox] { margin: 0 .5em 0 -1.5em; vertical-align: -1px; }
    .footnotes { font-size: .9em; color: var(--muted); border-top: 1px solid var(--border); margin-top: 1.5em; padding-top: .5em; }
    del { color: var(--muted); }
    .ml-footer { margin-top: 2.5em; padding-top: .8em; border-top: 1px solid var(--border); color: var(--muted); font-size: 12px; }
    """
}
