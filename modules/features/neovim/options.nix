{
  flake.modules.generic.neovim = {
    enableMan = false;
    globals = {
      mapleader = " ";
      maplocalleader = "\\";
    };
    opts = {
      number = true;
      relativenumber = true;
      cursorline = true;
      cursorlineopt = "number";
      scrolloff = 8;
      signcolumn = "yes";
      updatetime = 50;
      tabstop = 4;
      softtabstop = 4;
      shiftwidth = 4;
      expandtab = true;
      wrap = false;
      splitbelow = true;
      splitright = true;
      virtualedit = "block";
      inccommand = "split";
      ignorecase = true;
      smartcase = true;
      termguicolors = true;
      undofile = true;
      laststatus = 3;
      showmode = false;
    };
    diagnostic.settings = {
      virtual_text = true;
      severity_sort = true;
      underline = true;
    };
    extraConfigLuaPre = ''
      vim.opt.isfname:append("@-@")
      local console = vim.fn.has("linux") == 1 and not vim.env.WAYLAND_DISPLAY
          if vim.env.SSH_CONNECTION or vim.env.SSH_TTY or console then
        local osc52 = require("vim.ui.clipboard.osc52")
        local function paste()
          return vim.fn.getreg('"', 1, true), vim.fn.getregtype('"')
        end
        vim.g.clipboard = {
          name = "OSC 52",
          copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
          paste = { ["+"] = paste, ["*"] = paste },
        }
      else
        vim.opt.clipboard = "unnamedplus"
      end
    '';
  };
}
