--!strict
-- Grade dos Stands publicos: todos livres, filtros por Parte e equipar validado no servidor.
-- Moedas e giros de emotes pertencem a outra aba.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local Client = script.Parent.Parent
local StandCatalog = require(Client:WaitForChild("Stand"):WaitForChild("StandCatalog"))
local UiFolder = Client:WaitForChild("Ui")
local Theme = require(UiFolder:WaitForChild("Theme"))
local UiKit = require(UiFolder:WaitForChild("UiKit"))
local StandPreview = require(UiFolder:WaitForChild("StandPreview"))

local StandSelect = {
	Name = "StandSelect",
	Dependencies = { "Menus", "Profile" },
}

type Entry = { Id: string, Data: any }

local deps: Types.Deps = {}
local gui: ScreenGui? = nil
local ui: { [string]: any } = {}
local entries: { Entry } = {}
local cards: { [string]: TextButton } = {}
local filter = { Part = nil :: number? }
local selected: string? = nil
local preview: StandPreview.Preview? = nil

local function text(key: string, vars: { [string]: any }?): string
	return deps.Strings.get(key, vars)
end

local function loadEntries()
	table.clear(entries)
	local folder = ReplicatedStorage:FindFirstChild(deps.Constants.StandsFolderName)
	for _, child in if folder then folder:GetChildren() else {} do
		local data = StandCatalog.data(child.Name)
		if data and data.Test ~= true then
			table.insert(entries, { Id = child.Name, Data = data })
		end
	end
	table.sort(entries, function(a, b)
		if (a.Data.Part or 0) ~= (b.Data.Part or 0) then
			return (a.Data.Part or 0) < (b.Data.Part or 0)
		end
		return a.Id < b.Id
	end)
end

local function isDead(): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid == nil or humanoid.Health <= 0
end

local function showDetails(entry: Entry)
	selected = entry.Id
	local data = entry.Data
	ui.Name.Text = text(`stand.{entry.Id}.name`)
	ui.Name.TextColor3 = Theme.Colors.Accent
	local userKey = `stand.{entry.Id}.user`
	local parts = {}
	if deps.Strings.has(userKey) then
		table.insert(parts, text("select.user", { user = text(userKey) }))
	end
	if data.Part then
		table.insert(parts, text(`part.{data.Part}.name`))
	end
	ui.Info.Text = table.concat(parts, " · ")
	ui.Kit.CanvasPosition = Vector2.zero
	for _, child in ui.Kit:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local function line(order: number, title: string, body: string)
		local label = UiKit.label(ui.Kit, `<b>{title}</b>  <font color="#9690A0">{body}</font>`, {
			RichText = true,
			Font = Theme.Fonts.Body,
			TextScaled = false,
			TextSize = 19,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, -8, 0, 0),
			LayoutOrder = order,
		})
		label:FindFirstChildOfClass("UITextSizeConstraint"):Destroy()
	end
	for slot, ability in data.Abilities do
		local nameKey = `stand.{entry.Id}.ability.{slot}.name`
		local descKey = `stand.{entry.Id}.ability.{slot}.desc`
		local name = if deps.Strings.has(nameKey) then text(nameKey) else ability.Id
		local cooldown = text("select.cooldown", { seconds = ability.Cooldown })
		line(slot, `[{slot}] {name} · {cooldown}`, if deps.Strings.has(descKey) then text(descKey) else "")
	end
	if data.PassiveAttack then
		local special = data.PassiveAttack
		line(11, `{text("action.Passive")}: {text(`stand.{entry.Id}.passiveAttack.name`)} · {special.Cooldown}s`, text(`stand.{entry.Id}.passiveAttack.desc`))
	end
	local passiveName = `stand.{entry.Id}.passive.name`
	local passiveDesc = `stand.{entry.Id}.passive.desc`
	if deps.Strings.has(passiveName) then
		line(10, `{text("select.passive")}: {text(passiveName)}`, if deps.Strings.has(passiveDesc) then text(passiveDesc) else "")
	end
	local profile = deps.Profile.get()
	local equipped = profile ~= nil and profile.Equipped == entry.Id
	ui.Equip.Text = if equipped then text("select.equipped") else text("select.equip")
	ui.Equip.Active = profile ~= nil and not equipped
	ui.Equip.Interactable = ui.Equip.Active
	ui.Equip.AutoButtonColor = ui.Equip.Active
	ui.Equip.BackgroundColor3 = if ui.Equip.Active then Theme.Colors.Accent else Theme.Colors.PanelLight
	ui.Equip.TextColor3 = if ui.Equip.Active then Theme.Colors.Ink else Theme.Colors.Muted
	ui.Status.TextColor3 = Theme.Colors.Muted
	ui.Status.Text = if profile then "" else text("ui.loading")
	if preview then
		preview:show(entry.Id, data, deps.Config.Combat.Stand.Visual.DefaultModel, deps.Config.Ui.StandPreview)
	end
	for id, card in cards do
		local stroke = card:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = if id == selected then Theme.Stroke.Thick * 2 else Theme.Stroke.Thick
		end
	end
