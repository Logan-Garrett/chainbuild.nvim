local M = {}

M._enabled = false
M._chains = {}
M._opts = {}

local defaults = {
  chains = {
    rust = {
      build = "cargo build",
      test  = "cargo test",
      run   = "cargo run",
    },
    go = {
      build = "go build ./...",
      test  = "go test ./...",
      run   = "go run .",
    },
    python = {
      run  = "python3 %",
      test = "pytest",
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
    typescript = {
      build = "npm run build",
      test  = "npm test",
      run   = "npx ts-node %",
    },
    javascript = {
      test = "npm test",
      run  = "node %",
    },
    lua = {
      run  = "lua %",
      test = "busted",
    },
    zig = {
      build = "zig build",
      test  = "zig build test",
      run   = "zig build run",
    },
    cs = {
      build = "dotnet build",
      test  = "dotnet test",
      run   = "dotnet run",
    },
    ocaml = {
      build = "dune build",
      test  = "dune test",
      run   = "dune exec .",
    },
    scala = {
      build = "sbt compile",
      test  = "sbt test",
      run   = "sbt run",
    },
    java = {
      build = "mvn compile",
      test  = "mvn test",
      run   = "mvn exec:java",
    },
    sh = {
      run = "bash %",
    },
  },
  open_strategy = "split", -- "split", "vsplit", or "float"
  float_opts = {
    width = 0.8,
    height = 0.6,
  },
  notify = true,
  keymaps = {
    build         = "<leader>rb",
    test          = "<leader>rt",
    run           = "<leader>rr",
    build_test    = "<leader>rbt",
    build_run     = "<leader>rbr",
    build_test_run = "<leader>ra",
    toggle        = "<leader>re",
  },
}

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

function M.is_enabled()
  return M._enabled
end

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
