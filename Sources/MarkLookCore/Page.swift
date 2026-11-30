enum Page {
    static func wrap(body: String, kind: String, footer: String?) -> String {
        let layout = ["table", "spreadsheet"].contains(kind) ? "table" : (["json", "jsonl", "code", "diff", "log", "binary"].contains(kind) ? "code" : kind)
        var html = """
        <!doctype html>
        <html><head><meta charset="utf-8"><meta name="color-scheme" content="light dark">
        <style>\(css)</style></head>
        <body class="fmt-\(layout) kind-\(kind)"><article class="doc">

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
      --tk-comment: #6e7781; --tk-string: #0a3069; --tk-number: #0550ae; --tk-keyword: #cf222e; --tk-key: #953800;
      --tk-var: #8250df; --tk-ts: #57606a; --tk-err: #cf222e; --tk-warn: #9a6700; --tk-punct: #57606a;
      --d-add: rgba(46,160,67,.14); --d-del: rgba(248,81,73,.14); --d-hunk: #8250df;
      --zebra: #f8fafc; --rn: #f3f5f8; --grid-line: #e1e6ec;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: #0d1117; --fg: #e6edf3; --muted: #9198a1; --border: #3d444d; --soft: #151b23;
        --code-bg: rgba(101,108,118,.25); --link: #4493f8; --th: #161b22;
        --mention-bg: #12263f; --mention-fg: #79c0ff; --key: #ff7b72; --val: #a5d6ff;
        --info: #0c2244; --info-b: #388bfd; --warn: #2e2306; --warn-b: #d29922;
        --err: #3a1414; --err-b: #f85149; --ok: #0d2a1c; --ok-b: #3fb950; --note: #221a3d; --note-b: #a371f7;
        --tk-comment: #8b949e; --tk-string: #a5d6ff; --tk-number: #79c0ff; --tk-keyword: #ff7b72; --tk-key: #ffa657;
        --tk-var: #d2a8ff; --tk-ts: #8b949e; --tk-err: #ff7b72; --tk-warn: #e3b341; --tk-punct: #8b949e;
        --d-add: rgba(46,160,67,.22); --d-del: rgba(248,81,73,.22); --d-hunk: #d2a8ff;
        --zebra: #11161d; --rn: #161b22; --grid-line: #30363d;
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
    .meta { font: 12px/1.5 -apple-system, sans-serif; color: var(--muted); margin: 0 0 10px; }
    .fmt-code .doc, .fmt-table .doc { max-width: none; padding: 14px 18px 24px; }
    .fmt-table .doc { padding: 14px 0 24px; }
    .fmt-table .doc > .meta, .fmt-table .sheets, .fmt-table .sheet > h2, .fmt-table .sheet > .meta, .fmt-table .ml-footer { margin-left: 18px; margin-right: 18px; }
    .code-view { counter-reset: ln; font: 12.5px/1.6 ui-monospace, "SF Mono", Menlo, monospace; background: none; border: 0; padding: 0; margin: 0; overflow: visible; }
    .code-view .l { display: block; position: relative; padding: 0 8px 0 4.4em; white-space: pre-wrap; word-break: break-word; min-height: 1.6em; }
    .code-view .l::before { counter-increment: ln; content: counter(ln); position: absolute; left: 0; width: 3.3em; text-align: right;
      color: var(--muted); opacity: .55; -webkit-user-select: none; user-select: none; }
    .tk-comment { color: var(--tk-comment); font-style: italic; } .tk-string { color: var(--tk-string); }
    .tk-number { color: var(--tk-number); } .tk-keyword { color: var(--tk-keyword); } .tk-key { color: var(--tk-key); }
    .tk-var { color: var(--tk-var); } .tk-ts { color: var(--tk-ts); } .tk-url { color: var(--link); }
    .tk-err { color: var(--tk-err); font-weight: 600; } .tk-warn { color: var(--tk-warn); font-weight: 600; } .tk-punct { color: var(--tk-punct); }
    .l.d-add { background: var(--d-add); } .l.d-del { background: var(--d-del); }
    .l.d-hunk { color: var(--d-hunk); } .l.d-meta { color: var(--muted); font-weight: 600; }
    table.grid { border-collapse: separate; border-spacing: 0; font: 12.5px/1.45 -apple-system, sans-serif; width: max-content; min-width: 100%; margin: 0 0 12px; }
    .grid th, .grid td { border: 0; border-right: 1px solid var(--grid-line); border-bottom: 1px solid var(--grid-line);
      padding: 4px 10px; max-width: 46em; white-space: pre-wrap; word-break: break-word; vertical-align: top; text-align: left; }
    .grid thead th { position: sticky; top: 0; z-index: 2; background: var(--th); border-top: 1px solid var(--grid-line); font-weight: 600; }
    .grid .rn { position: sticky; left: 0; z-index: 1; background: var(--rn); color: var(--muted); text-align: right;
      font-variant-numeric: tabular-nums; min-width: 2.6em; border-left: 1px solid var(--grid-line); }
    .grid thead .rn { z-index: 3; }
    .grid tbody tr:nth-child(even) td:not(.rn) { background: var(--zebra); }
    .grid td.num { text-align: right; font-variant-numeric: tabular-nums; white-space: nowrap; }
    .sheets { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 12px; }
    .sheets a { font: 12px -apple-system, sans-serif; padding: 3px 10px; border: 1px solid var(--border); border-radius: 999px; color: var(--fg); }
    .sheet > h2 { font-size: 1.1em; border: 0; margin: 1.2em 0 .3em; padding: 0; }
    .sheet:first-of-type > h2 { margin-top: .4em; }
    .ml-footer { margin-top: 2.5em; padding-top: .8em; border-top: 1px solid var(--border); color: var(--muted); font-size: 12px; }
    """
}
