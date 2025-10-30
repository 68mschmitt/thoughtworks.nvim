-- scripts/minimal_init.lua
-- Add plugin to runtime path
vim.opt.rtp:append(".")

-- Add Plenary to runtime path (assumes installed in standard location)
local plenary_dir = vim.fn.stdpath("data") .. "/site/pack/vendor/start/plenary.nvim"
if vim.fn.isdirectory(plenary_dir) == 1 then
  vim.opt.rtp:append(plenary_dir)
end

-- Load Plenary
vim.cmd("runtime! plugin/plenary.vim")
require("plenary.busted")
