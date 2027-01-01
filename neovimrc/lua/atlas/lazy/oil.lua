return {
  'stevearc/oil.nvim',
  cmd = "Oil",
  keys = {
    { "<leader>pv", "<cmd>Oil<CR>", desc = "Open parent directory" },
  },
  opts = {},
  dependencies = { { "nvim-tree/nvim-web-devicons", opts = {} } },
}
