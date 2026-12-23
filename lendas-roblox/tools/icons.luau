-- Ícones desenhados só com quadros, cantos, contornos e degradês (não precisam de imagem enviada).
local roblox = require("@lune/roblox")
local util = require("./util")
local new, rgb = util.new, util.rgb
local U2, U, V2 = roblox.UDim2, roblox.UDim, roblox.Vector2
local icons = {}

-- x, y, w, h em fração do ícone, a partir do centro
local function shape(parent, name, x, y, w, h, rot, color, corner, color2, gradRot)
	local f = new("Frame", {
		Name = name, AnchorPoint = V2.new(0.5, 0.5), Position = U2.fromScale(0.5 + x, 0.5 + y), Size = U2.fromScale(w, h), Rotation = rot or 0,
		BackgroundColor3 = color2 and rgb(255, 255, 255) or color, BorderSizePixel = 0,
	})
	if corner then
		new("UICorner", { CornerRadius = U.new(corner, 0), Parent = f })
	end
	if color2 then
		new("UIGradient", { Color = roblox.ColorSequence.new(color, color2), Rotation = gradRot or 90, Parent = f })
	end
	f.Parent = parent
	return f
end
local function ring(parent, x, y, d, t, color, arc, rot)
	local f = shape(parent, "Anel", x, y, d, d, rot or 0, color, 0.5)
	f.BackgroundTransparency = 1
	local s = new("UIStroke", { Color = color, Thickness = t, Parent = f })
	if arc then
		new("UIGradient", { Transparency = roblox.NumberSequence.new({
			roblox.NumberSequenceKeypoint.new(0, 0), roblox.NumberSequenceKeypoint.new(arc, 0.1),
			roblox.NumberSequenceKeypoint.new(math.min(0.98, arc + 0.18), 1), roblox.NumberSequenceKeypoint.new(1, 1),
		}), Parent = s })
	end
	return f
end
local WHITE, STEEL, GOLD = rgb(255, 255, 255), rgb(150, 176, 205), rgb(255, 206, 104)

local function sword(p, blade, blade2)
	shape(p, "Fio", 0.09, -0.09, 0.13, 0.78, 45, blade or WHITE, 0.4, blade2 or STEEL, 0)
	shape(p, "Guarda", -0.2, 0.2, 0.36, 0.09, 45, GOLD, 0.5)
	shape(p, "Cabo", -0.3, 0.3, 0.12, 0.26, 45, rgb(120, 44, 48), 0.3)
end
local function flask(p, c, c2)
	shape(p, "Rolha", 0, -0.4, 0.2, 0.14, 0, rgb(170, 116, 74), 0.3)
	shape(p, "Gargalo", 0, -0.24, 0.24, 0.24, 0, rgb(224, 240, 250), 0.1)
	shape(p, "Vidro", 0, 0.13, 0.72, 0.68, 0, rgb(224, 240, 250), 0.5)
	shape(p, "Liquido", 0, 0.15, 0.6, 0.56, 0, c, 0.5, c2)
	shape(p, "Brilho", -0.15, 0.04, 0.12, 0.2, 25, WHITE, 0.5).BackgroundTransparency = 0.25
end
local draw = {}
function draw.ataque(p)
	ring(p, 0, 0, 0.86, 3, rgb(255, 170, 120), 0.42, -45)
	sword(p)
end
function draw.lamina_vento(p)
	for i = 0, 2 do
		ring(p, -0.12 + i * 0.15, 0, 0.74 - i * 0.08, 4 - i * 0.6, i == 0 and WHITE or rgb(126, 240, 208), 0.3, 180 - 25)
	end
	shape(p, "Risco", 0.12, -0.3, 0.42, 0.06, -14, rgb(200, 255, 238), 0.5)
	shape(p, "Risco", 0.16, 0.28, 0.5, 0.06, 12, rgb(200, 255, 238), 0.5)
end
function draw.esfera_chakra(p)
	shape(p, "Aura", 0, 0, 0.84, 0.84, 0, rgb(60, 130, 255), 0.5).BackgroundTransparency = 0.6
	shape(p, "Bola", 0, 0, 0.62, 0.62, 0, rgb(160, 220, 255), 0.5, rgb(36, 100, 240), 60)
	shape(p, "Brilho", -0.1, -0.11, 0.2, 0.15, -30, WHITE, 0.5)
	ring(p, 0, 0, 0.92, 2.5, rgb(170, 225, 255), 0.4, 30)
	ring(p, 0, 0, 0.44, 2, WHITE, 0.35, 200)
