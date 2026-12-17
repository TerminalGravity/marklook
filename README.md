<p align="center">
  <img src="docs/screenshots/hero.png" alt="MarkLook previews of a Jira ticket, a TSV build log and an Excel workbook, in light and dark mode" width="100%">
</p>

<h1 align="center">MarkLook</h1>

<p align="center">
  <b>Quick Look for the files you read every day.</b><br>
  Markdown, Jira wiki markup, Parquet, TSV, JSON, YAML, logs, diffs and code in Finder's Space-bar preview.<br>
  Push <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd> for the same view of Excel, CSV and every other type. Light mode and dark mode for every type.
</p>

<p align="center">
  <img alt="macOS 13 or later" src="https://img.shields.io/badge/macOS-13%2B-111?logo=apple&logoColor=white">
  <img alt="Swift 5.9" src="https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white">
  <img alt="Quick Look extension" src="https://img.shields.io/badge/Quick%20Look-extension-0A84FF">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue"></a>
</p>

---

## What it does

- **Reads Jira wiki markup.** It renders ticket bodies kept in `.md` files: `h2.` headings, `{{monospace}}`, `||tables||`, `{panel}`, `{noformat}`, mentions and `!images!`. It finds the format of each file by itself.
- **Previews Apache Parquet.** Select a `.parquet` file in Finder and press Space for a scrollable grid with row and column counts. Zoned timestamps display in UTC. Large previews show the first 1,000 rows, 64 columns or 20,000 cells, whichever limit comes first. Long values are shortened after 512 characters.
- **Shows tables as a spreadsheet.** TSV, CSV and XLSX files show a grid with sticky column headers, row numbers, number alignment and every sheet. Excel number formats (`#,##0.00`, `0.0%`, dates and times) are applied.
- **Colors code and data.** JSON is reformatted with its key order kept. JSONL, YAML, TOML, SQL, shell, Python, TypeScript and about 40 other types get color and line numbers.
- **Previews files that macOS shows only as an icon.** Dotfiles (`.gitignore`, `.zshrc`, `.env.production`), files with no extension (`Makefile`, `Dockerfile`, `LICENSE`, a `deploy` script with a shebang) and config copies such as `docker-compose.yml.example`. Other binary files are declined, so macOS shows its normal preview for them.
- **Reads any text encoding.** UTF-8, UTF-16 and UTF-32 with a byte order mark, Shift JIS, EUC-KR, GB 18030 and Windows-1252. Files larger than 4 MiB show their first 4 MiB and say so.
- **Makes logs easy to scan.** Timestamps, `ERROR`, `WARN` and URLs are colored in `.log`, `.out`, `.err` and `.stderr` files, and in TSV cells.
- **Peeks at any file with <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd>.** Select files in Finder and push the shortcut. A floating MarkLook panel opens for each file. Push Space or Esc to close it. This also works for `.csv`, `.xlsx`, `.txt` and `.ts`, which macOS keeps for its own Space preview.
- **Follows the system appearance.** Every view has a light theme and a dark theme.
- **Stays fast and local.** The Swift renderer uses bundled libraries and needs no network or JavaScript.

## Supported files

| Group | Extensions | Space in Finder | <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd> and Open With |
|---|---|:---:|:---:|
| Markdown and Jira | `md` `markdown` `mdx` `rmd` `qmd` `wiki` `jira` … | ✅ | ✅ |
| Tables | `parquet` | ✅ | ✅ |
| Tables | `tsv` `tab` | ✅ | ✅ |
| Tables | `csv` `xlsx` `xlsm` | macOS keeps its own preview | ✅ |
| JSON | `json` `jsonl` `ndjson` `geojson` `har` `jsonc` | ✅ | ✅ |
| Config | `yml` `yaml` `toml` `ini` `cfg` `conf` `env` `properties` | ✅ | ✅ |
| Code | `js` `jsx` `tsx` `cjs` `mjs` `py` `rb` `php` `go` `rs` `swift` `java` `kt` `c` `cpp` `cs` `sql` `sh` `zsh` `css` `scss` … | ✅ | ✅ |
| Code | `ts` | macOS treats `.ts` as video | ✅ |
| Docker, Make, Terraform | `Dockerfile` `Makefile` `tf` `tfvars` `hcl` | ✅ | ✅ |
| Dotfiles and no extension | `.gitignore` `.env*` `.zshrc` `.npmrc` `LICENSE`, shebang scripts | ✅ | ✅ |
| Role suffixes | `*.example` `*.sample` `*.local` `*.dev` `*.production` `*.staging` `*.test` `*.dist` | ✅ | ✅ |
| HTTP requests | `http` `rest` | ✅ | ✅ |
| Logs and text | `log` `out` `err` `stderr` `stdout` `headers` `trace` | ✅ | ✅ |
| Logs and text | `txt` | macOS keeps its own preview | ✅ |
| Diffs | `diff` `patch` | ✅ | ✅ |

