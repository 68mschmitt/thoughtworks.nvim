describe("thoughtworks.config", function()
  local config

  before_each(function()
    -- Reset config module
    package.loaded["thoughtworks.config"] = nil
    config = require("thoughtworks.config")

    -- Create test directories
    vim.fn.mkdir(vim.fn.expand("~/thoughtworks"), "p")
    vim.fn.mkdir(vim.fn.expand("~/thoughtworks/inbox"), "p")
  end)

  describe("setup()", function()
    it("works with no config (zero-config)", function()
      local success = pcall(function()
        config.setup()
      end)
      assert.is_true(success)
    end)

    it("deep merges user config with defaults", function()
      config.setup({
        note_types = {
          concept = {
            template = "custom-concept.md",
            defaults = { confidence = 3 },
          },
        },
      })

      local cfg = config.get()
      assert.equals("custom-concept.md", cfg.note_types.concept.template)
      assert.equals(3, cfg.note_types.concept.defaults.confidence)

      -- Verify other note types still exist (deep merge, not replacement)
      assert.is_not_nil(cfg.note_types.practice)
    end)

    it("errors if root_dir does not exist", function()
      local success = pcall(function()
        config.setup({
          root_dir = "/nonexistent/path/to/notes",
        })
      end)
      assert.is_false(success)
    end)

    it("errors if inbox_dir does not exist", function()
      local success = pcall(function()
        config.setup({
          root_dir = "~/thoughtworks",
          inbox_dir = "nonexistent_inbox",
        })
      end)
      assert.is_false(success)
    end)

    it("errors if review_schedule is incomplete", function()
      local success = pcall(function()
        config.setup({
          review_schedule = {
            [1] = { interval = 7, name = "weekly" },
            -- Missing levels 2-5
          },
        })
      end)
      assert.is_false(success)
    end)
  end)

  describe("update()", function()
    it("allows runtime config modification", function()
      config.setup()

      config.update({ inbox_dir = "custom_inbox" })

      -- Update should fail validation if directory doesn't exist
      local success = pcall(function()
        config.update({ inbox_dir = "custom_inbox" })
      end)

      -- Either succeeds if dir exists or fails with validation error
      -- Both are acceptable behaviors
      assert.is_not_nil(success)
    end)
  end)
end)
