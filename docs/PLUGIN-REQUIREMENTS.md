# Neovim Note-Taking Plugin: Requirements Document

**Project Name:** `thoughtworks.nvim`  
**Purpose:** Streamline and automate the thoughtworks note-taking system within Neovim  
**Goal:** Reduce friction in capture, classification, processing, and review workflows

**Philosophy:** UNIX principles - do one thing well, composable, configurable, no forced dependencies

---

## 1. Executive Summary

### Problem Statement
The thoughtworks note-taking system is effective for retention but has friction points:
- Manual template copying and filling
- YAML frontmatter management
- Note classification requires decision-making
- Review scheduling requires date calculations
- Link creation is manual and tedious
- Finding notes for review requires manual queries

### Solution
A **zero-dependency** Neovim plugin that automates the mechanical aspects while preserving the cognitive benefits of the system. The plugin should:
- Work standalone with built-in UI
- Allow user-level integration with preferred pickers (Telescope, mini.picker, fzf-lua, etc.)
- Support user-defined note types and templates
- Follow UNIX philosophy: composable, configurable, focused

### Core Principles

1. **Zero Hard Dependencies**
   - Plugin works out-of-the-box with no external plugins
   - Built-in UI using `vim.ui.select()` and `vim.ui.input()`
   - User can hook in their preferred picker via configuration

2. **Fully Configurable**
   - User-defined note types
   - User-defined templates
   - Custom review schedules
   - Configurable keymaps (opt-in, not forced)
   - All defaults can be overridden

3. **UNIX Philosophy**
   - Do one thing well: manage notes and metadata
   - Composable: integrates with user's existing tools
   - Text-based: operates on plain markdown files
   - Scriptable: exposes Lua API for automation
   - Minimal: no bloat, no assumed workflow

4. **Extensible**
   - Provide 7 default note types as examples
   - Users can add/remove/modify types
   - Template system is user-accessible
   - Hooks for user automation

### Success Criteria
- Create and classify a note in <10 seconds
- Process a note in 50% less time than manual
- Review queue accessible with single command
- Zero manual date/metadata calculations
- Works without any external plugins
- Users can integrate their preferred tools

---

## 2. System Architecture

### 2.1 Core Components

```
thoughtworks.nvim/
├── lua/
│   └── thoughtworks/
│       ├── init.lua              # Plugin entry point, setup()
│       ├── config.lua            # Configuration management
│       ├── capture.lua           # Note capture functionality
│       ├── templates.lua         # Template management
│       ├── classification.lua    # Note type detection
│       ├── metadata.lua          # YAML frontmatter handling
│       ├── review.lua            # Spaced repetition logic
│       ├── links.lua             # Link creation and navigation
│       ├── picker.lua            # Abstraction layer for UI pickers
│       ├── scanner.lua           # File system scanning
│       └── utils.lua             # Helper functions
│
├── defaults/                      # Default templates (user can override)
│   ├── templates/
│   │   ├── concept.md
│   │   ├── practice.md
│   │   ├── meeting.md
│   │   ├── profile.md
│   │   ├── reference.md
│   │   ├── source.md
│   │   └── idea.md
│   └── types.lua                 # Default note type definitions
│
├── doc/
│   └── thoughtworks.txt          # Vim documentation
│
└── plugin/
    └── thoughtworks.lua          # Auto-commands and command registration
```

### 2.2 Dependencies

**Required:**
- Neovim 0.9+ (for modern Lua API)
- **Nothing else!**

**Optional (user-level integration):**
- Any picker plugin (Telescope, mini.picker, fzf-lua, etc.) via config
- Any completion plugin (nvim-cmp, etc.) via config
- Treesitter for advanced parsing (graceful fallback without it)

**Philosophy:**
- Plugin provides built-in UI using `vim.ui.*`
- Users can override picker functions to use their preferred tool
- Plugin never `require()`s external plugins directly

---

## 3. Configuration Philosophy

### 3.1 Default Configuration (Zero-Config Works)

```lua
-- User installs plugin, it works immediately with no config
-- Uses built-in vim.ui.select() and vim.ui.input()
-- 7 default note types pre-configured
-- Sensible defaults for everything
```

### 3.2 User Configuration (Fully Customizable)

