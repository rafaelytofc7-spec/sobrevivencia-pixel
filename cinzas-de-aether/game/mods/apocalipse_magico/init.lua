-- Cinzas de Aether: camada propria de RPG magico apocaliptico (MIT).
-- Codigo, texturas e sons gerados para este pacote. Sem assets externos.
apocalipse_magico = {}

local MOD = "apocalipse_magico:"
local hud = {}
local cooldowns = {}

local classes = {
	guardiao = {
		nome = "Guardiao das Cinzas",
		desc = "Mais vida, mana equilibrada e cura mais forte.",
		max_mana = 100, regen = 2, hp_max = 26, speed = 1.0, jump = 1.0,
		cost_mult = 1.0, heal_bonus = 4,
	},
	oraculo = {
		nome = "Oraculo do Vazio",
		desc = "Muita mana e magias mais baratas, mas corpo fragil.",
		max_mana = 160, regen = 3, hp_max = 18, speed = 1.0, jump = 1.05,
		cost_mult = 0.75, heal_bonus = 0,
	},
	andarilho = {
		nome = "Andarilho Arcano",
		desc = "Rapido, salta mais alto e regenera mana em movimento.",
		max_mana = 110, regen = 2, hp_max = 20, speed = 1.22, jump = 1.18,
		cost_mult = 0.9, heal_bonus = 1,
	},
}
apocalipse_magico.classes = classes

local function class_of(player)
	local id = player:get_meta():get_string("aether_class")
	return classes[id] or classes.guardiao, id
end

local function max_mana(player)
	local c = class_of(player)
	local level = player:get_meta():get_int("indie_xp")
	return c.max_mana + math.min(60, math.floor(math.sqrt(math.max(0, level) / 50)) * 5)
end

local function get_mana(player)
	local meta = player:get_meta()
	if meta:get_int("aether_mana_init") == 0 then
		meta:set_int("aether_mana_init", 1)
		meta:set_int("aether_mana", max_mana(player))
	end
	return math.max(0, math.min(max_mana(player), meta:get_int("aether_mana")))
end

local function set_mana(player, value)
	player:get_meta():set_int("aether_mana",
		math.max(0, math.min(max_mana(player), math.floor(value))))
end

local function update_hud(player)
	if not player or not player:is_player() then return end
	local name = player:get_player_name()
	local c, id = class_of(player)
	local mana, cap = get_mana(player), max_mana(player)
	local text = "Mana " .. mana .. "/" .. cap .. "  |  " .. c.nome
		.. "\n/classe  /magias"
	if not hud[name] then
		hud[name] = {
			text = player:hud_add({
				type = "text", position = {x = 0.99, y = 0.02},
				offset = {x = -8, y = 8}, alignment = {x = -1, y = 1},
				number = 0x9FE8FF, text = text, z_index = 11,
			}),
			bar = player:hud_add({
				type = "statbar", position = {x = 0.5, y = 1},
				offset = {x = -260, y = -110}, size = {x = 24, y = 24},
				text = "aether_mana.png", number = math.floor(20 * mana / cap),
				item = 20,
			}),
		}
	else
		player:hud_change(hud[name].text, "text", text)
		player:hud_change(hud[name].bar, "number", math.floor(20 * mana / cap))
	end
	return id
end
apocalipse_magico.update_hud = update_hud
apocalipse_magico.get_mana = get_mana

local function particles(pos, color_texture, amount, spread, vel_y)
	if not minetest.add_particlespawner then return end
	minetest.add_particlespawner({
		amount = amount or 24, time = 0.45,
		minpos = {x = pos.x - spread, y = pos.y - 0.4, z = pos.z - spread},
		maxpos = {x = pos.x + spread, y = pos.y + 1.2, z = pos.z + spread},
		minvel = {x = -0.7, y = vel_y or 0.8, z = -0.7},
		maxvel = {x = 0.7, y = (vel_y or 0.8) + 1.2, z = 0.7},
		minacc = {x = 0, y = 0.4, z = 0}, maxacc = {x = 0, y = 1.0, z = 0},
		minexptime = 0.5, maxexptime = 1.2, minsize = 1.2, maxsize = 2.4,
		texture = color_texture or "aether_particle.png", glow = 12,
	})
