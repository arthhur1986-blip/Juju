--!strict
--[[
	Config.Match
	Propósito: regras de partida, kills e spawn (seções 6.10 e 6.12). Só dados.
	Dependências: TableUtil.
]]
local TableUtil = require(script.Parent.Parent.Util.TableUtil)

local Match = {
	MaxPlayers = 24, -- também precisa ser ajustado nas configurações do lugar publicado
	KillCreditWindow = 8, -- s: último atacante dentro desta janela leva o kill
	AssistWindow = 10, -- s
	AssistMinDamage = 20,
	BountyMinStreak = 5,
	StreakCapForCoins = 10,
	-- Trocar de Stand (seleção, Fase 6): morto vale na hora (no próximo corpo); vivo, só fora de
	-- combate e parado.
	StandSwap = {
		OutOfCombat = 6, -- s sem levar dano nem dar M1 -- TUNE
		Cooldown = 2, -- s entre trocas aceitas -- TUNE
	},
	Spawn = {
		MinDistanceFromEnemy = 60,
		CandidateCount = 3, -- sorteia entre os N pontos mais distantes -- TUNE
	},
	-- Corpo padrão de todo jogador (pedido do usuário, 19/11/2026): R6 blocky com escala e proporção
	-- fixas, qualquer que seja o pacote corporal do avatar. Do avatar ficam rosto (cabeça), cores,
	-- roupas clássicas, acessórios rígidos e cabelo em camadas; saem tronco/braços/pernas de pacote,
	-- roupas em camadas e animações de pacote. É o corpo de referência dos dashes, das hitboxes e do
	-- encaixe dos Stands.
	Avatar = {
		RigType = "R6", -- Avatar Settings > Somente R6 (29/11/2026); escalas nao afetam R6.
		Scales = { Height = 1, Width = 1, Depth = 1, Head = 1, BodyType = 0, Proportion = 0 },
		ReadAttempts = 2, -- tentativas de ler o avatar; falhando, nasce com o corpo padrão sem roupas
		RetryDelay = 1, -- s entre tentativas
	},
}

return TableUtil.deepFreeze(Match)
