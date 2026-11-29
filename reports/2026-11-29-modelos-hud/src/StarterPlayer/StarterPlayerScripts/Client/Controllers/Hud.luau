--!strict
-- HUD compacto: combate no centro inferior, nome/vida no alto à esquerda.
-- Consome apenas vida e atributos confirmados. Não muda regras de combate.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types = require(Shared.Types)
local Client = script.Parent.Parent
local StandCatalog = require(Client.Stand.StandCatalog)
local Theme = require(Client.Ui.Theme)
local UiKit = require(Client.Ui.UiKit)
local SlantedBar = require(Client.Ui.SlantedBar)
local JojoText = require(Client.Ui.JojoText)
local Mobile = require(Client.Ui.MobileLayout)
local Hud = { Name = "Hud", Dependencies = { "Input", "Settings", "HudSlots" } }
local deps: Types.Deps = {}
local ui: any = {}
local connections: { RBXScriptConnection } = {}
local trailToken = 0
local pulse: Tween? = nil
local touch = false

local function label(parent: Instance, name: string, text: string, pos: UDim2, size: UDim2, font: Enum.Font?, color: Color3?): TextLabel
 local t = UiKit.label(parent, text, { Name=name, Position=pos, Size=size, Font=font or Theme.Fonts.Body, TextColor3=color or Theme.Colors.Paper })
 return t
end
local function bar(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3): (Frame, Frame)
 local back = UiKit.new("Frame", {Name=name, Position=pos, Size=size, BackgroundColor3=Theme.Colors.Ink, BackgroundTransparency=Theme.Surface.Control, BorderSizePixel=0, ClipsDescendants=true, Parent=parent})
 UiKit.corner(back, 0)
 UiKit.stroke(back, 1, Theme.Colors.Accent)
 UiKit.goldRelief(back,false,"Box")
 local fill = UiKit.new("Frame", {Name="Fill", BackgroundColor3=color, BorderSizePixel=0, Size=UDim2.fromScale(1,1), Parent=back})
 UiKit.corner(fill, 0)
 return back, fill
end
local function tweenFill(fill: Frame, fraction: number, duration: number)
 TweenService:Create(fill, TweenInfo.new(duration), {Size=UDim2.fromScale(math.clamp(fraction,0,1),1)}):Play()
end
-- Aviso textual compacto, sem caveira e com letras sem sobreposicao.
local function buildCombatTag(screen:ScreenGui)
 ui.CombatTag=UiKit.new("Frame",{Name="CombatTag",AnchorPoint=Vector2.new(0,1),BackgroundTransparency=1,Size=UDim2.fromOffset(184,28),Visible=false,Parent=screen})
 local caption=label(ui.CombatTag,"CombatText","EM COMBATE",UDim2.fromOffset(0,3),UDim2.new(1,0,0,23),Enum.Font.Bangers,Color3.fromRGB(255,38,51))
 caption.TextXAlignment=Enum.TextXAlignment.Left
 UiKit.stroke(caption,1,Theme.Colors.Ink)
 JojoText.attach(caption,17,Color3.new(1,0,0),{Overlap=0,Tracking=12,Space=50})
end

local function refreshCombatTag()
 local character=Players.LocalPlayer.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local untilTime=character and character:GetAttribute(deps.Constants.Attributes.CombatUntil or "CombatUntil")
 ui.CombatTag.Visible=humanoid~=nil and humanoid.Health>0 and typeof(untilTime)=="number" and untilTime>workspace:GetServerTimeNow()
end

