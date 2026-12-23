-- Confere se dá para andar da vila até a arena e se ninguém nasce dentro d'água ou enterrado.
local relief = require("../tools/relief")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local game = roblox.deserializePlace(fs.readFile("LendasDoChakra.rbxl"))
local source = fs.readFile("src/shared/GameData.luau")
local bad = 0
local function check(ok, text)
	if not ok then
		bad += 1
		print("FALHA: " .. text)
	end
end
local worst = 0
for i = 1, #relief.path - 1 do
	local a, b = relief.path[i], relief.path[i + 1]
	local n = math.ceil(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / 4)
	for k = 0, n - 1 do
		local x1, z1 = a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n
		local x2, z2 = a[1] + (b[1] - a[1]) * (k + 1) / n, a[2] + (b[2] - a[2]) * (k + 1) / n
		if not (z1 < -122 and z1 > -180) then -- trecho da ponte
			local d = math.sqrt((x1 - x2) ^ 2 + (z1 - z2) ^ 2)
			local s = math.abs(relief.height(x2, z2) - relief.height(x1, z1)) / math.max(d, 0.1)
			worst = math.max(worst, s)
			check(s < 0.9, `subida de {s} em {x1}, {z1}`)
			check(relief.height(x1, z1) > relief.water(x1, z1), `caminho alagado em {x1}, {z1}`)
		end
	end
end
print(string.format("Subida mais forte do caminho: %.0f graus", math.deg(math.atan(worst))))
for _, z in { -126, -176 } do
	print("Cabeceira da ponte", z, "terreno", relief.height(0, z))
	check(math.abs(relief.height(0, z) - 0.7) < 2, "ponte desencontrada em " .. z)
end
local spawns = 0
for kind, zone, x, z in source:gmatch('{ "(%l+)", "(%l+)", (%-?%d+), (%-?%d+)') do
	spawns += 1
	x, z = tonumber(x), tonumber(z)
	check(relief.height(x, z) > relief.water(x, z) + 1, `{kind} nasce na água em {x}, {z}`)
	local s = math.max(math.abs(relief.height(x + 4, z) - relief.height(x - 4, z)), math.abs(relief.height(x, z + 4) - relief.height(x, z - 4))) / 8
	check(s < 0.8, `{kind} nasce em barranco em {x}, {z}: {s}`)
end
check(spawns > 10, "poucos inimigos lidos: " .. spawns)
-- Peças sólidas no meio do caminho
for _, p in game.Workspace.Mapa:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.ClassName ~= "Terrain" and p.Name ~= "Parede" and p.Parent.Name ~= "Templo" and p.Parent.Name ~= "Ponte" and p.Parent.Name ~= "SalaoDoMestre" and p.Parent.Name ~= "Fonte" then
		local at, r = p.CFrame.Position, math.min(p.Size.X, p.Size.Z) / 2
		local foot = at.Y - p.Size.Y / 2 - relief.height(at.X, at.Z)
		if at.Z < -40 and at.Z > -640 and foot < 5 and relief.pathDistance(at.X, at.Z) - r < 3 then
			check(false, `{p.Parent.Name}.{p.Name} atrapalha o caminho em {at}`)
		end
	end
end
print(bad == 0 and "RELEVO OK" or bad .. " problemas")
