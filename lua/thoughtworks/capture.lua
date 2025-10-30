local M = {}

-- Position cursor after frontmatter
local function position_cursor_after_frontmatter(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)

  -- Find end of frontmatter
  local content_start = 1
  if lines[1] == "---" then
    for i = 2, #lines do
      if lines[i] == "---" then
        content_start = i + 1
        break
      end
    end
  end

  -- Skip empty lines
  while content_start <= #lines and vim.trim(lines[content_start]) == "" do
    content_start = content_start + 1
  end

  -- Skip heading line if present
  if lines[content_start] and lines[content_start]:match("^#%s+") then
    content_start = content_start + 1

    -- Skip empty line after heading
    if lines[content_start] and vim.trim(lines[content_start]) == "" then
      content_start = content_start + 1
    end
  end

  -- Set cursor position
  vim.api.nvim_win_set_cursor(0, { content_start, 0 })

  -- Enter insert mode
  vim.cmd("startinsert")
end

-- Execute hook safely
local function execute_hook(hook_name, ...)
  local config = require("thoughtworks.config").get()
  local hook = config.hooks[hook_name]

  if not hook or type(hook) ~= "function" then
    return
  end

  local success, err = pcall(hook, ...)

  if not success then
    vim.notify(string.format("Hook '%s' failed: %s", hook_name, tostring(err)), vim.log.levels.WARN)
  end
end

-- Create a new note
function M.create_note(note_type, title)
  local config = require("thoughtworks.config").get()
  local utils = require("thoughtworks.utils")
  local templates = require("thoughtworks.templates")
  local review = require("thoughtworks.review")

  -- Generate note metadata
  local uuid = utils.generate_uuid()
  local slug = utils.slugify(title)
  local current_date = os.date(config.date_format)
  local current_time = os.date("%H:%M")
  local timestamp = os.date("%Y-%m-%d-%H-%M")

  -- Get note type defaults
  local note_config = config.note_types[note_type]
  if not note_config or not note_config.defaults then
    error(string.format("Note type '%s' not configured properly", note_type))
  end

  local defaults = note_config.defaults
  local confidence = defaults.confidence or 1
  local status = defaults.status or "fleeting"
  local review_cycle = defaults.review_cycle or "weekly"

  -- Calculate next review date
  local next_review, _ = review.calculate_next_review(confidence, current_date)

  -- Create filename
  local filename = string.format("%s-%s.md", timestamp, slug)
  local root_dir = vim.fn.expand(config.root_dir)
  local inbox_path = vim.fs.joinpath(root_dir, config.inbox_dir)
  local filepath = vim.fs.joinpath(inbox_path, filename)

  -- Load and expand template
  local vars = {
    id = uuid,
    type = note_type,
    status = status,
    created = current_date,
    modified = current_date,
    confidence = confidence,
    review_cycle = review_cycle,
    next_review = next_review,
    date = current_date,
    time = current_time,
    title = title,
  }

  local lines = templates.load_and_expand(note_type, vars)

  -- Write file
  vim.fn.writefile(lines, filepath)

  -- Open file
  vim.cmd("edit " .. vim.fn.fnameescape(filepath))

  -- Position cursor
  local bufnr = vim.api.nvim_get_current_buf()
  position_cursor_after_frontmatter(bufnr)

  -- Execute post-create hook
  execute_hook("post_create", filepath, note_type)

  return filepath
end

-- Quick capture workflow
function M.quick_capture()
  local config = require("thoughtworks.config").get()
  local picker = require("thoughtworks.picker")

  -- Get note types
  local note_types = vim.tbl_keys(config.note_types)
  table.sort(note_types)

  picker.select(note_types, {
    prompt = "Select note type:",
  }, function(note_type)
    if not note_type then
      return
    end

    vim.ui.input({
      prompt = "Note title: ",
    }, function(title)
      if not title or title == "" then
        return
      end

      -- Create note with error handling
      local success, result = pcall(function()
        return M.create_note(note_type, title)
      end)

      if not success then
        vim.notify("Failed to create note: " .. tostring(result), vim.log.levels.ERROR)
      else
        vim.notify(string.format("Created note: %s", vim.fn.fnamemodify(result, ":t")), vim.log.levels.INFO)
      end
    end)
  end)
end

return M
