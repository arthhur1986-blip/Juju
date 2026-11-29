--!strict
-- Ouro antigo em GUI nativa: pátina, veios de metal e pequenos relevos florais.
-- Tudo é estático e local; não exige textura publicada nem atualização por quadro.
local Gilding={}
local function rgb(r: number,g: number,b: number): Color3 return Color3.fromRGB(r,g,b) end
local dark=rgb(91,57,22)
local bronze=rgb(151,105,40)
local gold=rgb(214,171,73)
local light=rgb(255,226,151)
local function frame(parent: Instance,name: string,pos: UDim2,size: UDim2,color: Color3,rotation: number?): Frame
 local f=Instance.new("Frame")
 f.Name=name;f.Position=pos;f.Size=size;f.BackgroundColor3=color
 f.BorderSizePixel=0;f.Active=false;f.Selectable=false
 f.Rotation=rotation or 0;f.Parent=parent
 return f
end
function Gilding.apply(stroke: UIStroke)
 stroke:SetAttribute("AntiqueGold",true)
 stroke.Color=Color3.new(1,1,1)
 stroke.Thickness=math.max(stroke.Thickness,1.6)
 local gradient=Instance.new("UIGradient")
 gradient.Name="Patina"
 gradient.Rotation=55
 gradient.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,bronze),
  ColorSequenceKeypoint.new(.08,light),
  ColorSequenceKeypoint.new(.16,gold),
  ColorSequenceKeypoint.new(.24,dark),
  ColorSequenceKeypoint.new(.30,bronze),
  ColorSequenceKeypoint.new(.40,light),
  ColorSequenceKeypoint.new(.48,gold),
  ColorSequenceKeypoint.new(.56,bronze),
  ColorSequenceKeypoint.new(.64,light),
  ColorSequenceKeypoint.new(.72,dark),
  ColorSequenceKeypoint.new(.78,gold),
  ColorSequenceKeypoint.new(.88,light),
  ColorSequenceKeypoint.new(1,bronze),
 })
 gradient.Parent=stroke
end
function Gilding.relief(gui: GuiObject, reserveKeyCorner: boolean?, shape: string?)
 if gui:FindFirstChild("GoldRelief") then return end
 local kind=shape or "Box"
 local layer=frame(gui,"GoldRelief",UDim2.new(),UDim2.fromScale(1,1),gold)
 layer.BackgroundTransparency=1;layer.ZIndex=2
 layer:SetAttribute("OrnamentStyle","AntiqueFloral")
 -- Filete interno e pátina: a mesma linguagem do contorno inclinado da vida.
 -- Posições relativas acompanham os tamanhos do desktop e do toque sem loop.
 local inset=if kind=="Thin" then 1.5 else 3
 local rim=frame(layer,"InnerRim",UDim2.fromOffset(inset,inset),UDim2.new(1,-2*inset,1,-2*inset),gold)
 rim.BackgroundTransparency=1
 if kind=="Pill" or kind=="Circle" then
  local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=rim
 end
 local stroke=Instance.new("UIStroke");stroke.Thickness=.65;stroke.Transparency=.45;stroke.Parent=rim
 Gilding.apply(stroke);stroke.Thickness=.65
 if kind=="Circle" then
  -- Pontos de luz em torno do ícone; o centro continua totalmente livre.
  for i,p in {Vector2.new(-12,-12),Vector2.new(12,-12),Vector2.new(12,12),Vector2.new(-12,12)} do
   local bead=frame(layer,"Rosette"..i,UDim2.new(.5,p.X,.5,p.Y),UDim2.fromOffset(2,2),if i%2==0 then bronze else light,45)
   bead.AnchorPoint=Vector2.new(.5,.5)
  end
  return
 end
 if kind=="Thin" then
  for i,right in {false,true} do
   local bead=frame(layer,"EndBead"..i,UDim2.new(if right then 1 else 0,if right then -3 else 3,.5,0),UDim2.fromOffset(2,2),light,45)
   bead.AnchorPoint=Vector2.new(.5,.5)
  end
  return
 end
 for i=1,4 do
  if i==1 and reserveKeyCorner then continue end
  local right=i==2 or i==3
  local bottom=i>=3
  local x=if right then -1 else 1
  local y=if bottom then -1 else 1
  local corner=frame(layer,"LeafCorner"..i,UDim2.new(if right then 1 else 0,x*(if kind=="Pill" then 14 else 5),if bottom then 1 else 0,y*5),UDim2.new(),gold)
  corner.BackgroundTransparency=1
  local function piece(name: string,dx: number,dy: number,w: number,h: number,color: Color3,angle: number?): Frame
   local f=frame(corner,name,UDim2.fromOffset(x*dx,y*dy),UDim2.fromOffset(w,h),color,angle)
   f.AnchorPoint=Vector2.new(.5,.5)
   return f
  end
  piece("Ridge",3,0,7,1,light,0)
  piece("Stem",2,3,1.2,6,bronze,-x*y*36)
  local leaf=piece("Leaf",5,2,6,2,gold,x*y*32)
  local round=Instance.new("UICorner");round.CornerRadius=UDim.new(.5,0);round.Parent=leaf
  local bud=piece("Bud",2,5,3,2,light,-x*y*35)
  local roundBud=Instance.new("UICorner");roundBud.CornerRadius=UDim.new(.5,0);roundBud.Parent=bud
 end
 for i,t in {.18,.39,.65,.84} do
  frame(layer,"TopEtch"..i,UDim2.new(t,0,0,1),UDim2.fromOffset(3,1),if i%2==0 then light else bronze)
  frame(layer,"BottomEtch"..i,UDim2.new(1-t,0,1,-2),UDim2.fromOffset(2,1),if i%2==0 then bronze else light)
 end
