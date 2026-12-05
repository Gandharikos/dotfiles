inputs:
{ wlib, pkgs, ... }:
{
  imports = [ wlib.wrapperModules.neovim ];

  package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.neovim;
  settings.config_directory = ./config;
  runtimePkgs = with pkgs; [
    ripgrep
    fzf
    gitMinimal
    nixd
    lua-language-server
    nixfmt
    stylua
  ];

  specs = with pkgs.vimPlugins; {
    # Only parser binaries and queries; Neovim owns highlighting, folds and selection.
    syntax = pkgs.symlinkJoin {
      name = "dotvim-syntax";
      paths = [
        "${nvim-treesitter}/runtime"
      ]
      ++ (with nvim-treesitter.parsers; [
        bash
        cpp
        css
        dockerfile
        go
        gomod
        html
        java
        javascript
        jsdoc
        json
        json5
        latex
        make
        nix
        python
        r
        rust
        scss
        toml
        tsx
        typescript
        typst
        yaml
        zig
      ]);
    };
    # Server definitions for vim.lsp.config, without sourcing plugin/lspconfig.lua.
    servers = pkgs.runCommand "dotvim-lsp-configs" { } ''
      mkdir -p "$out"
      ln -s ${nvim-lspconfig}/lsp ${nvim-lspconfig}/lua "$out/"
    '';
    snippets = pkgs.linkFarm "dotvim-snippets" {
      "snippets/cpp.json" = ../../config/nvim/snippets/cpp/algorithm.json;
      "snippets/json.json" = ../../config/nvim/snippets/json.json;
      "snippets/nix.json" = ../../config/nvim/snippets/nix.json;
      "snippets/typescript.json" = ../../config/nvim/snippets/typescript.json;
    };
    editing = mini-nvim;
    onDemand = {
      lazy = true;
      data = [
        fzf-lua
        gitsigns-nvim
        conform-nvim
        nvim-dap
      ];
    };
  };

  # No remote plugins: don't ship their language runtimes.
  hosts.python3.nvim-host.enable = false;
  hosts.node.nvim-host.enable = false;
  hosts.ruby.nvim-host.enable = false;
  env.NVIM_APPNAME = "dotvim";
}
