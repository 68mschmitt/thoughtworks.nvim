local M = {}

-- Lazy load submodules
M.config = require("thoughtworks.config")
M.utils = require("thoughtworks.utils")
M.picker = require("thoughtworks.picker")
M.templates = require("thoughtworks.templates")
M.metadata = require("thoughtworks.metadata")
M.capture = require("thoughtworks.capture")
M.review = require("thoughtworks.review")
M.scanner = require("thoughtworks.scanner")
M.classification = require("thoughtworks.classification")

-- Setup function
function M.setup(opts)
  M.config.setup(opts or {})
end

-- Public API shortcuts
M.quick_capture = function()
  M.capture.quick_capture()
end

M.scan_notes = function()
  return M.scanner.scan_notes()
end

M.calculate_review = function(confidence, date)
  return M.review.calculate_next_review(confidence, date)
end

M.detect_type = function(content)
  return M.classification.detect_note_type(content)
end

return M
