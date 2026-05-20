--- chainbuild.nvim
--- Filetype-aware build/test/run chaining for Neovim.
--- Commands are joined with `&&` so the chain stops on first failure.
--- Output is displayed in a terminal split, vsplit, or floating window.

local M = {}

M._enabled = false
M._chains = {}
M._opts = {}

-- Default configuration. Override any of these via setup().
-- To add a new language, add a new key matching the vim filetype
-- (check with :set ft?) and provide build/test/run commands.
-- Use `%` as a placeholder for the current file path.
local defaults = {
  chains = {
    -- Systems languages
    rust = {
      build = "cargo build",
      test  = "cargo test",
      run   = "cargo run",
    },
    c = {
      build = "make",
      test  = "make test",
      run   = "make run",
    },
    cpp = {
      build = "make",
      test  = "make test",
      run   = "make run",
    },
    zig = {
      build = "zig build",
      test  = "zig build test",
      run   = "zig build run",
    },
    go = {
      build = "go build ./...",
      test  = "go test ./...",
      run   = "go run .",
    },

    -- JVM languages
    java = {
      build = "mvn compile",
      test  = "mvn test",
      run   = "mvn exec:java",
    },
    scala = {
      build = "sbt compile",
      test  = "sbt test",
      run   = "sbt run",
    },
    kotlin = {
      build = "gradle build",
      test  = "gradle test",
      run   = "gradle run",
    },
    groovy = {
      run = "groovy %",
    },
    clojure = {
      test = "lein test",
      run  = "lein run",
    },

    -- .NET
    cs = {
      build = "dotnet build",
      test  = "dotnet test",
      run   = "dotnet run",
    },
    fsharp = {
      build = "dotnet build",
      test  = "dotnet test",
      run   = "dotnet run",
    },

    -- Web / scripting
    typescript = {
      build = "npm run build",
      test  = "npm test",
      run   = "npx ts-node %",
    },
    javascript = {
      test = "npm test",
      run  = "node %",
    },
    python = {
      test = "pytest",
      run  = "python3 %",
    },
    ruby = {
      test = "bundle exec rspec",
      run  = "ruby %",
    },
    php = {
      test = "vendor/bin/phpunit",
      run  = "php %",
    },
    perl = {
      test = "prove -l",
      run  = "perl %",
    },
    lua = {
      test = "busted",
      run  = "lua %",
    },

    -- ML / functional
    ocaml = {
      build = "dune build",
      test  = "dune test",
      run   = "dune exec .",
    },
    haskell = {
      build = "stack build",
      test  = "stack test",
      run   = "stack run",
    },
    elixir = {
      build = "mix compile",
      test  = "mix test",
      run   = "mix run",
    },
    erlang = {
      build = "rebar3 compile",
      test  = "rebar3 eunit",
      run   = "rebar3 shell",
    },

    -- LaTeX
    tex = {
      build = "latexmk -pdf %",
      run   = "latexmk -pdf -pv %",
    },

    -- Other compiled
    swift = {
      build = "swift build",
      test  = "swift test",
      run   = "swift run",
    },
    dart = {
      test = "dart test",
      run  = "dart run %",
    },
    nim = {
      build = "nim compile %",
      run   = "nim run %",
    },
    crystal = {
      build = "crystal build %",
      test  = "crystal spec",
      run   = "crystal run %",
    },
    v = {
      build = "v %",
      test  = "v test .",
      run   = "v run %",
    },

    -- Shell
    sh = {
      run = "bash %",
    },
    zsh = {
      run = "zsh %",
    },

    -- Data / config (lint as "build")
    yaml = {
      build = "yamllint %",
    },
    json = {
      build = "jq . % > /dev/null",
    },
    dockerfile = {
      build = "docker build .",
    },
  },

  -- How to display terminal output: "split", "vsplit", or "float"
  open_strategy = "split",

  -- Floating window dimensions (fraction of editor size, only used when open_strategy = "float")
  float_opts = {
    width = 0.8,
    height = 0.6,
  },

  -- Show [chainbuild] notifications
  notify = true,

  -- Keymaps (set any to false to disable that binding)
  keymaps = {
    build          = "<leader>rb",
    test           = "<leader>rt",
    run            = "<leader>rr",
    build_test     = "<leader>rbt",
    build_run      = "<leader>rbr",
    build_test_run = "<leader>ra",
    toggle         = "<leader>re",
  },
}

