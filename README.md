# MarkLook

MarkLook is a Quick Look preview for Markdown files on macOS. It also renders **Jira wiki markup** that is kept in `.md` files, for example a ticket body copied from Jira.

Select a `.md` file in Finder and push Space. MarkLook finds the format of each file and renders it:

- **Jira wiki markup:** `h2.` headings, `{{monospace}}`, `*bold*`, `_italic_`, `#` and `*` lists, `||tables||`, `{noformat}`, `{code}`, `{panel}`, `{quote}`, `{color}`, `[text|url]` links, `[~accountid:…]` mentions, `!image.png!` and `(/)` icons.
- **Markdown:** GitHub rules (cmark-gfm): tables, task lists, fenced code, footnotes and YAML front matter.
- **Mixed files:** a Markdown `# Title` line, `## Heading`, `> quote` or backticks in a Jira file also render.

The preview follows the system light or dark appearance. Local images next to the file (or in an `evidence/` folder above it) show in the preview. The footer shows only the extension name and version.

## Screenshots

The screenshots show the HTML that the extension gives to Quick Look, opened in a browser. The source files are in [`docs/samples`](docs/samples).

| Jira wiki markup | Jira wiki markup, dark |
|---|---|
| ![Jira wiki markup in light mode](docs/screenshots/jira-light.png) | ![Jira wiki markup in dark mode](docs/screenshots/jira-dark.png) |

| Markdown |
|---|
| ![Markdown with front matter, task list, table and footnote](docs/screenshots/markdown-light.png) |

## Install

You need macOS 13 or later, Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and an Apple Development signing certificate.

1. Clone this repository.
2. Run `./scripts/install.sh`. The script finds your team ID from your first valid Apple Development certificate. To use a different team, set `MARKLOOK_TEAM` first.
3. Select a `.md` file in Finder and push Space.

If a different Markdown preview shows, turn it off. Find its ID with `pluginkit -m -p com.apple.quicklook.preview`, then run `pluginkit -e ignore -i <id>`.

## Settings (optional)

To show names for Jira mentions and to link issue keys such as `[ENG-41]`, make `~/.config/marklook/config.json`:

```json
{
  "jiraBaseURL": "https://example.atlassian.net",
  "people": { "<accountId>": "Ada Lovelace" }
}
```

Without this file, a mention shows as `@user` and an issue key stays as text.

## Command line

The package also builds a `marklook` command that writes the same HTML:

```sh
swift build -c release
.build/release/marklook docs/samples/sample-ticket.md -o out.html
.build/release/marklook --detect notes/*.md   # prints jira or markdown for each file
```

Options: `--jira` or `--markdown` sets the format, `--footer TEXT` adds a footer line, `--config FILE` or `--no-config` sets the settings file.

## How the format is found

`FormatDetector` counts signals in each line. Jira signals are `h2.` headings, `{noformat}` and `{panel}` blocks, `||` table rows, `{{…}}`, `[~accountid:…]` and `[text|url]` links. Markdown signals are `##` headings, fenced code, `[text](url)` links, table separator rows and backticks. A second `# ` line counts as a Jira list item. The format with the higher score wins. A tie goes to Markdown.

## Tests

```sh
swift test
```

## Remove

1. Delete `/Applications/MarkLook.app`.
2. Run `qlmanage -r`.
