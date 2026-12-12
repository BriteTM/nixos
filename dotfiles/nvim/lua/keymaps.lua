local map = vim.keymap.set

map('i', 'jk', '<Esc>')
map('n', '<leader>w', '<Cmd>w<CR>', { desc = 'Write' })
map('n', '<leader>so', '<Cmd>so<CR>', { desc = 'Source' })
map('n', '<leader>q', '<Cmd>q<CR>', { desc = 'Quit' })
map({ 'n', 'x' }, '<leader>y', '"+y', { desc = 'Yank to CB ' })
map({ 'n', 'x' }, '<leader>p', '"+p', { desc = 'Paste from CB' })
map({ 'n', 'x' }, '<leader>fd', '<Cmd>Fb ~/Documents/Reports<CR>', { desc = 'Find Reports' })
map('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
map('n', '<leader>ll', '<Cmd>LspLog<CR>', { desc = 'LspLog' })

vim.keymap.set({ "n", "o", "x" }, "w", "<cmd>lua require('spider').motion('w')<CR>")
vim.keymap.set({ "n", "o", "x" }, "e", "<cmd>lua require('spider').motion('e')<CR>")
vim.keymap.set({ "n", "o", "x" }, "b", "<cmd>lua require('spider').motion('b')<CR>")
vim.keymap.set({ "n", "o", "x" }, "ge", "<cmd>lua require('spider').motion('ge')<CR>")

map('n', '<C-H>', '<C-w>h')
map('n', '<C-J>', '<C-w>j')
map('n', '<C-K>', '<C-w>k')
map('n', '<C-L>', '<C-w>l')
map('n', '<leader>sv', '<Cmd>vsplit<CR>', { desc = 'Split Vertical' })
map('n', '<leader>sh', '<Cmd>split<CR>', { desc = 'Split Horizontal' })

map('n', '<leader>li', ':checkhealth vim.lsp<CR>', { desc = 'Show LSP Info' })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down", silent = true })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up", silent = true })

-- LspAttach
vim.api.nvim_create_autocmd('LspAttach', {
  desc = 'Standard and Rust-specific LSP actions',
  callback = function(args)
    local bufnr = args.buf
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    local opts = { buffer = bufnr, silent = true }

    -- Keymaps
    map('n', 'gd', function() vim.lsp.buf.definition() end, opts)
    map('n', '<leader>cd', function() vim.diagnostic.open_float() end, opts)
    map('n', '[d', function() vim.diagnostic.jump({ count = -1 }) end, opts)
    map('n', ']d', function() vim.diagnostic.jump({ count = 1 }) end, opts)

    -- Rustaceanvim Keybinds
    if client and client.name == 'rust-analyzer' then
      map('n', '<leader>ca', function() vim.cmd.RustLsp('codeAction') end, opts)
      map('n', 'K', function() vim.cmd.RustLsp({ 'hover', 'actions' }) end, opts)
      map('n', '<leader>lf', function()
        vim.lsp.buf.format({ bufnr = bufnr })
      end, { silent = true, buffer = bufnr, desc = 'Format Buffer' })
    else
      map('n', 'K', function() vim.lsp.buf.hover() end, opts)
      map('n', '<leader>ca', function() vim.lsp.buf.code_action() end, opts)
    end
  end
})

-- Telescope
local builtin = require('telescope.builtin')
map('n', '<leader>ff', builtin.find_files, { desc = 'Find Files' })
map('n', '<leader>fg', builtin.live_grep, { desc = 'Live Grep (Search inside files)' })
map('n', '<leader>fb', builtin.buffers, { desc = 'Find open buffers' })
map("n", "<leader>fs", builtin.lsp_dynamic_workspace_symbols, { desc = "Find LSP Symbols" })

map('n', '<leader>fh', builtin.help_tags, { desc = 'Search Neovim Help' })
map('n', '<leader>fs', builtin.lsp_document_symbols, { desc = 'Search Functions/Variables' })
map('n', '<leader>fp', '<Cmd>Telescope projects<CR>', { desc = ' Find Project' })

-- Undotree
map('n', '<leader>u', '<Cmd>Undotreetoggle<CR>', { desc = 'Undotree' })

-- Harpoon
map('n', '<leader>ha', function() require('harpoon'):list():add() end, { desc = 'Harpoon Add' })
map('n', '<leader>he', function() require('harpoon').ui:toggle_quick_menu(require('harpoon'):list()) end,
  { desc = 'Harpoon Menu' })