end

local function play(player, sound, gain)
	if minetest.sound_play then
		minetest.sound_play(sound, {
			pos = player:get_pos(), gain = gain or 0.7, max_hear_distance = 24,
		}, true)
	end
end

local function spend(player, base_cost, spell)
	local c = class_of(player)
	local cost = math.ceil(base_cost * c.cost_mult)
	local name = player:get_player_name()
	local now = minetest.get_gametime and minetest.get_gametime() or os.time()
	cooldowns[name] = cooldowns[name] or {}
	if cooldowns[name][spell] and now - cooldowns[name][spell] < 1 then
		return false
	end
	if get_mana(player) < cost then
		minetest.chat_send_player(name,
			"Mana insuficiente: precisa de " .. cost .. ", voce tem "
			.. get_mana(player) .. ".")
		update_hud(player)
		return false
	end
	cooldowns[name][spell] = now
	set_mana(player, get_mana(player) - cost)
	update_hud(player)
	return true, cost
end
apocalipse_magico.spend = spend

local function look_dir(player)
	if player.get_look_dir then return player:get_look_dir() end
	return {x = 0, y = 0, z = 1}
end

local spells = {}
spells.luz = function(player)
	if not spend(player, 12, "luz") then return end
	local pos = player:get_pos()
	local target = {x = math.floor(pos.x + 0.5), y = math.floor(pos.y + 2.2),
		z = math.floor(pos.z + 0.5)}
	local node = minetest.get_node_or_nil and minetest.get_node_or_nil(target)
	if node and node.name == "air" then
		minetest.set_node(target, {name = MOD .. "luz_arcana"})
		minetest.after(90, function()
			local n = minetest.get_node_or_nil(target)
			if n and n.name == MOD .. "luz_arcana" then
				minetest.set_node(target, {name = "air"})
			end
		end)
	end
	particles(pos, "aether_particle.png", 30, 0.8, 1.2)
	play(player, "aether_cast", 0.65)
end

spells.cura = function(player)
	if not spend(player, 25, "cura") then return end
	local c = class_of(player)
	local hp = math.min(c.hp_max, player:get_hp() + 6 + c.heal_bonus)
	player:set_hp(hp)
	particles(player:get_pos(), "aether_particle.png^[colorize:#55ffaa:180", 36, 0.7, 1.5)
	play(player, "aether_heal", 0.8)
	minetest.chat_send_player(player:get_player_name(), "A chama verde fecha suas feridas.")
end

spells.impulso = function(player)
	if not spend(player, 18, "impulso") then return end
	local dir = look_dir(player)
	local vel = {x = dir.x * 13, y = math.max(4, dir.y * 8 + 4), z = dir.z * 13}
	if player.add_velocity then
		player:add_velocity(vel)
	else
		local pos = player:get_pos()
		player:set_pos({x = pos.x + dir.x * 5, y = pos.y + 1, z = pos.z + dir.z * 5})
	end
	particles(player:get_pos(), "aether_particle.png^[colorize:#66ccff:180", 28, 0.6, 0.2)
	play(player, "aether_wind", 0.85)
end

