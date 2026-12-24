return {
  "nvim-lualine/lualine.nvim",
  dependencies = {
    -- preferring ts_ls, since navic warns when astro attaches to the same MDX file
    { "SmiteshP/nvim-navic", opts = { lsp = { auto_attach = true, preference = { "ts_ls" } } } },
  },
  config = function()
    local function is_file()
      return vim.bo.buftype == "" and vim.fn.expand("%") ~= ""
    end
    local escape = require("lualine.utils.utils").stl_escape
    local progress = require("lualine.components.progress")

    -- keeping only functions and classes, since lua_ls also reports every table key
    local scope_kinds = { Class = true, Struct = true, Constructor = true, Method = true, Function = true }
    local function scope()
      local names = {}
      for _, symbol in ipairs(require("nvim-navic").get_data() or {}) do
        if scope_kinds[symbol.type] then table.insert(names, symbol.name) end
      end
      return escape(table.concat(names, " › "))
    end

    local colors = require("catppuccin.palettes").get_palette("mocha")
    local blend = require("catppuccin.utils.colors").blend
    local theme = {}
    for mode, color in pairs({
      normal = colors.blue,
      insert = colors.green,
      visual = colors.mauve,
      replace = colors.red,
      command = colors.peach,
      terminal = colors.green,
      inactive = colors.overlay0,
    }) do
      theme[mode] = {
        a = { fg = colors.base, bg = color, gui = "bold" },
        b = { fg = colors.text, bg = colors.mantle },
        c = { fg = colors.overlay2, bg = colors.mantle },
      }
    end
    theme.inactive.c.bg = colors.base
    local function mode_color()
      return theme[require("lualine.highlight").get_mode_suffix():sub(2)].a.bg
    end

    -- leaving a space after each glyph, since they are two cells wide
    local pixels = { left = " ", right = " " }

    local function file_bar(active)
      local bg = active and colors.surface0 or colors.base
      return {
        lualine_c = {
          {
            "filetype",
            icon_only = true,
            cond = is_file,
            color = { bg = bg },
            separator = "",
            padding = { left = 1, right = 0 },
          },
          {
            "filename",
            cond = is_file,
            color = active and { fg = colors.text, bg = bg, gui = "bold" } or { fg = colors.overlay0, bg = bg },
            separator = "",
            padding = { left = 0, right = 1 },
            symbols = { modified = "●", readonly = "", newfile = "" },
          },
          {
            scope,
            icon = "› 󰊕",
            cond = function() return active and is_file() end,
            color = { fg = colors.blue, bg = bg },
            padding = { left = 0, right = 1 },
          },
          {
            function() return pixels.left .. "%#Normal#" end,
            cond = is_file,
            color = { fg = bg, bg = colors.base },
            padding = 0,
          },
        },
      }
    end

    local function commits(key, arrow, color)
      return {
        function() return (vim.b[key] or "0") ~= "0" and arrow .. vim.b[key] or "" end,
        color = { fg = color, bg = colors.surface0 },
        separator = { right = pixels.left },
        padding = { left = 0, right = 1 },
      }
    end

    -- filling the unused digits with faint zeros, so nothing shifts as the numbers grow
    local function position(self)
      self.faint = self.faint or self:create_hl(function()
        return { fg = blend(colors.base, mode_color(), 0.15) }
      end, "faint")
      local function pad(text, width)
        return self:format_hl(self.faint) .. ("0"):rep(width - #text) .. self:get_default_hl() .. text
      end
      local percent = vim.trim(progress()):gsub("%%", "")
      local line, column = tostring(vim.fn.line(".")), tostring(vim.fn.charcol("."))
      return (tonumber(percent) and pad(percent, 2) .. "%%" or percent)
        .. " " .. pad(line, #tostring(vim.fn.line("$"))) .. ":" .. pad(column, 2)
    end

    require("lualine").setup({
      options = {
        icons_enabled = true,
        theme = theme,
        component_separators = { left = "", right = "" },
        section_separators = pixels,
        disabled_filetypes = {
          statusline = {},
          winbar = {},
        },
        ignore_focus = {},
        always_divide_middle = true,
        globalstatus = true,
        refresh = {
          statusline = 100,
          tabline = 100,
          winbar = 100,
        },
      },
      sections = {
        lualine_a = {
          {
            "mode",
            fmt = function(mode)
              local register = vim.fn.reg_recording()
              return register == "" and mode or " REC @" .. register
            end,
            color = function()
              return { bg = vim.fn.reg_recording() ~= "" and colors.red or nil, gui = "bold" }
            end,
            -- repeating the edge, since lualine drops the default one while the block is red
            separator = { right = pixels.left },
          },
        },
        lualine_b = {
          {
            "branch",
            color = function() return { fg = mode_color(), bg = colors.surface0 } end,
            separator = { right = pixels.left },
          },
          commits("ahead", "↑", colors.green),
          commits("behind", "↓", colors.peach),
          "diff",
          "diagnostics",
        },
        lualine_c = {
          function()
            if vim.fn.expand("%") == "" then return "" end
            return escape(vim.fn.fnamemodify(vim.fn.expand("%:p:h"), ":~:."))
          end,
        },
        lualine_x = {
          function()
            local ok, pomo = pcall(require, "pomo")
            if not ok then return "" end
            local timer = pomo.get_first_to_finish()
            if timer == nil then return "" end
            local icon = (timer.name == "Work") and "󰔛" or "󰒲"
            return icon .. " " .. tostring(timer)
          end,
          {
            "selectioncount",
            fmt = function(count) return count ~= "" and count .. " selected" or "" end,
          },
          "searchcount",
          {
            function()
              local venv = vim.env.VIRTUAL_ENV or ""
              return vim.fn.fnamemodify(venv, vim.endswith(venv, "/.venv") and ":h:t" or ":t")
            end,
            icon = "",
            color = { fg = colors.yellow },
          },
          {
            "lsp_status",
            icon = "",
            ignore_lsp = { "null-ls", "ruff" },
            symbols = { done = "" },
          },
        },
        lualine_y = {
          { "os.date('%a %b %d %H:%M')", color = { bg = colors.surface0 }, separator = { left = pixels.right } },
        },
        lualine_z = { position },
      },
      inactive_sections = {
        lualine_a = {},
        lualine_b = {},
        lualine_c = {},
        lualine_x = { "location" },
        lualine_y = {},
        lualine_z = {},
      },
      tabline = {},
      winbar = file_bar(true),
      inactive_winbar = file_bar(false),
      extensions = { "neo-tree", "quickfix", "fugitive", "lazy", "mason" },
    })

    vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained" }, {
      group = vim.api.nvim_create_augroup("commit-counts", { clear = true }),
      callback = function(args)
        if not is_file() then return end
        local cmd = { "git", "-C", vim.fn.expand("%:p:h"), "rev-list", "--left-right", "--count", "HEAD...@{upstream}" }
        vim.system(cmd, { text = true }, vim.schedule_wrap(function(result)
          if not vim.api.nvim_buf_is_valid(args.buf) then return end
          vim.b[args.buf].ahead, vim.b[args.buf].behind = result.stdout:match("(%d+)%s+(%d+)")
        end))
      end,
    })

    vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, {
      group = vim.api.nvim_create_augroup("recording-light", { clear = true }),
      -- waiting a tick, since the register is still set while RecordingLeave runs
      callback = vim.schedule_wrap(function() require("lualine").refresh() end),
    })

    -- drawing the winbar with the first frame, so the text doesn't drop a line
    vim.api.nvim_create_autocmd("BufWinEnter", {
      group = vim.api.nvim_create_augroup("file-bar", { clear = true }),
      callback = function()
        require("lualine").refresh({ place = { "winbar" }, force = true })
      end,
    })
  end,
}
