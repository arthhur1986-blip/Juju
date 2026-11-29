--!strict
-- Slot de ação do HUD: recarga visual por tween, sem números de contagem.
-- Minimal esconde todas as letras. VisualHeight mantém uma área de toque maior
-- que a barra visível, sem aumentar o desenho ou interferir nas regras do servidor.
local TweenService = game:GetService("TweenService")
local Ui = script.Parent
local Theme = require(Ui:WaitForChild("Theme"))
local UiKit = require(Ui:WaitForChild("UiKit"))
local JojoText = require(Ui:WaitForChild("JojoText"))
local SlotWidget = {}
SlotWidget.__index = SlotWidget

export type Widget = typeof(setmetatable(
 {} :: {
  Root: GuiObject,
  _surface: GuiObject,
  _name: TextLabel?,
  _key: TextLabel?,
  _tag: TextLabel?,
  _shade: Frame,
  _fill: Frame,
  _stroke: UIStroke,
  _base: Color3,
  _palette: { Background: Color3, Accent: Color3 }?,
  _minimal: boolean,
  _shortLabel: string?,
  _shadeTween: Tween?,
  _pulseTween: Tween?,
 }, SlotWidget
))
local SHADE_TRANSPARENCY = 0.35

function SlotWidget.new(parent: Instance, options: { [string]: any }): Widget
 local palette = options.Palette
 local minimal = options.Minimal == true
 local reference = options.ReferenceStyle == true
 local small=options.Small==true
 local base = if palette then palette.Background else Theme.Colors.Panel
 local root = UiKit.new(if options.Button then "TextButton" else "Frame", {
  Size = options.Size,
  Position = options.Position or UDim2.new(),
  AnchorPoint = options.AnchorPoint or Vector2.zero,
  BackgroundColor3 = base,
  BackgroundTransparency = if options.VisualHeight or reference then 1 else Theme.Surface.Control,
  ClipsDescendants = not options.VisualHeight and not reference,
  BorderSizePixel = 0,
  Parent = parent,
 })
 if options.Button then
  (root :: any).Text = ""
  (root :: any).AutoButtonColor = false
 end
 local surface: GuiObject = root
 if options.VisualHeight or reference then
  surface = UiKit.new("Frame", {
   Name = "Surface",
   AnchorPoint = Vector2.new(0.5,0.5),
   Position = UDim2.fromScale(0.5,0.5),
   Size = if options.VisualHeight then UDim2.new(1,0,0,options.VisualHeight) else UDim2.fromScale(1,1),
   BackgroundColor3 = base,
   BackgroundTransparency = if reference and not minimal then .45 else Theme.Surface.Control,
   BorderSizePixel = 0,
   ClipsDescendants = true,
   Parent = root,
  })
 end
 UiKit.corner(surface, if minimal or options.Square then 0 elseif options.Round then 999 else Theme.Corner)
 local stroke = UiKit.stroke(surface, Theme.Stroke.Thin, if reference and palette then palette.Accent else Theme.Colors.Accent)
 if reference then stroke.Transparency=if minimal then .4 else .18 end
 -- Ataques podem pedir borda simples, sem folhas/relevos sobre os cantos.
 if options.PlainBorder~=true then
  UiKit.goldRelief(surface,not minimal,if minimal then "Thin" elseif options.Round then "Circle" else "Box")
 end

 -- Filete dourado e degradê discreto sem cobrir o nome do ataque.
 if not reference and not minimal and not options.Round and not options.Compact then
  UiKit.new("Frame",{Name="GoldCap",Size=UDim2.new(1,-18,0,1),Position=UDim2.fromOffset(9,1),BackgroundColor3=Theme.Colors.Accent,BackgroundTransparency=.35,BorderSizePixel=0,Parent=surface})
  UiKit.new("UIGradient",{Color=ColorSequence.new(Color3.fromRGB(25,23,30),Color3.fromRGB(65,53,30)),Rotation=90,Parent=surface})
 end
 local fill = UiKit.new("Frame", {
  Name = "Fill", BackgroundColor3 = Theme.Colors.Ultimate,
  BackgroundTransparency = 0.45, BorderSizePixel = 0,
  AnchorPoint = Vector2.new(0,1), Position = UDim2.fromScale(0,1),
  Size = UDim2.fromScale(1,0), Parent = surface,
 })
 local name: TextLabel? = nil
 local key: TextLabel? = nil
 if not minimal then
  name = UiKit.label(surface, "", {
   Name = "AbilityName", Size = UDim2.new(1,-10,0.62,0),
   Position = UDim2.fromScale(0.5,0.5), AnchorPoint = Vector2.new(0.5,0.5),
   Font = Theme.Fonts.Body, TextWrapped = true,
   TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, ZIndex = 3,
  })
  local nameLimit = name:FindFirstChildOfClass("UITextSizeConstraint")
  if nameLimit then nameLimit.MinTextSize=12; nameLimit.MaxTextSize=19 end
  key = UiKit.label(surface, "", {
   Name = "Key", Font = Theme.Fonts.Digits, Size = UDim2.fromScale(0.22,0.25),
   Position = UDim2.fromScale(0.13,0.05), AnchorPoint = Vector2.new(0.5,0),
   TextColor3 = if palette then palette.Accent else Theme.Colors.Accent, ZIndex = 3,
  })
  local keyLimit = key:FindFirstChildOfClass("UITextSizeConstraint")
  if keyLimit then keyLimit.MaxTextSize=14 end
  UiKit.stroke(key, Theme.Stroke.Thin)
  if options.Compact then
   name.Position=UDim2.fromScale(0.20,0);name.AnchorPoint=Vector2.zero;name.Size=UDim2.fromScale(0.78,1)
   key.Position=UDim2.fromScale(0.02,0);key.AnchorPoint=Vector2.zero;key.Size=UDim2.fromScale(0.16,1)
   if nameLimit then nameLimit.MaxTextSize=16 end
   if keyLimit then keyLimit.MaxTextSize=14 end
  end
  if small then
   name.Size=UDim2.new(1,-8,0,24)
   if nameLimit then nameLimit.MinTextSize=9;nameLimit.MaxTextSize=12 end
   if keyLimit then keyLimit.MinTextSize=8;keyLimit.MaxTextSize=10 end
  end
  if reference then
   name.FontFace=Theme.FontFaces.Manga
   name.Size=UDim2.new(1,-10,0,42);name.Position=UDim2.fromScale(.5,.5)
   if nameLimit then nameLimit.MinTextSize=12;nameLimit.MaxTextSize=15 end
   key.Parent=root;key.Font=Enum.Font.Arimo
   key.Size=UDim2.new(1,0,0,18);key.Position=UDim2.fromOffset(0,-6);key.AnchorPoint=Vector2.zero
   key:SetAttribute("ReferenceStyle",true)
   key.TextColor3=Theme.Colors.Paper
   if keyLimit then keyLimit.MinTextSize=10;keyLimit.MaxTextSize=16 end
  end
 end
 local tag: TextLabel?=nil
 if not minimal and not options.Compact then
  tag=UiKit.label(root,"",{Name="TypeTag",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-2),Size=UDim2.new(1,-8,0,if small then 9 else 14),Font=Enum.Font.ArimoBold,TextWrapped=false,Visible=false,ZIndex=6})
  JojoText.attach(tag,if small then 8.5 else 12)
 end
 local shade = UiKit.new("Frame", {
  Name="Shade", BackgroundColor3=Theme.Colors.Cooldown,
  BackgroundTransparency=SHADE_TRANSPARENCY, BorderSizePixel=0,
  AnchorPoint=if minimal then Vector2.new(1,0) else Vector2.zero,
  Position=if minimal then UDim2.fromScale(1,0) else UDim2.new(),
  Size=if minimal then UDim2.fromScale(0,1) else UDim2.fromScale(1,0),
  ZIndex=4, Parent=surface,
 })
 return setmetatable({
  Root=root, _surface=surface, _name=name, _key=key, _tag=tag, _shade=shade,
  _fill=fill, _stroke=stroke, _base=base, _palette=palette, _minimal=minimal, _shortLabel=options.ShortLabel,
  _shadeTween=nil, _pulseTween=nil,
 }, SlotWidget)
