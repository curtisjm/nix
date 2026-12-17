# Navigate and format code in Neovim

Run `nvim` inside a project shell to use its language tools. Outside a shell, the development profile supplies the tools. Nix installs the plugins and parsers with the editor.

Press Space in normal mode to see the available shortcuts. The project root is the nearest directory with a `.git` entry.

| Keys | Action |
| --- | --- |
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
