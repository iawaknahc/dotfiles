-- On 2025-06-24, I tried neovim 0.11 :h lsp-completion
-- The autocomplete without configuration depends on the language server's triggerCharacters.
-- It is very common that you hit backspace to delete some characters, and expect the completion to continues.
-- This is not possible out-of-the-box.
-- Thus, an autocompletion plugin is still needed to fill this gap.
--
-- ---@type table<integer, string>
-- local kind_int_to_string = {}
-- for string_, int_ in pairs(vim.lsp.protocol.CompletionItemKind) do
--   kind_int_to_string[int_] = string_
-- end
--
-- vim.lsp.config("*", {
--   on_attach = function(client, bufnr)
--     if client:supports_method("textDocument/completion") then
--       vim.lsp.completion.enable(true, client.id, bufnr, {
--         autotrigger = true,
--
--         -- https://github.com/neovim/neovim/blob/v0.11.2/runtime/lua/vim/lsp/completion.lua#L328
--         ---@param item lsp.CompletionItem
--         ---@return table :h complete-items
--         convert = function(item)
--           return {
--             abbr = item.label:gsub("%b()", ""),
--             -- Use catppuccin integration with blink.cmp to do highlight.
--             -- https://github.com/catppuccin/nvim/blob/v1.10.0/lua/catppuccin/groups/integrations/blink_cmp.lua
--             abbr_hlgroup = "BlinkCmpLabel",
--             kind_hlgroup = "BlinkCmpKind" .. (kind_int_to_string[item.kind] or "Unknown"),
--           }
--         end,
--       })
--     end
--   end,
-- })
--

-- It was observed that when a LuaSnip snippet is expanded,
-- the beancount-language-server will crash with
-- panicked at beancount-language-server-1.9.2-vendor/source-registry-0/ropey-1.6.1/src/rope.rs:764:41:
-- called `Result::unwrap()` on an `Err` value: Line index out of bounds
vim.lsp.config("beancount", {
  flags = {
    allow_incremental_sync = false,
  },
})
vim.lsp.enable("beancount")

-- Language servers that should always run.
vim.lsp.enable("harper_ls")
vim.lsp.enable("typos_lsp")

-- Language servers that correspond to a specific filetype.
vim.lsp.enable("cssls")
vim.lsp.enable("dartls")
vim.lsp.enable("emmylua_ls")
vim.lsp.enable("fennel_ls")
vim.lsp.enable("fish_lsp")
vim.lsp.enable("gopls")
vim.lsp.enable("html")
vim.lsp.enable("jdtls")
vim.lsp.enable("jsonls")
vim.lsp.enable("nixd")
vim.lsp.enable("nushell")
vim.lsp.enable("rumdl")
vim.lsp.enable("rust_analyzer")
vim.lsp.enable("tombi")
vim.lsp.enable("tsgo")
vim.lsp.enable("yamlls")
vim.lsp.enable("zls")
-- Since I installed and enabled these 4 LSP servers, I noticed a lag when
-- a Python file edited in a vertical split.
-- I did some bisects and found that the minimal reproducible configuration is just basedpyright or pyright itself.
-- So it does not relate to multiple LSP servers running on the same buffer.
-- vim.lsp.enable("basedpyright")
-- vim.lsp.enable("pyright")
vim.lsp.enable("pyrefly")
vim.lsp.enable("ty")

-- Language servers that correspond to a number of filetypes.
vim.lsp.enable("tailwindcss")

-- Language servers that correspond to a specific filetype in a specific environment.
vim.lsp.enable("denols")

-- Language servers that should run alongside with a main language server.
vim.lsp.enable("eslint")
vim.lsp.enable("ruff")

local group = vim.api.nvim_create_augroup("MyLSP", { clear = true })
local function format_on_save(lsp_name, pattern)
  vim.api.nvim_create_autocmd("BufWritePre", {
    group = group,
    pattern = pattern,
    callback = function(ev)
      local clients = vim.lsp.get_clients({ name = lsp_name, bufnr = ev.buf })
      if #clients == 1 then
        vim.lsp.buf.format({ bufnr = ev.buf, client = clients[1].id, timeout_ms = 1000 })
      end
    end,
  })
end

format_on_save("dartls", "*.dart")
format_on_save("fish_lsp", "*.fish")
format_on_save("gopls", "*.go,go.mod,go.sum,go.work,go.work.sum")
format_on_save("nixd", "*.nix")
format_on_save("rumdl", "*.md")
format_on_save("rust_analyzer", "*.rs")
format_on_save("tombi", "*.toml")
format_on_save("zls", "*.zig")
