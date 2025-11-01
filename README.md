# telescope-atuin-vibes.nvim

A [Telescope](https://github.com/nvim-telescope/telescope.nvim) extension for [Atuin](https://github.com/atuinsh/atuin) shell history with advanced features and good vibes! ✨

## ✨ Features

- 📌 **Pin commands** for quick access
- ⏰ **Colored timestamps** (green → yellow → red by age)
- 🔍 **Token-based filtering** (like native Atuin)
- 🖥️ **Execute in floating terminal** via toggleterm
- 📝 **Insert at cursor** without executing
- 💾 **Persistent pins** across sessions
- 🎯 **Most recent commands first**
- ✨ **Good vibes only**

## 📦 Requirements

- [Neovim](https://neovim.io/) >= 0.9.0
- [Telescope.nvim](https://github.com/nvim-telescope/telescope.nvim)
- [Atuin](https://github.com/atuinsh/atuin) >= 18.0
- [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) (optional, for terminal execution)

## 📥 Installation

### [lazy.nvim](https://github.com/folke/lazy.nvim)

Add to your `~/.config/nvim/lua/plugins/telescope-atuin-vibes.lua`:
```lua
return {
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "ALPHAvibe/telescope-atuin-vibes.nvim",
    "akinsho/toggleterm.nvim",  -- optional
  },
  config = function()
    require("telescope").setup({
      extensions = {
        atuin_vibes = {
          -- custom config here (optional)
        }
      }
    })
    
    -- Load the extension
    require("telescope").load_extension("atuin_vibes")
    
    -- Optional: Set up keymaps
    vim.keymap.set("n", "<leader>ah", "<cmd>Telescope atuin_vibes<cr>", { desc = "Atuin Vibes History" })
    vim.keymap.set("n", "<leader>ap", "<cmd>Telescope atuin_vibes pinned<cr>", { desc = "Atuin Vibes Pinned" })
    
    -- Optional: F7 to toggle terminal
    vim.keymap.set("n", "<F7>", function()
      require("telescope").extensions.atuin_vibes.toggle_terminal()
    end, { desc = "Toggle Atuin Vibes Terminal" })
    
    vim.keymap.set("t", "<F7>", function()
      require("telescope").extensions.atuin_vibes.toggle_terminal()
    end, { desc = "Toggle Atuin Vibes Terminal" })
  end,
}
```

**Or** add it to your existing telescope config:
```lua
return {
  "ALPHAvibe/telescope-atuin-vibes.nvim",
  dependencies = {
    "nvim-telescope/telescope.nvim",
    "akinsho/toggleterm.nvim",  -- optional
  },
  config = function()
    require("telescope").load_extension("atuin_vibes")
    
    -- Set up keymaps
    vim.keymap.set("n", "<leader>ah", "<cmd>Telescope atuin_vibes<cr>")
    vim.keymap.set("n", "<leader>ap", "<cmd>Telescope atuin_vibes pinned<cr>")
  end,
}
```

### [packer.nvim](https://github.com/wbthomason/packer.nvim)

Add to your `~/.config/nvim/lua/plugins.lua` or `init.lua`:
```lua
use {
  'ALPHAvibe/telescope-atuin-vibes.nvim',
  requires = {
    'nvim-telescope/telescope.nvim',
    'akinsho/toggleterm.nvim',  -- optional
  },
  config = function()
    require('telescope').setup({
      extensions = {
        atuin_vibes = {
          -- custom config here (optional)
        }
      }
    })
    
    -- Load the extension
    require('telescope').load_extension('atuin_vibes')
    
    -- Set up keymaps
    vim.keymap.set('n', '<leader>ah', '<cmd>Telescope atuin_vibes<cr>', { desc = 'Atuin Vibes History' })
    vim.keymap.set('n', '<leader>ap', '<cmd>Telescope atuin_vibes pinned<cr>', { desc = 'Atuin Vibes Pinned' })
    
    -- Optional: F7 to toggle terminal
    vim.keymap.set('n', '<F7>', function()
      require('telescope').extensions.atuin_vibes.toggle_terminal()
    end, { desc = 'Toggle Atuin Vibes Terminal' })
    
    vim.keymap.set('t', '<F7>', function()
      require('telescope').extensions.atuin_vibes.toggle_terminal()
    end, { desc = 'Toggle Atuin Vibes Terminal' })
  end
}
```

Then run `:PackerSync` to install.

### [vim-plug](https://github.com/junegunn/vim-plug)

Add to your `init.vim`:
```vim
Plug 'nvim-telescope/telescope.nvim'
Plug 'akinsho/toggleterm.nvim'
Plug 'ALPHAvibe/telescope-atuin-vibes.nvim'
```

Then in your Lua config:
```lua
require('telescope').load_extension('atuin_vibes')

-- Set up keymaps
vim.keymap.set('n', '<leader>ah', '<cmd>Telescope atuin_vibes<cr>')
vim.keymap.set('n', '<leader>ap', '<cmd>Telescope atuin_vibes pinned<cr>')
```

## 🚀 Usage

### Commands
```vim
:Telescope atuin_vibes                " Open Atuin Vibes history
:Telescope atuin_vibes history        " Same as above
:Telescope atuin_vibes pinned         " Open pinned commands
:Telescope atuin_vibes toggle_terminal " Toggle the floating terminal

" Or use the provided commands
:AtuinVibesSearch
:AtuinVibesPinned
:AtuinVibesToggleTerminal
```

### Recommended Keymaps
```lua
-- Atuin Vibes keymaps
vim.keymap.set("n", "<leader>ah", "<cmd>Telescope atuin_vibes<cr>", { desc = "Atuin Vibes History" })
vim.keymap.set("n", "<leader>ap", "<cmd>Telescope atuin_vibes pinned<cr>", { desc = "Atuin Vibes Pinned" })

-- Toggle terminal (works in both normal and terminal mode)
vim.keymap.set("n", "<F7>", function()
  require("telescope").extensions.atuin_vibes.toggle_terminal()
end, { desc = "Toggle Atuin Vibes Terminal" })

vim.keymap.set("t", "<F7>", function()
  require("telescope").extensions.atuin_vibes.toggle_terminal()
end, { desc = "Toggle Atuin Vibes Terminal" })
```

### Picker Keybindings

Inside the Atuin Vibes picker:

| Key | Action |
|-----|--------|
| `<CR>` | Execute command in floating terminal |
| `<C-y>` | Insert command at cursor (without executing) |
| `<C-p>` | Pin/unpin command |
| `<Esc>` / `<C-c>` | Close picker |

## ⚙️ Configuration

Full configuration example with defaults:
```lua
require("telescope").setup({
  extensions = {
    atuin_vibes = {
      -- Path to store pinned commands
      pinned_file = vim.fn.stdpath("data") .. "/atuin_vibes_pinned.txt",
      
      -- Maximum number of history entries to fetch
      limit = 10000,
    }
  }
})

-- Load the extension
require("telescope").load_extension("atuin_vibes")
```

## 📸 Screenshots

_Add screenshots here_

## 🎯 Workflow Examples

### Quick Command Execution
1. Press `<leader>ah` to open history
2. Type to filter commands (e.g., "git push")
3. Press `<CR>` to execute in floating terminal
4. Press `<F7>` to hide terminal (command keeps running)

### Pin Your Favorites
1. Open history with `<leader>ah`
2. Navigate to a frequently used command
3. Press `<C-p>` to pin it
4. Access pinned commands anytime with `<leader>ap`

## 🙏 Acknowledgments

- [Atuin](https://github.com/atuinsh/atuin) - Magical shell history
- [Telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) - Fuzzy finder framework
- [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) - Terminal management

## 🐛 Known Issues

- Delete functionality is not implemented due to Atuin API limitations with complex commands
- Requires Atuin format string support (Atuin >= 18.0)

## 💡 Tips

- Use `<C-p>` to quickly pin frequently used commands
- Press `<F7>` to toggle the terminal while keeping processes running in background
- Token-based search: type "git push" to find all commands containing both "git" and "push"
- Pins are stored in `~/.local/share/nvim/atuin_vibes_pinned.txt` and persist across sessions
- The floating terminal reuses the same session - your command history stays in one place!

---

Made with ✨ good vibes ✨
