# Plugin Development: Final Design Summary

**Updated:** 2025-10-30  
**Philosophy:** UNIX Principles - Zero Dependencies, Fully Configurable, Composable

---

## 🎯 Core Design Principles

### 1. Zero Hard Dependencies ⭐ CRITICAL
- **NO external plugins required**
- Works out-of-the-box with `vim.ui.select()` and `vim.ui.input()`
- User can integrate their preferred picker (Telescope, mini.picker, fzf-lua)
- Integration via configuration, not dependencies

```lua
-- Works immediately with zero config
:NCQ  -- Uses vim.ui.select() popup

-- User adds their picker later
require('thoughtworks').setup({
  ui = {
    select = function(items, opts, on_choice)
      -- User's custom picker (Telescope/mini.picker/etc)
    end
  }
})
```

### 2. Fully Configurable
- **User-defined note types:** Add, remove, or modify the default 7 types
- **User-defined templates:** Override defaults or add new ones
- **Custom metadata:** Extend frontmatter fields
- **Configurable workflows:** Hooks for automation
- **Optional keymaps:** User must explicitly enable

```lua
require('thoughtworks').setup({
  -- User can add custom note types
  note_types = {
    concept = { ... },  -- Keep default
    standup = {         -- Add custom
      template = "standup.md",
      defaults = { status = "archived" }
    }
  },
  
  -- User can use custom template directory
  templates_dir = "~/.config/nvim/templates",
  
  -- User automation via hooks
  hooks = {
    post_create = function(path, type)
      -- Custom logic after note creation
    end
  }
})
```

### 3. UNIX Philosophy
- **Do one thing well:** Manage notes and metadata
- **Composable:** Integrates with user's existing tools
- **Text-based:** Plain markdown files, YAML frontmatter
- **Scriptable:** Full Lua API exposed
- **Minimal:** <1500 lines of code

### 4. Sensible Defaults
- 7 default note types (concept, practice, meeting, profile, reference, source, idea)
- Default templates in `defaults/templates/`
- Standard review schedule (confidence-based)
- Standard metadata fields
- **User can override everything**

---

## 📦 Plugin Structure

```
thoughtworks.nvim/
├── lua/thoughtworks/
│   ├── init.lua           # Setup, commands, API
│   ├── config.lua         # Config management & defaults
│   ├── picker.lua         # ⭐ Abstraction for vim.ui.* / custom pickers
│   ├── templates.lua      # Template loading (user override + defaults)
│   ├── metadata.lua       # YAML frontmatter operations
│   ├── capture.lua        # Note creation
│   ├── review.lua         # Review queue logic
│   ├── scanner.lua        # File system scanning
│   ├── links.lua          # Link resolution
│   └── utils.lua          # Helpers
│
├── defaults/               # ⭐ Plugin defaults (user never touches)
│   ├── templates/         # 7 default templates
│   │   ├── concept.md
│   │   ├── practice.md
│   │   ├── meeting.md
│   │   ├── profile.md
│   │   ├── reference.md
│   │   ├── source.md
│   │   └── idea.md
│   └── types.lua          # Default note type definitions
│
└── doc/thoughtworks.txt   # Vim help
```

---

## 🔑 Critical Modules

### 1. picker.lua - Zero-Dependency UI ⭐ MOST IMPORTANT

```lua
-- This module MUST NOT require any external plugins
-- It wraps vim.ui.* by default
-- User can override with their picker

function M.select(items, opts, on_choice)
  local config = require('thoughtworks.config').get()
  
  if config.ui.select then
    -- User's custom picker
    config.ui.select(items, opts, on_choice)
  else
    -- Default: vim.ui.select() - always available!
    vim.ui.select(items, {
      prompt = opts.prompt,
      format_item = opts.format_item
    }, on_choice)
  end
end
```

### 2. templates.lua - User Override Support

```lua
-- Check user templates first, fallback to defaults
function M.get_template_path(note_type)
  -- Try user's templates_dir if configured
  if config.templates_dir then
    local user_path = config.templates_dir .. "/" .. template_name
    if file_exists(user_path) then
      return user_path
    end
  end
  
  -- Fallback to plugin's defaults/templates/
  return plugin_dir .. "/defaults/templates/" .. template_name
end
```

### 3. config.lua - Deep Merge with Validation

```lua
-- User config deep merges with defaults
-- All defaults can be overridden
-- Validates user input

local default_config = {
  note_types = require('thoughtworks.defaults.types'),
  templates_dir = nil,  -- nil = use plugin defaults
  ui = {
    select = nil,  -- nil = use vim.ui.select()
    input = nil    -- nil = use vim.ui.input()
  },
  keymaps = {
    enable = false  -- User must opt-in
  }
}

function M.setup(user_config)
  config = vim.tbl_deep_extend("force", default_config, user_config)
  M.validate(config)
end
```

---

## 🚀 POC Priorities

### Phase 1: Core (Week 1) - Zero Dependencies Proof

**Must demonstrate:**
1. ✅ Works with ZERO external plugins
2. ✅ `vim.ui.select()` for note type picker
3. ✅ `vim.ui.input()` for title input
4. ✅ Template insertion from `defaults/templates/`
5. ✅ Metadata auto-fill and auto-update
6. ✅ User can override with custom picker

**Test case:**
```lua
-- No config, no external plugins
-- Just install thoughtworks.nvim

:NCQ
-- vim.ui.select() popup appears with 7 types
-- vim.ui.input() prompts for title
-- Note created with template
-- Metadata auto-filled

-- Now user adds mini.picker
require('thoughtworks').setup({
  ui = { select = my_custom_picker }
})

:NCQ
-- Now uses mini.picker instead!
```