local function layout()
 local camera=workspace.CurrentCamera
 if not camera then return end
 local vp=camera.ViewportSize
 local portrait=vp.X<600
 local cfg=deps.Config.Ui.Scale
 local genericScale=math.min(math.clamp(vp.Y/cfg.ReferenceHeight,cfg.Min,cfg.Max),vp.X/420)
 local scale=if touch then 1 else Theme.CombatScale(vp)
 ui.StatusScale.Scale=scale
 ui.IdentityScale.Scale=math.min(genericScale,1)
 ui.Status.AnchorPoint=Vector2.new(.5,1)
 local below=Theme.Layout.Bottom+Theme.Layout.SlotHeight+Theme.Layout.SlotsGap+Theme.Layout.AuxiliaryHeight+Theme.Layout.AuxiliaryGap
 ui.Status.Position=UDim2.new(.5,0,1,-(if touch then Mobile.statusBottom(vp) else below*scale))
 local titleHeight=if touch then Mobile.TitleHeight else 22
 local top=if touch then Mobile.TitleHeight+Mobile.TitleGap else 26
 local width=if touch then Mobile.UltimateWidth else Theme.Layout.UltimateWidth
 local height=if touch then Mobile.UltimateHeight else Theme.Layout.UltimateHeight
 ui.Status.Size=UDim2.fromOffset(width,top+height)
 ui.StandName.Size=UDim2.new(1,0,0,titleHeight)
 ui.UltBack.Size=UDim2.fromOffset(width,height)
 ui.UltBack.Position=UDim2.fromOffset(0,top)
 ui.CombatTag.Position=UDim2.new(0,if touch then 16 else 24,1,-(if touch then (if vp.X<600 then 128 else 12) else 20))
 ui.CombatTag.Size=UDim2.fromOffset(184,28)
 ui.Identity.AnchorPoint=Vector2.zero
 ui.Identity.Position=UDim2.fromOffset(if touch then 18 else 24,if touch then (if vp.X<340 then 98 else 62) elseif vp.X<780 then 98 else 86)
 ui.Identity.Size=UDim2.fromOffset(if touch then Theme.Vitals.MobileWidth else Theme.Vitals.Width,(if touch then Theme.Vitals.MobileHeight else Theme.Vitals.Height)+26)

end
local function build()
 touch=UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
 local screen=UiKit.screen("Hud",Theme.Layer.Hud)
 buildCombatTag(screen)
 -- Escala separada: proporção do combate e legibilidade dos indicadores.
 ui.Status=UiKit.new("Frame",{Name="Status",Size=UDim2.fromOffset(Theme.Layout.UltimateWidth,26+Theme.Layout.UltimateHeight),BackgroundTransparency=1,Parent=screen})
 ui.StatusScale=UiKit.new("UIScale",{Parent=ui.Status})
 ui.StandName=label(ui.Status,"StandName","",UDim2.new(),UDim2.new(1,0,0,22),Enum.Font.Arimo)
 ui.StandName:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=18
 UiKit.stroke(ui.StandName,1,Theme.Colors.Ink)
 JojoText.attach(ui.StandName,if touch then 14 else 18)
 local back,fill=bar(ui.Status,"Ultimate",UDim2.fromOffset(0,22),UDim2.fromOffset(Theme.Layout.UltimateWidth,Theme.Layout.UltimateHeight),Theme.Colors.Ultimate)
 ui.UltBack=back; ui.Ult=fill
 back.BackgroundColor3=Theme.Colors.PanelLight
 back:FindFirstChildOfClass("UIStroke").Transparency=.2
 UiKit.new("UIGradient",{Color=ColorSequence.new(Color3.fromRGB(153,106,31),Theme.Colors.Ultimate),Parent=fill})
 ui.UltText=label(back,"UltimateText","",UDim2.new(),UDim2.fromScale(1,1),Theme.Fonts.Body)
 ui.UltText.ZIndex=3
 ui.UltText:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=14
 UiKit.stroke(ui.UltText,1,Theme.Colors.Ink)
 local activate=UiKit.new("TextButton",{Name="ActivateUltimate",Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=4,Parent=back})
 activate.Activated:Connect(function() deps.Input.press("Ultimate",true); deps.Input.press("Ultimate",false) end)
 -- Nome livre acima do molde inclinado; sem painel retangular ao redor.
 local style=Theme.Vitals
 local width=if touch then style.MobileWidth else style.Width
 local height=if touch then style.MobileHeight else style.Height
 local slant=if touch then style.MobileSlant else style.Slant
 ui.Identity=UiKit.new("Frame",{Name="Vitals",Size=UDim2.fromOffset(width,height+26),BackgroundTransparency=1,BorderSizePixel=0,Parent=screen})
 ui.IdentityScale=UiKit.new("UIScale",{Parent=ui.Identity})
 ui.PlayerName=label(ui.Identity,"PlayerName",Players.LocalPlayer.DisplayName,UDim2.fromOffset(slant/2+3,0),UDim2.new(1,-slant-6,0,22),Enum.Font.ArimoBold)
 ui.PlayerName.TextXAlignment=Enum.TextXAlignment.Left
 ui.PlayerName.TextTruncate=Enum.TextTruncate.AtEnd
 ui.PlayerName:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=20
 UiKit.stroke(ui.PlayerName,1,Theme.Colors.Ink)
 JojoText.attach(ui.PlayerName,20)
 local health=SlantedBar.new(ui.Identity,{Name="Health",Position=UDim2.fromOffset(0,26),Width=width,Height=height,Slant=slant,Border=3,Color=Theme.Colors.Health,Gloss=true,Decorated=true})
 ui.Health=health.Fill;ui.Trail=health.Trail
 -- A vida é lida pela barra/reflexo; sem número sobre o preenchimento.

 layout()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
