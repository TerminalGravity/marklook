import UniformTypeIdentifiers

public enum Supported {
    /// File extensions that MarkLook renders. Quick Look keeps some of them (csv, xlsx, txt, ts) for its built-in previews;
    /// the MarkLook app opens those.
    public static let extensions: [String] = [
        "md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdtxt", "rmd", "qmd", "mdx", "wiki", "jira",
        "txt", "text", "log", "out", "err", "stderr", "stdout", "headers", "trace",
        "tsv", "tab", "csv", "xlsx", "xlsm", "parquet",
        "json", "jsonl", "ndjson", "geojson", "har", "webmanifest", "jsonc",
        "diff", "patch",
        "js", "mjs", "cjs", "jsx", "ts", "tsx", "cts", "swift", "go", "rs", "java", "kt", "c", "h", "cc", "cpp", "hpp", "m",
        "cs", "scala", "dart", "gradle", "groovy", "php", "py", "pyi", "rb", "sh", "bash", "zsh", "command", "sql",
        "css", "scss", "less", "yml", "yaml", "toml", "ini", "cfg", "conf", "env", "properties", "editorconfig",
        "tf", "tfvars", "hcl", "http", "rest", "mk",
        "example", "sample", "local", "development", "dev", "production", "prod", "staging", "test", "dist", "template", "tmpl",
    ]

    public static var contentTypes: [UTType] {
        var seen = Set<String>()
        var out: [UTType] = []
        for ext in extensions {
            guard let t = UTType(filenameExtension: ext), seen.insert(t.identifier).inserted else { continue }
            out.append(t)
        }
        for t in [UTType.plainText, .sourceCode, .script, .delimitedText, .json] where seen.insert(t.identifier).inserted {
            out.append(t)
        }
        return out
    }
}
