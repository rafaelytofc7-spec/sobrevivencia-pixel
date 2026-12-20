-- indie_core: missoes de Cinzas de Aether (codigo proprio, MIT)
-- Missoes por capitulos, XP/niveis, fome, HUD e kit inicial.
local S = minetest.get_translator("indie_core")

local foods = {
	["default:apple"] = 4,
	["default:blueberries"] = 3,
	["farming:bread"] = 8,
}

local function get_int(player, key, default)
	local v = player:get_meta():get_int(key)
	if v == 0 and default then return default end
	return v
end

local function level_from_xp(xp)
	return math.floor(math.sqrt(xp / 50)) + 1
end

local missions = {
	{title = "Capitulo 1 - Lenha do fim do mundo", desc = "Colete 10 troncos queimados ou comuns",
	 xp = 30, reward = "default:torch 4",
	 check = function(p, st) return st.dug_tree >= 10 end,
	 progress = function(p, st) return math.min(st.dug_tree, 10) .. "/10 troncos" end},
	{title = "Capitulo 2 - Picareta do sobrevivente", desc = "Tenha uma picareta de pedra no inventario",
	 xp = 40, reward = "farming:bread 2",
	 check = function(p) return p:get_inventory():contains_item("main", "default:pick_stone") end,
	 progress = function() return "fabrique na grade de criacao" end},
	{title = "Capitulo 3 - Refugio entre cinzas", desc = "Erga um refugio com 30 blocos",
	 xp = 50, reward = "default:torch 8",
	 check = function(p, st) return st.placed >= 30 end,
	 progress = function(p, st) return math.min(st.placed, 30) .. "/30 blocos" end},
	{title = "Capitulo 4 - Descida ao abismo", desc = "Desca nas cavernas ate Y -20",
	 xp = 80, reward = "default:steel_ingot 3",
	 check = function(p, st) return st.min_y <= -20 end,
	 progress = function(p, st) return "mais fundo: Y " .. st.min_y end},
	{title = "Capitulo 5 - Ferro para o arsenal", desc = "Colete 3 pedacos de ferro",
	 xp = 100, reward = "default:torch 12",
	 check = function(p) return p:get_inventory():contains_item("main", "default:iron_lump 3") end,
	 progress = function() return "mine pedra com ferro nas cavernas" end},
	{title = "Capitulo 6 - Reliquia do cataclisma", desc = "Colete 1 ouro, diamante ou cristal de Aether",
	 xp = 180, reward = "default:diamond 1",
	 check = function(p)
		local inv = p:get_inventory()
		return inv:contains_item("main", "default:gold_lump")
			or inv:contains_item("main", "default:diamond")
			or inv:contains_item("main", "apocalipse_magico:fragmento_cristal")
	 end,
	 progress = function() return "quanto mais fundo, mais raro" end},
	{title = "Capitulo 7 - Lenda de Aether", desc = "Coloque 200 blocos e alcance o nivel 5",
	 xp = 250, reward = "apocalipse_magico:cajado_meteoro",
	 check = function(p, st) return st.placed >= 200 and level_from_xp(st.xp) >= 5 end,
	 progress = function(p, st)
		return math.min(st.placed, 200) .. "/200 blocos, nivel " .. level_from_xp(st.xp) .. "/5"
	 end},
}

local hud = {}

local function stats(player)
	local meta = player:get_meta()
	return {
		xp = meta:get_int("indie_xp"),
		hunger = get_int(player, "indie_hunger", 20),
		dug_tree = meta:get_int("indie_dug_tree"),
		placed = meta:get_int("indie_placed"),
		min_y = get_int(player, "indie_min_y", 9999),
		mission = get_int(player, "indie_mission", 1),
	}
end

local function update_hud(player)
	local name = player:get_player_name()
	local st = stats(player)
	local m = missions[st.mission]
	local text
	if m then
		text = m.title .. "\n" .. m.desc .. " (" .. m.progress(player, st) .. ")"
			.. "\nNivel " .. level_from_xp(st.xp) .. " - XP " .. st.xp
			.. "   [F9 minimapa - /missoes]"
	else
		text = "A lenda de Aether esta completa! Nivel " .. level_from_xp(st.xp)
			.. " - XP " .. st.xp .. "\nExplore as ruinas e domine a magia livremente."
	end
	if not hud[name] then
		hud[name] = {
			text = player:hud_add({
				type = "text", position = {x = 0.01, y = 0.02},
				offset = {x = 8, y = 8}, alignment = {x = 1, y = 1},
				number = 0xFFF2CC, text = text, z_index = 10,
			}),
			hunger = player:hud_add({
				type = "statbar", position = {x = 0.5, y = 1},
				offset = {x = 10, y = -110}, size = {x = 24, y = 24},
				text = "indie_hunger.png", number = st.hunger, item = 20,
			}),
		}
	else
		player:hud_change(hud[name].text, "text", text)
		player:hud_change(hud[name].hunger, "number", st.hunger)
	end
end

local function add_xp(player, amount)
	local meta = player:get_meta()
	local before = level_from_xp(meta:get_int("indie_xp"))
	meta:set_int("indie_xp", meta:get_int("indie_xp") + amount)
	local after = level_from_xp(meta:get_int("indie_xp"))
	if after > before then
		minetest.chat_send_player(player:get_player_name(),
			"*** Voce subiu para o nivel " .. after .. "! ***")
	end
end

