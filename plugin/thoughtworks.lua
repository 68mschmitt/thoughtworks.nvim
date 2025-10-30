-- Only load once
if vim.g.loaded_thoughtworks then
  return
end
vim.g.loaded_thoughtworks = 1

-- Setup autocommands
local function setup_autocommands()
  local group = vim.api.nvim_create_augroup("Thoughtworks", { clear = true })

  -- Auto-update modified date on save
  vim.api.nvim_create_autocmd("BufWritePre", {
    group = group,
    pattern = "*.md",
    callback = function(args)
      local config = require("thoughtworks.config").get()

      -- Check if auto-update is enabled
      if not config or not config.auto_update_modified then
        return
      end

      -- Check if file is within root_dir
      local filepath = vim.api.nvim_buf_get_name(args.buf)
      local root_dir = vim.fn.expand(config.root_dir)

      filepath = vim.fs.normalize(filepath)
      root_dir = vim.fs.normalize(root_dir)

      if not vim.startswith(filepath, root_dir) then
        return
      end

      -- Update modified date
      local metadata = require("thoughtworks.metadata")
      local date = os.date(config.date_format)
      metadata.update_frontmatter(args.buf, { modified = date })
    end,
  })
end

-- Setup commands
local function setup_commands()
  -- Quick capture
  vim.api.nvim_create_user_command("NoteCaptureQuick", function()
    require("thoughtworks.capture").quick_capture()
  end, { desc = "Quick capture note" })

  vim.api.nvim_create_user_command("NCQ", function()
    require("thoughtworks.capture").quick_capture()
  end, { desc = "Quick capture note (alias)" })

  -- Metadata commands
  vim.api.nvim_create_user_command("NoteConfidenceSet", function(opts)
    local confidence = tonumber(opts.args)
    if not confidence or confidence < 1 or confidence > 5 then
      vim.notify("Confidence must be between 1 and 5", vim.log.levels.ERROR)
      return
    end

    local metadata = require("thoughtworks.metadata")
    local bufnr = vim.api.nvim_get_current_buf()
    metadata.update_frontmatter(bufnr, { confidence = confidence })
  end, {
    nargs = 1,
    desc = "Set note confidence (1-5)",
  })

  vim.api.nvim_create_user_command("NoteConfidenceInc", function()
    local metadata = require("thoughtworks.metadata")
    local bufnr = vim.api.nvim_get_current_buf()
    local current = metadata.get_metadata(bufnr)

    if not current or not current.confidence then
      vim.notify("No confidence value found", vim.log.levels.WARN)
      return
    end

    local new_confidence = math.min(current.confidence + 1, 5)
    metadata.update_frontmatter(bufnr, { confidence = new_confidence })
  end, { desc = "Increment note confidence" })

  vim.api.nvim_create_user_command("NoteConfidenceDec", function()
    local metadata = require("thoughtworks.metadata")
    local bufnr = vim.api.nvim_get_current_buf()
    local current = metadata.get_metadata(bufnr)

    if not current or not current.confidence then
      vim.notify("No confidence value found", vim.log.levels.WARN)
      return
    end

    local new_confidence = math.max(current.confidence - 1, 1)
    metadata.update_frontmatter(bufnr, { confidence = new_confidence })
  end, { desc = "Decrement note confidence" })

  vim.api.nvim_create_user_command("NoteStatusSet", function(opts)
    local valid_statuses = { "fleeting", "processing", "evergreen", "archived" }
    local status = opts.args

    if not vim.tbl_contains(valid_statuses, status) then
      vim.notify("Invalid status. Must be: fleeting, processing, evergreen, or archived", vim.log.levels.ERROR)
      return
    end

    local metadata = require("thoughtworks.metadata")
    local bufnr = vim.api.nvim_get_current_buf()
    metadata.update_frontmatter(bufnr, { status = status })
  end, {
    nargs = 1,
    complete = function()
      return { "fleeting", "processing", "evergreen", "archived" }
    end,
    desc = "Set note status",
  })

  vim.api.nvim_create_user_command("NoteStatusNext", function()
    local metadata = require("thoughtworks.metadata")
    local bufnr = vim.api.nvim_get_current_buf()
    local current = metadata.get_metadata(bufnr)

    if not current or not current.status then
      vim.notify("No status found", vim.log.levels.WARN)
      return
    end

    local status_cycle = { "fleeting", "processing", "evergreen", "archived" }
    local current_idx = vim.tbl_contains(status_cycle, current.status) and vim.fn.index(status_cycle, current.status) + 1
      or 1

    local next_idx = (current_idx % #status_cycle) + 1
    local next_status = status_cycle[next_idx]

    metadata.update_frontmatter(bufnr, { status = next_status })
  end, { desc = "Cycle to next note status" })

  vim.api.nvim_create_user_command("NoteUpdateReview", function()
    local metadata = require("thoughtworks.metadata")
    local review = require("thoughtworks.review")
    local bufnr = vim.api.nvim_get_current_buf()
    local current = metadata.get_metadata(bufnr)

    if not current or not current.confidence then
      vim.notify("No confidence value found", vim.log.levels.WARN)
      return
    end

    local next_review, cycle_name = review.calculate_next_review(current.confidence)
    metadata.update_frontmatter(bufnr, {
      next_review = next_review,
      review_cycle = cycle_name,
    })

    vim.notify(string.format("Next review: %s (%s)", next_review, cycle_name), vim.log.levels.INFO)
  end, { desc = "Update review date based on confidence" })

  -- Find/filter commands
  vim.api.nvim_create_user_command("NoteFindAll", function()
    local scanner = require("thoughtworks.scanner")
    local picker = require("thoughtworks.picker")

    local notes = scanner.scan_notes()

    picker.select(notes, {
      prompt = "Select note:",
      format_item = function(note)
        return note.title or note.filename
      end,
    }, function(choice)
      vim.cmd("edit " .. vim.fn.fnameescape(choice.path))
    end)
  end, { desc = "Find all notes" })

  vim.api.nvim_create_user_command("NFA", function()
    vim.cmd("NoteFindAll")
  end, { desc = "Find all notes (alias)" })

  vim.api.nvim_create_user_command("NoteFindByType", function(opts)
    local scanner = require("thoughtworks.scanner")
    local picker = require("thoughtworks.picker")

    local notes = scanner.scan_notes()
    local filtered = scanner.filter_by_type(notes, opts.args)

    picker.select(filtered, {
      prompt = "Notes of type: " .. opts.args,
      format_item = function(note)
        return note.title or note.filename
      end,
    }, function(choice)
      vim.cmd("edit " .. vim.fn.fnameescape(choice.path))
    end)
  end, {
    nargs = 1,
    complete = function()
      local config = require("thoughtworks.config").get()
      return vim.tbl_keys(config.note_types)
    end,
    desc = "Find notes by type",
  })

  vim.api.nvim_create_user_command("NoteFindByStatus", function(opts)
    local scanner = require("thoughtworks.scanner")
    local picker = require("thoughtworks.picker")

    local notes = scanner.scan_notes()
    local filtered = scanner.filter_by_status(notes, opts.args)

    picker.select(filtered, {
      prompt = "Notes with status: " .. opts.args,
      format_item = function(note)
        return note.title or note.filename
      end,
    }, function(choice)
      vim.cmd("edit " .. vim.fn.fnameescape(choice.path))
    end)
  end, {
    nargs = 1,
    complete = function()
      return { "fleeting", "processing", "evergreen", "archived" }
    end,
    desc = "Find notes by status",
  })

  vim.api.nvim_create_user_command("NoteFindByConfidence", function(opts)
    local scanner = require("thoughtworks.scanner")
    local picker = require("thoughtworks.picker")
    local confidence = tonumber(opts.args)

    if not confidence or confidence < 1 or confidence > 5 then
      vim.notify("Confidence must be between 1 and 5", vim.log.levels.ERROR)
      return
    end

    local notes = scanner.scan_notes()
    local filtered = scanner.filter_by_confidence(notes, confidence)

    picker.select(filtered, {
      prompt = "Notes with confidence: " .. confidence,
      format_item = function(note)
        return note.title or note.filename
      end,
    }, function(choice)
      vim.cmd("edit " .. vim.fn.fnameescape(choice.path))
    end)
  end, {
    nargs = 1,
    complete = function()
      return { "1", "2", "3", "4", "5" }
    end,
    desc = "Find notes by confidence",
  })

  vim.api.nvim_create_user_command("NoteReviewQueue", function()
    local scanner = require("thoughtworks.scanner")
    local picker = require("thoughtworks.picker")

    local notes = scanner.scan_notes()
    local filtered = scanner.filter_due_reviews(notes)

    if #filtered == 0 then
      vim.notify("No notes due for review", vim.log.levels.INFO)
      return
    end

    picker.select(filtered, {
      prompt = string.format("Review queue (%d notes):", #filtered),
      format_item = function(note)
        local title = note.title or note.filename
        local due = note.metadata.next_review or "unknown"
        return string.format("%s (due: %s)", title, due)
      end,
    }, function(choice)
      vim.cmd("edit " .. vim.fn.fnameescape(choice.path))
    end)
  end, { desc = "Show review queue" })

  vim.api.nvim_create_user_command("NRQ", function()
    vim.cmd("NoteReviewQueue")
  end, { desc = "Show review queue (alias)" })
end

-- Setup optional keymaps
local function setup_keymaps()
  local config = require("thoughtworks.config").get()

  if not config or not config.keymaps or not config.keymaps.enable then
    return
  end

  local prefix = config.keymaps.prefix

  vim.keymap.set("n", prefix .. "n", "<cmd>NCQ<cr>", { desc = "Quick capture note" })
  vim.keymap.set("n", prefix .. "f", "<cmd>NFA<cr>", { desc = "Find all notes" })
  vim.keymap.set("n", prefix .. "r", "<cmd>NRQ<cr>", { desc = "Review queue" })
  vim.keymap.set("n", prefix .. "i", "<cmd>NoteConfidenceInc<cr>", { desc = "Increase confidence" })
  vim.keymap.set("n", prefix .. "d", "<cmd>NoteConfidenceDec<cr>", { desc = "Decrease confidence" })
end

-- Initialize plugin
setup_autocommands()
setup_commands()
setup_keymaps()
