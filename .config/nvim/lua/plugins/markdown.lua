-- Markdown as it is meant to look: headings, lists, tables and code blocks. The
-- line with the cursor shows the text as it is; <leader>um switches it off and on.
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    opts = {
      heading = { sign = false, icons = {} },
      code = { sign = false, width = "block", right_pad = 1 },
      completions = { lsp = { enabled = false } },
    },
    config = function(_, opts)
      local markdown = require("render-markdown")
      markdown.setup(opts)
      Snacks.toggle({ name = "Render Markdown", get = markdown.get, set = markdown.set }):map("<leader>um")
    end,
  },
}
