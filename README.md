# chainbuild.nvim

Chain **build**, **test**, and **run** commands per filetype in Neovim. Commands are joined with `&&` so the chain stops on first failure.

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

## Keymaps

| Key | Action |
|---|---|
| `<leader>rb` | Build |
| `<leader>rt` | Test |
| `<leader>rr` | Run |
| `<leader>rbt` | Build + Test |
| `<leader>rbr` | Build + Run |
| `<leader>ra` | Build + Test + Run |
| `<leader>re` | Toggle enable/disable |

All keymaps are configurable. Set any to `false` to disable it.

## Commands

| Command | Description |
|---|---|
| `:ChainBuildEnable` | Enable the plugin |
| `:ChainBuildDisable` | Disable the plugin |
| `:ChainBuildToggle` | Toggle enable/disable |
| `:ChainBuildRun build test run` | Run an arbitrary chain of steps |

## Supported Languages

### Systems
| Language | Build | Test | Run |
|---|---|---|---|
| Rust | `cargo build` | `cargo test` | `cargo run` |
| C | `make` | `make test` | `make run` |
| C++ | `make` | `make test` | `make run` |
| Zig | `zig build` | `zig build test` | `zig build run` |
| Go | `go build ./...` | `go test ./...` | `go run .` |

### JVM
| Language | Build | Test | Run |
|---|---|---|---|
| Java | `mvn compile` | `mvn test` | `mvn exec:java` |
| Scala | `sbt compile` | `sbt test` | `sbt run` |
| Kotlin | `gradle build` | `gradle test` | `gradle run` |
| Groovy | - | - | `groovy %` |
| Clojure | - | `lein test` | `lein run` |

### .NET
| Language | Build | Test | Run |
|---|---|---|---|
| C# | `dotnet build` | `dotnet test` | `dotnet run` |
| F# | `dotnet build` | `dotnet test` | `dotnet run` |

### Web / Scripting
| Language | Build | Test | Run |
|---|---|---|---|
| TypeScript | `npm run build` | `npm test` | `npx ts-node %` |
| JavaScript | - | `npm test` | `node %` |
| Python | - | `pytest` | `python3 %` |
| Ruby | - | `bundle exec rspec` | `ruby %` |
| PHP | - | `vendor/bin/phpunit` | `php %` |
| Perl | - | `prove -l` | `perl %` |
| Lua | - | `busted` | `lua %` |

### Functional / ML
| Language | Build | Test | Run |
|---|---|---|---|
| OCaml | `dune build` | `dune test` | `dune exec .` |
| Haskell | `stack build` | `stack test` | `stack run` |
| Elixir | `mix compile` | `mix test` | `mix run` |
| Erlang | `rebar3 compile` | `rebar3 eunit` | `rebar3 shell` |

### Other Compiled
| Language | Build | Test | Run |
|---|---|---|---|
| Swift | `swift build` | `swift test` | `swift run` |
| Dart | - | `dart test` | `dart run %` |
| Nim | `nim compile %` | - | `nim run %` |
| Crystal | `crystal build %` | `crystal spec` | `crystal run %` |
| V | `v %` | `v test .` | `v run %` |

### Shell
| Language | Build | Test | Run |
|---|---|---|---|
| Bash/sh | - | - | `bash %` |
| Zsh | - | - | `zsh %` |

### Config / Data (lint as "build")
| Filetype | Build | Test | Run |
|---|---|---|---|
| YAML | `yamllint %` | - | - |
| JSON | `jq . %` | - | - |
| Dockerfile | `docker build .` | - | - |

> `%` is replaced with the current file path at runtime.

## Adding a New Language

Add a new entry to the `chains` table in your setup call. The key must match the **vim filetype** (check with `:set ft?` in a file of that type).

```lua
require("chainbuild").setup({
  chains = {
    -- Each key is a vim filetype
    r = {
      test = "Rscript -e 'testthat::test_dir(\"tests\")'",
      run  = "Rscript %",
    },
    julia = {
      test = "julia -e 'using Pkg; Pkg.test()'",
      run  = "julia %",
    },
  },
})
```

Your custom chains are **merged** with the defaults — you don't lose built-in languages when adding new ones. To override a default, just use the same filetype key.

### Steps

Each language can define up to three steps:

- **`build`** - Compile, transpile, or lint
- **`test`** - Run test suite
- **`run`** - Execute the project or current file

All steps are optional. If a step isn't defined for a language, it's skipped in the chain.

## Configuration

```lua
require("chainbuild").setup({
  -- Add or override language chains
  chains = {
    r = {
      run = "Rscript %",
    },
  },

  -- Terminal output: "split" (default), "vsplit", or "float"
  open_strategy = "split",

  -- Floating window size (fraction of editor, only used with "float")
  float_opts = {
    width = 0.8,
    height = 0.6,
  },

  -- Show [chainbuild] notifications on run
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
cb.enable()                      -- Enable the plugin
cb.disable()                     -- Disable the plugin
cb.toggle()                      -- Toggle enable/disable
cb.is_enabled()                  -- Returns boolean
```

## License

MIT