end
function draw.pulso_celeste(p)
	ring(p, 0, 0, 0.9, 2, rgb(150, 190, 255))
	ring(p, 0, 0, 0.62, 3, rgb(190, 220, 255))
	for i = 0, 3 do
		shape(p, "Raio", 0, 0, 0.09, 1, i * 45, WHITE, 0.5, rgb(130, 180, 255), 90)
	end
	shape(p, "Centro", 0, 0, 0.34, 0.34, 0, WHITE, 0.5, rgb(160, 205, 255))
end
function draw.ceu_partido(p)
	shape(p, "Lua", 0, 0, 0.78, 0.78, 0, rgb(236, 206, 255), 0.5, rgb(118, 66, 220), 50)
	shape(p, "Corte", 0, 0, 0.16, 1.16, 38, WHITE, 0.5, rgb(230, 200, 255), 90)
	shape(p, "Fenda", 0.08, 0.02, 0.05, 0.98, 38, rgb(46, 20, 90), 0.5)
end
function draw.esquiva(p)
	shape(p, "Raio", 0.08, -0.2, 0.2, 0.56, 28, rgb(255, 246, 170), 0.12, rgb(255, 206, 60))
	shape(p, "Raio", 0, 0.02, 0.52, 0.15, -14, rgb(255, 226, 100), 0.12)
	shape(p, "Raio", -0.08, 0.22, 0.17, 0.54, 28, rgb(255, 214, 80), 0.12, rgb(255, 160, 40))
	for i = 0, 1 do
		shape(p, "Vento", -0.36, -0.12 + i * 0.2, 0.2, 0.06, 0, WHITE, 0.5).BackgroundTransparency = 0.35
	end
end
draw.passo_relampago = draw.esquiva
function draw.vida(p)
	flask(p, rgb(255, 110, 110), rgb(196, 24, 46))
end
function draw.chakra(p)
	flask(p, rgb(120, 200, 255), rgb(28, 92, 226))
end
function draw.moeda(p)
	shape(p, "Moeda", 0, 0, 0.92, 0.92, 0, rgb(255, 224, 130), 0.5, rgb(222, 146, 40))
	ring(p, 0, 0, 0.66, 1.5, rgb(166, 98, 24))
	shape(p, "Furo", 0, 0, 0.24, 0.24, 0, rgb(130, 74, 20), 0.1)
end
function draw.menu(p)
	shape(p, "Papel", 0, 0, 0.62, 0.7, 0, rgb(255, 244, 220), 0.05, rgb(226, 200, 156))
	for _, y in { -0.38, 0.38 } do
		shape(p, "Rolo", 0, y, 0.86, 0.16, 0, rgb(226, 80, 58), 0.5, rgb(150, 34, 32))
	end
	for i = -1, 1 do
		shape(p, "Linha", 0, i * 0.15, 0.4, 0.05, 0, rgb(120, 84, 60), 0.5)
	end
end
function draw.forca(p)
	sword(p, rgb(255, 236, 220), rgb(230, 110, 80))
end
function draw.defesa(p)
	shape(p, "Escudo", 0, -0.12, 0.72, 0.5, 0, rgb(120, 180, 240), 0.14, rgb(70, 120, 200))
	shape(p, "Ponta", 0, 0.12, 0.51, 0.51, 45, rgb(70, 120, 200), 0.12)
	shape(p, "Cruz", 0, -0.02, 0.1, 0.56, 0, GOLD, 0.4)
	shape(p, "Cruz", 0, -0.12, 0.48, 0.1, 0, GOLD, 0.4)
end
draw["atributo_vida"] = function(p)
	for _, x in { -0.17, 0.17 } do
		shape(p, "Lobo", x, -0.13, 0.46, 0.46, 0, rgb(240, 72, 78), 0.5)
	end
	shape(p, "Base", 0, 0.07, 0.46, 0.46, 45, rgb(240, 72, 78), 0.08)
	shape(p, "Brilho", -0.2, -0.2, 0.14, 0.1, -35, WHITE, 0.5)
end
draw["atributo_chakra"] = draw.esfera_chakra
draw.velocidade = draw.esquiva
function icons.weapon(p, color)
	sword(p, color:Lerp(WHITE, 0.6), color)
end

function icons.add(parent, id, x, y, size, color)
	local holder = new("Frame", { Name = "Icone", Position = U2.fromOffset(x, y), Size = U2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	if color then
		icons.weapon(holder, color)
	else
		draw[id](holder)
	end
	return holder
end
icons.shape, icons.ring = shape, ring
return icons
