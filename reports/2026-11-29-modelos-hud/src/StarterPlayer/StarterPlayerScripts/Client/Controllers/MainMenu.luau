--!strict
-- Navegação fixa e painéis do jogador. Compartilha Menus com a seleção e as configurações.
local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Mobile=require(script.Parent.Parent.Ui.MobileLayout)
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types=require(Shared.Types)
local Theme=require(script.Parent.Parent.Ui.Theme)
local UiKit=require(script.Parent.Parent.Ui.UiKit)
local MainMenu={Name="MainMenu",Dependencies={"Menus","Profile","Settings","EmoteShop"}}
local deps: Types.Deps={}
local info: ScreenGui
local coin: TextLabel
local serverLabel: TextLabel
local infoLabels: any={}
local joined=os.clock()
local function text(key: string): string return deps.Strings.get(key) end
local function label(parent: Instance,name: string,value: string,pos: UDim2,size: UDim2,font: Enum.Font?,color: Color3?): TextLabel
 return UiKit.label(parent,value,{Name=name,Position=pos,Size=size,Font=font or Theme.Fonts.Body,TextColor3=color or Theme.Colors.Paper})
end
local function navigate(name: string)
 if deps.Menus.current()==name then deps.Menus.close() else deps.Menus.open(name) end
end
local function button(parent: Instance,name: string,key: string,callback: () -> (),pos: UDim2,size: UDim2): TextButton
 return UiKit.button(parent,text(key),callback,{Name=name,Position=pos,Size=size})
end
local function refresh()
 local p=deps.Profile.get()
 if coin then coin.Text=if UIS.TouchEnabled and not UIS.KeyboardEnabled then "$" elseif p then "$"..tostring(p.Coins) else text("ui.loading") end
 if serverLabel then
  local compact=UIS.TouchEnabled and not UIS.KeyboardEnabled
  serverLabel.Text=(if compact then "" else text("nav.server").."  ")..#Players:GetPlayers().." / "..Players.MaxPlayers
 end
end
local function buildInfo()
 info=UiKit.screen("PlayerInfo",Theme.Layer.Menu); info.Enabled=false
 local p=UiKit.panel(info,UDim2.fromScale(.90,.80),Vector2.new(850,590))
 label(p,"Title",text("info.title"),UDim2.fromScale(.045,.025),UDim2.fromScale(.72,.09),Theme.Fonts.Title,Theme.Colors.Accent)
 button(p,"Close","nav.close",function() deps.Menus.close() end,UDim2.fromScale(.86,.025),UDim2.fromScale(.09,.08))
 local content=UiKit.new("ScrollingFrame",{Name="Content",BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromScale(.045,.15),Size=UDim2.fromScale(.91,.79),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=4,ScrollBarImageColor3=Theme.Colors.Accent,Parent=p})
 UiKit.list(content,Enum.FillDirection.Vertical,10)
 local function card(key: string,height: number)
  local f=UiKit.new("Frame",{Name=key,BackgroundColor3=Theme.Colors.PanelLight,Size=UDim2.new(1,-10,0,height),Parent=content})
  UiKit.corner(f); UiKit.stroke(f,1,Theme.Colors.Accent)
  label(f,"Heading",text("info."..key),UDim2.new(0,14,0,5),UDim2.new(1,-28,0,22),Theme.Fonts.Hand,Theme.Colors.Accent)
  local l=label(f,"Value","",UDim2.new(0,14,0,30),UDim2.new(1,-28,1,-36),Theme.Fonts.Body)
  l.TextXAlignment=Enum.TextXAlignment.Left; l.TextWrapped=true
  infoLabels[key]=l
 end
 card("player",65); card("stand",65); card("health",65); card("session",65); card("controls",115); card("guide",105); card("credits",86)
