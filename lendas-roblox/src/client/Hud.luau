--!strict
-- Liga a interface do StarterGui aos dados do jogo. O visual é editado no Studio;
-- aqui só mudam textos, barras e o que está visível.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GameData = require(ReplicatedStorage.Shared.GameData)
local Stats = require(ReplicatedStorage.Shared.Stats)

local player = Players.LocalPlayer
local gui: any = player:WaitForChild("PlayerGui"):WaitForChild("Interface")
local camera = workspace.CurrentCamera
local enemies = workspace:WaitForChild("Inimigos")

local Hud = {
	gui = gui,
	profile = nil :: Stats.Profile?,
	send = function(_kind: string, _a: any?, _b: any?) end,
}

local GRAY, GREEN, RED = Color3.fromRGB(150, 132, 120), Color3.fromRGB(94, 176, 96), Color3.fromRGB(206, 54, 44)
local BLUE, TAB = Color3.fromRGB(74, 142, 226), Color3.fromRGB(126, 98, 84)
local MAP_SCALE = 0.55 -- a mesma de tools/gui.luau

local function tween(object: Instance, time: number, goal: { [string]: any })
	local t = TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function setBar(bar: any, value: number, max: number)
	local pct = math.clamp(value / math.max(1, max), 0, 1)
	tween(bar.Cheia, 0.15, { Size = UDim2.fromScale(pct, 1) })
	local text = bar:FindFirstChild("Texto")
	if text then
		text.Text = `{math.floor(value)} / {math.floor(max)}`
	end
end

-- Mostra ou apaga um botão de linha.
local function setButton(button: any, text: string, color: Color3?)
	button.Text = text
	button.Active = color ~= nil
	button.AutoButtonColor = color ~= nil
	button.BackgroundColor3 = color or GRAY
end

-- Avisos ---------------------------------------------------------------
local toastOrder = 0
function Hud.toast(text: string)
	toastOrder += 1
	local toast = gui.Avisos.Modelo:Clone()
	toast.Name = "Aviso"
	toast.Text = text
	toast.LayoutOrder = toastOrder
	toast.Visible = true
	toast.Parent = gui.Avisos
	task.delay(3.2, function()
		tween(toast, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 }).Completed:Wait()
		toast:Destroy()
	end)
end

local titleTicket = 0
function Hud.title(text: string)
	titleTicket += 1
	local ticket = titleTicket
	gui.Titulo.Text = text
	gui.Titulo.TextTransparency = 0
	gui.Titulo.UIStroke.Transparency = 0
	gui.Titulo.Visible = true
	task.delay(2, function()
		if ticket == titleTicket then
			tween(gui.Titulo, 0.6, { TextTransparency = 1 })
			tween(gui.Titulo.UIStroke, 0.6, { Transparency = 1 }).Completed:Wait()
			if ticket == titleTicket then
				gui.Titulo.Visible = false
			end
		end
	end)
end

function Hud.hurt()
	gui.Ferido.BackgroundTransparency = 0.65
	tween(gui.Ferido, 0.4, { BackgroundTransparency = 1 })
end

-- Diálogo ----------------------------------------------------------------
local queue: { { string } } = {}
local lineTicket = 0
local function nextLine()
	lineTicket += 1
	local line = table.remove(queue, 1)
	gui.Dialogo.Visible = line ~= nil
	if not line then
		return
	end
	local speaker = GameData.Speakers[line[1]]
	gui.Dialogo.Nome.Text = speaker.name
	gui.Dialogo.Etiqueta.Visible = speaker.name ~= ""
	gui.Dialogo.Nome.TextColor3 = speaker.color
	gui.Dialogo.Texto.Text = line[2]
	local ticket = lineTicket
	task.spawn(function()
		local length = utf8.len(line[2]) or #line[2]
		for i = 1, length, 2 do
			if ticket ~= lineTicket then
				return
			end
			gui.Dialogo.Texto.MaxVisibleGraphemes = i
			task.wait(0.02)
		end
		gui.Dialogo.Texto.MaxVisibleGraphemes = -1
	end)
	-- Passa sozinho para não prender ninguém no meio de uma luta.
	task.delay(4 + #line[2] * 0.045, function()
		if ticket == lineTicket then
			nextLine()
		end
	end)
end
function Hud.dialogue(id: string)
	for _, line in GameData.Dialogues[id] or {} do
		table.insert(queue, line)
	end
	if not gui.Dialogo.Visible then
		nextLine()
	end
end

-- Falas durante a luta viram aviso, para não cobrir o jogo.
function Hud.shout(id: string)
	for _, line in GameData.Dialogues[id] or {} do
		Hud.toast(`{GameData.Speakers[line[1]].name}: {line[2]}`)
	end
end

-- Recargas -----------------------------------------------------------------
local cooldowns: { [string]: number } = {}
function Hud.cooldown(id: string, time: number)
	cooldowns[id] = os.clock() + time
end

-- Janelas --------------------------------------------------------------------
local TABS = { "Atributos", "Tecnicas", "Armas" }
local function showTab(name: string)
	for _, tab in TABS do
		gui.Menu[tab].Visible = tab == name
		gui.Menu["Aba" .. tab].BackgroundColor3 = if tab == name then RED else TAB
	end
