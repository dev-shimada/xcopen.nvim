local Project = require("xcopen.project")
local markers = require("xcopen.config").defaults.project_markers

describe("project.find", function()
  local root

  local function mkdir(path)
    vim.fn.mkdir(root .. "/" .. path, "p")
  end
  local function touch(path)
    vim.fn.mkdir(vim.fs.dirname(root .. "/" .. path), "p")
    vim.fn.writefile({}, root .. "/" .. path)
  end

  before_each(function()
    root = vim.fs.normalize(vim.fn.tempname())
    vim.fn.mkdir(root, "p")
  end)
  after_each(function()
    vim.fn.delete(root, "rf")
  end)

  it("finds the .xcodeproj next to the source directory", function()
    mkdir("App/App.xcodeproj/project.xcworkspace")
    touch("App/App/Views/ContentView.swift")
    assert.equals(root .. "/App/App.xcodeproj", Project.find(root .. "/App/App/Views/ContentView.swift", markers))
  end)

  it("prefers a .xcworkspace over a .xcodeproj in the same directory", function()
    mkdir("App/App.xcodeproj")
    mkdir("App/App.xcworkspace")
    touch("App/Sources/View.swift")
    assert.equals(root .. "/App/App.xcworkspace", Project.find(root .. "/App/Sources/View.swift", markers))
  end)

  it("prefers the nearest directory", function()
    mkdir("Outer.xcworkspace")
    touch("Pkg/Package.swift")
    touch("Pkg/Sources/Pkg/View.swift")
    assert.equals(root .. "/Pkg/Package.swift", Project.find(root .. "/Pkg/Sources/Pkg/View.swift", markers))
  end)

  it("ignores the project.xcworkspace inside a .xcodeproj", function()
    mkdir("App/App.xcodeproj/project.xcworkspace")
    touch("App/App.xcodeproj/Inner/File.swift")
    assert.equals(root .. "/App/App.xcodeproj", Project.find(root .. "/App/App.xcodeproj/Inner/File.swift", markers))
  end)

  it("returns nil when there is no project", function()
    touch("loose/View.swift")
    assert.is_nil(Project.find(root .. "/loose/View.swift", markers))
  end)

  it("uses custom markers", function()
    touch("proj/project.yml")
    touch("proj/Sources/View.swift")
    assert.equals(root .. "/proj/project.yml", Project.find(root .. "/proj/Sources/View.swift", { "^project%.yml$" }))
  end)
end)
