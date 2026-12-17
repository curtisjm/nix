{
  flake.modules.generic.neovim = {
    plugins.conform-nvim = {
      enable = true;
      settings = {
        # Equal priority lets a local dotfile outrank a non-hidden file above the repo.
        formatters.rustfmt.cwd.__raw = ''
          function(_, ctx) return vim.fs.root(ctx.dirname, { { "rustfmt.toml", ".rustfmt.toml" } }) end
        '';
        formatters.stylua.cwd.__raw = ''
          function(_, ctx) return vim.fs.root(ctx.dirname, { { "stylua.toml", ".stylua.toml" } }) end
        '';
        formatters_by_ft = {
          typescript = [ "prettier" ];
          typescriptreact = [ "prettier" ];
          javascript = [ "prettier" ];
          javascriptreact = [ "prettier" ];
          markdown = [ "prettier" ];
          json = [ "prettier" ];
          jsonc = [ "prettier" ];
          yaml = [ "prettier" ];
          python = [ "ruff_format" ];
          nix = [ "nixfmt" ];
          lua = [ "stylua" ];
          sh = [ "shfmt" ];
          bash = [ "shfmt" ];
          toml = [ "taplo" ];
          c = [ "clang-format" ];
          cpp = [ "clang-format" ];
          go = [ "gofumpt" ];
          rust = [ "rustfmt" ];
          r = [ "styler" ];
          tex = [ "latexindent" ];
        };
      };
    };
    extraConfigLua = ''
      do
        local conform = require("conform")
        local function configured(buf)
          local root = vim.fs.root(buf, ".git")
          if not root then return false end
          local name = conform.list_formatters_for_buffer(buf)[1]
          if name == "prettier" or name == "rustfmt" or name == "stylua" then
            -- These Conform adapters set cwd only for their own config files.
            local dir = conform.get_formatter_info(name, buf).cwd
            return dir and vim.fs.relpath(root, dir) ~= nil
          end
          local files = ({
            ["clang-format"] = { ".clang-format", "_clang-format" },
            ruff_format = { "ruff.toml", ".ruff.toml", "pyproject.toml" },
            taplo = { "taplo.toml", ".taplo.toml" },
          })[name]
          if not files then return false end
          local path = vim.fs.find(files, {
            path = vim.fs.dirname(vim.api.nvim_buf_get_name(buf)), upward = true,
            stop = vim.fs.dirname(root), type = "file",
          })[1]
          if not path then return false end
          if name == "clang-format" then return true end
          local section = name == "taplo" and "formatting" or
            (vim.fs.basename(path) == "pyproject.toml" and "tool.ruff.format" or "format")
          for _, line in ipairs(vim.fn.readfile(path)) do
            if line:match("^%s*%[([^%]]+)%]") == section then return true end
          end
          return false
        end

        local function format(buf)
          conform.format({ bufnr = buf, timeout_ms = 3000, lsp_format = "never" })
        end
        vim.api.nvim_create_autocmd("BufWritePre", {
          callback = function(ev)
            if vim.bo[ev.buf].buftype == "" and configured(ev.buf) then format(ev.buf) end
          end,
        })
        vim.keymap.set("n", "<leader>cf", function() format(0) end, { desc = "Format buffer" })
      end
    '';
  };
}
