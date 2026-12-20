local function check()
  assert(vim.v.errmsg == "", vim.v.errmsg)
  local fn, api = vim.fn, vim.api
  vim.o.lines, vim.o.columns = 45, 150
  assert(vim.g.clipboard.name == "OSC 52")
  local function keys(input)
    api.nvim_feedkeys(vim.keycode(input), "mx", false)
  end
  local function write(file, text)
    assert(fn.writefile({ text }, file) == 0)
  end
  local function save(text)
    api.nvim_buf_set_lines(0, 0, -1, false, { text })
    vim.cmd.write()
    return fn.readfile(api.nvim_buf_get_name(0))[1]
  end

  for _, language in ipairs({
    "typescript", "javascript", "python", "nix", "lua", "bash", "markdown", "json",
    "yaml", "toml", "c", "cpp", "go", "rust", "r", "latex",
  }) do
    assert(vim.treesitter.get_string_parser("", language):parse()[1], language)
  end

  write("../../rustfmt.toml", "max_width = 90")
  write("../Cargo.toml", "[package]")
  write("../rust-toolchain.toml", "[toolchain]")
  vim.cmd.edit("main.rs")
  local original = api.nvim_get_current_win()
  for _, pair in ipairs({ { "vsplit", "h", "l" }, { "split", "k", "j" } }) do
    vim.cmd("belowright " .. pair[1])
    local second = api.nvim_get_current_win()
    keys("<C-" .. pair[2] .. ">")
    assert(api.nvim_get_current_win() == original, "split navigation: " .. pair[2])
    keys("<C-" .. pair[3] .. ">")
    assert(api.nvim_get_current_win() == second, "split navigation: " .. pair[3])
    vim.cmd.close()
  end

  local rust = "fn   main( ){ }"
  assert(save(rust) == rust, "unconfigured save changed Rust")
  keys(" cf")
  assert(fn.getline(1) == "fn main() {}", "manual format failed")
  write("../.rustfmt.toml", "max_width = 90")
  assert(save(rust) == "fn main() {}", "Rust save missed repository settings")
  fn.delete("../.rustfmt.toml")
  write("../rustfmt.toml", "max_width = 90")
  assert(save(rust) == "fn main() {}", "Rust save missed rustfmt.toml")
  keys(" H")
  vim.cmd.edit("app.ts")
  write("../package.json", "{}")
  local ts = "const  x=1"
  assert(save(ts) == ts, "unconfigured TypeScript save")
  write("../package.json", '{"prettier":{"semi":true}}')
  assert(save(ts) == "const x = 1;", "package.json Prettier config missed")
  keys(" 1")
  assert(fn.expand("%:t") == "main.rs", "Harpoon did not revisit the mark")

  local function picker(input, source)
    keys(input)
    local p
    assert(vim.wait(3000, function()
      p = Snacks.picker.get({ source = source })[1]
      return p and p.shown and not p:is_active()
    end), "failed to open " .. source)
    return p
  end

  write("../root-match1.txt", "needle")
  write("../root-match2.txt", "needle")
  local cwd = fn.getcwd()
  local root = vim.fs.dirname(cwd)
  local reveal = picker(" fe", "explorer")
  assert(vim.wait(3000, function()
    return reveal:current() and reveal:current().file == cwd .. "/main.rs"
  end), "file tree did not reveal the active buffer")
  reveal:close()

  local buf = api.nvim_get_current_buf()
  api.nvim_buf_set_lines(buf, 0, -1, false, { "unsaved" })
  local tree = picker(" e", "explorer")
  assert(tree:cwd() == root)
  local state = vim.env.HOME .. "/.local/state/fleet/current"
  fn.mkdir(state, "p")
  for _, scheme in ipairs({ "tokyonight-moon", "catppuccin-mocha" }) do
    write(state .. "/neovim.json", vim.json.encode({ colorscheme = scheme, transparent = true }))
    vim.cmd.FleetTheme()
    assert(vim.g.colors_name == scheme)
    for _, name in ipairs({ "Normal", "SignColumn", "SnacksPickerList" }) do
      assert(not api.nvim_get_hl(0, { name = name, link = false }).bg, name .. " is opaque")
    end
    assert(api.nvim_get_hl(0, { name = "DiffAdd", link = false }).bg)
    assert(vim.bo[buf].modified and api.nvim_buf_get_lines(buf, 0, 1, false)[1] == "unsaved")
    assert(not tree.closed)
  end
  keys(" e")
  assert(tree.closed)
  assert(picker(" E", "explorer"):cwd() == cwd)
  keys(" E")

  local files = picker(" ff", "files")
  assert(files:cwd() == root)
  files.input:set("root-match")
  files:find()
  assert(vim.wait(3000, function() return #files:items() == 2 end))
  local first = files:current().file
  keys("<C-n>")
  assert(files:current().file ~= first and files.input:get() == "root-match")
  keys("<C-p>")
  assert(files:current().file == first and files.input:get() == "root-match")
  files:close()

  local grep = picker(" sg", "grep")
  assert(grep:cwd() == root)
  grep.input:set(nil, "needle")
  grep:find()
  assert(vim.wait(3000, function() return #grep:items() == 2 end))
  assert(grep:current().line == "needle")
  grep:close()

  vim.cmd("edit! app.ts")
  require("persistence").save()
  vim.cmd.enew()
  Snacks.dashboard.open({ win = 0 })
  keys("s")
  assert(vim.wait(3000, function() return fn.expand("%:t") == "app.ts" end), "session restore")

  vim.cmd.enew()
  api.nvim_buf_set_lines(0, 0, -1, false, { "first", "second" })
  keys("ggVJ<Esc>")
  assert(fn.getline(1) == "second")
  keys("GVK<Esc>")
  assert(fn.getline(1) == "first")
  keys("gggsaiw)")
  assert(fn.getline(1) == "(first)")
  fn.setreg('"', "saved")
  keys("gg0 dw")
  assert(fn.getreg('"') == "saved" and fn.getline(1) == "first)")
  keys("gg0viw p")
  assert(fn.getreg('"') == "saved" and fn.getline(1) == "saved)")
end

check()
vim.cmd("qa!")
