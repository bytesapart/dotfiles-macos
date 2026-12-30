-- Files with keys and passwords in them: leave no copies behind.
--
-- LazyVim keeps the undo history of every file, so a key that was replaced
-- long ago is still on disk in ~/.local/state/nvim/undo. Swap files hold the
-- text too, and what was yanked, searched or typed after `:` is saved on exit.
-- Undo works as always in these files, until they are closed.
local patterns = {
  ".env",
  ".env.*",
  "*.env",
  ".envrc",
  ".netrc",
  ".pgpass",
  ".npmrc",
  ".pypirc",
  "*.pem",
  "*.key",
  "*.p8",
  "*/.ssh/id_*",
  "*/.aws/credentials",
  "*/.config/gh/hosts.yml",
  "*/secrets.*",
  "credentials.json",
}

vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile", "BufFilePost" }, {
  group = vim.api.nvim_create_augroup("secret_files", { clear = true }),
  pattern = patterns,
  desc = "No undo file, swap file or saved registers for files with secrets",
  callback = function(event)
    vim.bo[event.buf].undofile = false
    vim.bo[event.buf].swapfile = false
    vim.o.shada = "" -- for the rest of this nvim: write no history on exit
  end,
})
