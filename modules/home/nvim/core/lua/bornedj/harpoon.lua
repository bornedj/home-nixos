local harpoon = require("harpoon")

-- Apply quick menu edits on close rather than only on :w, matching how the
-- menu behaved under harpoon v1.
harpoon:setup({ settings = { save_on_toggle = true, sync_on_ui_close = true } })

-- Buffer-local, so inside the menu it takes precedence over the global <C-v>
-- that jumps to mark 4.
harpoon:extend({
    UI_CREATE = function(cx)
        vim.keymap.set("n", "<C-v>", function()
            harpoon.ui:select_menu_item({ vsplit = true })
        end, { buffer = cx.bufnr })
    end,
})

local list = function() return harpoon:list() end

vim.keymap.set("n", "<leader>a", function() list():add() end)
vim.keymap.set("n", "<C-e>", function() harpoon.ui:toggle_quick_menu(list()) end)

for index, key in ipairs({ "<C-z>", "<C-x>", "<C-c>", "<C-v>", "<M-z>", "<M-x>", "<M-c>", "<M-v>" }) do
    vim.keymap.set("n", key, function() list():select(index) end)
end
