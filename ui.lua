-- ui.lua
local ui = {
	font = nil,
	pad = 2, gap = -4,
	theme = {
		bg     = {0.07, 0.08, 0.13, 0.95},
		border = {0.30, 0.34, 0.45, 1},
		text   = {0.90, 0.93, 1.00, 1},
		accent = {1.00, 0.75, 0.24, 1},
		widget = {0.18, 0.21, 0.30, 1},
		hover  = {0.28, 0.33, 0.46, 1},
		active = {0.42, 0.52, 0.82, 1},
		good   = {0.35, 0.78, 1.00, 1},
	},
}

local st = { mx=0, my=0, down=false, pressed=false, released=false,
             hot=nil, active=nil, id=0, cx=0, cy=0, w=0, captured=false,
             horizontal=false, maxh=0, nw=nil }
local sizes, panel, prev_font = {}, nil, nil

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

local function box(x, y, w, h, fill, border)
	love.graphics.setColor(border)
	love.graphics.rectangle("fill", x, y, w, h)
	love.graphics.setColor(fill)
	love.graphics.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
end

local function text(s, x, y, c)
	love.graphics.setColor(c)
	love.graphics.print(s, math.floor(x), math.floor(y))
end

local function row_h() return ui.font:getHeight() + ui.pad * 2 end
local function text_y(y, h) return y + math.floor((h - ui.font:getHeight()) / 2) end
local function text_w(s) return ui.font:getWidth(s) + ui.pad * 2 end

-- takes the next cell: a full-width row in a vertical panel,
-- or a column of width `auto_w` in a horizontal one
local function alloc(h, auto_w)
	local x, y = st.cx, st.cy
	local w
	if st.horizontal then
		w = st.nw or auto_w or 48
		st.cx = x + w + ui.gap
		st.maxh = math.max(st.maxh, h)
	else
		w = st.nw or st.w
		st.cy = y + h + ui.gap
	end
	st.nw = nil
	return x, y, w, h
end

local function widget(auto_w)
	local x, y, w, h = alloc(row_h(), auto_w)
	st.id = st.id + 1
	local id = st.id
	local over = st.mx >= x and st.mx < x + w and st.my >= y and st.my < y + h
	if over and (st.active == nil or st.active == id) then st.hot = id end
	if st.hot == id and st.pressed then st.active = id end
	local clicked = st.released and st.active == id and st.hot == id
	local fill = ui.theme.widget
	if st.active == id then fill = ui.theme.active
	elseif st.hot == id then fill = ui.theme.hover end
	return id, x, y, w, h, clicked, fill
end

-- frame ------------------------------------------------------------

function ui.begin_frame(mx, my)
	local down = love.mouse.isDown(1)
	st.pressed, st.released, st.down = down and not st.down, st.down and not down, down
	st.mx, st.my = mx, my
	st.hot, st.id = nil, 0
	prev_font = love.graphics.getFont()
	love.graphics.setFont(ui.font)
end

function ui.end_frame()
	st.captured = st.hot ~= nil or st.active ~= nil
	if st.released or not st.down then st.active = nil end
	love.graphics.setFont(prev_font)
	love.graphics.setColor(1, 1, 1, 1)
end

function ui.captured() return st.captured end

-- layout -----------------------------------------------------------

local function open_panel(title, x, y, w, horizontal, no_title)
	local sz = sizes[title] or { w = 0, h = 0 }
	box(x, y, horizontal and sz.w or w, sz.h, ui.theme.bg, ui.theme.border)
	panel = { title = title, x = x, y = y, w = w, horizontal = horizontal }
	st.horizontal, st.maxh, st.nw = horizontal, 0, nil
	st.cx, st.cy, st.w = x + ui.pad, y + ui.pad, (w or 0) - ui.pad * 2
	if not no_title then ui.label(title, ui.theme.accent) end
end

-- vertical panel: fixed width, grows downward
function ui.begin_panel(title, x, y, w)
	open_panel(title, x, y, w, false, false)
end

-- horizontal panel: grows rightward, width follows the content
function ui.begin_hpanel(title, x, y, no_title)
	open_panel(title, x, y, nil, true, no_title)
end

function ui.end_panel()
	local p = panel
	if p.horizontal then
		sizes[p.title] = { w = st.cx - p.x + ui.pad - ui.gap, h = st.maxh + ui.pad * 2 }
	else
		sizes[p.title] = { w = p.w, h = st.cy - p.y + ui.pad - ui.gap }
	end
	st.horizontal = false
end

-- size measured last frame (0, 0 on the first one): use it to anchor
-- a panel to the right or bottom edge
function ui.panel_size(title)
	local s = sizes[title]
	if s then return s.w, s.h end
	return 0, 0
end

-- width of the next widget only (horizontal panels, or a narrower row)
function ui.next_width(w) st.nw = w end

function ui.separator()
	if st.horizontal then
		local x, y, _, h = alloc(row_h(), 1)
		love.graphics.setColor(ui.theme.border)
		love.graphics.rectangle("fill", x, y, 1, h)
	else
		local x, y, w = alloc(1)
		love.graphics.setColor(ui.theme.border)
		love.graphics.rectangle("fill", x, y, w, 1)
	end
end

-- widgets ----------------------------------------------------------

function ui.label(s, color)
	local x, y, _, h = alloc(row_h(), text_w(s))
	text(s, x + ui.pad, text_y(y, h), color or ui.theme.text)
end

function ui.button(s)
	local _, x, y, w, h, clicked, fill = widget(text_w(s) + ui.pad * 2)
	box(x, y, w, h, fill, ui.theme.border)
	text(s, x + math.floor((w - ui.font:getWidth(s)) / 2), text_y(y, h), ui.theme.text)
	return clicked
end

function ui.checkbox(s, value)
	local _, x, y, w, h, clicked, fill = widget(row_h() + ui.pad + ui.font:getWidth(s))
	box(x, y, w, h, fill, ui.theme.border)
	local sz = h - ui.pad * 2
	box(x + ui.pad, y + ui.pad, sz, sz, ui.theme.bg, ui.theme.border)
	if value then
		love.graphics.setColor(ui.theme.accent)
		love.graphics.rectangle("fill", x + ui.pad + 2, y + ui.pad + 2, sz - 4, sz - 4)
	end
	text(s, x + ui.pad * 2 + sz, text_y(y, h), ui.theme.text)
	if clicked then value = not value end
	return value
end

function ui.slider(s, value, min, max)
	value = value or min
	local id, x, y, w, h, _, fill = widget(64)
	if st.active == id and st.down then
		value = min + clamp((st.mx - x) / (w - 1), 0, 1) * (max - min)
	end
	box(x, y, w, h, ui.theme.widget, ui.theme.border)
	local fw = math.floor((w - 2) * (value - min) / (max - min))
	love.graphics.setColor(fill == ui.theme.widget and ui.theme.hover or ui.theme.active)
	love.graphics.rectangle("fill", x + 1, y + 1, fw, h - 2)
	text(string.format("%s %.2f", s, value), x + ui.pad, text_y(y, h), ui.theme.text)
	return value
end

function ui.bar(s, value, max, color)
	value = value or 0
	local x, y, w, h = alloc(row_h(), 64)
	box(x, y, w, h, ui.theme.bg, ui.theme.border)
	local fw = math.floor((w - 2) * clamp(value / max, 0, 1))
	love.graphics.setColor(color or ui.theme.good)
	love.graphics.rectangle("fill", x + 1, y + 1, fw, h - 2)
	text(s, x + ui.pad, text_y(y, h), ui.theme.text)
end

return ui
