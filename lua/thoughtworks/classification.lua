local M = {}

-- Detect note type from content
function M.detect_note_type(content)
  -- content is array of lines
  local text = table.concat(content, "\n"):lower()

  -- Meeting indicators
  if
    text:match("standup")
    or text:match("sprint")
    or text:match("1%-on%-1")
    or text:match("attendees:")
    or text:match("action items:")
  then
    return "meeting"
  end

  -- Practice indicators (code blocks + problem solving)
  local has_code = text:match("```") ~= nil
  local has_problem = text:match("problem") or text:match("solution") or text:match("exercise")
  if has_code and has_problem then
    return "practice"
  end

  -- Profile indicators
  if
    text:match("role:")
    or text:match("team:")
    or text:match("contact:")
    or text:match("expertise:")
    or text:match("interactions:")
  then
    return "profile"
  end

  -- Reference indicators (how-to, steps)
  if text:match("how to") or text:match("steps:") or text:match("1%.%s") or text:match("troubleshooting:") then
    return "reference"
  end

  -- Source indicators (book/article notes)
  if text:match("chapter") or text:match("page%s%d") or text:match("source:") or text:match("author:") or text:match("isbn") then
    return "source"
  end

  -- Idea indicators (quick/fleeting)
  if text:match("quick capture") or text:match("fleeting") or text:match("inspiration") then
    return "idea"
  end

  -- Default to concept
  return "concept"
end

return M
