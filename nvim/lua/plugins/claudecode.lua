-- claudecode.nvim: connect Neovim to Claude Code as its IDE (/ide), like the VS Code extension.
-- Claude Code runs in its own herdr pane, so Neovim opens no Claude terminal of its own
-- (provider "none") and starts the IDE server at launch (VeryLazy), not on the first key press.
-- In Claude Code, run /ide and pick Neovim to connect.
return {
  {
    "coder/claudecode.nvim",
    event = "VeryLazy",
    opts = {
      terminal = { provider = "none" },
    },
    keys = {
      { "<leader>a", "", desc = "+ai", mode = { "n", "v" } },
      { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
      { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
      {
        "<leader>as",
        "<cmd>ClaudeCodeTreeAdd<cr>",
        desc = "Add file",
        ft = { "NvimTree", "neo-tree", "oil", "snacks_picker_list" },
      },
      { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
    },
  },
}
