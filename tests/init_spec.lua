local xc = require("xcopen")
local Xcode = require("xcopen.xcode")

local APP = "/Applications/Xcode.app"

describe("xcopen", function()
  local root, opened
  local real = {}

  local function write(path, lines)
    vim.fn.mkdir(vim.fs.dirname(root .. "/" .. path), "p")
    vim.fn.writefile(lines, root .. "/" .. path)
    return root .. "/" .. path
  end
  local function edit(path)
    vim.cmd.edit(vim.fn.fnameescape(path))
    vim.bo.filetype = "swift"
  end

  before_each(function()
    -- resolve symlinks (macOS: /var -> /private/var) the way buffer names are resolved
    root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/App/App.xcodeproj", "p")
    root = vim.uv.fs_realpath(root)
    opened = {}
    real.run, real.selected_app, real.has_xed = Xcode.run, Xcode.selected_app, Xcode.has_xed
    Xcode.run = function(cmds)
      vim.list_extend(opened, cmds)
    end
    Xcode.selected_app = function()
      return APP
    end
    Xcode.has_xed = function()
      return true
    end
    xc.setup({ state_path = root .. "/state/xcopen.json" })
  end)

  after_each(function()
    xc.set_follow(false)
    vim.cmd("silent! %bwipeout!")
    Xcode.run, Xcode.selected_app, Xcode.has_xed = real.run, real.selected_app, real.has_xed
    vim.fn.delete(root, "rf")
  end)

  it("defines :Xcopen with completion", function()
    assert.equals(2, vim.fn.exists(":Xcopen"))
    assert.same({ "open", "follow" }, vim.fn.getcompletion("Xcopen ", "cmdline"))
    assert.same({ "on", "off", "toggle" }, vim.fn.getcompletion("Xcopen follow ", "cmdline"))
    assert.same({ "off" }, vim.fn.getcompletion("Xcopen follow of", "cmdline"))
  end)

  it(":Xcopen saves the buffer and opens the project, then the file at the cursor line", function()
    local file = write("App/App/View.swift", { "import SwiftUI", "struct V: View {}" })
    edit(file)
    vim.api.nvim_buf_set_lines(0, 0, 0, false, { "// edited" })
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    vim.cmd("Xcopen")
    assert.is_false(vim.bo.modified)
    assert.same({ { "xed", root .. "/App/App.xcodeproj" }, { "xed", "--line", "3", file } }, opened)
  end)

  it("follow mode opens preview files in the background, the project once per session", function()
    local a = write("App/App/A.swift", { '#Preview { Text("a") }' })
    local b = write("App/App/B.swift", { "struct B_Previews: PreviewProvider {}" })
    local plain = write("App/App/Model.swift", { "struct Model {}" })
    edit(a)
    xc.set_follow(true)
    edit(plain)
    edit(b)
    edit(b)
    assert.same({
      { "open", "-g", "-a", APP, root .. "/App/App.xcodeproj" },
      { "open", "-g", "-a", APP, a },
      { "open", "-g", "-a", APP, b },
    }, opened)
  end)

  it("follow mode sends every Swift file when only_previews is off", function()
    xc.setup({ state_path = root .. "/state/xcopen.json", only_previews = false })
    local plain = write("App/App/Model.swift", { "struct Model {}" })
    xc.set_follow(true)
    edit(plain)
    assert.same({ "open", "-g", "-a", APP, plain }, opened[#opened])
  end)

  it("does nothing in follow mode for other filetypes", function()
    xc.set_follow(true)
    vim.cmd.edit(vim.fn.fnameescape(write("notes.md", { "#Preview" })))
    assert.same({}, opened)
  end)

  it("saves the follow mode from :Xcopen follow and restores it on setup", function()
    assert.is_false(xc.is_following())
    vim.cmd("Xcopen follow on")
    assert.is_true(xc.is_following())
    assert.is_true(xc.load_follow())

    xc.set_follow(false)
    xc.setup({ state_path = root .. "/state/xcopen.json" })
    assert.is_true(xc.is_following())

    vim.cmd("Xcopen follow")
    assert.is_false(xc.is_following())
    xc.setup({ state_path = root .. "/state/xcopen.json", follow = true })
    assert.is_false(xc.is_following())
  end)

  it("does not save or restore with persist = false", function()
    xc.setup({ state_path = root .. "/state/xcopen.json", persist = false, follow = true })
    assert.is_true(xc.is_following())
    vim.cmd("Xcopen follow off")
    assert.is_nil(xc.load_follow())
  end)

  it("ignores a broken state file", function()
    write("state/xcopen.json", { "not json" })
    xc.setup({ state_path = root .. "/state/xcopen.json" })
    assert.is_false(xc.is_following())
  end)
end)