spells.meteoro = function(player)
	if not spend(player, 40, "meteoro") then return end
	local pos = player:get_pos()
	local dir = look_dir(player)
	local target = {
		x = math.floor(pos.x + dir.x * 9 + 0.5),
		y = math.floor(pos.y + 1 + dir.y * 9 + 0.5),
		z = math.floor(pos.z + dir.z * 9 + 0.5),
	}
	particles(target, "aether_particle.png^[colorize:#ff6633:200", 70, 2.2, 2.0)
	play(player, "aether_meteor", 1.0)
	-- Explosao controlada: dano em area e poucos blocos fracos, sem TNT.
	for _, obj in ipairs(minetest.get_objects_inside_radius(target, 4)) do
		if obj ~= player then
			local ent = obj:get_luaentity()
			if ent and ent.name == MOD .. "espectro" and ent.hp then
				ent.hp = ent.hp - 14
				if ent.hp <= 0 then obj:remove() end
			elseif obj:is_player() then
				obj:set_hp(math.max(1, obj:get_hp() - 4))
			end
		end
	end
	for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
		local p = {x = target.x + dx, y = target.y + dy, z = target.z + dz}
		local n = minetest.get_node_or_nil and minetest.get_node_or_nil(p)
		if n and (n.name == "default:dirt" or n.name == "default:dirt_with_grass"
				or n.name == "default:sand" or n.name == MOD .. "cinza") then
			minetest.set_node(p, {name = MOD .. "cinza"})
		end
	end end end
end
apocalipse_magico.spells = spells

-- Identidade visual dos blocos principais da base.
local overrides = {
	["default:dirt"] = {"aether_dirt.png"},
	["default:dirt_with_grass"] = {"aether_grass_top.png", "aether_dirt.png",
		"aether_grass_side.png"},
	["default:stone"] = {"aether_stone.png"},
	["default:cobble"] = {"aether_cobble.png"},
	["default:tree"] = {"aether_burnt_log.png"},
	["default:wood"] = {"aether_burnt_wood.png"},
	["default:leaves"] = {"aether_leaves.png"},
	["default:sand"] = {"aether_sand.png"},
}
for name, tiles in pairs(overrides) do
	if minetest.registered_nodes[name] then
		minetest.override_item(name, {tiles = tiles})
	end
end

local function node(name, def)
	def.groups = def.groups or {cracky = 3, stone = 1}
	minetest.register_node(MOD .. name, def)
end

node("cinza", {
	description = "Cinza do Fim do Mundo", tiles = {"aether_ash.png"},
	groups = {crumbly = 3, falling_node = 1, soil = 1},
	sounds = default.node_sound_dirt_defaults(),
})
node("pedra_rachada", {
	description = "Pedra Rachada pelo Cataclisma", tiles = {"aether_stone.png"},
	sounds = default.node_sound_stone_defaults(),
})
node("madeira_queimada", {
	description = "Madeira Queimada", tiles = {"aether_burnt_wood.png"},
	groups = {choppy = 2, flammable = 1, wood = 1},
	sounds = default.node_sound_wood_defaults(),
})
node("tronco_queimado", {
	description = "Tronco Queimado", tiles = {"aether_burnt_log.png"},
	groups = {tree = 1, choppy = 2, flammable = 1},
	sounds = default.node_sound_wood_defaults(),
})
node("pedra_runica", {
	description = "Pedra Runica", tiles = {"aether_rune_stone.png"},
	light_source = 9, sounds = default.node_sound_stone_defaults(),
})
node("bloco_cristal", {
	description = "Bloco de Cristal de Aether", tiles = {"aether_crystal_block.png"},
	light_source = 12, groups = {cracky = 2, level = 2},
	sounds = default.node_sound_glass_defaults(),
})
node("minerio_cristal", {
	description = "Minerio de Cristal de Aether", tiles = {"aether_crystal_ore.png"},
	light_source = 5, groups = {cracky = 2, level = 2},
	drop = MOD .. "fragmento_cristal 2",
	sounds = default.node_sound_stone_defaults(),
})
node("luz_arcana", {
	description = "Luz Arcana", drawtype = "airlike", paramtype = "light",
	sunlight_propagates = true, walkable = false, pointable = false,
	diggable = false, buildable_to = true, light_source = 14,
	groups = {not_in_creative_inventory = 1},
})

