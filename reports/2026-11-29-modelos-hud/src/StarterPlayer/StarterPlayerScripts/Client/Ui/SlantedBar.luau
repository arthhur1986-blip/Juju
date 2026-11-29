--!strict
-- Paralelogramo nativo, sem textura externa ou upload.
-- Faixas horizontais mantêm as duas bordas inclinadas e o reflexo vertical.
-- Atualiza só quando a cor ou a fração muda; não usa loop de renderização.
local Gilding = require(script.Parent.Gilding)
local SlantedBar = {}

export type Options = {
 Name: string, Position: UDim2, Width: number, Height: number,
 Slant: number, Border: number?, Color: Color3, Gloss: boolean?, Decorated: boolean?,
}
export type Widget = { Root: Frame, Fill: Frame, Trail: Frame }

type Stop = { At: number, Color: Color3 }
local WHITE = Color3.new(1,1,1)
local BLACK = Color3.new(0,0,0)
local function frame(parent: Instance, name: string, pos: UDim2, size: UDim2, color: Color3, z: number): Frame
 local f=Instance.new("Frame")
 f.Name=name;f.Position=pos;f.Size=size;f.BorderSizePixel=0
 f.BackgroundColor3=color;f.ZIndex=z;f.Parent=parent
 return f
end
local function reflection(color: Color3, t: number): Color3
 -- Reflexo claro superior/inferior e faixa escura central, como o molde verde.
 local stops: {Stop}={
  {At=0,Color=color:Lerp(WHITE,.78)}, {At=.12,Color=color:Lerp(WHITE,.10)},
  {At=.46,Color=color:Lerp(BLACK,.48)}, {At=.64,Color=color:Lerp(BLACK,.58)},
  {At=.88,Color=color:Lerp(WHITE,.22)}, {At=1,Color=color:Lerp(BLACK,.12)},
 }
 for i=2,#stops do
  local left,right=stops[i-1],stops[i]
  if t<=right.At then
   return left.Color:Lerp(right.Color,(t-left.At)/(right.At-left.At))
  end
 end
 return color
end
local function polygon(parent: Instance, name: string, width: number, height: number, slant: number, color: Color3, gloss: boolean, z: number): (Frame,{Frame})
 local art=frame(parent,name,UDim2.new(),UDim2.fromOffset(width,height),color,z)
 art.BackgroundTransparency=1
 local rows: {Frame}={}
 local steps=math.max(2,math.ceil(height))
 for i=0,steps-1 do
  local y=(i+.5)/steps
  local row=frame(art,"Row"..tostring(i+1),UDim2.new(0,slant*(1-y),i/steps,0),UDim2.new(1,-slant,1/steps,.03),if gloss then reflection(color,y) else color,z)
  rows[#rows+1]=row
 end
 return art,rows
end
function SlantedBar.new(parent: Instance, options: Options): Widget
 local border=options.Border or 3
 local root=frame(parent,options.Name,options.Position,UDim2.fromOffset(options.Width,options.Height),BLACK,1)
 root.BackgroundTransparency=1
 root:SetAttribute("Shape","Parallelogram")
 root:SetAttribute("Slant",options.Slant)
 polygon(root,"Outline",options.Width,options.Height,options.Slant,BLACK,false,1)
 -- Recorte paralelo: o conteúdo fica à mesma distância das quatro bordas.
 local insetX=border*(1+options.Slant/options.Height)
 local width=options.Width-2*insetX
 local height=options.Height-2*border
 local slant=options.Slant*height/options.Height
 local content=frame(root,"Content",UDim2.fromOffset(insetX,border),UDim2.fromOffset(width,height),BLACK,2)
 content.BackgroundTransparency=1
 polygon(content,"Empty",width,height,slant,Color3.fromRGB(22,27,23),false,2)
 local function fill(name: string,color: Color3,gloss: boolean,z: number): Frame
  local clip=frame(content,name,UDim2.new(),UDim2.fromScale(1,1),color,z)
  clip.BackgroundTransparency=1;clip.ClipsDescendants=true
  local _,rows=polygon(clip,"Reflection",width,height,slant,color,gloss,z)
  clip:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
   for i,row in rows do
    row.BackgroundColor3=if gloss then reflection(clip.BackgroundColor3,(i-.5)/#rows) else clip.BackgroundColor3
   end
  end)
  clip:GetPropertyChangedSignal("Size"):Connect(function()
   clip.Visible=clip.Size.X.Scale>0 or clip.Size.X.Offset>0
  end)
  return clip
 end
 local trail=fill("DamageTrail",Color3.fromRGB(234,234,207),false,3)
 local health=fill("Fill",options.Color,options.Gloss~=false,4)
 if options.Decorated then Gilding.slantedRelief(root,options.Slant) end
 return {Root=root,Fill=health,Trail=trail}
end
return SlantedBar