```lua
require('thoughtworks').setup({
  -- Paths
  root_dir = vim.fn.expand("~/thoughtworks"),
  inbox_dir = "inbox",
  templates_dir = nil,  -- nil = use plugin defaults, string = custom path
  
  -- Note Types (users can add/remove/modify)
  note_types = {
    concept = {
      template = "concept.md",  -- Relative to templates_dir
      defaults = {
        review_cycle = "weekly",
        confidence = 1,
        status = "fleeting"
      }
    },
    practice = {
      template = "practice.md",
      defaults = {
        review_cycle = "weekly",
        confidence = 2,
        difficulty = "medium"
      }
    },
    -- User can add their own:
    journal = {
      template = "journal.md",
      defaults = {
        review_cycle = "none",
        status = "archived"
      }
    }
  },
  
  -- Review Schedule Mapping (fully customizable)
  review_schedule = {
    [1] = { cycle = "weekly", days = 7 },
    [2] = { cycle = "weekly", days = 7 },
    [3] = { cycle = "biweekly", days = 14 },
    [4] = { cycle = "monthly", days = 30 },
    [5] = { cycle = "quarterly", days = 90 }
  },
  
  -- Date Formatting
  date_format = "%Y-%m-%d",
  
  -- Metadata Behavior
  auto_update_modified = true,
  auto_calculate_review = true,
  
  -- Picker Integration (user provides their picker)
  ui = {
    -- Default: uses vim.ui.select()
    -- User can override with their preferred picker:
    select = nil,  -- function(items, opts, on_choice) -> custom picker
    input = nil,   -- function(opts, on_confirm) -> custom input
  },
  
  -- Keymaps (opt-in, not forced)
  keymaps = {
    enable = false,  -- User must explicitly enable
    prefix = "<leader>n",
    mappings = {
      quick_capture = "q",
      find_notes = "f",
      review_queue = "r",
      -- ... etc
    }
  },
  
  -- Hooks (user automation)
  hooks = {
    post_create = nil,     -- function(note_path, note_type)
    pre_process = nil,     -- function(note_path)
    post_review = nil,     -- function(note_path, old_confidence, new_confidence)
  }
})
```

### 3.3 Picker Abstraction Example

```lua
-- User with mini.picker
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      local MiniPick = require('mini.pick')
      MiniPick.start({
        source = {
          items = items,
          name = opts.prompt or "Select",
          choose = on_choice
        }
      })
    end
  }
})

-- User with Telescope
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      local pickers = require('telescope.pickers')
      local finders = require('telescope.finders')
      local actions = require('telescope.actions')
      local action_state = require('telescope.actions.state')
      
      pickers.new({}, {
        prompt_title = opts.prompt,
        finder = finders.new_table({ results = items }),
        attach_mappings = function(prompt_bufnr)
          actions.select_default:replace(function()
            local selection = action_state.get_selected_entry()
            actions.close(prompt_bufnr)
            on_choice(selection[1])
          end)
          return true
        end
      }):find()
    end
  }
})

-- User with fzf-lua
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      require('fzf-lua').fzf_exec(items, {
        prompt = opts.prompt .. '> ',
        actions = {
          ['default'] = function(selected)
            on_choice(selected[1])
          end
        }
      })
    end
  }
})

-- Default (no config): uses vim.ui.select() - works everywhere
```

---

## 4. Feature Requirements

### 4.1 Note Capture (MVP)

#### FR-1.1: Quick Capture Command
**Command:** `:NoteCaptureQuick` or `:NCQ`

**Behavior:**
1. Calls picker abstraction to select note type
2. Prompts for title (using input abstraction)
3. Creates timestamped file in `{root_dir}/{inbox_dir}/`
4. Looks up template from note type config
5. Inserts template with variables expanded
6. Pre-fills YAML frontmatter using type defaults
7. Positions cursor at first content section
8. Enters insert mode

**Template Variables (available in all templates):**
- `{{date}}` - Today's date (using date_format)
- `{{time}}` - Current time
- `{{title}}` - Note title
- `{{type}}` - Note type
- `{{id}}` - Generated note ID
- Custom variables via config

**Example Flow (Default UI):**
```vim
:NCQ
> Note type: [concept, practice, meeting, profile, reference, source, idea]
  (vim.ui.select popup appears)
  User selects: concept

> Note title: 
  (vim.ui.input popup appears)
  User types: Understanding Mutex

> Creating: /inbox/2025-10-30-14-32-understanding-mutex.md
  (File created, template inserted, cursor positioned)
```

