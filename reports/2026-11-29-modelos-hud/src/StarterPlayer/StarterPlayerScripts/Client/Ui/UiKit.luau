--!strict
--[[
	UiKit (cliente) — peças de interface no estilo do Theme
	Tudo é criado por código (nada salvo no lugar), com contorno grosso, cantos e fontes do Theme.
	As ScreenGuis respeitam a área segura do aparelho (ScreenInsets = DeviceSafeInsets) e ganham um
	UIScale que só muda quando o tamanho da tela muda (nada por quadro).

	API pública:
		UiKit.new(classe, props, filhos?): Instance          -- Instance.new + propriedades
		UiKit.screen(nome, ordem, configDeEscala?): ScreenGui -- em PlayerGui; com UIScale se receber a config
		UiKit.label(pai, texto, props?): TextLabel
		UiKit.button(pai, texto, aoClicar, props?): TextButton
		UiKit.stroke(gui, espessura?, cor?): UIStroke
		UiKit.corner(gui, raio?)          UiKit.padding(gui, px)
		UiKit.list(gui, direção, espaço, alinhamento?): UIListLayout
		UiKit.halftone(gui, imagem?)      -- meio-tom por cima do painel; sem asset (placeholder), nada
		UiKit.panel(pai, tamanho, máximo, imagemMeioTom?): Frame   -- painel central de menu (escurece o fundo)
		UiKit.disableCoreGui(tipos, intervalo, tentativas)    -- com novas tentativas (o CoreGui demora)
		UiKit.keyText(tecla?): string                         -- "1", "Q", "LMB"... para mostrar na tela
	Dependências: Theme.
]]
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Gilding = require(script.Parent:WaitForChild("Gilding"))

local UiKit = {}

function UiKit.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	-- Só define o padrão quando o chamador não especificou transparência.
	if instance:IsA("GuiObject") and props.BackgroundTransparency == nil then
		if props.BackgroundColor3 == Theme.Colors.Panel or props.BackgroundColor3 == Theme.Colors.PanelLight then
			instance.BackgroundTransparency = Theme.Surface.Panel
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function UiKit.stroke(gui: Instance, thickness: number?, color: Color3?): UIStroke
	local stroke = UiKit.new("UIStroke", {
		Thickness = thickness or Theme.Stroke.Thick,
		Color = color or Theme.Colors.Ink,
		ApplyStrokeMode = if gui:IsA("TextLabel") or gui:IsA("TextBox") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border,
		Parent = gui,
	})
	if gui:IsA("GuiObject") and not gui:IsA("TextLabel") and not gui:IsA("TextBox") and color == Theme.Colors.Accent then
		Gilding.apply(stroke)
	end
	return stroke
end

-- Relevo estático apenas nos painéis/slots que reservam espaço para ele.
function UiKit.goldRelief(gui: GuiObject, reserveKeyCorner: boolean?, shape: string?)
	Gilding.relief(gui, reserveKeyCorner, shape)
end

function UiKit.corner(gui: Instance, radius: number?)
	UiKit.new("UICorner", { CornerRadius = UDim.new(0, radius or Theme.Corner), Parent = gui })
end

function UiKit.padding(gui: Instance, px: number)
	local value = UDim.new(0, px)
	UiKit.new("UIPadding", { PaddingTop = value, PaddingBottom = value, PaddingLeft = value, PaddingRight = value, Parent = gui })
end

function UiKit.list(gui: Instance, direction: Enum.FillDirection, spacing: number, align: Enum.HorizontalAlignment?): UIListLayout
	return UiKit.new("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, spacing),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		-- Coluna começa em cima (numa lista com rolagem, centralizar joga itens para fora do topo).
		VerticalAlignment = if direction == Enum.FillDirection.Vertical then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center,
		Parent = gui,
	})
end

local function scaleFor(viewport: Vector2, config: any): number
	return math.min(math.clamp(viewport.Y / config.ReferenceHeight, config.Min, config.Max), viewport.X / 420)
end

function UiKit.screen(name: string, order: number, scaleConfig: any?): ScreenGui
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local gui = UiKit.new("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
	local camera = workspace.CurrentCamera
	if scaleConfig and camera then
		local scale = UiKit.new("UIScale", { Scale = scaleFor(camera.ViewportSize, scaleConfig), Parent = gui })
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			scale.Scale = scaleFor(camera.ViewportSize, scaleConfig)
		end)
	end
	return gui
end

