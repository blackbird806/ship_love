ui = require("ui")

function math.dist2(x1,y1, x2,y2) return ((x2-x1)^2+(y2-y1)^2) end
function math.dist(x1,y1, x2,y2) return math.dist2(x1, y1, x2, y2)^0.5 end

function table.shallow_copy(t)
  local t2 = {}
  for k,v in pairs(t) do
    t2[k] = v
  end
  return t2
end

local VIRTUAL_W, VIRTUAL_H = 320, 192
local canvas, scale, offx, offy

local function update_scale()
	local w, h = love.graphics.getDimensions()
	scale = math.max(1, math.floor(math.min(w / VIRTUAL_W, h / VIRTUAL_H)))
	offx = math.floor((w - VIRTUAL_W * scale) / 2)
	offy = math.floor((h - VIRTUAL_H * scale) / 2)
end

-- sprites
SPRITE_SIZE = 16
sprites_texture = love.graphics.newImage("res/sprites.png")
sprite_batch = love.graphics.newSpriteBatch(sprites_texture)

function get_sprite_quad(x, y)
	return love.graphics.newQuad(x*SPRITE_SIZE, y*SPRITE_SIZE, SPRITE_SIZE, SPRITE_SIZE, sprites_texture:getDimensions())
end

SOLAR_PANEL_SPRITE = get_sprite_quad(0, 0)
SHIP_CORE_SPRITE = get_sprite_quad(2, 0)
TURRET_SPRITE = get_sprite_quad(4, 0)
ANTENNA_SPRITE = get_sprite_quad(6, 0)
REACTOR_SPRITE = get_sprite_quad(8, 0)

SCRAP_ENEMY_SPRITE = get_sprite_quad(15, 0)

UI_AREA_OFFSET_BOTTOM_Y = 60

-- area where player ship is
PLAYER_SHIP_AREA_W = math.floor((VIRTUAL_W / 3) * 2)
PLAYER_SHIP_AREA_H = VIRTUAL_H - UI_AREA_OFFSET_BOTTOM_Y
PLAYER_SHIP_AREA_X = 0 -- player ship is on the left 
PLAYER_SHIP_AREA_Y = 0

class = {}

function class.create(object_class) 
	return table.shallow_copy(object_class)
end

ship = {
	pos = { x = 120, y = 70 },
	parts = {}
}

part_size = { x = 16, y = 16 }

function ship:set_base_stats()
	self.speed = 0.5 -- in AU
	self.power = 0
	self.base_shield = 0
	self.shield = base_shield
	self.base_life = 100
	self.life = base_life
	self.power_consumption = 0
end

function ship.create_part(px, py, sprt)
	local part = {
		x = px, y = py,
		sprite = sprt,
	}
	return part
end

function ship:add_part(part)
	table.insert(self.parts, part)
end

function ship:process_part_stats()
	for _, part in ipairs(self.parts) do
		for _, mod in ipairs(part.modifiers or {}) do 
			mod(self) 
		end
	end
end

function ship.power_generator(amount)
	return function(mship)
		mship.power = mship.power + amount
	end
end

function ship.shield(amount)
	return function(mship)
		mship.shield = mship.base_shield + amount
	end
end

function ship.reactor(speed, power)
	return function(mship)
		mship.speed = mship.speed + speed
		mship.power_consumption = mship.power_consumption + power
	end
end

function ship.shield_generator(amount, power)
	return function(mship)
		if mship.shield < mship.base_shield then
			mship.shield = math.min(mship.shield + amount, mship.base_shield)
			mship.power_consumption = mship.power_consumption + power
		end
	end
end

function ship.laser_shoot(damages, power_used)
	return function(mship)
		mship.power_comsumption = mship.power_consumption + power_used
	end
end

function ship:compute_stats()
	self:set_base_stats()
	self:process_part_stats()
end

function ship:process()
	for _, part in ipairs(self.parts) do
		for _, processor in ipairs(part.processors or {}) do
			processor(self)
		end
	end
end

function ship:draw()
	for _, part in ipairs(self.parts) do
		local pos_x = self.pos.x + part.x * part_size.x
		local pos_y = self.pos.y + part.y * part_size.y
		if part.sprite ~= nil then
			sprite_batch:add(part.sprite, pos_x, pos_y)
		else
			love.graphics.rectangle("line", pos_x, 	pos_y, 	part_size.x, part_size.y)
		end
	end
end


-- area where enemies sprites are allowed to spawn and move
ENEMY_AREA_W = math.floor(VIRTUAL_W / 3)
ENEMY_AREA_H = VIRTUAL_H - UI_AREA_OFFSET_BOTTOM_Y
ENEMY_AREA_X = 2 * ENEMY_AREA_W -- enemy area is in rigth tier of the screen
ENEMY_AREA_Y = 0