map('n', '<leader>1', function() require('harpoon'):list():select(1) end, { desc = 'Harpoon 1' })
map('n', '<leader>2', function() require('harpoon'):list():select(2) end, { desc = 'Harpoon 2' })
map('n', '<leader>3', function() require('harpoon'):list():select(3) end, { desc = 'Harpoon 3' })
map('n', '<leader>4', function() require('harpoon'):list():select(4) end, { desc = 'Harpoon 4' })

-- Persistence
map('n', '<leader>qs', function() require('persistence').load() end, { desc = 'Restore Session for CWD' })
map('n', '<leader>ql', function() require('persistence').load({ last = true }) end, { desc = 'Restore Last Session' })
map('n', '<leader>qd', function() require('persistence').stop() end, { desc = 'Stop Saving Session' })

-- Keymaps for debugging
local dap = require("dap")

-- In your keymaps file (or inside dap.lua)
map("n", "<leader>ds", function()
  local dap = require("dap")
  local dapui = require("dapui")
  dap.disconnect({ terminateDebuggee = false })
  dap.close()
  dapui.close()
end, { desc = "Debug: Stop & Close UI" })
map("n", "<leader>dc", dap.continue, { desc = "Debug: Start/Continue" })
map("n", "<leader>di", dap.step_into, { desc = "Debug: Step Into" })
map("n", "<leader>do", dap.step_over, { desc = "Debug: Step Over" })
map("n", "<leader>dO", dap.step_out, { desc = "Debug: Step Out" })
map("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug: Toggle Breakpoint" })
map("n", "<leader>dB", function()
  dap.set_breakpoint(vim.fn.input('Breakpoint condition: '))
end, { desc = "Debug: Conditional Breakpoint" })


-- Emacs bindings
map("n", "<leader>.", function()
  require("vertico-files").open()
end, { desc = "Find file (buffer directory)" })

map("n", "<leader>fp", function()
  require("vertico-files").open(vim.fn.stdpath("config"))
end, { desc = "Find file in Neovim config" })

local function open_buffer_switcher(prompt_title)
  require("telescope.builtin").buffers(require("telescope.themes").get_ivy({
    sort_mru = true,
    ignore_current_buffer = true,
    previewer = false,
    prompt_prefix = prompt_title,
    layout_config = { height = 0.35 },
    attach_mappings = function(_, map_buf)
      local actions = require("telescope.actions")
      map_buf("i", "<C-d>", actions.delete_buffer)
      map_buf("n", "d", actions.delete_buffer)
      return true
    end,
  }))
end

-- Doom Evil buffer bindings (SPC , / SPC b b / SPC < / SPC b B)
map("n", "<leader>,", function() open_buffer_switcher("Switch to buffer: ") end, { desc = "Switch to buffer" })
map("n", "<leader>bb", function() open_buffer_switcher("Switch to buffer: ") end, { desc = "Switch to buffer" })
map("n", "<leader><", function() open_buffer_switcher("Switch to buffer (all): ") end, { desc = "Switch to all buffers" })
map("n", "<leader>bB", function() open_buffer_switcher("Switch to buffer (all): ") end, { desc = "Switch to all buffers" })

