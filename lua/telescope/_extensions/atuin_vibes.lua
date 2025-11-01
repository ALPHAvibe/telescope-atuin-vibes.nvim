local has_telescope, telescope = pcall(require, "telescope")
if not has_telescope then
  error("telescope-atuin-vibes.nvim requires telescope.nvim - https://github.com/nvim-telescope/telescope.nvim")
end

local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")
local entry_display = require("telescope.pickers.entry_display")

local M = {}

-- Configuration
local config = {
  pinned_file = vim.fn.stdpath("data") .. "/atuin_vibes_pinned.txt",
  limit = 10000,
}

-- Persistent floating terminal
local persistent_term = nil

-- Read pinned commands
local function read_pinned()
  local file = io.open(config.pinned_file, "r")
  if not file then return {} end

  local pinned = {}
  for line in file:lines() do
    pinned[line] = true
  end
  file:close()
  return pinned
end

-- Write pinned commands
local function write_pinned(pinned)
  local file = io.open(config.pinned_file, "w")
  if not file then return end

  for cmd, _ in pairs(pinned) do
    file:write(cmd .. "\n")
  end
  file:close()
end

-- Parse Atuin time format to Unix timestamp
local function parse_atuin_time(time_str)
  local year, month, day, hour, min, sec = time_str:match("(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")
  if year then
    return os.time({
      year = tonumber(year),
      month = tonumber(month),
      day = tonumber(day),
      hour = tonumber(hour),
      min = tonumber(min),
      sec = tonumber(sec),
    })
  end
  return nil
end

-- Format time ago (similar to Atuin)
local function format_time_ago(timestamp)
  local now = os.time()
  local diff = now - timestamp

  if diff < 60 then
    return string.format("%ds", diff), "DiagnosticOk"
  elseif diff < 3600 then
    return string.format("%dm", math.floor(diff / 60)), "DiagnosticOk"
  elseif diff < 86400 then
    return string.format("%dh", math.floor(diff / 3600)), "DiagnosticWarn"
  elseif diff < 2592000 then
    return string.format("%dd", math.floor(diff / 86400)), "DiagnosticError"
  elseif diff < 31536000 then
    return string.format("%dmo", math.floor(diff / 2592000)), "DiagnosticError"
  else
    return string.format("%dy", math.floor(diff / 31536000)), "DiagnosticError"
  end
end

-- Custom sorter that filters but preserves chronological order
local function chronological_sorter()
  return require("telescope.sorters").Sorter:new({
    scoring_function = function(_, prompt, _, entry)
      if not prompt or prompt == "" then
        return 1
      end

      local cmd_lower = entry.ordinal:lower()
      local prompt_lower = prompt:lower()

      -- Token-based matching
      for token in prompt_lower:gmatch("%S+") do
        if not cmd_lower:find(token, 1, true) then
          return -1
        end
      end

      return 1
    end,

    highlighter = function(_, prompt, display)
      if not prompt or prompt == "" then
        return {}
      end

      local highlights = {}
      local display_lower = display:lower()

      for token in prompt:lower():gmatch("%S+") do
        local start_pos = display_lower:find(token, 1, true)
        if start_pos then
          table.insert(highlights, {
            start = start_pos,
            finish = start_pos + #token - 1,
          })
        end
      end

      return highlights
    end,
  })
end

-- Main Atuin Vibes history picker
M.history = function(opts)
  opts = opts or {}

  local pinned = read_pinned()
  local entries = {}
  local cmd = string.format('atuin search --limit %d --reverse --format "{time}|||{relativetime}|||{command}"',
    config.limit)
  local handle = io.popen(cmd .. " 2>&1")

  if handle then
    local result = handle:read("*a")
    handle:close()

    for line in result:gmatch("[^\r\n]+") do
      local timestamp_str, relative_time, command = line:match("^(.-)|||(.-)|||(.*)$")

      if timestamp_str and command and command ~= "" then
        local timestamp = parse_atuin_time(timestamp_str)
        if timestamp then
          table.insert(entries, {
            command = command,
            timestamp = timestamp,
            relative_time = relative_time,
          })
        end
      end
    end
  end

  local function make_entry(entry)
    local time_str, time_hl = format_time_ago(entry.timestamp)

    local displayer = entry_display.create({
      separator = " ",
      items = {
        { width = 2 },
        { width = 6 },
        { remaining = true },
      },
    })

    return {
      value = entry.command,
      display = function(e)
        local indicator = pinned[e.value] and "📌" or "  "
        return displayer({
          { indicator, "Comment" },
          { time_str,  time_hl },
          e.value,
        })
      end,
      ordinal = entry.command,
      cmd = entry.command,
      timestamp = entry.timestamp,
    }
  end

  pickers.new(opts, {
    prompt_title = "Atuin Vibes - Command History (Ctrl-P to pin/unpin)",
    finder = finders.new_table({
      results = entries,
      entry_maker = make_entry,
    }),
    sorter = chronological_sorter(),
    attach_mappings = function(prompt_bufnr, map)
      actions.select_default:replace(function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          local toggleterm = require("toggleterm.terminal")
          local Terminal = toggleterm.Terminal

          if not persistent_term then
            persistent_term = Terminal:new({
              direction = "float",
              close_on_exit = false,
            })
          end

          if not persistent_term:is_open() then
            persistent_term:open()
          end

          vim.api.nvim_chan_send(persistent_term.job_id, selection.cmd .. "\n")
        end
      end)

      map("i", "<C-y>", function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          vim.api.nvim_put({ selection.cmd }, "c", true, true)
        end
      end)

      local function toggle_pin()
        local current_picker = action_state.get_current_picker(prompt_bufnr)
        local selection = action_state.get_selected_entry(prompt_bufnr)

        if selection then
          local cmd = selection.cmd
          if pinned[cmd] then
            pinned[cmd] = nil
            vim.notify("Unpinned: " .. cmd, vim.log.levels.INFO)
          else
            pinned[cmd] = true
            vim.notify("Pinned: " .. cmd, vim.log.levels.INFO)
          end
          write_pinned(pinned)

          current_picker:refresh(
            finders.new_table({
              results = entries,
              entry_maker = make_entry,
            }),
            { reset_prompt = false }
          )
        end
      end

      map("i", "<C-p>", toggle_pin)
      map("n", "<C-p>", toggle_pin)

      return true
    end,
  }):find()