class.scrap_enemy = {
	life = 30,
	attack = 5,
	attack_speed = 3,
	size = 8,
}

function create_scrap_enemy()
	return class.create(class.scrap_enemy)
end

function create_wave(num_enemies)
	local wave = {
		base_num_enemies = num_enemies,
	}
	return wave
end

current_wave = {}

function spawn_wave(wave)
	wave.num_enemies = wave.base_num_enemies
	wave.enemies = {}

	for i = 1, wave.num_enemies, 1 do
		table.insert(wave.enemies, create_scrap_enemy())
	end

	current_wave = wave
end

function draw_wave(wave)
	for _, enemy in ipairs(wave.enemies) do
--		love.graphics.rectangle("fill", )
	end
end

function love.resize()
	update_scale()
end

local function mouse_virtual()
	return math.floor((love.mouse.getX() - offx) / scale),
	       math.floor((love.mouse.getY() - offy) / scale)
end

function love.load()
	
	-- window
	local window_settings = {
		resizable = true,
	}
	love.window.setMode(800, 500, window_settings)

	-- scale setup
	love.graphics.setDefaultFilter("nearest", "nearest")
	love.graphics.setLineStyle("rough")
	love.window.setMode(VIRTUAL_W * 3, VIRTUAL_H * 3, { resizable = true, minwidth = VIRTUAL_W, minheight = VIRTUAL_H })
	canvas = love.graphics.newCanvas(VIRTUAL_W, VIRTUAL_H)
	update_scale()
	
	-- font
	local font = love.graphics.newFont("res/NFPixels-Regular.otf", 10, "mono")
	love.graphics.setFont(font)
	ui.font = font

	-- ship initial parts
	local ship_core = ship.create_part(0, 0, SHIP_CORE_SPRITE)
	ship_core.modifiers = { ship.power_generator(100), ship.shield(100) }
	ship_core.processor = { ship.shield_generator(10, 0) }
	ship:add_part(ship_core)

	local solar_panel = ship.create_part(1, 0, SOLAR_PANEL_SPRITE)
	solar_panel.modifiers = { ship.power_generator(50) }
	ship:add_part(solar_panel)

	local laser_turret = ship.create_part(2, 0, TURRET_SPRITE)
	laser_turret.modifiers = { }
	laser_turret.processor = { ship.laser_shoot(5, 10) }
	ship:add_part(laser_turret)

	local reactor = ship.create_part(-1, 0, REACTOR_SPRITE)
	reactor.modifiers = { ship.reactor(30, 10) }
	ship:add_part(reactor)
	
	ship:compute_stats()

	-- wave setup
	local first_wave = create_wave(3)
	spawn_wave(first_wave)
end

function tick()
	ship:process()
end

function love.keypressed( key, scancode, isrepeat)
	if key == "escape" then
      love.event.quit()
   end

end

function love.textinput( text )
end

function love.keyreleased( key, scancode )
end

function love.wheelmoved( x, y )
end

function love.update(dt)

end

function display_ship_ui(mship)
	ui.begin_panel("ship infos", 0, 0, 100)
	ui.label("available power: " .. mship.power - mship.power_consumption)
	ui.label("shield: " .. mship.shield)
	ui.end_panel()
end

function display_build_ui()
	ui.begin_panel("Build new module", 50, 50, VIRTUAL_W - 50)

	if ui.button("Core") then tool = "core" end
	if ui.button("Reactor") then tool = "reactor" end
	if ui.button("Solar") then tool = "solar" end

	ui.end_panel()
end

function sample_ui()
	local w, h = ui.panel_size("Tools")
	ui.begin_hpanel("Tools", math.floor((VIRTUAL_W - w) / 2), VIRTUAL_H - h - 4)
	ui.label("Build:")
	if ui.button("Core") then tool = "core" end
	if ui.button("Reactor") then tool = "reactor" end
	if ui.button("Solar") then tool = "solar" end
	ui.separator()
	ui.next_width(80)
	zoom = ui.slider("Zoom", zoom, 1, 4)
	ui.end_panel()

end


function love.draw()

	love.graphics.setCanvas(canvas)
	love.graphics.clear(0, 0, 0, 1)

	ship:draw()
	love.graphics.draw(sprite_batch)	

	ui.begin_frame(mouse_virtual())
	
	display_ship_ui(ship)
--	display_build_ui()

	ui.end_frame()

	love.graphics.setCanvas()
	love.graphics.draw(canvas, offx, offy, 0, scale, scale)

end

