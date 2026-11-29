--!strict
--[[
	Strings
	Propósito: todo texto visível ao jogador vem daqui (R06), em português do Brasil. Nomes da obra
	ficam em Branding; Strings.get procura primeiro aqui e depois em Branding.

	API pública:
		Strings.get(chave, variáveis?): string   -- "{nome}" no texto é trocado por variáveis.nome
		Strings.has(chave): boolean
	Chave inexistente devolve a própria chave e avisa uma vez (fácil de achar no Output).

	Dependências: Branding.
	Exemplo:
		Strings.get("ui.respawnIn", { seconds = 3 })  --> "Renascendo em 3 s"
]]
local Branding = require(script.Parent.Branding)

local Texts: { [string]: string } = {
	-- Ações (configurações de teclas e botões mobile)
	["action.M1"] = "Atacar",
	["action.Block"] = "Bloquear",
	["action.Dash"] = "Dash",
	["action.Sprint"] = "Correr",
	["action.ToggleStand"] = "Invocar/guardar Stand",
	["action.Ability1"] = "Habilidade 1",
	["action.Ability2"] = "Habilidade 2",
	["action.Ability3"] = "Habilidade 3",
	["action.Ability4"] = "Habilidade 4",
	["action.Ultimate"] = "Ultimate",
	["action.Pose"] = "Pose",
	["action.Scoreboard"] = "Placar",

	-- Motivos de habilidade negada (Ability/Denied)
	["ability.denied.Cooldown"] = "Em recarga",
	["ability.denied.NoStand"] = "Invoque o Stand primeiro",
	["ability.denied.State"] = "Agora não dá",
	["ability.denied.Validate"] = "Sem alvo válido",
	["ability.denied.Locked"] = "Bloqueada",
	["ability.denied.Silenced"] = "Silenciado",
	["ability.denied.Charge"] = "Ultimate sem carga",
	["ability.denied.Unknown"] = "Indisponível",
	-- Motivo específico mandado pelo Validate de um Stand (vale no lugar do genérico acima)
	["ability.denied.detail.NoExit"] = "Saída bloqueada",
	["ability.denied.detail.NotReady"] = "Em breve",

	-- Raridades
	["rarity.Common"] = "Comum",
	["rarity.Rare"] = "Raro",
	["rarity.Epic"] = "Épico",
	["rarity.Legendary"] = "Lendário",
	["rarity.Mythic"] = "Mítico",

	-- Zonas com nome genérico (a da obra fica em Branding)
	["zone.City.name"] = "Cidade",
	["zone.Desert.name"] = "Deserto do Egito",
	["zone.Canals.name"] = "Veneza",

	-- Stand (frase de invocação quando o Stand não tem uma própria em Branding: stand.<Id>.catchphrase)
	["stand.catchphrase.default"] = "STAND!",

	-- Nomes genéricos dos golpes (os nomes da obra ficam em Branding)
	["stand.StickyFingers.ability.2.name"] = "Braço Destacável",
	["stand.StickyFingers.ability.3.name"] = "Porta de Zíper",
	["stand.StickyFingers.ability.4.name"] = "Corpo de Zíper",
	["stand.StickyFingers.passive.name"] = "Soco de Zíper",
	["stand.Spin.ability.1.name"] = "Arremesso de Bola de Aço",
	["stand.Spin.ability.2.name"] = "Bola em Ricochete",
	["stand.Spin.ability.3.name"] = "Giro na Pele",
	["stand.Spin.ability.4.name"] = "Escudo de Giro",

	-- Faixas de efeito sobre a cabeça (docs/GUIA_VFX.md)
	["fx.counter"] = "CONTRA!",

	-- Descrições do kit na seleção de Stand (sem nomes da obra: esses ficam em Branding)
	["stand.StickyFingers.ability.1.desc"] = "Rajada de 12 socos andando devagar e um soco final que arremessa.",
	["stand.StickyFingers.ability.2.desc"] = "O braço voa em linha reta; se acertar, puxa o alvo e atordoa.",
	["stand.StickyFingers.ability.3.desc"] = "Atravessa um zíper e sai atrás do alvo mirado. Invulnerável na travessia.",
	["stand.StickyFingers.ability.4.desc"] = "Por 1,2 s, o primeiro golpe de perto passa direto e leva um contra-ataque.",
	["stand.Spin.ability.1.desc"] = "A bola de aço voa em linha reta e atordoa quem acerta; depois volta à mão.",
	["stand.Spin.ability.2.desc"] = "Bola que quica até 2 vezes no chão e nas paredes.",
	["stand.Spin.ability.3.desc"] = "Toque de perto que deixa lento e sem dash por 2,5 s.",
	["stand.Spin.ability.4.desc"] = "A bola gira à frente e anula os projéteis que chegam por 0,8 s.",
	["stand.Spin.passive.desc"] = "Acertos seguidos com a bola deixam o próximo arremesso mais forte e mais largo; errar zera.",
	["stand.StickyFingers.passive.desc"] = "Socos somam zíperes no alvo; com 5, o próximo golpe abre: dano extra e +15% de dano por 3 s.",

	-- HUD
	["hud.stand"] = "STAND",
	["hud.noStand"] = "Sem Stand",
	["hud.passive"] = "Passiva: {name}",

	-- Kill feed
	["feed.you"] = "Você",
	["feed.kill"] = "{killer} derrotou {victim}",
	["feed.died"] = "{victim} caiu",
	["feed.streak"] = "· sequência de {streak}",

	-- Menu principal
	["menu.title"] = "STAND ARENA",
	["menu.subtitle"] = "Battlegrounds de Stands",
	["menu.play"] = "Jogar",
	["menu.stands"] = "Stands",
	["menu.settings"] = "Configurações",
	["menu.back"] = "Voltar",
	["menu.open"] = "MENU",
	["menu.noSave"] = "Versão de teste: o progresso não é salvo.",

	-- Seleção de Stand
	["select.title"] = "Escolha seu Stand",
	["select.all"] = "Todas",
	["select.part"] = "Parte {part}",
	["select.coins"] = "{coins} moedas",
	["select.user"] = "Usuário: {user}",
	["select.cooldown"] = "{seconds} s",
	["select.passive"] = "Passiva",
	["select.equip"] = "Equipar",
	["select.equipped"] = "Equipado",
	["select.locked"] = "Bloqueado",
	["select.price"] = "Desbloqueie por {price} moedas",
	["select.pending"] = "Vale quando você renascer",
	["select.result.ok"] = "Stand equipado!",
	["select.result.Locked"] = "Esse Stand está bloqueado",
	["select.result.InCombat"] = "Saia do combate para trocar de Stand",
	["select.result.Cooldown"] = "Espere um pouco para trocar de novo",
	["select.result.Unknown"] = "Esse Stand não está disponível",

	-- Configurações
	["settings.title"] = "Configurações",
	["settings.volume"] = "Volume geral",
	["settings.music"] = "Música",
	["settings.reduceEffects"] = "Reduzir efeitos",
	["settings.reduceFlashes"] = "Reduzir clarões",
	["settings.reduceShake"] = "Reduzir tremida da câmera",
	["settings.on"] = "Ligado",
	["settings.off"] = "Desligado",
	["settings.keys"] = "Teclas",
	["settings.pressKey"] = "Aperte uma tecla…",
	["settings.keyReserved"] = "Essa tecla não pode ser usada",
	["settings.resetKeys"] = "Teclas padrão",
	["settings.touchKeys"] = "No toque, use os botões na tela.",

	-- Tela de morte
	["death.title"] = "DERROTADO",
	["death.by"] = "por {killer}",
	["death.byStand"] = "por {killer} com {stand}",
	["death.change"] = "Trocar Stand",

	-- Placar (abates, mortes e sequência entram na Fase 7.2)
	["scoreboard.title"] = "Placar",
	["scoreboard.player"] = "Jogador",
	["scoreboard.stand"] = "Stand",

	-- Geral
	["ui.respawnIn"] = "Renascendo em {seconds} s",
	["combo.hits"] = "HITS",
	["ui.loading"] = "Carregando...",
	["ui.connectionProblem"] = "Problema de conexão com o servidor. Tente entrar de novo.",
}

