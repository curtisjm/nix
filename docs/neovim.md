# Navigate and format code in Neovim

Run `nvim` inside a project shell to use its language tools. Outside a shell, the development profile supplies the tools. Nix installs the plugins and parsers with the editor.

Press Space in normal mode to see the available shortcuts. The project root is the nearest directory with a `.git` entry.

| Keys | Action |
| --- | --- |
| Ctrl+H, Ctrl+J, Ctrl+K, Ctrl+L | Focus the split to the left, below, above or to the right in normal mode. |
| Space e or Space E | Toggle the file tree at the project root or working directory. |
| Space fe | Reveal the current file in the tree. |
| Space ff or Space sg | Find project files or search their contents. |
| Ctrl+N or Ctrl+P | Move through picker results without changing the query. |
| Space H, Space h, Space 1–9 | Mark a file, open Harpoon, or jump to a mark. |
| gd or gr | Go to a definition or list references. |
| Space qs | Restore the session. |
| Space cf | Format the current buffer. |

## When saving changes a file

The [formatting rules](../modules/features/neovim/formatting.nix) look for formatter settings inside the repository. For example, adding `rustfmt.toml` enables formatting on save. A project with only `Cargo.toml` keeps your whitespace until you press Space cf.

Ruff needs a `[format]` section in its own file or `[tool.ruff.format]` in `pyproject.toml`. Taplo needs `[formatting]`. Lint settings alone leave formatting manual.

## Copy text from a server

Select text and press Space y. Over SSH, Neovim sends the selection to the local terminal using OSC 52. The terminal must allow clipboard writes. Use the terminal's paste shortcut to send local text back to the server.

## Change the colorscheme

Run `fleet-theme list` to see the catalog and `fleet-theme select gruvbox-dark` to switch open editors. The next editor starts with the same choice. Edit the family's `palette.nix` to change its colors.

Neovim uses each native variant for syntax, diagnostics and diffs. Ayu Dark, Flexoki Dark and Nord lack a full palette override. They use local foreground and background colors for Normal and keep the plugin's other highlights. All variants use the catalog's 16 terminal colors.
