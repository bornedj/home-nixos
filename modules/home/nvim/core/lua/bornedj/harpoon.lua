local harpoon = require("harpoon")

-- Apply quick menu edits on close rather than only on :w, matching how the
-- menu behaved under harpoon v1.
harpoon:setup({ settings = { save_on_toggle = true, sync_on_ui_close = true } })

local list = function() return harpoon:list() end

vim.keymap.set("n", "<leader>a", function() list():add() end)
vim.keymap.set("n", "<C-e>", function() harpoon.ui:toggle_quick_menu(list()) end)

for index, key in ipairs({ "<C-z>", "<C-x>", "<C-c>", "<C-v>", "<M-z>", "<M-x>", "<M-c>", "<M-v>" }) do
    vim.keymap.set("n", key, function() list():select(index) end)
end
