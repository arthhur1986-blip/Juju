--!strict
--[[
	StandPreview (cliente) — o Stand girando devagar num ViewportFrame (seleção de Stand)
	Usa o mesmo modelo que o jogo desenha (StandCatalog.modelTemplate: modelo do lugar ou o padrão)
	e, sem modelo, o boneco procedural na cor do Stand (seção 11). O movimento é um tween da câmera
	em volta do modelo, de um lado para o outro (sem código por quadro), e o modelo fica no
	WorldModel para as juntas valerem.

	API pública:
		StandPreview.new(pai): Preview
		Preview:show(standId, data, modeloPadrão, configDoPreview)
		Preview:destroy()
	Dependências: StandCatalog, ProceduralStand, UiKit, Theme.
]]
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local StandFolder = Client:WaitForChild("Stand")
local StandCatalog = require(StandFolder:WaitForChild("StandCatalog"))
local ProceduralStand = require(StandFolder:WaitForChild("ProceduralStand"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local StandPreview = {}
StandPreview.__index = StandPreview

export type Preview = typeof(setmetatable(
	{} :: { Frame: ViewportFrame, _world: WorldModel, _camera: Camera, _tweens: { Tween } },
	StandPreview
))

local ORBIT_ANGLE = math.rad(35)
local CAMERA_DISTANCE = 2.4 -- vezes a maior dimensão do modelo
local FIELD_OF_VIEW = 30

function StandPreview.new(parent: Instance): Preview
	local frame = UiKit.new("ViewportFrame", {
		Name = "Preview",
		BackgroundColor3 = Theme.Colors.Ink,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, -1),
		Parent = parent,
	})
	UiKit.corner(frame)
	local world = UiKit.new("WorldModel", { Parent = frame })
	local camera = UiKit.new("Camera", { FieldOfView = FIELD_OF_VIEW, Parent = frame })
	frame.CurrentCamera = camera
	return setmetatable({ Frame = frame, _world = world, _camera = camera, _tweens = {} }, StandPreview)
end

function StandPreview.show(self: Preview, standId: string, data: any, defaultModel: string, config: any)
	for _, tween in self._tweens do
		tween:Cancel()
	end
	table.clear(self._tweens)
	self._world:ClearAllChildren()
	local visuals = data and data.Visuals
	local template = StandCatalog.modelTemplate(if visuals and visuals.Model then visuals.Model else standId, defaultModel)
	-- Spin usa os acessorios da cintura; a previa nao exibe um Stand generico.
	if standId == "Spin" then
		local assets=ReplicatedStorage:FindFirstChild("Assets")
		local avatars=assets and assets:FindFirstChild("AvatarModels")
		local gyro=avatars and avatars:FindFirstChild("GyroSpin")
		if gyro and gyro:IsA("Model") and gyro.PrimaryPart then template=gyro end
	end
	local model: Model = if template then template:Clone() else ProceduralStand.build(if visuals then visuals.Color else Theme.Colors.Accent)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = model:GetAttribute("SourceModelAssetId") ~= nil or item == model.PrimaryPart
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = self._world
	local boxCFrame, size = model:GetBoundingBox()
	local center = boxCFrame.Position
	local distance = math.max(size.X, size.Y, size.Z) * CAMERA_DISTANCE
	local function at(angle: number, lift: number): CFrame
		local eye = center + Vector3.new(math.sin(angle) * distance, size.Y * 0.15 + lift, -math.cos(angle) * distance)
		return CFrame.lookAt(eye, center)
	end
	self._camera.CFrame = at(-ORBIT_ANGLE, 0)
	-- Câmera de um lado para o outro e um balanço leve na altura, os dois em ida e volta.
	local turn = TweenService:Create(
		self._camera,
		TweenInfo.new(config.TurnTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ CFrame = at(ORBIT_ANGLE, config.BobHeight) }
	)
	turn:Play()
	table.insert(self._tweens, turn)
end

function StandPreview.destroy(self: Preview)
	for _, tween in self._tweens do
		tween:Cancel()
	end
	self.Frame:Destroy()
end

return StandPreview
