-- Mapa: Vila de Aokiri, campos, Bosque das Sombras e Templo Abandonado. O norte é -Z.
local roblox = require("@lune/roblox")
local util = require("./util")
local new, rgb, part = util.new, util.rgb, util.part
local V3, CF, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local M = Enum.Material

return function(GameData)
	local map = new("Folder", { Name = "Mapa" })
	local seed = 7
	local function rnd(a, b)
		seed = (seed * 16807) % 2147483647
		return a + (seed / 2147483647) * (b - a)
	end
	local function group(name, parent)
		return new("Model", { Name = name, Parent = parent or map })
	end
	local prop = { CollisionGroup = "Cenario" }
	local soft = { CanCollide = false, CanQuery = false }
	local function rot(y)
		return CF.Angles(0, math.rad(y), 0)
	end

	-- Chão
	local ground = group("Chao")
	local W = 420
	part(ground, "Vila", V3.new(W, 8, 260), CF.new(0, -4, 10), rgb(126, 178, 98), M.Grass)
	part(ground, "Campo", V3.new(W, 8, 200), CF.new(0, -4, -220), rgb(158, 178, 92), M.Grass)
	part(ground, "Bosque", V3.new(W, 8, 300), CF.new(0, -4, -470), rgb(74, 116, 82), M.Grass)
	part(ground, "Templo", V3.new(W, 8, 280), CF.new(0, -4, -760), rgb(116, 112, 122), M.Slate)
	-- Caminho de terra
	local path = group("Caminho")
	local pts = { { 0, 96 }, { 0, 30 }, { 0, -120 }, { -8, -200 }, { 6, -290 }, { -12, -380 }, { 4, -470 }, { 0, -620 } }
	for i = 1, #pts - 1 do
		local a, b = V3.new(pts[i][1], 0, pts[i][2]), V3.new(pts[i + 1][1], 0, pts[i + 1][2])
		local len = (b - a).Magnitude
		part(path, "Trecho", V3.new(14, 0.2, len), CF.lookAt(a, b) * CF.new(0, 0.02 + i * 0.004, -len / 2), rgb(206, 178, 132), M.Sand)
	end
	for i = 2, #pts - 1 do
		part(path, "Curva", V3.new(0.2, 14, 14), CF.new(pts[i][1], 0.052, pts[i][2]) * CF.Angles(0, 0, math.rad(90)), rgb(206, 178, 132), M.Sand, { Shape = Enum.PartType.Cylinder })
	end
	part(path, "Trilha", V3.new(9, 0.2, 100), CF.lookAt(V3.new(4, 0, -505), V3.new(84, 0, -556)) * CF.new(0, 0.05, -46), rgb(176, 150, 112), M.Sand)
	part(path, "Praca", V3.new(0.24, 64, 64), CF.new(0, 0.06, 14) * CF.Angles(0, 0, math.rad(90)), rgb(196, 188, 176), M.Cobblestone, { Shape = Enum.PartType.Cylinder })
	part(path, "PatioTreino", V3.new(44, 0.3, 36), CF.new(-52, 0.05, -30), rgb(214, 188, 140), M.WoodPlanks)

	-- Montanhas e limites
	local hills = group("Montanhas")
	local b = GameData.BOUNDS
	for i = 0, 25 do
		local z = b.zMax + 20 - i * 40
		for _, side in { -1, 1 } do
			local r = rnd(70, 105)
			local dark = z < -320
			part(hills, "Montanha", V3.new(r * 2, r * 2, r * 2), CF.new(side * (b.x + r * 0.82 + rnd(0, 12)), -r * 0.42, z), if z < -620 then rgb(92, 88, 104) elseif dark then rgb(62, 98, 80) else rgb(104, 156, 98), z < -620 and M.Slate or M.Grass, { Shape = Enum.PartType.Ball })
		end
	end
	for i = -2, 2 do
		part(hills, "Montanha", V3.new(170, 170, 170), CF.new(i * 75, -38, b.zMax + 75), rgb(104, 156, 98), M.Grass, { Shape = Enum.PartType.Ball })
		part(hills, "Montanha", V3.new(190, 190, 190), CF.new(i * 75, -34, b.zMin - 85), rgb(92, 88, 104), M.Slate, { Shape = Enum.PartType.Ball })
	end
	local limits = group("Limites")
	local midZ, lenZ = (b.zMin + b.zMax) / 2, b.zMax - b.zMin
	for _, side in { -1, 1 } do
		part(limits, "Parede", V3.new(4, 160, lenZ), CF.new(side * (b.x + 2), 80, midZ), rgb(255, 255, 255), nil, { Transparency = 1 })
	end
	for _, z in { b.zMin - 2, b.zMax + 2 } do
		part(limits, "Parede", V3.new(b.x * 2 + 8, 160, 4), CF.new(0, 80, z), rgb(255, 255, 255), nil, { Transparency = 1 })
	end

	-- Telhado de duas águas
	local function roof(m, cf, w, h, d, color)
		for _, side in { 0, 180 } do
			part(m, "Telhado", V3.new(w, h, d / 2), cf * rot(side) * CF.new(0, h / 2, d / 4) * rot(180), color, M.Slate, { Class = "WedgePart" })
		end
		part(m, "Cumeeira", V3.new(w + 1.5, 0.9, 1.2), cf * CF.new(0, h, 0), rgb(58, 52, 70), M.Slate)
		for _, z in { -d / 2, d / 2 } do
			part(m, "Beiral", V3.new(w + 1, 0.6, 0.9), cf * CF.new(0, 0.1, z), rgb(58, 52, 70), M.Slate)
		end
	end
	local function lantern(parent, x, z)
		local m = group("Lanterna", parent)
		part(m, "Poste", V3.new(0.6, 7, 0.6), CF.new(x, 3.5, z), rgb(84, 58, 46), M.Wood, prop)
		local l = part(m, "Luz", V3.new(1.8, 2.2, 1.8), CF.new(x, 7.4, z), rgb(255, 190, 110), M.Neon, soft)
		part(m, "Tampa", V3.new(2.5, 0.4, 2.5), CF.new(x, 8.7, z), rgb(58, 46, 52), M.Wood, soft)
		new("PointLight", { Color = rgb(255, 186, 110), Range = 26, Brightness = 1.1, Parent = l })
	end
	local function house(x, z, angle, w, d, roofColor)
		local m = group("Casa")
		local cf = CF.new(x, 0, z) * rot(angle)
		part(m, "Base", V3.new(w + 4, 1.4, d + 4), cf * CF.new(0, 0.7, 0), rgb(150, 142, 138), M.Slate)
		part(m, "Parede", V3.new(w, 10, d), cf * CF.new(0, 6.4, 0), rgb(240, 230, 210), M.Plaster)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				part(m, "Coluna", V3.new(1.1, 10.4, 1.1), cf * CF.new(sx * w / 2, 6.5, sz * d / 2), rgb(104, 66, 48), M.Wood)
			end
		end
		part(m, "Viga", V3.new(w + 0.6, 0.8, d + 0.6), cf * CF.new(0, 8.6, 0), rgb(104, 66, 48), M.Wood)
		part(m, "Porta", V3.new(5, 7, 0.4), cf * CF.new(0, 4.9, -d / 2 - 0.1), rgb(150, 96, 62), M.WoodPlanks)
		for _, sx in { -1, 1 } do
			part(m, "Janela", V3.new(3.2, 3.2, 0.4), cf * CF.new(sx * w * 0.33, 6, -d / 2 - 0.1), rgb(255, 222, 160), M.Neon)
			part(m, "Grade", V3.new(0.3, 3.2, 0.5), cf * CF.new(sx * w * 0.33, 6, -d / 2 - 0.15), rgb(104, 66, 48), M.Wood)
		end
		roof(m, cf * CF.new(0, 11.2, 0), w + 7, 7, d + 8, roofColor)
	end
	-- frente das casas é -Z local
	house(-70, 26, -90, 26, 20, rgb(70, 92, 132))
	house(-70, 72, -110, 22, 18, rgb(166, 72, 62))
	house(72, 60, 115, 24, 20, rgb(70, 92, 132))
	house(76, -10, 90, 24, 20, rgb(166, 72, 62))
	house(74, -66, 80, 22, 18, rgb(82, 112, 98))
	-- Salão do mestre
	local dojo = group("SalaoDoMestre")
	part(dojo, "Base", V3.new(52, 3, 28), CF.new(0, 1.5, 94), rgb(150, 142, 138), M.Slate)
	part(dojo, "Degrau", V3.new(16, 1.5, 5), CF.new(0, 0.75, 78), rgb(150, 142, 138), M.Slate)
	part(dojo, "Parede", V3.new(42, 13, 18), CF.new(0, 9.5, 96), rgb(240, 230, 210), M.Plaster)
	for x = -21, 21, 10.5 do
		part(dojo, "Coluna", V3.new(1.6, 13, 1.6), CF.new(x, 9.5, 83), rgb(178, 58, 46), M.Wood)
	end
	part(dojo, "Porta", V3.new(10, 9, 0.5), CF.new(0, 7.5, 86.8), rgb(150, 96, 62), M.WoodPlanks)
	roof(dojo, CF.new(0, 16, 94), 58, 7, 36, rgb(70, 92, 132))
	part(dojo, "Parede2", V3.new(24, 6, 10), CF.new(0, 22, 94), rgb(240, 230, 210), M.Plaster)
	roof(dojo, CF.new(0, 25, 94), 34, 6, 20, rgb(70, 92, 132))

	-- Torii
	local function torii(x, z, s, color)
		local m = group("Torii")
		for _, side in { -1, 1 } do
			part(m, "Pilar", V3.new(18 * s, 2 * s, 2 * s), CF.new(x + side * 9 * s, 9 * s, z) * CF.Angles(0, 0, math.rad(90)), color, M.Wood, { Shape = Enum.PartType.Cylinder })
			part(m, "Pe", V3.new(3 * s, 1.6 * s, 3 * s), CF.new(x + side * 9 * s, 0.8 * s, z), rgb(58, 52, 60), M.Slate)
		end
		part(m, "Trave", V3.new(23 * s, 1.5 * s, 1.5 * s), CF.new(x, 13.5 * s, z), color, M.Wood)
		part(m, "Topo", V3.new(28 * s, 1.8 * s, 2.6 * s), CF.new(x, 18 * s, z), color, M.Wood)
		part(m, "Telha", V3.new(30 * s, 0.8 * s, 3.4 * s), CF.new(x, 19.3 * s, z), rgb(58, 52, 60), M.Slate)
		part(m, "Placa", V3.new(3.4 * s, 3.6 * s, 0.8 * s), CF.new(x, 15.8 * s, z), rgb(226, 188, 96), M.Metal)
	end
	torii(0, -118, 1.25, rgb(208, 66, 48))
	torii(0, -322, 1.1, rgb(150, 52, 46))
	torii(0, -622, 1.5, rgb(84, 76, 92))
	-- Muro da vila
	for _, side in { -1, 1 } do
		local m = group("Muro")
		part(m, "Pedra", V3.new(106, 8, 3), CF.new(side * 72, 4, -118), rgb(226, 216, 198), M.Plaster)
		part(m, "Telha", V3.new(107, 1.2, 5), CF.new(side * 72, 8.5, -118), rgb(70, 78, 100), M.Slate)
	end

	-- Tenda da Mirei
	local shop = group("LojaDaMirei")
	part(shop, "Balcao", V3.new(14, 3.4, 3), CF.new(34, 1.7, 17.5), rgb(150, 96, 62), M.WoodPlanks)
	for _, x in { 27.5, 40.5 } do
		for _, z in { 17, 28 } do
			part(shop, "Poste", V3.new(0.7, 11, 0.7), CF.new(x, 5.5, z), rgb(104, 66, 48), M.Wood)
		end
	end
	for i = 0, 6 do
		part(shop, "Toldo", V3.new(2.3, 0.4, 16), CF.new(27.1 + i * 2.3, 11.2, 21.5) * CF.Angles(math.rad(-10), 0, 0), i % 2 == 0 and rgb(226, 84, 62) or rgb(250, 238, 214), M.Fabric)
	end
	for i, c in { rgb(230, 70, 80), rgb(80, 150, 255), rgb(230, 70, 80), rgb(80, 150, 255) } do
		part(shop, "Frasco", V3.new(0.9, 1.3, 0.9), CF.new(28.5 + i * 2.2, 4.05, 17.2), c, M.Glass, soft)
	end
	part(shop, "Fundo", V3.new(14, 8, 0.5), CF.new(34, 4, 28), rgb(126, 82, 58), M.WoodPlanks)

	-- Fonte central com o cristal
	local fountain = group("Fonte")
	part(fountain, "Borda", V3.new(2, 18, 18), CF.new(0, 1, -14) * CF.Angles(0, 0, math.rad(90)), rgb(150, 146, 152), M.Slate, { Shape = Enum.PartType.Cylinder })
	part(fountain, "Agua", V3.new(0.4, 15.5, 15.5), CF.new(0, 1.95, -14) * CF.Angles(0, 0, math.rad(90)), rgb(110, 200, 235), M.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.2 })
	part(fountain, "Pedestal", V3.new(3, 4.5, 3), CF.new(0, 2.6, -14), rgb(128, 122, 134), M.Slate)
	local crystal = part(fountain, "Cristal", V3.new(2.4, 5, 2.4), CF.new(0, 8, -14) * CF.Angles(0.3, 0.7, 0.3), rgb(130, 225, 255), M.Neon, soft)
	new("PointLight", { Color = rgb(130, 225, 255), Range = 34, Brightness = 1.6, Parent = crystal })

	-- Vegetação
	local trees = group("Arvores")
	local function sakura(x, z, s)
		local m = group("Cerejeira", trees)
		part(m, "Tronco", V3.new(1.8 * s, 9 * s, 1.8 * s), CF.new(x, 4.5 * s, z) * CF.Angles(0.06, rnd(0, 3), 0.1), rgb(98, 66, 58), M.Wood, prop)
		local pinks = { rgb(255, 176, 204), rgb(255, 196, 218), rgb(248, 156, 192) }
		local spots = { { 0, 11.5, 0, 9 }, { 3.6, 9.8, 1.6, 6.8 }, { -3.4, 10, -1.8, 7 }, { 0.6, 9.6, -3.8, 6 } }
		for i, p in spots do
			local leaf = part(m, "Flores", V3.new(p[4] * s, p[4] * s, p[4] * s), CF.new(x + p[1] * s, p[2] * s, z + p[3] * s), pinks[i % 3 + 1], M.Grass, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false })
			if i == 1 then
				new("ParticleEmitter", {
					Name = "Petalas", Color = roblox.ColorSequence.new(rgb(255, 190, 214), rgb(255, 214, 228)), Size = roblox.NumberSequence.new(0.28, 0.28), Rate = 2,
					Lifetime = roblox.NumberRange.new(5, 8), Speed = roblox.NumberRange.new(0.5, 1.5), Acceleration = V3.new(0.6, -1.1, 0.3),
					Rotation = roblox.NumberRange.new(0, 360), RotSpeed = roblox.NumberRange.new(-90, 90), LightEmission = 0.2, Parent = leaf,
				})
			end
		end
	end
	for _, t in { { -24, 44, 1.2 }, { 24, 48, 1.3 }, { -92, 48, 1.4 }, { 98, 28, 1.4 }, { -96, -6, 1.2 }, { -30, -66, 1.3 }, { 34, -88, 1.2 }, { -88, -78, 1.5 }, { 100, -40, 1.2 }, { 48, 96, 1.3 }, { -46, 98, 1.3 }, { -22, -100, 1 }, { 22, -104, 1 }, { 44, 44, 1 }, { -90, 94, 1.4 }, { 96, 92, 1.4 } } do
		sakura(t[1], t[2], t[3])
	end
	local function pine(x, z, s)
		local m = group("Pinheiro", trees)
		part(m, "Tronco", V3.new(1.8 * s, 10 * s, 1.8 * s), CF.new(x, 5 * s, z), rgb(76, 58, 54), M.Wood, prop)
		local shade = rnd(-10, 14)
		for i = 0, 3 do
			local w = (11 - i * 2.6) * s
			part(m, "Copa", V3.new(w, 3.6 * s, w), CF.new(x, (8 + i * 3.4) * s, z) * CF.Angles(0, i * 0.8 + shade, 0), rgb(42 + shade + i * 7, 94 + shade + i * 9, 74 + i * 5), M.Grass, soft)
		end
	end
	local function clear(x, z)
		if math.abs(x) < 20 and z > -640 then
			return false
		end
		for _, s in GameData.Spawns do
			if math.abs(s[3] - x) < 9 and math.abs(s[4] - z) < 9 then
				return false
			end
		end
		if (V3.new(x, 0, z) - V3.new(84, 0, -556)).Magnitude < 32 then
			return false
		end
		-- trilha de Ryo
		local lineZ = -505 - (x - 4) * 51 / 80
		return not (x > 4 and x < 90 and math.abs(z - lineZ) < 11)
	end
	local planted = 0
	while planted < 92 do
		local x, z = rnd(-118, 118), rnd(-612, -332)
		if clear(x, z) then
			pine(x, z, rnd(0.9, 1.6))
			planted += 1
		end
	end
	for _ = 1, 14 do
		local x, z = rnd(-116, 116), rnd(-310, -140)
		if clear(x, z) then
			sakura(x, z, rnd(0.8, 1.2))
		end
	end
	local details = group("Detalhes")
	for _ = 1, 90 do
		local x, z = rnd(-118, 118), rnd(-610, 110)
		if math.abs(x) > 14 and not (z > -60 and math.abs(x) < 46) then
			if rnd(0, 1) < 0.45 then
				local r = rnd(1.5, 4.5)
				part(details, "Pedra", V3.new(r * 1.3, r, r), CF.new(x, r * 0.25, z) * CF.Angles(rnd(0, 1), rnd(0, 6), rnd(0, 1)), rgb(140, 138, 146), M.Slate, prop)
			else
				local c = ({ rgb(255, 214, 100), rgb(240, 120, 140), rgb(190, 160, 255) })[math.floor(rnd(1, 3.99))]
				for _ = 1, 4 do
					local fx, fz = x + rnd(-2, 2), z + rnd(-2, 2)
					part(details, "Flor", V3.new(0.7, 0.7, 0.7), CF.new(fx, 1, fz) * CF.Angles(0.6, rnd(0, 6), 0.6), c, nil, soft)
					part(details, "Caule", V3.new(0.15, 1, 0.15), CF.new(fx, 0.5, fz), rgb(90, 140, 70), nil, soft)
				end
			end
		end
	end
	for _, p in { { -10, 66 }, { 10, 66 }, { -10, -44 }, { 10, -44 }, { -11, -96 }, { 11, -96 }, { -34, -14 }, { -70, -46 }, { 12, -346 }, { -26, -410 }, { 16, -480 }, { 12, -590 }, { -12, -590 }, { 70, -530 }, { 100, -580 } } do
		lantern(map, p[1], p[2])
	end
	-- Acampamento da clareira
	local camp = group("Acampamento")
	for i = 0, 5 do
		part(camp, "Lenha", V3.new(0.8, 0.8, 4), CF.new(90, 0.5, -556) * rot(i * 60) * CF.new(0, 0, 1.6), rgb(90, 62, 48), M.Wood, soft)
	end
	local fire = part(camp, "Fogo", V3.new(1.6, 1.6, 1.6), CF.new(90, 1.2, -556) * CF.Angles(0.6, 0.6, 0), rgb(255, 140, 50), M.Neon, soft)
	new("Fire", { Size = 7, Heat = 8, Parent = fire })
	new("PointLight", { Color = rgb(255, 150, 70), Range = 40, Brightness = 2, Parent = fire })

	-- Templo e arena
	local temple = group("Templo")
	local a = GameData.Marks.arena
	part(temple, "Arena", V3.new(4, 128, 128), CF.new(a.X, 2, a.Z) * CF.Angles(0, 0, math.rad(90)), rgb(136, 130, 146), M.Slate, { Shape = Enum.PartType.Cylinder })
	-- Rampa larga para inimigos e jogadores não travarem na borda
	part(temple, "Rampa", V3.new(30, 4.05, 18), CF.new(0, 2.02, a.Z + 70) * rot(180), rgb(150, 144, 158), M.Slate, { Class = "WedgePart" })
	for i, r in { 100, 60 } do
		part(temple, "Anel", V3.new(4.1 + i * 0.05, r, r), CF.new(a.X, 2, a.Z) * CF.Angles(0, 0, math.rad(90)), i == 1 and rgb(112, 104, 124) or rgb(148, 140, 158), M.Cobblestone, { Shape = Enum.PartType.Cylinder })
	end
	for i = 0, 11 do
		local ang = math.rad(i * 30 + 15)
		local x, z = a.X + math.sin(ang) * 58, a.Z + math.cos(ang) * 58
		local h = (i % 3 == 1) and 12 or 24
		part(temple, "Coluna", V3.new(h, 5, 5), CF.new(x, 4 + h / 2, z) * CF.Angles(0, 0, math.rad(90)), rgb(158, 150, 168), M.Slate, { Shape = Enum.PartType.Cylinder })
		part(temple, "Capitel", V3.new(6.6, 1.6, 6.6), CF.new(x, 4 + h, z), rgb(110, 102, 122), M.Slate)
		local f = part(temple, "Brasa", V3.new(2, 2, 2), CF.new(x, 6 + h, z) * CF.Angles(0.6, 0.6, 0), rgb(255, 120, 60), M.Neon, soft)
		if i % 2 == 0 then
			new("Fire", { Size = 6, Heat = 6, Parent = f })
			new("PointLight", { Color = rgb(255, 130, 70), Range = 36, Brightness = 2, Parent = f })
		end
	end
	local altar = group("Altar", temple)
	part(altar, "Base", V3.new(20, 3, 10), CF.new(0, 5.5, a.Z - 50), rgb(96, 90, 108), M.Slate)
	part(altar, "Bloco", V3.new(12, 3, 6), CF.new(0, 8.5, a.Z - 50), rgb(82, 76, 94), M.Slate)
	local core = part(altar, "NucleoDoChakra", V3.new(4.5, 4.5, 4.5), CF.new(0, 14, a.Z - 50), rgb(120, 215, 255), M.Neon, { Shape = Enum.PartType.Ball, CanCollide = false, CanQuery = false })
	new("PointLight", { Color = rgb(120, 215, 255), Range = 50, Brightness = 2.5, Parent = core })
	for _, x in { -28, 28 } do
		for _, z in { -645, -680 } do
			local m = group("Estatua", temple)
			part(m, "Base", V3.new(6, 4, 6), CF.new(x * 1.4, 2, z), rgb(104, 98, 114), M.Slate)
			part(m, "Corpo", V3.new(4, 9, 3.4), CF.new(x * 1.4, 8.5, z), rgb(134, 128, 144), M.Slate)
			part(m, "Cabeca", V3.new(2.6, 2.6, 2.6), CF.new(x * 1.4, 14.2, z), rgb(134, 128, 144), M.Slate)
			part(m, "Espada", V3.new(0.7, 10, 0.7), CF.new(x * 1.4, 7.5, z + 2.2), rgb(90, 86, 100), M.Slate)
		end
	end

	new("SpawnLocation", {
		Name = "Nascer", Size = V3.new(12, 0.6, 12), CFrame = CF.new(0, 0.3, GameData.Marks.nascer.Z), Anchored = true, Color = rgb(196, 188, 176),
		Material = M.Cobblestone, Neutral = true, Duration = 0, TopSurface = Enum.SurfaceType.Smooth, Parent = map,
	})
	return map
end
