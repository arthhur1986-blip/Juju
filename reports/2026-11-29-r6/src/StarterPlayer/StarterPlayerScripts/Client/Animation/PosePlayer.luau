--!strict
--[[
	PosePlayer
	Propósito: motor das poses procedurais (Animation/Clips). Mistura a pose do clipe por cima da do
	Animator, junta por junta (Transform), e desfaz antes da próxima avaliação do Animator, para não
	acumular. Funciona em R15 (juntas achadas pelo nome da peça; Motor6D ou AnimationConstraint, que é
	como o Roblox monta o avatar do jogador hoje) e em rig de Stand (atributo StandRig: juntas achadas
	pelo nome do Motor6D, ver docs/STAND_ASSETS.md).
	Interpolação por rotação (CFrame:Lerp) entre quadros, com smoothstep; Clip.Linear tira o smoothstep
	(clipes densos convertidos de animação, ex.: os dashes). O giro do tronco no R15 é dividido por
	rotação: LowerTorso = 58% do giro, UpperTorso = o resto (composição exata, mesmo com inclinação grande).
	O pico do golpe (Clip.Peak) cai exatamente no fim do Startup do servidor.
	Duas camadas por modelo: a de base (laços de locomoção, ex.: Walk e Run, cada um com peso e
	velocidade dados pelo controlador Locomotion) e, por cima dela, o clipe de ação (golpe, dash...).

	API pública:
		PosePlayer.start(model, clipe, duração, startup, parado): boolean
		PosePlayer.stop(model)            PosePlayer.isPlaying(model): boolean
		PosePlayer.isHolding(model): boolean
		PosePlayer.pause(model, segundos) -- hit stop
		PosePlayer.setBase(model, clipe, peso, velocidade)  -- camada de base; velocidade 1 = Clip.Length s por volta
		PosePlayer.clearBase(model)
		PosePlayer.basePhase(model, clipe): number?           -- fase atual do laço (sons de passo)
		PosePlayer.step(agora)            -- PreSimulation: aplica as poses
		PosePlayer.restore()              -- PreAnimation: devolve as juntas ao Animator
	Dependências: Clips (tipos).
]]
local Clips = require(script.Parent.Clips)

type Clip = Clips.Clip
type Frame = Clips.Frame
type JointInstance = Motor6D | AnimationConstraint
-- Torso: "Lower"/"Upper" = metade do giro do tronco no R15; nil = giro inteiro (demais juntas e Stand).
type Joint = { Motor: JointInstance, Axis: CFrame, Name: string, Torso: string?, MovesRoot: boolean }
type Playing = {
	Clip: Clip,
	Joints: { Joint },
	Duration: number,
	Startup: number,
	Cursor: number,
	SampledAt: number,
	PausedUntil: number,
	Hold: boolean,
}
-- Camada de base (laço de locomoção): fase própria por clipe, peso e velocidade dados pelo controlador.
type BaseLayer = { Phase: number, Weight: number, Rate: number }
type Base = { Joints: { Joint }, Layers: { [Clip]: BaseLayer }, SampledAt: number }

local PosePlayer = {}

-- Peça do R15 → nome da junta nos clipes (o Motor6D fica na peça filha).
local R15_JOINTS: { [string]: string } = {
	LowerTorso = "Torso",
	UpperTorso = "Torso",
	Head = "Neck",
	RightUpperArm = "RightShoulder",
	LeftUpperArm = "LeftShoulder",
	RightLowerArm = "RightElbow",
	LeftLowerArm = "LeftElbow",
	RightUpperLeg = "RightHip",
	LeftUpperLeg = "LeftHip",
	RightLowerLeg = "RightKnee",
	LeftLowerLeg = "LeftKnee",
}

-- Compatibilidade estrutural R6: reutiliza os canais existentes sem reescrever clipes.
local R6_PART_JOINTS: { [string]: string } = {
 Torso="Torso",Head="Neck",["Right Arm"]="RightShoulder",["Left Arm"]="LeftShoulder",
 ["Right Leg"]="RightHip",["Left Leg"]="LeftHip",
}
local R6_MOTOR_JOINTS: { [string]: string } = {
 RootJoint="Torso",Neck="Neck",["Right Shoulder"]="RightShoulder",["Left Shoulder"]="LeftShoulder",
 ["Right Hip"]="RightHip",["Left Hip"]="LeftHip",
}
local CLIP_JOINTS: { [string]: boolean } = {}
for _, name in R15_JOINTS do
	CLIP_JOINTS[name] = true
