-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- Per-theme highlight tweaks for Omarchy themes (theme.lua is a symlink that gets replaced on theme switch)
local theme_overrides = {
  ["rose-pine-dark"] = {
    -- Rose Pine "pine" is too dark for strings; lighten it everywhere it's used as fg
    recolor = { [0x31748f] = 0x56a3c0 },
  },
}

local function apply_theme_overrides()
  local f = io.open(vim.fn.expand("~/.local/state/omarchy/current/theme.name"))
  if not f then
    return
  end
  local name = vim.trim(f:read("*a"))
  f:close()

  local o = theme_overrides[name]
  if not o or not o.recolor then
    return
  end
  for group, hl in pairs(vim.api.nvim_get_hl(0, {})) do
    local new_fg = hl.fg and o.recolor[hl.fg]
    if new_fg and not hl.link then
      hl.fg = new_fg
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("omarchy_theme_overrides", { clear = true }),
  callback = function()
    vim.schedule(apply_theme_overrides)
  end,
})
apply_theme_overrides()

-- When the last real buffer is closed, turn the leftover empty [No Name] buffer
-- into the Snacks dashboard. The dashboard reuses that buffer (unlisted, bufhidden=wipe),
-- so it leaves no tab behind and disappears once a file is opened.
vim.api.nvim_create_autocmd("BufDelete", {
  group = vim.api.nvim_create_augroup("dashboard_on_last_buffer", { clear = true }),
  callback = function()
    vim.schedule(function()
      if vim.v.exiting ~= vim.NIL then
        return
      end
      local listed = vim.tbl_filter(function(b)
        return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted
      end, vim.api.nvim_list_bufs())
      if #listed ~= 1 then
        return
      end
      local buf = listed[1]
      local is_blank = vim.api.nvim_buf_get_name(buf) == ""
        and vim.bo[buf].buftype == ""
        and not vim.bo[buf].modified
        and vim.api.nvim_buf_line_count(buf) == 1
        and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
      local win = vim.fn.bufwinid(buf)
      if is_blank and win ~= -1 then
        Snacks.dashboard({ buf = buf, win = win })
      end
    end)
  end,
})

-- A new .js file is detected as plain javascript (it's empty). Once JSX has been written
-- and saved, re-run detection (see the js rule in config/lazy.lua) so it becomes javascriptreact.
vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("js_jsx_redetect", { clear = true }),
  pattern = "*.js",
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "javascript" then
      return
    end
    local ft = vim.filetype.match({ buf = ev.buf, filename = ev.match })
    if ft == "javascriptreact" then
      vim.bo[ev.buf].filetype = ft
    end
  end,
})
