-- Plugins, managed by Neovim's built-in package manager (:h vim.pack).
--
-- Update:   :packupdate          (review, then :write to confirm or :quit to discard)
-- Remove:   delete the spec below, then :packdel <name>
-- Versions are pinned in nvim-pack-lock.json, which is tracked in git.

local gh = function(repo) return "https://github.com/" .. repo end

-- Build steps, run after a plugin is installed or updated.
-- Registered before vim.pack.add() so they also fire on first install.
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(ev)
        local name, kind = ev.data.spec.name, ev.data.kind
        if kind ~= "install" and kind ~= "update" then
            return
        end

        if name == "nvim-treesitter" then
            if not ev.data.active then vim.cmd.packadd("nvim-treesitter") end
            vim.cmd("TSUpdate")
        elseif name == "go.nvim" then
            if not ev.data.active then vim.cmd.packadd("go.nvim") end
            require("go.install").update_all_sync()
        end
    end,
})

-- Read by diffs.nvim when it loads, so set it first.
vim.g.diffs = {
    integrations = { "fugitive", "neogit", "neojj", "gitsigns" },
}

vim.pack.add({
    -- Libraries other plugins depend on
    gh("nvim-lua/plenary.nvim"),
    gh("nvim-tree/nvim-web-devicons"),
    gh("nvim-mini/mini.nvim"),
    gh("nvim-neotest/nvim-nio"),
    gh("ray-x/guihua.lua"),

    -- Colorscheme
    { src = gh("catppuccin/nvim"), name = "catppuccin" },

    -- Treesitter
    { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
    gh("nvim-treesitter/nvim-treesitter-context"),
    { src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
    gh("windwp/nvim-ts-autotag"),

    -- LSP and completion
    gh("neovim/nvim-lspconfig"),
    { src = gh("j-hui/fidget.nvim"), version = "legacy" }, -- LSP progress
    gh("onsails/lspkind.nvim"),
    gh("hrsh7th/nvim-cmp"),
    gh("hrsh7th/cmp-nvim-lsp"),
    gh("hrsh7th/cmp-buffer"),
    gh("hrsh7th/cmp-path"),
    gh("hrsh7th/cmp-cmdline"),
    { src = gh("L3MON4D3/LuaSnip"), version = "v1.2.1" },
    gh("saadparwaiz1/cmp_luasnip"),
    gh("lewis6991/hover.nvim"),
    gh("pmizio/typescript-tools.nvim"),
    gh("ray-x/go.nvim"),

    -- Editing
    gh("numToStr/Comment.nvim"),
    gh("kylechui/nvim-surround"),
    gh("tpope/vim-sleuth"), -- detect indent settings (respects .editorconfig)
    gh("mbbill/undotree"),

    -- Navigation
    gh("ibhagwan/fzf-lua"),
    gh("stevearc/oil.nvim"),

    -- Git
    gh("tpope/vim-fugitive"),
    gh("lewis6991/gitsigns.nvim"),
    gh("sindrets/diffview.nvim"),
    gh("justinmk/guh.nvim"),      -- GitHub CLI integration
    gh("barrettruth/diffs.nvim"), -- better diffs in fugitive, gitsigns, guh

    -- Databases
    gh("tpope/vim-dadbod"),
    gh("kristijanhusak/vim-dadbod-ui"),
    gh("kristijanhusak/vim-dadbod-completion"),

    -- Debugging
    gh("mfussenegger/nvim-dap"),
    gh("rcarriga/nvim-dap-ui"),

    -- Misc
    gh("ellisonleao/dotenv.nvim"),
    gh("HakonHarnes/img-clip.nvim"),
    gh("MeanderingProgrammer/render-markdown.nvim"),
}, { confirm = false })

-- Only loaded for markdown files (it was ft = "markdown" under lazy.nvim).
vim.pack.add({
    { src = gh("obsidian-nvim/obsidian.nvim"), version = vim.version.range("*") },
}, { confirm = false, load = function() end })

---------------------------------------------------------------------------
-- Plugin setup
---------------------------------------------------------------------------

-- Run each setup on its own, so one broken plugin doesn't stop the rest.
local function setup(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        vim.notify(("Failed to set up %s: %s"):format(name, err), vim.log.levels.ERROR)
    end
end

setup("catppuccin", function() vim.cmd.colorscheme("catppuccin-mocha") end)
setup("Comment", function() require("Comment").setup() end)
setup("fidget", function() require("fidget").setup() end)
setup("fzf-lua", function() require("dmitri.plugins.fzf-lua") end)
setup("gitsigns", function() require("gitsigns").setup() end)
setup("nvim-surround", function() require("nvim-surround").setup() end)
setup("nvim-ts-autotag", function()
    require("nvim-ts-autotag").setup({ autotag = { enabled = true } })
end)
setup("typescript-tools", function() require("typescript-tools").setup({}) end)
setup("go", function() require("go").setup() end)
setup("render-markdown", function() require("render-markdown").setup({}) end)
setup("img-clip", function()
    require("img-clip").setup({})
    vim.keymap.set("n", "<leader>p", "<cmd>PasteImage<cr>", { desc = "Paste image from system clipboard" })
end)

setup("hover", function()
    require("hover").setup({
        init = function()
            require("hover.providers.lsp")
        end,
        preview_opts = { border = nil },
        -- Move an open hover window to a preview window when pressing the hover keymap
        preview_window = false,
        title = true,
    })
end)

-- Debugging (PHP via Xdebug)
setup("dap", function()
    local dap = require("dap")
    local dapui = require("dapui")
    dapui.setup()

    dap.listeners.after.event_initialized["dapui_config"] = function() dapui.open() end
    dap.listeners.before.event_terminated["dapui_config"] = function() dapui.close() end
    dap.listeners.before.event_exited["dapui_config"] = function() dapui.close() end

    dap.adapters.php = {
        type = "executable",
        command = "node",
        args = { vim.fn.expand("~/.local/apps/vscode-php-debug/out/phpDebug.js") },
    }
    dap.configurations.php = {
        { type = "php", request = "launch", name = "Listen for Xdebug", port = 9000 },
    }
end)

vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    once = true,
    callback = function()
        setup("obsidian", function()
            vim.cmd.packadd("obsidian.nvim")
            require("obsidian").setup({
                legacy_commands = false,
                workspaces = {
                    { name = "personal", path = "~/Sync/obsidian/personal" },
                },
            })
        end)
    end,
})