function UiKit.label(parent: Instance?, text: string, props: { [string]: any }?): TextLabel
	local label = UiKit.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Theme.Fonts.Title,
		Text = text,
		TextColor3 = Theme.Colors.Paper,
		TextScaled = true,
		Size = UDim2.fromScale(1, 1),
		Parent = parent,
	})
	UiKit.new("UITextSizeConstraint", { MaxTextSize = 40, MinTextSize = 8, Parent = label })
	if props then
		for key, value in props do
			(label :: any)[key] = value
		end
	end
	if not (props and props.FontFace) and label.Font == Theme.Fonts.Body then
		label.FontFace = Theme.FontFaces.Manga
	end
	return label
end

function UiKit.button(parent: Instance?, text: string, onClick: () -> (), props: { [string]: any }?): TextButton
	local button = UiKit.new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = Theme.Colors.PanelLight,
		BackgroundTransparency = Theme.Surface.Control,
		Font = Theme.Fonts.Title,
		Text = text,
		TextColor3 = Theme.Colors.Paper,
		TextScaled = true,
		Size = UDim2.fromOffset(160, 44),
		Parent = parent,
	})
	UiKit.new("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 8, Parent = button })
	UiKit.padding(button, 6)
	UiKit.corner(button)
	UiKit.stroke(button, Theme.Stroke.Thin, Theme.Colors.Accent)
	if props then
		for key, value in props do
			(button :: any)[key] = value
		end
	end
	if not (props and props.FontFace) and button.Font == Theme.Fonts.Title then
		button.FontFace = Theme.FontFaces.Manga
	end
	button.Activated:Connect(onClick)
	return button
end

function UiKit.halftone(gui: GuiObject, image: string?)
	if image == nil then
		return
	end
	UiKit.new("ImageLabel", {
		Name = "Halftone",
		BackgroundTransparency = 1,
		Image = image,
		ImageTransparency = 0.85,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(64, 64),
		Size = UDim2.fromScale(1, 1),
		ZIndex = gui.ZIndex,
		Parent = gui,
	})
end

function UiKit.panel(parent: Instance, size: UDim2, maxSize: Vector2, halftone: string?): Frame
	local dim = UiKit.new("Frame", {
		Name = "Dim",
		BackgroundColor3 = Theme.Colors.Ink,
		BackgroundTransparency = Theme.Surface.Dim,
		Size = UDim2.fromScale(1, 1),
		Active = true, -- clique no fundo não atravessa para o jogo
		Parent = parent,
	})
	local panel = UiKit.new("Frame", {
		Name = "Panel",
		BackgroundColor3 = Theme.Colors.Panel,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		Parent = dim,
	})
	UiKit.new("UISizeConstraint", { MaxSize = maxSize, Parent = panel })
	UiKit.corner(panel, Theme.Corner * 2)
	UiKit.stroke(panel, Theme.Stroke.Thick, Theme.Colors.Accent)
	UiKit.goldRelief(panel)
	UiKit.new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 160, 140)), Rotation = 90, Parent = panel })
	UiKit.halftone(panel, halftone)
	local function resize()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local viewport = camera.ViewportSize
		local top = if viewport.X < 780 then 104 else 64
		panel.AnchorPoint = Vector2.new(0.5, 0)
		panel.Position = UDim2.new(0.5, 0, 0, top)
		panel.Size = UDim2.fromOffset(math.min(maxSize.X, viewport.X * size.X.Scale + size.X.Offset), math.min(maxSize.Y, viewport.Y * size.Y.Scale + size.Y.Offset, math.max(120, viewport.Y - top - 18)))
	end
	resize()
	if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
	return panel
end

function UiKit.disableCoreGui(types: { string }, interval: number, attempts: number)
	for _, name in types do
		task.spawn(function()
			local coreType = (Enum.CoreGuiType :: any)[name]
			for _ = 1, attempts do
				if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, coreType, false) then
					return
				end
				task.wait(interval)
			end
			warn(`[StandArena][C][Ui][AVISO] não foi possível desligar o CoreGui {name}`)
		end)
	end
end

local KEY_TEXT: { [string]: string } = {
	One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
	Zero = "0", MouseButton1 = "LMB", MouseButton2 = "RMB", Tab = "TAB", LeftControl = "CTRL",
	RightControl = "CTRL", LeftAlt = "ALT", RightAlt = "ALT", CapsLock = "CAPS",
}

function UiKit.keyText(key: EnumItem?): string
	if key == nil then
		return ""
	end
	return KEY_TEXT[key.Name] or key.Name
end

return table.freeze(UiKit)
