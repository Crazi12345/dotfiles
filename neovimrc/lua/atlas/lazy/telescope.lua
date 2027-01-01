return {
    "nvim-telescope/telescope.nvim",

    version = "*",

    dependencies = {
        "nvim-lua/plenary.nvim"
    },

    cmd = "Telescope",

    keys = {
        { "<leader>pf", function() require('telescope.builtin').find_files() end, desc = "Find files" },
        { "<leader>pF", function() require('telescope.builtin').treesitter() end, desc = "Treesitter symbols" },
        { "<leader>ch", function() require('telescope.builtin').colorscheme() end, desc = "Colorscheme" },
        { "<leader>PP", function() require('telescope.builtin').planets() end, desc = "Planets" },
        { "<leader>DD", function() require('telescope.builtin').diagnostics() end, desc = "Diagnostics" },
        { "<leader>gc", function() require('telescope.builtin').git_commits() end, desc = "Git commits" },
        { "<leader>gb", function() require('telescope.builtin').git_branches() end, desc = "Git branches" },
        { "<leader>gs", function() require('telescope.builtin').git_status() end, desc = "Git status" },
        { "<leader>mp", function() require('telescope.builtin').man_pages() end, desc = "Man pages" },
        { "<C-p>", function() require('telescope.builtin').git_files() end, desc = "Git files" },
        {
            "<leader>pws",
            function()
                local word = vim.fn.expand("<cword>")
                require('telescope.builtin').grep_string({ search = word })
            end,
            desc = "Grep word",
        },
        {
            "<leader>pWs",
            function()
                local word = vim.fn.expand("<cWORD>")
                require('telescope.builtin').grep_string({ search = word })
            end,
            desc = "Grep WORD",
        },
        { "<leader>ps", function() require('telescope.builtin').live_grep({}) end, desc = "Live grep" },
        {
            "<leader>pS",
            function()
                require('telescope.builtin').grep_string({ search = vim.fn.input("Grep > ") })
            end,
            desc = "Grep string",
        },
        {
            "<leader>pm",
            function()
                require('telescope.builtin').lsp_document_symbols({
                    symbols = { "Function", "Method" }
                })
            end,
            desc = "Find functions and methods (LSP)",
        },
        { "<leader>vh", function() require('telescope.builtin').help_tags() end, desc = "Help tags" },
    },

    config = function()
        require('telescope').setup({})
    end
}
