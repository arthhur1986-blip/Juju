--!strict
--[[
	ComboCounter (controller) — contador de hits de quem ataca
	Combat/Hit em que o jogador local é o atacante: soma 1 quando o resultado é Hit, GuardBreak ou
	Frozen (golpe no tempo parado) e não é tique de dano por segundo (Dot). Aparece à esquerda a partir
	de Config.Ui.ComboCounter.MinHits, no estilo da referência do usuário: número rosa grande com
	contorno branco, "HITS" amarelo ao lado e, ao passar de cada faixa de Ranks, uma palavra de elogio
	roxa embaixo (texto em Branding: combo.rank.<n>). Cada acerto dá um "pulo" no número.
	O combo acaba depois de Window s sem acertar (some em FadeTime s), quando o jogador local leva um
	golpe ou renasce. Só cosmético; o servidor não sabe deste contador.
	ReduceEffects tira os pulos.

	API pública: nenhuma além do ciclo de vida.
	Dependências: Settings; núcleo (Config, Strings, Net).
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local UiFolder = script.Parent.Parent:WaitForChild("Ui")
local Theme = require(UiFolder:WaitForChild("Theme"))
local UiKit = require(UiFolder:WaitForChild("UiKit"))
local JojoText = require(UiFolder:WaitForChild("JojoText"))

local ComboCounter = {
	Name = "ComboCounter",
	Dependencies = { "Settings" },
}

-- Resultado que conta para quem bateu, e golpe recebido que quebra o combo de quem apanhou.
local COUNTED = { Hit = true, GuardBreak = true, Frozen = true }
local BREAKS = { Hit = true, GuardBreak = true }
local FIT_MARGIN = 10 -- px em volta do texto (cabe o contorno e a rotação)
local HITS_GAP = 10 -- px de folga entre o número e "HITS"
local RANK_INDENT = 24 -- px que a palavra de elogio entra em relação ao número

type Styled = { Holder: Frame, Front: TextLabel, Labels: { TextLabel }, Scale: UIScale, Strokes: { UIStroke }, Alpha: NumberValue? }

local deps: Types.Deps = {}
local config: any
local number: Styled
local hits: Styled
local rank: Styled
local count = 0
local rankIndex = 0
local token = 0
local fading: { Tween } = {}

-- Texto em três camadas, porque o UIGradient de um TextLabel pinta também o UIStroke dele: atrás, o
-- fio escuro de fora (contorno mais grosso); no meio, o contorno claro; na frente, só o degradê.
local function styledText(parent: Instance, name: string, style: any): Styled
	local holder = UiKit.new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = style.Rotation,
		Parent = parent,
	})
	local scale = UiKit.new("UIScale", { Parent = holder })
	local function layer(layerName: string, z: number): TextLabel
		return UiKit.new("TextLabel", {
			Name = layerName,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			FontFace = style.Font,
			TextSize = style.Size,
			TextColor3 = style.Stroke,
			Text = "",
			ZIndex = z,
			Parent = holder,
		})
	end
	local labels = {}
	local strokes = {}
	if style.OutlineWidth > 0 and not style.Jojo then
		local outline = layer("Outline", 1)
		table.insert(labels, outline)
		table.insert(strokes, UiKit.stroke(outline, style.StrokeWidth + style.OutlineWidth, style.Outline))
	end
	if not style.Jojo then
	local stroke = layer("Stroke", 2)
	table.insert(labels, stroke)
	table.insert(strokes, UiKit.stroke(stroke, style.StrokeWidth, style.Stroke))
	end
	local front = layer("Fill", 3)
	front.TextColor3 = Color3.new(1, 1, 1) -- o UIGradient pinta por cima do branco
	table.insert(labels, front)
	if not style.Jojo then
	local fill = style.Fill
	UiKit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, fill[1]),
			ColorSequenceKeypoint.new(0.5, fill[2]),
			ColorSequenceKeypoint.new(1, fill[3]),
		}),
		Parent = front,
	})
    end
 local alpha:NumberValue?=nil
 if style.Jojo then
  alpha=Instance.new("NumberValue");alpha.Name="JojoTransparency";alpha.Value=1;alpha.Parent=front
  table.insert(strokes,UiKit.stroke(front,style.StrokeWidth,style.Stroke))
  JojoText.attach(front,style.Size,nil,{Overlap=0,Tracking=8,Alpha=alpha})
 end
	return { Holder = holder, Front = front, Labels = labels, Scale = scale, Strokes = strokes, Alpha = alpha }
end

local function setText(styled: Styled, text: string)
	for _, label in styled.Labels do
		label.Text = text
	end
end

