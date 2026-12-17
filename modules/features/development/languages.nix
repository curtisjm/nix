{
  flake.modules.homeManager.developmentTools =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        nodejs
        pnpm
        bun
        typescript
        typescript-language-server
        eslint
        prettier
        vscode-langservers-extracted
        yaml-language-server
        taplo
        marksman
        markdownlint-cli2

        python3
        uv
        pyright
        ruff

        nixd
        nixfmt
        statix
        deadnix
        lua
        lua-language-server
        stylua
        bash-language-server
        shellcheck
        shfmt

        stdenv.cc
        clang-tools
        cmake
        gnumake
        pkg-config

        go
        gopls
        gofumpt
        golangci-lint

        (rWrapper.override {
          packages = with rPackages; [
            languageserver
            lintr
            styler
          ];
        })

        texlab
        (texliveSmall.withPackages (tex: [
          tex.latexmk
          tex.latexindent
          tex.chktex
        ]))

        jre_headless
        (tlaplus.override { jre8 = jre_headless; })
      ];
    };
}
