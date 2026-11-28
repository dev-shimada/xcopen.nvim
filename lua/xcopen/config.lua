---@class xcopen.Config
---@field follow boolean enable follow mode on startup (a saved state takes precedence when `persist` is on)
---@field persist boolean save the follow mode on/off and restore it on the next startup
---@field state_path string where the follow mode state is saved
---@field only_previews boolean follow mode only sends files containing `#Preview` or `PreviewProvider`
---@field filetypes string[] filetypes follow mode sends to Xcode
---@field project_markers string[] Lua patterns matched against file names when looking for the project root

local M = {}

---@type xcopen.Config
M.defaults = {
  follow = false,
  persist = true,
  state_path = vim.fn.stdpath("state") .. "/xcopen.json",
  only_previews = true,
  filetypes = { "swift" },
  -- earlier entries win when several are found in the same directory
  project_markers = { "%.xcworkspace$", "%.xcodeproj$", "^Package%.swift$" },
}

---@type xcopen.Config
M.options = vim.deepcopy(M.defaults)

---@param opts? table
---@return xcopen.Config
function M.setup(opts)
  local o = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
  -- list-valued options are replaced, not merged index-by-index
  for _, k in ipairs({ "filetypes", "project_markers" }) do
    if opts and opts[k] ~= nil then
      o[k] = vim.deepcopy(opts[k])
    end
  end
  M.options = o
  return o
end

return M
