return {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        "williamboman/mason.nvim",
        "williamboman/mason-lspconfig.nvim",
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-cmdline",
        "hrsh7th/nvim-cmp",
        "L3MON4D3/LuaSnip",
        "saadparwaiz1/cmp_luasnip",
        "j-hui/fidget.nvim",
    },

    config = function()
        local cmp = require('cmp')
        local cmp_lsp = require("cmp_nvim_lsp")

        -- Move capabilities definition outside specific server setup
        -- and use vim.lsp.protocol.make_client_capabilities directly as the base
        local capabilities = vim.lsp.protocol.make_client_capabilities()
        capabilities = vim.tbl_deep_extend(
            "force",
            capabilities,
            cmp_lsp.default_capabilities()
        )

        require("fidget").setup({})
        require("mason").setup({
            registries = {
                'github:mason-org/mason-registry',
                'github:crashdummyy/mason-registry',
            },
        })

        vim.lsp.config("jdtls", {
            capabilities = capabilities,
            cmd = function(dispatchers, config)
                local data_dir = vim.fn.stdpath("cache") .. "/jdtls/workspace"
                if config.root_dir then
                    data_dir = data_dir .. "/" .. vim.fn.fnamemodify(config.root_dir, ":p:h:t")
                end

                local config_cmd = {
                    "jdtls",
                    "--java-executable",
                    vim.fn.expand("~/.local/share/mise/installs/java/27.0.1+0/bin/java"),
                    "-data",
                    data_dir,
                }

                for a in string.gmatch((os.getenv("JDTLS_JVM_ARGS") or ""), "%S+") do
                    table.insert(config_cmd, string.format("--jvm-arg=%s", a))
                end

                return vim.lsp.rpc.start(config_cmd, dispatchers, {
                    cwd = config.cmd_cwd,
                    env = config.cmd_env,
                    detached = config.detached,
                })
            end,
        })

        require("mason-lspconfig").setup({
            ensure_installed = {
                "lua_ls",
                "rust_analyzer",
            },
            handlers = {
                -- Default handler, now passes capabilities via vim.lsp.configure
                function(server_name)
                    require("lspconfig")[server_name].setup {
                        capabilities = capabilities -- This is correct here
                    }
                end,

                ["lua_ls"] = function()
                    local lspconfig = require("lspconfig")
                    lspconfig.lua_ls.setup {
                        capabilities = capabilities, -- This is correct here
                        settings = {
                            Lua = {
                                diagnostics = {
                                    globals = { "vim", "it", "describe", "before_each", "after_each" },
                                }
                            }
                        }
                    }
                end,
            }
        })

        local cmp_select = { behavior = cmp.SelectBehavior.Select }

        cmp.setup({
            snippet = {
                expand = function(args)
                    require('luasnip').lsp_expand(args.body) -- For `luasnip` users.
                end,
            },
            mapping = cmp.mapping.preset.insert({
                ['<C-p>'] = cmp.mapping.select_prev_item(cmp_select),
                ['<C-k>'] = cmp.mapping.select_next_item(cmp_select),
                ['<C-y>'] = cmp.mapping.confirm({ select = true }),
                ['<Cr>'] = cmp.mapping.confirm({ select = true }),
                ["<C-Space>"] = cmp.mapping.complete(),
            }),
            sources = cmp.config.sources({
                { name = 'nvim_lsp' },
                { name = 'vim-dadbod-completion' }, -- Assuming this is a valid source, otherwise remove or replace
                { name = 'luasnip' }, -- For luasnip usrs.
            }, {
                { name = 'buffer' },
            })
        })

        vim.diagnostic.config({
            -- update_in_insert = true,
            float = {
                focusable = false,
                style = "minimal",
                border = "rounded",
                source = "always",
                header = "",
                prefix = "",
            },
        })
    end
}