end
function Hud.isOpen(): boolean
	return gui.Menu.Visible or gui.Loja.Visible
end
function Hud.close()
	gui.Menu.Visible = false
	gui.Loja.Visible = false
end
function Hud.toggleMenu()
	local open = not gui.Menu.Visible
	Hud.close()
	gui.Menu.Visible = open
end
function Hud.openShop()
	Hud.close()
	gui.Loja.Visible = true
end

function Hud.setProfile(p: Stats.Profile)
	Hud.profile = p
	gui.Status.Selo.Nivel.Text = tostring(p.level)
	gui.Status.Moedas.Text = tostring(p.coins)
	setBar(gui.Status.XP, p.xp, if p.level >= GameData.MAX_LEVEL then 1 else Stats.xpToNext(p.level))
	local quest, objective = GameData.Quests[p.quest], Stats.objective(p)
	gui.Missao.Titulo.Text = quest.title
	gui.Missao.Objetivo.Text = if objective.count > 1 then `{objective.text}  {p.count}/{objective.count}` else objective.text
	gui.AbrirMenu.Pontos.Visible = p.points > 0
	gui.AbrirMenu.Pontos.Valor.Text = tostring(math.min(p.points, 99))
	for id in GameData.Potions do
		gui.Pocoes[id].Quantidade.Text = tostring(p.potions[id])
	end
	for id in GameData.Skills do
		local button = gui.Acoes:FindFirstChild(id)
		if button then
			button.Visible = p.skills[id] ~= nil
		end
	end

	gui.Menu.Saldo.Text = tostring(p.coins)
	gui.Loja.Saldo.Text = tostring(p.coins)
	gui.Menu.Pontos.Text = `{p.points} pontos livres`
	for _, id in GameData.AttrOrder do
		local row = gui.Menu.Atributos[id]
		row.Nome.Text = `{GameData.Attrs[id].name}  {p.attrs[id]}`
		setButton(row.Botao, "+1 ponto", if p.points > 0 then GREEN else nil)
	end
	for _, id in GameData.SkillOrder do
		local row, level = gui.Menu.Tecnicas[id], p.skills[id]
		if not level then
			row.Nome.Text = GameData.Skills[id].name
			setButton(row.Botao, "Bloqueada", nil)
		else
			row.Nome.Text = `{GameData.Skills[id].name}  Nv {level}`
			if level >= GameData.SKILL_MAX_LEVEL then
				setButton(row.Botao, "Nível máximo", nil)
			else
				local cost = Stats.upgradeCost(id, level)
				setButton(row.Botao, `Subir: {cost}`, if p.coins >= cost then GREEN else nil)
			end
		end
	end
	for _, id in GameData.WeaponOrder do
		local button = gui.Menu.Armas[id].Botao
		if p.weapon == id then
			setButton(button, "Em uso", nil)
		elseif p.owned[id] then
			setButton(button, "Equipar", BLUE)
		else
			setButton(button, "Não encontrada", nil)
		end
	end
	for _, row in gui.Loja.Itens:GetChildren() do
		local weapon, potion = GameData.Weapons[row.Name], GameData.Potions[row.Name]
		local price = if weapon then weapon.price elseif potion then potion.price else 0
		if weapon and p.owned[row.Name] then
			setButton(row.Botao, "Comprada", nil)
		else
			setButton(row.Botao, `{price} moedas`, if p.coins >= price then GREEN else nil)
		end
	end
end

-- Atualização por quadro: vida, chakra, recargas e chefe.
function Hud.update()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		setBar(gui.Status.Vida, humanoid.Health, humanoid.MaxHealth)
	end
	local chakra, maxChakra = player:GetAttribute("Chakra") or 0, player:GetAttribute("MaxChakra") or 1
	setBar(gui.Status.Chakra, chakra :: number, maxChakra :: number)
	for _, button in gui.Acoes:GetChildren() do
		if button:IsA("TextButton") then
			local b = button :: any
			local left = (cooldowns[button.Name] or 0) - os.clock()
			b.Recarga.Visible = left > 0
			if left > 0 then
				b.Recarga.Tempo.Text = if left >= 1 then tostring(math.ceil(left)) else string.format("%.1f", left)
			end
			local skill = GameData.Skills[button.Name]
			if skill then
				local enough = if skill.secret then (chakra :: number) >= (maxChakra :: number) - 1 else (chakra :: number) >= skill.cost
				b.Apagado.Visible = not enough
			end
		end
	end
	local boss = enemies:FindFirstChild("varkun")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = boss ~= nil and root ~= nil and ((boss :: Model):GetPivot().Position - root.Position).Magnitude < 130
	gui.Chefe.Visible = near
	if near and boss then
		setBar(gui.Chefe.Vida, (boss:GetAttribute("Hp") or 0) :: number, (boss:GetAttribute("MaxHp") or 1) :: number)
	end
end

-- Minimapa: o plano desliza por baixo do jogador, que fica no centro.
local dots: { any } = {}
local function mapPoint(position: Vector3): UDim2
	local b = GameData.BOUNDS
	return UDim2.fromOffset((position.X + b.x) * MAP_SCALE, (position.Z - b.zMin) * MAP_SCALE)