end
local function refreshInfo()
 if not info or not info.Enabled then return end
 local player=Players.LocalPlayer
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local id=character and character:GetAttribute(deps.Constants.Attributes.StandId)
 infoLabels.player.Text=player.DisplayName.."  ·  @"..player.Name
 infoLabels.stand.Text=if typeof(id)=="string" then text("stand."..id..".name") else text("hud.noStand")
 infoLabels.health.Text=if humanoid then math.ceil(math.max(humanoid.Health,0)).." / "..math.floor(humanoid.MaxHealth) else "—"
 local elapsed=math.floor(os.clock()-joined)
 infoLabels.session.Text=string.format("%02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,elapsed%60)
 local function k(action: string): string return UiKit.keyText(deps.Settings.keyFor(action)) end
 infoLabels.controls.Text=k("M1").." · "..text("action.M1").."     "..k("Block").." · "..text("action.Block").."\n"..k("Dash").." · "..text("hud.dash").."     "..k("ToggleStand").." · "..text("hud.summon").."\n"..k("Ability1").." / "..k("Ability2").." / "..k("Ability3").." / "..k("Ability4").." · "..text("info.skills").."     "..k("Ultimate").." · "..text("hud.ultimate").."\n"..k("Passive").." · "..text("action.Passive")
 infoLabels.guide.Text=text("info.guideBody")
 infoLabels.credits.Text=text("info.creditsBody")
end
local function buildTopbar()
 local touch=UIS.TouchEnabled and not UIS.KeyboardEnabled
 local screen=UiKit.screen("MenuButton",Theme.Layer.Menu+5)
 local left=UiKit.new("Frame",{Name="Navigation",BackgroundTransparency=1,Size=UDim2.fromOffset(308,44),Parent=screen})
 local entries={
  {"Stands","menu.stands","Stands",0,"",108},
  {"Settings","nav.settings","Settings",212,"rbxasset://textures/ui/Settings/MenuBarIcons/GameSettingsTab@2x.png",44},
  {"Info","nav.info","Info",264,"",44},
 }
 for index,e in entries do
  local bx=if touch then (if index==1 then 0 else index*(Mobile.NavSize+Mobile.NavGap)) else e[4]
  local width=if touch then Mobile.NavSize else e[6]
  local height=if touch then Mobile.NavSize else 44
  local b=button(left,e[1],e[2],function() navigate(e[3]) end,UDim2.fromOffset(bx,0),UDim2.fromOffset(width,height))
  local padding=b:FindFirstChildOfClass("UIPadding");if padding then padding:Destroy() end
  UiKit.goldRelief(b,false,if e[1]=="Stands" and not touch then "Pill" else "Circle")
  b.Text="";b.AutoButtonColor=false;b.BackgroundTransparency=.06;b.SelectionOrder=index
  b:SetAttribute("AccessibleName",text(e[2]))
  local corner=b:FindFirstChildOfClass("UICorner");if corner then corner.CornerRadius=UDim.new(1,0) end
  b:FindFirstChildOfClass("UIStroke").Transparency=.18
  if e[1]=="Stands" then
   -- Uma única silhueta, com cabeça e tronco; o antigo ícone mostrava duas pessoas.
   local symbol=UiKit.new("Frame",{Name="Symbol",AnchorPoint=Vector2.new(.5,.5),Position=if touch then UDim2.fromScale(.5,.5) else UDim2.new(0,23,.5,0),Size=UDim2.fromOffset(20,24),BackgroundTransparency=1,Parent=b})
   local head=UiKit.new("Frame",{Name="Head",Position=UDim2.fromOffset(6,2),Size=UDim2.fromOffset(8,8),BackgroundColor3=Theme.Colors.Paper,BorderSizePixel=0,Parent=symbol})
   UiKit.corner(head,999)
   local body=UiKit.new("Frame",{Name="Body",Position=UDim2.fromOffset(3,11),Size=UDim2.fromOffset(14,11),BackgroundColor3=Theme.Colors.Paper,BorderSizePixel=0,Parent=symbol})
   UiKit.corner(body,5)
  elseif e[5]~="" then
   UiKit.new("ImageLabel",{Name="Symbol",AnchorPoint=Vector2.new(.5,.5),Position=if e[1]=="Stands" then UDim2.fromOffset(23,22) else UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,Image=e[5],ImageColor3=Theme.Colors.Paper,ScaleType=Enum.ScaleType.Fit,Active=false,Parent=b})
  else
   local symbol=label(b,"Symbol","i",UDim2.new(),UDim2.fromScale(1,1),Enum.Font.ArimoBold)
   symbol:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=25
  end
  if e[1]=="Stands" and not touch then
   local caption=label(b,"Caption",text(e[2]),UDim2.fromOffset(40,0),UDim2.new(1,-50,1,0),Theme.Fonts.Body)
   caption.TextXAlignment=Enum.TextXAlignment.Left
   caption:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=20
  end
  local tip=label(left,e[1].."Tooltip",text(e[2]),UDim2.fromOffset(bx+width/2,height+8),UDim2.fromOffset(112,26),Theme.Fonts.Body)
  tip.AnchorPoint=Vector2.new(.5,0);tip.BackgroundColor3=Theme.Colors.Ink;tip.BackgroundTransparency=.1;tip.BorderSizePixel=0;tip.Visible=false;tip.ZIndex=4
  tip:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=13
  UiKit.corner(tip,4)
  b.MouseEnter:Connect(function() tip.Visible=not touch;b.BackgroundColor3=Theme.Colors.PanelLight end)
  b.MouseLeave:Connect(function() tip.Visible=false;b.BackgroundColor3=if deps.Menus.current()==e[3] then Theme.Colors.PanelLight else Theme.Colors.Panel end)
  b.Activated:Connect(function() tip.Visible=false end)
 end
 local currency=UiKit.new("TextButton",{Name="Currency",Text="",AutoButtonColor=false,Position=UDim2.fromOffset(116,0),Size=UDim2.fromOffset(88,44),BackgroundColor3=Theme.Colors.Panel,BackgroundTransparency=.06,Parent=left})
 UiKit.corner(currency,999);UiKit.stroke(currency,.6,Theme.Colors.Accent).Transparency=.22
 UiKit.goldRelief(currency,false,if touch then "Circle" else "Pill")
 coin=label(currency,"Coins","",UDim2.fromOffset(4,4),UDim2.new(1,-8,1,-8),Theme.Fonts.Body,Theme.Colors.Accent)
 coin:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=20
 currency.Visible=true
 currency:SetAttribute("AccessibleName",text("emotes.open"))
 currency.Activated:Connect(function()navigate("Emotes")end)
 currency.MouseEnter:Connect(function()currency.BackgroundColor3=Theme.Colors.PanelLight end)
 currency.MouseLeave:Connect(function()currency.BackgroundColor3=if deps.Menus.current()=="Emotes" then Theme.Colors.PanelLight else Theme.Colors.Panel end)
 local right=UiKit.new("Frame",{Name="ServerInfo",BackgroundColor3=Theme.Colors.Panel,BackgroundTransparency=.06,AnchorPoint=Vector2.new(1,0),Size=UDim2.fromOffset(160,44),Parent=screen})
 UiKit.corner(right,999);UiKit.stroke(right,.6,Theme.Colors.Accent).Transparency=.22
 UiKit.goldRelief(right,false,"Pill")
 serverLabel=label(right,"Players","",UDim2.fromOffset(8,4),UDim2.new(1,-16,1,-8),Theme.Fonts.Body,Theme.Colors.Paper)
 serverLabel:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=if touch then 16 else 18
 local function layout()
  local c=workspace.CurrentCamera;if not c then return end
  local narrow=c.ViewportSize.X<780
  local inset=GuiService.TopbarInset
  local top=math.max(12,math.floor(inset.Max.Y-44+.5))
  local leftEdge=math.max(216,inset.Min.X+8)
  local scale=left:FindFirstChildOfClass("UIScale")
  if not scale then scale=Instance.new("UIScale");scale.Parent=left end
  if touch then
   local x=math.max(216,inset.Min.X+6)
   local navSize=math.clamp(math.floor((c.ViewportSize.X-x-10-3*Mobile.NavGap)/4),28,Mobile.NavSize)
   local stride=navSize+Mobile.NavGap
   local width=4*navSize+3*Mobile.NavGap
   left.Size=UDim2.fromOffset(width,navSize)
   for index,e in entries do
    local b=left:FindFirstChild(e[1]);if b then b.Position=UDim2.fromOffset(if index==1 then 0 else index*stride,0);b.Size=UDim2.fromOffset(navSize,navSize)end
   end
   currency.Position=UDim2.fromOffset(stride,0);currency.Size=UDim2.fromOffset(navSize,navSize)
   scale.Scale=1
   local wrap=x+width>c.ViewportSize.X-10
   left.Position=UDim2.fromOffset(if wrap then 12 else x,if wrap then 56 else top+5)
   right.Visible=c.ViewportSize.X>=600
   right.Size=UDim2.fromOffset(70,28)
   right.Position=UDim2.new(1,-12,0,top+8)
  else
   scale.Scale=if narrow then math.min(.92,(c.ViewportSize.X-24)/308) else 1
   left.Position=if narrow then UDim2.fromOffset(12,56) else UDim2.fromOffset(leftEdge,top)
   right.Size=UDim2.fromOffset(if narrow then 128 else 160,if narrow then 36 else 44)
   right.Position=UDim2.new(1,-16,0,if narrow then 10 else top)
  end
 end
 layout();if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
 GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
 deps.Menus.Changed:Connect(function(name: string?)
  currency.BackgroundColor3=if name=="Emotes" then Theme.Colors.PanelLight else Theme.Colors.Panel
  for _,e in entries do local b=left:FindFirstChild(e[1]);if b and b:IsA("TextButton") then b.BackgroundColor3=if name==e[3] then Theme.Colors.PanelLight else Theme.Colors.Panel end end
 end)
end

function MainMenu.Init(injected: Types.Deps) deps=injected end
function MainMenu.Start()
 buildInfo(); buildTopbar()
 deps.Menus.register("Info",{open=function() info.Enabled=true; refreshInfo() end,close=function() info.Enabled=false end})
 deps.Profile.Loaded:Connect(refresh); Players.PlayerAdded:Connect(refresh); Players.PlayerRemoving:Connect(function() task.defer(refresh) end)
 -- Atualiza informações só enquanto o painel está aberto.
 local elapsed=0
 RunService.Heartbeat:Connect(function(dt: number)
  if not info.Enabled then return end
  elapsed+=dt; if elapsed>=.5 then elapsed=0; refreshInfo() end
 end)
 refresh() -- Entrada direta na arena; nenhuma tela inicial é aberta.
end
return MainMenu
