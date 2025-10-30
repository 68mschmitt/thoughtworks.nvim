-- .luacheckrc
stds.nvim = {
  globals = {"vim"},
  read_globals = {"vim"}
}

std = "lua51+nvim"
max_line_length = 120

ignore = {
  "212", -- Unused argument (common in callbacks)
}

exclude_files = {
  ".luacheckrc"
}