-- Ajusta a caixa ao texto (o pulo do UIScale fica centrado nele) e devolve a borda direita.
local function fit(styled: Styled, left: number, centerY: number): number
	local bounds = if styled.Alpha then JojoText.measure(styled.Front.Text,Theme.Combo.Number.Size,{Overlap=0,Tracking=8}) else styled.Front.TextBounds
	local width = bounds.X + FIT_MARGIN * 2
	styled.Holder.Size = UDim2.fromOffset(width, bounds.Y + FIT_MARGIN * 2)
	styled.Holder.Position = UDim2.fromOffset(left + width / 2, centerY)
	return left + width
end

local function layout()
	local numberSize = Theme.Combo.Number.Size
	local right = fit(number, 0, numberSize / 2)
	fit(hits, right + HITS_GAP - FIT_MARGIN, numberSize * 0.66) -- "HITS" um pouco abaixo do meio do número
	fit(rank, RANK_INDENT, numberSize + Theme.Combo.Rank.Size * 0.5)
end

local function pop(styled: Styled, from: number, time: number)
	if deps.Settings.get().ReduceEffects then
		return
	end
	styled.Scale.Scale = from
	TweenService:Create(styled.Scale, TweenInfo.new(time, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function setTransparency(alpha: number, time: number)
	for _, tween in fading do
		tween:Cancel()
	end
	table.clear(fading)
	for _, styled in { number, hits, rank } do
        if styled.Alpha then
            if time>0 then table.insert(fading,TweenService:Create(styled.Alpha,TweenInfo.new(time),{Value=alpha}))
            else styled.Alpha.Value=alpha end
        else
		for _, label in styled.Labels do
			if time > 0 then
				table.insert(fading, TweenService:Create(label, TweenInfo.new(time), { TextTransparency = alpha }))
			else
				label.TextTransparency = alpha
			end
		end
        end
		for _, stroke in styled.Strokes do
			if time > 0 then
				table.insert(fading, TweenService:Create(stroke, TweenInfo.new(time), { Transparency = alpha }))
			else
				stroke.Transparency = alpha
			end
		end
	end
	for _, tween in fading do
		tween:Play()
	end
end

local function rankFor(hitCount: number): number
	local index = 0
	for i, minimum in config.Ranks do
		if hitCount >= minimum then
			index = i
		end
	end
	return index
end

local function reset()
	token += 1
	count = 0
	rankIndex = 0
	setTransparency(1, 0)
end

local function finish(expected: number)
	if expected ~= token then
		return -- outro acerto já estendeu o combo
	end
	count = 0
	rankIndex = 0
	setTransparency(1, config.FadeTime)
end

local function addHit()
	count += 1
	token += 1
	task.delay(config.Window, finish, token)
	if count < config.MinHits then
		return
	end
	setText(number, tostring(count))
	setText(hits, deps.Strings.get("combo.hits"))
	local newRank = rankFor(count)
	if newRank ~= rankIndex then
		rankIndex = newRank
		setText(rank, deps.Strings.get(`combo.rank.{newRank}`))
		pop(rank, config.RankPopScale, config.RankPopTime)
	end
	rank.Holder.Visible = rankIndex > 0
	layout()
	setTransparency(0, 0)
	pop(number, config.PopScale, config.PopTime)
end

function ComboCounter.Init(injected: Types.Deps)
	deps = injected
	config = deps.Config.Ui.ComboCounter
end

function ComboCounter.Start()
	local gui = UiKit.screen("ComboCounter", Theme.Layer.Hud, deps.Config.Ui.Scale)
	local root = UiKit.new("Frame", {
		Name = "Counter",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, config.Left - FIT_MARGIN, config.CenterY, 0),
		Size = UDim2.fromOffset(0, 0), -- só ponto de referência; os textos ficam por fora
		Parent = gui,
	})
	number = styledText(root, "Number", Theme.Combo.Number)
	hits = styledText(root, "Hits", Theme.Combo.Hits)
	rank = styledText(root, "Rank", Theme.Combo.Rank)
	-- A fonte pode chegar depois do primeiro texto: refaz o encaixe quando o tamanho muda.
	for _, styled in { number, hits, rank } do
		styled.Front:GetPropertyChangedSignal("TextBounds"):Connect(layout)
	end
	reset()

	deps.Net.on("Combat/Hit", function(payload: any)
		local character = Players.LocalPlayer.Character
		if character == nil or payload.Target == nil or payload.Dot then
			return
		end
		if payload.Target == character then
			if BREAKS[payload.Kind] then
				reset()
			end
		elseif COUNTED[payload.Kind] then
			addHit()
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(reset)
end

return ComboCounter
