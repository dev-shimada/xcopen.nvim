# xcopen.nvim

<p align="center">
  <a href="https://github.com/dev-shimada/xcopen.nvim/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/dev-shimada/xcopen.nvim/ci.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=CI"></a>
  <a href="https://neovim.io"><img alt="Neovim 0.10+" src="https://img.shields.io/badge/Neovim-0.10%2B-57A143?style=flat-square&logo=neovim&logoColor=white"></a>
  <a href="https://github.com/dev-shimada/xcopen.nvim/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/dev-shimada/xcopen.nvim?style=flat-square&logo=github&logoColor=white"></a>
  <a href="https://github.com/dev-shimada/xcopen.nvim/blob/main/LICENSE"><img alt="MIT License" src="https://img.shields.io/github/license/dev-shimada/xcopen.nvim?style=flat-square"></a>
</p>

Neovim で編集中の Swift ファイルを Xcode でも開く Neovim プラグイン。SwiftUI の View を Neovim で編集しながら、Xcode の Canvas でプレビューを見られる。

SwiftUI のプレビューは Xcode の中でしか動かない。xcopen は Xcode を編集中のファイルに合わせ続ける。`:Xcopen` で一度開くこともできるし、追従モードを ON にすればバッファを切り替えるたびに Xcode も裏でファイルを切り替える。

[English](README.md)

## Features

- `:Xcopen` でバッファを保存し、カーソル行の位置で Xcode に開く
- 追従モード: バッファに入ると Xcode でも裏で開く。フォーカスは Neovim に残る
- プレビューにはプロジェクトが開いている必要があるので、先に最寄りの `.xcworkspace`・`.xcodeproj`・`Package.swift` を開く
- 追従モードはデフォルトでプレビューを持つファイル（`#Preview` か `PreviewProvider` を含むもの）だけを送る
- 追従モードの ON/OFF をセッションをまたいで覚えておく
- `xcode-select` で選ばれた Xcode を開くので、[Xcodes](https://github.com/XcodesOrg/XcodesApp) で入れた `Xcode-26.5.0.app` のような名前の Xcode や、複数バージョンの Xcode でも動く

## 必要なもの

- macOS と Xcode
- Neovim 0.10 以上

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

`:Xcopen` は `setup()` を呼ばなくても動く。オプションを変えたり、起動時に保存された追従モードを復元したりするには `setup()`（lazy.nvim なら `opts = {}`）を呼ぶ。

## 使い方

| コマンド | 説明 |
|---|---|
| `:Xcopen` / `:Xcopen open` | バッファを保存し、カーソル行の位置で Xcode に開いて前面に出す |
| `:Xcopen follow [on\|off\|toggle]` | 追従モードの切り替え（デフォルトは toggle）。状態は次回起動時のために保存される |

よくある使い方:

1. Neovim と Xcode を左右に並べる
2. Xcode で Canvas を表示する（`⌥⌘↩`）
3. `:Xcopen follow on` を実行して Neovim で編集する。保存すると Xcode がファイルを読み込み直し、プレビューが更新される

どの Xcode が使われるかは `:checkhealth xcopen` で確認できる。

### Lua API

```lua
local xc = require("xcopen")
xc.open_current()                          -- :Xcopen と同じ
xc.open(path, { line = 10 })               -- ファイルを開いて前面に出す
xc.open(path, { background = true })       -- ファイルを開き、Xcode は裏のまま
xc.set_follow(true, { save = true })       -- save = 次回起動時のために保存する
xc.toggle_follow()
xc.is_following()
```

## Configuration

デフォルト値:

```lua
require("xcopen").setup({
  follow = false,         -- 起動時に追従モードを ON にする（persist が有効で保存された状態があればそちらを優先）
  persist = true,         -- :Xcopen follow の ON/OFF を保存し、次回起動時に復元する
  state_path = vim.fn.stdpath("state") .. "/xcopen.json",
  only_previews = true,   -- 追従モードでは #Preview か PreviewProvider を含むファイルだけを送る
  filetypes = { "swift" }, -- 追従モードで Xcode に送るファイルタイプ
  -- プロジェクトを探すときにファイル名と照合する Lua パターン。
  -- 近いディレクトリが優先され、同じディレクトリでは先に書いたものが優先される
  project_markers = { "%.xcworkspace$", "%.xcodeproj$", "^Package%.swift$" },
})
```

## How it works

- **どの Xcode を開くか**: `xcode-select -p`（または `DEVELOPER_DIR`）が指す Xcode.app。`xed` が使うものと同じ。Command Line Tools など Xcode.app 以外を指しているときは bundle ID（`open -b com.apple.dt.Xcode`）で開き、macOS がインストール済みの Xcode を選ぶ
- **`:Xcopen`** は `xed <project>` と `xed --line <n> <file>` を実行する。`xed` が無いか Xcode.app が選ばれていないときは `open` で開き、行へのジャンプはしない
- **追従モード** は Xcode を前面に出さない `open -g` を使う。プロジェクトはセッションごとに一度だけ開き、直前に送ったファイルと同じなら何もしない
- **プロジェクトの探索** はファイルから上の階層へ辿り、ホームディレクトリで止まる。`.xcodeproj` の中にある `project.xcworkspace` はワークスペースとして扱わない

## Limitations

- macOS 専用
- 追従モードでは Xcode をカーソル行へ移動できない（`open` には行の引数が無く、`xed` だとフォーカスを奪うため）
- Xcode がまだ起動していないと、プロジェクトの読み込みが終わる前に最初のファイルが別ウィンドウで開くことがある

## Development

```sh
make test     # ヘッドレス Neovim + plenary.busted（NVIM=/path/to/nvim でバイナリを選べる）
make lint     # stylua --check と luacheck
make format   # stylua で整形
```

テストは `vim.system` を差し替えているので、どの OS でも動き、Xcode を起動しない。plenary.nvim は `$PLENARY_DIR`、`.tests/plenary.nvim`、lazy.nvim のインストール先の順に探し、無ければ clone する。

CI はすべての push と pull request で Neovim v0.10.4・stable・nightly のテストと stylua・luacheck を実行する。`v*` タグを push すると GitHub release が作られる。

## License

[MIT](LICENSE)
