local M = {}

-- Parse YAML frontmatter from lines
function M.parse_frontmatter(lines)
  if not lines or #lines == 0 or lines[1] ~= "---" then
    return nil, 0, 0
  end

  -- Find closing delimiter
  local end_idx = nil
  for i = 2, #lines do
    if lines[i] == "---" then
      end_idx = i
      break
    end
  end

  if not end_idx then
    return nil, 0, 0
  end

  -- Parse YAML (simple key: value format)
  local metadata = {}
  for i = 2, end_idx - 1 do
    local line = lines[i]
    local key, value = line:match("^([^:]+):%s*(.*)$")

    if key then
      key = vim.trim(key)
      value = vim.trim(value)

      -- Handle special types
      if value == "[]" or value == "" then
        metadata[key] = {}
      elseif value:match("^%d+$") then
        metadata[key] = tonumber(value)
      elseif value:match("^%[.+%]$") then
        -- Simple array parsing: [item1, item2]
        local array_content = value:match("^%[(.+)%]$")
        local items = {}
        for item in array_content:gmatch("[^,]+") do
          table.insert(items, vim.trim(item))
        end
        metadata[key] = items
      else
        metadata[key] = value
      end
    end
  end

  return metadata, 1, end_idx
end

-- Update frontmatter in buffer
function M.update_frontmatter(bufnr, updates)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local metadata, start_idx, end_idx = M.parse_frontmatter(lines)

  if not metadata then
    vim.notify("No frontmatter found", vim.log.levels.WARN)
    return false
  end

  -- Merge updates
  metadata = vim.tbl_extend("force", metadata, updates)

  -- Rebuild YAML frontmatter
  local new_fm = { "---" }
  local keys = vim.tbl_keys(metadata)
  table.sort(keys) -- Consistent ordering

  for _, key in ipairs(keys) do
    local value = metadata[key]
    if type(value) == "table" then
      if vim.tbl_isempty(value) then
        table.insert(new_fm, key .. ": []")
      else
        -- Simple array formatting
        table.insert(new_fm, key .. ": [" .. table.concat(value, ", ") .. "]")
      end
    else
      table.insert(new_fm, key .. ": " .. tostring(value))
    end
  end
  table.insert(new_fm, "---")

  -- Replace frontmatter in buffer
  vim.api.nvim_buf_set_lines(bufnr, start_idx - 1, end_idx, false, new_fm)

  return true
end

-- Get metadata from buffer
function M.get_metadata(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local metadata, _, _ = M.parse_frontmatter(lines)
  return metadata
end

return M
