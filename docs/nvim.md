# Standalone Neovim (`dotvim`)

Run `nix run .#nvim -- .` from this checkout, or `nix run '/absolute/path/to/dotfiles#nvim' -- .`
from another project. `nix shell .#nvim` puts `nvim` on the current shell's `PATH`. Neither command
installs the editor into your profile. `NVIM_APPNAME=dotvim` isolates the wrapper's config, history,
undo files and caches from `nvim`.

Home Manager exposes distro settings under `my.neovim.distros`. Non-minimal hosts enable both
editors and use `default = "lazyvim"`: `nvim` loads LazyVim from `$XDG_CONFIG_HOME/nvim`, and
`dotvim` runs the standalone wrapper. Minimal hosts that enable Neovim use only dotvim with
`default = "dotvim"`, so both commands launch the wrapper. Set `default = null` for plain `nvim`.
When LazyVim is enabled but isn't the default, it lives under `$XDG_CONFIG_HOME/lazyvim`; start it
with `NVIM_APPNAME=lazyvim nvim`. Changing the default does not migrate existing Neovim state.

[`wrappers/nvim/default.nix`](../wrappers/nvim/default.nix) pins the packages through the flake.
[`config/init.lua`](../wrappers/nvim/config/init.lua) configures the pinned nightly. There is no
plugin manager, first-launch installation or parser download. The theme is nightly's bundled
`catppuccin`; completion menus and floating windows use rounded borders. With `cmdheight=0`, UI2
shows the command line only when needed. The statusline shows the path, mode, pending keys and
diagnostics. Short messages float and expire; listings go to the pager. Use `:messages` for history,
`g<` for the last command's output, or `<CR>` after collapsed output. `q` closes the pager.

## Everyday workflow

`<leader>` is Space. `:map <Space>` lists the leader mappings.

| Task                     | Command / keys                                                                                                                                                                                           |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Find files / search text | `<leader>ff` / `<leader>fg` for fuzzy pickers with preview. Native alternatives: `:find flknix<Tab>` and `:grep! needle .` then `:copen`.                                                                |
| Browse or revisit files  | `<leader>e` opens nightly's directory buffer (`<CR>` opens, `-` goes up, `a` opens a vertical split). `<leader>fb` searches buffers and `<leader>fr` searches recent files.                              |
| Complete text            | `<Tab>` / `<S-Tab>` choose a suggestion, `<CR>` accepts the selected one. `<C-x><C-f>` completes paths. LSP suggests on server-defined trigger characters; use `<C-Space>` to request it manually.       |
| Expand a snippet         | LSP snippets expand through `vim.snippet`. In Insert mode, `<C-j>` offers the shared JSON snippets for C++, JSON, Nix and TypeScript/TSX. `<Tab>` / `<S-Tab>` jump through placeholders.                 |
| Edit structurally        | `gcc` comments a line. Visual `an` / `in` and `]n` / `[n` work on Tree-sitter nodes; `za` toggles a fold. `sa`, `sd`, `sr` add, delete and replace surrounds.                                            |
| Navigate code            | `K` hover, `grr` references, `grn` rename, `gra` actions, `<leader>ls` document symbols, `<leader>lh` clangd source/header.                                                                              |
| Inspect diagnostics      | `]d` / `[d` jump; `<leader>ld` shows the message, `<leader>lq` sends diagnostics to quickfix. `<leader>q` opens quickfix; `]q` / `[q` move through it.                                                   |
| Format                   | `:Format` / `<leader>lf` formats the current buffer asynchronously. No autoformat on save.                                                                                                               |
| Git and undo             | `<leader>gs` lists Git changes; `]h` / `[h` navigate, `<leader>gp` previews, `<leader>ga` stages, `<leader>gr` resets and `<leader>gb` shows blame. `:vert diffsplit {file}` and `:Undotree` are native. |
| Build / run tests        | Use `:compiler pytest`, `:compiler cargo`, etc. to set up `:make!`; `:copen` shows errors. Use `:terminal` for interactive runners.                                                                      |
| Debug                    | `<F5>` starts/continues, `<F10>` steps over, `<F11>` steps in and `<S-F11>` steps out. `<leader>db` toggles a breakpoint, `<leader>dr` opens the REPL and `<leader>dq` terminates.                       |

Search starts from `:pwd`, not an inferred project root. Use `:lcd {repo}` to scope it. The native
`:find` and `:grep` include dotfiles but skip `.git` and ignored files. They do not read
`RIPGREP_CONFIG_PATH`. `:find` scans on demand with a two-second limit. Quote `:grep` patterns
containing whitespace or shell metacharacters. Use `:edit {path}` to create a file. Tree-sitter
highlighting and folds skip buffers larger than 1 MiB or 20,000 lines, leaving ordinary ftplugins
available.

## Language tools and optional features

- **Bundled:** `nixd`, `lua-language-server`, `nixfmt`, StyLua, Git, ripgrep and fzf. Nix supplies
  parser binaries and queries. Highlighting, folds, syntax-node selection, LSP, diagnostics and
  snippets are native. Only the server definitions/helpers from `nvim-lspconfig` are on the runtime
  path; its plugin script is not sourced.
- **From the project environment:** Servers such as `clangd`, `rust-analyzer`, `gopls`, `ruff`, and
  `pyright-langserver` are enabled if present on `PATH` when Neovim starts. Node-based servers such
  as `typescript-language-server` can also use executables in the workspace's `node_modules/.bin`.
  Use this with trusted workspaces, since the editor can launch their installed tooling. The
  complete list is in [`lsp.lua`](../wrappers/nvim/config/lua/dot/config/lsp.lua). Use
  `:checkhealth vim.lsp` to see which clients are active. Conform uses available formatters (e.g.
  project Prettier or Ruff) and falls back to native LSP formatting when an external formatter is
  unavailable.
- **Plugins kept for gaps in nightly:** fzf-lua for interactive fuzzy search and previews, gitsigns
  for live hunks and staging, mini.ai/surround/pairs for editing, Conform for external formatters,
  and nvim-dap for adapter-based debugging. The picker, formatter and debugger load on use. Gitsigns
  loads on the first file in a Git repo; mini.pairs loads on first Insert entry.
- **Debug adapters:** Supply `lldb-dap` (C/C++/Rust/Zig; build your executable with debug info),
  `debugpy-adapter` (Python current file), or `dlv` (Go current package) on `PATH`. For other
  adapters, configure nvim-dap separately.

This covers the main editing loop, not every LazyVim extra. Copilot/Sidekick, vault integrations,
LuaSnip-specific Lua templates, nearest-test integrations, and specialized C++/R/Lean tooling stay
in LazyVim. Markdown uses the native editor view rather than a rendering plugin.

## Build and startup

```sh
nix build --no-link .#nvim
```

On the aarch64-darwin host with the same nightly (`7fea6d0`), median `--startuptime` to
`NVIM STARTED` across 10 warm runs (`--headless -i NONE`, same fixture) was:

| Startup                                       | Previous wrapper | Current wrapper | Installed LazyVim |
| --------------------------------------------- | ---------------: | --------------: | ----------------: |
| No arguments                                  |          15.4 ms |         19.3 ms |           40.9 ms |
| Open a small Lua file in a temporary Git repo |          22.3 ms |         34.4 ms |           87.9 ms |

This measures startup, not time for background LSP indexing or the first use of optional tools.
