local M = {}

function M.check()
  local health = vim.health
  local Xcode = require("xcopen.xcode")

  health.start("xcopen")

  if vim.fn.has("mac") == 1 then
    health.ok("macOS")
  else
    health.error("xcopen only works on macOS")
    return
  end

  local app = Xcode.selected_app()
  if app then
    health.ok("selected Xcode: " .. app)
  else
    health.warn(
      "`xcode-select -p` does not point to an Xcode.app; files are opened by bundle ID without line jumps",
      { "sudo xcode-select -s /Applications/Xcode.app" }
    )
  end

  if Xcode.has_xed() then
    health.ok("xed found")
  else
    health.warn("xed not found; `:Xcopen` cannot jump to the cursor line")
  end

  local opts = require("xcopen.config").options
  local following = require("xcopen").is_following()
  health.info(("follow mode: %s (persist: %s)"):format(following and "on" or "off", tostring(opts.persist)))
end

return M
