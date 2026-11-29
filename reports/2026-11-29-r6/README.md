# Padrão R6 — jogadores, Stands e treino

Pedido de Arthur em 29/11/2026: adotar R6 no jogo e nos Stands; ajustar a qualidade das animações depois. A entrega anterior de modelos/HUD permanece como base: issue37. Acompanhamento desta mudança: issue38.

## Resultado

- **Avatar Settings → Somente R6** salvo pela interface do Studio. Antes estava Somente R15. A configuração pertence à experiência e não é uma propriedade scriptável de StarterPlayer. O aviso de salvar/reiniciar todos os locais foi confirmado.
- O carregamento existente Spawn → Avatar.description → LoadCharacterWithHumanoidDescriptionAsync foi preservado. Foram observados spawn e respawn reais com Humanoid.RigType=R6 e as sete BaseParts do personagem (seis segmentos mais HumanoidRootPart).
- Nove templates convertidos: EcoAstral, SilverChariot, MagiciansRed, TheWorld, StarPlatinum, KillerQueen, GoldExperience, CrazyDiamond e StickyFingers.
- Rig de Stand com HumanoidRootPart e seis Motor6D: RootJoint, Neck, Right Shoulder, Left Shoulder, Right Hip, Left Hip. Torso e cabeça permanecem; cada braço/perna passa a ser um único grupo rígido. Os antigos pedaços de malha Upper/Lower ficam soldados ao mesmo controlador: não há cotovelo ou joelho articulado.
- Aparência preservada: a conversão conferiu CFrame, tamanho, cor, transparência, MeshId, TextureID e mapas SurfaceAppearance de **325 peças visíveis**. Não houve remalhamento, novo bake, escala ou nova publicação de assets.
- Fallback ProceduralStand também usa seis segmentos, sete peças contando a raiz e seis articulações R6.
- Bonecos de treino novos usam CreateHumanoidModelFromDescriptionAsync com Enum.HumanoidRigType.R6.
- Visual do Spin/Gyro continua sendo cinto/Steel Balls, sem corpo de Stand. No R6 foi confirmado preso ao Torso; voltou após o respawn.

## Animações: escopo intencionalmente limitado

Nenhum AnimationId, clipe, keyframe, duração ou curva de animação foi refeito. PosePlayer recebeu apenas o mapeamento de nomes de peças/juntas R6 para os canais já existentes. Isso mantém compatibilidade básica e ignora canais inexistentes de cotovelo/joelho. A coreografia, poses e refinamento ficam para uma próxima tarefa, como solicitado.

Não foram reequilibrados dano, cooldown, velocidade de ataque, hitboxes ou movimentos. Não foi modificado o PlayerModule nativo do Roblox: seus ramos de compatibilidade R15 permanecem.

## Código alterado

Fontes finais em [src/](src/):

1. ReplicatedStorage.Shared.Config.Match — RigType=R6 na seção Avatar e documentação.
2. ServerScriptService.Server.Services.Avatar — documentação do padrão R6; padronização da descrição mantida.
3. StarterPlayer.StarterPlayerScripts.Client.Animation.PosePlayer — aliases estruturais R6.
4. StarterPlayer.StarterPlayerScripts.Client.Stand.ProceduralStand — fallback de seis segmentos.
5. ServerScriptService.Server.Dev.DummyManager — rig R6 e API Async atual.

[converter-stands.luau](converter-stands.luau) registra a conversão executada. [rigs-r6.json](rigs-r6.json) contém juntas, CFrames e grupos rígidos finais. São registros para revisão; comparar com mudanças posteriores do colaborador antes de aplicar novamente.

A configuração global R6 da interface **não está contida em um script**. Não substituir isso por um atributo fictício CharacterRigType em StarterPlayer.

## Validação realizada

- Cinco fontes finais compilados.
- Cliente e servidor iniciaram com Falhas=0.
- Suíte existente: **66 ok / 0 falhas / 6 arquivos**. Os erros deliberados Spec_Core e Quebrado.OnTick continuam esperados. A suíte não passou a cobrir todas as animações R6 por causa desta mudança.
- Nascimento real do jogador: Humanoid.RigType.R6; Head, Torso, Right Arm, Left Arm, Right Leg, Left Leg e HumanoidRootPart.
- Invocação Sticky Fingers por E: StandPhase=Active, RigType=R6, seis motores e todas as 15 BaseParts conectadas à raiz. Incluem dez malhas visuais, quatro controladores invisíveis de membros e a raiz.
- Grafo dos nove templates: **450/450 BaseParts conectadas**, seis motores por modelo. Todos os 325 visuais anteriores preservados nas propriedades conferidas.
- Fallback instanciado isoladamente: R6, sete peças, seis motores; destruído após a leitura.
- Troca para Spin enviada pelo RemoteEvent existente Menu/SelectStand e validada pelo servidor: StandIdSpin, um Gyro, zero corpos de Stand, WaistAttachment.Part0=Torso.
- Morte controlada em Play e respawn pelo Spawn existente: jogador voltou vivo, R6, Spin e cinto recriado. Encaixe relativo do cinto ao torso: Y=-0,925 stud.
- DummyManager.spawn exercitado em Play com State.register de fixture: modelo R6 e sete peças. Manager.clear e pasta temporária removidos. Não foi teste de combate com State real nem de todos os tipos de dummy.
- Captura da interface confirmou Somente R6 salvo. Personagem R6 e Gyro após respawn foram inspecionados. Uma captura MCP do Sticky ficou pendente e foi cancelada; os dados de rig/conectividade vieram das leituras reais, não de uma imagem inexistente.

Não realizados: sessão com dois clientes, dispositivo físico, benchmark de desempenho, revisão completa de M1/dash/bloqueio/habilidades, animações novas ou teste de rollback. O Gyro mantém a geometria pesada da entrega anterior, sem nova otimização.

## Estado salvo e reversão

- Place120964848923529 / universo10777256383.
- **Salvo no Studio/TeamCreate: versão200.**
- Fontes/modelos do Place não foram publicados para jogadores. A configuração R6 da experiência foi salva separadamente pela interface.
- Studio terminou em Edit, sem pasta de dummy de validação.
- Nenhum asset novo foi enviado nesta tarefa.

Backup: ServerStorage.PadraoR6_Antes_20261129 contém StandModels antes da conversão, os cinco fontes anteriores e os atributos PreviousAvatarSetting=R15 Only / RequestedAvatarSetting=R6 Only.

Para reverter, comparar/restaurar modelos e fontes desse backup e, separadamente, voltar Avatar Settings para Somente R15 pela interface. Essa configuração exige confirmação de salvar/reiniciar. Não restaurar automaticamente o backup antigo da issue37 sobre alterações novas do colaborador.

Pasta canônica:
E:\Jogos roblox\Terrain build\juju-kimiana-boke\r6-2026-11-29

## Documentação consultada

- [Avatar Settings: controle Somente R6 e configuração fora dos scripts](https://create.roblox.com/docs/studio/avatar-settings).
- [Players: criação de modelo com rig explícito](https://create.roblox.com/docs/reference/engine/classes/Players#CreateHumanoidModelFromDescriptionAsync).
- [Player: carregamento por HumanoidDescription](https://create.roblox.com/docs/reference/engine/classes/Player#LoadCharacterWithHumanoidDescriptionAsync).
- [Aparência: escalas de HumanoidDescription não afetam R6](https://create.roblox.com/docs/characters/appearance).
