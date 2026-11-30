<p align="center">
  <img src="docs/screenshots/hero.png" alt="MarkLook previews of a Jira ticket, a TSV build log and an Excel workbook, in light and dark mode" width="100%">
</p>

<h1 align="center">MarkLook</h1>

<p align="center">
  <b>Quick Look for the files you read every day.</b><br>
  Markdown, Jira wiki markup, TSV, JSON, YAML, logs, diffs and code in Finder's Space-bar preview.<br>
  Excel and CSV files open in the MarkLook app with the same view. Light mode and dark mode for every type.
</p>

<p align="center">
  <img alt="macOS 13 or later" src="https://img.shields.io/badge/macOS-13%2B-111?logo=apple&logoColor=white">
  <img alt="Swift 5.9" src="https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white">
  <img alt="Quick Look extension" src="https://img.shields.io/badge/Quick%20Look-extension-0A84FF">
  <img alt="No runtime dependencies" src="https://img.shields.io/badge/runtime%20deps-cmark--gfm%20only-2ea44f">
</p>

---

## What it does

- **Reads Jira wiki markup.** It renders ticket bodies kept in `.md` files: `h2.` headings, `{{monospace}}`, `||tables||`, `{panel}`, `{noformat}`, mentions and `!images!`. It finds the format of each file by itself.
- **Shows tables as a spreadsheet.** TSV, CSV and XLSX files show a grid with sticky column headers, row numbers, number alignment and every sheet. Excel number formats (`#,##0.00`, `0.0%`, dates and times) are applied.
- **Colors code and data.** JSON is reformatted with its key order kept. JSONL, YAML, TOML, SQL, shell, Python, TypeScript and about 40 other types get color and line numbers.
- **Makes logs easy to scan.** Timestamps, `ERROR`, `WARN` and URLs are colored in `.log`, `.out`, `.err` and `.stderr` files, and in TSV cells.
- **Follows the system appearance.** Every view has a light theme and a dark theme.
- **Stays fast and local.** One small Swift renderer, no JavaScript and no network. A 2 MB file renders in well under a second.

## Supported files

| Group | Extensions | Space in Finder | Open With → MarkLook |
|---|---|:---:|:---:|
| Markdown and Jira | `md` `markdown` `mdx` `rmd` `qmd` `wiki` `jira` … | ✅ | ✅ |
| Tables | `tsv` `tab` | ✅ | ✅ |
| Tables | `csv` `xlsx` `xlsm` | macOS keeps its own preview | ✅ |
| JSON | `json` `jsonl` `ndjson` `geojson` `har` `jsonc` | ✅ | ✅ |
| Config | `yml` `yaml` `toml` `ini` `cfg` `conf` `env` `properties` | ✅ | ✅ |
| Code | `js` `jsx` `tsx` `cjs` `mjs` `py` `rb` `php` `go` `rs` `swift` `java` `kt` `c` `cpp` `cs` `sql` `sh` `zsh` `css` `scss` … | ✅ | ✅ |
| Code | `ts` | macOS treats `.ts` as video | ✅ |
| Logs and text | `log` `out` `err` `stderr` `stdout` `headers` `trace` | ✅ | ✅ |
| Logs and text | `txt` | macOS keeps its own preview | ✅ |
| Diffs | `diff` `patch` | ✅ | ✅ |