minetest.register_craftitem(MOD .. "fragmento_cristal", {
	description = "Fragmento de Cristal de Aether",
	inventory_image = "aether_crystal_shard.png",
	on_use = function(itemstack, user)
		if user and user:is_player() then
			set_mana(user, get_mana(user) + 35)
			update_hud(user)
			particles(user:get_pos(), "aether_particle.png", 24, 0.6, 1.4)
			play(user, "aether_cast", 0.6)
			itemstack:take_item()
		end
		return itemstack
	end,
})
minetest.register_craftitem(MOD .. "runa", {
	description = "Runa Antiga",
	inventory_image = "aether_rune.png",
})

local staffs = {
	{"cajado_luz", "Cajado da Luz das Cinzas", "aether_staff_light.png", "luz",
		"Magia: luz arcana por 90 segundos. Custo base: 12 de mana."},
	{"cajado_cura", "Cajado da Chama Verde", "aether_staff_heal.png", "cura",
		"Magia: cura feridas. Custo base: 25 de mana."},
	{"cajado_vento", "Cajado do Vento do Vazio", "aether_staff_wind.png", "impulso",
		"Magia: impulso na direcao da mira. Custo base: 18 de mana."},
	{"cajado_meteoro", "Cajado do Meteoro", "aether_staff_meteor.png", "meteoro",
		"Magia: explosao controlada a distancia. Custo base: 40 de mana."},
}
for _, s in ipairs(staffs) do
	local spell = s[4]
	minetest.register_craftitem(MOD .. s[1], {
		description = s[2] .. "\n" .. s[5] .. "\nClique direito para conjurar.",
		inventory_image = s[3], stack_max = 1,
		on_use = function(itemstack, user)
			if user and user:is_player() then spells[spell](user) end
			return itemstack
		end,
		on_place = function(itemstack, placer)
			if placer and placer:is_player() then spells[spell](placer) end
			return itemstack
		end,
	})
end

-- Receitas
minetest.register_craft({output = MOD .. "runa", recipe = {
	{"default:stone", MOD .. "fragmento_cristal", "default:stone"},
	{MOD .. "fragmento_cristal", "default:mese_crystal_fragment", MOD .. "fragmento_cristal"},
	{"default:stone", MOD .. "fragmento_cristal", "default:stone"},
}})
minetest.register_craft({output = MOD .. "bloco_cristal", recipe = {
	{MOD .. "fragmento_cristal", MOD .. "fragmento_cristal", MOD .. "fragmento_cristal"},
	{MOD .. "fragmento_cristal", MOD .. "runa", MOD .. "fragmento_cristal"},
	{MOD .. "fragmento_cristal", MOD .. "fragmento_cristal", MOD .. "fragmento_cristal"},
}})
minetest.register_craft({output = MOD .. "pedra_runica", recipe = {
	{"default:stonebrick", MOD .. "runa", "default:stonebrick"},
	{MOD .. "runa", MOD .. "fragmento_cristal", MOD .. "runa"},
	{"default:stonebrick", MOD .. "runa", "default:stonebrick"},
}})
local staff_recipes = {
	cajado_luz = "default:torch", cajado_cura = "default:apple",
	cajado_vento = "default:feather", cajado_meteoro = "default:obsidian_shard",
}
-- Pena pode nao existir na base; usa cristal como alternativa segura.
if not minetest.registered_items["default:feather"] then
	staff_recipes.cajado_vento = MOD .. "fragmento_cristal"
end
for staff, core_item in pairs(staff_recipes) do
	minetest.register_craft({output = MOD .. staff, recipe = {
		{"", MOD .. "fragmento_cristal", ""},
		{"", core_item, ""},
		{"", "default:stick", ""},
	}})
end
minetest.register_craft({output = MOD .. "cinza 4", recipe = {
	{"default:dirt", "default:coal_lump"}, {"default:coal_lump", "default:dirt"},
}})