### Phase 2: Extensibility (Week 2)

**Must demonstrate:**
7. ✅ User can add custom note type
8. ✅ User can use custom templates
9. ✅ User can disable default types
10. ✅ Hooks system works
11. ✅ Review queue with scanner
12. ✅ Link operations

---

## 🎨 User Experience Goals

### Zero Config Experience
```lua
-- User installs plugin
-- No configuration needed
-- :NCQ just works with vim.ui.select()
```

### Power User Experience
```lua
-- User configures everything
require('thoughtworks').setup({
  note_types = { ... },      -- Custom types
  templates_dir = "...",     -- Custom templates
  ui = { select = ... },     -- Custom picker
  hooks = { ... },           -- Automation
  keymaps = { enable = true } -- Opt-in keymaps
})
```

### Integration Examples to Provide

**Example 1: Telescope Integration**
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

**Example 2: mini.picker Integration**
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

**Example 3: fzf-lua Integration**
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
            -- Map back to original item
            local idx = vim.fn.match(formatted, selected[1]) + 1
            on_choice(items[idx])
          end
        }
      })
    end
  }
})
```

---

## 📝 Documentation Requirements

### README Must Show:
1. **Zero config works** - install and use immediately
2. **Integration examples** - Telescope, mini.picker, fzf-lua
3. **Customization guide** - types, templates, hooks
4. **Philosophy** - UNIX principles, zero dependencies
5. **API documentation** - for advanced users

### Help File Must Include:
- `:help thoughtworks-config` - All config options
- `:help thoughtworks-functions` - Lua API
- `:help thoughtworks-integration` - Picker integration
- `:help thoughtworks-customization` - Types and templates

---

## ⚠️ What NOT to Do (Anti-Requirements)

### ❌ Never:
1. `require('telescope')` in plugin code
2. `require('mini.pick')` in plugin code  
3. `require('plenary')` in plugin code
4. Force keymaps on user (must opt-in)
5. Assume specific directory structure
6. Hard-code workflows
7. Use external dependencies
8. Create lock-in to specific tools

### ✅ Always:
1. Use `vim.ui.select()` as default
2. Provide abstraction for user override
3. Ship templates in plugin
4. Allow complete customization
5. Follow UNIX philosophy
6. Keep it minimal and focused
7. Expose full Lua API
8. Work standalone

---

## 🧪 Testing Checklist

### Must Pass:
- [ ] Works with zero configuration
- [ ] Works with no external plugins installed
- [ ] User can override with Telescope
- [ ] User can override with mini.picker
- [ ] User can add custom note type
- [ ] User can use custom template directory
- [ ] Hooks execute at correct times
- [ ] Metadata updates correctly
- [ ] Templates expand variables
- [ ] Scanner finds all notes
- [ ] Review queue filters correctly

---

## 📊 Success Metrics

### Quantitative:
- **Dependencies:** 0 external plugins
- **Lines of code:** <1500
- **Startup time:** <5ms
- **Config size:** <50 lines (typical user)
- **Time to create note:** <10 seconds

### Qualitative:
- Works without configuration
- Integrates with any picker
- Users can customize everything
- Feels lightweight and fast
- Doesn't fight user's workflow
- Documentation is clear

---

## 🎯 Key Differentiators

**vs. telekasten.nvim:**
- Zero dependencies (telekasten requires Telescope)
- Fully configurable note types
- Simpler, more focused

**vs. obsidian.nvim:**
- Works completely offline
- No Obsidian app needed
- Lighter weight

**vs. neorg:**
- Uses standard markdown
- Much simpler
- Focused on note-taking, not organization

**Our unique value:**
- Zero dependencies
- UNIX philosophy
- Bring your own picker
- Fully customizable
- <1500 LOC

---

## 🚦 Development Workflow

### Day 1-3: Foundation
1. Setup plugin structure
2. Implement config.lua with deep merge
3. Create picker.lua abstraction (vim.ui.* wrapper)
4. Copy default templates to defaults/

### Day 4-7: Core Features
5. Implement templates.lua (user override + defaults)
6. Implement metadata.lua (parse/update YAML)
7. Implement capture.lua (quick capture command)
8. Test zero-config workflow

### Day 8-10: Integration
9. Test Telescope integration example
10. Test mini.picker integration example
11. Implement scanner.lua
12. Implement review.lua

### Day 11-14: Polish
13. Add user type/template support
14. Implement hooks system
15. Write documentation
16. Write tests

---

## 📚 Files to Provide to Next Agent

**Essential:**
1. `PLUGIN-REQUIREMENTS.md` - Complete specification
2. `DEVELOPMENT-QUICKSTART.md` - This file
3. `templates/*.md` - All 7 default templates

**Reference:**
4. `processes/QUICK-REFERENCE.md` - System overview
5. `README.md` - User documentation

**Starting Command:**
```
Read PLUGIN-REQUIREMENTS.md for full specification.

Key principles:
- Zero external dependencies (use vim.ui.* by default)
- Fully configurable (user types/templates)
- UNIX philosophy (minimal, composable)
- Picker abstraction (user brings their own)

Start with:
1. Config system (defaults + deep merge)
2. Picker abstraction (vim.ui wrapper)
3. Template loading (defaults + user override)
4. Quick capture command

Test: Works with zero config, user can integrate custom picker
```

---

**This design ensures the plugin works for everyone while allowing power users complete control.**
