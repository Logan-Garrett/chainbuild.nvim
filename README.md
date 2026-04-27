# chainbuild.nvim

Chain build, test, and run commands per filetype. Commands are joined with `&&` so the chain stops on first failure.

## Install

**lazy.nvim**
```lua
{
  "Logan-Garrett/chainbuild.nvim",
  config = function()
    require("chainbuild").setup()
  end,
}
```

**packer.nvim**
```lua
use {
  "Logan-Garrett/chainbuild.nvim",
  config = function()
    require("chainbuild").setup()
  end,
}
```

## Usage

### Default Keymaps

| Key | Action |
|---|---|
| `<leader>rb` | Build |
| `<leader>rt` | Build + Test |
| `<leader>rr` | Build + Run |
| `<leader>rbt` | Build + Test |
| `<leader>rbr` | Build + Run |
| `<leader>ra` | Build + Test + Run |
| `<leader>re` | Toggle enable/disable |

### Commands

- `:ChainBuildEnable` - Enable
- `:ChainBuildDisable` - Disable
- `:ChainBuildToggle` - Toggle
- `:ChainBuildRun build test run` - Run arbitrary step chain

### Default Language Support

Rust, Go, Python, C, C++, TypeScript, JavaScript, Lua, Zig

## Configuration

```lua
require("chainbuild").setup({
  -- Override or add language chains
  chains = {
    java = {
      build = "mvn compile",
      test  = "mvn test",
      run   = "mvn exec:java",
    },
  },

  -- Terminal strategy: "split", "vsplit", or "float"
  open_strategy = "split",

  -- Float window size (fraction of editor)
  float_opts = {
    width = 0.8,
    height = 0.6,
  },

  -- Show notifications
  notify = true,

  -- Remap or disable keymaps (set to false to disable)
  keymaps = {
    build          = "<leader>rb",
    test           = "<leader>rt",
    run            = "<leader>rr",
    build_test     = "<leader>rbt",
    build_run      = "<leader>rbr",
    build_test_run = "<leader>ra",
    toggle         = "<leader>re",
  },
})
```

## API

```lua
local cb = require("chainbuild")

cb.run_chain({"build", "test"})  -- Run specific steps
cb.enable()
cb.disable()
cb.toggle()
cb.is_enabled()  -- Returns boolean
```

## License

MIT
