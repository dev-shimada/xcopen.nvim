local Xcode = require("xcopen.xcode")

local APP = "/Applications/Xcode-26.5.0.app"
local FILE = "/p/App/View.swift"
local PROJ = "/p/App.xcodeproj"

describe("xcode.commands", function()
  it("uses xed with a line jump when an Xcode.app is selected", function()
    assert.same(
      { { "xed", PROJ }, { "xed", "--line", "12", FILE } },
      Xcode.commands(FILE, { project = PROJ, line = 12, app = APP, xed = true })
    )
    assert.same({ { "xed", FILE } }, Xcode.commands(FILE, { app = APP, xed = true }))
  end)

  it("opens in the background with the selected app path", function()
    assert.same(
      { { "open", "-g", "-a", APP, PROJ }, { "open", "-g", "-a", APP, FILE } },
      Xcode.commands(FILE, { project = PROJ, line = 3, background = true, app = APP, xed = true })
    )
  end)

  it("falls back to the bundle ID when no Xcode.app is selected", function()
    assert.same(
      { { "open", "-b", "com.apple.dt.Xcode", PROJ }, { "open", "-b", "com.apple.dt.Xcode", FILE } },
      Xcode.commands(FILE, { project = PROJ, line = 3, app = nil, xed = true })
    )
    assert.same(
      { { "open", "-g", "-b", "com.apple.dt.Xcode", FILE } },
      Xcode.commands(FILE, { background = true, app = nil, xed = true })
    )
  end)

  it("does not use xed when it is missing", function()
    assert.same({ { "open", "-a", APP, FILE } }, Xcode.commands(FILE, { line = 1, app = APP, xed = false }))
  end)
end)

describe("xcode.run", function()
  local real_system = vim.system
  after_each(function()
    vim.system = real_system
  end)

  it("runs commands in order and stops at the first failure", function()
    local ran = {}
    vim.system = function(cmd, _, cb)
      table.insert(ran, cmd[2])
      cb({ code = cmd[2] == "b" and 1 or 0, stderr = "boom\n" })
    end
    local err
    Xcode.run({ { "x", "a" }, { "x", "b" }, { "x", "c" } }, function(msg)
      err = msg
    end)
    vim.wait(1000, function()
      return err ~= nil
    end)
    assert.same({ "a", "b" }, ran)
    assert.equals("`x b` failed: boom", err)
  end)
end)
