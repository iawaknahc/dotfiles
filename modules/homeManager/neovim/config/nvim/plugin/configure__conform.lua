local prettier = { "prettierd", "prettier", stop_after_first = true }
require("conform").setup({
  formatters = {
    ["bean-trim.py"] = {
      command = "bean-trim.py",
      stdin = true,
    },
  },
  format_on_save = {},
  formatters_by_ft = {
    -- Organize imports appears as a code action,
    -- which cannot be applied synchronously in BufPreWrite.
    -- So we stick with using conform.nvim
    python = { "ruff_organize_imports", "ruff_format" },
    fennel = { "fnlfmt" },
    javascript = prettier,
    javascriptreact = prettier,
    typescript = prettier,
    typescriptreact = prettier,
    css = prettier,
    -- One caveat of using cljfmt to format Hy is that f-string `f""` will be formatted to `f ""`, thus broken.
    -- One caveat of using cljfmt to format Elisp is that the comma in backtick quote forms will be deleted.
    swift = { "swiftformat" },
    nu = { "nufmt" },
    beancount = { "bean-format", "bean-trim.py" },
    -- FIXME: Stylua, when running as an LSP server, behaves differently from running as a CLI command.
    -- Since our Git hooks run the CLI version of Stylua, we use Stylua via CLI.
    -- See https://github.com/JohnnyMorganz/StyLua/issues/1122
    lua = { "stylua" },
    sh = { "shfmt" },
  },
})