end

local LOWER_TORSO_SHARE = 0.58 -- fração do giro do tronco que fica na cintura (LowerTorso)

local playing: { [Model]: Playing } = {}
local bases: { [Model]: Base } = {}
local restoreList: { [JointInstance]: CFrame } = {}

-- Peça movida pela junta e a orientação do encaixe na peça-pai (C0 do Motor6D, Attachment0 do
-- AnimationConstraint).
local function jointParts(instance: Instance): (BasePart?, CFrame?)
	if instance:IsA("Motor6D") then
		return instance.Part1, instance.C0.Rotation
	elseif instance:IsA("AnimationConstraint") then
		local attachment0, attachment1 = instance.Attachment0, instance.Attachment1
		if attachment0 and attachment1 then
			local part = attachment1.Parent
			return if part and part:IsA("BasePart") then part else nil, attachment0.CFrame.Rotation
		end
	end
	return nil, nil
end

local function mapJoints(model: Model): { Joint }
	local joints: { Joint } = {}
	local standRig = model:GetAttribute("StandRig") == true
	for _, instance in model:GetDescendants() do
		local part, axis = jointParts(instance)
		if part == nil or axis == nil or part.Parent ~= model then
			continue
		end
		local motor = instance :: JointInstance
		if standRig then
			local standName=R6_MOTOR_JOINTS[motor.Name] or motor.Name
			if instance:IsA("Motor6D") and CLIP_JOINTS[standName] then
				table.insert(joints, { Motor = motor, Axis = axis, Name = standName, MovesRoot = standName == "Torso" })
			end
			continue
		end
		local name = R6_PART_JOINTS[part.Name] or R15_JOINTS[part.Name]
		if name == nil then
			continue
		end
		table.insert(joints, {
			Motor = motor,
			Axis = axis,
			Name = name,
			Torso = if part.Name == "LowerTorso" then "Lower" elseif part.Name == "UpperTorso" then "Upper" else nil,
			MovesRoot = part.Name == "LowerTorso" or part.Name == "Torso",
		})
	end
	return joints
end

function PosePlayer.start(model: Model, clip: Clip, duration: number, startup: number, hold: boolean): boolean
	if duration <= 0 then
		return false
	end
	local joints = mapJoints(model)
	if #joints == 0 then
		return false
	end
	playing[model] = {
		Clip = clip,
		Joints = joints,
		Duration = duration,
		Startup = startup,
		Cursor = 0,
		SampledAt = os.clock(),
		PausedUntil = 0,
		Hold = hold,
	}
	return true
end

function PosePlayer.stop(model: Model)
	playing[model] = nil
end

function PosePlayer.isPlaying(model: Model): boolean
	return playing[model] ~= nil
end

function PosePlayer.isHolding(model: Model): boolean
	local current = playing[model]
	return current ~= nil and current.Hold
end

function PosePlayer.pause(model: Model, seconds: number)
	local current = playing[model]
	if current then
		current.PausedUntil = math.max(current.PausedUntil, os.clock() + seconds)
	end
end

local function clipTime(item: Playing): number
	if item.Hold then
		return 0
	end
	local peak = item.Clip.Peak
	if peak == nil or item.Startup <= 0 or item.Startup >= item.Duration then
		return item.Cursor / item.Duration
	end
	if item.Cursor <= item.Startup then
		return peak * item.Cursor / item.Startup
	end
	return peak + (1 - peak) * (item.Cursor - item.Startup) / (item.Duration - item.Startup)
end

