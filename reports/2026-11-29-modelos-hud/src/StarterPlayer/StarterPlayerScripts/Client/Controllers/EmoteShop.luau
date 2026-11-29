--!strict
-- Inventario e loja preparados para os emotes futuros. Sem compras, sorteios ou cobrancas.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Types=require(Shared.Types)
local Ui=script.Parent.Parent.Ui
local UiKit=require(Ui.UiKit)
local Theme=require(Ui.Theme)
local JojoText=require(Ui.JojoText)
local EmoteShop={Name="EmoteShop",Dependencies={"Menus","Profile"}}
local deps:Types.Deps={}
local gui:ScreenGui?=nil
local balance:TextLabel?=nil
local function text(key:string,vars:any?):string return deps.Strings.get(key,vars)end
local function refresh()
 if balance then local p=deps.Profile.get();balance.Text=if p then text("emotes.balance",{coins=p.Coins}) else text("ui.loading")end
end
local function caption(parent:Instance,name:string,value:string,pos:UDim2,size:UDim2,max:number,color:Color3?):TextLabel
 local l=UiKit.label(parent,value,{Name=name,Position=pos,Size=size,Font=Theme.Fonts.Body,TextColor3=color or Theme.Colors.Paper})
 l:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=max
 return l
end
local function surface(parent:Instance,name:string):Frame
 local f=UiKit.new("Frame",{Name=name,BackgroundColor3=Theme.Colors.PanelLight,BackgroundTransparency=.38,Parent=parent})
 UiKit.corner(f,10);UiKit.stroke(f,1,Theme.Colors.Accent).Transparency=.3
 return f
