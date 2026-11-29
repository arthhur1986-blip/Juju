--!strict
-- Atlas TextStudio/Eagen9 ja aprovado: desenho e medicao usam as mesmas metricas.
local ContentProvider=game:GetService('ContentProvider')
local Atlas=require(script.Parent.JojoAtlas)
local Layout=require(script.Parent.JojoLayout)
local JojoText={measure=Layout.measure}
local WHITE=Color3.new(1,1,1)
local function effectiveScale(label:TextLabel):number
 local scale=1;local p:Instance?=label
 while p and not p:IsA('PlayerGui') do
  local scaler=p:FindFirstChildOfClass('UIScale');if scaler then scale*=scaler.Scale end
  p=p.Parent
 end
 return math.max(scale,.01)
end
function JojoText.attach(label:TextLabel,maxHeight:number,tint:Color3?,options:any?)
 local opt=options or {};local opacity=opt.Alpha
 label:SetAttribute('JojoStyle',true);label.Font=Enum.Font.Bangers;label.TextColor3=WHITE
 local oldStroke=label:FindFirstChildOfClass('UIStroke')
 local fallback=Instance.new('UIGradient');fallback.Name='JojoFallback';fallback.Rotation=90
 fallback.Color=if tint then ColorSequence.new(tint:Lerp(Color3.new(0,0,0),.24),tint) else ColorSequence.new(Color3.fromRGB(239,42,143),Color3.fromRGB(255,238,247));fallback.Parent=label
 local layer=Instance.new('Frame');layer.Name='JojoGlyphs';layer.Size=UDim2.fromScale(1,1)
 layer.BackgroundTransparency=1;layer.BorderSizePixel=0;layer.ZIndex=label.ZIndex;layer.Parent=label
 local refreshPresentation:()->()=function()end
 local revision=0
 local function render()
  if not label.Parent then return end
  revision+=1;local thisRevision=revision
  for _,child in layer:GetChildren() do child:Destroy() end
  local tokens,total,usable=Layout.tokens(label.Text,opt)
  local firstImage:ImageLabel?=nil
  local function present()
   if not label.Parent or thisRevision~=revision then return end
   -- IsLoaded pode continuar falso enquanto a camada esta oculta.
   local fetched=ContentProvider:GetAssetFetchStatus(Atlas.Image)==Enum.AssetFetchStatus.Success
   local use=usable and firstImage~=nil and firstImage.Parent~=nil and (firstImage.IsLoaded or fetched)
   local alpha=if opacity then math.clamp(opacity.Value,0,1) else 0
   label.TextTransparency=if use then 1 else alpha
   layer.Visible=use -- somente uma representacao: atlas carregado ou texto de apoio.
   fallback.Enabled=not use;if oldStroke then oldStroke.Enabled=not use end
   label:SetAttribute('JojoAtlasActive',use)
   for _,im in layer:GetChildren() do
    if im:IsA('ImageLabel') then
     local base=if im.Name:sub(1,6)=='Shadow' then .18 else 0
     im.ImageTransparency=base+(1-base)*alpha
    end
   end
  end
  refreshPresentation=present;layer.Visible=usable;present()
  if not usable then return end
  local factor=effectiveScale(label)
  local width,height=label.AbsoluteSize.X/factor,label.AbsoluteSize.Y/factor
  if width<=0 or height<=0 then return end
  local size=math.min(maxHeight,height*.94)/Atlas.NominalHeight
  size=math.min(size,width/total)
  local textWidth=total*size
  label:SetAttribute('JojoMeasuredWidth',textWidth)
  local left=if label.TextXAlignment==Enum.TextXAlignment.Left then 0 elseif label.TextXAlignment==Enum.TextXAlignment.Right then width-textWidth else (width-textWidth)/2
  for i,token in ipairs(tokens) do
   local glyph=token.Glyph;if not glyph then continue end
   local y=(height-glyph.H*size)/2
   for shadow=1,0,-1 do
    local im=Instance.new('ImageLabel');im.Name=(if shadow==1 then 'Shadow' else 'Glyph')..tostring(i)
    im.BackgroundTransparency=1;im.BorderSizePixel=0;im.Image=Atlas.Image
    im.ImageRectOffset=Vector2.new(glyph.X,glyph.Y);im.ImageRectSize=Vector2.new(glyph.W,glyph.H)
    im.Size=UDim2.fromOffset(glyph.W*size,glyph.H*size)
    im.Position=UDim2.fromOffset(left+token.X*size+shadow*.8,y+shadow*.8)
    im.ImageColor3=if shadow==1 then Color3.new(0,0,0) else tint or WHITE
    im.ZIndex=label.ZIndex+(if shadow==1 then 0 else 1);im.Parent=layer
    if not firstImage then firstImage=im;im:GetPropertyChangedSignal('IsLoaded'):Connect(present) end
   end
  end
  present()
  local im=firstImage
  if im then
   task.spawn(function()pcall(function()ContentProvider:PreloadAsync({im})end);if im.Parent then present() end end)
   task.spawn(function()
    for _=1,100 do
     if not im.Parent then return end
     if im.IsLoaded then present();return end
     task.wait(.1)
    end
   end)
  end
 end
 if opacity then opacity.Changed:Connect(function()refreshPresentation()end) end
 label:GetPropertyChangedSignal('Text'):Connect(render)
 label:GetPropertyChangedSignal('AbsoluteSize'):Connect(render)
 task.defer(render)
end
return table.freeze(JojoText)
