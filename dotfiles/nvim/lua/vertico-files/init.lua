local M = {}

local history_path = vim.fn.stdpath("data") .. "/vertico-files-history.json"
local bookmarks_path = vim.fn.stdpath("data") .. "/vertico-files-bookmarks.json"
local history = nil
local bookmarks = nil

local function load_json(path)
  local f = io.open(path, "r")
  if not f then
    return {}
  end
  local ok, decoded = pcall(vim.json.decode, f:read("*a"))
  f:close()
  return (ok and type(decoded) == "table") and decoded or {}
end

local function save_json(path, data)
  local f = io.open(path, "w")
  if f then
    f:write(vim.json.encode(data))
    f:close()
  end
end

local function load_history()
  if not history then
    history = load_json(history_path)
  end
  return history
end

local function load_bookmarks()
  if not bookmarks then
    bookmarks = load_json(bookmarks_path)
  end
  return bookmarks
end

local function clean_path(p)
  return vim.fn.fnamemodify(p, ":p"):gsub("/$", "")
end

function M.toggle_bookmark(target)
  local raw = target or vim.api.nvim_buf_get_name(0)
  if raw == "" then
    return
  end
  local clean = clean_path(raw)
  local bm = load_bookmarks()
  if bm[clean] then
    bm[clean] = nil
    vim.notify("Removed bookmark: " .. vim.fn.fnamemodify(clean, ":~"), vim.log.levels.INFO)
  else
    bm[clean] = { added = os.time(), name = vim.fn.fnamemodify(clean, ":t") }
    vim.notify("Bookmarked: " .. vim.fn.fnamemodify(clean, ":~"), vim.log.levels.INFO)
  end
  save_json(bookmarks_path, bm)
end

local function record_visit(target)
  if not target or target == "" then
    return
  end
  local clean = clean_path(target)
  local db = load_history()
  local entry = db[clean] or { count = 0, last = 0 }
  entry.count = entry.count + 1
  entry.last = os.time()
  db[clean] = entry
  save_json(history_path, db)
end

local function frecency_bonus(entry_path)
  if not entry_path then
    return 0
  end
  local clean = clean_path(entry_path)
  local bm_boost = load_bookmarks()[clean] and 10.0 or 0 -- Bookmarked items pin to the very top
  local rec = load_history()[clean]
  if not rec then
    return bm_boost
  end
  local age_hours = math.max(0, (os.time() - rec.last) / 3600)
  local recency_weight = 1 / (1 + age_hours / 24)
  return bm_boost + (rec.count * 0.15) + (recency_weight * 0.25)
end

local function format_dir(dir)
  local clean = vim.fn.fnamemodify(dir, ":p:~")
  if not clean:match("/$") then
    clean = clean .. "/"
  end
  return clean
end

