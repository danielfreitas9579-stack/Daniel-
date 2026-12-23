-- Personagens de blocos: inimigos, moradores e a katana.
local roblox = require("@lune/roblox")
local util = require("./util")
local new, rgb = util.new, util.rgb
local V3, CF, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local Neon, Plastic, Fabric, Metal = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Metal
local models = {}

local function piece(model, name, size, cf, color, material, anchored)
	return util.part(model, name, size, cf, color, material, { Anchored = anchored, CanCollide = false, Massless = true })
end

local function joint(class, name, a, b, c0, c1)
	return new(class, { Name = name, Part0 = a, Part1 = b, C0 = c0, C1 = c1 or CF.new(), Parent = a })
end

function models.katana(color)
	local m = new("Model", { Name = "Katana" })
	local handle = piece(m, "Cabo", V3.new(0.25, 1.1, 0.25), CF.new(), rgb(45, 38, 60), Fabric, false)
	local guard = piece(m, "Guarda", V3.new(0.6, 0.12, 0.6), CF.new(0, 0.6, 0), rgb(220, 180, 90), Metal, false)
	local blade = piece(m, "Lamina", V3.new(0.12, 3.6, 0.34), CF.new(0, 2.45, 0), color, Metal, false)
	joint("Weld", "Solda", handle, guard, CF.new(0, 0.6, 0))
	joint("Weld", "Solda", handle, blade, CF.new(0, 2.45, 0))
	m.PrimaryPart = handle
	return m
end