-- Toggle last buffer (Doom SPC TAB / SPC `)
map("n", "<leader><Tab>", "<Cmd>b#<CR>", { desc = "Switch to last buffer" })
map("n", "<leader>`", "<Cmd>b#<CR>", { desc = "Switch to last buffer" })

-- Kill buffer without closing window (Doom SPC b d / SPC b k)
map("n", "<leader>bd", "<Cmd>bp | bd #<CR>", { desc = "Kill buffer" })
map("n", "<leader>bk", "<Cmd>bp | bd #<CR>", { desc = "Kill buffer" })

-- Cycle buffers (Doom SPC b n / SPC b p and Evil ]b / [b)
map("n", "<leader>bn", "<Cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<leader>bp", "<Cmd>bprevious<CR>", { desc = "Previous buffer" })
map("n", "]b", "<Cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "[b", "<Cmd>bprevious<CR>", { desc = "Previous buffer" })

-- Doom-style bottom terminal toggle (<leader>ot and <leader>t)
local term_buf = nil
local term_win = nil

local function toggle_terminal()
  if term_win and vim.api.nvim_win_is_valid(term_win) then
    vim.api.nvim_win_hide(term_win)
    term_win = nil
    return
  end

  vim.cmd("botright 12split")
  term_win = vim.api.nvim_get_current_win()

  if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
    vim.api.nvim_win_set_buf(term_win, term_buf)
  else
    local root = vim.fs.root(0, { "Cargo.toml", ".git" }) or vim.fn.expand("%:p:h")
    if root ~= "" then
      vim.cmd("lcd " .. vim.fn.fnameescape(root))
    end
    vim.cmd("terminal")
    term_buf = vim.api.nvim_get_current_buf()
    vim.bo[term_buf].buflisted = false
  end

  vim.wo[term_win].number = false
  vim.wo[term_win].relativenumber = false
  vim.wo[term_win].signcolumn = "no"
  vim.cmd("startinsert")
end

map({ "n", "t" }, "<leader>ot", toggle_terminal, { desc = "Open Terminal (Doom SPC o t)" })
map({ "n", "t" }, "<C-\\>", toggle_terminal, { desc = "Toggle Terminal" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit Terminal Mode" })

-- Doom Emacs `SPC b i` (`ibuffer`) interactive buffer manager
local function open_ibuffer()
  local bufs = vim.tbl_filter(function(b)
    return vim.bo[b].buflisted
  end, vim.api.nvim_list_bufs())

  if #bufs == 0 then
    vim.notify("No listed buffers", vim.log.levels.INFO)
    return
  end

  local lines = {}
  local map_line_to_buf = {}

  for _, b in ipairs(bufs) do
    local mod = vim.bo[b].modified and "[+]" or "   "
    local cur = (b == vim.api.nvim_get_current_buf()) and "%" or " "
    local name = vim.api.nvim_buf_get_name(b)
    name = (name ~= "") and vim.fn.fnamemodify(name, ":~:.") or "[No Name]"
    local ft = vim.bo[b].filetype ~= "" and (" (" .. vim.bo[b].filetype .. ")") or ""
    table.insert(lines, string.format(" %s %3d %s  %s%s", cur, b, mod, name, ft))
    map_line_to_buf[#lines] = b
  end

  vim.cmd("botright " .. math.min(#lines + 2, 15) .. "new")
  local ui_win = vim.api.nvim_get_current_win()
  local ui_buf = vim.api.nvim_get_current_buf()

  vim.bo[ui_buf].buftype = "nofile"
  vim.bo[ui_buf].bufhidden = "wipe"
  vim.bo[ui_buf].swapfile = false
  vim.bo[ui_buf].filetype = "ibuffer"
  vim.api.nvim_buf_set_lines(ui_buf, 0, -1, false, lines)
  vim.bo[ui_buf].modifiable = false

  vim.wo[ui_win].number = false
  vim.wo[ui_win].relativenumber = false
  vim.wo[ui_win].cursorline = true
  vim.wo[ui_win].signcolumn = "no"

  local function target_buf()
    return map_line_to_buf[vim.api.nvim_win_get_cursor(ui_win)[1]]
  end

  local bopts = { buffer = ui_buf, silent = true }

  -- <CR>: jump to buffer
  map("n", "<CR>", function()
    local b = target_buf()
    vim.api.nvim_win_close(ui_win, true)
    if b and vim.api.nvim_buf_is_valid(b) then
      vim.api.nvim_set_current_buf(b)
    end
  end, bopts)

  -- d: delete buffer under cursor and refresh list
  map("n", "d", function()
    local b = target_buf()
    if b and vim.api.nvim_buf_is_valid(b) then
      pcall(vim.api.nvim_buf_delete, b, { force = false })
    end
    vim.api.nvim_win_close(ui_win, true)
    open_ibuffer()
  end, bopts)

  -- w: save buffer under cursor and refresh list
  map("n", "w", function()
    local b = target_buf()
    if b and vim.api.nvim_buf_is_valid(b) then
      vim.api.nvim_buf_call(b, function()
        vim.cmd("silent! write")
      end)
    end
    vim.api.nvim_win_close(ui_win, true)
    open_ibuffer()
  end, bopts)

  -- q / <Esc>: close ibuffer panel
  map("n", "q", function() vim.api.nvim_win_close(ui_win, true) end, bopts)
  map("n", "<Esc>", function() vim.api.nvim_win_close(ui_win, true) end, bopts)
end

map("n", "<leader>bi", open_ibuffer, { desc = "Interactive Buffer List (ibuffer)" })
