-- Interface completa, criada como objetos dentro do StarterGui para editar no Studio.
local roblox = require("@lune/roblox")
local util = require("./util")
local icons = require("./icons")
local relief = require("./relief")
local new, rgb = util.new, util.rgb
local U2, U, Enum, V2 = roblox.UDim2, roblox.UDim, roblox.Enum, roblox.Vector2

local WHITE, LACQ, LACQ2 = rgb(255, 255, 255), rgb(58, 30, 38), rgb(20, 14, 24)
local GOLD, GOLD2 = rgb(255, 224, 150), rgb(190, 126, 48)
local PAPER, PAPER2, INK, INK2 = rgb(252, 244, 226), rgb(232, 214, 180), rgb(56, 34, 32), rgb(122, 92, 76)
local CREAM, RED, GREEN, BLUE = rgb(255, 246, 228), rgb(206, 54, 44), rgb(94, 176, 96), rgb(74, 142, 226)
local C = Enum.TextXAlignment.Center

local function font(weight)
	return roblox.Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight[weight or "Bold"])
end
local BANG = roblox.Font.new("rbxasset://fonts/families/Bangers.json")
local function gradient(a, b, rot)
	return new("UIGradient", { Color = roblox.ColorSequence.new(a, b), Rotation = rot or 90 })
end
local function round(r)
	return new("UICorner", { CornerRadius = typeof(r) == "number" and U.new(0, r) or r })