-- Cristais nas cavernas e profundezas.
if minetest.register_ore then
	minetest.register_ore({
		ore_type = "scatter", ore = MOD .. "minerio_cristal",
		wherein = "default:stone", clust_scarcity = 9 * 9 * 9,
		clust_num_ores = 4, clust_size = 3, y_min = -500, y_max = 40,
	})
	minetest.register_ore({
		ore_type = "scatter", ore = MOD .. "pedra_runica",
		wherein = "default:stone", clust_scarcity = 18 * 18 * 18,
		clust_num_ores = 2, clust_size = 2, y_min = -300, y_max = 10,
	})
end

-- Ruinas apocalipticas deterministicas em alguns chunks de superficie.
local function hash2(x, z)
	local n = math.sin(x * 127.1 + z * 311.7) * 43758.5453
	return n - math.floor(n)
end
local function set_if_air(pos, name)
	local n = minetest.get_node_or_nil(pos)
	if n and (n.name == "air" or n.name == "default:grass_1"
			or n.name == "default:grass_2" or n.name == "default:grass_3") then
		minetest.set_node(pos, {name = name})
	end
end
local function build_ruin(cx, ground_y, cz, kind)
	local base_y = ground_y + 1
	if kind == 1 then -- torre quebrada
		for y = 0, 7 do
			for dx = -2, 2 do for dz = -2, 2 do
				if math.max(math.abs(dx), math.abs(dz)) == 2
						and hash2(cx + dx + y, cz + dz) > y / 11 then
					set_if_air({x = cx + dx, y = base_y + y, z = cz + dz},
						y % 3 == 0 and MOD .. "pedra_rachada" or "default:stonebrick")
				end
			end end
		end
		minetest.set_node({x = cx, y = base_y, z = cz}, {name = MOD .. "pedra_runica"})
		minetest.set_node({x = cx + 1, y = base_y, z = cz}, {name = MOD .. "cinza"})
	elseif kind == 2 then -- arco runico
		for y = 0, 5 do
			set_if_air({x = cx - 3, y = base_y + y, z = cz}, MOD .. "pedra_rachada")
			set_if_air({x = cx + 3, y = base_y + y, z = cz}, MOD .. "pedra_rachada")
		end
		for dx = -3, 3 do
			set_if_air({x = cx + dx, y = base_y + 6, z = cz},
				dx == 0 and MOD .. "bloco_cristal" or MOD .. "pedra_runica")
		end
	else -- circulo de troncos queimados
		for i = 0, 7 do
			local a = i * math.pi / 4
			local x = cx + math.floor(math.cos(a) * 4 + 0.5)
			local z = cz + math.floor(math.sin(a) * 4 + 0.5)
			for y = 0, 2 + (i % 3) do
				set_if_air({x = x, y = base_y + y, z = z}, MOD .. "tronco_queimado")
			end
		end
		minetest.set_node({x = cx, y = base_y, z = cz}, {name = MOD .. "pedra_runica"})
	end
end
apocalipse_magico.build_ruin = build_ruin

if minetest.register_on_generated then
	minetest.register_on_generated(function(minp, maxp, blockseed)
		local cx = math.floor((minp.x + maxp.x) / 2)
		local cz = math.floor((minp.z + maxp.z) / 2)
		if hash2(cx, cz) > 0.16 then return end
		-- Procura superficie solida perto do centro do chunk.
		for y = math.min(maxp.y, 80), math.max(minp.y, -10), -1 do
			local n = minetest.get_node_or_nil({x = cx, y = y, z = cz})
			local above = minetest.get_node_or_nil({x = cx, y = y + 1, z = cz})
			if n and above and above.name == "air"
					and (n.name == "default:dirt_with_grass" or n.name == "default:dirt"
					or n.name == "default:sand" or n.name == "default:stone") then
				build_ruin(cx, y, cz, 1 + math.floor(hash2(cz, cx) * 3))
				return
			end
		end
	end)
end