#### FR-1.2: Type Detection (Optional Helper)
**Function:** `detect_note_type(content) -> string | nil`

**Behavior:**
- Returns best-guess type based on content heuristics
- Returns nil if can't determine
- User can call this manually or use in custom workflow
- Not forced on users

**Detection heuristics (for default types):**
- Meeting: "standup", "sprint", "1-on-1", date headers
- Practice: code blocks + "problem", "solution"
- Profile: person name in title, contact info
- Reference: numbered steps, "how to"
- Source: "chapter", "page", citations
- Concept: default if nothing else matches

#### FR-1.3: Template Management

**Built-in Templates:**
- Plugin ships with 7 default templates in `defaults/templates/`
- Templates use simple variable substitution: `{{var}}`
- Users never need to touch plugin directory

**User Templates:**
- User sets `templates_dir` to their custom location
- Templates override defaults by filename
- Users can add new templates for custom types
- Fallback to defaults if custom template doesn't exist

**Template Loading Logic:**
```lua
function get_template(note_type)
  local template_name = config.note_types[note_type].template
  
  -- Try user directory first
  if config.templates_dir then
    local user_path = config.templates_dir .. "/" .. template_name
    if file_exists(user_path) then
      return read_file(user_path)
    end
  end
  
  -- Fallback to plugin defaults
  local default_path = get_plugin_path() .. "/defaults/templates/" .. template_name
  return read_file(default_path)
end
```

---

### 4.2 Metadata Management (MVP)

#### FR-2.1: Auto-Update Modified Date
**Behavior:**
- On `BufWritePre` event (before save)
- Only for files in configured root_dir
- Updates `modified:` field in frontmatter
- Configurable: `auto_update_modified = true/false`
- Silent operation

#### FR-2.2: Review Date Calculation
**Function:** `calculate_next_review(confidence, current_date) -> {cycle, date}`

**Behavior:**
- Pure function, no side effects
- Looks up days from `review_schedule` config
- Returns both cycle name and calculated date
- User can call manually or via command

**Command:** `:NoteUpdateReview`
- Reads confidence from current buffer
- Calculates next review
- Updates `review_cycle` and `next_review` fields
- Shows notification (if enabled)

#### FR-2.3: Metadata Update Commands

**Commands:**
- `:NoteConfidenceSet <1-5>` - Set confidence directly
- `:NoteConfidenceInc` - Increment by 1
- `:NoteConfidenceDec` - Decrement by 1
- `:NoteStatusSet <status>` - Set status
- `:NoteStatusNext` - Cycle status forward

**Design:**
- Each command does one thing
- Can be composed via user mappings
- Exposes Lua API for scripting

**Example User Workflow:**
```vim
" User creates custom mapping
nnoremap <leader>n+ :NoteConfidenceInc<CR>:NoteUpdateReview<CR>

" Or via Lua API
vim.keymap.set('n', '<leader>n+', function()
  require('thoughtworks.metadata').increment_confidence()
  require('thoughtworks.metadata').update_review_date()
end)
```

---

### 4.3 Review Queue (MVP)

#### FR-3.1: Scan Notes Function
**Function:** `scan_notes(opts) -> Note[]`

**Behavior:**
- Recursively scans root_dir for .md files
- Parses frontmatter (lazy: only when needed)
- Returns array of Note objects
- Caches results (invalidates on file change)
- Async when possible (vim.loop)

**Filtering:**
- User can filter in their own code
- Plugin provides helper filters:
  - `filter_by_type(notes, type)`
  - `filter_by_status(notes, status)`
  - `filter_by_confidence(notes, conf)`
  - `filter_due_reviews(notes, date)`

#### FR-3.2: Review Queue Command
**Command:** `:NoteReviewQueue` or `:NRQ`

**Behavior:**
1. Calls `scan_notes()`
2. Filters for due reviews: `next_review <= today` and `status == evergreen`
3. Sorts by overdue days (descending)
4. Calls picker abstraction with results
5. Opens selected note

**Picker receives:**
```lua
{
  items = {
    { display = "git-branching [concept] [3/5] (2 days overdue)", path = "..." },
    { display = "tcp-protocol [concept] [2/5] (today)", path = "..." },
    -- ...
  },
  opts = {
    prompt = "Review Queue",
    format_item = function(item) return item.display end
  },
  on_choice = function(item)
    vim.cmd("edit " .. item.path)
  end
}
```

