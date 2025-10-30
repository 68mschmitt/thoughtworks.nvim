local M = {}

-- Get plugin root directory
function M.get_plugin_root()
  local source = debug.getinfo(1, "S").source:sub(2)
  local plugin_root = vim.fn.fnamemodify(source, ":h:h:h")
  return plugin_root
end

-- Get template file path (user custom → plugin defaults)
function M.get_template_path(note_type)
  local config = require("thoughtworks.config").get()
  local note_config = config.note_types[note_type]

  if not note_config then
    error(string.format("Unknown note type: %s", note_type))
  end

  local template_name = note_config.template

  -- Priority 1: User custom templates
  if config.templates_dir then
    local user_path = vim.fs.joinpath(vim.fn.expand(config.templates_dir), template_name)
    if vim.fn.filereadable(user_path) == 1 then
      return user_path
    end
  end

  -- Priority 2: Plugin defaults
  local plugin_root = M.get_plugin_root()
  local default_path = vim.fs.joinpath(plugin_root, "defaults", "templates", template_name)

  if vim.fn.filereadable(default_path) == 0 then
    error(string.format("Template not found: %s", template_name))
  end

  return default_path
end

-- Load template as array of lines
function M.load_template(note_type)
  local path = M.get_template_path(note_type)
  local lines = vim.fn.readfile(path)
  return lines
end

-- Expand template variables
function M.expand_variables(lines, vars)
  local expanded = {}

  for _, line in ipairs(lines) do
    local expanded_line = line

    -- Replace each variable
    for var_name, var_value in pairs(vars) do
      local pattern = "{{" .. var_name .. "}}"
      expanded_line = expanded_line:gsub(pattern, tostring(var_value), 1)
    end

    table.insert(expanded, expanded_line)
  end

  return expanded
end

-- Load and expand template in one call
function M.load_and_expand(note_type, vars)
  local lines = M.load_template(note_type)
  return M.expand_variables(lines, vars)
end

return M
