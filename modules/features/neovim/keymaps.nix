{
  flake.modules.generic.neovim.extraConfigLua = ''
    do
      local function map(keys, action, desc, mode)
        vim.keymap.set(mode or "n", keys, action, { silent = true, desc = desc })
      end

      map("<C-h>", "<C-w>h", "Focus left split")
      map("<C-j>", "<C-w>j", "Focus lower split")
      map("<C-k>", "<C-w>k", "Focus upper split")
      map("<C-l>", "<C-w>l", "Focus right split")

      local function root()
        return vim.fs.root(0, ".git") or vim.fs.root(vim.fn.getcwd(), ".git") or vim.fn.getcwd()
      end

      map("<leader>e", function() Snacks.explorer({ cwd = root() }) end, "Explorer (root)")
      map("<leader>E", function() Snacks.explorer({ cwd = vim.fn.getcwd() }) end, "Explorer (cwd)")
      map("<leader>fe", Snacks.explorer.reveal, "Reveal current file")
      local function files() Snacks.picker.files({ cwd = root() }) end
      local function grep() Snacks.picker.grep({ cwd = root() }) end
      map("<leader>ff", files, "Find files (root)")
      map("<leader>fF", Snacks.picker.files, "Find files (cwd)")
      map("<leader>sg", grep, "Grep (root)")
      map("<leader>sG", Snacks.picker.grep, "Grep (cwd)")
      map("<leader>fr", Snacks.picker.recent, "Recent files")
      map("<leader>fc", function() Snacks.picker.files({ cwd = "${./.}" }) end, "Editor configuration")
      map("<leader><space>", files, "Find files (root)")
      map("<leader>/", grep, "Grep (root)")
      map("<leader>,", Snacks.picker.buffers, "Buffers")
      map("<leader>qs", function() require("persistence").load() end, "Restore session")
      map("<leader>sd", Snacks.picker.diagnostics, "Diagnostics")
      map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
      map("<leader>cr", vim.lsp.buf.rename, "Rename")
      map("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
      map("gd", Snacks.picker.lsp_definitions, "Definition")
      map("gr", Snacks.picker.lsp_references, "References")
      map("gI", Snacks.picker.lsp_implementations, "Implementation")
      map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
      map("<leader>lr", "<cmd>lsp restart<cr>", "Restart LSP")
      map("<leader>zig", "<cmd>lsp restart<cr>", "Restart LSP")

      local harpoon = require("harpoon")
      map("<leader>H", function() harpoon:list():add() end, "Harpoon file")
      map("<leader>h", function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, "Harpoon menu")
      for i = 1, 9 do
        map("<leader>" .. i, function() harpoon:list():select(i) end, "Harpoon file " .. i)
      end

      map("gsn", "<cmd>lua MiniSurround.update_n_lines()<cr>", "Set surround search lines")

      map("J", ":m '>+1<CR>gv=gv", "Move down", "v")
      map("K", ":m '<-2<CR>gv=gv", "Move up", "v")
      map("J", "mzJ`z", "Join lines")
      for _, key in ipairs({ "<C-d>", "<C-u>", "{", "}" }) do
        map(key, key .. "zz", "Move and center")
      end
      map("n", "nzzzv", "Next match")
      map("N", "Nzzzv", "Previous match")
      map("<leader>p", '"_dP', "Paste without yanking", "x")
      map("<leader>y", '"+y', "Yank to clipboard", { "n", "v" })
      map("<leader>Y", '"+Y', "Yank line to clipboard")
      map("<leader>d", '"_d', "Delete without yanking", { "n", "v" })
    end
  '';
}
