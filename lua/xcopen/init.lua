-- Open the Swift file you are editing in Neovim in Xcode as well, to see its SwiftUI preview in the canvas.
local Config = require("xcopen.config")
local Project = require("xcopen.project")
local Xcode = require("xcopen.xcode")

local M = {}

M.did_setup = false

local state = {
  follow = false,
  last_file = nil, ---@type string|nil last file follow mode sent to Xcode
  opened_projects = {}, ---@type table<string, true> projects follow mode already opened in this session
  augroup = nil, ---@type integer|nil
}

local function notify(msg, level)
  vim.notify("xcopen: " .. msg, level or vim.log.levels.INFO)
end

---@param bufnr integer
---@return string|nil
local function buf_file(bufnr)
  if vim.bo[bufnr].buftype ~= "" then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then
    return nil
  end
  return vim.fs.normalize(name)
end

---@param bufnr integer
---@return boolean
function M.has_preview(bufnr)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
    if line:find("#Preview", 1, true) or line:find("PreviewProvider", 1, true) then
      return true
    end
  end
  return false
end

---Open `file` in Xcode. The nearest workspace / project / package is opened first, because previews only work
---when the file belongs to an open project.
---@param file string
---@param opts? { line?: integer, background?: boolean }
function M.open(file, opts)
  opts = opts or {}
  local background = opts.background == true
  local project = Project.find(file, Config.options.project_markers)
  -- an explicit open always (re)opens the project; follow mode opens each project once per session
  if project and background then
    if state.opened_projects[project] then
      project = nil
    else
      state.opened_projects[project] = true
    end
  end
  local cmds = Xcode.commands(file, {
    project = project,
    line = opts.line,
    background = background,
    app = Xcode.selected_app(),
    xed = Xcode.has_xed(),
  })
  Xcode.run(cmds, function(msg)
    notify(msg, vim.log.levels.ERROR)
  end)
end

---Save the current buffer if modified and open it in Xcode at the cursor line, bringing Xcode to the front.
function M.open_current()
  local bufnr = vim.api.nvim_get_current_buf()
  local file = buf_file(bufnr)
  if not file then
    notify("the current buffer is not a file", vim.log.levels.WARN)
    return
  end
  if vim.bo[bufnr].modified then
    vim.cmd("silent write")
  end
  M.open(file, { line = vim.api.nvim_win_get_cursor(0)[1] })
end

---@param bufnr integer
local function follow_buf(bufnr)
  if not vim.tbl_contains(Config.options.filetypes, vim.bo[bufnr].filetype) then
    return
  end
  local file = buf_file(bufnr)
  if not file or file == state.last_file then
    return
  end
  if Config.options.only_previews and not M.has_preview(bufnr) then
    return
  end
  state.last_file = file
  M.open(file, { background = true })
end

---@return boolean|nil saved follow mode, nil when nothing is saved
function M.load_follow()
  local fd = io.open(Config.options.state_path, "r")
  if not fd then
    return nil
  end
  local content = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, content)
  if ok and type(data) == "table" and type(data.follow) == "boolean" then
    return data.follow
  end
  return nil
end

---@param enabled boolean
function M.save_follow(enabled)
  local path = Config.options.state_path
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local fd = io.open(path, "w")
  if not fd then
    notify("could not save the follow mode state to " .. path, vim.log.levels.WARN)
    return
  end
  fd:write(vim.json.encode({ follow = enabled }))
  fd:close()
end

---@return boolean
function M.is_following()
  return state.follow
end

---Turn follow mode on or off: while on, entering a buffer opens it in Xcode in the background.
---@param enabled boolean
---@param opts? { save?: boolean } save the state for the next startup (when `persist` is on)
function M.set_follow(enabled, opts)
  state.follow = enabled
  if state.augroup then
    vim.api.nvim_del_augroup_by_id(state.augroup)
    state.augroup = nil
  end
  if opts and opts.save and Config.options.persist then
    M.save_follow(enabled)
  end
  if not enabled then
    return
  end
  state.augroup = vim.api.nvim_create_augroup("xcopen_follow", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
    group = state.augroup,
    callback = function(args)
      if args.buf == vim.api.nvim_get_current_buf() then
        follow_buf(args.buf)
      end
    end,
  })
  -- send the current buffer right away
  state.last_file = nil
  follow_buf(vim.api.nvim_get_current_buf())
end

---@param opts? { save?: boolean }
function M.toggle_follow(opts)
  M.set_follow(not state.follow, opts)
end

---@param opts? table see `xcopen.Config`
function M.setup(opts)
  Config.setup(opts)
  M.did_setup = true
  local follow = Config.options.follow
  if Config.options.persist then
    local saved = M.load_follow()
    if saved ~= nil then
      follow = saved
    end
  end
  M.set_follow(follow)
end

return M
