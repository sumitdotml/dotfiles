-- Markdown view drawn from treesitter, without changing the buffer. outside tables only
-- highlights and one-character conceals are used, so wrapping and j/k match the file.
-- <leader>mr toggles raw text; :MarkdownTableAlign pads the table under the cursor
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace("markdown-view")
local FILETYPES = { markdown = true, mdx = true }
local BULLETS = { "•", "◦", "▪" }
local rows_by_win = {}
local width_of = vim.fn.strdisplaywidth
local query

local function get_query()
	query = query
		or vim.treesitter.query.parse(
			"markdown",
			[[
			(atx_heading) @heading
			[(list_marker_minus) (list_marker_plus) (list_marker_star)] @bullet
			(task_list_marker_unchecked) @todo
			(task_list_marker_checked) @done
			(fenced_code_block) @code
			(thematic_break) @rule
			(block_quote) @quote
			(pipe_table) @table
			]]
		)
	return query
end

local PALETTES = {
	dark = {
		ink = 0xf4f4f5, text = 0xd4d4d8, muted = 0xa1a1aa, faint = 0x71717a, line = 0x52525b,
		accent = 0x7dd3c0, code = 0xf0b37e, bg = 0x1e1e2e,
		h3 = 0xc3a6e0, h4 = 0xd9b98c, h5 = 0x9fb7e8,
	},
	light = {
		ink = 0x18181b, text = 0x3f3f46, muted = 0x52525b, faint = 0x71717a, line = 0xa1a1aa,
		accent = 0x0f766e, code = 0xb45309, bg = 0xffffff,
		h3 = 0x7c4dab, h4 = 0x8a6a2f, h5 = 0x3b5ba9,
	},
}

local function blend(a, b, t)
	local function channel(shift)
		local x, y = math.floor(a / shift) % 256, math.floor(b / shift) % 256
		return math.floor(x + (y - x) * t + 0.5) * shift
	end
	return channel(0x10000) + channel(0x100) + channel(1)
end

local function set_highlights()
	local dark = vim.o.background ~= "light"
	local p = dark and PALETTES.dark or PALETTES.light
	local bg = api.nvim_get_hl(0, { name = "Normal", link = false }).bg or p.bg
	local hl = function(name, spec) api.nvim_set_hl(0, name, spec) end

	hl("MdH1", { fg = p.ink, bold = true })
	hl("MdH1Mark", { fg = p.accent, bold = true })
	hl("MdH1Band", { bg = blend(bg, p.ink, 0.07) })
	hl("MdTableLabel", { fg = p.muted })
	hl("MdTableActive", { bg = blend(bg, p.accent, 0.14) })
	hl("MdTableColumn", { fg = p.accent, bold = true, underline = true })
	hl("MdTableCell", { fg = api.nvim_get_hl(0, { name = "Normal", link = false }).fg })
	hl("MdH2", { fg = p.accent, bold = true })
	hl("MdH3", { fg = p.h3, bold = true })
	hl("MdH4", { fg = p.h4, bold = true })
	hl("MdH5", { fg = p.h5, bold = true })
	hl("MdH6", { fg = p.muted, italic = true })
	hl("MdHeadingMark", { fg = p.line })
	hl("MdCodeBlock", { bg = dark and blend(bg, 0x000000, 0.25) or blend(bg, 0x000000, 0.04) })
	hl("MdBullet", { fg = p.accent })
	hl("MdTodo", { fg = p.accent })
	hl("MdDoneMark", { fg = p.faint })
	hl("MdDone", { fg = p.faint, strikethrough = true })
	hl("MdRule", { fg = p.line })
	hl("MdQuote", { fg = p.accent })
	hl("MdTableBorder", { fg = p.line })
	hl("MdTableHead", { fg = p.ink, bold = true })

	-- scoping to Markdown so other filetypes keep the colorscheme's colors
	for level = 1, 6 do
		hl("@markup.heading." .. level .. ".markdown", { link = "MdH" .. level })
	end
	hl("@markup.heading.markdown", { link = "MdTableHead" })
	hl("@markup.list.markdown", { fg = p.accent })
	hl("@markup.quote.markdown", { fg = p.text, italic = true })
	hl("@label.markdown", { fg = p.faint, italic = true })
	hl("@markup.link.url.markdown", { fg = p.faint })
	for _, lang in ipairs({ "markdown_inline", "markdown_cell" }) do
		hl("@markup.link.url." .. lang, { fg = p.faint })
		hl("@markup.link.label." .. lang, { fg = p.accent, underline = true })
		hl("@markup.raw." .. lang, { fg = p.code, bg = blend(bg, p.ink, 0.08) })
		hl("@markup.strong." .. lang, { fg = p.ink, bold = true })
	end
	hl("@punctuation.delimiter.markdown_cell", { fg = p.faint })
	hl("@markup.link.markdown_cell", { fg = p.faint })