-- HUD_REFERENCE_20261117: textos da revisão visual, preservando o catálogo existente.
local HudTexts = {
 ["hud.health"] = "VIDA",
 ["hud.ultimate"] = "ULTIMATE",
 ["hud.ultimateSoon"] = "ULTIMATE  ·  EM BREVE",
 ["hud.dash"] = "Dash / esquiva",
 ["hud.summon"] = "Invocar Stand",
 ["hud.store"] = "Guardar Stand",
 ["nav.home"] = "Menu",
 ["nav.settings"] = "Config.",
 ["nav.info"] = "Info",
 ["nav.close"] = "X",
 ["nav.coins"] = "MOEDAS",
 ["nav.server"] = "SERVIDOR",
 ["menu.tagline"] = "Escolha seu poder. Entre na arena.",
 ["info.title"] = "Seu personagem",
 ["info.player"] = "Jogador",
 ["info.stand"] = "Stand equipado",
 ["info.health"] = "Vida atual",
 ["info.session"] = "Tempo nesta sessão",
 ["info.controls"] = "Controles",
 ["info.guide"] = "Como jogar",
 ["info.skills"] = "Habilidades",
 ["info.guideBody"] = "Escolha um Stand no menu superior e invoque para usar suas habilidades. Combine quatro socos, bloqueio e esquivas. As recargas aparecem em cada habilidade.",
 ["settings.tab.general"] = "Geral",
 ["settings.tab.controls"] = "Controles",
 ["settings.tab.audio"] = "Áudio",
 ["settings.tab.performance"] = "Desempenho",
 ["settings.gameInfo"] = "Informações do jogo",
 ["settings.gameInfo.desc"] = "Veja seu personagem, os controles e como jogar.",
 ["settings.cameraShake"] = "Tremida da câmera",
 ["settings.cameraShake.desc"] = "Ativa o movimento da câmera nos impactos.",
 ["settings.progress"] = "Seu progresso",
 ["settings.progress.desc"] = "Gerencie seus Stands no menu de seleção.",
 ["settings.volume.desc"] = "Ajusta o volume de todos os sons.",
 ["settings.music.desc"] = "Ajusta o volume da música.",
 ["settings.reduceEffects.desc"] = "Exibe menos partículas e detalhes nos efeitos.",
 ["settings.reduceFlashes.desc"] = "Diminui os clarões durante o combate.",
 ["settings.rebindHint"] = "Clique na tecla para trocar. Esc cancela.",
 ["menu.title"] = "JUJU\nKIMIANA BOKE",
}
for key,value in HudTexts do Texts[key]=value end

