--!strict
--[[
	DummyManager
	Propósito: manequins de treino para testar combate sem um segundo jogador (Fase 2, DevTools).
	Tipos:
		Idle  — parado.
		Block — fica bloqueando sempre que pode (testa guarda e quebra de guarda).
		Walk  — anda de um lado para o outro (testa hitbox em alvo em movimento).
	O manequim é um R6 sem jogador, registrado no State; o servidor é dono da física dele.
	Ao morrer, volta no mesmo lugar depois de RespawnDelay.

	API pública:
		DummyManager.new(deps): DummyManager
		manager:spawn(tipo, posição, olharPara?): Model?   -- olharPara: ponto que o manequim encara
		manager:clear()
		manager:step(agora)   -- chamado pelo DevTools a ~5 Hz
	Dependências (injetadas): State, Constants.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Enums = require(ReplicatedStorage.Shared.Enums)
local Janitor = require(ReplicatedStorage.Shared.Util.Janitor)

type Dummy = { Kind: string, Position: Vector3, Model: Model, WalkSign: number, NextTurnAt: number }

local DummyManager = {}
DummyManager.__index = DummyManager

local KINDS = { Idle = true, Block = true, Walk = true }
local WALK_TURN_SECONDS = 2
local RESPAWN_DELAY = 3

type ManagerData = {
	_state: any,
	_folderName: string,
	_dummies: { [Model]: Dummy },
	_janitor: Janitor.Janitor,
	_count: number,
}

export type DummyManager = typeof(setmetatable({} :: ManagerData, DummyManager))

function DummyManager.new(deps: { State: any, FolderName: string }): DummyManager
	return setmetatable({
		_state = deps.State,
		_folderName = deps.FolderName,
		_dummies = {},
		_janitor = Janitor.new(),
		_count = 0,
	}, DummyManager)
end

local function folderFor(name: string): Folder
	local existing = workspace:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = workspace
	return folder
end

function DummyManager.spawn(self: DummyManager, kind: string, position: Vector3, lookAt: Vector3?): Model?
	assert(KINDS[kind], `DummyManager: tipo desconhecido {kind} (Idle, Block, Walk)`)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	end)
	if not ok or model == nil then
		warn(`[StandArena][DummyManager][AVISO] não foi possível criar o manequim: {model}`)
		return nil
	end
	self._count += 1
	model.Name = `Dummy_{kind}_{self._count}`
	local center = position + Vector3.new(0, 3, 0)
	local facing = if lookAt then Vector3.new(lookAt.X, center.Y, lookAt.Z) else nil
	-- Bloqueio só vale de frente: o manequim nasce encarando quem vai bater nele.
	if facing and (facing - center).Magnitude > 1e-3 then
		model:PivotTo(CFrame.lookAt(center, facing))
	else
		model:PivotTo(CFrame.new(center))
	end
	model.Parent = folderFor(self._folderName)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		-- Física do manequim fica no servidor (nenhum cliente por perto vira dono).
		root:SetNetworkOwner(nil)
	end
	local c = self._state.register(model, nil)
	if c == nil then
		model:Destroy()
		return nil
	end
	local dummy: Dummy = { Kind = kind, Position = position, Model = model, WalkSign = 1, NextTurnAt = 0 }
	self._dummies[model] = dummy
	self._janitor:Add(model, model)
	c.Humanoid.Died:Once(function()
		task.delay(RESPAWN_DELAY, function()
			if self._dummies[model] == dummy then
				self._dummies[model] = nil
				self._janitor:Remove(model)
				self:spawn(kind, position)
			end
		end)
	end)
	return model
end

function DummyManager.clear(self: DummyManager)
	table.clear(self._dummies)
	self._janitor:Cleanup()
end

function DummyManager.step(self: DummyManager, now: number)
	for model, dummy in self._dummies do
		local c = self._state.get(model)
		if c == nil or not self._state.isAlive(c) then
			continue
		end
		if dummy.Kind == "Block" then
			if c.State == Enums.State.Idle and now >= c.BlockReadyAt then
				self._state.setState(c, Enums.State.Blocking, now)
			end
		elseif dummy.Kind == "Walk" then
			if now >= dummy.NextTurnAt then
				dummy.WalkSign = -dummy.WalkSign
				dummy.NextTurnAt = now + WALK_TURN_SECONDS
			end
			c.Humanoid:Move(Vector3.new(dummy.WalkSign, 0, 0))
		end
	end
end

return DummyManager