--[[ opções: skin, cloth, trim, eyes, hair, hood, hat, cape, mask, weapon ("katana" | "arco" | "machado"), glow, scale, anchored ]]
function models.rig(name, title, o)
	local s = o.scale or 1
	local m = new("Model", { Name = name })
	local function at(x, y, z)
		return CF.new(x * s, y * s, z * s)
	end
	local function size(x, y, z)
		return V3.new(x * s, y * s, z * s)
	end
	local base = CF.new(0, 3 * s, 0)
	local anchored = o.anchored == true
	local root = piece(m, "HumanoidRootPart", size(2, 2, 1), base, rgb(255, 255, 255), Plastic, anchored)
	root.Transparency = 1
	root.Massless = false
	local function limb(partName, dims, offset, color)
		return piece(m, partName, size(dims[1], dims[2], dims[3]), base * at(offset[1], offset[2], offset[3]), color, Fabric, anchored)
	end
	local torso = limb("Torso", { 2, 2, 1 }, { 0, 0, 0 }, o.cloth)
	torso.CanCollide = true
	local head = limb("Head", { 1.25, 1.25, 1.25 }, { 0, 1.62, 0 }, o.skin)
	head.Material = Plastic
	local la = limb("Left Arm", { 0.9, 2, 0.9 }, { -1.45, 0, 0 }, o.sleeve or o.cloth)
	local ra = limb("Right Arm", { 0.9, 2, 0.9 }, { 1.45, 0, 0 }, o.sleeve or o.cloth)
	local ll = limb("Left Leg", { 0.95, 2, 0.95 }, { -0.5, -2, 0 }, o.pants or rgb(48, 44, 58))
	local rl = limb("Right Leg", { 0.95, 2, 0.95 }, { 0.5, -2, 0 }, o.pants or rgb(48, 44, 58))
	joint("Motor6D", "RootJoint", root, torso, CF.new())
	joint("Motor6D", "Neck", torso, head, at(0, 1, 0), at(0, -0.62, 0))
	joint("Motor6D", "Left Shoulder", torso, la, at(-1.45, 0.75, 0), at(0, 0.75, 0))
	joint("Motor6D", "Right Shoulder", torso, ra, at(1.45, 0.75, 0), at(0, 0.75, 0))
	joint("Motor6D", "Left Hip", torso, ll, at(-0.5, -1, 0), at(0, 1, 0))
	joint("Motor6D", "Right Hip", torso, rl, at(0.5, -1, 0), at(0, 1, 0))

	-- Enfeite preso a uma parte do corpo; x, y, z são relativos a ela.
	local function deco(host, partName, dims, cf, color, material)
		local p = piece(m, partName, size(dims[1], dims[2], dims[3]), host.CFrame * cf, color, material or Fabric, anchored)
		joint("Weld", "Solda", host, p, cf)
		return p
	end
	for _, x in { -0.28, 0.28 } do
		deco(head, "Olho", { 0.2, o.glow and 0.14 or 0.3, 0.08 }, at(x, 0.05, -0.63), o.eyes or rgb(40, 40, 60), o.glow and Neon or Plastic)
	end
	deco(torso, "Faixa", { 2.08, 0.35, 1.1 }, at(0, -0.65, 0), o.trim)
	deco(torso, "Gola", { 0.35, 1.5, 0.08 }, at(0.12, 0.35, -0.53) * CF.Angles(0, 0, 0.5), o.trim)
	for _, arm in { la, ra } do
		deco(arm, "Punho", { 0.98, 0.45, 0.98 }, at(0, -0.6, 0), o.trim)
		deco(arm, "Mao", { 0.8, 0.3, 0.8 }, at(0, -1.02, 0), o.skin, Plastic)
	end
	if o.mask then
		deco(head, "Mascara", { 1.32, 0.55, 1.32 }, at(0, -0.4, 0), o.mask)
	end
	if o.hair then
		deco(head, "Cabelo", { 1.4, 0.45, 1.4 }, at(0, 0.62, 0), o.hair)
		deco(head, "CabeloAtras", { 1.4, 1.1, 0.35 }, at(0, 0.15, 0.6), o.hair)
		for i, x in { -0.45, 0, 0.45 } do
			deco(head, "Franja", { 0.42, 0.5, 0.2 }, at(x, 0.42, -0.66) * CF.Angles(0, 0, (i - 2) * 0.35), o.hair)
			deco(head, "Mecha", { 0.42, 0.75, 0.42 }, at(x, 0.95, 0.15) * CF.Angles(0.5, 0, -(i - 2) * 0.5), o.hair)
		end
	end
	if o.beard then
		deco(head, "Barba", { 0.8, 0.9, 0.25 }, at(0, -0.75, -0.55), o.beard)
	end
	if o.hood then
		deco(head, "Capuz", { 1.5, 0.5, 1.5 }, at(0, 0.6, 0), o.hood)
		deco(head, "CapuzAtras", { 1.5, 1.5, 0.4 }, at(0, -0.05, 0.62), o.hood)
		for _, x in { -0.7, 0.7 } do
			deco(head, "CapuzLado", { 0.2, 1.4, 1.4 }, at(x, -0.05, 0), o.hood)
		end
	end
	if o.hat then
		for i = 0, 2 do
			deco(head, "Chapeu", { 2.9 - i * 0.9, 0.24, 2.9 - i * 0.9 }, at(0, 0.7 + i * 0.22, 0) * CF.Angles(0, i * 0.4, 0), o.hat)
		end
	end
	if o.cape then
		deco(torso, "Capa", { 2.3, 3.3, 0.15 }, at(0, -0.65, 0.68) * CF.Angles(-0.12, 0, 0), o.cape)
	end
	if o.armor then
		for _, x in { -1.45, 1.45 } do
			deco(torso, "Ombreira", { 1.25, 0.5, 1.35 }, at(x, 1.05, 0) * CF.Angles(0, 0, x > 0 and -0.25 or 0.25), o.armor, Metal)
		end
		deco(torso, "Peitoral", { 1.6, 1.2, 0.2 }, at(0, 0.3, -0.56), o.armor, Metal)
	end
	if o.horns then
		for _, x in { -0.45, 0.45 } do
			deco(head, "Chifre", { 0.22, 1, 0.22 }, at(x, 1.05, -0.2) * CF.Angles(-0.35, 0, x > 0 and -0.35 or 0.35), o.horns, Metal)
		end
	end
	if o.weapon == "katana" then
		deco(ra, "Cabo", { 0.22, 0.22, 1 }, at(0, -1.05, -0.2), rgb(45, 38, 60))
		deco(ra, "Fio", { 0.12, 0.32, 3.2 }, at(0, -1.05, -2.2), o.blade or rgb(200, 205, 215), Metal)
	elseif o.weapon == "machado" then
		deco(ra, "Cabo", { 0.28, 0.28, 4.6 }, at(0, -1.05, -1.2), rgb(70, 48, 40), Enum.Material.Wood)
		deco(ra, "Cabeca", { 0.3, 1.9, 1.2 }, at(0, -1.05, -3.1), rgb(120, 120, 132), Metal)
		deco(ra, "Brasa", { 0.34, 2.1, 0.2 }, at(0, -1.05, -3.75), rgb(255, 110, 50), Neon)
	elseif o.weapon == "arco" then
		for _, side in { -1, 1 } do
			deco(la, "Arco", { 0.18, 1.7, 0.18 }, at(0, -1.05 + side * 0.75, -0.55) * CF.Angles(side * 0.35, 0, 0), rgb(110, 70, 50), Enum.Material.Wood)
		end
	end
	m.PrimaryPart = root

	-- Nome e barra de vida acima da cabeça
	local board = new("BillboardGui", {
		Name = "Placa", Size = roblox.UDim2.fromOffset(150, 34), StudsOffsetWorldSpace = V3.new(0, 1.7 * s + 0.9, 0),
		MaxDistance = anchored and 70 or 90, LightInfluence = 0, AlwaysOnTop = false, Adornee = head, Parent = head,
	})
	new("TextLabel", {
		Name = "Nome", Size = roblox.UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = title, TextSize = 15,
		FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json"), TextColor3 = o.titleColor or rgb(255, 205, 190),
		TextStrokeTransparency = 0.4, Parent = board,
	})
	if not anchored then
		local bar = new("Frame", {
			Name = "Barra", Size = roblox.UDim2.fromOffset(90, 8), Position = roblox.UDim2.fromOffset(30, 23),
			BackgroundColor3 = rgb(28, 24, 38), BorderSizePixel = 0, Parent = board,
		})
		new("Frame", { Name = "Cheia", Size = roblox.UDim2.fromScale(1, 1), BackgroundColor3 = rgb(226, 84, 62), BorderSizePixel = 0, Parent = bar })
		new("Humanoid", {
			RigType = Enum.HumanoidRigType.R6, RequiresNeck = false, BreakJointsOnDeath = false,
			DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None, HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff,
			AutoRotate = true, Parent = m,
		})
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				p.CollisionGroup = "Inimigos"
			end
		end
	end
	return m