end

-- Mesma pátina e folhas do HUD, acompanhando os vértices do paralelogramo.
-- O contorno e os ornamentos são estáticos e ficam fora da área dos números.
function Gilding.slantedRelief(gui: GuiObject,slant: number)
 if gui:FindFirstChild("GoldRelief") then return end
 local width,height=gui.Size.X.Offset,gui.Size.Y.Offset
 local layer=frame(gui,"GoldRelief",UDim2.new(),UDim2.fromScale(1,1),gold)
 layer.BackgroundTransparency=1;layer.ZIndex=5
 local scale=if height<40 then .7 else 1
 local metal=ColorSequence.new({
  ColorSequenceKeypoint.new(0,bronze),ColorSequenceKeypoint.new(.12,light),
  ColorSequenceKeypoint.new(.30,gold),ColorSequenceKeypoint.new(.46,dark),
  ColorSequenceKeypoint.new(.60,light),ColorSequenceKeypoint.new(.80,gold),
  ColorSequenceKeypoint.new(1,bronze),
 })
 local function line(name: string,a: Vector2,b: Vector2,thickness: number,color: Color3,patina: boolean?): Frame
  local delta=b-a
  local f=frame(layer,name,UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2),UDim2.fromOffset(delta.Magnitude,thickness),if patina then Color3.new(1,1,1) else color,math.deg(math.atan2(delta.Y,delta.X)))
  f.AnchorPoint=Vector2.new(.5,.5)
  if patina then
   local g=Instance.new("UIGradient");g.Name="Patina";g.Color=metal;g.Parent=f
  end
  return f
 end
 local inset=1.5
 local slope=slant/height
 local topLeft=Vector2.new(slant+inset*(1-slope),inset)
 local topRight=Vector2.new(width-inset*(1+slope),inset)
 local bottomLeft=Vector2.new(inset*(1+slope),height-inset)
 local bottomRight=Vector2.new(width-slant-inset*(1-slope),height-inset)
 line("TopRim",topLeft,topRight,1.6,light,true)
 line("BottomRim",bottomLeft,bottomRight,1.6,gold,true)
 line("LeftRim",topLeft,bottomLeft,1.6,gold,true)
 line("RightRim",topRight,bottomRight,1.6,gold,true)
 -- Folhas em baixo relevo nos cantos reais da moldura inclinada.
 local corners={
  {Point=Vector2.new(slant+5,4),X=1,Y=1},
  {Point=Vector2.new(width-9,4),X=-1,Y=1},
  {Point=Vector2.new(width-slant-5,height-4),X=-1,Y=-1},
  {Point=Vector2.new(9,height-4),X=1,Y=-1},
 }
 for i,corner in corners do
  local p=corner.Point
  local dx,dy=corner.X*scale,corner.Y*scale
  line("CornerRidge"..i,p,p+Vector2.new(dx*10,0),1,light)
  line("CornerStem"..i,p+Vector2.new(dx,dy),p+Vector2.new(dx*6,dy*7),1.4,bronze)
  local leaf=frame(layer,"Leaf"..i,UDim2.fromOffset(p.X+dx*5,p.Y+dy*3),UDim2.fromOffset(7*scale,2.5*scale),gold,corner.X*corner.Y*32)
  leaf.AnchorPoint=Vector2.new(.5,.5)
  local round=Instance.new("UICorner");round.CornerRadius=UDim.new(.5,0);round.Parent=leaf
  local bud=frame(layer,"Bud"..i,UDim2.fromOffset(p.X+dx*2,p.Y+dy*5),UDim2.fromOffset(3*scale,2*scale),light,-corner.X*corner.Y*35)
  bud.AnchorPoint=Vector2.new(.5,.5)
 end
 -- Entalhes e dois pequenos rebites reproduzem o acabamento dos demais painéis.
 for i,t in {.18,.39,.65,.84} do
  local top=topLeft:Lerp(topRight,t)
  local bottom=bottomLeft:Lerp(bottomRight,1-t)
  line("TopEtch"..i,top-Vector2.new(1.5,0),top+Vector2.new(1.5,0),1,if i%2==0 then light else bronze)
  line("BottomEtch"..i,bottom-Vector2.new(1,0),bottom+Vector2.new(1,0),1,if i%2==0 then bronze else light)
 end
 for i,p in {topLeft:Lerp(bottomLeft,.5),topRight:Lerp(bottomRight,.5)} do
  local bead=frame(layer,"SideBead"..i,UDim2.fromOffset(p.X,p.Y),UDim2.fromOffset(3*scale,3*scale),light,45)
  bead.AnchorPoint=Vector2.new(.5,.5)
 end
end

return table.freeze(Gilding)