end

-- Pinned commands picker
M.pinned = function(opts)
  opts = opts or {}
  local pinned = read_pinned()

  local history_map = {}
  local cmd = string.format('atuin search --limit %d --reverse --format "{time}|||{relativetime}|||{command}"',
    config.limit)
  local handle = io.popen(cmd .. " 2>&1")

  if handle then
    local result = handle:read("*a")
    handle:close()

    for line in result:gmatch("[^\r\n]+") do
      local timestamp_str, relative_time, command = line:match("^(.-)|||(.-)|||(.*)$")
      if timestamp_str and command then
        local timestamp = parse_atuin_time(timestamp_str)
        if timestamp and not history_map[command] then
          history_map[command] = {
            timestamp = timestamp,
            relative_time = relative_time,
          }
        end
      end
    end
  end

  local pinned_entries = {}
  for cmd, _ in pairs(pinned) do
    local history_entry = history_map[cmd]
    if history_entry then
      table.insert(pinned_entries, {
        command = cmd,
        timestamp = history_entry.timestamp,
        relative_time = history_entry.relative_time,
      })
    else
      table.insert(pinned_entries, {
        command = cmd,
        timestamp = 0,
        relative_time = "n/a",
      })
    end
  end

  table.sort(pinned_entries, function(a, b)
    return a.timestamp > b.timestamp
  end)

  local function make_entry(entry)
    local time_str, time_hl
    if entry.timestamp > 0 then
      time_str, time_hl = format_time_ago(entry.timestamp)
    else
      time_str = "n/a"
      time_hl = "Comment"
    end

    local displayer = entry_display.create({
      separator = " ",
      items = {
        { width = 2 },
        { width = 6 },
        { remaining = true },
      },
    })

    return {
      value = entry.command,
      display = function(e)
        return displayer({
          { "📌", "DiagnosticWarn" },
          { time_str, time_hl },
          entry.command,
        })
      end,
      ordinal = entry.command,
      cmd = entry.command,
    }
  end

  pickers.new(opts, {
    prompt_title = "📌 Atuin Vibes - Pinned Commands (Ctrl-P to unpin)",
    finder = finders.new_table({
      results = pinned_entries,
      entry_maker = make_entry,
    }),
    sorter = chronological_sorter(),
    attach_mappings = function(prompt_bufnr, map)
      actions.select_default:replace(function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          local toggleterm = require("toggleterm.terminal")
          local Terminal = toggleterm.Terminal

          if not persistent_term then
            persistent_term = Terminal:new({
              direction = "float",
              close_on_exit = false,
            })
          end

          if not persistent_term:is_open() then
            persistent_term:open()
          end

          vim.api.nvim_chan_send(persistent_term.job_id, selection.cmd .. "\n")
        end
      end)

      map("i", "<C-y>", function()
        actions.close(prompt_bufnr)
        local selection = action_state.get_selected_entry()
        if selection then
          vim.api.nvim_put({ selection.cmd }, "c", true, true)
        end
      end)

      local function toggle_pin()
        local current_picker = action_state.get_current_picker(prompt_bufnr)
        local selection = action_state.get_selected_entry(prompt_bufnr)

        if selection then
          local cmd = selection.cmd
          if pinned[cmd] then
            pinned[cmd] = nil
            vim.notify("Unpinned: " .. cmd, vim.log.levels.INFO)
          else
            pinned[cmd] = true
            vim.notify("Pinned: " .. cmd, vim.log.levels.INFO)
          end
          write_pinned(pinned)

          local updated_entries = {}
          for pinned_cmd, _ in pairs(pinned) do
            local history_entry = history_map[pinned_cmd]
            if history_entry then
              table.insert(updated_entries, {
                command = pinned_cmd,
                timestamp = history_entry.timestamp,
                relative_time = history_entry.relative_time,
              })
            else
              table.insert(updated_entries, {
                command = pinned_cmd,
                timestamp = 0,
                relative_time = "n/a",
              })
            end
          end

          table.sort(updated_entries, function(a, b)
            return a.timestamp > b.timestamp
          end)

          current_picker:refresh(
            finders.new_table({
              results = updated_entries,
              entry_maker = make_entry,
            }),
            { reset_prompt = false }
          )
        end
      end

      map("i", "<C-p>", toggle_pin)
      map("n", "<C-p>", toggle_pin)

      return true
    end,
  }):find()
end

-- Toggle terminal
M.toggle_terminal = function()
  if persistent_term then
    persistent_term:toggle()
  else
    vim.notify("No Atuin Vibes terminal session exists yet", vim.log.levels.INFO)
  end
end

-- Setup function
M.setup = function(ext_config)
  config = vim.tbl_deep_extend("force", config, ext_config or {})
end

return telescope.register_extension({
  setup = M.setup,
  exports = {
    atuin_vibes = M.history,
    history = M.history,
    pinned = M.pinned,
    toggle_terminal = M.toggle_terminal,
  },
})