end

function SlotWidget.setName(self: Widget, text: string)
 if self._name then self._name.Text=self._shortLabel or text end
end
function SlotWidget.setTag(self: Widget, text: string)
 if self._tag then self._tag.Text=text;self._tag.Visible=text~="" end
end
function SlotWidget.setKey(self: Widget, text: string)
 if self._key then self._key.Text=text end
end
function SlotWidget.setAccent(self: Widget, _color: Color3)
 if self._key then self._key.TextColor3=if self._key:GetAttribute("ReferenceStyle") then Theme.Colors.Paper elseif self._palette then self._palette.Accent else Theme.Colors.Accent end
end
function SlotWidget.setAvailable(self: Widget, available: boolean)
 self._base=if not available then Theme.Colors.Locked elseif self._palette then self._palette.Background else Theme.Colors.Panel
 self._surface.BackgroundColor3=self._base
 if self._name then self._name.TextTransparency=if available then 0 else 0.5 end
end
function SlotWidget.setFill(self: Widget, fraction: number)
 self._fill.Size=UDim2.fromScale(1,math.clamp(fraction,0,1))
end
function SlotWidget.cooldown(self: Widget, endsAt: number, duration: number)
 if self._shadeTween then self._shadeTween:Cancel();self._shadeTween=nil end
 local left=endsAt-workspace:GetServerTimeNow()
 local empty=if self._minimal then UDim2.fromScale(0,1) else UDim2.fromScale(1,0)
 if left<=0 or duration<=0 then self._shade.Size=empty;return end
 local fraction=math.clamp(left/duration,0,1)
 self._shade.Size=if self._minimal then UDim2.fromScale(fraction,1) else UDim2.fromScale(1,fraction)
 local tween=TweenService:Create(self._shade,TweenInfo.new(left,Enum.EasingStyle.Linear),{Size=empty})
 self._shadeTween=tween
 tween:Play()
end
function SlotWidget.flash(self: Widget, duration: number)
 self._surface.BackgroundColor3=Theme.Colors.Denied
 TweenService:Create(self._surface,TweenInfo.new(duration),{BackgroundColor3=self._base}):Play()
end
function SlotWidget.pulse(self: Widget, on: boolean)
 if self._pulseTween then
  self._pulseTween:Cancel();self._pulseTween=nil
  self._stroke.Color=if self._stroke:GetAttribute("AntiqueGold") then Color3.new(1,1,1) else Theme.Colors.Accent
  self._stroke.Thickness=Theme.Stroke.Thin
 end
 if on then
  self._stroke.Color=Theme.Colors.Ultimate
  local tween=TweenService:Create(self._stroke,TweenInfo.new(0.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Thickness=Theme.Stroke.Thick*2})
  self._pulseTween=tween;tween:Play()
 end
end
function SlotWidget.destroy(self: Widget)
 if self._shadeTween then self._shadeTween:Cancel() end
 if self._pulseTween then self._pulseTween:Cancel() end
 self.Root:Destroy()
end
return SlotWidget
