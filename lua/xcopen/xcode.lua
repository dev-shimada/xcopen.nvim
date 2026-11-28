-- Builds and runs the shell commands that open files in Xcode.
local M = {}

M.bundle_id = "com.apple.dt.Xcode"

---Path of the Xcode.app selected by `xcode-select` (or `DEVELOPER_DIR`), so this plugin opens the same Xcode as `xed`.
---Returns nil when the selection is not an Xcode.app (e.g. the Command Line Tools).
---Not cached: it takes a few milliseconds and picks up `xcode-select -s` without a restart.
---@return string|nil
function M.selected_app()
  local ok, res = pcall(function()
    return vim.system({ "xcode-select", "-p" }, { text = true }):wait()
  end)
  if not ok or res.code ~= 0 then
    return nil
  end
  local app = vim.trim(res.stdout or ""):match("^(.-%.app)/")
  if app and vim.fn.isdirectory(app) == 1 then
    return app
  end
  return nil
end

---@return boolean
function M.has_xed()
  return vim.fn.executable("xed") == 1
end

---`open` command for `path`. Xcode is given by path, or by bundle ID when no Xcode.app is selected,
---so a renamed app such as Xcode-26.5.0.app (installed by Xcodes) still works.
---@param path string
---@param app string|nil
---@param background boolean keep Xcode in the background (`open -g`)
---@return string[]
function M.open_cmd(path, app, background)
  local cmd = { "open" }
  if background then
    table.insert(cmd, "-g")
  end
  vim.list_extend(cmd, app and { "-a", app } or { "-b", M.bundle_id })
  table.insert(cmd, path)
  return cmd
end

---@class xcopen.OpenOpts
---@field project? string workspace / project / package to open before the file
---@field line? integer line to jump to (only with xed)
---@field background? boolean keep Xcode in the background
---@field app? string|nil selected Xcode.app (see `selected_app`)
---@field xed? boolean whether xed is available

---Commands that open `file` (and its project first) in Xcode, in the order they must run.
---xed is used when possible because only it can jump to a line, but it fails unless an Xcode.app is selected,
---and it always brings Xcode to the front, so background opens use `open -g`.
---@param file string
---@param opts xcopen.OpenOpts
---@return string[][]
function M.commands(file, opts)
  local use_xed = not opts.background and opts.app ~= nil and opts.xed == true
  local cmds = {}
  if opts.project then
    table.insert(cmds, use_xed and { "xed", opts.project } or M.open_cmd(opts.project, opts.app, opts.background))
  end
  if use_xed and opts.line then
    table.insert(cmds, { "xed", "--line", tostring(opts.line), file })
  elseif use_xed then
    table.insert(cmds, { "xed", file })
  else
    table.insert(cmds, M.open_cmd(file, opts.app, opts.background == true))
  end
  return cmds
end

---Run commands one after another, stopping at the first failure.
---@param cmds string[][]
---@param on_error fun(msg: string)
function M.run(cmds, on_error)
  if #cmds == 0 then
    return
  end
  local cmd = cmds[1]
  vim.system(cmd, { text = true }, function(res)
    if res.code ~= 0 then
      vim.schedule(function()
        on_error(("`%s` failed: %s"):format(table.concat(cmd, " "), vim.trim(res.stderr or "")))
      end)
      return
    end
    M.run(vim.list_slice(cmds, 2), on_error)
  end)
end

return M