-- HUD compacto: o total persistente da conta fica para uma etapa posterior.
local CompactTexts = {
 ["hud.dashShort"] = "Dash",
 ["scoreboard.title"] = "Jogadores",
 ["scoreboard.kills"] = "Kills",
 ["scoreboard.session"] = "Abates desta sessão",
}
for key,value in CompactTexts do Texts[key]=value end

-- Botão do ataque de passiva (R).
Texts["action.Passive"] = "Ataque de passiva"

-- HUD restaurado em 29/11/2026; textos do moveset atual preservados.
Texts["emotes.inventory"] = "Inventário"
Texts["emotes.store"] = "Loja"
Texts["emotes.undefined"] = "N/D"
Texts["emotes.empty"] = "Espaço vazio"
Texts["emotes.offer"] = "Emote {index}"
Texts["select.available"] = "Disponível"
Texts["emotes.open"] = "Giros de emotes"
Texts["emotes.title"] = "Emotes"
Texts["emotes.balance"] = "Saldo: {coins} moedas"
Texts["emotes.coming"] = "Novos emotes chegando"
Texts["emotes.description"] = "Use suas moedas para girar emotes aleatórios, sem raridades. Os emotes serão adicionados em breve."
Texts["emotes.roll"] = "Girar emote"
Texts["emotes.soon"] = "Em breve"
Texts["emotes.unavailable"] = "Girar emote — disponível em breve"
Texts["action.M1"] = "Atacar"
Texts["action.Block"] = "Bloquear"
Texts["action.Dash"] = "Dash"
Texts["action.Sprint"] = "Correr"
Texts["action.ToggleStand"] = "Invocar/guardar Stand"
Texts["action.Ability1"] = "Habilidade 1"
Texts["action.Ability2"] = "Habilidade 2"
Texts["action.Ability3"] = "Habilidade 3"
Texts["action.Ability4"] = "Habilidade 4"
Texts["action.Ultimate"] = "Ultimate"
Texts["action.Pose"] = "Pose"
Texts["action.Scoreboard"] = "Placar"
Texts["ability.denied.Cooldown"] = "Em recarga"
Texts["ability.denied.NoStand"] = "Invoque o Stand primeiro"
Texts["ability.denied.State"] = "Agora não dá"
Texts["ability.denied.Validate"] = "Sem alvo válido"
Texts["ability.denied.Locked"] = "Bloqueada"
Texts["ability.denied.Silenced"] = "Silenciado"
Texts["ability.denied.Charge"] = "Ultimate sem carga"
Texts["ability.denied.Unknown"] = "Indisponível"
Texts["ability.denied.detail.NoMark"] = "Nenhuma marca"
Texts["ability.denied.detail.NothingToRestore"] = "Nada para restaurar"
Texts["zone.City.name"] = "Cidade"
Texts["zone.Desert.name"] = "Deserto do Egito"
Texts["zone.Canals.name"] = "Veneza"
Texts["fx.counter"] = "CONTRA!"
Texts["hud.stand"] = "STAND"
Texts["hud.noStand"] = "Sem Stand"
Texts["hud.passive"] = "Passiva: {name}"
Texts["feed.you"] = "Você"
Texts["feed.kill"] = "{killer} derrotou {victim}"
Texts["feed.died"] = "{victim} caiu"
Texts["feed.streak"] = "· sequência de {streak}"
Texts["menu.title"] = "STAND ARENA"
Texts["menu.subtitle"] = "Battlegrounds de Stands"
Texts["menu.play"] = "Jogar"
Texts["menu.stands"] = "Stands"
Texts["menu.characters"] = "Personagens"
Texts["menu.settings"] = "Configurações"
Texts["menu.back"] = "Voltar"
Texts["menu.open"] = "MENU"
Texts["menu.noSave"] = "Versão de teste: o progresso não é salvo."
Texts["select.title"] = "Escolha seu Stand"
Texts["select.all"] = "Todas"
Texts["select.part"] = "Parte {part}"
Texts["select.coins"] = "{coins} moedas"
Texts["select.user"] = "Usuário: {user}"
Texts["select.cooldown"] = "{seconds} s"
Texts["select.passive"] = "Passiva"
Texts["select.equip"] = "Equipar"
Texts["select.equipped"] = "Equipado"
Texts["select.pending"] = "Vale quando você renascer"
Texts["select.result.ok"] = "Stand equipado!"
Texts["select.result.Locked"] = "Esse Stand está bloqueado"
Texts["select.result.InCombat"] = "Saia do combate para trocar de Stand"
Texts["select.result.Cooldown"] = "Espere um pouco para trocar de novo"
Texts["select.result.Unknown"] = "Esse Stand não está disponível"
Texts["settings.title"] = "Configurações"
Texts["settings.volume"] = "Volume geral"
Texts["settings.music"] = "Música"
Texts["settings.reduceEffects"] = "Reduzir efeitos"
Texts["settings.reduceFlashes"] = "Reduzir clarões"
Texts["settings.reduceShake"] = "Reduzir tremida da câmera"
Texts["settings.on"] = "Ligado"
Texts["settings.off"] = "Desligado"
Texts["settings.keys"] = "Teclas"
Texts["settings.pressKey"] = "Aperte uma tecla…"
Texts["settings.keyReserved"] = "Essa tecla não pode ser usada"
Texts["settings.resetKeys"] = "Teclas padrão"
Texts["settings.touchKeys"] = "No toque, use os botões na tela."
Texts["death.title"] = "DERROTADO"
Texts["death.by"] = "por {killer}"
Texts["death.byStand"] = "por {killer} com {stand}"
Texts["death.change"] = "Trocar Stand"
Texts["scoreboard.title"] = "Placar"
Texts["scoreboard.player"] = "Jogador"
Texts["scoreboard.stand"] = "Stand"
Texts["ui.respawnIn"] = "Renascendo em {seconds} s"
Texts["combo.hits"] = "HITS"
Texts["ui.loading"] = "Carregando..."
Texts["ui.connectionProblem"] = "Problema de conexão com o servidor. Tente entrar de novo."
Texts["hud.health"] = "VIDA"
Texts["hud.counter"] = "COUNTER"
Texts["info.credits"] = "Créditos"
Texts["info.creditsBody"] = "Tipografia JoJo: TextStudio, modelo de Eagen9. Gerador de fontes: https://pt.textstudio.com/ · https://pt.textstudio.com/logo/fonte-jojo-2160"
Texts["hud.ultimate"] = "ULTIMATE"
Texts["hud.ultimateSoon"] = "ULTIMATE  ·  EM BREVE"
Texts["hud.dash"] = "Dash / esquiva"
Texts["hud.summon"] = "Invocar Stand"
Texts["hud.store"] = "Guardar Stand"
Texts["nav.home"] = "Menu"
Texts["nav.settings"] = "Config."
Texts["nav.info"] = "Info"
Texts["nav.close"] = "X"
Texts["nav.coins"] = "MOEDAS"
Texts["nav.server"] = "SERVIDOR"
Texts["menu.tagline"] = "Escolha seu poder. Entre na arena."
Texts["info.title"] = "Seu personagem"
Texts["info.player"] = "Jogador"
Texts["info.stand"] = "Stand equipado"
Texts["info.health"] = "Vida atual"
Texts["info.session"] = "Tempo nesta sessão"
Texts["info.controls"] = "Controles"
Texts["info.guide"] = "Como jogar"
Texts["info.skills"] = "Habilidades"
Texts["info.guideBody"] = "Escolha um Stand no menu superior e invoque para usar suas habilidades. Combine quatro socos, bloqueio e esquivas. As recargas aparecem em cada habilidade."
Texts["settings.tab.general"] = "Geral"
Texts["settings.tab.controls"] = "Controles"
Texts["settings.tab.audio"] = "Áudio"
Texts["settings.tab.performance"] = "Desempenho"
Texts["settings.gameInfo"] = "Informações do jogo"
Texts["settings.gameInfo.desc"] = "Veja seu personagem, os controles e como jogar."
Texts["settings.cameraShake"] = "Tremida da câmera"
Texts["settings.cameraShake.desc"] = "Ativa o movimento da câmera nos impactos."
Texts["settings.progress"] = "Seu progresso"
Texts["settings.progress.desc"] = "Gerencie seus Stands no menu de seleção."
Texts["settings.volume.desc"] = "Ajusta o volume de todos os sons."
Texts["settings.music.desc"] = "Ajusta o volume da música."
Texts["settings.reduceEffects.desc"] = "Exibe menos partículas e detalhes nos efeitos."
Texts["settings.reduceFlashes.desc"] = "Diminui os clarões durante o combate."
Texts["settings.rebindHint"] = "Clique na tecla para trocar. Esc cancela."
Texts["menu.title"] = "JUJU\nKIMIANA BOKE"
Texts["hud.dashShort"] = "Dash"
Texts["scoreboard.title"] = "Jogadores"
Texts["scoreboard.kills"] = "Kills"
Texts["scoreboard.session"] = "Abates desta sessão"
Texts["action.Passive"] = "Ataque de passiva"

local warnedKeys: { [string]: boolean } = {}

local Strings = {}

function Strings.has(key: string): boolean
	return Texts[key] ~= nil or Branding.Texts[key] ~= nil
end

function Strings.get(key: string, variables: { [string]: any }?): string
	local text = Texts[key] or Branding.Texts[key]
	if text == nil then
		if not warnedKeys[key] then
			warnedKeys[key] = true
			warn(`[StandArena][Strings][AVISO] chave de texto inexistente: {key}`)
		end
		return key
	end
	if variables ~= nil then
		local vars: { [string]: any } = variables
		text = (string.gsub(text, "{(%w+)}", function(name: string): string
			local value = vars[name]
			if value == nil then
				return "{" .. name .. "}"
			end
			return tostring(value)
		end))
	end
	return text
end

return table.freeze(Strings)
