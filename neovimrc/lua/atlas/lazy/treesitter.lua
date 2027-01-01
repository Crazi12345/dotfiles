return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
        local ts = require("nvim-treesitter")
        ts.setup({})
        ts.install({ "c", "c_sharp", "lua", "vim", "vimdoc", "query", "python" })

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("atlas_treesitter", { clear = true }),
            callback = function(args)
                if pcall(vim.treesitter.start, args.buf) then
                    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })
    end,
}
