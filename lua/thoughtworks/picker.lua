local M = {}

-- Select from items using configured picker
function M.select(items, opts, on_choice)
  local config = require("thoughtworks.config").get()

  -- Try user-provided picker first
  if config.ui.select then
    local success, err = pcall(function()
      config.ui.select(items, opts, on_choice)
    end)

    if not success then
      vim.notify(
        "Custom picker failed, falling back to vim.ui.select: " .. tostring(err),
        vim.log.levels.WARN
      )
      M._default_select(items, opts, on_choice)
    end
  else
    -- Use default vim.ui.select
    M._default_select(items, opts, on_choice)
  end
end

-- Default vim.ui.select implementation
function M._default_select(items, opts, on_choice)
  vim.ui.select(items, {
    prompt = opts.prompt or "Select:",
    format_item = opts.format_item or function(item)
      if type(item) == "table" and item.display then
        return item.display
      end
      return tostring(item)
    end,
  }, function(choice, idx)
    if choice then
      on_choice(choice, idx)
    end
  end)
end

return M