-- Recursively merge `override` into `base`, returning a new table.
local function deep_merge(base, override)
  local result = vim.deepcopy(base)
  for k, v in pairs(override) do
    if type(v) == "table" and type(result[k]) == "table" then
      result[k] = deep_merge(result[k], v)
    else
      result[k] = v
    end
  end
  return result
end

local function notify(msg, level)
  if M._opts.notify then
    vim.notify("[chainbuild] " .. msg, level or vim.log.levels.INFO)
  end
end

-- Open a terminal buffer with the given shell command.
local function open_terminal(cmd)
  local strategy = M._opts.open_strategy

  if strategy == "float" then
    local buf = vim.api.nvim_create_buf(false, true)
    local width = math.floor(vim.o.columns * M._opts.float_opts.width)
    local height = math.floor(vim.o.lines * M._opts.float_opts.height)
    local row = math.floor((vim.o.lines - height) / 2)
    local col = math.floor((vim.o.columns - width) / 2)
    vim.api.nvim_open_win(buf, true, {
      relative = "editor",
      width = width,
      height = height,
      row = row,
      col = col,
      style = "minimal",
      border = "rounded",
    })
    vim.fn.termopen(cmd)
  elseif strategy == "vsplit" then
    vim.cmd("botright vsplit | terminal " .. cmd)
  else
    vim.cmd("botright split | terminal " .. cmd)
  end

  vim.cmd("startinsert")
end

--- Run a chain of steps for the current filetype.
--- Steps are joined with `&&` so execution stops on first failure.
--- @param steps string[] List of step names, e.g. {"build", "test", "run"}
function M.run_chain(steps)
  if not M._enabled then
    notify("Disabled. Toggle with :ChainBuildToggle or " .. (M._opts.keymaps.toggle or ""), vim.log.levels.WARN)
    return
  end

  local ft = vim.bo.filetype
  local cfg = M._chains[ft]
  if not cfg then
    notify("No chain configured for filetype: " .. ft, vim.log.levels.WARN)
    return
  end

  -- Resolve each step to its command, replacing % with the current file path
  local cmds = {}
  for _, step in ipairs(steps) do
    local cmd = cfg[step]
    if cmd then
      cmd = cmd:gsub("%%", vim.fn.shellescape(vim.fn.expand("%:p")))
      table.insert(cmds, cmd)
    end
  end

  if #cmds == 0 then
    notify("No matching steps for " .. ft, vim.log.levels.WARN)
    return
  end

  local full = table.concat(cmds, " && ")
  notify(full)
  open_terminal(full)
end

function M.enable()
  M._enabled = true
  notify("Enabled")
end

function M.disable()
  M._enabled = false
  notify("Disabled")
end

function M.toggle()
  if M._enabled then
    M.disable()
  else
    M.enable()
  end
end

--- @return boolean
function M.is_enabled()
  return M._enabled
end

-- Register all keymaps from the config. A keymap set to false is skipped.
local function set_keymaps(maps)
  local binds = {
    { maps.build,          { "build" } },
    { maps.test,           { "test" } },
    { maps.run,            { "run" } },
    { maps.build_test,     { "build", "test" } },
    { maps.build_run,      { "build", "run" } },
    { maps.build_test_run, { "build", "test", "run" } },
  }
  for _, b in ipairs(binds) do
    if b[1] then
      local steps = b[2]
      vim.keymap.set("n", b[1], function() M.run_chain(steps) end, { desc = "ChainBuild: " .. table.concat(steps, " -> ") })
    end
  end
  if maps.toggle then
    vim.keymap.set("n", maps.toggle, function() M.toggle() end, { desc = "ChainBuild: Toggle" })
  end
end

--- Initialize the plugin. Call this from your Neovim config.
--- @param opts table|nil Optional overrides (see README for full options)
function M.setup(opts)
  opts = opts or {}
  M._opts = deep_merge(defaults, opts)
  M._chains = M._opts.chains
  M._enabled = true

  set_keymaps(M._opts.keymaps)

  vim.api.nvim_create_user_command("ChainBuildEnable", function() M.enable() end, {})
  vim.api.nvim_create_user_command("ChainBuildDisable", function() M.disable() end, {})
  vim.api.nvim_create_user_command("ChainBuildToggle", function() M.toggle() end, {})
  vim.api.nvim_create_user_command("ChainBuildRun", function(c)
    local steps = vim.split(c.args, "%s+")
    M.run_chain(steps)
  end, { nargs = "+", complete = function() return { "build", "test", "run" } end })
end

return M