local function sample(frames: { Frame }, t: number, linear: boolean): (Frame, Frame, number)
	for index = 2, #frames do
		local previous, nextFrame = frames[index - 1], frames[index]
		if t <= nextFrame.T then
			local alpha = math.clamp((t - previous.T) / (nextFrame.T - previous.T), 0, 1)
			return previous, nextFrame, if linear then alpha else alpha * alpha * (3 - 2 * alpha)
		end
	end
	local last = frames[#frames]
	return last, last, 0
end

local function orientation(degrees: Vector3?): CFrame
	if degrees == nil then
		return CFrame.identity
	end
	return CFrame.fromOrientation(math.rad(degrees.X), math.rad(degrees.Y), math.rad(degrees.Z))
end

-- Mistura a pose do clipe no instante t (0 a 1) por cima do Transform atual de cada junta.
local function blend(joints: { Joint }, clip: Clip, t: number, weightScale: number)
	local from, to, alpha = sample(clip.Frames, t, clip.Linear == true)
	local weight = (from.Weight + (to.Weight - from.Weight) * alpha) * weightScale
	if weight <= 0 then
		return
	end
	local rootOffset = (from.Joints.Root or Vector3.zero):Lerp(to.Joints.Root or Vector3.zero, alpha)
	local torso = orientation(from.Joints.Torso):Lerp(orientation(to.Joints.Torso), alpha)
	local lowerTorso = CFrame.identity:Lerp(torso, LOWER_TORSO_SHARE)
	for _, joint in joints do
		local motor = joint.Motor
		if motor.Parent == nil then
			continue
		end
		local target = if joint.Torso == "Lower" then lowerTorso
			elseif joint.Torso == "Upper" then lowerTorso:Inverse() * torso
			elseif joint.Name == "Torso" then torso
			else orientation(from.Joints[joint.Name]):Lerp(orientation(to.Joints[joint.Name]), alpha)
		if joint.MovesRoot then
			target = CFrame.new(rootOffset) * target
		end
		-- Guarda só o valor do Animator (a primeira escrita do quadro), não o de uma camada anterior.
		if restoreList[motor] == nil then
			restoreList[motor] = motor.Transform
		end
		motor.Transform = motor.Transform:Lerp(joint.Axis:Inverse() * target * joint.Axis, weight)
	end
end

function PosePlayer.setBase(model: Model, clip: Clip, weight: number, rate: number)
	local base = bases[model]
	if base == nil then
		local joints = mapJoints(model)
		if #joints == 0 then
			return
		end
		base = { Joints = joints, Layers = {}, SampledAt = os.clock() }
		bases[model] = base
	end
	local layer = base.Layers[clip]
	if layer == nil then
		layer = { Phase = 0, Weight = 0, Rate = 1 }
		base.Layers[clip] = layer
	end
	layer.Weight = math.clamp(weight, 0, 1)
	layer.Rate = rate
end

function PosePlayer.clearBase(model: Model)
	bases[model] = nil
end

-- Fase (0 a 1) do laço de base do modelo, ou nil se ele não está tocando (sons de passo).
function PosePlayer.basePhase(model: Model, clip: Clip): number?
	local base = bases[model]
	local layer = base and base.Layers[clip]
	return if layer then layer.Phase else nil
end

function PosePlayer.step(now: number)
	-- Camada de base (andar/correr em laço) primeiro; o clipe de ação mistura por cima dela.
	for model, base in bases do
		if not model:IsDescendantOf(workspace) then
			bases[model] = nil
			continue
		end
		local elapsed = now - base.SampledAt
		base.SampledAt = now
		for clip, layer in base.Layers do
			layer.Phase = (layer.Phase + elapsed * layer.Rate / (clip.Length or 1)) % 1
			blend(base.Joints, clip, layer.Phase, layer.Weight)
		end
	end
	for model, item in playing do
		if not model:IsDescendantOf(workspace) then
			playing[model] = nil
			continue
		end
		item.Cursor += math.max(0, now - math.max(item.SampledAt, item.PausedUntil))
		item.SampledAt = now
		if not item.Hold and item.Cursor >= item.Duration then
			playing[model] = nil
			continue
		end
		blend(item.Joints, item.Clip, clipTime(item), 1)
	end
end

function PosePlayer.restore()
	for motor, transform in restoreList do
		if motor.Parent then
			motor.Transform = transform
		end
	end
	table.clear(restoreList)
end

return PosePlayer