end
local function build()
 local screen=UiKit.screen("EmoteShop",Theme.Layer.Menu);screen.Enabled=false;gui=screen
 local panel=UiKit.panel(screen,UDim2.fromScale(.94,.88),Vector2.new(1120,680))
 local title=caption(panel,"Title",text("emotes.title"),UDim2.fromOffset(20,10),UDim2.new(1,-150,0,38),32)
 title.TextXAlignment=Enum.TextXAlignment.Left
 JojoText.attach(title,28)
 UiKit.button(panel,text("menu.back"),function()deps.Menus.close()end,{Name="Close",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,14),Size=UDim2.fromOffset(88,36)})
 balance=caption(panel,"Balance","",UDim2.fromOffset(20,49),UDim2.new(1,-40,0,24),18,Theme.Colors.Accent)
 local inventory=surface(panel,"Inventory")
 local store=surface(panel,"Store")
 caption(inventory,"Heading",text("emotes.inventory"),UDim2.fromOffset(14,8),UDim2.new(1,-28,0,32),28,Theme.Colors.Accent)
 caption(store,"Heading",text("emotes.store"),UDim2.fromOffset(14,8),UDim2.new(1,-28,0,32),28,Theme.Colors.Accent)
 local grid=UiKit.new("ScrollingFrame",{Name="InventoryGrid",Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=Theme.Colors.Accent,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),Parent=inventory})
 local layout=UiKit.new("UIGridLayout",{CellSize=UDim2.fromOffset(180,180),CellPadding=UDim2.fromOffset(16,16),HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=grid})
 UiKit.padding(grid,4)
 for i=1,4 do
  local slot=surface(grid,"Slot"..i);slot.LayoutOrder=i
  caption(slot,"Placeholder",text("emotes.undefined"),UDim2.fromScale(0,.19),UDim2.fromScale(1,.44),40,Theme.Colors.Muted)
  caption(slot,"Status",text("emotes.empty"),UDim2.fromScale(.04,.75),UDim2.fromScale(.92,.15),16,Theme.Colors.Muted)
 end
 balance.TextXAlignment=Enum.TextXAlignment.Left
 local listings=UiKit.new("ScrollingFrame",{Name="Listings",Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-132),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=Theme.Colors.Accent,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),Parent=store})
 UiKit.list(listings,Enum.FillDirection.Vertical,12);UiKit.padding(listings,4)
 local rows={}
 for i=1,3 do
  local row=surface(listings,"Offer"..i);row.Size=UDim2.new(1,-8,0,92);row.LayoutOrder=i
  table.insert(rows,row)
  local icon=surface(row,"Icon");icon.Position=UDim2.fromOffset(10,10);icon.Size=UDim2.fromOffset(70,70)
  caption(icon,"Placeholder",text("emotes.undefined"),UDim2.new(),UDim2.fromScale(1,1),24,Theme.Colors.Muted)
  caption(row,"Name",text("emotes.offer",{index=i}),UDim2.fromOffset(92,15),UDim2.new(1,-102,0,28),22)
  caption(row,"Status",text("emotes.soon"),UDim2.fromOffset(92,49),UDim2.new(1,-102,0,24),16,Theme.Colors.Muted)
 end
 local roll=UiKit.button(store,text("emotes.roll"),function()end,{Name="Roll",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-32),Size=UDim2.new(1,-24,0,38),Active=false,Interactable=false,Selectable=false,AutoButtonColor=false,TextColor3=Theme.Colors.Muted})
 roll:SetAttribute("AccessibleName",text("emotes.unavailable"))
 caption(store,"Availability",text("emotes.soon"),UDim2.new(0,12,1,-25),UDim2.new(1,-24,0,20),15,Theme.Colors.Muted)
 local function resize()
  local w,h=panel.AbsoluteSize.X,panel.AbsoluteSize.Y
  local narrow=w<540
  local margin=12;local body=math.max(90,h-94)
  if narrow then
   local invHeight=math.floor((body-10)*.52)
   inventory.Position=UDim2.fromOffset(margin,82);inventory.Size=UDim2.new(1,-24,0,invHeight)
   store.Position=UDim2.fromOffset(margin,92+invHeight);store.Size=UDim2.new(1,-24,0,body-invHeight-10)
  else
   inventory.Position=UDim2.fromOffset(margin,82);inventory.Size=UDim2.new(.64,-18,0,body)
   store.Position=UDim2.new(.64,6,0,82);store.Size=UDim2.new(.36,-18,0,body)
  end
  local iw=inventory.AbsoluteSize.X
  local size=math.clamp(math.floor((iw-56)/2),68,216)
  layout.CellSize=UDim2.fromOffset(size,size)
  layout.CellPadding=UDim2.fromOffset(16,16)
  local compact=store.AbsoluteSize.Y<260
  listings.Position=UDim2.fromOffset(12,44)
  listings.Size=UDim2.new(1,-24,1,-(if compact then 104 else 132))
  roll.Size=UDim2.new(1,-24,0,if compact then 30 else 38)
  roll.Position=UDim2.new(.5,0,1,-(if compact then 24 else 32))
  store.Availability.Position=UDim2.new(0,12,1,-(if compact then 21 else 25))
  store.Availability.Size=UDim2.new(1,-24,0,if compact then 16 else 20)
  for _,row in rows do
   row.Size=UDim2.new(1,-8,0,if compact then 52 else 92)
   row.Icon.Size=UDim2.fromOffset(if compact then 36 else 70,if compact then 36 else 70)
   row.Icon.Position=UDim2.fromOffset(if compact then 8 else 10,if compact then 8 else 10)
   row:FindFirstChild("Name").Position=UDim2.fromOffset(if compact then 54 else 92,if compact then 3 else 15)
   row:FindFirstChild("Name").Size=UDim2.new(1,-(if compact then 64 else 102),0,if compact then 23 else 28)
   row.Status.Position=UDim2.fromOffset(if compact then 54 else 92,if compact then 28 else 49)
   row.Status.Size=UDim2.new(1,-(if compact then 64 else 102),0,if compact then 19 else 24)
  end
  refresh()
 end
 panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 inventory:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  layout.CellSize=UDim2.fromOffset(math.clamp(math.floor((inventory.AbsoluteSize.X-56)/2),68,216),math.clamp(math.floor((inventory.AbsoluteSize.X-56)/2),68,216))
 end)
 task.defer(resize)
end
function EmoteShop.Init(injected:Types.Deps)deps=injected end
function EmoteShop.Start()
 deps.Menus.register("Emotes",{open=function()if not gui then build()end;refresh();(gui::ScreenGui).Enabled=true end,close=function()if gui then gui.Enabled=false end end})
 deps.Profile.Loaded:Connect(refresh)
end
return EmoteShop
