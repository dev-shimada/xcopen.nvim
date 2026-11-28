if vim.g.loaded_xcopen then
  return
end
vim.g.loaded_xcopen = true

---@type table<string, fun(xc: table, args: string[])>
local subcommands = {
  open = function(xc)
    xc.open_current()
  end,
  follow = function(xc, args)
    local arg = args[1] or "toggle"
    if arg == "on" then
      xc.set_follow(true, { save = true })
    elseif arg == "off" then
      xc.set_follow(false, { save = true })
    elseif arg == "toggle" then
      xc.toggle_follow({ save = true })
    else
      vim.notify("xcopen: expected on, off or toggle, got " .. arg, vim.log.levels.ERROR)
      return
    end
    vim.notify("xcopen: follow mode " .. (xc.is_following() and "on" or "off"))
  end,
}

local function complete_items(n, args)
  if n == 1 then
    return { "open", "follow" }
  elseif n == 2 and args[2] == "follow" then
    return { "on", "off", "toggle" }
  end
  return {}
end

vim.api.nvim_create_user_command("Xcopen", function(cmd)
  local name = cmd.fargs[1] or "open"
  local fn = subcommands[name]
  if not fn then
    vim.notify("xcopen: unknown subcommand " .. name, vim.log.levels.ERROR)
    return
  end
  -- works without setup(): the defaults apply
  fn(require("xcopen"), vim.list_slice(cmd.fargs, 2))
end, {
  nargs = "*",
  desc = "Open the current file in Xcode (:Xcopen [open|follow [on|off|toggle]])",
  complete = function(lead, line)
    local args = vim.split(line, "%s+", { trimempty = true })
    local n = #args - (line:match("%s$") and 0 or 1) -- completed words after the command
    return vim.tbl_filter(function(s)
      return s:find(lead, 1, true) == 1
    end, complete_items(n, args))
  end,
})
