local M = {}

-- Calculate next review date
function M.calculate_next_review(confidence, current_date)
  if confidence < 1 or confidence > 5 then
    error("confidence must be between 1 and 5")
  end

  local config = require("thoughtworks.config").get()
  local schedule = config.review_schedule[confidence]

  if not schedule then
    error(string.format("review_schedule missing for confidence %d", confidence))
  end

  -- Parse current date or use today
  current_date = current_date or os.date("%Y-%m-%d")
  local year, month, day = current_date:match("(%d+)%-(%d+)%-(%d+)")

  if not year or not month or not day then
    error("Invalid date format, expected YYYY-MM-DD")
  end

  -- Calculate next review date
  local current_time = os.time({
    year = tonumber(year),
    month = tonumber(month),
    day = tonumber(day),
  })

  local interval_seconds = schedule.interval * 24 * 60 * 60
  local next_time = current_time + interval_seconds
  local next_date = os.date("%Y-%m-%d", next_time)

  return next_date, schedule.name
end

return M