end
function Hud.updateMap(position: Vector3, look: Vector3, goal: Vector3?, place: string)
	local plan = gui.Minimapa.Janela.Plano
	local at = mapPoint(position)
	plan.Position = UDim2.fromOffset(66 - at.X.Offset, 66 - at.Y.Offset)
	gui.Minimapa.Janela.Voce.Rotation = math.deg(math.atan2(look.X, -look.Z)) + 45
	gui.Minimapa.Lugar.Nome.Text = place
	if goal then
		-- Objetivo longe fica preso na borda do mapa, apontando a direção.
		local reach = 56 / MAP_SCALE
		plan.Objetivo.Position = mapPoint(position + Vector3.new(math.clamp(goal.X - position.X, -reach, reach), 0, math.clamp(goal.Z - position.Z, -reach, reach)))
	end
	local used = 0
	for _, model in enemies:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		if model.Name ~= "boneco" and root and root:IsA("BasePart") and (root.Position - position).Magnitude < 160 then
			used += 1
			if not dots[used] then
				dots[used] = plan.Inimigo:Clone()
				dots[used].Name = "Ponto"
				dots[used].Parent = plan
			end
			dots[used].Position = mapPoint(root.Position)
			dots[used].Visible = true
		end
	end
	for i = used + 1, #dots do
		dots[i].Visible = false
	end
end

-- Durante a abertura, só o título aparece.
local HIDDEN = { "Status", "Missao", "Minimapa", "AbrirMenu", "Acoes", "Pocoes" }
function Hud.showGame(visible: boolean)
	for _, name in HIDDEN do
		gui[name].Visible = visible
	end
	gui.Abertura.Visible = not visible
end

-- Ajusta tamanhos para celular, tablet e computador.
function Hud.layout(touch: boolean)
	local view = camera.ViewportSize
	local small = math.min(view.X, view.Y) < 500
	local scale = if small then 0.82 else math.clamp(view.Y / 800, 1, 1.35)
	for _, name in { "Status", "Missao", "Chefe", "Acoes", "Pocoes" } do
		gui[name].UIScale.Scale = scale
	end
	gui.Missao.Position = UDim2.fromOffset(12, 14 + 92 * scale)
	local mini = if small then 0.72 else scale
	gui.Minimapa.UIScale.Scale = mini
	gui.AbrirMenu.Position = UDim2.new(1, -28 - 132 * mini, 0, 12)
	gui.Chefe.UIScale.Scale = if small then 0.62 else scale
	gui.Dialogo.UIScale.Scale = math.min(scale, (view.X - 40) / 620)
	-- No celular o diálogo sobe, para não cobrir os botões.
	gui.Dialogo.AnchorPoint = Vector2.new(0.5, if small then 0 else 1)
	gui.Dialogo.Position = if small then UDim2.new(0.5, 0, 0, 40) else UDim2.new(0.5, 0, 1, -36 - 66 * scale)
	gui.Avisos.Position = UDim2.new(0.5, 0, 0, if small then 46 else 20 + 56 * scale)
	gui.Abertura.Logo.UIScale.Scale = math.min(1.4, (view.X - 20) / 640, (view.Y - 20) / 340)
	-- No toque, sobra espaço à direita para o botão de pulo do Roblox.
	local right = if not touch then 16 elseif small then 104 else 186
	gui.Acoes.Position = UDim2.new(1, -right, 1, -12)
	if touch then
		gui.Pocoes.Position = UDim2.new(0.5, if small then -50 else 0, 1, -12)
	end
	for _, holder in { gui.Acoes, gui.Pocoes } do
		for _, button in holder:GetChildren() do
			if button:IsA("TextButton") then
				(button :: any).Tecla.Visible = not touch
			end
		end
	end
	for _, name in { "Menu", "Loja" } do
		local w = gui[name]
		w.UIScale.Scale = math.min(1.3, (view.X - 24) / w.Size.X.Offset, (view.Y - 74) / w.Size.Y.Offset)
	end
end

function Hud.start()
	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok then
			gui.Status.Retrato.Foto.Image = image
		end
	end)
	gui.Dialogo.Activated:Connect(nextLine)
	gui.AbrirMenu.Activated:Connect(Hud.toggleMenu)
	gui.Menu.Fechar.Activated:Connect(Hud.close)
	gui.Loja.Fechar.Activated:Connect(Hud.close)
	for _, tab in TABS do
		gui.Menu["Aba" .. tab].Activated:Connect(function()
			showTab(tab)
		end)
	end
	local groups: { { any } } = { { gui.Menu.Atributos, "ponto" }, { gui.Menu.Tecnicas, "melhorar" }, { gui.Menu.Armas, "equipar" }, { gui.Loja.Itens, "comprar" } }
	for _, group in groups do
		for _, row in group[1]:GetChildren() do
			row.Botao.Activated:Connect(function()
				if row.Botao.Active then
					Hud.send(group[2], row.Name)
				end
			end)
		end
	end
end

return Hud
