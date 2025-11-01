-- User commands
vim.api.nvim_create_user_command("AtuinVibesSearch", function()
  require("telescope").extensions.atuin_vibes.history()
end, {})

vim.api.nvim_create_user_command("AtuinVibesPinned", function()
  require("telescope").extensions.atuin_vibes.pinned()
end, {})

vim.api.nvim_create_user_command("AtuinVibesToggleTerminal", function()
  require("telescope").extensions.atuin_vibes.toggle_terminal()
end, {})
