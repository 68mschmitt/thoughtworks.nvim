local M = {}

-- Scan all notes in root_dir
function M.scan_notes()
  local config = require("thoughtworks.config").get()
  local root_dir = vim.fn.expand(config.root_dir)
  local notes = {}

  -- Recursive scan
  local pattern = root_dir .. "/**/*.md"
  local files = vim.fn.glob(pattern, false, true)

  for _, filepath in ipairs(files) do
    local note = {
      path = filepath,
      filename = vim.fn.fnamemodify(filepath, ":t"),
      title = nil,
      metadata = nil,
    }

    -- Lazy load metadata using metatable
    setmetatable(note, {
      __index = function(t, key)
        if key == "metadata" and rawget(t, "metadata") == nil then
          local lines = vim.fn.readfile(t.path)
          local metadata = require("thoughtworks.metadata").parse_frontmatter(lines)
          rawset(t, "metadata", metadata or {})

          -- Extract title from metadata or first heading
          if metadata and metadata.title then
            rawset(t, "title", metadata.title)
          else
            -- Look for first markdown heading
            for _, line in ipairs(lines) do
              local heading = line:match("^#%s+(.+)$")
              if heading then
                rawset(t, "title", heading)
                break
              end
            end
          end

          return rawget(t, "metadata")
        elseif key == "title" and rawget(t, "title") == nil then
          -- Trigger metadata loading which also extracts title
          local _ = t.metadata
          return rawget(t, "title")
        end
        return rawget(t, key)
      end,
    })

    table.insert(notes, note)
  end

  return notes
end

-- Filter notes by type
function M.filter_by_type(notes, note_type)
  local filtered = {}
  for _, note in ipairs(notes) do
    if note.metadata and note.metadata.type == note_type then
      table.insert(filtered, note)
    end
  end
  return filtered
end

-- Filter notes by status
function M.filter_by_status(notes, status)
  local filtered = {}
  for _, note in ipairs(notes) do
    if note.metadata and note.metadata.status == status then
      table.insert(filtered, note)
    end
  end
  return filtered
end

-- Filter notes by confidence
function M.filter_by_confidence(notes, confidence)
  local filtered = {}
  for _, note in ipairs(notes) do
    if note.metadata and note.metadata.confidence == confidence then
      table.insert(filtered, note)
    end
  end
  return filtered
end

-- Filter notes due for review
function M.filter_due_reviews(notes, current_date)
  current_date = current_date or os.date("%Y-%m-%d")
  local filtered = {}

  for _, note in ipairs(notes) do
    if
      note.metadata
      and note.metadata.status == "evergreen"
      and note.metadata.next_review
      and note.metadata.next_review <= current_date
    then
      table.insert(filtered, note)
    end
  end

  -- Sort by overdue amount (oldest first)
  table.sort(filtered, function(a, b)
    return a.metadata.next_review < b.metadata.next_review
  end)

  return filtered
end

return M
