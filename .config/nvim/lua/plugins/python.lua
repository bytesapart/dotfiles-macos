-- Python: ruff finds mistakes; ty does completion, documentation and "go to
-- definition". Both are single small programs, which mason installs on the first
-- start.

-- ty reads the whole folder it is started in. For a script outside any project
-- that is its own folder, but not one as big as the home folder or ~/Documents.
local function ty_folder(buffer, start)
  local markers = { "ty.toml", "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" }
  local file = vim.fs.normalize(vim.api.nvim_buf_get_name(buffer))
  local folder = vim.fs.root(buffer, markers) or vim.fs.dirname(file)
  local home = vim.fs.normalize("~")
  local is_project = vim.fs.root(buffer, markers) ~= nil and folder ~= home
  local in_home = folder == home or vim.fs.dirname(folder) == home
  if is_project or not (in_home or vim.startswith(home, folder)) then
    start(folder)
  end
end

local function uses_ty(folder)
  if not folder then return false end
  if vim.uv.fs_stat(folder .. "/ty.toml") then return true end
  local file = io.open(folder .. "/pyproject.toml")
  if not file then return false end
  local text = file:read("a")
  file:close()
  return text:find("[tool.ty", 1, true) ~= nil
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ruff = {
          init_options = {
            settings = {
              -- For projects without ruff settings: real mistakes, not style
              configurationPreference = "filesystemFirst",
              lint = { select = { "E4", "E7", "E9", "F" } },
            },
          },
          on_attach = function(client)
            client.server_capabilities.hoverProvider = false -- ty has more to say
          end,
        },
        ty = {
          root_dir = ty_folder,
          settings = { ty = { diagnosticMode = "off" } },
          -- Code that was not written for a type checker has type errors all over:
          -- show them only in projects that are set up for ty
          before_init = function(_, config)
            if uses_ty(config.root_dir) then
              config.settings.ty.diagnosticMode = "openFilesOnly"
            end
          end,
        },
      },
    },
    init = function()
      -- Saving does not reformat the file: in a project that is not formatted with
      -- ruff all its lines would change. <leader>cf still does it.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("python_no_autoformat", { clear = true }),
        pattern = "python",
        callback = function(event)
          vim.b[event.buf].autoformat = false
        end,
      })
    end,
  },
}