end
local FULL = U.new(0.5, 0)
local function goldStroke(t)
	return new("UIStroke", { Color = WHITE, Thickness = t or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, { gradient(GOLD, GOLD2, 90) })
end
local function stroke(color, t, tr)
	return new("UIStroke", { Color = color, Thickness = t, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function apply(o, extra, children, parent)
	for k, v in extra or {} do
		o[k] = v
	end
	for _, c in children or {} do
		c.Parent = o
	end
	o.Parent = parent
	return o
end
local function frame(parent, name, x, y, w, h, color, extra, children)
	return apply(new("Frame", { Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundColor3 = color or WHITE, BorderSizePixel = 0 }), extra, children, parent)
end
local function label(parent, name, x, y, w, h, text, size, color, extra)
	return apply(new("TextLabel", {
		Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size,
		TextColor3 = color or CREAM, FontFace = font(), TextXAlignment = Enum.TextXAlignment.Left,
	}), extra, nil, parent)
end
local function outline(t, color)
	return new("UIStroke", { Color = color or rgb(28, 14, 16), Thickness = t })
end
local function button(parent, name, x, y, w, h, text, size, color, extra, children)
	return apply(new("TextButton", {
		Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, Text = text,
		TextSize = size, TextColor3 = CREAM, FontFace = font(), AutoButtonColor = true,
	}), extra, children or { round(9), gradient(WHITE, rgb(196, 176, 176), 90), stroke(rgb(60, 26, 24), 1.5, 0.3) }, parent)
end
-- Barra com fundo escuro, degradê e brilho
local function bar(parent, name, x, y, w, h, c1, c2, text)
	local b = frame(parent, name, x, y, w, h, rgb(14, 8, 14), nil, { round(h // 2), stroke(rgb(0, 0, 0), 1.5, 0.35) })
	local fill = frame(b, "Cheia", 0, 0, 0, 0, WHITE, { Size = U2.fromScale(1, 1) }, { round(h // 2), gradient(c1, c2, 90) })
	if h > 9 then
		frame(fill, "Brilho", 0, 0, 0, 0, WHITE, { Position = U2.new(0, 5, 0, 2), Size = U2.new(1, -10, 0.28, 0), BackgroundTransparency = 0.6 }, { round(FULL) })
	end
	if text then
		outline(1.4).Parent = label(b, "Texto", 0, 0, 0, 0, text, 12, CREAM, { Size = U2.fromScale(1, 1), TextXAlignment = C, ZIndex = 3 })
	end
	return b
end
-- Losango dourado nos cantos
local function studs(parent, w, h)
	for i, p in { { 0, 0 }, { w, 0 }, { 0, h }, { w, h } } do
		frame(parent, "Canto" .. i, p[1], p[2], 11, 11, WHITE, { AnchorPoint = V2.new(0.5, 0.5), Rotation = 45, ZIndex = 3 }, { gradient(GOLD, GOLD2, 45), stroke(rgb(70, 34, 20), 1.5) })
	end
end
-- Estampa de ondas japonesas (seigaiha)
local function waves(parent, w, h, rows, color, transparency)
	local box = frame(parent, "Estampa", 0, h - rows * 11 - 3, w, rows * 11 + 3, nil, { BackgroundTransparency = 1, ClipsDescendants = true })
	local r = 44
	for j = 0, rows - 1 do
		for i = 0, math.ceil(w / r) do
			for k = 0, 1 do
				local d = r - k * 18
				frame(box, "Onda", i * r - (j % 2) * r / 2 + k * 9, j * 11 + 4 + k * 9, d, d, color, { BackgroundTransparency = 1 }, { round(FULL), stroke(color, 1.5, transparency) })
			end
		end
	end
	return box
end

return function(GameData)
	local gui = new("ScreenGui", { Name = "Interface", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
	local function scale()
		return new("UIScale", {})
	end

	-- Retrato, vida e chakra
	local status = frame(gui, "Status", 10, 8, 300, 88, nil, { BackgroundTransparency = 1 }, { scale() })
	local plate = frame(status, "Placa", 42, 10, 256, 70, WHITE, nil, { round(12), gradient(LACQ, LACQ2, 90), goldStroke(2) })
	frame(plate, "Filete", 4, 4, 248, 62, nil, { BackgroundTransparency = 1 }, { round(9), stroke(GOLD, 1, 0.75) })
	bar(status, "Vida", 94, 18, 194, 19, rgb(255, 112, 92), rgb(186, 26, 38), "120 / 120")
	bar(status, "Chakra", 94, 41, 194, 15, rgb(128, 208, 255), rgb(34, 100, 224), "60 / 60")
	bar(status, "XP", 94, 60, 116, 7, rgb(255, 232, 140), rgb(226, 150, 40))
	icons.add(status, "moeda", 218, 58, 15)
	label(status, "Moedas", 237, 57, 56, 17, "100", 13, GOLD)
	local portrait = frame(status, "Retrato", 2, 4, 80, 80, WHITE, { ZIndex = 2 }, { round(FULL), gradient(rgb(110, 60, 66), rgb(38, 22, 34), 90), goldStroke(3) })
	apply(new("ImageLabel", { Name = "Foto", Position = U2.fromOffset(4, 4), Size = U2.fromOffset(72, 72), BackgroundTransparency = 1, Image = "" }), nil, { round(FULL) }, portrait)
	local seal = frame(status, "Selo", 58, 58, 28, 28, WHITE, { ZIndex = 4, Rotation = 45 }, { round(5), gradient(rgb(236, 82, 62), rgb(150, 26, 32), 45), goldStroke(2) })
	outline(1.5).Parent = label(seal, "Nivel", -6, -6, 40, 40, "1", 20, CREAM, { FontFace = BANG, TextXAlignment = C, Rotation = -45, ZIndex = 5 })

	-- Missão em papel
	local quest = frame(gui, "Missao", 12, 106, 286, 56, WHITE, { BackgroundTransparency = 0.04 }, { round(7), gradient(PAPER, PAPER2, 90), stroke(rgb(120, 76, 50), 1.5, 0.2), scale() })
	frame(quest, "Fita", 0, 0, 30, 56, WHITE, nil, { round(7), gradient(rgb(218, 66, 50), rgb(150, 30, 32), 90) })
	outline(1.5).Parent = label(quest, "Marca", 0, 0, 30, 56, "!", 30, CREAM, { FontFace = BANG, TextXAlignment = C })
	label(quest, "Titulo", 40, 6, 240, 20, "O Primeiro Treinamento", 18, rgb(158, 36, 32), { FontFace = BANG, TextTruncate = Enum.TextTruncate.AtEnd })
	label(quest, "Objetivo", 40, 26, 240, 26, "Golpeie os bonecos de treino  0/6", 12, INK, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, FontFace = font("Medium") })

	-- Minimapa
	local MS = 0.55
	local mini = frame(gui, "Minimapa", 0, 0, 132, 132, rgb(62, 78, 58), { AnchorPoint = V2.new(1, 0), Position = U2.new(1, -14, 0, 12), ClipsDescendants = false }, { goldStroke(3), scale() })
	local view = frame(mini, "Janela", 0, 0, 132, 132, rgb(104, 104, 104), { ClipsDescendants = true })
	local plan = frame(view, "Plano", 0, 0, 250 * MS, 965 * MS, rgb(118, 164, 84))
	local function px(x)
		return (x + 125) * MS
	end
	local function pz(z)
		return (z + 850) * MS
	end
	for _, r in { { "Campo", -322, -112, rgb(150, 178, 92) }, { "Bosque", -625, -322, rgb(66, 112, 76) }, { "Templo", -850, -625, rgb(126, 118, 136) } } do
		frame(plan, r[1], 0, pz(r[2]), 250 * MS, (r[3] - r[2]) * MS, r[4])
	end
	local function dot(name, x, z, d, color)
		return frame(plan, name, px(x) - d / 2, pz(z) - d / 2, d, d, color, nil, { round(FULL) })
	end
	for x = -125, 125, 10 do
		dot("Rio", x, relief.riverZ(x), 17, rgb(88, 176, 214))
	end
	dot("Lago", relief.LAKE.x, relief.LAKE.z, 32, rgb(88, 176, 214))
	dot("Praca", 0, 14, 36, rgb(196, 184, 164))
	for i = 1, #relief.path - 1 do
		local a, b = relief.path[i], relief.path[i + 1]
		local n = math.ceil(math.abs(b[2] - a[2]) / 9)
		for k = 0, n - 1 do
			dot("Caminho", a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n, 7, rgb(218, 194, 146))
		end
	end
	for _, h in { { -72, 24 }, { -70, 76 }, { 74, 66 }, { 78, 2 }, { 74, -62 }, { 0, 96, 26 }, { 34, 22, 9 } } do
		local d = h[3] or 14
		frame(plan, "Casa", px(h[1]) - d / 2, pz(h[2]) - d / 2, d, d * 0.8, rgb(164, 66, 52), nil, { stroke(rgb(60, 34, 34), 1) })
	end
	dot("Arena", 0, -775, 66, rgb(160, 74, 66))
	dot("ArenaCentro", 0, -775, 50, rgb(170, 160, 172))
	local goal = frame(plan, "Objetivo", 0, 0, 13, 13, rgb(255, 214, 70), { AnchorPoint = V2.new(0.5, 0.5), ZIndex = 4 }, { round(FULL), stroke(rgb(120, 40, 20), 2) })
	goal.Position = U2.fromOffset(px(-52), pz(-30))
	frame(plan, "Inimigo", 0, 0, 7, 7, rgb(240, 60, 50), { AnchorPoint = V2.new(0.5, 0.5), Visible = false, ZIndex = 3 }, { round(FULL), stroke(rgb(60, 10, 10), 1) })
	plan.Position = U2.fromOffset(66 - px(0), 66 - pz(20))
	frame(view, "Voce", 66, 66, 11, 11, WHITE, { AnchorPoint = V2.new(0.5, 0.5), Rotation = 45, ZIndex = 5 }, { stroke(rgb(30, 60, 120), 2.5) })
	studs(mini, 132, 132)
	local zone = frame(mini, "Lugar", 6, 121, 120, 22, WHITE, { ZIndex = 4 }, { round(6), gradient(LACQ, LACQ2, 90), goldStroke(1.5) })
	label(zone, "Nome", 0, 0, 120, 22, "Vila de Aokiri", 11, GOLD, { TextXAlignment = C })

	local menuButton = button(gui, "AbrirMenu", 0, 0, 58, 58, "", 12, WHITE, { AnchorPoint = V2.new(1, 0), Position = U2.new(1, -160, 0, 12) }, { round(13), gradient(LACQ, LACQ2, 90), goldStroke(2) })
	icons.add(menuButton, "menu", 14, 6, 30)
	label(menuButton, "Titulo", 0, 38, 58, 16, "MENU", 11, GOLD, { TextXAlignment = C })
	local points = frame(menuButton, "Pontos", 40, -8, 25, 25, rgb(222, 50, 44), { Visible = false }, { round(FULL), stroke(CREAM, 2) })
	label(points, "Valor", 0, 0, 25, 25, "5", 13, CREAM, { TextXAlignment = C })

	-- Chefe
	local boss = frame(gui, "Chefe", 0, 0, 420, 56, nil, { Position = U2.new(0.5, 0, 0, 8), AnchorPoint = V2.new(0.5, 0), BackgroundTransparency = 1, Visible = false }, { scale() })
	outline(2.5, rgb(60, 10, 10)).Parent = label(boss, "Nome", 0, 0, 420, 28, "VARKUN, O CARRASCO CINZENTO", 25, rgb(255, 190, 120), { FontFace = BANG, TextXAlignment = C })
	local bossBar = bar(boss, "Vida", 10, 30, 400, 18, rgb(255, 150, 70), rgb(176, 24, 24))
	goldStroke(2.5).Parent = bossBar
	for _, x in { 0, 400 } do
		frame(bossBar, "Ponta", x, 9, 19, 19, WHITE, { AnchorPoint = V2.new(0.5, 0.5), Rotation = 45, ZIndex = 4 }, { gradient(rgb(236, 82, 62), rgb(120, 16, 26), 45), goldStroke(2) })
	end

	-- Botões de combate
	local actions = new("Frame", { Name = "Acoes", AnchorPoint = V2.new(1, 1), Position = U2.new(1, -16, 1, -14), Size = U2.fromOffset(340, 224), BackgroundTransparency = 1, Parent = gui }, { scale() })
	local function skill(name, x, y, size, title, keyName, c1, c2)
		local b = button(actions, name, x, y, size, size, "", 14, WHITE, nil, { round(FULL), gradient(c1, c2, 90), goldStroke(size > 80 and 4 or 3) })
		frame(b, "Aro", 5, 5, size - 10, size - 10, nil, { BackgroundTransparency = 1 }, { round(FULL), stroke(WHITE, 1.5, 0.72) })
		frame(b, "Reflexo", size * 0.2, size * 0.07, size * 0.6, size * 0.3, WHITE, { BackgroundTransparency = 0.86 }, { round(FULL) })
		icons.add(b, name, size * 0.24, size * 0.17, size * 0.52).ZIndex = 2
		outline(1.8).Parent = label(b, "Titulo", -10, size * 0.71, size + 20, 16, title, size > 80 and 18 or 14, CREAM, { TextXAlignment = C, FontFace = BANG, ZIndex = 3 })
		frame(b, "Apagado", 0, 0, size, size, rgb(16, 10, 20), { BackgroundTransparency = 0.45, Visible = false, ZIndex = 4 }, { round(FULL) })
		local cd = frame(b, "Recarga", 0, 0, size, size, rgb(16, 10, 20), { BackgroundTransparency = 0.25, Visible = false, ZIndex = 5 }, { round(FULL) })
		label(cd, "Tempo", 0, 0, size, size, "3", 30, GOLD, { TextXAlignment = C, FontFace = BANG, ZIndex = 6 })
		local kw = #keyName > 1 and 44 or 22
		local k = frame(b, "Tecla", size / 2 - kw / 2, -10, kw, 18, PAPER, { ZIndex = 7 }, { round(5), stroke(rgb(90, 50, 36), 1.5) })
		label(k, "Texto", 0, 0, kw, 18, keyName, 11, INK, { TextXAlignment = C, ZIndex = 8 })
		return b
	end
	skill("ataque", 232, 116, 104, "ATACAR", "Clique", rgb(224, 72, 54), rgb(108, 18, 28))
	skill("esquiva", 152, 154, 66, "ESQUIVA", "Shift", rgb(150, 104, 40), rgb(66, 38, 22))
	skill("lamina_vento", 144, 76, 68, "LÂMINA", "Q", rgb(38, 128, 112), rgb(12, 48, 56))
	skill("esfera_chakra", 200, 18, 68, "ESFERA", "E", rgb(44, 94, 186), rgb(16, 28, 84))
	skill("pulso_celeste", 272, 18, 68, "PULSO", "R", rgb(74, 110, 170), rgb(26, 34, 78))
	skill("ceu_partido", 70, 106, 66, "CÉU", "F", rgb(110, 62, 170), rgb(36, 16, 72))

	-- Poções
	local potions = new("Frame", { Name = "Pocoes", AnchorPoint = V2.new(0.5, 1), Position = U2.new(0.5, 0, 1, -14), Size = U2.fromOffset(136, 62), BackgroundTransparency = 1, Parent = gui }, { scale() })
	for i, p in { { "vida", "1" }, { "chakra", "2" } } do
		local b = button(potions, p[1], (i - 1) * 72, 0, 62, 62, "", 12, WHITE, nil, { round(13), gradient(LACQ, LACQ2, 90), goldStroke(2) })
		icons.add(b, p[1], 11, 8, 40)
		outline(2).Parent = label(b, "Quantidade", 26, 36, 32, 24, "2", 21, CREAM, { TextXAlignment = Enum.TextXAlignment.Right, FontFace = BANG, ZIndex = 3 })
		local k = frame(b, "Tecla", 20, -10, 22, 18, PAPER, { ZIndex = 4 }, { round(5), stroke(rgb(90, 50, 36), 1.5) })
		label(k, "Texto", 0, 0, 22, 18, p[2], 11, INK, { TextXAlignment = C, ZIndex = 5 })
	end

	-- Diálogo em pergaminho
	local talk = button(gui, "Dialogo", 0, 0, 600, 126, "", 14, WHITE, { Position = U2.new(0.5, 0, 1, -98), AnchorPoint = V2.new(0.5, 1), Visible = false, AutoButtonColor = false, ZIndex = 20 }, { round(6), gradient(PAPER, PAPER2, 90), stroke(rgb(120, 76, 50), 2), scale() })
	waves(talk, 600, 126, 3, rgb(190, 130, 90), 0.72)
	for _, x in { -11, 595 } do
		frame(talk, "Rolo", x, -7, 16, 140, WHITE, { ZIndex = 2 }, { round(8), gradient(rgb(214, 66, 50), rgb(112, 22, 28), 0), goldStroke(1.5) })
	end
	local tag = frame(talk, "Etiqueta", 22, -17, 210, 34, WHITE, { ZIndex = 3 }, { round(8), gradient(LACQ, LACQ2, 90), goldStroke(2) })
	tag.Name = "Etiqueta"
	label(talk, "Nome", 22, -17, 210, 34, "Mestre Hoshin", 21, rgb(159, 224, 176), { FontFace = BANG, TextXAlignment = C, ZIndex = 4 })
	label(talk, "Texto", 28, 28, 544, 62, "Atrasado de novo. A névoa acordou antes de você.", 17, INK, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, FontFace = font("Medium"), ZIndex = 3 })
	label(talk, "Continuar", 372, 98, 200, 18, "Toque para continuar  >", 12, rgb(158, 36, 32), { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })

	-- Avisos e título grande
	local toasts = new("Frame", { Name = "Avisos", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, 74), Size = U2.fromOffset(360, 150), BackgroundTransparency = 1, Parent = gui, ZIndex = 30 }, {
		new("UIListLayout", { Padding = U.new(0, 7), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	label(toasts, "Modelo", 0, 0, 0, 30, "Missão completa: +120 XP, +50 moedas", 14, CREAM, { BackgroundTransparency = 0.1, BackgroundColor3 = rgb(44, 22, 30), BorderSizePixel = 0, TextXAlignment = C, Visible = false, AutomaticSize = Enum.AutomaticSize.X })
	for _, c in { round(8), stroke(GOLD2, 1.5), new("UIPadding", { PaddingLeft = U.new(0, 16), PaddingRight = U.new(0, 16) }) } do
		c.Parent = toasts.Modelo
	end
	local big = label(gui, "Titulo", 0, 0, 700, 110, "NÍVEL 2", 64, GOLD, { Position = U2.fromScale(0.5, 0.34), AnchorPoint = V2.new(0.5, 0.5), Visible = false, FontFace = BANG, TextXAlignment = C, TextWrapped = true, ZIndex = 25 })
	outline(5, rgb(96, 20, 24)).Parent = big
	frame(gui, "Ferido", 0, 0, 0, 0, rgb(200, 30, 30), { Size = U2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 })

	-- Janelas de papel com faixa de laca
	local function window(name, title, w, h)
		local win = new("Frame", {
			Name = name, AnchorPoint = V2.new(0.5, 0.5), Position = U2.fromScale(0.5, 0.52), Size = U2.fromOffset(w, h), BackgroundColor3 = WHITE,
			BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 40, Parent = gui,
		}, { round(10), gradient(PAPER, PAPER2, 90), goldStroke(3), scale() })
		waves(win, w, h, 5, rgb(190, 130, 90), 0.75)
		frame(win, "Faixa", 0, 0, w, 54, WHITE, nil, { round(10), gradient(rgb(170, 40, 38), rgb(88, 16, 26), 90) })
		frame(win, "FaixaBase", 0, 51, w, 4, WHITE, nil, { gradient(GOLD, GOLD2, 90) })
		studs(win, w, h)
		outline(2.5, rgb(60, 10, 14)).Parent = label(win, "Titulo", 24, 6, 280, 44, title, 32, GOLD, { FontFace = BANG, ZIndex = 2 })
		icons.add(win, "moeda", w - 168, 15, 24)
		label(win, "Saldo", w - 138, 10, 74, 34, "100", 18, CREAM, { ZIndex = 2 })
		button(win, "Fechar", w - 52, 9, 38, 36, "X", 18, rgb(230, 82, 62), { ZIndex = 3 }, { round(9), goldStroke(2) })
		return win
	end
	local function row(parent, name, i, w, title, desc, action, color, icon, tint, back)
		local r = frame(parent, name, 0, (i - 1) * 56, w, 50, rgb(255, 251, 240), nil, { round(9), stroke(rgb(176, 130, 92), 1.5, 0.35) })
		local slot = frame(r, "Quadro", 5, 5, 40, 40, WHITE, nil, { round(8), gradient(back or LACQ, LACQ2, 90), goldStroke(1.5) })
		icons.add(slot, icon, 6, 6, 28, tint)
		label(r, "Nome", 56, 5, w - 200, 22, title, 15, INK)
		label(r, "Descricao", 56, 26, w - 196, 18, desc, 12, INK2, { FontFace = font("Medium"), TextTruncate = Enum.TextTruncate.AtEnd })
		button(r, "Botao", w - 132, 7, 124, 36, action, 13, color)
		return r
	end
	local W, H = 620, 410
	local menu = window("Menu", "MENU", W, H)
	for i, t in { { "Atributos", "Atributos" }, { "Tecnicas", "Técnicas" }, { "Armas", "Armas" } } do
		button(menu, "Aba" .. t[1], 24 + (i - 1) * 126, 66, 118, 34, t[2], 14, i == 1 and RED or rgb(126, 98, 84))
		new("Frame", { Name = t[1], Position = U2.fromOffset(24, 112), Size = U2.fromOffset(W - 48, 280), BackgroundTransparency = 1, Visible = i == 1, Parent = menu })
	end
	label(menu, "Pontos", W - 204, 66, 180, 34, "0 pontos livres", 14, rgb(158, 36, 32), { TextXAlignment = Enum.TextXAlignment.Right })
	local w = W - 48
	for i, id in GameData.AttrOrder do
		local a = GameData.Attrs[id]
		row(menu.Atributos, id, i, w, a.name .. "  0", a.desc, "+1 ponto", GREEN, (id == "vida" or id == "chakra") and "atributo_" .. id or id)
	end
	for i, id in GameData.SkillOrder do
		local s = GameData.Skills[id]
		row(menu.Tecnicas, id, i, w, s.name, s.desc, "Bloqueada", rgb(150, 132, 120), id, nil, s.color:Lerp(rgb(30, 20, 50), 0.6))
	end
	for i, id in GameData.WeaponOrder do
		row(menu.Armas, id, i, w, GameData.Weapons[id].name, GameData.Weapons[id].desc, "Equipar", BLUE, "", GameData.Weapons[id].color)
	end
	local shop = window("Loja", "TENDA DA MIREI", W, 306)
	local list = new("Frame", { Name = "Itens", Position = U2.fromOffset(24, 70), Size = U2.fromOffset(w, 224), BackgroundTransparency = 1, Parent = shop })
	local i = 0
	for _, id in { "vida", "chakra" } do
		i += 1
		row(list, id, i, w, GameData.Potions[id].name, GameData.Potions[id].desc, GameData.Potions[id].price .. " moedas", GREEN, id)
	end
	for _, id in GameData.WeaponOrder do
		local wp = GameData.Weapons[id]
		if wp.price > 0 then
			i += 1
			row(list, id, i, w, wp.name, wp.desc, wp.price .. " moedas", GREEN, "", wp.color)
		end
	end

	-- Tela de abertura
	local start = frame(gui, "Abertura", 0, 0, 0, 0, WHITE, { Size = U2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60 })
	frame(start, "Sombra", 0, 0, 0, 0, rgb(18, 8, 20), { Size = U2.fromScale(1, 1) }, {
		new("UIGradient", { Rotation = 90, Transparency = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.5), roblox.NumberSequenceKeypoint.new(0.45, 0.85), roblox.NumberSequenceKeypoint.new(1, 0.1) }) }),
	})
	local logo = frame(start, "Logo", 0, 0, 640, 330, nil, { AnchorPoint = V2.new(0.5, 0.5), Position = U2.fromScale(0.5, 0.48), BackgroundTransparency = 1, ZIndex = 2 }, { scale() })
	frame(logo, "Sol", 320, 96, 210, 210, WHITE, { AnchorPoint = V2.new(0.5, 0.5) }, { round(FULL), gradient(rgb(244, 86, 58), rgb(168, 24, 38), 90) })
	icons.ring(logo, 0, -0.21, 0.74, 3, GOLD, 0.35, -30).Size = U2.fromOffset(238, 238)
	outline(6, rgb(60, 12, 20)).Parent = label(logo, "Nome1", 0, 26, 640, 80, "LENDAS DO", 60, CREAM, { FontFace = BANG, TextXAlignment = C, ZIndex = 2 })
	outline(8, rgb(60, 12, 20)).Parent = label(logo, "Nome2", 0, 84, 640, 110, "CHAKRA", 116, GOLD, { FontFace = BANG, TextXAlignment = C, ZIndex = 2 })
	outline(2).Parent = label(logo, "Capitulo", 0, 200, 640, 26, "Capítulo 1: O Despertar", 18, CREAM, { TextXAlignment = C, ZIndex = 2 })
	local play = button(logo, "Jogar", 320, 284, 250, 66, "", 40, WHITE, { AnchorPoint = V2.new(0.5, 0.5), FontFace = BANG, ZIndex = 3 }, { round(14), gradient(rgb(240, 92, 64), rgb(160, 26, 34), 90), goldStroke(3.5) })
	outline(3, rgb(80, 12, 18)).Parent = label(play, "Texto", 0, 0, 250, 66, "JOGAR", 42, CREAM, { FontFace = BANG, TextXAlignment = C, ZIndex = 2 })
	studs(play, 250, 66)
	return gui
end
