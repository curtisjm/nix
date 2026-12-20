{
  flake.modules.generic.neovim =
    { lib, config, ... }:
    let
      fromPath = {
        enable = true;
        package = null;
      };
    in
    {
      plugins = {
        treesitter = {
          enable = true;
          highlight.enable = true;
          highlight.disable = [ "latex" ];
          grammarPackages = with config.plugins.treesitter.package.builtGrammars; [
            typescript
            tsx
            javascript
            python
            nix
            lua
            bash
            markdown
            markdown_inline
            json
            yaml
            toml
            c
            cpp
            go
            gomod
            rust
            r
            latex
          ];
        };
        lspconfig.enable = true;
        vimtex = {
          enable = true;
          texlivePackage = null;
          xdotoolPackage = null;
          settings.mappings_disable.n = [ "K" ];
        };
      };
      lsp.servers = lib.genAttrs [
        "ts_ls"
        "pyright"
        "ruff"
        "nixd"
        "lua_ls"
        "bashls"
        "marksman"
        "jsonls"
        "yamlls"
        "taplo"
        "clangd"
        "gopls"
        "rust_analyzer"
        "r_language_server"
        "texlab"
      ] (_: fromPath);
      globals.tex_flavor = "latex";
      extraConfigLua = ''
        vim.g.vimtex_quickfix_method = vim.fn.executable("pplatex") == 1 and "pplatex" or "latexlog"
        if not vim.env.SSH_CONNECTION and vim.fn.isdirectory("/Applications/Skim.app") == 1 then
          vim.g.vimtex_view_method = "skim"
        elseif (vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY) and vim.fn.executable("zathura") == 1 then
          vim.g.vimtex_view_method = "zathura_simple"
        else
          vim.g.vimtex_view_enabled = 0
        end
      '';
    };
}
