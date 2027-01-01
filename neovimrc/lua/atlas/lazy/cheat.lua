return {
    'siawkz/nvim-cheatsh',
    dependencies = {
        "ibhagwan/fzf-lua",
    },
    cmd = { "CheatList", "Cheat" },
    keys = {
        { "<leader>?", "<cmd>CheatList<CR>", desc = "CheatList" },
    },
    opts = {},
    config = function(_, opts)
        require('nvim-cheatsh').setup(opts)
    end
}