-- Espectro da Cinza: inimigo noturno simples, codigo proprio.
minetest.register_entity(MOD .. "espectro", {
	initial_properties = {
		physical = true, collide_with_objects = true,
		collisionbox = {-0.35, 0, -0.35, 0.35, 1.7, 0.35},
		visual = "sprite", textures = {"aether_wraith.png"},
		visual_size = {x = 1.4, y = 1.8}, hp_max = 24, glow = 8,
	},
	hp = 24, attack_timer = 0, sound_timer = 0,
	on_activate = function(self)
		self.object:set_armor_groups({fleshy = 100})
		self.object:set_acceleration({x = 0, y = -9.8, z = 0})
	end,
	on_punch = function(self, puncher, _, tool_capabilities, dir, damage)
		self.hp = (self.hp or 24) - (damage or 2)
		particles(self.object:get_pos(), "aether_particle.png^[colorize:#aa66ff:180", 18, 0.5, 1)
		if self.hp <= 0 then
			local pos = self.object:get_pos()
			minetest.add_item(pos, MOD .. "fragmento_cristal " .. math.random(1, 3))
			if math.random() < 0.35 then minetest.add_item(pos, MOD .. "runa") end
			if puncher and puncher:is_player() then
				local meta = puncher:get_meta()
				meta:set_int("aether_espectros", meta:get_int("aether_espectros") + 1)
				set_mana(puncher, get_mana(puncher) + 15)
				update_hud(puncher)
			end
			self.object:remove()
		end
	end,
	on_step = function(self, dtime)
		local pos = self.object:get_pos()
		if not pos then return end
		local tod = minetest.get_timeofday and minetest.get_timeofday() or 0.5
		if tod > 0.28 and tod < 0.72 and pos.y > -5 then
			particles(pos, "aether_particle.png", 20, 0.6, 1.5)
			self.object:remove()
			return
		end
		local target, best = nil, 28
		for _, player in ipairs(minetest.get_connected_players()) do
			local d = vector.distance(pos, player:get_pos())
			if d < best then best, target = d, player end
		end
		self.attack_timer = (self.attack_timer or 0) - dtime
		self.sound_timer = (self.sound_timer or 0) - dtime
		if target then
			local tp = target:get_pos()
			local dir = vector.normalize({x = tp.x - pos.x, y = 0, z = tp.z - pos.z})
			local vy = self.object:get_velocity().y
			if tp.y > pos.y + 1.2 then vy = 4.5 end
			self.object:set_velocity({x = dir.x * 2.4, y = vy, z = dir.z * 2.4})
			if best < 1.8 and self.attack_timer <= 0 then
				self.attack_timer = 1.1
				target:set_hp(math.max(0, target:get_hp() - 3))
				minetest.chat_send_player(target:get_player_name(),
					"O Espectro da Cinza drena sua vida!")
			end
			if self.sound_timer <= 0 then
				self.sound_timer = 7
				play(target, "aether_wraith", 0.35)
			end
		else
			self.object:set_velocity({x = 0, y = self.object:get_velocity().y, z = 0})
		end
	end,
})

local function apply_class(player, class_id, announce)
	local c = classes[class_id]
	if not c then return false end
	local meta = player:get_meta()
	meta:set_string("aether_class", class_id)
	if player.set_properties then player:set_properties({hp_max = c.hp_max}) end
	if player:get_hp() > c.hp_max then player:set_hp(c.hp_max) end
	if player.set_physics_override then
		player:set_physics_override({speed = c.speed, jump = c.jump})
	end
	set_mana(player, math.min(get_mana(player), max_mana(player)))
	update_hud(player)
	if announce then
		minetest.chat_send_player(player:get_player_name(),
			"Caminho escolhido: " .. c.nome .. " - " .. c.desc)
	end
	return true
end
apocalipse_magico.apply_class = apply_class