end

local function enabled(buf)
	return FILETYPES[vim.bo[buf].filetype] and vim.b[buf].markdown_view ~= false
end

local function line(buf, row)
	return api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
end

-- using hl_eol, since line_hl_group is ignored on ephemeral marks
local function band(row, group)
	return { end_row = row + 1, end_col = 0, hl_group = group, hl_eol = true, priority = 50 }
end

-- treating a node that ends at column 0 as ending on the row before
local function last_row(node)
	local er, ec = select(3, node:range())
	return ec == 0 and er - 1 or er
end

local function list_depth(node)
	local depth, parent = 0, node:parent()
	while parent do
		if parent:type() == "list" then depth = depth + 1 end
		parent = parent:parent()
	end
	return depth
end

local function build(win, buf, top, bot)
	local parser = vim.treesitter.get_parser(buf, "markdown", { error = false })
	if not parser then return nil end
	local trees = parser:parse({ top, bot + 1 })
	if not trees or not trees[1] then return nil end

	local rows = {}
	local function add(row, col, opts)
		if row < top or row > bot then return end
		rows[row] = rows[row] or {}
		table.insert(rows[row], { col, opts })
	end
	local cursor = api.nvim_win_get_cursor(win)[1] - 1

	for id, node in get_query():iter_captures(trees[1]:root(), buf, top, bot + 1) do
		local kind = query.captures[id]
		local sr, sc, er, ec = node:range()

		if kind == "heading" then
			local marker = node:child(0)
			local level = tonumber(marker and marker:type():match("^atx_h(%d)_marker$"))
			if level then
				local _, _, _, mec = marker:range()
				local text = line(buf, sr)
				local stop = text:sub(mec + 1, mec + 1) == " " and mec + 1 or mec
				add(sr, sc, { end_col = mec, hl_group = "MdHeadingMark", priority = 150 })
				add(sr, stop, { end_col = #text, hl_group = "MdH" .. level, priority = 150 })
				if level == 1 then
					add(sr, sc, { end_col = mec, hl_group = "MdH1Mark", priority = 160 })
					add(sr, 0, band(sr, "MdH1Band"))
				end
			end
		elseif kind == "bullet" then
			local next_node = node:next_named_sibling()
			if next_node and next_node:type():match("^task_list_marker") then
				add(sr, sc, { end_row = er, end_col = ec, conceal = "" })
			else
				local depth = math.max(list_depth(node), 1)
				add(sr, sc, { end_col = sc + 1, conceal = BULLETS[(depth - 1) % #BULLETS + 1], hl_group = "MdBullet" })
			end
		elseif kind == "todo" then
			add(sr, sc, { end_col = ec, conceal = "☐", hl_group = "MdTodo" })
		elseif kind == "done" then
			add(sr, sc, { end_col = ec, conceal = "☑", hl_group = "MdDoneMark" })
			add(sr, ec, { end_col = #line(buf, sr), hl_group = "MdDone", priority = 150 })
		elseif kind == "code" then
			for row = sr, last_row(node) do
				add(row, 0, band(row, "MdCodeBlock"))
			end
			for child in node:iter_children() do
				if child:type() == "fenced_code_block_delimiter" then
					local dr, dc, _, dec = child:range()
					add(dr, dc, { end_col = dec, conceal = " " })
				end
			end
		elseif kind == "rule" then
			if sr ~= cursor then
				local info = vim.fn.getwininfo(win)[1]
				local width = math.max(info.width - info.textoff - sc, 3)
				add(sr, sc, { virt_text = { { string.rep("─", width), "MdRule" } }, virt_text_pos = "overlay" })
			end
		elseif kind == "quote" then
			for row = sr, last_row(node) do
				local text = line(buf, row)
				local prefix = text:match("^[%s>]*") or ""
				for col = 1, #prefix do
					if prefix:sub(col, col) == ">" then
						add(row, col - 1, { end_col = col, conceal = "▎", hl_group = "MdQuote" })
						-- skipping the cursor line, where the raw ">" shows
						if row ~= cursor then
							local wcol = vim.fn.strdisplaywidth(prefix:sub(1, col - 1))
							add(row, 0, {
								virt_text = { { "▎", "MdQuote" } },
								virt_text_win_col = wcol,
								virt_text_repeat_linebreak = true,
							})
						end
					end
				end
			end
		elseif kind == "table" then
			for row_node in node:iter_children() do
				local rtype, rr = row_node:type(), row_node:range()
				if rtype == "pipe_table_delimiter_row" then
					local text = line(buf, rr)
					local first, last = text:find("|"), nil
					for col = #text, 1, -1 do
						if text:sub(col, col) == "|" then last = col break end
					end
					for col = 1, #text do
						local char = text:sub(col, col)
						local swap = (char == "-" or char == ":") and "─"
							or char == "|" and (col == first and "├" or col == last and "┤" or "┼")
						if swap then add(rr, col - 1, { end_col = col, conceal = swap, hl_group = "MdTableBorder" }) end
					end
				elseif rtype == "pipe_table_header" or rtype == "pipe_table_row" then
					for cell in row_node:iter_children() do
						local cr, cc, _, cec = cell:range()
						if cell:type() == "|" then
							add(cr, cc, { end_col = cec, conceal = "│", hl_group = "MdTableBorder" })
						elseif rtype == "pipe_table_header" and cell:type() == "pipe_table_cell" then
							add(cr, cc, { end_col = cec, hl_group = "MdTableHead", priority = 150 })
						end
					end
				end
			end
		end
	end
	return rows
end

local function cell_text(buf, node)
	return vim.trim(vim.treesitter.get_node_text(node, buf))
end

-- parsing first, since the tree can lag behind recent edits
local function table_at_cursor()
	local buf = api.nvim_get_current_buf()
	local parser = vim.treesitter.get_parser(buf, "markdown", { error = false })
	if not parser then return nil end
	parser:parse(true)
	local node = vim.treesitter.get_node({ lang = "markdown", ignore_injections = true })
	while node and node:type() ~= "pipe_table" do
		node = node:parent()
	end
	if not node then
		vim.notify("Markdown view: the cursor is not in a table", vim.log.levels.WARN)
		return nil
	end
	return buf, node
end

local function read_table(buf, node)
	local rows, aligns, ncols = {}, {}, 0
	for row_node in node:iter_children() do
		local rtype = row_node:type()
		if rtype:match("^pipe_table") then
			local cells = {}
			for cell in row_node:iter_children() do
				local ctype = cell:type()
				if ctype == "pipe_table_cell" then
					table.insert(cells, cell_text(buf, cell))
				elseif ctype == "pipe_table_delimiter_cell" then
					local text = cell_text(buf, cell)
					local left, right = text:sub(1, 1) == ":", text:sub(-1) == ":"
					table.insert(aligns, left and right and "center" or right and "right" or left and "left" or "none")
					table.insert(cells, false)
				end
			end
			table.insert(rows, { delimiter = rtype == "pipe_table_delimiter_row", cells = cells })
			ncols = math.max(ncols, #cells)
		end
	end
	return rows, aligns, ncols
end

local function pad(text, width, align)
	local gap = math.max(width - width_of(text), 0)
	if align == "right" then return string.rep(" ", gap) .. text end
	if align == "center" then
		return string.rep(" ", math.floor(gap / 2)) .. text .. string.rep(" ", math.ceil(gap / 2))
	end
	return text .. string.rep(" ", gap)
end

function M.align_table()
	local buf, node = table_at_cursor()
	if not buf then return end
	local sr = node:range()
	local indent = line(buf, sr):match("^%s*")
	local rows, aligns, ncols = read_table(buf, node)
	local widths = {}
	for i = 1, ncols do
		widths[i] = 3
		for _, row in ipairs(rows) do
			local text = row.cells[i]
			if text then widths[i] = math.max(widths[i], width_of(text)) end
		end
	end

	local out = {}
	for _, row in ipairs(rows) do
		local parts = {}
		for i, width in ipairs(widths) do
			local align = aligns[i] or "none"
			if row.delimiter then
				-- leaving no spaces around the dashes, so the drawn border joins the pipes
				local colons = (align == "left" or align == "right") and 1 or align == "center" and 2 or 0
				local dash = string.rep("-", width + 2 - colons)
				parts[i] = ((align == "left" or align == "center") and ":" or "")
					.. dash
					.. ((align == "right" or align == "center") and ":" or "")
			else
				parts[i] = pad(row.cells[i] or "", width, align)
			end
		end
		if row.delimiter then
			table.insert(out, indent .. "|" .. table.concat(parts, "|") .. "|")
		else
			table.insert(out, indent .. "| " .. table.concat(parts, " | ") .. " |")
		end
	end
	api.nvim_buf_set_lines(buf, sr, sr + #out, false, out)
end

-- dropping markup that only costs width in a narrow cell
local function plain(text)
	text = text:gsub("!?%[([^%]]*)%]%b()", "%1")
	text = text:gsub("`([^`]*)`", "%1")
	text = text:gsub("%*%*(.-)%*%*", "%1")
	return (text:gsub("\\|", "|"))
end

local function wrap(text, width)
	local lines, current = {}, ""
	for word in text:gmatch("%S+") do
		while width_of(word) > width do
			if current ~= "" then
				table.insert(lines, current)
				current = ""
			end
			local nchars = vim.fn.strchars(word)
			local take = nchars
			while take > 1 and width_of(vim.fn.strcharpart(word, 0, take)) > width do
				take = take - 1
			end
			table.insert(lines, vim.fn.strcharpart(word, 0, take))
			word = vim.fn.strcharpart(word, take)
		end
		if word ~= "" then
			if current == "" then
				current = word
			elseif width_of(current) + 1 + width_of(word) <= width then
				current = current .. " " .. word
			else
				table.insert(lines, current)
				current = word
			end
		end
	end
	if current ~= "" or #lines == 0 then table.insert(lines, current) end
	return lines
end

-- keeping each column at least as wide as its longest word (up to 20 cells) and sharing the
-- rest among the wide ones; the result can exceed budget, and box() then switches to cards
local function fit_widths(natural, minimum, budget)
	local function width_at(i, level) return math.min(natural[i], math.max(minimum[i], level)) end
	local function total(level)
		local sum = 0
		for i = 1, #natural do sum = sum + width_at(i, level) end
		return sum
	end
	local low, high = 0, 0
	for i = 1, #natural do high = math.max(high, natural[i]) end
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if total(mid) <= budget then low = mid else high = mid - 1 end
	end
	local widths = {}
	for i = 1, #natural do widths[i] = width_at(i, low) end
	return widths
end

local function mark_active(lines, from, to)
	for n = from, to or #lines do
		for _, chunk in ipairs(lines[n]) do chunk[2] = { chunk[2], "MdTableActive" } end
	end
end

-- stacking each row as a card when the table is too wide for whole words
local function cards(rows, ncols, budget, active, column)
	local header = rows[1] and rows[1].cells or {}
	local labels, label_width = {}, 0
	for i = 2, ncols do
		labels[i] = plain(header[i] or "")
		label_width = math.max(label_width, math.min(width_of(labels[i]), 18))
	end
	local value_width = math.max(budget - label_width - 3, 10)
	local lines, ranges = {}, {}
	local function rule(title, current)
		local head = title ~= "" and "── " .. title .. " " or "──"
		local fill = math.max(budget - width_of(head) - 1, 2)
		table.insert(lines, {
			{ "── ", "MdTableBorder" },
			{ title, current and "MdTableColumn" or "MdTableHead" },
			{ " " .. string.rep("─", fill - (title ~= "" and 0 or 1)), "MdTableBorder" },
		})
	end
	for r, row in ipairs(rows) do
		if r > 1 and not row.delimiter then
			local first = #lines + 1
			rule(plain(row.cells[1] or ""), r == active and column == 1)
			for i = 2, ncols do
				local value = wrap(plain(row.cells[i] or ""), value_width)
				for k, piece in ipairs(value) do
					local label = k == 1 and wrap(labels[i], label_width)[1] or ""
					local text = "  " .. pad(label, label_width, "none") .. " "
					local current = r == active and i == column and k == 1
					table.insert(lines, {
						{ current and "  " or text, "MdTableLabel" },
						{ current and label or "", "MdTableColumn" },
						{ current and text:sub(3 + #label) or "", "MdTableLabel" },
						{ piece, "MdTableCell" },
						-- padding so the active row's highlight forms an even bar
						{ string.rep(" ", math.max(budget - 1 - width_of(text) - width_of(piece), 0)), "MdTableCell" },
					})
				end
			end
			ranges[r] = { first, #lines }
			if r == active then mark_active(lines, first + 1) end
		end
	end
	table.insert(lines, { { string.rep("─", math.max(budget - 1, 3)), "MdTableBorder" } })
	return lines, { cards = true, ranges = ranges }
end

local function box(rows, aligns, ncols, budget, active, column)
	local natural, minimum = {}, {}
	for i = 1, ncols do
		natural[i], minimum[i] = 1, 1
		for _, row in ipairs(rows) do
			local text = row.cells[i] and plain(row.cells[i])
			if text then
				natural[i] = math.max(natural[i], width_of(text))
				for word in text:gmatch("%S+") do
					minimum[i] = math.max(minimum[i], math.min(width_of(word), 20))
				end
			end
		end
	end
	-- counting " │ " between columns and "│ " ... " │" at the edges
	local room = budget - (3 * ncols + 1)
	local widths = fit_widths(natural, minimum, room)
	local used = 0
	for i = 1, ncols do used = used + widths[i] end
	if used > room then return cards(rows, ncols, budget, active, column) end

	local lines, ranges = {}, {}
	local function rule(left, mid, right)
		local parts = {}
		for i = 1, ncols do parts[i] = string.rep("─", widths[i] + 2) end
		table.insert(lines, { { left .. table.concat(parts, mid) .. right, "MdTableBorder" } })
	end
	local body, body_wraps, delimiter = {}, false, nil
	for r, row in ipairs(rows) do
		if row.delimiter then
			delimiter = r
		else
			local cells, height = {}, 1
			for i = 1, ncols do
				cells[i] = wrap(plain(row.cells[i] or ""), widths[i])
				height = math.max(height, #cells[i])
			end
			if r > 1 and height > 1 then body_wraps = true end
			table.insert(body, { header = r == 1, cells = cells, height = height, index = r })
		end
	end

	rule("┌", "┬", "┐")
	for n, row in ipairs(body) do
		local first = #lines + 1
		for k = 1, row.height do
			local chunks = { { "│ ", "MdTableBorder" } }
			for i = 1, ncols do
				local align = row.header and "none" or aligns[i] or "none"
				local text = pad(row.cells[i][k] or "", widths[i], align)
				if row.header and active and i == column then
					local word = row.cells[i][k] or ""
					table.insert(chunks, { word, "MdTableColumn" })
					table.insert(chunks, { text:sub(#word + 1), "MdTableHead" })
				else
					table.insert(chunks, { text, row.header and "MdTableHead" or "MdTableCell" })
				end
				table.insert(chunks, { i < ncols and " │ " or " │", "MdTableBorder" })
			end
			table.insert(lines, chunks)
		end
		ranges[row.index] = { first, #lines }
		if row.index == active then mark_active(lines, first, #lines) end
		if row.header or (n < #body and body_wraps) then
			rule("├", "┼", "┤")
			if row.header and delimiter then ranges[delimiter] = { #lines, #lines } end
		end
	end
	rule("└", "┴", "┘")
	return lines, { cards = false, ranges = ranges }
end

local function cell_at(text, col)
	local count, i, leading = 0, 1, text:match("^%s*|") ~= nil
	while i <= math.min(col, #text) do
		local char = text:sub(i, i)
		if char == "\\" then
			i = i + 1
		elseif char == "|" then
			count = count + 1
		end
		i = i + 1
	end
	return leading and math.max(count, 1) or count + 1
end

local tns = api.nvim_create_namespace("markdown-view-tables")
local table_query
local active_table = {}

local function cursor_key(buf, row, col)
	for _, range in ipairs(vim.b[buf].markdown_view_tables or {}) do
		if row >= range[1] and row <= range[2] then
			return range[1] .. ":" .. row .. ":" .. cell_at(line(buf, row), col + 1)
		end
	end
	return false
end

local function slice(list, from, to)
	local out = {}
	for n = from, to do table.insert(out, list[n]) end
	return out
end

-- hanging each box off the next visible line, since lines hidden with conceal_lines cannot
-- carry virt_lines. the cursor line is never hidden, so it shows raw in place of its row, or
-- above the box with vim.g.markdown_table_edit = "above"
function M.render_tables(buf)
	if not api.nvim_buf_is_valid(buf) then return end
	api.nvim_buf_clear_namespace(buf, tns, 0, -1)
	vim.b[buf].markdown_view_tables = {}
	active_table[buf] = false
	if not enabled(buf) then return end
	local win = api.nvim_get_current_buf() == buf and api.nvim_get_current_win() or vim.fn.bufwinid(buf)
	if win == -1 then return end
	local parser = vim.treesitter.get_parser(buf, "markdown", { error = false })
	if not parser then return end
	local trees = parser:parse(true)
	if not trees or not trees[1] then return end
	table_query = table_query or vim.treesitter.query.parse("markdown", "(pipe_table) @table")

	local pos = api.nvim_win_get_cursor(win)
	local cursor, ccol = pos[1] - 1, pos[2]
	local info = vim.fn.getwininfo(win)[1]
	local count = api.nvim_buf_line_count(buf)
	local inline = (vim.g.markdown_table_edit or "inline") == "inline"
	local ranges = {}
	for _, node in table_query:iter_captures(trees[1]:root(), buf, 0, -1) do
		local sr, last = node:range(), last_row(node)
		table.insert(ranges, { sr, last })
		local editing = cursor >= sr and cursor <= last
		local active, column = nil, nil
		if editing then
			active = cursor - sr + 1
			column = cell_at(line(buf, cursor), ccol + 1)
			active_table[buf] = sr .. ":" .. cursor .. ":" .. column
		end
		local indent = line(buf, sr):match("^%s*")
		local rows, aligns, ncols = read_table(buf, node)
		if ncols > 0 then
			local lines, meta = box(rows, aligns, ncols, info.width - info.textoff - #indent - 1, active, column)
			if #indent > 0 then
				for _, chunks in ipairs(lines) do table.insert(chunks, 1, { indent, "Normal" }) end
			end
			for row = sr, last do
				if row ~= cursor then api.nvim_buf_set_extmark(buf, tns, row, 0, { conceal_lines = "" }) end
			end

			if editing and inline then
				local range = meta.ranges[active]
				local before, after
				if not range then
					before, after = {}, lines
				elseif meta.cards then
					before, after = slice(lines, 1, range[1] - 1), slice(lines, range[1], #lines)
				else
					before, after = slice(lines, 1, range[1] - 1), slice(lines, range[2] + 1, #lines)
				end
				if #before > 0 then
					api.nvim_buf_set_extmark(buf, tns, cursor, 0, { virt_lines = before, virt_lines_above = true })
				end
				if #after > 0 then api.nvim_buf_set_extmark(buf, tns, cursor, 0, { virt_lines = after }) end
				api.nvim_buf_set_extmark(buf, tns, cursor, 0, {
					end_row = cursor + 1, end_col = 0, hl_group = "MdTableActive", hl_eol = true, priority = 40,
				})
			else
				local anchor, above = nil, false
				if last + 1 < count then
					anchor, above = last + 1, true
				elseif sr > 0 then
					anchor = sr - 1
				end
				if anchor then
					api.nvim_buf_set_extmark(buf, tns, anchor, 0, { virt_lines = lines, virt_lines_above = above })
				end
			end
		end
	end
	vim.b[buf].markdown_view_tables = ranges
end

function M.toggle()
	local buf = api.nvim_get_current_buf()
	vim.b[buf].markdown_view = vim.b[buf].markdown_view == false
	vim.wo.conceallevel = vim.b[buf].markdown_view and 2 or 0
	M.render_tables(buf)
	api.nvim__redraw({ buf = buf, valid = false })
end

-- registering the markdown_inline parser again as markdown_cell, so table cells get
-- highlights that hide nothing and keep their width
local function register_cell_language()
	local path = api.nvim_get_runtime_file("parser/markdown_inline.so", false)[1]
	if path then
		vim.treesitter.language.add("markdown_cell", { path = path, symbol_name = "markdown_inline" })
	end
end

function M.setup()
	register_cell_language()
	set_highlights()
	local group = api.nvim_create_augroup("MarkdownView", { clear = true })
	api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
	api.nvim_create_autocmd("FileType", {
		group = group,
		pattern = vim.tbl_keys(FILETYPES),
		callback = function(ev)
			vim.opt_local.conceallevel = vim.b[ev.buf].markdown_view == false and 0 or 2
			vim.opt_local.concealcursor = ""
			vim.opt_local.linebreak = true
			-- indenting wrapped list and quote lines under their text
			vim.opt_local.breakindent = true
			vim.opt_local.breakindentopt = "list:-1"
			vim.opt_local.formatlistpat = [[^\s*\%([-*+]\|\d\+[.)]\|>\)\s*]]
			local has_ibl, ibl = pcall(require, "ibl")
			if has_ibl then ibl.setup_buffer(ev.buf, { enabled = false }) end
			vim.keymap.set("n", "<leader>mr", M.toggle, { buffer = ev.buf, desc = "Toggle Markdown view / raw text" })
			api.nvim_buf_create_user_command(ev.buf, "MarkdownTableAlign", M.align_table, {
				desc = "Pad the cells of the Markdown table under the cursor",
			})

			local buf = ev.buf
			local function render() vim.schedule(function() M.render_tables(buf) end) end
			api.nvim_create_autocmd({ "BufWinEnter", "TextChanged", "InsertLeave" }, { group = group, buffer = buf, callback = render })
			api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
				group = group,
				buffer = buf,
				callback = function()
					local pos = api.nvim_win_get_cursor(0)
					if cursor_key(buf, pos[1] - 1, pos[2]) ~= active_table[buf] then M.render_tables(buf) end
				end,
			})
			api.nvim_create_autocmd("TextChangedI", {
				group = group,
				buffer = buf,
				callback = function()
					if active_table[buf] then render() end
				end,
			})
			render()
		end,
	})
	api.nvim_create_autocmd({ "WinResized", "VimResized" }, {
		group = group,
		callback = function()
			for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
				local buf = api.nvim_win_get_buf(win)
				if FILETYPES[vim.bo[buf].filetype] then M.render_tables(buf) end
			end
		end,
	})

	api.nvim_set_decoration_provider(ns, {
		on_win = function(_, win, buf, top, bot)
			rows_by_win[win] = nil
			if not enabled(buf) then return false end
			-- containing drawing errors, which would otherwise repeat on every redraw
			local ok, rows = pcall(build, win, buf, top, bot)
			if not ok or not rows then return false end
			rows_by_win[win] = rows
		end,
		on_line = function(_, win, buf, row)
			local marks = rows_by_win[win] and rows_by_win[win][row]
			if not marks then return end
			for _, mark in ipairs(marks) do
				local opts = vim.tbl_extend("force", mark[2], { ephemeral = true })
				pcall(api.nvim_buf_set_extmark, buf, ns, row, mark[1], opts)
			end
		end,
	})
end

return M
