-- Interface completa, criada como objetos dentro do StarterGui para editar no Studio.
local roblox = require("@lune/roblox")
local util = require("./util")
local new, rgb = util.new, util.rgb
local U2, U, Enum, V2 = roblox.UDim2, roblox.UDim, roblox.Enum, roblox.Vector2

local INK, INK2, CREAM, DIM = rgb(24, 26, 44), rgb(40, 43, 68), rgb(250, 240, 220), rgb(178, 180, 206)
local RED, GOLD, BLUE, GREEN = rgb(222, 78, 58), rgb(255, 205, 105), rgb(84, 168, 255), rgb(104, 200, 140)

local function font(bold)
	return roblox.Font.new("rbxasset://fonts/families/GothamSSm.json", bold and Enum.FontWeight.Bold or Enum.FontWeight.Medium)
end
local function display()
	return roblox.Font.new("rbxasset://fonts/families/FredokaOne.json")
end
local function round(r)
	return new("UICorner", { CornerRadius = typeof(r) == "number" and U.new(0, r) or r })
end
local function stroke(color, t, transparency)
	return new("UIStroke", { Color = color, Thickness = t, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Quadro posicionado em pixels
local function frame(parent, name, x, y, w, h, color, extra, children)
	local f = new("Frame", { Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundColor3 = color or INK, BorderSizePixel = 0 }, children)
	for k, v in extra or {} do
		f[k] = v
	end
	f.Parent = parent
	return f
end
local function label(parent, name, x, y, w, h, text, size, color, extra)
	local l = new("TextLabel", {
		Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size,
		TextColor3 = color or CREAM, FontFace = font(false), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	})
	for k, v in extra or {} do
		l[k] = v
	end
	l.Parent = parent
	return l
end
local function button(parent, name, x, y, w, h, text, size, color, extra, children)
	local b = new("TextButton", {
		Name = name, Position = U2.fromOffset(x, y), Size = U2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, Text = text,
		TextSize = size, TextColor3 = CREAM, FontFace = font(true), AutoButtonColor = true,
	}, children or { round(8) })
	for k, v in extra or {} do
		b[k] = v
	end
	b.Parent = parent
	return b
end
local function bar(parent, name, x, y, w, h, color, text)
	local b = frame(parent, name, x, y, w, h, rgb(12, 13, 26), nil, { round(5) })
	frame(b, "Cheia", 0, 0, 0, 0, color, { Size = U2.fromScale(1, 1) }, { round(5) })
	if text then
		label(b, "Texto", 0, 0, 0, 0, text, 12, CREAM, { Size = U2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true), ZIndex = 3, TextStrokeTransparency = 0.6 })
	end
	return b
end
local CENTER = { TextXAlignment = Enum.TextXAlignment.Center }

return function(GameData)
	local gui = new("ScreenGui", { Name = "Interface", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })

	-- Vida, chakra e nível
	local status = frame(gui, "Status", 12, 8, 268, 92, INK, { BackgroundTransparency = 0.12 }, { round(12), stroke(GOLD, 1.5, 0.45), new("UIScale", {}) })
	frame(status, "Selo", 10, 12, 52, 52, RED, nil, { round(10) })
	label(status.Selo, "Nivel", 0, 3, 52, 32, "1", 27, CREAM, { FontFace = display(), TextXAlignment = Enum.TextXAlignment.Center })
	label(status.Selo, "Rotulo", 0, 32, 52, 14, "NÍVEL", 10, CREAM, { FontFace = font(true), TextXAlignment = Enum.TextXAlignment.Center })
	bar(status, "Vida", 72, 12, 186, 20, RED, "120 / 120")
	bar(status, "Chakra", 72, 37, 186, 20, BLUE, "60 / 60")
	bar(status, "XP", 72, 62, 186, 7, GOLD)
	label(status, "Moedas", 72, 72, 186, 15, "100 moedas", 12, GOLD, { FontFace = font(true) })

	-- Missão atual
	local quest = frame(gui, "Missao", 12, 108, 268, 54, INK, { BackgroundTransparency = 0.3 }, { round(10), new("UIScale", {}) })
	frame(quest, "Marca", 0, 9, 4, 36, RED)
	label(quest, "Titulo", 14, 6, 246, 18, "O Primeiro Treinamento", 14, GOLD, { FontFace = display(), TextTruncate = Enum.TextTruncate.AtEnd })
	label(quest, "Objetivo", 14, 25, 246, 24, "Golpeie os bonecos de treino  0/6", 12, CREAM, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })

	local menuButton = button(gui, "AbrirMenu", 288, 8, 52, 52, "MENU", 12, INK, { BackgroundTransparency = 0.12 }, { round(12), stroke(GOLD, 1.5, 0.45) })
	frame(menuButton, "Pontos", 36, -6, 22, 22, RED, { Visible = false }, { round(U.new(1, 0)) })
	label(menuButton.Pontos, "Valor", 0, 0, 22, 22, "5", 12, CREAM, { FontFace = font(true), TextXAlignment = Enum.TextXAlignment.Center })

	-- Chefe
	local boss = frame(gui, "Chefe", 0, 8, 380, 44, INK, { Position = U2.new(0.5, 30, 0, 8), AnchorPoint = V2.new(0.5, 0), BackgroundTransparency = 1, Visible = false }, { new("UIScale", {}) })
	label(boss, "Nome", 0, 0, 380, 22, "Varkun, o Carrasco Cinzento", 18, rgb(255, 176, 130), { FontFace = display(), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4 })
	bar(boss, "Vida", 0, 25, 380, 16, rgb(240, 104, 50))

	-- Botões de combate
	local actions = new("Frame", { Name = "Acoes", AnchorPoint = V2.new(1, 1), Position = U2.new(1, -16, 1, -12), Size = U2.fromOffset(330, 214), BackgroundTransparency = 1, Parent = gui }, { new("UIScale", {}) })
	local function skill(name, x, y, size, glyph, title, keyName, color)
		local b = button(actions, name, x, y, size, size, "", 14, INK, { BackgroundTransparency = 0.1, ClipsDescendants = false }, { round(U.new(1, 0)), stroke(color, 2.5) })
		label(b, "Simbolo", 0, size * 0.1, size, size * 0.5, glyph, math.floor(size * 0.42), color, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true) })
		label(b, "Titulo", 0, size * 0.6, size, size * 0.2, title, size > 80 and 13 or 10, CREAM, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true) })
		local cd = frame(b, "Recarga", 0, 0, size, size, rgb(8, 9, 20), { BackgroundTransparency = 0.3, Visible = false, ZIndex = 4 }, { round(U.new(1, 0)) })
		label(cd, "Tempo", 0, 0, size, size, "3", 22, CREAM, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = display(), ZIndex = 5 })
		local kw = #keyName > 1 and 42 or 24
		local k = frame(b, "Tecla", size / 2 - kw / 2, -9, kw, 17, CREAM, { ZIndex = 6 }, { round(5) })
		label(k, "Texto", 0, 0, kw, 17, keyName, 11, INK, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true), ZIndex = 7 })
		return b
	end
	skill("ataque", 222, 112, 98, "斬", "ATACAR", "Clique", RED)
	skill("esquiva", 146, 148, 62, "迅", "ESQUIVA", "Shift", GameData.Skills.passo_relampago.color)
	skill("lamina_vento", 142, 74, 64, "風", "LÂMINA", "Q", GameData.Skills.lamina_vento.color)
	skill("esfera_chakra", 194, 20, 64, "玉", "ESFERA", "E", GameData.Skills.esfera_chakra.color)
	skill("pulso_celeste", 264, 20, 64, "波", "PULSO", "R", GameData.Skills.pulso_celeste.color)
	skill("ceu_partido", 70, 100, 62, "空", "CÉU", "F", GameData.Skills.ceu_partido.color)

	-- Poções
	local potions = new("Frame", { Name = "Pocoes", AnchorPoint = V2.new(0.5, 1), Position = U2.new(0.5, 0, 1, -12), Size = U2.fromOffset(120, 56), BackgroundTransparency = 1, Parent = gui }, { new("UIScale", {}) })
	for i, p in { { "vida", "VIDA", "1", RED }, { "chakra", "CHAKRA", "2", BLUE } } do
		local b = button(potions, p[1], (i - 1) * 64, 0, 56, 56, "", 12, INK, { BackgroundTransparency = 0.1 }, { round(12), stroke(p[4], 2) })
		label(b, "Quantidade", 0, 7, 56, 26, "2", 22, CREAM, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = display() })
		label(b, "Titulo", 0, 34, 56, 14, p[2], 10, p[4], { TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true) })
		local k = frame(b, "Tecla", 18, -9, 20, 17, CREAM, nil, { round(5) })
		label(k, "Texto", 0, 0, 20, 17, p[3], 11, INK, { TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true) })
	end

	-- Diálogo
	local talk = button(gui, "Dialogo", 0, 0, 560, 118, "", 14, INK, { Position = U2.new(0.5, 0, 1, -94), AnchorPoint = V2.new(0.5, 1), BackgroundTransparency = 0.04, Visible = false, AutoButtonColor = false, ZIndex = 20 }, { round(14), stroke(GOLD, 2, 0.3), new("UIScale", {}) })
	label(talk, "Nome", 22, 12, 400, 22, "Mestre Hoshin", 18, GREEN, { FontFace = display() })
	label(talk, "Texto", 22, 37, 516, 52, "Atrasado de novo. A névoa acordou antes de você.", 16, CREAM, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	label(talk, "Continuar", 338, 92, 200, 18, "Toque para continuar", 12, DIM, { TextXAlignment = Enum.TextXAlignment.Right })

	-- Avisos
	local toasts = new("Frame", { Name = "Avisos", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, 62), Size = U2.fromOffset(360, 120), BackgroundTransparency = 1, Parent = gui, ZIndex = 30 }, {
		new("UIListLayout", { Padding = U.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	label(toasts, "Modelo", 0, 0, 0, 27, "Missão completa: +120 XP, +50 moedas", 13, CREAM, { BackgroundTransparency = 0.15, BackgroundColor3 = INK, BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Center, FontFace = font(true), Visible = false })
	toasts.Modelo.AutomaticSize = Enum.AutomaticSize.X
	round(8).Parent = toasts.Modelo
	new("UIPadding", { PaddingLeft = U.new(0, 14), PaddingRight = U.new(0, 14), Parent = toasts.Modelo })
	local big = label(gui, "Titulo", 0, 0, 600, 96, "NÍVEL 2", 46, GOLD, { Position = U2.fromScale(0.5, 0.36), AnchorPoint = V2.new(0.5, 0.5), Visible = false, FontFace = display(), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, ZIndex = 25 })
	new("UIStroke", { Color = INK, Thickness = 4, Parent = big })
	frame(gui, "Ferido", 0, 0, 0, 0, rgb(200, 30, 30), { Size = U2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 })

	-- Janelas
	local function window(name, title, w, h)
		local win = new("Frame", {
			Name = name, AnchorPoint = V2.new(0.5, 0.5), Position = U2.fromScale(0.5, 0.5), Size = U2.fromOffset(w, h), BackgroundColor3 = INK,
			BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 40, Parent = gui,
		}, { round(16), stroke(GOLD, 2, 0.3), new("UIScale", {}) })
		label(win, "Titulo", 22, 12, 260, 34, title, 24, CREAM, { FontFace = display() })
		label(win, "Saldo", w - 260, 12, 190, 34, "100 moedas", 15, GOLD, { FontFace = font(true), TextXAlignment = Enum.TextXAlignment.Right })
		button(win, "Fechar", w - 54, 10, 42, 38, "X", 17, RED)
		return win
	end
	-- Linha com nome, descrição e um botão
	local function row(parent, name, i, w, title, desc, action, color)
		local r = frame(parent, name, 0, (i - 1) * 54, w, 48, INK2, nil, { round(9) })
		label(r, "Nome", 14, 5, w - 160, 20, title, 15, CREAM, { FontFace = font(true) })
		label(r, "Descricao", 14, 25, w - 160, 18, desc, 12, DIM, { TextTruncate = Enum.TextTruncate.AtEnd })
		button(r, "Botao", w - 130, 6, 122, 36, action, 13, color)
		return r
	end

	local W, H = 580, 384
	local menu = window("Menu", "Menu", W, H)
	for i, t in { { "Atributos", "Atributos" }, { "Tecnicas", "Técnicas" }, { "Armas", "Armas" } } do
		button(menu, "Aba" .. t[1], 22 + (i - 1) * 128, 54, 120, 36, t[2], 14, i == 1 and RED or INK2)
		new("Frame", { Name = t[1], Position = U2.fromOffset(22, 104), Size = U2.fromOffset(W - 44, 264), BackgroundTransparency = 1, Visible = i == 1, Parent = menu })
	end
	label(menu, "Pontos", W - 202, 54, 180, 36, "0 pontos livres", 14, GOLD, { FontFace = font(true), TextXAlignment = Enum.TextXAlignment.Right })
	for i, id in GameData.AttrOrder do
		local a = GameData.Attrs[id]
		row(menu.Atributos, id, i, W - 44, a.name .. "  0", a.desc, "+1 ponto", GREEN)
	end
	for i, id in GameData.SkillOrder do
		local s = GameData.Skills[id]
		local r = row(menu.Tecnicas, id, i, W - 44, s.name, s.desc, "Bloqueada", RED)
		r.Nome.TextColor3 = s.color
	end
	for i, id in GameData.WeaponOrder do
		local w = GameData.Weapons[id]
		local r = row(menu.Armas, id, i, W - 44, w.name, w.desc, "Equipar", BLUE)
		r.Nome.TextColor3 = w.color
	end

	local shop = window("Loja", "Tenda da Mirei", W, 290)
	local list = new("Frame", { Name = "Itens", Position = U2.fromOffset(22, 62), Size = U2.fromOffset(W - 44, 210), BackgroundTransparency = 1, Parent = shop })
	local i = 0
	for _, id in { "vida", "chakra" } do
		i += 1
		local p = GameData.Potions[id]
		row(list, id, i, W - 44, p.name, p.desc, p.price .. " moedas", GREEN)
	end
	for _, id in GameData.WeaponOrder do
		local w = GameData.Weapons[id]
		if w.price > 0 then
			i += 1
			local r = row(list, id, i, W - 44, w.name, w.desc, w.price .. " moedas", GREEN)
			r.Nome.TextColor3 = w.color
		end
	end
	-- Botões verdes com texto escuro, para dar leitura
	for _, d in gui:GetDescendants() do
		if d:IsA("TextButton") and (d.BackgroundColor3 == GREEN or d.BackgroundColor3 == BLUE) then
			d.TextColor3 = INK
		end
	end
	return gui
end
