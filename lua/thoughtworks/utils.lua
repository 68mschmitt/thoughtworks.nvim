local M = {}

-- Seed random number generator
math.randomseed(os.time())

-- Generate UUID (Phase 1: simple random-based approach)
function M.generate_uuid()
  local template = "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx"

  return string.gsub(template, "[xy]", function(c)
    local v = (c == "x") and math.random(0, 15) or math.random(8, 11)
    return string.format("%x", v)
  end)
end

-- Convert string to slug (for filenames)
function M.slugify(str)
  if not str or str == "" then
    return ""
  end

  local slug = str:lower()
  slug = slug:gsub("%s+", "-") -- spaces to hyphens
  slug = slug:gsub("[^%w%-]", "") -- remove non-alphanumeric except hyphens
  slug = slug:gsub("%-+", "-") -- collapse multiple hyphens
  slug = slug:gsub("^%-+", "") -- trim leading hyphens
  slug = slug:gsub("%-+$", "") -- trim trailing hyphens

  return slug
end

-- Safe string trim
function M.trim(str)
  if not str then
    return ""
  end
  return vim.trim(str)
end

-- Check if string is empty or nil
function M.is_empty(str)
  return not str or str == "" or vim.trim(str) == ""
end

return M