local function show_classes(player)
	local form = "formspec_version[4]size[11,7]"
		.. "label[0.5,0.4;Cinzas de Aether - escolha seu caminho]"
		.. "label[0.5,1.0;Guardiao das Cinzas: mais vida e cura forte.]"
		.. "button[0.5,1.5;4.8,0.7;guardiao;Guardiao das Cinzas]"
		.. "label[5.8,1.0;Oraculo do Vazio: muita mana, magias baratas.]"
		.. "button[5.8,1.5;4.8,0.7;oraculo;Oraculo do Vazio]"
		.. "label[0.5,2.8;Andarilho Arcano: rapido e salta mais alto.]"
		.. "button[0.5,3.3;4.8,0.7;andarilho;Andarilho Arcano]"
		.. "label[5.8,2.8;Voce pode trocar depois com /classe.]"
		.. "button_exit[5.8,3.3;4.8,0.7;depois;Decidir depois]"
		.. "label[0.5,4.7;Comece com o Cajado da Luz. Clique direito conjura.]"
		.. "label[0.5,5.3;Cristais nas cavernas restauram mana e fazem cajados.]"
		.. "label[0.5,5.9;A noite, os Espectros da Cinza cacam os vivos.]"
	minetest.show_formspec(player:get_player_name(), "apocalipse_magico:classe", form)
end

if minetest.register_on_player_receive_fields then
	minetest.register_on_player_receive_fields(function(player, formname, fields)
		if formname ~= "apocalipse_magico:classe" then return end
		for id in pairs(classes) do
			if fields[id] then apply_class(player, id, true) end
		end
	end)
end

local function apply_sky(player)
	if player.set_sky then
		player:set_sky({
			type = "regular", clouds = true,
			sky_color = {
				day_sky = "#5a4a63", day_horizon = "#9a6a5f",
				dawn_sky = "#6e3f5e", dawn_horizon = "#c96a45",
				night_sky = "#120d24", night_horizon = "#33204d",
				indoors = "#241d2e", fog_sun_tint = "#ff7a3c",
				fog_moon_tint = "#8a6cff", fog_tint_type = "custom",
			},
			fog = {fog_distance = 85, fog_start = 0.42, fog_color = "#4a3a4d"},
		})
	end
	if player.set_clouds then
		player:set_clouds({density = 0.62, color = "#6d5a6dcc",
			ambient = "#2a2038", height = 105, thickness = 20,
			speed = {x = 1.2, z = -0.6}, shadow = "#3a3045"})
	end
	if player.set_stars then
		player:set_stars({visible = true, day_opacity = 0.12, count = 2600,
			star_color = "#d8c8ffaa", scale = 1.15})
	end
	if player.set_sun then player:set_sun({visible = true, scale = 1.25}) end
	if player.set_moon then player:set_moon({visible = true, scale = 1.35}) end
end

-- Visual moderno e simples dos menus internos (inventario, bau, fornalha):
-- fundo escuro roxo, botoes grandes e cores do Cinzas de Aether.
local function apply_modern_gui(player)
	if not player.set_formspec_prepend then return end
	player:set_formspec_prepend(
		"bgcolor[#140E24E6;true]" ..
		"listcolors[#241A42;#3D2A6E;#17102B;#7FE7FF;#FFFFFF]" ..
		"style_type[button;bgcolor=#3D2A6E;bordercolors=#7FE7FF;textcolor=#FFF6E6]" ..
		"style_type[button:hover;bgcolor=#E86E2C;bordercolors=#FFC46E;textcolor=#FFFFFF]" ..
		"style_type[label;textcolor=#FFF2CC]" ..
		"style_type[field;bgcolor=#241A42;bordercolors=#7FE7FF;textcolor=#FFFFFF]")
end

minetest.register_on_joinplayer(function(player)
	apply_modern_gui(player)
	apply_sky(player)
	local meta = player:get_meta()
	local class_id = meta:get_string("aether_class")
	if class_id == "" then class_id = "guardiao" end
	apply_class(player, class_id, false)
	if meta:get_int("aether_got_kit") == 0 then
		meta:set_int("aether_got_kit", 1)
		local inv = player:get_inventory()
		inv:add_item("main", MOD .. "cajado_luz")
		inv:add_item("main", MOD .. "fragmento_cristal 3")
		inv:add_item("main", MOD .. "runa 1")
		minetest.after(1.2, function()
			if player:is_valid() then
				show_classes(player)
				minetest.chat_send_player(player:get_player_name(),
					"O mundo acabou, mas a magia ficou. Bem-vindo a Cinzas de Aether: "
					.. "explore ruinas, mine cristais nas cavernas e sobreviva aos espectros.")
			end
		end)
	end
	update_hud(player)
end)

