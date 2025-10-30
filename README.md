# thoughtworks.nvim

Zero-dependency note-taking for Neovim. Bring your own picker.

## Philosophy

thoughtworks.nvim follows UNIX principles: it does one thing well (manage notes and metadata), composes with your existing tools, requires nothing, and assumes nothing about your workflow. Use it with Telescope, mini.picker, fzf-lua, or nothing at all.

## Features

- **Zero hard dependencies** - Works out-of-the-box with `vim.ui.select()` and `vim.ui.input()`
- **Fully configurable** - User-defined note types, templates, and workflows
- **Composable** - Integrates with your preferred picker (Telescope, mini.picker, fzf-lua, etc.)
- **Plain text** - Standard markdown files with YAML frontmatter
- **Minimal** - Focused on core functionality, <1500 lines of code
- **Scriptable** - Full Lua API exposed for automation

## Quick Start

### Installation

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  '68mschmitt/thoughtworks.nvim',
  config = function()
    -- Optional: works with zero config!
    require('thoughtworks').setup()
  end
}
```

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use {
  '68mschmitt/thoughtworks.nvim',
  config = function()
    require('thoughtworks').setup()
  end
}
```

### Basic Usage

No configuration needed! Just start capturing notes:

```vim
:NoteCaptureQuick
" or
:NCQ
```

The built-in UI will prompt you to:
1. Select a note type (concept, practice, meeting, profile, reference, source, idea)
2. Enter a title
3. A new note will be created with the appropriate template and metadata

### Default Note Types

The plugin ships with 7 default note types:

- **concept** - Core ideas, theories, and mental models
- **practice** - Hands-on exercises and problems
- **meeting** - Meeting notes and standups
- **profile** - People profiles and relationships
- **reference** - How-tos and procedural knowledge
- **source** - Book notes, articles, and external content
- **idea** - Fleeting ideas and quick thoughts

## Configuration

### Basic Setup

```lua
require('thoughtworks').setup({
  -- Paths
  root_dir = vim.fn.expand("~/thoughtworks"),
  inbox_dir = "inbox",
  templates_dir = nil,  -- nil = use plugin defaults
  
  -- Date formatting
  date_format = "%Y-%m-%d",
  
  -- Metadata behavior
  auto_update_modified = true,
  auto_calculate_review = true,
  
  -- Keymaps (opt-in)
  keymaps = {
    enable = false,  -- User must explicitly enable
    prefix = "<leader>n",
  }
})
```

### Picker Integration

#### Telescope

```lua
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      require('telescope.pickers').new({}, {
        prompt_title = opts.prompt,
        finder = require('telescope.finders').new_table({
          results = items,
          entry_maker = function(item)
            return {
              value = item,
              display = opts.format_item(item),
              ordinal = opts.format_item(item)
            }
          end
        }),
        sorter = require('telescope.config').values.generic_sorter({}),
        attach_mappings = function(bufnr, map)
          local actions = require('telescope.actions')
          local action_state = require('telescope.actions.state')
          actions.select_default:replace(function()
            local selection = action_state.get_selected_entry()
            actions.close(bufnr)
            on_choice(selection.value)
          end)
          return true
        end
      }):find()
    end
  }
})
```

#### mini.picker

```lua
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      local MiniPick = require('mini.pick')
      MiniPick.start({
        source = {
          items = items,
          name = opts.prompt or "Select",
          choose = function(item)
            MiniPick.stop()
            on_choice(item)
          end,
          show = opts.format_item or function(item) return item end
        }
      })
    end
  }
})
```

#### fzf-lua

```lua
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      local formatted = {}
      for _, item in ipairs(items) do
        table.insert(formatted, opts.format_item(item))
      end
      
      require('fzf-lua').fzf_exec(formatted, {
        prompt = (opts.prompt or "Select") .. '> ',
        actions = {
          ['default'] = function(selected)
            local idx = vim.fn.match(formatted, selected[1]) + 1
            on_choice(items[idx])
          end
        }
      })
    end
  }
})
```

### Custom Note Types

Add your own note types or modify the defaults:

```lua
require('thoughtworks').setup({
  note_types = {
    -- Keep default types
    concept = {
      template = "concept.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting"
      }
    },
    -- Add custom types
    journal = {
      template = "journal.md",
      defaults = {
        review_cycle = "none",
        status = "archived"
      }
    },
    standup = {
      template = "standup.md",
      defaults = {
        status = "archived",
        review_cycle = "none"
      }
    }
  }
})
```

### Custom Templates

Use your own templates by setting a custom template directory:

```lua
require('thoughtworks').setup({
  templates_dir = "~/.config/nvim/templates"
})
```

Templates use simple variable substitution:

```markdown
---
id: {{id}}
type: {{type}}
created: {{date}}
modified: {{date}}
status: fleeting
---

# {{title}}

## Overview

<!-- Your template content -->
```

Available template variables:
- `{{date}}` - Today's date
- `{{time}}` - Current time
- `{{title}}` - Note title
- `{{type}}` - Note type
- `{{id}}` - Generated note ID

### Hooks

Automate your workflow with hooks:

```lua
require('thoughtworks').setup({
  hooks = {
    post_create = function(path, type)
      if type == "meeting" then
        -- Open meeting notes guide in split
        vim.cmd('vsplit ~/thoughtworks/guides/meetings.md')
      end
    end,
    
    pre_process = function(path)
      -- Custom logic before processing a note
    end,
    
    post_review = function(path, old_confidence, new_confidence)
      -- Track review statistics
    end
  }
})
```