> [!NOTE]
> macOS sends `.csv`, `.xlsx`, `.txt` and `.ts` files to its own built-in previewers first. A third-party Quick Look extension cannot replace them. For these four types, select the file and push <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd>, or choose **Open With → MarkLook**. See [Why some types use the shortcut](#why-some-types-use-the-shortcut).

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

### Excel workbook (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd> or Open With)

<table><tr>
<td width="50%"><img src="docs/screenshots/xlsx-light.png" alt="XLSX workbook, light"></td>
<td width="50%"><img src="docs/screenshots/xlsx-dark.png" alt="XLSX workbook, dark"></td>
</tr></table>

### CSV (<kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd> or Open With)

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

### Dockerfile (no extension)

<table><tr>
<td width="50%"><img src="docs/screenshots/dockerfile-light.png" alt="Dockerfile, light"></td>
<td width="50%"><img src="docs/screenshots/dockerfile-dark.png" alt="Dockerfile, dark"></td>
</tr></table>

### Terraform

<table><tr>
<td width="50%"><img src="docs/screenshots/terraform-light.png" alt="Terraform, light"></td>
<td width="50%"><img src="docs/screenshots/terraform-dark.png" alt="Terraform, dark"></td>
</tr></table>

### Dotfile (`.env.example`)

<table><tr>
<td width="50%"><img src="docs/screenshots/dotenv-light.png" alt=".env file, light"></td>
<td width="50%"><img src="docs/screenshots/dotenv-dark.png" alt=".env file, dark"></td>
</tr></table>

## Install

MarkLook requires macOS 13 or later. The default build uses Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and an Apple Development signing certificate.

```sh
git clone https://github.com/TerminalGravity/marklook.git
cd marklook
./scripts/install.sh
```

For a local build without a signing certificate or XcodeGen, run `./scripts/install.sh --local` with the Swift 6.4 command-line tools. This signs the app and extension ad hoc for this Mac. Both build paths download and verify pinned DuckDB static libraries during setup. No separate DuckDB installation is needed.

The script builds the app, copies it to `/Applications`, and turns on the Quick Look extension. The default build finds your team ID from your first valid Apple Development certificate. To use a different team, set `MARKLOOK_TEAM` first.

If a different Markdown preview still shows, turn it off:

1. Find its ID with `pluginkit -m -p com.apple.quicklook.preview`.
2. Run `pluginkit -e ignore -i <id>`.

## Use

- **Quick Look:** select a file in Finder and push Space.
- **Peek:** select one or more files in Finder and push <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd>. A floating panel opens for each file (eight at most). Push Space or Esc to close a panel. The same command is in the Finder menu: **Finder → Services → Preview in MarkLook**, and in the right-click menu under **Services** or **Quick Actions**.
- **Open With:** right-click a file and choose **Open With → MarkLook**, or drag the file onto the app. MarkLook does not change your default apps.

To change the shortcut, open **System Settings → Keyboard → Keyboard Shortcuts → Services → Files and Folders → Preview in MarkLook**.

The footer of each preview shows only the extension name and version.

## Why some types use the shortcut

macOS has built-in previewers for some types, and Quick Look uses them before any third-party extension:

| Type | Built-in previewer |
|---|---|
| `.csv`, `.xlsx`, `.xlsm` | `Office.qlgenerator` (Apple's, not Microsoft's) |
| `.txt` | The built-in text view |
| `.ts` | The video player (`.ts` is an MPEG-2 transport stream for macOS) |

MarkLook declares these types. In tests on macOS 26, Quick Look still did not call the extension for them. That is why the <kbd>⇧</kbd><kbd>⌘</kbd><kbd>E</kbd> service exists: it gives these files the same preview, one shortcut away. macOS 15 and later removed third-party `.qlgenerator` plug-ins, and the Quick Look settings do not list the system previewers, so you cannot turn them off. More detail: [Eclectic Light: How Sequoia has changed QuickLook](https://eclecticlight.co/2024/10/31/how-sequoia-has-changed-quicklook-and-its-thumbnails/), [QLOmni notes](https://github.com/j-256/qlomni) and [Apple Developer Forums](https://developer.apple.com/forums/thread/731316).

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
./scripts/prepare-duckdb.sh
swift build -c release
.build/release/marklook docs/samples/budget.xlsx -o budget.html   # any supported type
.build/release/marklook --detect notes/*.md                        # prints jira or markdown for each file
find ~/notes -name '*.json' | .build/release/marklook --check      # renders many files and reports the slowest
```

Options: `--jira` or `--markdown` sets the Markdown format, `--footer TEXT` adds a footer line, and `--config FILE` or `--no-config` sets the settings file.

## How it works

```
Finder (Space)    ──► MarkLookPreview.appex ──────────┐
Finder (⇧⌘E)      ──► MarkLook.app service ─► panel ──┼─► MarkLookCore.renderFile(url, data) ──► one HTML page
Open With         ──► MarkLook.app document window ───┘
```

| Part | File |
|---|---|
| Type dispatch, file names, role suffixes, encodings, binary check, size limits | [`Reader.swift`](Sources/MarkLookCore/Reader.swift) |
| Supported extensions (one list feeds every plist through `scripts/sync-types.sh`) | [`Supported.swift`](Sources/MarkLookCore/Supported.swift) |
| Jira wiki markup | [`JiraRenderer.swift`](Sources/MarkLookCore/JiraRenderer.swift) |
| Jira or Markdown detection | [`Format.swift`](Sources/MarkLookCore/Format.swift) |
| Markdown (cmark-gfm) | [`MarkdownRenderer.swift`](Sources/MarkLookCore/MarkdownRenderer.swift) |
| Parquet, read directly by URL with DuckDB | [`Parquet.swift`](Sources/MarkLookCore/Parquet.swift) |
| TSV and CSV parsing, header detection | [`Delimited.swift`](Sources/MarkLookCore/Delimited.swift) |
| XLSX: ZIP reader, shared strings, styles, number formats | [`XLSX.swift`](Sources/MarkLookCore/XLSX.swift) |
| Spreadsheet grid | [`Grid.swift`](Sources/MarkLookCore/Grid.swift) |
| Code, JSON, log and diff coloring | [`Code.swift`](Sources/MarkLookCore/Code.swift) |
| Page template and both themes | [`Page.swift`](Sources/MarkLookCore/Page.swift) |

The extension also claims the broad types `public.data`, `public.content` and `public.unix-executable`, so Quick Look calls it for dotfiles and files with no extension. For those files, it reads the first 8 KiB. A NUL byte, or more than 30% unexpected control bytes, makes it decline the file, and macOS shows its normal preview.

The XLSX reader uses Apple's Compression framework and `XMLParser`. It has no third-party dependency. The views show at most 5,000 rows for each table, 20,000 lines and 2 million characters, and they say when they cut a file.

## Development

```sh
./scripts/prepare-duckdb.sh # prepares the local XCFramework before SwiftPM resolves the package
swift test
./scripts/sync-types.sh     # rewrites the content-type lists in project.yml from Supported.swift
./scripts/screenshots.sh    # renders docs/samples and takes the light and dark screenshots (needs agent-browser)
./scripts/install.sh        # builds and installs the app and the extension
uv run --with openpyxl scripts/make-xlsx-sample.py   # makes docs/samples/budget.xlsx again
```

## Remove

1. Delete `/Applications/MarkLook.app`.
2. Run `qlmanage -r`.

## Acknowledgements

- [QLOmni](https://github.com/j-256/qlomni) documented how Quick Look routes broad types, the binary screen, role suffixes and the encoding fallbacks. MarkLook applies the same findings.
- [cmark-gfm](https://github.com/swiftlang/swift-cmark) renders the Markdown.
- [DuckDB](https://github.com/duckdb/duckdb) reads Parquet files. Its [license](App/DuckDB-LICENSE.txt) ships with the app.

## License

[MIT](LICENSE)