#### FR-3.3: Review Statistics
**Function:** `get_review_stats() -> table`

**Returns:**
```lua
{
  due_today = 5,
  overdue = 3,
  total_notes = 250,
  avg_confidence = 3.2,
  by_cycle = {
    weekly = 45,
    biweekly = 80,
    monthly = 100,
    quarterly = 25
  }
}
```

**Command:** `:NoteReviewStats`
- Calls `get_review_stats()`
- Displays in user-friendly format
- User can build custom dashboards with this data

---

### 4.4 Link Management (MVP)

#### FR-4.1: Link Completion (Optional Integration)

**Plugin provides:**
- Function: `get_link_completions(prefix) -> string[]`
- Returns list of note IDs matching prefix
- User integrates with their completion plugin

**Example integration with nvim-cmp:**
```lua
-- User's config (not in plugin)
local cmp = require('cmp')
local thoughtworks = require('thoughtworks.links')

cmp.register_source('thoughtworks', {
  complete = function(self, params, callback)
    local line = params.context.cursor_line
    if line:match('%[%[') then
      local prefix = line:match('%[%[([^%]]*)')
      local items = thoughtworks.get_link_completions(prefix)
      callback(items)
    end
  end
})
```

**No completion plugin:**
- User types `[[`
- Plugin provides `:NoteLinkInsert` command
- Calls picker with all notes
- Inserts `[[selected-id]]` at cursor

#### FR-4.2: Link Navigation
**Function:** `follow_link() -> boolean`