> [!NOTE]
> macOS sends `.csv`, `.xlsx`, `.txt` and `.ts` files to its own built-in previewers first. A third-party Quick Look extension cannot replace them. For these four types, right-click the file and choose **Open With → MarkLook**, or drag the file onto the MarkLook icon. See [Why some types open in the app](#why-some-types-open-in-the-app).

## Gallery

The content in each screenshot is MarkLook's real output for a file in [`docs/samples`](docs/samples). The window frame is an illustration. [`scripts/screenshots.sh`](scripts/screenshots.sh) makes all of them again.

### Jira wiki markup

<table><tr>
<td width="50%"><img src="docs/screenshots/jira-light.png" alt="Jira wiki markup, light"></td>
<td width="50%"><img src="docs/screenshots/jira-dark.png" alt="Jira wiki markup, dark"></td>
</tr></table>

### Markdown

<table><tr>
<td width="50%"><img src="docs/screenshots/markdown-light.png" alt="Markdown, light"></td>
<td width="50%"><img src="docs/screenshots/markdown-dark.png" alt="Markdown, dark"></td>
</tr></table>

### TSV

<table><tr>
<td width="50%"><img src="docs/screenshots/tsv-light.png" alt="TSV build log, light"></td>
<td width="50%"><img src="docs/screenshots/tsv-dark.png" alt="TSV build log, dark"></td>
</tr></table>

### Excel workbook (MarkLook app)

<table><tr>
<td width="50%"><img src="docs/screenshots/xlsx-light.png" alt="XLSX workbook, light"></td>
<td width="50%"><img src="docs/screenshots/xlsx-dark.png" alt="XLSX workbook, dark"></td>
</tr></table>

### CSV (MarkLook app)

<table><tr>
<td width="50%"><img src="docs/screenshots/csv-light.png" alt="CSV, light"></td>
<td width="50%"><img src="docs/screenshots/csv-dark.png" alt="CSV, dark"></td>
</tr></table>

### JSON

<table><tr>
<td width="50%"><img src="docs/screenshots/json-light.png" alt="JSON, light"></td>
<td width="50%"><img src="docs/screenshots/json-dark.png" alt="JSON, dark"></td>
</tr></table>

### JSON Lines

<table><tr>
<td width="50%"><img src="docs/screenshots/jsonl-light.png" alt="JSON Lines, light"></td>
<td width="50%"><img src="docs/screenshots/jsonl-dark.png" alt="JSON Lines, dark"></td>
</tr></table>

### YAML

<table><tr>
<td width="50%"><img src="docs/screenshots/yaml-light.png" alt="YAML, light"></td>
<td width="50%"><img src="docs/screenshots/yaml-dark.png" alt="YAML, dark"></td>
</tr></table>

### SQL

<table><tr>
<td width="50%"><img src="docs/screenshots/sql-light.png" alt="SQL, light"></td>
<td width="50%"><img src="docs/screenshots/sql-dark.png" alt="SQL, dark"></td>
</tr></table>

### Shell

<table><tr>
<td width="50%"><img src="docs/screenshots/shell-light.png" alt="Shell script, light"></td>
<td width="50%"><img src="docs/screenshots/shell-dark.png" alt="Shell script, dark"></td>
</tr></table>

### TypeScript (TSX)

<table><tr>
<td width="50%"><img src="docs/screenshots/tsx-light.png" alt="TSX, light"></td>
<td width="50%"><img src="docs/screenshots/tsx-dark.png" alt="TSX, dark"></td>
</tr></table>

### Python

<table><tr>
<td width="50%"><img src="docs/screenshots/python-light.png" alt="Python, light"></td>
<td width="50%"><img src="docs/screenshots/python-dark.png" alt="Python, dark"></td>
</tr></table>

### Diff

<table><tr>
<td width="50%"><img src="docs/screenshots/diff-light.png" alt="Diff, light"></td>
<td width="50%"><img src="docs/screenshots/diff-dark.png" alt="Diff, dark"></td>
</tr></table>

### Log

<table><tr>
<td width="50%"><img src="docs/screenshots/log-light.png" alt="Server log, light"></td>
<td width="50%"><img src="docs/screenshots/log-dark.png" alt="Server log, dark"></td>
</tr></table>

## Install

You need macOS 13 or later, Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and an Apple Development signing certificate.

```sh
git clone https://github.com/TerminalGravity/marklook.git
cd marklook
./scripts/install.sh
```

The script builds the app, copies it to `/Applications`, and turns on the Quick Look extension. It finds your team ID from your first valid Apple Development certificate. To use a different team, set `MARKLOOK_TEAM` first.

If a different Markdown preview still shows, turn it off:

1. Find its ID with `pluginkit -m -p com.apple.quicklook.preview`.
2. Run `pluginkit -e ignore -i <id>`.

## Use

- **Quick Look:** select a file in Finder and push Space.
- **MarkLook app:** right-click a file and choose **Open With → MarkLook**, or drag the file onto the app. Use the app for `.csv`, `.xlsx`, `.txt` and `.ts`. MarkLook does not change your default apps.

The footer of each preview shows only the extension name and version.

## Why some types open in the app

macOS has built-in previewers for some types, and Quick Look uses them before any third-party extension:

| Type | Built-in previewer |
|---|---|
| `.csv`, `.xlsx`, `.xlsm` | `Office.qlgenerator` (Apple's, not Microsoft's) |
| `.txt` | The built-in text view |
| `.ts` | The video player (`.ts` is an MPEG-2 transport stream for macOS) |

MarkLook declares these types. In tests on macOS 26, Quick Look still did not call the extension for them. macOS 15 and later removed third-party `.qlgenerator` plug-ins, and the Quick Look settings do not list the system previewers, so you cannot turn them off. More detail: [Eclectic Light: How Sequoia has changed QuickLook](https://eclecticlight.co/2024/10/31/how-sequoia-has-changed-quicklook-and-its-thumbnails/), [QLOmni notes](https://github.com/j-256/qlomni) and [Apple Developer Forums](https://developer.apple.com/forums/thread/731316).

## Settings (optional)

To show names for Jira mentions and to link issue keys such as `[ENG-41]`, make `~/.config/marklook/config.json`:

```json
{
  "jiraBaseURL": "https://example.atlassian.net",
  "people": { "<accountId>": "Ada Lovelace" }
}
```

Without this file, a mention shows as `@user` and an issue key stays as text. The file stays on your Mac. It is not part of the repository.

## Command line

The package also builds a `marklook` command that writes the same HTML:

```sh
swift build -c release
.build/release/marklook docs/samples/budget.xlsx -o budget.html   # any supported type
.build/release/marklook --detect notes/*.md                        # prints jira or markdown for each file
find ~/notes -name '*.json' | .build/release/marklook --check      # renders many files and reports the slowest
```

Options: `--jira` or `--markdown` sets the Markdown format, `--footer TEXT` adds a footer line, and `--config FILE` or `--no-config` sets the settings file.

## How it works

```
Finder (Space) ──► MarkLookPreview.appex ─┐
                                          ├─► MarkLookCore.renderFile(url, data) ──► one HTML page
Open With      ──► MarkLook.app (WebKit) ─┘
```

| Part | File |
|---|---|
| Type dispatch, size limits, binary check | [`Reader.swift`](Sources/MarkLookCore/Reader.swift) |
| Jira wiki markup | [`JiraRenderer.swift`](Sources/MarkLookCore/JiraRenderer.swift) |
| Jira or Markdown detection | [`Format.swift`](Sources/MarkLookCore/Format.swift) |
| Markdown (cmark-gfm) | [`MarkdownRenderer.swift`](Sources/MarkLookCore/MarkdownRenderer.swift) |
| TSV and CSV parsing, header detection | [`Delimited.swift`](Sources/MarkLookCore/Delimited.swift) |
| XLSX: ZIP reader, shared strings, styles, number formats | [`XLSX.swift`](Sources/MarkLookCore/XLSX.swift) |
| Spreadsheet grid | [`Grid.swift`](Sources/MarkLookCore/Grid.swift) |
| Code, JSON, log and diff coloring | [`Code.swift`](Sources/MarkLookCore/Code.swift) |
| Page template and both themes | [`Page.swift`](Sources/MarkLookCore/Page.swift) |

The XLSX reader uses Apple's Compression framework and `XMLParser`. It has no third-party dependency. The views show at most 5,000 rows for each table, 20,000 lines and 2 million characters, and they say when they cut a file.

## Development

```sh
swift test                  # 49 tests: Jira, Markdown, TSV/CSV, XLSX, JSON, code, logs, dispatch
./scripts/screenshots.sh    # renders docs/samples and takes the light and dark screenshots (needs agent-browser)
./scripts/install.sh        # builds and installs the app and the extension
uv run --with openpyxl scripts/make-xlsx-sample.py   # makes docs/samples/budget.xlsx again
```

## Remove

1. Delete `/Applications/MarkLook.app`.
2. Run `qlmanage -r`.