minetest.register_on_leaveplayer(function(player)
	hud[player:get_player_name()] = nil
	cooldowns[player:get_player_name()] = nil
end)

minetest.register_chatcommand("classe", {
	description = "Escolhe ou troca seu caminho magico",
	func = function(name, param)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jogador nao encontrado." end
		param = (param or ""):lower()
		if classes[param] then
			apply_class(player, param, true)
		else
			show_classes(player)
		end
		return true
	end,
})
minetest.register_chatcommand("magias", {
	description = "Mostra magias, mana e receitas dos cajados",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jogador nao encontrado." end
		local c = class_of(player)
		local lines = {
			"Cinzas de Aether - " .. c.nome,
			"Mana: " .. get_mana(player) .. "/" .. max_mana(player),
			"",
			"Cajado da Luz: luz arcana, 12 de mana.",
			"Cajado da Chama Verde: cura, 25 de mana.",
			"Cajado do Vento do Vazio: impulso, 18 de mana.",
			"Cajado do Meteoro: explosao controlada, 40 de mana.",
			"Clique direito com o cajado na mao para conjurar.",
			"",
			"Receita dos cajados: fragmento de cristal + item do elemento + graveto,",
			"em coluna na grade de criacao. Fragmento de cristal restaura 35 de mana.",
			"Use /classe para trocar de caminho.",
		}
		local form = "formspec_version[4]size[11,8]"
			.. "label[0.4,0.4;Magias de Cinzas de Aether]"
			.. "textarea[0.4,1.0;10.2,6.2;;;"
			.. minetest.formspec_escape(table.concat(lines, "\n")) .. "]"
			.. "button_exit[4.4,7.2;2.2,0.6;fechar;Fechar]"
		minetest.show_formspec(name, "apocalipse_magico:magias", form)
		return true
	end,
})

local timer, spawn_timer = 0, 0
minetest.register_globalstep(function(dtime)
	timer = timer + dtime
	spawn_timer = spawn_timer + dtime
	if timer >= 2 then
		timer = 0
		for _, player in ipairs(minetest.get_connected_players()) do
			local c = class_of(player)
			local regen = c.regen
			local vel = player.get_velocity and player:get_velocity() or {x = 0, z = 0}
			if player:get_meta():get_string("aether_class") == "andarilho"
					and (math.abs(vel.x or 0) + math.abs(vel.z or 0)) > 1 then
				regen = regen + 2
			end
			set_mana(player, get_mana(player) + regen)
			update_hud(player)
		end
	end
	if spawn_timer >= 18 then
		spawn_timer = 0
		local tod = minetest.get_timeofday and minetest.get_timeofday() or 0.5
		local night = tod < 0.22 or tod > 0.78
		if night then
			for _, player in ipairs(minetest.get_connected_players()) do
				local pos = player:get_pos()
				if pos.y > -8 then
					local count = 0
					for _, obj in ipairs(minetest.get_objects_inside_radius(pos, 36)) do
						local ent = obj:get_luaentity()
						if ent and ent.name == MOD .. "espectro" then count = count + 1 end
					end
					if count < 3 then
						local a = math.random() * math.pi * 2
						local dist = 16 + math.random(0, 8)
						local spawn = {x = pos.x + math.cos(a) * dist,
							y = pos.y + 2, z = pos.z + math.sin(a) * dist}
						minetest.add_entity(spawn, MOD .. "espectro")
					end
				end
			end
		end
	end
end)

minetest.log("action", "[apocalipse_magico] Cinzas de Aether carregado")
