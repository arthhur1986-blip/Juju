--!strict
--[[
	HudSlots (controller) — slots de ação do HUD (seção 10)
	Barra inferior com os 4 slots numerados e o slot da ult (G), cada um com o nome da habilidade
	(Strings stand.<Id>.ability.<N>.name, já ciente do estágio do Stand), a tecla atual (remapeável)
	e a recarga (Cooldown/Sync via CombatClient). Slot sem habilidade fica apagado. O slot da ult
	mostra a carga por baixo e pulsa quando está cheia.
	Recusa (AbilityClient.Denied): o slot pisca vermelho, o motivo aparece acima da barra e toca
	Sfx.UI.Denied.
	Em aparelho só de toque a barra some: os botões do TouchControls fazem o papel dos slots e se
	registram aqui (attach), recebendo o mesmo nome, recarga e flash. Dash e Passiva são barras menores sem texto no PC. Invocar só aparece no toque.

	API pública:
		HudSlots.attach(chave, widget)     -- chave: 1–4 | "Ult" | "Dash" | "ToggleStand"
		HudSlots.showMessage(texto)        -- faixa curta acima da barra (recusa, aviso de troca)
	Dependências: CombatClient, AbilityClient, Settings; núcleo (Config, Constants, Strings, AssetIds).
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Client = script.Parent.Parent
local StandCatalog = require(Client:WaitForChild("Stand"):WaitForChild("StandCatalog"))
local Audio = require(Client:WaitForChild("Fx"):WaitForChild("Audio"))
local UiFolder = Client:WaitForChild("Ui")
local Theme = require(UiFolder:WaitForChild("Theme"))
local UiKit = require(UiFolder:WaitForChild("UiKit"))
local SlotWidget = require(UiFolder:WaitForChild("SlotWidget"))

local HudSlots = {
	Name = "HudSlots",
	Dependencies = { "CombatClient", "AbilityClient", "Settings", "Input" },
}

local BAR_KEYS: { any } = { 1, 2, 3, 4 }
local ACTION_FOR: { [any]: string } = {
	[1] = "Ability1",
	[2] = "Ability2",
	[3] = "Ability3",
	[4] = "Ability4",
	Ult = "Ultimate",
	Passive = "Passive",
	Dash = "Dash",
	ToggleStand = "ToggleStand",
}
local SLOT_SIZE = Theme.Layout.SlotWidth
local SLOT_GAP = Theme.Layout.Gap
local BAR_BOTTOM = Theme.Layout.Bottom

local deps: Types.Deps = {}
local hud: any
local attributes: any
local ultimateMax = 100
local widgets: { [any]: { SlotWidget.Widget } } = {}
local durations: { [any]: number } = {} -- duração da última recarga de cada chave (a sombra começa certa)
local message: TextLabel? = nil
local messageToken = 0
local messageTween: Tween? = nil
local messageStrokeTween: Tween? = nil
local characterConnections: { RBXScriptConnection } = {}

local function touchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function nameFor(standId: string?, key: any, spec: any): string
	if key == "Ult" and spec == nil then return deps.Strings.get("hud.ultimate") end
	if key == "Dash" or key == "ToggleStand" then
		if key == "Dash" then return deps.Strings.get("hud.dashShort") end
		local character = Players.LocalPlayer.Character
		return deps.Strings.get(if character and character:GetAttribute(attributes.StandSummoned) then "hud.store" else "hud.summon")
	end
	if spec == nil or standId == nil then
		return "—"
	end
	local stringKey = if key == "Ult" then `stand.{standId}.ultimate.name` elseif key == "Passive" then `stand.{standId}.passiveAttack.name` else `stand.{standId}.ability.{key}.name`
	return if deps.Strings.has(stringKey) then deps.Strings.get(stringKey) else spec.Id
end

local function ultFraction(): number
	local charge = Players.LocalPlayer:GetAttribute(attributes.Ultimate)
	return if typeof(charge) == "number" then charge / ultimateMax else 0
end

local function refreshKey(key: any, widget: SlotWidget.Widget)
	local character = Players.LocalPlayer.Character
	local view = if character then StandCatalog.viewOf(character) else nil
	local standId = if character then StandCatalog.standIdOf(character) else nil
	local isHeavy = key == "Passive" and character ~= nil and character:GetAttribute(attributes.StandSummoned) ~= true
	local spec = if isHeavy then deps.Config.Combat.Heavy elseif view == nil then nil elseif key == "Ult" then view.Ultimate elseif key == "Passive" then view.PassiveAttack elseif typeof(key) == "number" then view.Abilities[key] else true
	widget:setName(if isHeavy then "Pesado" else nameFor(standId, key, spec))
	widget:setAvailable(spec ~= nil)
	widget:setTag(if typeof(spec)=="table" and spec.Type=="Counter" then deps.Strings.get("hud.counter") else "")
	widget:setAccent(if view then view.Visuals.Color else Theme.Colors.Accent)
	widget:setKey(if touchOnly() then "" else UiKit.keyText(deps.Settings.keyFor(ACTION_FOR[key])))
	if key == "Ult" then
		local fraction = ultFraction()
		widget:setFill(fraction)
		widget:pulse(spec ~= nil and fraction >= 1)
	end
	local cooldownKey = if isHeavy then "Heavy" else key
	local endsAt = deps.CombatClient.cooldownEnd(cooldownKey)
	widget:cooldown(endsAt, durations[cooldownKey] or (endsAt - workspace:GetServerTimeNow()))
end

local function refreshAll()
	for key, list in widgets do
		for _, widget in list do
			refreshKey(key, widget)
		end
	end
end

function HudSlots.attach(key: any, widget: SlotWidget.Widget)
	widgets[key] = widgets[key] or {}
	table.insert(widgets[key], widget)
	refreshKey(key, widget)
end

function HudSlots.showMessage(text: string)
 local label = message
 if label == nil then return end
 if messageTween then messageTween:Cancel() end
 if messageStrokeTween then messageStrokeTween:Cancel() end
 messageToken += 1
 local token = messageToken
 local stroke = label:FindFirstChildOfClass("UIStroke")
 label.Text = text; label.TextTransparency = 0; label.Visible = true
 if stroke then stroke.Transparency = 0 end
 task.delay(hud.DeniedTextTime, function()
  if token ~= messageToken then return end
  local fade = TweenService:Create(label, TweenInfo.new(.2), {TextTransparency=1})
  messageTween = fade
  fade.Completed:Once(function()
   if token == messageToken then label.Visible = false end
  end)
  if stroke then
   messageStrokeTween = TweenService:Create(stroke, TweenInfo.new(.2), {Transparency=1})
   messageStrokeTween:Play()
  end
  fade:Play()
 end)
end

local function build()
 local gui=UiKit.screen("HudSlots",Theme.Layer.Hud)
 local bar=UiKit.new("Frame",{Name="Bar",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,1),Size=UDim2.fromOffset(Theme.Layout.CombatWidth,Theme.Layout.SlotHeight),Visible=not touchOnly(),Parent=gui})
 local scaling=UiKit.new("UIScale",{Parent=bar})
 for index,key in BAR_KEYS do
  local widget=SlotWidget.new(bar,{Size=UDim2.fromOffset(SLOT_SIZE,Theme.Layout.SlotHeight),Position=UDim2.fromOffset((index-1)*(SLOT_SIZE+SLOT_GAP),0),Square=true,Button=true,ReferenceStyle=true,PlainBorder=true})
  widget.Root.Name="Ability"..tostring(key)
  HudSlots.attach(key,widget)
  widget.Root.Activated:Connect(function() deps.Input.press(ACTION_FOR[key],true);deps.Input.press(ACTION_FOR[key],false) end)
 end
 local auxiliary: {[string]:SlotWidget.Widget}={}
 for _,key in {"Dash","Passive"} do
  local widget=SlotWidget.new(bar,{Size=UDim2.fromOffset(Theme.Layout.AuxiliaryWidth,16),VisualHeight=Theme.Layout.AuxiliaryHeight,Square=true,Minimal=true,Button=true,Palette=Theme.ActionColors[key],ReferenceStyle=true})
  widget.Root.Name=key;auxiliary[key]=widget;HudSlots.attach(key,widget)
  widget.Root.Activated:Connect(function() deps.Input.press(key,true);deps.Input.press(key,false) end)
 end
 local function layout()
  local camera=workspace.CurrentCamera;if not camera then return end
  -- O simulador pode habilitar teclado depois de criar a interface de toque.
  -- A existencia da GUI de toque evita desenhar os dois conjuntos ao mesmo tempo.
  bar.Visible=not touchOnly() and Players.LocalPlayer.PlayerGui:FindFirstChild("TouchControls")==nil
  local scale=Theme.CombatScale(camera.ViewportSize)
  scaling.Scale=scale
  bar.Position=UDim2.new(.5,0,1,-BAR_BOTTOM*scale)
  local x=(Theme.Layout.CombatWidth-Theme.Layout.UltimateWidth)/2
  local y=-Theme.Layout.SlotsGap-Theme.Layout.AuxiliaryHeight-(16-Theme.Layout.AuxiliaryHeight)/2
  auxiliary.Dash.Root.Position=UDim2.fromOffset(x,y)
  auxiliary.Passive.Root.Position=UDim2.fromOffset(x+Theme.Layout.AuxiliaryWidth+Theme.Layout.Gap,y)
 end
 local pg=Players.LocalPlayer.PlayerGui
 local function touchGuiChanged(child:Instance) if child.Name=="TouchControls" then layout() end end
 pg.ChildAdded:Connect(touchGuiChanged);pg.ChildRemoved:Connect(touchGuiChanged)
 layout()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
 message=UiKit.label(gui,"",{Name="Message",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-155),Size=UDim2.fromOffset(320,24),TextColor3=Theme.Colors.Denied,Visible=false})
 UiKit.stroke(message :: TextLabel,Theme.Stroke.Thin)
