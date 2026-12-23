-- Construções, vegetação e detalhes. O relevo fica em relief.luau. O norte é -Z.
local roblox = require("@lune/roblox")
local util = require("./util")
local relief = require("./relief")
local new, rgb, part = util.new, util.rgb, util.part
local V3, CF, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local M = Enum.Material
local H = relief.height

return function(GameData)
	local map = new("Folder", { Name = "Mapa" })
	local seed = 11
	local function rnd(a, b)
		seed = (seed * 16807) % 2147483647
		return a + (seed / 2147483647) * (b - a)
	end
	local function group(name, parent)
		return new("Model", { Name = name, Parent = parent or map })
	end
	local function rot(y)
		return CF.Angles(0, math.rad(y), 0)
	end
	local prop = { CollisionGroup = "Cenario" }
	local soft = { CanCollide = false, CanQuery = false, CanTouch = false }
	local UP = CF.Angles(0, 0, math.rad(90)) -- cilindro em pé
	local WOOD, DARK, RED = rgb(124, 82, 56), rgb(74, 50, 40), rgb(186, 52, 40)
	local PLASTER, STONE, GOLD = rgb(244, 234, 214), rgb(156, 150, 146), rgb(226, 182, 84)
	local function light(parent, color, range, brightness, shadows)
		return new("PointLight", { Color = color, Range = range, Brightness = brightness, Shadows = shadows == true, Parent = parent })
	end
	local function cylinder(parent, name, h, d, cf, color, material, extra)
		local e = { Shape = Enum.PartType.Cylinder }
		for k, v in extra or {} do
			e[k] = v
		end
		return part(parent, name, V3.new(h, d, d), cf * UP, color, material, e)
	end

	-- Limites invisíveis
	local limits, b = group("Limites"), GameData.BOUNDS
	for _, side in { -1, 1 } do
		part(limits, "Parede", V3.new(4, 260, b.zMax - b.zMin), CF.new(side * (b.x + 2), 90, (b.zMin + b.zMax) / 2), rgb(255, 255, 255), nil, { Transparency = 1 })
	end
	for _, z in { b.zMin - 2, b.zMax + 2 } do
		part(limits, "Parede", V3.new(b.x * 2 + 8, 260, 4), CF.new(0, 90, z), rgb(255, 255, 255), nil, { Transparency = 1 })
	end

	-- Telhado japonês: duas águas de telha, beiral curvado e cumeeira com pontas
	local function roof(m, cf, w, h, d, color)
		for _, side in { 0, 180 } do
			local s = cf * rot(side)
			part(m, "Telhado", V3.new(w, h, d / 2), s * CF.new(0, h / 2, d / 4) * rot(180), color, M.ClayRoofTiles, { Class = "WedgePart" })
			part(m, "Aba", V3.new(w + 2, 0.5, 4.5), s * CF.new(0, 0.35, d / 2 + 1.4) * CF.Angles(math.rad(8), 0, 0), color, M.ClayRoofTiles)
			part(m, "Beiral", V3.new(w + 2.4, 0.5, 0.6), s * CF.new(0, 0.25, d / 2 + 3.7), DARK, M.Wood)
			for x = -w / 2 + 1.5, w / 2 - 1, 3 do
				part(m, "Caibro", V3.new(0.45, 0.5, 4), s * CF.new(x, -0.2, d / 2 + 1.2), WOOD, M.Wood, soft)
			end
			for _, sx in { -1, 1 } do
				part(m, "Ponta", V3.new(2.6, 0.5, 2.6), s * CF.new(sx * (w / 2 + 1.4), 0.75, d / 2 + 3) * CF.Angles(math.rad(-14), 0, math.rad(sx * 16)), color, M.ClayRoofTiles, soft)
			end
			-- Oitão de reboco com viga
			part(m, "Oitao", V3.new(0.5, h * 0.78, d * 0.39), cf * CF.new(-(w / 2 + 0.1), h * 0.39, 0) * rot(side) * CF.new(0, 0, d * 0.195) * rot(180), PLASTER, M.Plaster, { Class = "WedgePart" })
			part(m, "Oitao", V3.new(0.5, h * 0.78, d * 0.39), cf * CF.new(w / 2 + 0.1, h * 0.39, 0) * rot(side) * CF.new(0, 0, d * 0.195) * rot(180), PLASTER, M.Plaster, { Class = "WedgePart" })
		end
		part(m, "Cumeeira", V3.new(w + 2, 1.1, 1.5), cf * CF.new(0, h + 0.1, 0), rgb(62, 56, 66), M.Slate)
		for _, sx in { -1, 1 } do
			part(m, "Remate", V3.new(1.4, 2.4, 1.8), cf * CF.new(sx * (w / 2 + 0.7), h + 0.8, 0) * CF.Angles(0, 0, math.rad(sx * -18)), rgb(62, 56, 66), M.Slate, soft)
			part(m, "Ouro", V3.new(0.3, 0.9, 0.9), cf * CF.new(sx * (w / 2 + 1.6), h + 0.5, 0), GOLD, M.Metal, soft)
		end
	end
	-- Janela de papel com grade
	local function shoji(m, cf, w, h)
		part(m, "Papel", V3.new(w, h, 0.25), cf, rgb(255, 226, 172), M.Neon, soft)
		part(m, "Moldura", V3.new(w + 0.7, 0.4, 0.5), cf * CF.new(0, h / 2, 0), DARK, M.Wood, soft)
		part(m, "Moldura", V3.new(w + 0.7, 0.4, 0.5), cf * CF.new(0, -h / 2, 0), DARK, M.Wood, soft)
		local n = math.max(2, math.floor(w / 1.2))
		for i = 0, n do
			part(m, "Ripa", V3.new(0.18, h, 0.4), cf * CF.new(-w / 2 + w * i / n, 0, 0), DARK, M.Wood, soft)
		end
		part(m, "Ripa", V3.new(w, 0.18, 0.4), cf, DARK, M.Wood, soft)
	end
	local function hanging(parent, at, s, color)
		local l = part(parent, "LanternaDePapel", V3.new(1.7 * s, 1.5 * s, 1.5 * s), CF.new(at) * UP, color, M.Neon, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false })
		for _, y in { 0.9, -0.9 } do
			cylinder(parent, "Aro", 0.2 * s, 1.1 * s, CF.new(at + V3.new(0, y * s, 0)), DARK, M.Wood, soft)
		end
		return l
	end

	local function house(x, z, angle, w, d, color, sign)
		local m = group("Casa")
		local cf = CF.new(x, H(x, z), z) * rot(angle)
		part(m, "Alicerce", V3.new(w + 6, 4, d + 6), cf * CF.new(0, -0.6, 0), STONE, M.Cobblestone)
		part(m, "Varanda", V3.new(w + 5, 0.4, d + 5), cf * CF.new(0, 1.6, 0), WOOD, M.WoodPlanks)
		part(m, "Degrau", V3.new(7, 0.9, 2.4), cf * CF.new(0, 0.45, -d / 2 - 4), STONE, M.Slate)
		part(m, "Parede", V3.new(w, 10, d), cf * CF.new(0, 6.8, 0), PLASTER, M.Plaster)
		part(m, "Rodape", V3.new(w + 0.3, 2.6, d + 0.3), cf * CF.new(0, 3.1, 0), WOOD, M.WoodPlanks)
		for _, sz in { -1, 1 } do
			for i = 0, 3 do
				part(m, "Coluna", V3.new(0.9, 10.2, 0.9), cf * CF.new(-w / 2 + w * i / 3, 6.8, sz * d / 2), DARK, M.Wood)
			end
			part(m, "Viga", V3.new(w + 1, 0.8, 1), cf * CF.new(0, 10, sz * d / 2), DARK, M.Wood)
		end
		for _, sx in { -1, 1 } do
			part(m, "Viga", V3.new(1, 0.8, d + 1), cf * CF.new(sx * w / 2, 10, 0), DARK, M.Wood)
			part(m, "Esteio", V3.new(0.7, 0.7, d * 0.9), cf * CF.new(sx * (w / 2 + 0.05), 6.8, 0) * CF.Angles(math.rad(26), 0, 0), DARK, M.Wood, soft)
			shoji(m, cf * CF.new(sx * w * 0.335, 6.6, -d / 2 - 0.2), w * 0.22, 3.8)
			hanging(m, (cf * CF.new(sx * w * 0.17, 8.3, -d / 2 - 2.4)).Position, 1, rgb(255, 120, 84))
		end
		part(m, "Porta", V3.new(5.4, 7, 0.4), cf * CF.new(0, 5.4, -d / 2 - 0.15), rgb(110, 68, 46), M.WoodPlanks)
		for i = -1, 1 do -- cortina noren
			part(m, "Noren", V3.new(1.8, 2.6, 0.12), cf * CF.new(i * 1.85, 8.1, -d / 2 - 0.75), sign, M.Fabric, soft)
		end
		light(part(m, "Brilho", V3.new(0.4, 0.4, 0.4), cf * CF.new(0, 7, -d / 2 - 3), rgb(255, 200, 130), M.Neon, { Transparency = 1, CanCollide = false }), rgb(255, 178, 100), 22, 1.2)
		roof(m, cf * CF.new(0, 11.8, 0), w + 5, 7.5, d + 5, color)
		return cf
	end
	local BLUE, BRICK, JADE = rgb(66, 88, 122), rgb(158, 70, 56), rgb(74, 112, 100)
	house(-72, 24, -90, 28, 20, BLUE, rgb(44, 70, 120))
	house(-70, 76, -115, 24, 18, BRICK, rgb(170, 50, 44))
	house(74, 66, 118, 26, 20, BLUE, rgb(60, 110, 96))
	house(78, 2, 90, 26, 20, BRICK, rgb(44, 70, 120))
	house(74, -62, 72, 24, 18, JADE, rgb(170, 50, 44))

	-- Salão do Mestre: pagode de três andares
	local dojo = group("SalaoDoMestre")
	part(dojo, "Base", V3.new(56, 5, 34), CF.new(0, 1, 96), STONE, M.Cobblestone)
	part(dojo, "Deque", V3.new(54, 0.6, 32), CF.new(0, 3.7, 96), WOOD, M.WoodPlanks)
	for i = 0, 3 do
		part(dojo, "Degrau", V3.new(18, 1, 2.2), CF.new(0, 0.5 + i, 71.5 + i * 2.1), STONE, M.Slate)
	end
	local y, w, d = 4, 40, 20
	for floor = 1, 3 do
		local hgt = floor == 1 and 12 or 8
		local base = CF.new(0, y, 97)
		part(dojo, "Parede", V3.new(w, hgt, d), base * CF.new(0, hgt / 2, 0), PLASTER, M.Plaster)
		part(dojo, "Lambril", V3.new(w + 0.3, 2.4, d + 0.3), base * CF.new(0, 1.2, 0), WOOD, M.WoodPlanks)
		for i = 0, 6 do
			for _, sz in { -1, 1 } do
				cylinder(dojo, "Coluna", hgt, 1.4, base * CF.new(-w / 2 + w * i / 6, hgt / 2, sz * (d / 2 + (floor == 1 and 3 or 0))), RED, M.Wood)
			end
			if i < 6 and i ~= 2 and i ~= 3 then
				shoji(dojo, base * CF.new(-w / 2 + w * (i + 0.5) / 6, hgt * 0.56, -d / 2 - 0.2), w / 6 - 2, hgt * 0.4)
			end
		end
		part(dojo, "Viga", V3.new(w + 3, 1, 1.2), base * CF.new(0, hgt - 0.6, -d / 2 - (floor == 1 and 3 or 0)), RED, M.Wood)
		y += hgt
		roof(dojo, CF.new(0, y, 97), w + 9, floor == 3 and 9 or 5.5, d + 12, BLUE)
		y += 4
		w, d = w - 11, d - 5
	end
	part(dojo, "Portao", V3.new(11, 9, 0.6), CF.new(0, 8.5, 86.7), rgb(110, 68, 46), M.WoodPlanks)
	for _, x in { -2.8, 2.8 } do
		cylinder(dojo, "Argola", 0.4, 1.4, CF.new(x, 8.5, 86.2) * CF.Angles(math.rad(90), 0, 0), GOLD, M.Metal, soft)
	end
	part(dojo, "Placa", V3.new(9, 3, 0.5), CF.new(0, 14.6, 83.4), DARK, M.Wood)
	part(dojo, "Letreiro", V3.new(8, 2.2, 0.2), CF.new(0, 14.6, 83.1), GOLD, M.Metal, soft)
	cylinder(dojo, "Mastro", 9, 0.5, CF.new(0, y + 7, 97), GOLD, M.Metal, soft)

	local function torii(x, z, s, color, ground)
		local m = group("Torii")
		local o = CF.new(x, ground or H(x, z), z)
		for _, side in { -1, 1 } do
			cylinder(m, "Pilar", 19 * s, 2 * s, o * CF.new(side * 9 * s, 8.5 * s, 0) * CF.Angles(0, 0, math.rad(side * 2)), color, M.Wood)
			cylinder(m, "Pe", 2.6 * s, 3.2 * s, o * CF.new(side * 9.2 * s, 0.8 * s, 0), rgb(54, 48, 54), M.Slate)
			part(m, "Curva", V3.new(7 * s, 1.5 * s, 2.8 * s), o * CF.new(side * 13 * s, 18.9 * s, 0) * CF.Angles(0, 0, math.rad(side * 9)), color, M.Wood)
			part(m, "CurvaTelha", V3.new(8 * s, 0.8 * s, 3.6 * s), o * CF.new(side * 13.1 * s, 20 * s, 0) * CF.Angles(0, 0, math.rad(side * 9)), rgb(54, 48, 54), M.Slate)
		end
		part(m, "Trave", V3.new(23 * s, 1.4 * s, 1.3 * s), o * CF.new(0, 13.5 * s, 0), color, M.Wood)
		part(m, "Topo", V3.new(20 * s, 1.5 * s, 2.8 * s), o * CF.new(0, 18.4 * s, 0), color, M.Wood)
		part(m, "Telha", V3.new(20.4 * s, 0.8 * s, 3.6 * s), o * CF.new(0, 19.5 * s, 0), rgb(54, 48, 54), M.Slate)
		part(m, "Placa", V3.new(3 * s, 3.6 * s, 0.8 * s), o * CF.new(0, 16 * s, 0), DARK, M.Wood)
		part(m, "PlacaOuro", V3.new(2.2 * s, 2.8 * s, 1 * s), o * CF.new(0, 16 * s, 0), GOLD, M.Metal)
		for i = -3, 3 do -- corda sagrada
			part(m, "Corda", V3.new(2.6 * s, 0.6 * s, 0.6 * s), o * CF.new(i * 2.4 * s, (12.4 - (9 - i * i) * 0.12) * s, 0) * CF.Angles(0, 0, math.rad(i * 5)), rgb(226, 204, 150), M.Fabric, soft)
			if i % 2 == 0 then
				part(m, "Papel", V3.new(0.7 * s, 1.8 * s, 0.1), o * CF.new(i * 2.4 * s, (11 - (9 - i * i) * 0.12) * s, 0) * CF.Angles(0, 0, 0.12), rgb(255, 255, 250), M.Fabric, soft)
			end
		end
	end
	torii(0, -112, 1.25, RED)
	torii(0, -326, 1.15, rgb(150, 46, 40))
	torii(0, -600, 1.3, rgb(92, 70, 84))
	torii(0, -668, 1.6, rgb(60, 48, 62))

	-- Muro da vila
	for _, side in { -1, 1 } do
		local m = group("Muro")
		for i = 0, 4 do
			local x = side * (26 + i * 21)
			local g = H(x, -112)
			part(m, "Pedra", V3.new(21, 6, 3.4), CF.new(x, g + 0.6, -112), STONE, M.Cobblestone)
			part(m, "Reboco", V3.new(21, 5, 2.6), CF.new(x, g + 6, -112), PLASTER, M.Plaster)
			part(m, "Pilastra", V3.new(1.6, 10, 3.8), CF.new(x - side * 10.5, g + 4.5, -112), DARK, M.Wood)
			for _, s in { 0, 180 } do
				part(m, "Telha", V3.new(21.6, 1.8, 2.8), CF.new(x, g + 9.4, -112) * rot(s) * CF.new(0, 0, 1.4) * rot(180), BLUE, M.ClayRoofTiles, { Class = "WedgePart" })
			end
		end
	end

	-- Ponte vermelha em arco sobre o rio
	local bridge = group("Ponte")
	local n, z0, z1 = 14, -126, -176
	local function arch(t)
		return 0.35 + 5 * math.sin(math.pi * t)
	end
	for i = 0, n - 1 do
		local a = V3.new(0, arch(i / n), z0 + (z1 - z0) * i / n)
		local c = V3.new(0, arch((i + 1) / n), z0 + (z1 - z0) * (i + 1) / n)
		local cf, len = CF.lookAt((a + c) / 2, c), (c - a).Magnitude
		part(bridge, "Tabuado", V3.new(15, 0.7, len + 0.15), cf, WOOD, M.WoodPlanks)
		for _, side in { -1, 1 } do
			part(bridge, "Longarina", V3.new(1, 1.6, len + 0.2), cf * CF.new(side * 7.4, -0.6, 0), RED, M.Wood)
			part(bridge, "Corrimao", V3.new(0.7, 0.7, len + 0.2), cf * CF.new(side * 7.3, 4, 0), RED, M.Wood)
			part(bridge, "Travessa", V3.new(0.4, 0.5, len + 0.2), cf * CF.new(side * 7.3, 2.2, 0), RED, M.Wood)
			if i % 2 == 0 then
				part(bridge, "Balaustre", V3.new(0.9, 4.8, 0.9), CF.new(a) * CF.new(side * 7.3, 2.2, 0), RED, M.Wood)
				part(bridge, "Remate", V3.new(1.2, 0.8, 1.2), CF.new(a) * CF.new(side * 7.3, 5, 0), GOLD, M.Metal, soft)
			end
			if i == 4 or i == 10 then
				cylinder(bridge, "Estaca", 18, 1.6, CF.new(side * 6.5, a.Y - 9, a.Z), DARK, M.Wood)
			end
		end
	end

	-- Cachoeira na nascente do rio
	local falls = group("Cachoeira")
	local fz = relief.riverZ(-142)
	for i = -2, 2 do
		local f = part(falls, "Queda", V3.new(1.4, 58, 7), CF.new(-143 + math.abs(i) * 0.7, 25, fz + i * 6.4), rgb(176, 226, 246), M.Glass, { Transparency = 0.25, CanCollide = false })
		new("ParticleEmitter", {
			Name = "Espuma", Color = roblox.ColorSequence.new(rgb(240, 250, 255), rgb(200, 232, 250)), Size = roblox.NumberSequence.new(4, 9), Transparency = roblox.NumberSequence.new(0.55, 1),
			Rate = 14, Lifetime = roblox.NumberRange.new(1.2, 2), Speed = roblox.NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Bottom, Acceleration = V3.new(3, -26, 0), Parent = f,
		})
	end
	for i = 1, 12 do
		local r = rnd(5, 11)
		part(falls, "Rocha", V3.new(r, r * 0.8, r), CF.new(-136 + rnd(-3, 8), -3 + rnd(0, 2), fz + (i % 2 == 0 and 1 or -1) * rnd(16, 24)) * CF.Angles(rnd(0, 3), rnd(0, 3), 0), rgb(120, 120, 126), M.Slate, prop)
	end

	-- Tenda da Mirei
	local shop = group("LojaDaMirei")
	part(shop, "Piso", V3.new(17, 0.5, 14), CF.new(34, 0.2, 22), WOOD, M.WoodPlanks)
	part(shop, "Balcao", V3.new(14, 3.2, 2.6), CF.new(34, 1.9, 17.5), rgb(150, 100, 66), M.WoodPlanks)
	part(shop, "Tampo", V3.new(15, 0.4, 3.4), CF.new(34, 3.6, 17.5), DARK, M.Wood)
	for _, x in { 26.6, 41.4 } do
		for _, z in { 16, 28.5 } do
			cylinder(shop, "Poste", 12, 0.8, CF.new(x, 6, z), DARK, M.Wood)
		end
	end
	for i = 0, 7 do
		local c = i % 2 == 0 and rgb(200, 62, 48) or rgb(248, 236, 212)
		part(shop, "Toldo", V3.new(2.15, 0.35, 17), CF.new(26.5 + i * 2.15, 11.8, 21.6) * CF.Angles(math.rad(-9), 0, 0), c, M.Fabric)
		part(shop, "Franja", V3.new(2.1, 1.5, 0.25), CF.new(26.5 + i * 2.15, 9.8, 13.2), c, M.Fabric, soft)
	end
	part(shop, "Fundo", V3.new(15, 9, 0.5), CF.new(34, 4.7, 28.6), rgb(126, 82, 58), M.WoodPlanks)
	for i, sy in { 4, 6.6 } do
		part(shop, "Prateleira", V3.new(13, 0.35, 1.8), CF.new(34, sy, 27.6), DARK, M.Wood)
		for k = 0, 5 do
			local c = ({ rgb(230, 66, 72), rgb(70, 146, 255), rgb(110, 214, 130), rgb(244, 190, 80) })[(k + i) % 4 + 1]
			cylinder(shop, "Frasco", 1.1, 0.9, CF.new(28.7 + k * 2.1, sy + 0.72, 27.6), c, M.Glass, { CanCollide = false, Transparency = 0.15 })
			cylinder(shop, "Rolha", 0.4, 0.4, CF.new(28.7 + k * 2.1, sy + 1.45, 27.6), WOOD, M.Wood, soft)
		end
	end
	for i, c in { rgb(230, 66, 72), rgb(70, 146, 255), rgb(230, 66, 72) } do
		cylinder(shop, "Pocao", 1.4, 1.1, CF.new(28.3 + i * 1.6, 4.5, 17.3), c, M.Glass, { CanCollide = false, Transparency = 0.1 })
	end
	part(shop, "Espada", V3.new(4.4, 0.12, 0.35), CF.new(38, 3.9, 17.3) * rot(12), rgb(190, 214, 240), M.Metal, soft)
	light(hanging(shop, V3.new(34, 9.2, 20), 1.5, rgb(255, 196, 120)), rgb(255, 190, 120), 24, 1.6)

	-- Fonte com o cristal
	local fountain = group("Fonte")
	cylinder(fountain, "Borda", 2.4, 19, CF.new(0, 0.8, -14), STONE, M.Cobblestone)
	cylinder(fountain, "Aro", 0.5, 20, CF.new(0, 2.1, -14), rgb(110, 104, 110), M.Slate)
	cylinder(fountain, "Agua", 0.3, 16.5, CF.new(0, 2.3, -14), rgb(96, 190, 226), M.Glass, { Transparency = 0.15 })
	cylinder(fountain, "Pedestal", 5, 4, CF.new(0, 3, -14), STONE, M.Slate)
	cylinder(fountain, "Prato", 0.8, 7, CF.new(0, 5.7, -14), rgb(110, 104, 110), M.Slate)
	for i, c in { { 0, 10.4, 0, 2, 7 }, { 1.5, 8.6, 0.5, 1.2, 4 }, { -1.3, 8.4, -0.7, 1.1, 3.6 } } do
		local cr = part(fountain, "Cristal", V3.new(c[4], c[5], c[4]), CF.new(c[1], c[2], -14 + c[3]) * CF.Angles(c[3] * 0.4, 0.7 + i, -c[1] * 0.2), rgb(120, 224, 255), M.Neon, soft)
		if i == 1 then
			light(cr, rgb(120, 224, 255), 34, 2)
		end
	end

	-- Área de treino
	local dojoYard = group("PatioDeTreino")
	part(dojoYard, "Tatame", V3.new(44, 1.2, 34), CF.new(-52, -0.15, -30), rgb(176, 180, 112), M.Fabric)
	for i = 0, 3 do
		part(dojoYard, "Linha", V3.new(0.5, 1.24, 34), CF.new(-52 - 21.8 + i * 14.5, -0.15, -30), rgb(60, 70, 50), M.Fabric)
	end
	for _, x in { -72, -32 } do
		for i = 0, 2 do
			cylinder(dojoYard, "Mourao", 5, 1, CF.new(x, 2, -45 + i * 15), DARK, M.Wood)
		end
		part(dojoYard, "Corda", V3.new(0.35, 0.35, 30), CF.new(x, 3.8, -30), rgb(226, 204, 150), M.Fabric, soft)
	end
	part(dojoYard, "Suporte", V3.new(8, 0.5, 1), CF.new(-52, 3.4, -46), DARK, M.Wood)
	for i = -1, 1 do
		part(dojoYard, "Lanca", V3.new(0.3, 9, 0.3), CF.new(-52 + i * 2.4, 4.4, -45.6) * CF.Angles(0.12, 0, 0), WOOD, M.Wood, soft)
		part(dojoYard, "Ponta", V3.new(0.5, 1.4, 0.2), CF.new(-52 + i * 2.4, 9.4, -45), rgb(210, 216, 226), M.Metal, soft)
	end

	-- Postes com lanternas de papel e varais na praça
	local lamps = group("Lanternas")
	local function lamp(x, z)
		local g = H(x, z)
		part(lamps, "Base", V3.new(2, 1.4, 2), CF.new(x, g + 0.3, z), STONE, M.Slate, prop)
		part(lamps, "Poste", V3.new(0.7, 10, 0.7), CF.new(x, g + 5, z), DARK, M.Wood, prop)
		local s = x > 0 and -1 or 1
		part(lamps, "Braco", V3.new(3.4, 0.5, 0.5), CF.new(x + s * 1.4, g + 9.4, z), DARK, M.Wood, soft)
		light(hanging(lamps, V3.new(x + s * 2.5, g + 7.9, z), 1.2, rgb(255, 184, 104)), rgb(255, 178, 100), 28, 1.5)
	end
	for _, p in { { -11, 66 }, { 11, 66 }, { -11, -40 }, { 11, -40 }, { -11, -84 }, { 11, -84 }, { -12, -186 }, { 12, -186 }, { 6, -240 }, { 24, -302 }, { -30, -376 }, { 22, -440 }, { -8, -470 }, { 14, -545 }, { -14, -580 }, { 64, -526 } } do
		lamp(p[1], p[2])
	end
	local function string(a, c)
		for i = 0, 8 do
			local t = i / 8
			local p = a:Lerp(c, t) - V3.new(0, math.sin(t * math.pi) * 4, 0)
			if i < 8 then
				local t2 = (i + 1) / 8
				local q = a:Lerp(c, t2) - V3.new(0, math.sin(t2 * math.pi) * 4, 0)
				part(lamps, "Fio", V3.new(0.12, 0.12, (q - p).Magnitude), CF.lookAt((p + q) / 2, q), DARK, M.Fabric, soft)
			end
			if i > 0 and i < 8 then
				hanging(lamps, p - V3.new(0, 1.1, 0), 0.8, i % 2 == 0 and rgb(255, 110, 84) or rgb(255, 206, 128))
			end
		end
	end
	for _, p in { { -31, 38 }, { 31, 40 }, { 31, -8 }, { -31, -8 } } do
		cylinder(lamps, "Mastro", 19, 0.9, CF.new(p[1], 9, p[2]), RED, M.Wood)
	end
	string(V3.new(-31, 18, 38), V3.new(31, 18, 40))
	string(V3.new(31, 18, 40), V3.new(31, 18, -8))
	string(V3.new(31, 18, -8), V3.new(-31, 18, -8))
	string(V3.new(-31, 18, -8), V3.new(-31, 18, 38))
	-- Estandartes
	for i, p in { { -20, -100 }, { 20, -100 }, { -18, 74 }, { 18, 74 } } do
		cylinder(lamps, "Haste", 18, 0.5, CF.new(p[1], 9, p[2]), WOOD, M.Wood, prop)
		part(lamps, "Estandarte", V3.new(3.4, 12, 0.15), CF.new(p[1] + 1.9, 11, p[2]), i % 2 == 0 and rgb(186, 46, 44) or rgb(48, 74, 124), M.Fabric, soft)
		cylinder(lamps, "Emblema", 0.3, 2.2, CF.new(p[1] + 1.9, 13, p[2]) * CF.Angles(math.rad(90), 0, 0), rgb(250, 240, 220), M.Fabric, soft)
	end

	-- Barris, caixas e carroça
	local props = group("Objetos")
	local function barrel(x, z)
		local g = H(x, z)
		cylinder(props, "Barril", 3.4, 2.6, CF.new(x, g + 1.7, z), rgb(140, 92, 60), M.WoodPlanks, prop)
		for _, dy in { 0.8, 2.6 } do
			cylinder(props, "Aro", 0.3, 2.75, CF.new(x, g + dy, z), rgb(80, 78, 84), M.Metal, soft)
		end
	end
	local function crate(x, z, s, a)
		local g = H(x, z)
		local cf = CF.new(x, g + s / 2, z) * rot(a)
		part(props, "Caixa", V3.new(s, s, s), cf, rgb(168, 118, 76), M.WoodPlanks, prop)
		for _, k in { -1, 1 } do
			part(props, "Reforco", V3.new(s + 0.2, 0.4, s + 0.2), cf * CF.new(0, k * (s / 2 - 0.2), 0), DARK, M.Wood, soft)
		end
	end
	for _, p in { { 45, 18 }, { 46, 22 }, { -54, 36 }, { 58, -46 }, { -56, 62 }, { 60, 50 } } do
		barrel(p[1], p[2])
	end
	for _, p in { { 45, 26, 3.4, 15 }, { -54, 12, 3, 30 }, { -53, 16, 2.4, 60 }, { 60, 18, 3.2, 10 }, { 58, -52, 2.8, 40 }, { 24, -48, 3, 20 } } do
		crate(p[1], p[2], p[3], p[4])
	end

	-- Vegetação
	local trees = group("Arvores")
	local function branch(m, a, c, t, color)
		part(m, "Galho", V3.new(t, t, (c - a).Magnitude + t * 0.4), CF.lookAt((a + c) / 2, c), color, M.Wood, prop)
	end
	local function sakura(x, z, s)
		local m = group("Cerejeira", trees)
		local o = V3.new(x, H(x, z) - 0.6, z)
		local bark, a0 = rgb(92, 64, 58), rnd(0, 6)
		local top = o + V3.new(rnd(-1.5, 1.5), 8, rnd(-1.5, 1.5)) * s
		branch(m, o, top, 1.9 * s, bark)
		local pinks = { rgb(255, 170, 200), rgb(255, 196, 216), rgb(246, 148, 186), rgb(255, 214, 228) }
		for i = 0, 4 do
			local ang = a0 + i * 1.257
			local tip = top + V3.new(math.cos(ang) * rnd(4, 6), rnd(1.5, 4.5), math.sin(ang) * rnd(4, 6)) * s
			branch(m, top - V3.new(0, 1, 0) * s, tip, 0.8 * s, bark)
			for k = 1, 4 do
				local r = rnd(3.2, 5) * s
				part(m, "Flores", V3.new(r, r * 0.72, r), CF.new(tip + V3.new(rnd(-2.8, 2.8), rnd(-0.6, 2.8), rnd(-2.8, 2.8)) * s) * CF.Angles(rnd(-0.5, 0.5), rnd(0, 3), rnd(-0.5, 0.5)), pinks[(i + k) % 4 + 1], M.LeafyGrass, soft)
			end
		end
		local crown = part(m, "Flores", V3.new(6 * s, 4.4 * s, 6 * s), CF.new(top + V3.new(0, 4.4, 0) * s) * CF.Angles(0.2, rnd(0, 3), 0.15), pinks[2], M.LeafyGrass, soft)
		new("ParticleEmitter", {
			Name = "Petalas", Color = roblox.ColorSequence.new(rgb(255, 190, 214), rgb(255, 214, 228)), Size = roblox.NumberSequence.new(0.3, 0.3), Rate = 3,
			Lifetime = roblox.NumberRange.new(5, 8), Speed = roblox.NumberRange.new(0.5, 1.5), Acceleration = V3.new(0.8, -1.1, 0.3),
			Rotation = roblox.NumberRange.new(0, 360), RotSpeed = roblox.NumberRange.new(-90, 90), Parent = crown,
		})
		-- pétalas no chão
		for _ = 1, 5 do
			local px, pz = x + rnd(-8, 8) * s, z + rnd(-8, 8) * s
			local r = rnd(1.5, 3.5)
			cylinder(m, "PetalasNoChao", 0.1, r, CF.new(px, H(px, pz) + 0.08, pz), pinks[1], M.LeafyGrass, soft)
		end
	end
	for _, t in { { -46, 52, 1.1 }, { 47, 46, 1.1 }, { -96, 50, 1.4 }, { 100, 34, 1.4 }, { -98, -8, 1.2 }, { -26, -66, 1.3 }, { 36, -86, 1.2 }, { -86, -82, 1.5 }, { 102, -34, 1.2 }, { 42, 92, 1.3 }, { -42, 94, 1.3 }, { -98, 100, 1.4 }, { 96, 96, 1.4 }, { 50, -28, 1.1 }, { -44, -198, 1.2 }, { 46, -206, 1.3 }, { -80, -210, 1.4 }, { 86, -250, 1.4 }, { -30, -262, 1.1 }, { 60, -288, 1.2 }, { -90, -280, 1.4 }, { 28, -136, 1 }, { -30, -172, 1 } } do
		sakura(t[1], t[2], t[3])
	end
	-- Pinheiro: pirâmides feitas de quatro cantos
	local function pine(x, z, s, simple)
		local m = group("Pinheiro", trees)
		local o = CF.new(x, H(x, z) - 0.8, z) * rot(rnd(0, 90))
		cylinder(m, "Tronco", 11 * s, 1.7 * s, o * CF.new(0, 5.5 * s, 0), rgb(84, 62, 52), M.Wood, prop)
		local shade, layers = rnd(-8, 14), simple and 3 or 4
		for i = 0, layers - 1 do
			local r = (7.2 - i * (simple and 1.9 or 1.45)) * s
			local c = rgb(44 + shade + i * 9, 92 + shade + i * 11, 66 + i * 6)
			for q = 0, 3 do
				part(m, "Copa", V3.new(r, 6.4 * s, r), o * CF.new(0, (7.6 + i * 3.9) * s, 0) * rot(q * 90 + i * 28) * CF.new(-r / 2, 0, r / 2), c, M.LeafyGrass, { Class = "CornerWedgePart", CanCollide = false, CanQuery = false, CanTouch = false })
			end
		end
	end
	local function clear(x, z)
		if relief.pathDistance(x, z) < 15 or H(x, z) < relief.water(x, z) + 1.5 then
			return false
		end
		for _, s in GameData.Spawns do
			if math.abs(s[3] - x) < 9 and math.abs(s[4] - z) < 9 then
				return false
			end
		end
		return (x - 84) ^ 2 + (z + 556) ^ 2 > 34 ^ 2
	end
	local placed = {}
	local function spaced(x, z, gap)
		for _, p in placed do
			if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < gap * gap then
				return false
			end
		end
		table.insert(placed, { x, z })
		return true
	end
	local count, tries = 0, 0
	while count < 95 and tries < 4000 do
		tries += 1
		local x, z = rnd(-120, 120), rnd(-618, -334)
		if clear(x, z) and spaced(x, z, 13) then
			pine(x, z, rnd(0.95, 1.7))
			count += 1
		end
	end
	-- Encostas arborizadas
	count = 0
	while count < 90 do
		local side = rnd(0, 1) < 0.5 and -1 or 1
		local x, z = side * rnd(124, 178), rnd(-620, 120)
		local slope = math.abs(H(x + 4, z) - H(x - 4, z)) / 8
		if slope < 1.5 and H(x, z) < 66 and H(x, z) > 2 and spaced(x, z, 11) then
			pine(x, z, rnd(1.1, 2), true)
		end
		count += 1
	end

	-- Pedras, arbustos, flores, cogumelos, bambu
	local details = group("Detalhes")
	local function rock(x, z, r, c)
		for i = 1, 3 do
			local k = r * (1.2 - i * 0.25)
			local px, pz = x + rnd(-r, r) * 0.6 * (i - 1), z + rnd(-r, r) * 0.6 * (i - 1)
			part(details, "Pedra", V3.new(k * 1.3, k, k * 1.1), CF.new(px, H(px, pz) + k * 0.2, pz) * CF.Angles(rnd(0, 0.8), rnd(0, 6), rnd(0, 0.8)), c, i == 1 and M.Rock or M.Slate, prop)
		end
	end
	for _ = 1, 130 do
		local x, z = rnd(-120, 120), rnd(-630, 108)
		if clear(x, z) and not (z > -70 and math.abs(x) < 52) and not (z > -110 and math.abs(x) > 54 and math.abs(x) < 96) then
			local kind = rnd(0, 1)
			if kind < 0.35 then
				rock(x, z, rnd(2, 5.5), rgb(142, 140, 144))
			elseif kind < 0.62 then
				local c = z < -322 and rgb(62, 110, 72) or rgb(104, 160, 82)
				for _ = 1, 3 do
					local r = rnd(2.4, 4)
					local px, pz = x + rnd(-2, 2), z + rnd(-2, 2)
					part(details, "Arbusto", V3.new(r, r * 0.8, r), CF.new(px, H(px, pz) + r * 0.25, pz) * CF.Angles(rnd(-0.4, 0.4), rnd(0, 3), rnd(-0.4, 0.4)), c, M.LeafyGrass, soft)
				end
			elseif z < -322 then
				for _ = 1, 3 do
					local px, pz, h = x + rnd(-1.6, 1.6), z + rnd(-1.6, 1.6), rnd(0.8, 1.8)
					cylinder(details, "Talo", h, 0.35, CF.new(px, H(px, pz) + h / 2, pz), rgb(236, 226, 206), nil, soft)
					cylinder(details, "Chapeu", 0.4, h * 1.1, CF.new(px, H(px, pz) + h, pz), rgb(120, 220, 230), M.Neon, soft)
				end
			else
				local c = ({ rgb(255, 208, 92), rgb(236, 104, 128), rgb(178, 148, 255) })[math.floor(rnd(1, 3.99))]
				for _ = 1, 6 do
					local px, pz = x + rnd(-2.6, 2.6), z + rnd(-2.6, 2.6)
					local g = H(px, pz)
					part(details, "Flor", V3.new(0.8, 0.25, 0.8), CF.new(px, g + 1.3, pz) * CF.Angles(rnd(-0.4, 0.4), rnd(0, 6), rnd(-0.4, 0.4)), c, M.Fabric, soft)
					part(details, "Caule", V3.new(0.14, 1.4, 0.14), CF.new(px, g + 0.6, pz), rgb(80, 130, 64), nil, soft)
				end
			end
		end
	end
	for _, c in { { -60, -92 }, { 60, 88 }, { -104, 20 }, { 104, 64 } } do
		for _ = 1, 9 do
			local x, z, h = c[1] + rnd(-5, 5), c[2] + rnd(-5, 5), rnd(16, 25)
			local cf = CF.new(x, H(x, z) + h / 2 - 1, z) * CF.Angles(rnd(-0.07, 0.07), 0, rnd(-0.07, 0.07))
			cylinder(details, "Bambu", h, 0.8, cf, rgb(122, 164, 78), M.Wood, prop)
			for k = 0, 2 do
				part(details, "FolhasDeBambu", V3.new(4.5, 0.3, 1.6), cf * CF.new(0, h * (0.28 + k * 0.1), 0) * CF.Angles(0.3, rnd(0, 6), 0.35), rgb(134, 188, 88), M.LeafyGrass, soft)
			end
		end
	end
	-- Vitórias-régias no lago
	local L = relief.LAKE
	for i = 1, 14 do
		local a, r = rnd(0, 6.28), rnd(4, 20)
		local p = V3.new(L.x + math.cos(a) * r, L.level - 1.85, L.z + math.sin(a) * r)
		cylinder(details, "VitoriaRegia", 0.15, rnd(2, 4), CF.new(p), rgb(84, 150, 84), M.LeafyGrass, soft)
		if i % 3 == 0 then
			part(details, "Lotus", V3.new(1, 0.8, 1), CF.new(p + V3.new(0, 0.5, 0)) * CF.Angles(0.5, i, 0.5), rgb(255, 176, 208), M.Fabric, soft)
		end
	end

	-- Acampamento da clareira
	local camp = group("Acampamento")
	local o = CF.new(96, H(96, -562), -562)
	for i = 0, 5 do
		cylinder(camp, "Lenha", 4, 0.9, o * rot(i * 60) * CF.new(0, 0.7, 1.4) * CF.Angles(math.rad(62), 0, 0), rgb(90, 62, 48), M.Wood, soft)
		part(camp, "Pedra", V3.new(1.5, 1.2, 1.5), o * rot(i * 60 + 30) * CF.new(0, 0.3, 3.4) * CF.Angles(0.4, i, 0.3), STONE, M.Rock, soft)
	end
	local fire = part(camp, "Fogo", V3.new(1.4, 1.4, 1.4), o * CF.new(0, 1.4, 0) * CF.Angles(0.6, 0.6, 0), rgb(255, 140, 50), M.Neon, soft)
	new("Fire", { Size = 8, Heat = 9, Parent = fire })
	light(fire, rgb(255, 150, 70), 40, 2.4, true)
	for _, t in { { 108, -548, 60 }, { 104, -582, 140 } } do
		local cf = CF.new(t[1], H(t[1], t[2]), t[2]) * rot(t[3])
		for _, side in { -1, 1 } do
			part(camp, "Barraca", V3.new(10, 0.3, 8), cf * CF.new(0, 3.1, side * 2.4) * CF.Angles(math.rad(side * 52), 0, 0), rgb(150, 128, 96), M.Fabric)
		end
		cylinder(camp, "Haste", 11, 0.4, cf * CF.new(0, 6.3, 0) * CF.Angles(0, 0, math.rad(90)), DARK, M.Wood, soft)
	end

	-- Templo e arena
	local temple, T = group("Templo"), relief.TEMPLE
	local a = GameData.Marks.arena
	local TS, TD = rgb(148, 140, 154), rgb(100, 92, 110)
	cylinder(temple, "Arena", 8, 128, CF.new(a.X, T, a.Z), TS, M.Limestone)
	cylinder(temple, "Borda", 3, 132, CF.new(a.X, T + 0.9, a.Z), TD, M.Basalt)
	part(temple, "Rampa", V3.new(30, 4.05, 20), CF.new(0, T + 2.02, a.Z + 71) * rot(180), TS, M.Cobblestone, { Class = "WedgePart" })
	for _, side in { -1, 1 } do
		part(temple, "Mureta", V3.new(3, 6, 20), CF.new(side * 16.5, T + 2.4, a.Z + 72), TD, M.Basalt)
	end
	for i, r in { 104, 96, 58, 52, 20 } do
		cylinder(temple, "Anel", 8 + i * 0.12, r, CF.new(a.X, T, a.Z), i % 2 == 1 and rgb(120, 58, 58) or (i == 2 and rgb(166, 158, 170) or rgb(132, 124, 140)), i % 2 == 1 and M.Slate or M.Cobblestone)
	end
	for i = 0, 15 do
		part(temple, "Raio", V3.new(1, 0.2, 18), CF.new(a.X, T + 4.32, a.Z) * rot(i * 22.5) * CF.new(0, 0, 38), rgb(196, 160, 90), M.Metal, soft)
	end
	for i = 0, 11 do
		local ang = math.rad(i * 30 + 15)
		local cf = CF.new(a.X + math.sin(ang) * 58, T + 4, a.Z + math.cos(ang) * 58) * CF.Angles(0, ang, 0)
		local h = (i % 3 == 1) and 13 or 27
		part(temple, "Plinto", V3.new(7.4, 2.4, 7.4), cf * CF.new(0, 1.2, 0), TD, M.Basalt)
		cylinder(temple, "Coluna", h, 5, cf * CF.new(0, h / 2 + 2, 0), TS, M.Limestone)
		for k = 0, 7 do
			local f = cf * CF.new(0, h / 2 + 2, 0) * rot(k * 45) * CF.new(0, 0, 2.45)
			part(temple, "Canelura", V3.new(0.7, h, 0.4), f, TD, M.Slate, soft)
		end
		if h > 20 then
			part(temple, "Capitel", V3.new(7.4, 1.8, 7.4), cf * CF.new(0, h + 2.8, 0), TD, M.Basalt)
			part(temple, "Bandeira", V3.new(3.6, 13, 0.15), cf * CF.new(0, h - 5, -2.9), rgb(128, 32, 34), M.Fabric, soft)
			cylinder(temple, "Selo", 0.2, 2.6, cf * CF.new(0, h - 3, -3) * CF.Angles(math.rad(90), 0, 0), rgb(240, 170, 80), M.Metal, soft)
		else -- coluna quebrada
			part(temple, "Entulho", V3.new(4.6, 3, 4.6), cf * CF.new(0, h + 1.6, 0) * CF.Angles(0.4, 0.5, 0.3), TS, M.Limestone)
			cylinder(temple, "Tombada", 11, 4.6, cf * CF.new(5, 2.1, 10) * CF.Angles(math.rad(84), 0, 0.5), TS, M.Limestone, prop)
		end
		if i % 2 == 0 then
			local bowl = cf * CF.new(0, 0, -7)
			cylinder(temple, "Braseiro", 3, 1, bowl * CF.new(0, 1.5, 0), rgb(60, 54, 62), M.Metal, prop)
			cylinder(temple, "Bacia", 1.2, 4, bowl * CF.new(0, 3.4, 0), rgb(60, 54, 62), M.Metal, prop)
			local f = cylinder(temple, "Brasa", 0.5, 3.2, bowl * CF.new(0, 4, 0), rgb(255, 120, 60), M.Neon, soft)
			new("Fire", { Size = 7, Heat = 8, Parent = f })
			light(f, rgb(255, 130, 70), 38, 2.2)
		end
	end
	-- Santuário ao fundo
	local shrine = group("Santuario", temple)
	local sc = CF.new(0, T + 4, a.Z - 56)
	part(shrine, "Base", V3.new(46, 4, 18), sc * CF.new(0, 2, 0), TD, M.Basalt)
	for i = 0, 2 do
		part(shrine, "Degrau", V3.new(16, 1.3, 2), sc * CF.new(0, 0.65 + i * 1.3, 13 - i * 2), TS, M.Slate)
	end
	for i = 0, 5 do
		cylinder(shrine, "Coluna", 15, 2, sc * CF.new(-20 + i * 8, 11.5, 6), rgb(120, 36, 36), M.Wood)
	end
	part(shrine, "Parede", V3.new(42, 15, 2), sc * CF.new(0, 11.5, -6), rgb(86, 78, 92), M.Brick)
	roof(shrine, sc * CF.new(0, 19, 0), 50, 9, 20, rgb(64, 56, 78))
	local core = part(shrine, "NucleoDoChakra", V3.new(5, 5, 5), sc * CF.new(0, 10, -1), rgb(120, 215, 255), M.Neon, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false })
	light(core, rgb(120, 215, 255), 50, 3)
	for i, r in { 9, 11.5 } do
		for k = 0, 15 do
			part(shrine, "Aneis", V3.new(0.35, 0.35, r * 0.4), core.CFrame * CF.Angles(0.5 * i, 0.4 * i, 0.9 * i) * CF.Angles(math.rad(k * 22.5), 0, 0) * CF.new(0, r / 2, 0), GOLD, M.Metal, soft)
		end
	end
	-- Guardiões de pedra na subida
	for _, x in { -32, 32 } do
		for _, z in { -662, -694 } do
			local m = group("Estatua", temple)
			local cf = CF.new(x, H(x, z), z) * rot(x > 0 and 60 or -60)
			part(m, "Base", V3.new(8, 5, 8), cf * CF.new(0, 1.5, 0), TD, M.Basalt)
			part(m, "Saia", V3.new(5.4, 5, 4.4), cf * CF.new(0, 6.5, 0), TS, M.Limestone)
			part(m, "Tronco", V3.new(6, 6, 4), cf * CF.new(0, 12, 0), TS, M.Limestone)
			for _, side in { -1, 1 } do
				part(m, "Ombro", V3.new(3, 2.4, 4.6), cf * CF.new(side * 4, 14.4, 0) * CF.Angles(0, 0, side * -0.25), TD, M.Slate)
				part(m, "Braco", V3.new(1.8, 6, 2), cf * CF.new(side * 3.4, 11, -1.8) * CF.Angles(0.5, 0, side * 0.25), TS, M.Limestone)
				part(m, "Chifre", V3.new(0.6, 3, 0.6), cf * CF.new(side * 1.4, 19.4, 0) * CF.Angles(0, 0, side * -0.4), GOLD, M.Metal)
			end
			part(m, "Cabeca", V3.new(3, 3.2, 3), cf * CF.new(0, 16.8, 0), TS, M.Limestone)
			part(m, "Olhos", V3.new(2, 0.4, 0.2), cf * CF.new(0, 17, -1.6), rgb(255, 120, 60), M.Neon, soft)
			part(m, "Espada", V3.new(1, 13, 0.5), cf * CF.new(0, 8, -3.4), rgb(110, 106, 118), M.Metal)
			part(m, "Guarda", V3.new(3.6, 0.7, 1), cf * CF.new(0, 11.4, -3.4), TD, M.Metal)
		end
	end

	new("SpawnLocation", {
		Name = "Nascer", Size = V3.new(10, 0.4, 10), CFrame = CF.new(0, 0.1, GameData.Marks.nascer.Z), Anchored = true, Color = rgb(186, 178, 166),
		Material = M.Slate, Neutral = true, Duration = 0, TopSurface = Enum.SurfaceType.Smooth, Parent = map,
	})
	return map
end