end

local function makeCard(entry: Entry)
	local data = entry.Data
	local color = if data.Visuals then data.Visuals.Color else Theme.Colors.Accent
	local card = UiKit.new("TextButton", { Name = "Card_" .. entry.Id, Text = "", AutoButtonColor = true, BackgroundColor3 = Theme.Colors.PanelLight, Parent = ui.Grid })
	UiKit.corner(card)
	UiKit.stroke(card, Theme.Stroke.Thick, Theme.Colors.Accent)
	local iconId = deps.AssetIds.get(`Icon.Stand.{entry.Id}`)
	local icon = UiKit.new(if iconId then "ImageLabel" else "Frame", {
		BackgroundColor3 = color,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.08),
		Size = UDim2.fromScale(0.55, 0.5),
		Parent = card,
	})
	UiKit.new("UIAspectRatioConstraint", { Parent = icon })
	UiKit.corner(icon, 999)
	UiKit.stroke(icon, Theme.Stroke.Thick)
	if iconId then
		(icon :: any).Image = iconId
	else
		UiKit.label(icon, string.sub(text(`stand.{entry.Id}.name`), 1, 1), { TextColor3 = Theme.Colors.Ink })
	end
	UiKit.label(card, text(`stand.{entry.Id}.name`), { Size = UDim2.new(1, -8, 0.2, 0), Position = UDim2.new(0, 4, 0.6, 0) })
	UiKit.label(card, "", { Name = "Tag", Font = Theme.Fonts.Body, Size = UDim2.new(1, -8, 0.13, 0), Position = UDim2.new(0, 4, 0.83, 0) })
	card.Activated:Connect(function()
		showDetails(entry)
	end)
	cards[entry.Id] = card
end

local function refreshCards()
	local profile = deps.Profile.get()
	for _, entry in entries do
		local card = cards[entry.Id]
		local visible = filter.Part == nil or entry.Data.Part == filter.Part
		card.Visible = visible
		local tag = card:FindFirstChild("Tag") :: TextLabel
		tag.Text = if profile and profile.Equipped == entry.Id then text("select.equipped")
			else text("select.available")
		tag.TextColor3 = Theme.Colors.Paper
		card.BackgroundColor3 = Theme.Colors.PanelLight
	end
end

local function filterRow(parent: Instance, order: number, options: { { Label: string, Value: any } }, apply: (any) -> ())
	local row = UiKit.new("Frame", { Name = "PartFilter", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, Parent = parent })
	UiKit.list(row, Enum.FillDirection.Horizontal, 6)
	for index, option in options do
		UiKit.button(row, option.Label, function()
			apply(option.Value)
			refreshCards()
		end, { Size = UDim2.fromScale(0.18, 1), LayoutOrder = index })
	end
end