end
local function refreshUlt()
 local player=Players.LocalPlayer
 local value=player:GetAttribute(deps.Constants.Attributes.Ultimate)
 local fraction=math.clamp((if typeof(value)=="number" then value else 0)/deps.Config.Combat.Ultimate.Max,0,1)
 tweenFill(ui.Ult,fraction,deps.Config.Ui.Hud.UltTweenTime)
 local character=player.Character
 local view=if character then StandCatalog.viewOf(character) else nil
 local ready=view~=nil and view.Ultimate~=nil
 local key=UiKit.keyText(deps.Settings.keyFor("Ultimate"))
 ui.UltText.Text=if ready then key.."  ·  "..deps.Strings.get("hud.ultimate").."  "..math.floor(fraction*100).."%" else deps.Strings.get("hud.ultimateSoon")
 ui.UltText.Visible=ready and fraction>=1
 local stroke=ui.UltBack:FindFirstChildOfClass("UIStroke")
 if fraction>=1 and ready then
  if not pulse then
   pulse=TweenService:Create(stroke,TweenInfo.new(.55,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Thickness=2.5})
   pulse:Play()
  end
 elseif pulse then pulse:Cancel(); pulse=nil; stroke.Thickness=1 end
end
local function refreshStand(character: Model)
 local standId=StandCatalog.standIdOf(character)
 ui.StandName.Text=if standId then deps.Strings.get("stand."..standId..".name") else deps.Strings.get("hud.noStand")
 ui.StandName.TextColor3=Theme.Colors.Paper
 refreshUlt()
end
-- Transição contínua: verde cheio, amarelo na metade, vermelho perto de zero.
local function healthColor(fraction: number): Color3
 if fraction>=.5 then return Theme.Colors.HealthMid:Lerp(Theme.Colors.Health,(fraction-.5)*2) end
 return Theme.Colors.HealthLow:Lerp(Theme.Colors.HealthMid,fraction*2)
end
local function updateHealth(humanoid: Humanoid, previous: number)
 local fraction=math.clamp(humanoid.Health/math.max(humanoid.MaxHealth,1),0,1)
 ui.Health.BackgroundColor3=healthColor(fraction)
 tweenFill(ui.Health,fraction,deps.Config.Ui.Hud.HealthTweenTime)
 trailToken+=1
 if humanoid.Health>=previous then ui.Trail.Size=UDim2.fromScale(fraction,1); return end
 local token=trailToken
 task.delay(deps.Config.Ui.Hud.DamageTrailDelay,function()
  if token==trailToken then tweenFill(ui.Trail,fraction,deps.Config.Ui.Hud.DamageTrailTime) end
 end)
end
local function watch(character: Model)
 for _,c in connections do c:Disconnect() end
 table.clear(connections)
 local humanoid=character:WaitForChild("Humanoid",10)
 if not humanoid or not humanoid:IsA("Humanoid") or character~=Players.LocalPlayer.Character then return end
 refreshCombatTag()
 local previous=humanoid.Health
 updateHealth(humanoid,previous)
 table.insert(connections,humanoid.HealthChanged:Connect(function() updateHealth(humanoid,previous); previous=humanoid.Health; refreshCombatTag() end))
 table.insert(connections,humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function() updateHealth(humanoid,previous) end))
 local a=deps.Constants.Attributes
 table.insert(connections,character:GetAttributeChangedSignal(a.CombatUntil or "CombatUntil"):Connect(refreshCombatTag))
 for _,name in {a.StandId,a.StandAct,a.StandSummoned} do table.insert(connections,character:GetAttributeChangedSignal(name):Connect(function() refreshStand(character) end)) end
 refreshStand(character)
end
function Hud.Init(injected: Types.Deps) deps=injected end
function Hud.Start()
 local core=deps.Config.Ui.CoreGui
 UiKit.disableCoreGui(core.Disabled,core.RetryInterval,core.MaxAttempts)
 build(); refreshUlt()
 Players.LocalPlayer:GetPropertyChangedSignal("DisplayName"):Connect(function() ui.PlayerName.Text=Players.LocalPlayer.DisplayName end)
 deps.Settings.KeybindsChanged:Connect(refreshUlt)
 Players.LocalPlayer:GetAttributeChangedSignal(deps.Constants.Attributes.Ultimate):Connect(refreshUlt)
 Players.LocalPlayer.CharacterAdded:Connect(watch)
 if Players.LocalPlayer.Character then task.spawn(watch,Players.LocalPlayer.Character) end
end
return Hud