end

local function watchCharacter(character: Model)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	for _, name in { attributes.StandId, attributes.StandAct, attributes.StandSummoned } do
		table.insert(characterConnections, character:GetAttributeChangedSignal(name):Connect(refreshAll))
	end
	refreshAll()
end

function HudSlots.Init(injected: Types.Deps)
	deps = injected
	hud = deps.Config.Ui.Hud
	attributes = deps.Constants.Attributes
	ultimateMax = deps.Config.Combat.Ultimate.Max
end

function HudSlots.Start()
	build()
	deps.CombatClient.CooldownChanged:Connect(function(key: any, endsAt: number, duration: number)
		durations[key] = duration
		if key == "Heavy" or key == "Passive" then
			for _, widget in widgets.Passive or {} do refreshKey("Passive", widget) end
		else
			for _, widget in widgets[key] or {} do widget:cooldown(endsAt, duration) end
		end
	end)
	deps.AbilityClient.Denied:Connect(function(slot: any, text: string)
		for _, widget in widgets[slot] or {} do
			widget:flash(hud.DeniedFlashTime)
		end
		HudSlots.showMessage(text)
		Audio.play(deps.AssetIds.get("Sfx.UI.Denied"))
	end)
	deps.Settings.KeybindsChanged:Connect(refreshAll)
	Players.LocalPlayer:GetAttributeChangedSignal(attributes.Ultimate):Connect(function()
		for _, widget in widgets.Ult or {} do
			refreshKey("Ult", widget)
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(watchCharacter)
	if Players.LocalPlayer.Character then
		watchCharacter(Players.LocalPlayer.Character)
	end
end

return HudSlots