local function build()
	local screen = UiKit.screen("StandSelect", Theme.Layer.Menu)
	screen.Enabled = false
	gui = screen
	local panel = UiKit.panel(screen, UDim2.fromScale(0.94, 0.88), Vector2.new(1100, 680), deps.AssetIds.get("Ui.Halftone"))
	UiKit.padding(panel, 12)
	UiKit.label(panel, text("select.title"), { Size = UDim2.fromScale(0.78, 0.08), TextXAlignment = Enum.TextXAlignment.Left })
	UiKit.button(panel, text("menu.back"), function()
		deps.Menus.close()
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.16, 0.08) })

	local left = UiKit.new("Frame", { Name = "StandList", BackgroundTransparency = 1, Position = UDim2.fromScale(0, 0.1), Size = UDim2.fromScale(0.54, 0.9), Parent = panel })
	UiKit.list(left, Enum.FillDirection.Vertical, 6)
	local partOptions, seen = { { Label = text("select.all"), Value = nil } }, {}
	for _, entry in entries do
		if entry.Data.Part and not seen[entry.Data.Part] then
			seen[entry.Data.Part] = true
			table.insert(partOptions, { Label = text("select.part", { part = entry.Data.Part }), Value = entry.Data.Part })
		end
	end
	filterRow(left, 1, partOptions, function(value: any)
		filter.Part = value
	end)
	local grid = UiKit.new("ScrollingFrame", { Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0.8),
		LayoutOrder = 2,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		Parent = left,
	})
	UiKit.padding(grid, 6)
	UiKit.new("UIGridLayout", {
		CellSize = UDim2.new(0.31, 0, 0, 142),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	ui.Grid = grid
	for index, entry in entries do
		makeCard(entry)
		cards[entry.Id].LayoutOrder = index
	end

	local right = UiKit.new("Frame", { Name = "Details", BackgroundTransparency = 1, Position = UDim2.fromScale(0.56, 0.1), Size = UDim2.fromScale(0.44, 0.9), Parent = panel })
	local holder = UiKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.38), Parent = right })
	preview = StandPreview.new(holder)
	ui.Name = UiKit.label(right, "", { Position = UDim2.fromScale(0, 0.39), Size = UDim2.fromScale(1, 0.08), TextXAlignment = Enum.TextXAlignment.Left })
	UiKit.stroke(ui.Name, Theme.Stroke.Thick)
	ui.Info = UiKit.label(right, "", {
		Position = UDim2.fromScale(0, 0.47),
		Size = UDim2.fromScale(1, 0.045),
		Font = Theme.Fonts.Body,
		TextColor3 = Theme.Colors.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local kit = UiKit.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.53),
		Size = UDim2.fromScale(1, 0.32),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		Parent = right,
	})
	UiKit.list(kit, Enum.FillDirection.Vertical, 6)
	ui.Kit = kit
	ui.Status = UiKit.label(right, "", { Position = UDim2.fromScale(0, 0.86), Size = UDim2.fromScale(1, 0.045), Font = Theme.Fonts.Body })
	ui.Equip = UiKit.button(right, text("select.equip"), function()
		if selected and ui.Equip.Active then
			deps.Profile.select(selected)
		end
	end, { Position = UDim2.fromScale(0, 0.915), Size = UDim2.fromScale(1, 0.085) })
	ui.Equip.Name = "Equip"
	local function responsive()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local narrow = camera.ViewportSize.X < 640
		local compact = narrow or camera.ViewportSize.Y < 500
		left.Position = UDim2.fromOffset(0, 52)
		left.Size = if narrow then UDim2.new(1, 0, 0, 240) else UDim2.new(0.52, 0, 1, -52)
		right.Position = if narrow then UDim2.fromOffset(0, 300) else UDim2.new(0.55, 0, 0, 52)
		right.Size = if narrow then UDim2.new(1, 0, 1, -300) else UDim2.new(0.45, 0, 1, -52)
		grid.Size = UDim2.new(1, 0, 1, -38)
		local layout = grid:FindFirstChildOfClass("UIGridLayout")
		if layout then layout.CellSize = if narrow then UDim2.new(.47, 0, 0, 118) else UDim2.new(.31, 0, 0, 142) end
		holder.Visible = not compact
		ui.Name.Position = UDim2.fromScale(0, if compact then 0 else 0.39)
		ui.Info.Position = UDim2.fromScale(0, if compact then 0.10 else 0.47)
		kit.Position = UDim2.fromScale(0, if compact then 0.18 else 0.53)
		kit.Size = UDim2.fromScale(1, if compact then 0.57 else 0.32)
	end
	responsive()
	if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(responsive) end
end

local function onResult(standId: string, ok: boolean, reason: string?)
	if gui == nil or not gui.Enabled then
		return
	end
	ui.Status.TextColor3 = if ok then Theme.Colors.Good else Theme.Colors.Denied
	ui.Status.Text = if ok
		then text("select.result.ok") .. (if isDead() then " " .. text("select.pending") else "")
		else text(`select.result.{reason or "Unknown"}`)
	if selected == standId and ok then
		refreshCards()
	end
end

function StandSelect.Init(injected: Types.Deps)
	deps = injected
end

function StandSelect.Start()
	deps.Menus.register("Stands", {
		open = function()
			if gui == nil then
				loadEntries()
				build()
			end
			refreshCards()
			local profile = deps.Profile.get()
			local first = selected or (profile and profile.Equipped) or (entries[1] and entries[1].Id)
			for _, entry in entries do
				if entry.Id == first then
					showDetails(entry)
				end
			end
			local screen = gui :: ScreenGui
			screen.Enabled = true
		end,
		close = function()
			if gui then
				gui.Enabled = false
			end
		end,
	})
	deps.Profile.Loaded:Connect(function()
		if gui and gui.Enabled then
			refreshCards()
			for _, entry in entries do
				if entry.Id == selected then
					local status = ui.Status.Text
					local statusColor = ui.Status.TextColor3
					showDetails(entry)
					if ui.Status.Text == "" then
						ui.Status.Text = status
						ui.Status.TextColor3 = statusColor
					end
				end
			end
		end
	end)
	deps.Profile.Result:Connect(onResult)
end

return StandSelect
