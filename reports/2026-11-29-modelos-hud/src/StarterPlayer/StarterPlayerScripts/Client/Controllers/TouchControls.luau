--!strict
-- Faixa compacta de combate e ações laterais. Usa as mesmas entradas do PC.
local UIS=game:GetService("UserInputService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types=require(Shared.Types)
local Ui=script.Parent.Parent.Ui
local Theme=require(Ui.Theme)
local UiKit=require(Ui.UiKit)
local SlotWidget=require(Ui.SlotWidget)
local Mobile=require(Ui.MobileLayout)
local TouchControls={Name="TouchControls",Dependencies={"Input","HudSlots"}}
local deps: Types.Deps={}
local SLOT_OF: {[string]:any}={Ability1=1,Ability2=2,Ability3=3,Ability4=4,Passive="Passive",Dash="Dash",ToggleStand="ToggleStand"}
local function hook(widget: SlotWidget.Widget,action: string)
 widget.Root.Name=action
 widget.Root.InputBegan:Connect(function(input: InputObject)
  if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
  deps.Input.press(action,true)
  local connection: RBXScriptConnection
  connection=input:GetPropertyChangedSignal("UserInputState"):Connect(function()
   if input.UserInputState==Enum.UserInputState.End or input.UserInputState==Enum.UserInputState.Cancel then
    connection:Disconnect();deps.Input.press(action,false)
   end
  end)
 end)
end
function TouchControls.Init(injected: Types.Deps) deps=injected end
function TouchControls.Start()
 if not UIS.TouchEnabled or UIS.KeyboardEnabled then return end
 local gui=UiKit.screen("TouchControls",Theme.Layer.Touch)
 local widgets: {[string]:SlotWidget.Widget}={}
 local short={M1="Soco",Block="Defesa",ToggleStand="Stand"}
 local actions={"M1","Block","Dash","Sprint","ToggleStand","Ability1","Ability2","Ability3","Ability4","Passive","Pose","Scoreboard"}
 for _,action in actions do
  local minimal=action=="Dash" or action=="Passive"
  local side=action=="M1" or action=="Block" or action=="ToggleStand"
  local w=SlotWidget.new(gui,{Size=UDim2.fromOffset(Mobile.Slot,Mobile.Slot),Square=not side,Round=side,Small=true,PlainBorder=action:match("^Ability")~=nil,ShortLabel=short[action],Button=true,Palette=Theme.ActionColors[action],Minimal=minimal,VisualHeight=if minimal then Mobile.AuxiliaryVisualHeight else nil})
  widgets[action]=w;hook(w,action)
  if SLOT_OF[action] then deps.HudSlots.attach(SLOT_OF[action],w) else w:setName(deps.Strings.get("action."..action)) end
 end
 -- Pose, corrida e placar continuam acessíveis sem ocupar a arena o tempo todo.
 local popup=UiKit.new("Frame",{Name="ExtraActions",Size=UDim2.fromOffset(90,118),AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-58,1,-128),BackgroundColor3=Theme.Colors.Panel,BackgroundTransparency=.12,Visible=false,Active=true,Parent=gui})
 UiKit.corner(popup,6);UiKit.stroke(popup,1,Theme.Colors.Accent)
 for i,action in {"Scoreboard","Pose","Sprint"} do
  local root=widgets[action].Root;root.Parent=popup
  root.AnchorPoint=Vector2.new(.5,.5);root.Position=UDim2.new(.5,0,0,20+(i-1)*39)
  root.Size=UDim2.fromOffset(82,34)
 end
 local more=UiKit.button(gui,"...",function() popup.Visible=not popup.Visible end,{Name="More",Size=UDim2.fromOffset(32,32),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-32,1,-214)})
 more:SetAttribute("AccessibleName","Outras ações")
 local round=more:FindFirstChildOfClass("UICorner");if round then round.CornerRadius=UDim.new(1,0) end
 UiKit.goldRelief(more,false,"Circle")
 local function layout()
  local camera=workspace.CurrentCamera;if not camera then return end
  local vp=camera.ViewportSize
  local lift=Mobile.sideLift(vp)
  more.Position=UDim2.new(1,-32,1,-214-lift)
  popup.Position=UDim2.new(1,-58,1,-128-lift)
  for i=1,4 do
   local root=widgets["Ability"..i].Root
   root.AnchorPoint=Vector2.new(.5,1)
   root.Position=UDim2.new(.5,(i-2.5)*(Mobile.Slot+Mobile.Gap),1,-Mobile.bottom(vp))
   root.Size=UDim2.fromOffset(Mobile.Slot,Mobile.Slot)
  end
  for i,action in {"Dash","Passive"} do
   local root=widgets[action].Root
   root.AnchorPoint=Vector2.new(.5,.5)
   root.Size=UDim2.fromOffset(92,Mobile.AuxiliaryHeight)
   root.Position=UDim2.new(.5,if i==1 then -48 else 48,1,-Mobile.auxiliaryBottom(vp))
  end
  local sides={M1=Vector2.new(-32,-122),Block=Vector2.new(-80,-166),ToggleStand=Vector2.new(-32,-166)}
  for action,pos in sides do
   local root=widgets[action].Root
   root.AnchorPoint=Vector2.new(.5,.5);root.Position=UDim2.new(1,pos.X,1,pos.Y-lift)
   root.Size=UDim2.fromOffset(Mobile.ActionSize,Mobile.ActionSize)
  end
  popup.Visible=false
 end
 layout()
 if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
end
return TouchControls
