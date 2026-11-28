local M = {}

---Find the nearest Xcode workspace, project or Swift package above `file`.
---Within one directory, earlier entries of `markers` win; a closer directory always wins over a farther one.
---@param file string
---@param markers string[] Lua patterns matched against file names
---@return string|nil
function M.find(file, markers)
  for dir in vim.fs.parents(file) do
    -- the project.xcworkspace inside a .xcodeproj is not a workspace of its own
    if not dir:match("%.xcodeproj$") then
      local names = {}
      for name in vim.fs.dir(dir) do
        names[#names + 1] = name
      end
      table.sort(names)
      for _, pattern in ipairs(markers) do
        for _, name in ipairs(names) do
          if name:match(pattern) then
            return vim.fs.joinpath(dir, name)
          end
        end
      end
    end
    -- never treat the home directory (or anything above it) as a project
    if dir == vim.env.HOME then
      break
    end
  end
  return nil
end

return M
