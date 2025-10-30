local M = {}

-- Default configuration
local default_config = {
  root_dir = "~/thoughtworks",
  inbox_dir = "inbox",
  templates_dir = nil, -- nil = use plugin defaults
  date_format = "%Y-%m-%d",
  auto_update_modified = true,
  auto_calculate_review = true,

  note_types = {
    concept = {
      template = "concept.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting",
      },
    },
    practice = {
      template = "practice.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting",
      },
    },
    meeting = {
      template = "meeting.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting",
      },
    },
    profile = {
      template = "profile.md",
      defaults = {
        review_cycle = "monthly",
        confidence = 1,
        status = "fleeting",
      },
    },
    reference = {
      template = "reference.md",
      defaults = {
        review_cycle = "biweekly",
        confidence = 1,
        status = "fleeting",
      },
    },
    source = {
      template = "source.md",
      defaults = {
        review_cycle = "biweekly",
        confidence = 1,
        status = "fleeting",
      },
    },
    idea = {
      template = "idea.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting",
      },
    },
  },

  review_schedule = {
    [1] = { interval = 7, name = "weekly" },
    [2] = { interval = 7, name = "weekly" },
    [3] = { interval = 14, name = "biweekly" },
    [4] = { interval = 30, name = "monthly" },
    [5] = { interval = 90, name = "quarterly" },
  },

  ui = {
    select = nil, -- User can override with custom picker
  },

  keymaps = {
    enable = false,
    prefix = "<leader>n",
  },

  hooks = {
    post_create = nil,
    pre_process = nil,
    post_review = nil,
  },
}

-- Module-local config storage
local config = {}

-- Setup configuration
function M.setup(user_config)
  -- Deep merge user config with defaults
  config = vim.tbl_deep_extend("force", default_config, user_config or {})

  -- Validate configuration
  M.validate(config)

  return config
end

-- Get current configuration
function M.get()
  return config
end

-- Update configuration at runtime
function M.update(updates)
  config = vim.tbl_deep_extend("force", config, updates)
  M.validate(config)
end

-- Validate configuration
function M.validate(cfg)
  -- Validate root_dir exists
  local root_dir = vim.fn.expand(cfg.root_dir)
  if vim.fn.isdirectory(root_dir) == 0 then
    error(string.format("root_dir does not exist: %s (please create it manually)", cfg.root_dir))
  end

  -- Validate inbox_dir exists within root_dir
  local inbox_path = vim.fs.joinpath(root_dir, cfg.inbox_dir)
  if vim.fn.isdirectory(inbox_path) == 0 then
    error(string.format("inbox_dir does not exist: %s (please create it manually)", inbox_path))
  end

  -- Validate note types have templates
  for type_name, type_config in pairs(cfg.note_types) do
    if not type_config.template then
      vim.notify(
        string.format("Note type '%s' missing template, may cause errors", type_name),
        vim.log.levels.WARN
      )
    end

    if not type_config.defaults then
      vim.notify(
        string.format("Note type '%s' missing defaults, may cause errors", type_name),
        vim.log.levels.WARN
      )
    end
  end

  -- Validate review_schedule has all confidence levels 1-5
  for i = 1, 5 do
    if not cfg.review_schedule[i] then
      error(string.format("review_schedule missing confidence level %d", i))
    end

    if not cfg.review_schedule[i].interval then
      error(string.format("review_schedule[%d] missing interval", i))
    end
  end

  return true
end

return M