## Commands

### Note Capture

- `:NoteCaptureQuick` or `:NCQ` - Quick capture with type selection

### Review System

- `:NoteReviewQueue` or `:NRQ` - Show notes due for review
- `:NoteReviewStats` - Display review statistics
- `:NoteUpdateReview` - Calculate and update next review date

### Metadata Management

- `:NoteConfidenceSet <1-5>` - Set confidence level
- `:NoteConfidenceInc` - Increment confidence
- `:NoteConfidenceDec` - Decrement confidence
- `:NoteStatusSet <status>` - Set note status
- `:NoteStatusNext` - Cycle to next status

### Search & Navigation

- `:NoteFindAll` or `:NFA` - Find all notes
- `:NoteFindByType <type>` - Filter notes by type
- `:NoteFindByStatus <status>` - Filter notes by status
- `:NoteFindByConfidence <1-5>` - Filter notes by confidence
- `:NoteLinkInsert` - Insert a link to another note
- `:NoteBacklinks` - Find notes linking to current note

## Lua API

For advanced users, the full API is exposed:

```lua
local tw = require('thoughtworks')

-- Create a note programmatically
tw.capture.create_note({
  type = 'concept',
  title = 'Understanding Mutex',
  location = 'inbox/'
})

-- Scan all notes
local notes = tw.scanner.scan_notes()

-- Filter notes
local concepts = tw.utils.filter(notes, function(note)
  return note.metadata.type == 'concept'
end)

-- Get notes due for review
local due = tw.review.get_due_notes()

-- Update metadata
tw.metadata.update_frontmatter(note_path, {
  confidence = 4,
  status = 'evergreen'
})

-- Calculate next review date
local next_review = tw.metadata.calculate_next_review(confidence, current_date)

-- Custom workflows
function my_daily_note()
  local note = tw.capture.create_note({
    type = 'journal',
    title = os.date('%Y-%m-%d'),
    location = 'journal/'
  })
  vim.cmd('edit ' .. note.path)
end
```

## Review System

The plugin includes a confidence-based spaced repetition system:

### Confidence Levels

- **1** - Just learned, weekly review
- **2** - Starting to understand, weekly review
- **3** - Comfortable, biweekly review
- **4** - Confident, monthly review
- **5** - Mastered, quarterly review

### Review Workflow

1. Run `:NoteReviewQueue` to see notes due for review
2. Review the note content
3. Update confidence: `:NoteConfidenceSet <1-5>` or `:NoteConfidenceInc`
4. Update review date: `:NoteUpdateReview` (or set `auto_calculate_review = true`)

### Custom Review Schedule

```lua
require('thoughtworks').setup({
  review_schedule = {
    [1] = { cycle = "daily", days = 1 },
    [2] = { cycle = "weekly", days = 7 },
    [3] = { cycle = "biweekly", days = 14 },
    [4] = { cycle = "monthly", days = 30 },
    [5] = { cycle = "quarterly", days = 90 }
  }
})
```

## Note Statuses

Notes progress through different statuses:

- **fleeting** - Initial capture, needs processing
- **processing** - Being refined and connected
- **evergreen** - Mature note, ready for review
- **archived** - No longer actively reviewed

## Link System

Create connections between notes using wiki-style links:

```markdown
Related concepts: [[mutex-basics]], [[deadlock-prevention|Deadlock Prevention]]
```

### Link Navigation

Use `:NoteLinkInsert` or configure a custom mapping to follow links:

```lua
vim.keymap.set('n', 'gf', function()
  if not require('thoughtworks.links').follow_link() then
    vim.cmd('normal! gf')  -- Fallback to default gf
  end
end)
```

### Backlinks

Find all notes that link to the current note:

```vim
:NoteBacklinks
```

## Key Differentiators

### vs. telekasten.nvim
- Zero dependencies (telekasten requires Telescope)
- Fully configurable note types
- Simpler, more focused

### vs. obsidian.nvim
- Works completely offline
- No Obsidian app needed
- Lighter weight

### vs. neorg
- Uses standard markdown
- Much simpler
- Focused on note-taking, not organization

## Design Principles

1. **Zero Hard Dependencies** - Works standalone, integrates optionally
2. **Fully Configurable** - Override any default behavior
3. **UNIX Philosophy** - Do one thing well, compose with other tools
4. **Plain Text** - No lock-in, readable everywhere
5. **Minimal** - Focused on core functionality
6. **Scriptable** - Full Lua API for automation

## Requirements

- Neovim 0.9+
- No external plugins required!

Optional integrations:
- Any picker plugin (Telescope, mini.picker, fzf-lua, etc.)
- Any completion plugin (nvim-cmp, etc.)
- Treesitter for enhanced parsing (graceful fallback)

## Contributing

Contributions are welcome! Please ensure:
- No new hard dependencies
- Maintain UNIX philosophy
- Provide tests for new features
- Update documentation

## License

MIT

## Acknowledgments

Built with inspiration from:
- [Zettelkasten method](https://zettelkasten.de/)
- [Spaced repetition systems](https://en.wikipedia.org/wiki/Spaced_repetition)
- UNIX philosophy and composable tool design
