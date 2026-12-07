function math.dist2(x1,y1, x2,y2) return ((x2-x1)^2+(y2-y1)^2) end
function math.dist(x1,y1, x2,y2) return math.dist2(x1, y1, x2, y2)^0.5 end

local VIRTUAL_W, VIRTUAL_H = 320, 192
local canvas, scale, offx, offy

local function update_scale()
	local w, h = love.graphics.getDimensions()
	scale = math.max(1, math.floor(math.min(w / VIRTUAL_W, h / VIRTUAL_H)))
	offx = math.floor((w - VIRTUAL_W * scale) / 2)
	offy = math.floor((h - VIRTUAL_H * scale) / 2)
end


ship = {
	pos = { x = 20, y = 20 },
	parts = {}
}

part_size = {x = 16, y = 16}

function ship:set_base_stats()
	self.power = 0
	self.base_shield = 0
	self.shield = base_shield
	self.base_life = 100
	self.life = base_life
	self.power_consumption = 0
end

function ship.create_part(px, py)
	local part = {
		x = px, y = py,
	}
	return part
end

function ship:add_part(part)
	table.insert(self.parts, part)
end

function ship:process_part_stats()
	for _, part in ipairs(self.parts) do
		for _, mod in ipairs(part.modifiers or {}) 
		do 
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

function ship.shield_generator(amount)
	return function(mship)
		if mship.shield < mship.base_shield then
			mship.shield = math.min(mship.shield + amount, mship.base_shield)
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
		love.graphics.rectangle("line", 
			self.pos.x + part.x * part_size.x, 
			self.pos.y + part.y * part_size.y, 
			part_size.x, part_size.y)
	end
end

function love.resize()
	update_scale()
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

	-- ship initial parts
	local ship_core = ship.create_part(0, 0)
	ship_core.modifiers = { ship.power_generator(100), ship.shield(100) }
	ship_core.processor = { ship.shield_generator(10) }
	ship:add_part(ship_core)

	local solar_panel = ship.create_part(1, 0)
	solar_panel.modifier = { ship.power_generator(50) }
	ship:add_part(solar_panel)

	local laser_turret = ship.create_part(2, 0)
	laser_turret.modifier = { }
	laser_turret.processor = { ship.laser_shoot(5, 10) }
	ship:add_part(laser_turret)

	ship:compute_stats()
end

function tick()
	ship:process()
end

function love.keypressed(key, scancode, isrepeat)
   if key == "escape" then
      love.event.quit()
   end
   tick()
end

function love.update(dt)

end

function love.draw()

	love.graphics.setCanvas(canvas)
	love.graphics.clear(0, 0, 0, 1)

	ship:draw()
	
	love.graphics.print("power: " .. ship.power)

	love.graphics.setCanvas()
	love.graphics.draw(canvas, offx, offy, 0, scale, scale)


end