local function check_mission(player)
	local st = stats(player)
	local m = missions[st.mission]
	if m and m.check(player, st) then
		local meta = player:get_meta()
		meta:set_int("indie_mission", st.mission + 1)
		add_xp(player, m.xp)
		if m.reward then
			local left = player:get_inventory():add_item("main", m.reward)
			if not left:is_empty() then
				minetest.add_item(player:get_pos(), left)
			end
		end
		minetest.chat_send_player(player:get_player_name(),
			"Capitulo concluido: " .. m.title .. " (+" .. m.xp .. " XP)")
	end
	update_hud(player)
end

minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	if meta:get_int("indie_got_kit") == 0 then
		meta:set_int("indie_got_kit", 1)
		meta:set_int("indie_hunger", 20)
		meta:set_int("indie_mission", 1)
		local inv = player:get_inventory()
		inv:add_item("main", "map:mapping_kit")
		inv:add_item("main", "default:torch 8")
		inv:add_item("main", "default:apple 3")
		minetest.after(1, function()
			if player:is_valid() then
				minetest.chat_send_player(player:get_player_name(),
					"Bem-vindo a Cinzas de Aether! Mundo infinito por chunks, "
					.. "com ruinas, cavernas, cristais e espectros. Siga os capitulos no canto da tela, "
					.. "aperte F9 para o minimapa e digite /missoes para ver tudo.")
			end
		end)
	end
	update_hud(player)
end)

minetest.register_on_leaveplayer(function(player)
	hud[player:get_player_name()] = nil
end)

minetest.register_on_dignode(function(pos, oldnode, digger)
	if digger and digger:is_player() then
		if oldnode.name == "default:tree" or oldnode.name == "default:jungletree"
				or oldnode.name == "default:pine_tree" or oldnode.name == "default:acacia_tree"
				or oldnode.name == "default:aspen_tree" then
			local meta = digger:get_meta()
			meta:set_int("indie_dug_tree", meta:get_int("indie_dug_tree") + 1)
		end
		check_mission(digger)
	end
end)

minetest.register_on_placenode(function(pos, newnode, placer)
	if placer and placer:is_player() then
		local meta = placer:get_meta()
		meta:set_int("indie_placed", meta:get_int("indie_placed") + 1)
		check_mission(placer)
	end
end)

for item, points in pairs(foods) do
	local def = minetest.registered_items[item]
	if def and def.on_use then
		local old_on_use = def.on_use
		minetest.override_item(item, {
			on_use = function(itemstack, user, pointed)
				local result = old_on_use(itemstack, user, pointed)
				if user and user:is_player() then
					local meta = user:get_meta()
					local hunger = math.min(20, get_int(user, "indie_hunger", 20) + points)
					meta:set_int("indie_hunger", hunger)
					update_hud(user)
				end
				return result
			end,
		})
	end
end

local timer = 0
minetest.register_globalstep(function(dtime)
	timer = timer + dtime
	if timer < 2 then return end
	timer = 0
	for _, player in ipairs(minetest.get_connected_players()) do
		local meta = player:get_meta()
		local y = math.floor(player:get_pos().y)
		if y < get_int(player, "indie_min_y", 9999) then
			meta:set_int("indie_min_y", y)
		end
		-- Fome cai devagar (1 ponto a cada ~90 segundos de jogo)
		local tick = meta:get_int("indie_hunger_tick") + 1
		if tick >= 45 then
			tick = 0
			local hunger = math.max(0, get_int(player, "indie_hunger", 20) - 1)
			meta:set_int("indie_hunger", hunger)
			if hunger == 0 and player:get_hp() > 1 then
				player:set_hp(player:get_hp() - 1)
				minetest.chat_send_player(player:get_player_name(),
					"Voce esta com fome! Coma uma maca, pao ou frutas.")
			elseif hunger >= 18 and player:get_hp() > 0 and player:get_hp() < 20 then
				player:set_hp(player:get_hp() + 1)
			end
		end
		meta:set_int("indie_hunger_tick", tick)
		check_mission(player)
	end
end)

minetest.register_chatcommand("missoes", {
	description = "Mostra as missoes e seu progresso",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jogador nao encontrado." end
		local st = stats(player)
		local lines = {"Nivel " .. level_from_xp(st.xp) .. " - XP " .. st.xp
			.. " - Fome " .. st.hunger .. "/20", ""}
		for i, m in ipairs(missions) do
			local mark = i < st.mission and "[OK]" or (i == st.mission and "[ATUAL]" or "[ ]")
			lines[#lines + 1] = mark .. " " .. m.title .. ": " .. m.desc
				.. " (+" .. m.xp .. " XP)"
		end
		lines[#lines + 1] = ""
		lines[#lines + 1] = "Controles: WASD anda, mouse olha, clique esquerdo quebra,"
		lines[#lines + 1] = "clique direito coloca/usa, E inventario, F9 minimapa, Shift corre."
		local form = "formspec_version[4]size[11,8]"
			.. "label[0.4,0.4;Capitulos de Cinzas de Aether]"
			.. "textarea[0.4,1.0;10.2,6.2;;;" .. minetest.formspec_escape(table.concat(lines, "\n")) .. "]"
			.. "button_exit[4.4,7.2;2.2,0.6;fechar;Fechar]"
		minetest.show_formspec(name, "indie_core:missoes", form)
		return true
	end,
})

minetest.log("action", "[indie_core] missoes, XP e fome carregados")
