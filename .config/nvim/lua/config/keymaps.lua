-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- A mouse drag (e.g. selecting text in Orca's terminal) leaves nvim in visual
-- mode, where `:` prefills `'<,'>` and `:q` then fails with "E16: Invalid range".
-- Drop that range for quit/write-quit commands so they work from visual mode.
vim.keymap.set("c", "<CR>", function()
  local line = vim.fn.getcmdline()
  if vim.fn.getcmdtype() == ":" then
    local cmd = line:match("^'<,'>%s*(%a+!?)%s*$")
    if cmd and vim.tbl_contains({ "q", "q!", "qa", "qa!", "qall", "qall!", "quit", "quit!", "wq", "wq!", "wqa", "wqa!", "x", "x!", "xa", "xa!" }, cmd) then
      return "<C-u><Esc><Esc>:" .. cmd .. "<CR>"
    end
  end
  return "<CR>"
end, { expr = true, desc = "Quit works from visual mode" })