end

local skin, ash = rgb(238, 200, 170), rgb(92, 90, 104)
function models.enemies(names)
	local list = {
		ladrao = { skin = skin, cloth = rgb(120, 88, 70), trim = rgb(70, 60, 62), mask = rgb(60, 52, 58), hood = rgb(98, 72, 60), weapon = "katana" },
		guerreiro_cinza = { skin = skin, cloth = ash, trim = rgb(196, 70, 52), armor = rgb(70, 70, 82), hood = rgb(66, 64, 76), eyes = rgb(255, 120, 60), glow = true, weapon = "katana", scale = 1.1 },
		arqueiro = { skin = skin, cloth = rgb(62, 78, 74), trim = rgb(150, 125, 80), hat = rgb(170, 140, 90), mask = rgb(44, 54, 54), weapon = "arco" },
		renegado = { skin = skin, cloth = rgb(58, 44, 82), trim = rgb(220, 60, 90), mask = rgb(40, 32, 58), hair = rgb(220, 220, 235), eyes = rgb(255, 70, 110), glow = true, weapon = "katana", blade = rgb(255, 120, 150) },
		guardiao = { skin = rgb(120, 116, 128), cloth = rgb(74, 70, 86), trim = rgb(214, 168, 80), armor = rgb(150, 120, 70), horns = rgb(214, 168, 80), eyes = rgb(255, 190, 80), glow = true, weapon = "machado", scale = 1.35 },
		varkun = { skin = rgb(180, 150, 140), cloth = rgb(56, 50, 60), trim = rgb(230, 90, 45), armor = rgb(82, 78, 92), horns = rgb(230, 90, 45), hair = rgb(180, 178, 190), cape = rgb(140, 40, 34), eyes = rgb(255, 120, 40), glow = true, weapon = "machado", scale = 1.9 },
	}
	local result = {}
	for id, o in list do
		table.insert(result, models.rig(id, names[id].name, o))
	end
	-- Boneco de palha: parado, com poste e alvo
	local straw = rgb(222, 188, 112)
	local dummy = models.rig("boneco", names.boneco.name, { skin = straw, cloth = straw, trim = rgb(196, 70, 52), pants = rgb(120, 82, 54), sleeve = straw, titleColor = rgb(255, 235, 190) })
	dummy.HumanoidRootPart.Anchored = true
	table.insert(result, dummy)
	return result
end

function models.npcs(names, marks)
	local function white(c)
		return { titleColor = c, anchored = true }
	end
	local list = {
		hoshin = { skin = skin, cloth = rgb(70, 110, 96), trim = rgb(230, 224, 205), pants = rgb(60, 66, 74), beard = rgb(236, 236, 240), hair = rgb(236, 236, 240) },
		mirei = { skin = skin, cloth = rgb(222, 110, 84), trim = rgb(255, 226, 180), pants = rgb(120, 60, 60), hair = rgb(120, 62, 44) },
		aya = { skin = skin, cloth = rgb(164, 120, 200), trim = rgb(250, 220, 240), pants = rgb(90, 66, 120), hair = rgb(50, 40, 62) },
		tomo = { skin = skin, cloth = rgb(120, 112, 92), trim = rgb(80, 72, 60), hat = rgb(190, 160, 105), beard = rgb(215, 212, 205) },
		ryo = { skin = skin, cloth = rgb(60, 92, 150), trim = rgb(255, 205, 90), hair = rgb(236, 180, 70) },
	}
	local facing = { hoshin = 200, mirei = 0, aya = 250, tomo = 130, ryo = 130 }
	local result = {}
	for id, o in list do
		for k, v in white(names[id].color) do
			o[k] = v
		end
		local m = models.rig(id, names[id].name, o)
		local turn = CF.new(marks[id].X, marks[id].Y + (id == "mirei" and 0.45 or 0), marks[id].Z) * CF.Angles(0, math.rad(facing[id]), 0)
		for _, p in m:GetChildren() do
			p.CFrame = turn * p.CFrame
		end
		new("ProximityPrompt", {
			ObjectText = names[id].name, ActionText = id == "mirei" and "Falar / Comprar" or "Falar", KeyboardKeyCode = Enum.KeyCode.T,
			GamepadKeyCode = Enum.KeyCode.ButtonX, MaxActivationDistance = 12, RequiresLineOfSight = false, Parent = m.HumanoidRootPart,
		})
		table.insert(result, m)
	end
	return result
end

return models
