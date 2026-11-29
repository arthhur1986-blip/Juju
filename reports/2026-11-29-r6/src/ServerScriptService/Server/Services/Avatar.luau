--!strict
--[[
	Avatar (serviço) — corpo padrão dos jogadores (Config.Match.Avatar)
	Propósito: todo jogador nasce com o mesmo corpo R6 blocky, com escala e proporção fixas, seja qual
	for o pacote corporal do avatar. Do avatar ficam o rosto (a cabeça, porque a cabeça dinâmica traz o
	rosto na malha, com Face e a animação de expressão), as cores do corpo, as roupas clássicas (Shirt,
	Pants, GraphicTShirt), os acessórios rígidos e o cabelo/sobrancelha/cílios em camadas; saem tronco,
	braços e pernas de pacote, as roupas em camadas (mudam a silhueta) e as animações de pacote.
	O avatar é lido uma vez por sessão (Players:GetHumanoidDescriptionFromUserIdAsync) e guardado; o
	Spawn carrega cada personagem já com a descrição padronizada (LoadCharacterWithHumanoidDescriptionAsync),
	com Avatar Settings definido como Somente R6; vale em todo spawn e respawn, sem troca visível depois de nascer.

	API pública:
		Avatar.description(player): HumanoidDescription   -- cópia nova a cada chamada (pode esperar a web)
	Dependências: núcleo (Config, Logger).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)

local Avatar = {
	Name = "Avatar",
	Dependencies = {} :: { string },
}

local BODY_PARTS = { "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local ANIMATIONS = { "ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "RunAnimation",
	"SwimAnimation", "WalkAnimation" }
-- Acessórios em camadas que podem ficar (não são roupa: não mudam a silhueta do corpo).
local LAYERED_KEPT: { [Enum.AccessoryType]: boolean } = {
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}

local config: any
local logger: any
local cache: { [Player]: HumanoidDescription } = {}

local function readAvatar(player: Player): HumanoidDescription?
	for attempt = 1, config.ReadAttempts do
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
		end)
		if ok and result then
			return result
		end
		if attempt < config.ReadAttempts then
			task.wait(config.RetryDelay)
		else
			logger:warn("Avatar não foi lido; nasce com o corpo padrão sem roupas", { Jogador = player.Name, Erro = result })
		end
	end
	return nil
end

-- Corpo padrão por cima do que veio do avatar: tira pacote, roupas em camadas e animações; fixa as escalas.
local function standardize(description: HumanoidDescription)
	for _, part in BODY_PARTS do
		(description :: any)[part] = 0
	end
	for _, animation in ANIMATIONS do
		(description :: any)[animation] = 0
	end
	local scales = config.Scales
	description.HeightScale = scales.Height
	description.WidthScale = scales.Width
	description.DepthScale = scales.Depth
	description.HeadScale = scales.Head
	description.BodyTypeScale = scales.BodyType
	description.ProportionScale = scales.Proportion
	local kept = {}
	for _, accessory in description:GetAccessories(true) do
		if not accessory.IsLayered or LAYERED_KEPT[accessory.AccessoryType] then
			table.insert(kept, accessory)
		end
	end
	description:SetAccessories(kept, true)
end

function Avatar.description(player: Player): HumanoidDescription
	local cached = cache[player]
	if cached then
		return cached:Clone()
	end
	local read = readAvatar(player)
	if read == nil then
		-- Falha da web: não guarda, o próximo spawn tenta de novo.
		local fallback = Instance.new("HumanoidDescription")
		standardize(fallback)
		return fallback
	end
	standardize(read)
	if player.Parent == Players then
		cache[player] = read
	end
	return read:Clone()
end

function Avatar.Init(deps: Types.Deps)
	config = deps.Config.Match.Avatar
	logger = deps.Logger.new("Avatar")
end

function Avatar.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		local description = cache[player]
		cache[player] = nil
		if description then
			description:Destroy()
		end
	end)
end

return Avatar
