# Juju — modelos Blender, restauração do HUD e correções de integração

Entrega de 29/11/2026 para Arthur e a IA do colaborador. Issue: https://github.com/arthhur1986-blip/Juju/issues/37.

**Estado final:** alterações salvas no Roblox Studio, versão **197** do Place **120964848923529**, universo **10777256383**. A experiência não foi publicada para jogadores. O Studio terminou em Edit.

## Comportamento entregue

- Sticky Fingers usa o modelo do arquivo Sticky-Fingers-revisado-v2.blend no sistema de invocação existente. A orientação foi corrigida em 180°; lados, pivôs das dez Motor6D e attachments dos punhos foram alinhados à frente do jogador.
- Selecionar **Stands → Spin → Equipar** veste o cinto do Gyro com duas Steel Balls nas laterais. Trata-se de visual do jogador: Spin mantém Visuals.Body=false e não invoca um humanoide genérico.
- Novo controller GyroVisual lê StandId confirmado, cria o visual local para os jogadores próximos, ajusta largura pelo torso e prende a Torso (R6) ou LowerTorso (R15). Remove o visual ao trocar de personagem/Stand, morrer, sair ou ficar fora da distância de exibição. Atualização de elegibilidade a cada 0,15 s, sem novo remote.
- A prévia de Spin mostra o cinto importado, em vez de EcoAstral. As prévias importadas ficam estáticas. Modelos/texturas podem levar um momento para carregar na primeira abertura.
- As duas cópias estáticas Workspace.QA_StickyFingers e Workspace.StickyFingers foram retiradas do mapa e preservadas em ServerStorage, com possibilidade de recuperar. Não existe um novo boneco estático de teste no Workspace.
- HUD recuperado das últimas revisões aprovadas: preto translúcido/dourado, nome JoJo, vida longa/fina/reflexiva sem 100/100, cores por vida, quatro ataques quadrados centralizados, teclas pequenas, COUNTER nas habilidades correspondentes e barras de dash/passiva. Navegação Stands/moedas/configuração/info e aba futura de emotes. Textos atuais das habilidades do colaborador foram preservados ao mesclar Strings.
- Não foram alterados os serviços de dano, cooldown, hitbox, movimentação, seleção autorizada no servidor ou os movesets StickyFingers/Spin. Os outros templates de Stand não foram substituídos.

## Decisões explícitas do Arthur

Foram escolhidos Sticky Fingers e **visual Spin/Gyro**, não Ball Breaker. A conta 1148650576 foi autorizada a receber até dois modelos; a pasta de exportação foi aprovada. Para as Steel Balls, Arthur escolheu **dividir preservando detalhes**, em vez de reduzir polígonos.

## Fontes e assets

Arquivos originais, lidos sem salvar sobre eles:

- E:\Jogos roblox\Terrain build\juju-kimiana-boke\sticky-fingers-blender-v2-2026-11-24\Sticky-Fingers-revisado-v2.blend
- E:\Jogos roblox\Terrain build\juju-kimiana-boke\gyro-tira-separada-central-2026-11-26\Gyro.blend

Preparação executada com Blender **5.2.3 LTS**, em processo separado, sem modificar a sessão aberta. Cópias exportadas em GLB com atlas de 2048 px para cor/normal/roughness. Materiais procedurais foram convertidos; a aparência depende da iluminação do Roblox, não foi validada equivalência pixel a pixel ao render Blender.

| Modelo permanente | Asset ID | GLB | Geometria exportada |
| --- | --- | --- | --- |
| Sticky Fingers | 138749635863808 | 3.955.632 bytes | 10 malhas, 42.476 triângulos; maior malha 14.318 |
| Gyro/Spin, acessórios | 119507266742212 | 13.775.724 bytes | 32 malhas, 344.700 triângulos; maior malha 10.985 |

Ambos terminaram com moderação Approved. Foram dois uploads de **Model**. O importador criou os mapas de imagem automaticamente; não houve uploads separados de Image nesta tarefa:

- Sticky: cor 118053241652450; normal 91156379183527; roughness 132979646486229; metalness 137119698495893.
- Gyro: cor 139662777861529; normal/roughness conforme campos do manifesto, IDs 100525657441510 e 94773510983908; o mapa de metalness compartilhado também está no manifesto.

A referência oficial consultada para o limite de 20 mil triângulos por malha: https://create.roblox.com/docs/art/modeling/specifications.md.

**Atenção de integração:** IDs acima representam as importações brutas. Rig, orientação, ancoragem e registro no jogo são ajustes das cópias locais. Reinserir o asset bruto não restaura automaticamente esses ajustes. Os pacotes importados originais foram preservados no backup; os templates usados no runtime não dependem de atualização automática de PackageLink.

