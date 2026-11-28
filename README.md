# xcopen.nvim

<p align="center">
  <a href="https://github.com/dev-shimada/xcopen.nvim/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/dev-shimada/xcopen.nvim/ci.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=CI"></a>
  <a href="https://neovim.io"><img alt="Neovim 0.10+" src="https://img.shields.io/badge/Neovim-0.10%2B-57A143?style=flat-square&logo=neovim&logoColor=white"></a>
  <a href="https://github.com/dev-shimada/xcopen.nvim/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/dev-shimada/xcopen.nvim?style=flat-square&logo=github&logoColor=white"></a>
  <a href="https://github.com/dev-shimada/xcopen.nvim/blob/main/LICENSE"><img alt="MIT License" src="https://img.shields.io/github/license/dev-shimada/xcopen.nvim?style=flat-square"></a>
</p>

A Neovim plugin that opens the Swift file you are editing in Xcode as well, so you can edit SwiftUI views in Neovim and watch their previews in Xcode's canvas.

SwiftUI previews only run inside Xcode. xcopen keeps Xcode on the file you are editing: open it once with `:Xcopen`, or turn on follow mode and Xcode switches files in the background whenever you switch buffers.

[日本語](README.ja.md)

## Features

- `:Xcopen` saves the buffer and opens it in Xcode at the cursor line
- Follow mode: entering a buffer opens it in Xcode in the background, keeping the focus in Neovim
- Opens the nearest `.xcworkspace`, `.xcodeproj` or `Package.swift` first, because previews need the project to be open
- Follow mode only sends files that have a preview (`#Preview` or `PreviewProvider`) by default
- Remembers whether follow mode was on across sessions
- Opens the Xcode selected with `xcode-select`, so renamed apps such as `Xcode-26.5.0.app` (installed by [Xcodes](https://github.com/XcodesOrg/XcodesApp)) and multiple Xcode versions work

## Requirements

- macOS with Xcode
- Neovim 0.10+

## Install

### lazy.nvim / LazyVim

```lua
-- ~/.config/nvim/lua/plugins/xcopen.lua
return {
  "dev-shimada/xcopen.nvim",
  ft = "swift",
  cmd = "Xcopen",
  opts = {},
  keys = {
    { "<leader>cx", "<cmd>Xcopen<cr>", ft = "swift", desc = "Open in Xcode" },
    { "<leader>cX", "<cmd>Xcopen follow<cr>", ft = "swift", desc = "Toggle Xcode follow mode" },
  },
}
```

`:Xcopen` works without `setup()`. Call `setup()` (`opts = {}` in lazy.nvim) to change options and to restore the saved follow mode on startup.

## Usage

| Command | Description |
|---|---|
| `:Xcopen` / `:Xcopen open` | Save the buffer and open it in Xcode at the cursor line, bringing Xcode to the front |
| `:Xcopen follow [on\|off\|toggle]` | Turn follow mode on or off (default: toggle). The state is saved for the next startup |

A typical setup:

1. Put Neovim and Xcode side by side
2. Show the canvas in Xcode (`⌥⌘↩`)
3. Run `:Xcopen follow on` and edit in Neovim. Xcode reloads the file when you save and updates the preview

Run `:checkhealth xcopen` to see which Xcode is used.

### Lua API

```lua
local xc = require("xcopen")
xc.open_current()                          -- same as :Xcopen
xc.open(path, { line = 10 })               -- open a file, front
xc.open(path, { background = true })       -- open a file, keep Xcode in the background
xc.set_follow(true, { save = true })       -- save = remember for the next startup
xc.toggle_follow()
xc.is_following()
```

## Configuration

Defaults:

```lua
require("xcopen").setup({
  follow = false,         -- enable follow mode on startup (a saved state takes precedence when persist is on)
  persist = true,         -- save :Xcopen follow on/off and restore it on the next startup
  state_path = vim.fn.stdpath("state") .. "/xcopen.json",
  only_previews = true,   -- follow mode only sends files containing #Preview or PreviewProvider
  filetypes = { "swift" }, -- filetypes follow mode sends to Xcode
  -- Lua patterns matched against file names when looking for the project;
  -- the nearest directory wins, and earlier entries win within one directory
  project_markers = { "%.xcworkspace$", "%.xcodeproj$", "^Package%.swift$" },
})
```

## How it works

- **Which Xcode**: the Xcode.app that `xcode-select -p` (or `DEVELOPER_DIR`) points to, the same one `xed` uses. When it points to something else, such as the Command Line Tools, files are opened by bundle ID (`open -b com.apple.dt.Xcode`) and macOS picks an installed Xcode
- **`:Xcopen`** runs `xed <project>` and `xed --line <n> <file>`. Without `xed` or a selected Xcode.app it falls back to `open`, without the line jump
- **Follow mode** runs `open -g`, which does not bring Xcode to the front. It opens each project once per session, and skips a file that is already the last one it sent
- **Project lookup** walks up from the file and stops at your home directory. The `project.xcworkspace` inside a `.xcodeproj` is not treated as a workspace

## Limitations

- macOS only
- Follow mode cannot move Xcode to the cursor line (`open` has no line argument, and `xed` would steal the focus)
- If Xcode is not running yet, the first file can open in its own window before the project finishes loading

## Development

```sh
make test     # headless Neovim + plenary.busted (NVIM=/path/to/nvim to choose the binary)
make lint     # stylua --check and luacheck
make format   # format with stylua
```

The tests stub `vim.system`, so they run on any OS and never launch Xcode. plenary.nvim is looked up in `$PLENARY_DIR`, `.tests/plenary.nvim` and the lazy.nvim install directory, and cloned if missing.

CI runs the tests on Neovim v0.10.4, stable and nightly plus stylua and luacheck for every push and pull request. Pushing a `v*` tag creates a GitHub release.

## License

[MIT](LICENSE)
