-- Gera LendasDoChakra.rbxl.  Uso: lune run tools/build
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local util = require("./util")
local new, rgb = util.new, util.rgb
local Enum = roblox.Enum

-- GameData usa Color3 e Vector3 do Roblox.
local GameData = luau.load(fs.readFile("src/shared/GameData.luau"), {
	debugName = "GameData", environment = { Color3 = roblox.Color3, Vector3 = roblox.Vector3 },
})()

local game = roblox.Instance.new("DataModel")
local function script(class, name, file, parent)
	return new(class, { Name = name, Source = fs.readFile("src/" .. file), Parent = parent })
end

local shared = new("Folder", { Name = "Shared", Parent = game:GetService("ReplicatedStorage") })
script("ModuleScript", "GameData", "shared/GameData.luau", shared)
script("ModuleScript", "Stats", "shared/Stats.luau", shared)
new("Folder", { Name = "Remotes", Parent = game:GetService("ReplicatedStorage") }, {
	new("RemoteEvent", { Name = "Acao" }), new("RemoteEvent", { Name = "Evento" }),
})

local server = new("Folder", { Name = "Servidor", Parent = game:GetService("ServerScriptService") })
script("Script", "Main", "server/Main.server.luau", server)
for _, name in { "Profiles", "Enemies", "Combat" } do
	script("ModuleScript", name, "server/" .. name .. ".luau", server)
end

local models = require("./models")
local storage = new("Folder", { Name = "Modelos", Parent = game:GetService("ServerStorage") })
models.katana(rgb(205, 210, 220)).Parent = storage
for _, m in models.enemies(GameData.Enemies) do
	m.Parent = storage
end

local workspace = game:GetService("Workspace")
workspace.StreamingEnabled = false
workspace.FallenPartsDestroyHeight = -120
require("./world")(GameData).Parent = workspace
local npcs = new("Folder", { Name = "NPCs", Parent = workspace })
for _, m in models.npcs(GameData.Speakers, GameData.Marks) do
	m.Parent = npcs
end
new("Folder", { Name = "Inimigos", Parent = workspace })
local relief = require("./relief")
local terrain = new("Terrain", {
	Name = "Terrain", SmoothGrid = relief.encode(), Decoration = true, WaterColor = rgb(48, 140, 150), WaterTransparency = 0.55, WaterReflectance = 0.6, WaterWaveSize = 0.18, WaterWaveSpeed = 9, Anchored = true, Locked = true, Parent = workspace,
})
for material, color in {
	Grass = rgb(112, 156, 74), LeafyGrass = rgb(92, 134, 68), Ground = rgb(140, 108, 78), Mud = rgb(98, 78, 60), Sand = rgb(206, 184, 140), Pavement = rgb(170, 158, 142),
	Cobblestone = rgb(150, 142, 136), Slate = rgb(120, 116, 120), Rock = rgb(126, 120, 118), Basalt = rgb(70, 64, 76), Snow = rgb(240, 244, 252), Limestone = rgb(190, 180, 164),
} do
	terrain:SetMaterialColor(Enum.Material[material], color)
end
new("Clouds", { Cover = 0.58, Density = 0.6, Color = rgb(255, 236, 226), Parent = terrain })
game:GetService("MaterialService").Use2022Materials = true
workspace.CurrentCamera = new("Camera", {
	Name = "Camera", CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(58, 40, 62), roblox.Vector3.new(-6, 6, -60)), FieldOfView = 70, Parent = workspace,
})

local lighting = game:GetService("Lighting")
for k, v in {
	Ambient = rgb(96, 92, 120), OutdoorAmbient = rgb(136, 130, 160), Brightness = 2.4, ClockTime = 16.4, ExposureCompensation = 0.15, Technology = Enum.Technology.Future, LightingStyle = Enum.LightingStyle.Realistic, ShadowSoftness = 0.25, GeographicLatitude = 32,
	ColorShift_Top = rgb(255, 222, 184), GlobalShadows = true, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.4,
} do
	lighting[k] = v
end
new("Atmosphere", { Density = 0.32, Offset = 0.1, Color = rgb(228, 214, 224), Decay = rgb(150, 130, 170), Glare = 0.2, Haze = 1.6, Parent = lighting })
new("Sky", { Name = "Ceu", Parent = lighting })
new("SunRaysEffect", { Intensity = 0.12, Spread = 0.8, Parent = lighting })
new("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 60, InFocusRadius = 120, NearIntensity = 0, Parent = lighting })
new("BloomEffect", { Intensity = 0.5, Size = 20, Threshold = 1.4, Parent = lighting })
new("ColorCorrectionEffect", { Saturation = 0.14, Contrast = 0.06, TintColor = rgb(255, 250, 244), Parent = lighting })

local starterGui = game:GetService("StarterGui")
require("./gui")(GameData).Parent = starterGui
local starter = game:GetService("StarterPlayer")
starter.CameraMaxZoomDistance = 45
starter.EnableMouseLockOption = false -- Shift é a esquiva
local playerScripts = new("StarterPlayerScripts", { Name = "StarterPlayerScripts", Parent = starter })
local client = script("LocalScript", "Cliente", "client/Main.client.luau", playerScripts)
for _, name in { "Hud", "Fx", "Animate" } do
	script("ModuleScript", name, "client/" .. name .. ".luau", client)
end
-- Um script "Health" vazio desliga a regeneração padrão do Roblox.
new("StarterCharacterScripts", { Name = "StarterCharacterScripts", Parent = starter }, {
	new("Script", { Name = "Health", Source = "-- Vazio de propósito: a regeneração fica em ServerScriptService.Servidor.Combat\n" }),
})
game:GetService("Players").RespawnTime = 4

fs.writeFile("LendasDoChakra.rbxl", roblox.serializePlace(game))
print("LendasDoChakra.rbxl gerado com " .. #game:GetDescendants() .. " objetos")