## Instâncias e código

- ReplicatedStorage.Assets.StandModels.StickyFingers: StandRoot + dez MeshParts, dez Motor6D, FistR/FistL/Aura; tamanho 4,19693 × 5,49793 × 1,55782 studs. Rig rígido por partes, sem skinning.
- ReplicatedStorage.Assets.AvatarModels.GyroSpin: WaistRoot + 32 MeshParts soldados; tamanho do template 3,71999 × 0,93700 × 1,22000 studs.
- StarterPlayer.StarterPlayerScripts.Client.Controllers.GyroVisual: **novo**.
- StarterPlayer.StarterPlayerScripts.Client.Ui.StandPreview: prévia Spin/importados.
- Outros 17 fontes de HUD da restauração anterior estão em src/. Houve onze substituições de fontes existentes e seis novos módulos nessa restauração. Hud recebeu fallback para CombatUntil ausente no servidor atual; isso não reinstala a regra PvP antiga.

Este diretório guarda **19 fontes finais de cliente/textos**. É um registro da entrega; o repositório de runtime do colaborador pode ter outra estrutura. Não sincronize src/ por cima de mudanças mais novas sem comparar.

[Manifesto dos modelos finais](modelos-finais.json) registra MeshIds, mapas, tamanhos, CFrames, juntas e atributos após as correções. [Scripts Blender](autoria/) registram a preparação. As alterações existem no Place e nos arquivos locais, não apenas neste relatório.

## Validação realmente realizada

- Compilação de todos os 17 fontes na restauração do HUD, mais GyroVisual e StandPreview após a integração.
- Inicialização real de cliente e servidor: Falhas=0. A suíte que já existia no projeto executou **66 ok / 0 falhas em 6 arquivos**. Ela inclui erros deliberados (Spec_Core e Quebrado.OnTick); não são falhas novas. Não foram criados testes que reproduzem apenas o código novo.
- Conferência visual do HUD no PC, incluindo capturas. Em simulação iPhone 17 Pro, viewport 750×381: medidos quatro botões móveis 44×44 e barra PC efetivamente oculta quando TouchControls existe. Isso não equivale a teste num celular físico.
- Seleção por clique real na interface: Spin retornou “Stand equipado!”, StandId=Spin no personagem R15, um visual Gyro e zero corpos em ClientStands. Cinto/duas bolas observados no personagem e na prévia; fivela orientada para a frente.
- Invocação real do Sticky Fingers pela tecla E: StandPhase=Active, frente acompanhando o jogador. Lados medidos no espaço de StandRoot: braço direito X positivo, esquerdo X negativo. Pose idle observada após correção dos pivôs.
- Na inspeção final Edit: zero modelos estáticos Sticky/Gyro no Workspace; templates presentes, dez juntas Sticky, 32 MeshParts Gyro. Os dois módulos finais compilaram.
- Gravação confirmada: save_place Saved, TeamCreate, versão 197.

**Não realizados:** teste em dois clientes desta integração, R6 real, morte/respawn do acessório, dispositivo físico, benchmark de FPS/memória, validação completa de todas animações/habilidades ou nova auditoria anti-exploit. A escolha de preservar faces mantém o Gyro pesado (344.700 triângulos); não classificar como otimizado para mobile sem medir. Não foi restaurada a lógica de combate PvP de 24/11 sobre o código atual do colaborador.

## Backup e reversão

ServerStorage.IntegracaoModelosHud_20261129_Antes contém:

- onze módulos anteriores do HUD, identificados por OriginalPath;
- Imports com os dois pacotes originais;
- StickyFingers_AntesOrientacao e GyroSpin_AntesOrientacao;
- StandPreview_AntesGyro;
- CopiasForaDoMapa com os dois modelos estáticos retirados.

Para desfazer só os modelos, preservar primeiro o estado atual do colaborador, restaurar o template anterior se necessário, retirar GyroVisual e GyroSpin e voltar StandPreview pelo backup. Para o HUD, comparar os onze backups e os seis módulos criados antes de remover/substituir qualquer fonte. Não foi executado um rollback de teste.

Pasta canônica de entrega:
E:\Jogos roblox\Terrain build\juju-kimiana-boke\integracao-stands-hud-2026-11-29

O estágio temporário desta tarefa em C: foi transferido ao HD, com 36 arquivos conferidos byte a byte antes de remover duplicatas. Não foram movidos saves de outros jogos. Sem publicação do Place, DataStore ou novo upload além dos dois modelos autorizados.