**Behavior:**
- Extracts link under cursor: `[[link-id]]` or `[[link-id|text]]`
- Resolves link to file path
- Opens file (or creates if doesn't exist)
- Returns true if successful

**User can map to `gf` or custom key:**
```lua
vim.keymap.set('n', 'gf', function()
  if not require('thoughtworks.links').follow_link() then
    vim.cmd('normal! gf')  -- Fallback to default gf
  end
end)
```

#### FR-4.3: Backlink Finding
**Function:** `find_backlinks(note_id) -> Note[]`

**Command:** `:NoteBacklinks`
- Finds all notes linking to current note
- Opens picker with results
- Shows link context (line containing link)

---

### 4.5 Search and Discovery (MVP)

#### FR-5.1: Find Notes Command
**Command:** `:NoteFindAll` or `:NFA`

**Behavior:**
- Scans all notes
- Opens picker with all notes
- User's picker handles fuzzy matching
- Preview shows note content (if picker supports it)

#### FR-5.2: Type-Specific Finders
**Commands:**
- `:NoteFindByType <type>` - Filter to specific type
- `:NoteFindByStatus <status>` - Filter by status
- `:NoteFindByConfidence <1-5>` - Filter by confidence

**Or expose as functions for user scripting:**
```lua
-- User creates custom command
vim.api.nvim_create_user_command('NotesConcepts', function()
  require('thoughtworks.picker').find_notes({ type = 'concept' })
end, {})
```

---

## 5. UNIX Philosophy Implementation

### 5.1 Do One Thing Well

**Plugin focuses on:**
- Note metadata management
- Template expansion
- File system operations
- Review schedule calculation

**Plugin does NOT:**
- Force a specific picker
- Force a specific workflow
- Assume user's directory structure (beyond root_dir)
- Require any external plugins

### 5.2 Composability

**Exposes Lua API for scripting:**
```lua
local tw = require('thoughtworks')

-- User can build custom workflows
function my_daily_note()
  local note = tw.capture.create_note({
    type = 'journal',
    title = os.date('%Y-%m-%d'),
    location = 'journal/'
  })
  vim.cmd('edit ' .. note.path)
end

-- User can hook into events
tw.config.hooks.post_create = function(path, type)
  -- Custom logic after note creation
  if type == 'meeting' then
    -- Auto-open meeting notes guide
  end
end

-- User can extend metadata fields
tw.metadata.update(note_path, {
  custom_field = "custom value"
})
```

### 5.3 Text-Based

**Everything is plain text:**
- Notes are markdown files
- Metadata is YAML frontmatter
- Templates are text files
- Config is Lua tables

**No databases, no binary formats, no lock-in**

### 5.4 Scriptable

**All functionality exposed via Lua API:**
```lua
-- Examples of what users can do
local tw = require('thoughtworks')

-- Custom note creation
tw.capture.create_note({ type = 'idea', title = 'My Idea' })

-- Bulk operations
local notes = tw.scanner.scan_notes()
for _, note in ipairs(notes) do
  if note.metadata.confidence == 1 then
    tw.metadata.update(note.path, { tags = { 'needs-review' } })
  end
end

-- Custom review logic
local due = tw.review.get_due_notes()
-- Process however user wants
```

### 5.5 Minimal

**Plugin provides core functionality only:**
- File operations
- Metadata parsing/updating
- Template expansion
- Date calculations
- Link resolution

**Everything else is user configuration:**
- UI/UX via picker integration
- Keymaps (opt-in)
- Workflows via hooks and API
- Custom note types
- Custom templates

---

## 6. Plugin Architecture Details

### 6.1 Core Module Structure

```lua
-- lua/thoughtworks/init.lua
local M = {}

-- Submodules
M.config = require('thoughtworks.config')
M.capture = require('thoughtworks.capture')
M.templates = require('thoughtworks.templates')
M.metadata = require('thoughtworks.metadata')
M.review = require('thoughtworks.review')
M.links = require('thoughtworks.links')
M.picker = require('thoughtworks.picker')
M.scanner = require('thoughtworks.scanner')
M.utils = require('thoughtworks.utils')

-- Setup function (user calls this)
function M.setup(opts)
  M.config.setup(opts or {})
  M.create_commands()
  M.setup_autocommands()
  if M.config.get().keymaps.enable then
    M.setup_keymaps()
  end
end

-- Expose API
M.api = {
  -- For advanced users
  create_note = M.capture.create_note,
  scan_notes = M.scanner.scan_notes,
  get_due_notes = M.review.get_due_notes,
  -- ... etc
}

return M
```

### 6.2 Config Module (Handles Defaults & Merging)

```lua
-- lua/thoughtworks/config.lua
local M = {}

local default_config = {
  root_dir = vim.fn.expand("~/thoughtworks"),
  inbox_dir = "inbox",
  templates_dir = nil,
  date_format = "%Y-%m-%d",
  
  note_types = require('thoughtworks.defaults.types'),
  
  review_schedule = {
    [1] = { cycle = "weekly", days = 7 },
    [2] = { cycle = "weekly", days = 7 },
    [3] = { cycle = "biweekly", days = 14 },
    [4] = { cycle = "monthly", days = 30 },
    [5] = { cycle = "quarterly", days = 90 }
  },
  
  auto_update_modified = true,
  auto_calculate_review = true,
  
  ui = {
    select = nil,  -- User can override
    input = nil    -- User can override
  },
  
  keymaps = {
    enable = false,
    prefix = "<leader>n",
    mappings = {}
  },
  
  hooks = {
    post_create = nil,
    pre_process = nil,
    post_review = nil
  }
}

local config = vim.deepcopy(default_config)

function M.setup(user_config)
  config = vim.tbl_deep_extend("force", default_config, user_config)
  
  -- Validate config
  M.validate(config)
end

function M.get()
  return config
end

function M.validate(cfg)
  -- Check required paths exist or can be created
  -- Validate note_types structure
  -- Validate review_schedule
end

return M
```

### 6.3 Picker Abstraction (Zero-Dependency UI)

```lua
-- lua/thoughtworks/picker.lua
local M = {}

-- Wrapper around vim.ui.select with user override
function M.select(items, opts, on_choice)
  local config = require('thoughtworks.config').get()
  
  if config.ui.select then
    -- User provided custom picker
    config.ui.select(items, opts, on_choice)
  else
    -- Default: use vim.ui.select
    vim.ui.select(items, {
      prompt = opts.prompt or "Select:",
      format_item = opts.format_item or function(item) return item end
    }, on_choice)
  end
end

-- Wrapper around vim.ui.input with user override
function M.input(opts, on_confirm)
  local config = require('thoughtworks.config').get()
  
  if config.ui.input then
    config.ui.input(opts, on_confirm)
  else
    vim.ui.input({
      prompt = opts.prompt or "Input:",
      default = opts.default
    }, on_confirm)
  end
end

-- Helper: find notes with picker
function M.find_notes(filter_opts)
  local scanner = require('thoughtworks.scanner')
  local notes = scanner.scan_notes()
  
  -- Apply filters if provided
  if filter_opts.type then
    notes = require('thoughtworks.utils').filter(notes, function(n)
      return n.metadata.type == filter_opts.type
    end)
  end
  
  -- Format for picker
  local items = {}
  for _, note in ipairs(notes) do
    table.insert(items, {
      display = string.format("%s [%s] [%d/5]", 
        note.title, 
        note.metadata.type, 
        note.metadata.confidence or 0
      ),
      path = note.filepath,
      note = note
    })
  end
  
  M.select(items, {
    prompt = "Select Note:",
    format_item = function(item) return item.display end
  }, function(choice)
    if choice then
      vim.cmd("edit " .. choice.path)
    end
  end)
end

return M
```

### 6.4 Template Module (User-Extensible)

```lua
-- lua/thoughtworks/templates.lua
local M = {}

-- Get template path (user override or default)
function M.get_template_path(note_type)
  local config = require('thoughtworks.config').get()
  local template_name = config.note_types[note_type].template
  
  -- Try user directory first
  if config.templates_dir then
    local user_path = vim.fs.joinpath(
      vim.fn.expand(config.templates_dir),
      template_name
    )
    if vim.fn.filereadable(user_path) == 1 then
      return user_path
    end
  end
  
  -- Fallback to plugin defaults
  local plugin_dir = vim.fn.fnamemodify(debug.getinfo(1).source:sub(2), ":h:h:h")
  local default_path = vim.fs.joinpath(
    plugin_dir,
    "defaults",
    "templates",
    template_name
  )
  
  return default_path
end

-- Read and expand template
function M.expand_template(note_type, vars)
  local path = M.get_template_path(note_type)
  local content = vim.fn.readfile(path)
  
  -- Simple variable substitution
  local expanded = {}
  for _, line in ipairs(content) do
    local expanded_line = line
    for var, value in pairs(vars) do
      expanded_line = expanded_line:gsub("{{" .. var .. "}}", value)
    end
    table.insert(expanded, expanded_line)
  end
  
  return expanded
end

-- Build metadata from type defaults + overrides
function M.build_metadata(note_type, overrides)
  local config = require('thoughtworks.config').get()
  local defaults = config.note_types[note_type].defaults or {}
  
  local metadata = vim.tbl_extend("force", {
    id = "",
    type = note_type,
    status = "fleeting",
    tags = {},
    created = os.date(config.date_format),
    modified = os.date(config.date_format),
  }, defaults, overrides or {})
  
  return metadata
end

return M
```

### 6.5 Metadata Module (Core Functionality)

```lua
-- lua/thoughtworks/metadata.lua
local M = {}

-- Parse YAML frontmatter from content
function M.parse_frontmatter(lines)
  if lines[1] ~= "---" then
    return nil, 0, 0
  end
  
  local end_line = nil
  for i = 2, #lines do
    if lines[i] == "---" then
      end_line = i
      break
    end
  end
  
  if not end_line then
    return nil, 0, 0
  end
  
  -- Simple YAML parsing (could be enhanced)
  local frontmatter = {}
  for i = 2, end_line - 1 do
    local line = lines[i]
    local key, value = line:match("^([^:]+):%s*(.*)$")
    if key then
      key = vim.trim(key)
      value = vim.trim(value)
      
      -- Handle arrays (tags, related)
      if value == "[]" or value == "" then
        frontmatter[key] = {}
      else
        frontmatter[key] = value
      end
    end
  end
  
  return frontmatter, 1, end_line
end

-- Update frontmatter in buffer or file
function M.update_frontmatter(bufnr_or_path, updates)
  local is_buffer = type(bufnr_or_path) == "number"
  local lines = is_buffer 
    and vim.api.nvim_buf_get_lines(bufnr_or_path, 0, -1, false)
    or vim.fn.readfile(bufnr_or_path)
  
  local frontmatter, start_line, end_line = M.parse_frontmatter(lines)
  if not frontmatter then
    error("No frontmatter found")
  end
  
  -- Merge updates
  frontmatter = vim.tbl_extend("force", frontmatter, updates)
  
  -- Rebuild YAML
  local new_fm_lines = { "---" }
  for key, value in pairs(frontmatter) do
    if type(value) == "table" then
      if vim.tbl_isempty(value) then
        table.insert(new_fm_lines, key .. ": []")
      else
        -- TODO: Handle arrays properly
        table.insert(new_fm_lines, key .. ": " .. vim.inspect(value))
      end
    else
      table.insert(new_fm_lines, key .. ": " .. tostring(value))
    end
  end
  table.insert(new_fm_lines, "---")
  
  -- Replace in lines
  for i = start_line, end_line do
    table.remove(lines, start_line)
  end
  for i = #new_fm_lines, 1, -1 do
    table.insert(lines, start_line, new_fm_lines[i])
  end
  
  -- Write back
  if is_buffer then
    vim.api.nvim_buf_set_lines(bufnr_or_path, 0, -1, false, lines)
  else
    vim.fn.writefile(lines, bufnr_or_path)
  end
end

-- Calculate next review date
function M.calculate_next_review(confidence, current_date)
  local config = require('thoughtworks.config').get()
  local schedule = config.review_schedule[confidence]
  
  if not schedule then
    return nil
  end
  
  local date = current_date or os.time()
  local next_date = date + (schedule.days * 24 * 60 * 60)
  
  return {
    cycle = schedule.cycle,
    date = os.date(config.date_format, next_date)
  }
end

-- Update review date in current buffer
function M.update_review_date()
  local bufnr = vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local fm = M.parse_frontmatter(lines)
  
  if not fm or not fm.confidence then
    vim.notify("No confidence field found", vim.log.levels.WARN)
    return
  end
  
  local confidence = tonumber(fm.confidence)
  local next_review = M.calculate_next_review(confidence)
  
  if next_review then
    M.update_frontmatter(bufnr, {
      review_cycle = next_review.cycle,
      next_review = next_review.date
    })
    
    vim.notify(
      string.format("Next review: %s (%s)", next_review.date, next_review.cycle),
      vim.log.levels.INFO
    )
  end
end

return M
```

---

## 7. POC (Proof of Concept) Scope

### Phase 1: Core Functionality (Week 1)

**Goal:** Prove zero-dependency design works

**Features:**
1. ✅ Config system with defaults
2. ✅ Template loading (default + user override)
3. ✅ Quick capture with vim.ui.select()
4. ✅ Metadata parsing and updating
5. ✅ Auto-update modified date
6. ✅ Review date calculation

**Success criteria:**
- Works with zero config
- Works with no external plugins
- User can create note in <10 seconds
- User can override with custom picker

**Demo Script:**
```lua
-- Install plugin (no dependencies!)
-- No configuration needed

:NCQ
-- Uses vim.ui.select() by default
-- Creates note with template
-- Metadata auto-filled

:NoteUpdateReview
-- Calculates next review date

-- User adds mini.picker integration
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      -- User's custom picker
    end
  }
})

-- Now :NCQ uses mini.picker!
```

---

### Phase 2: User Customization (Week 2)

**Goal:** Prove extensibility

**Features:**
7. ✅ User-defined note types
8. ✅ User-defined templates
9. ✅ Custom template variables
10. ✅ Hooks system
11. ✅ File scanner with filters
12. ✅ Review queue command

**Success criteria:**
- User can add custom note type
- User can use custom templates
- Hooks enable workflow automation
- Review queue works with custom picker

**Demo Script:**
```lua
-- User defines custom note type
require('thoughtworks').setup({
  note_types = {
    -- Keep defaults
    concept = require('thoughtworks.defaults.types').concept,
    -- Add custom type
    standup = {
      template = "standup.md",
      defaults = {
        status = "archived",
        review_cycle = "none"
      }
    }
  },
  
  -- Custom template directory
  templates_dir = "~/.config/nvim/templates",
  
  -- Automation via hooks
  hooks = {
    post_create = function(path, type)
      if type == "standup" then
        -- Auto-open yesterday's standup in split
      end
    end
  }
})
```

---

## 8. Documentation Requirements

### 8.1 README.md

**Must include:**
- Philosophy (zero dependencies, UNIX principles)
- Quick start (zero config)
- Integration examples (Telescope, mini.picker, fzf-lua)
- Customization guide (types, templates)
- API documentation

### 8.2 Vim Help (`:help thoughtworks`)

**Sections:**
- Introduction
- Configuration
- Commands
- Functions (Lua API)
- Customization
- Examples
- FAQ

### 8.3 Example Configurations

**Provide complete examples for:**
- Zero config (works out-of-box)
- Telescope integration
- mini.picker integration
- fzf-lua integration
- Custom note types
- Custom workflows

---

## 9. Testing Strategy

### 9.1 Unit Tests (Plenary)

```lua
-- tests/metadata_spec.lua
describe("metadata", function()
  it("parses frontmatter correctly", function()
    local lines = { "---", "id: test", "type: concept", "---", "# Content" }
    local fm = require('thoughtworks.metadata').parse_frontmatter(lines)
    assert.equals("test", fm.id)
    assert.equals("concept", fm.type)
  end)
end)
```

### 9.2 Integration Tests

- Test with zero config
- Test with custom picker
- Test with custom types
- Test file operations

### 9.3 Manual Testing Checklist

- [ ] Install with zero config → works
- [ ] Create note → template fills
- [ ] Save → modified date updates
- [ ] Add mini.picker config → uses custom picker
- [ ] Add custom type → appears in capture
- [ ] Add custom template → used correctly

---

## 10. Future Enhancements (Post-MVP)

### 10.1 Advanced Features (Maintain Philosophy)

**Review Mode:**
- Command to start review session
- Hides content, prompts recall
- Updates confidence based on response
- Still user-configurable

**Processing Guides:**
- Open processing guide in split
- Checklist integration
- Still composable with user's workflow

**Link Graph:**
- Generate graph data (nodes + edges)
- User renders with their preferred tool
- Export formats: JSON, DOT, etc.

**Statistics:**
- Expose stats via Lua API
- User builds custom dashboards
- Optional: built-in display

### 10.2 Advanced Integrations (User-Level)

**Completion Plugins:**
- Example integrations provided
- Not hard dependencies
- User chooses their plugin

**AI Features (Optional):**
- User provides AI function
- Plugin calls it for suggestions
- Not baked into plugin

**Mobile Sync:**
- File-based, user handles sync
- Plugin agnostic to sync method

---

## 11. Anti-Requirements (What NOT to Do)

### ❌ Don't:
1. Require external plugins by default
2. Force keymaps on users
3. Assume specific picker
4. Hard-code workflows
5. Use complex dependencies
6. Create binary formats
7. Lock users into specific tools
8. Make assumptions about user's setup
9. Force specific note organization
10. Bundle unnecessary features

### ✅ Do:
1. Work with zero config
2. Let users opt-in to keymaps
3. Abstract picker interface
4. Provide building blocks
5. Keep dependencies minimal
6. Use plain text everywhere
7. Enable tool integration
8. Provide sensible defaults
9. Allow flexible organization
10. Focus on core functionality

---

## 12. Success Metrics

### Quantitative
- Lines of code: <1500 (stay minimal)
- Dependencies: 0 (external)
- Startup time: <5ms
- Note creation: <10s
- Config complexity: <50 lines (typical user)

### Qualitative
- Works without configuration
- Integrates with any picker
- Users can customize everything
- Feels "UNIX-y"
- Doesn't fight user's workflow

---

## 13. Plugin Name & Branding

**Recommended:** `thoughtworks.nvim`
- Matches your system name
- Descriptive
- Professional

**Tagline:** "Zero-dependency note-taking for Neovim. Bring your own picker."

**Philosophy Statement:**
> thoughtworks.nvim follows UNIX principles: it does one thing well (manage notes and metadata), composes with your existing tools, requires nothing, and assumes nothing about your workflow. Use it with Telescope, mini.picker, fzf-lua, or nothing at all.

---

## 14. For New Development Session

**Essential Context:**
1. This requirements document
2. Default templates (7 files)
3. UNIX philosophy: minimal, composable, zero dependencies
4. Key principle: User brings their own picker

**Start with:**
1. Config system (defaults + merging)
2. Picker abstraction (vim.ui.* by default)
3. Template loading (defaults + user override)
4. Quick capture command
5. Metadata operations

**Test immediately:**
- Zero config works
- Custom picker integration works
- User can add custom type
- Templates are extensible

---

**Version:** 2.0 (UNIX Philosophy Edition)  
**Date:** 2025-10-30  
**Philosophy:** Zero dependencies, fully configurable, composable, minimal