-- Doom Emacs `SPC RET` (`bookmark-jump`) equivalent
function M.bookmarks()
  local bm = load_bookmarks()
  local items = {}
  for path, meta in pairs(bm) do
    table.insert(items, {
      path = path,
      display = "★  " .. vim.fn.fnamemodify(path, ":~"),
      added = meta.added or 0,
    })
  end
  table.sort(items, function(a, b)
    return a.added > b.added
  end)

  if #items == 0 then
    vim.notify("No bookmarks yet (press <C-b> in Find File or <leader>bm)", vim.log.levels.INFO)
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local oil_ok, oil = pcall(require, "oil")

  pickers
    .new({}, {
      prompt_title = "Bookmarks",
      finder = finders.new_table({
        results = items,
        entry_maker = function(item)
          return {
            value = item,
            display = item.display,
            ordinal = item.display,
            path = item.path,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr, map_bm)
        -- <C-d> deletes a bookmark right from the list
        map_bm("i", "<C-d>", function()
          local entry = action_state.get_selected_entry()
          if entry then
            M.toggle_bookmark(entry.path)
            actions.close(prompt_bufnr)
            M.bookmarks()
          end
        end)

        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not entry then
            return
          end
          record_visit(entry.path)
          if vim.fn.isdirectory(entry.path) == 1 and oil_ok then
            oil.open(entry.path)
          else
            vim.cmd.edit(vim.fn.fnameescape(entry.path))
          end
        end)
        return true
      end,
    })
    :find()
end

function M.open(target_dir)
  local oil_ok, oil = pcall(require, "oil")
  local base_dir = target_dir or (oil_ok and oil.get_current_dir()) or vim.fn.expand("%:p:h")
  if base_dir == "" then
    base_dir = vim.fn.getcwd()
  end

  local initial_text = format_dir(base_dir)
  local last_dir = vim.fn.expand(initial_text)
  local fb = require("telescope").extensions.file_browser
  local conf = require("telescope.config").values

  local base_sorter = conf.generic_sorter({})
  local frecency_sorter = require("telescope.sorters").new({
    scoring_function = function(_, prompt, line, entry)
      local score = base_sorter:scoring_function(prompt, line, entry)
      if score < 0 then
        return -1
      end
      local path = entry and (entry.path or entry[1])
      local bonus = frecency_bonus(path)
      if prompt == "" then
        return 1 / (1 + bonus)
      end
      return math.max(0.0001, score - bonus)
    end,
    highlighter = base_sorter.highlighter,
  })

  fb.file_browser({
    path = last_dir,
    cwd = vim.uv.os_homedir(),
    prompt_prefix = "Find file: ",
    default_text = initial_text,
    select_buffer = true,
    sorter = frecency_sorter,
    on_input_filter_cb = function(prompt)
      local expanded = vim.fn.expand(prompt)
      local dir, filter
      if prompt:match("/$") and vim.fn.isdirectory(expanded) == 1 then
        dir = expanded
        filter = ""
      else
        dir = vim.fn.fnamemodify(expanded, ":h")
        filter = vim.fn.fnamemodify(prompt, ":t")
      end

      if vim.fn.isdirectory(dir) == 1 and dir ~= last_dir then
        last_dir = dir
        local bufnr = vim.api.nvim_get_current_buf()
        local picker = require("telescope.actions.state").get_current_picker(bufnr)
        if picker and picker.finder then
          picker.finder.path = dir
          picker:refresh(picker.finder, { reset_prompt = false })
        end
      end

      return { prompt = filter }
    end,
    attach_mappings = function(prompt_bufnr, map_fb)
      local actions = require("telescope.actions")
      local action_state = require("telescope.actions.state")

      -- <C-b> toggles bookmark on the highlighted item (or current directory if prompt ends with /)
		map_fb("i", "<BS>", function()
        local picker = action_state.get_current_picker(prompt_bufnr)
        if not picker then
          return
        end
        local current = picker:_get_prompt()
        if current == "" or current == "/" or current == "~/" then
          return
        end

        if current:match("/$") then
          -- Cursor is right after '/': delete the entire directory segment (like vertico-directory-up)
          local trimmed = current:gsub("/$", ""):gsub("[^/]+$", "")
          picker:set_prompt(trimmed)
        else
          -- Typing a filename/filter: delete a single character normally
          picker:set_prompt(current:sub(1, -2))
        end
      end)

      map_fb("i", "<Tab>", function()
        local entry = action_state.get_selected_entry()
        local picker = action_state.get_current_picker(prompt_bufnr)
        if not (entry and picker) then
          return
        end
        local selected = entry.path or entry[1]
        record_visit(selected)
        if vim.fn.isdirectory(selected) == 1 then
          picker:set_prompt(format_dir(selected))
        else
          actions.close(prompt_bufnr)
          vim.cmd.edit(vim.fn.fnameescape(selected))
        end
      end)

      actions.select_default:replace(function()
        local entry = action_state.get_selected_entry()
        local picker = action_state.get_current_picker(prompt_bufnr)
        local raw_prompt = picker and picker:_get_prompt() or ""
        local typed = raw_prompt ~= "" and vim.fn.expand(raw_prompt) or ""
        actions.close(prompt_bufnr)

        if typed == "" then
          return
        end

        local selected_path = entry and (entry.path or entry[1]) or nil
        local clean_typed = typed:gsub("/$", "")

        if raw_prompt:match("/$") then
          if vim.fn.isdirectory(clean_typed) == 0 then
            vim.fn.mkdir(clean_typed, "p")
          end
          if oil_ok then
            oil.open(clean_typed)
          end
          return
        end

        local is_existing_file = vim.fn.filereadable(typed) == 1 and vim.fn.isdirectory(typed) == 0
        local matches_selected = selected_path and (clean_typed == selected_path:gsub("/$", ""))

        if is_existing_file or matches_selected then
          local target = selected_path or typed
          record_visit(target)
          if vim.fn.isdirectory(target) == 1 and oil_ok then
            oil.open(target)
          else
            vim.cmd.edit(vim.fn.fnameescape(target))
          end
          return
        end

        local parent_dir = vim.fn.fnamemodify(typed, ":h")
        if vim.fn.isdirectory(parent_dir) == 1 and oil_ok then
          record_visit(parent_dir)
          oil.open(parent_dir)
        else
          if parent_dir ~= "" and vim.fn.isdirectory(parent_dir) == 0 then
            vim.fn.mkdir(parent_dir, "p")
          end
          record_visit(typed)
          vim.cmd.edit(vim.fn.fnameescape(typed))
        end
      end)

      return true
    end,
  })
end

return M
