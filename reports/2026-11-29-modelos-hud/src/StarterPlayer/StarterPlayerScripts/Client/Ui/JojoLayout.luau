--!strict
-- Metricas compartilhadas pelo desenho e encaixe do atlas, sem GUI.
local Atlas=require(script.Parent.JojoAtlas)
local Layout={}
function Layout.tokens(text:string,options:any?):(any,number,boolean,number)
 local opt=options or {};local total=0;local tokens={};local high=0
 local tracking=opt.Tracking or 0
 local overlap=if opt.Overlap~=nil then opt.Overlap else Atlas.Overhang
 for _,cp in utf8.codes(text:upper()) do
  local char=utf8.char(cp)
  if char==' ' then table.insert(tokens,{X=total});total+=opt.Space or Atlas.Space
  else
   local glyph=Atlas.Glyphs[char]
   if not glyph then return {},0,false,0 end
   table.insert(tokens,{X=total,Glyph=glyph})
   high=math.max(high,glyph.H)
   total+=math.max(glyph.W*.45,glyph.W-overlap)+tracking
  end
 end
 if #tokens>0 and tokens[#tokens].Glyph then
  local last=tokens[#tokens];total=last.X+last.Glyph.W
 end
 return tokens,total,total>0,high
end
function Layout.measure(text:string,height:number,options:any?):Vector2
 local _,width,supported,high=Layout.tokens(text,options)
 return if supported then Vector2.new(width,high)*(height/Atlas.NominalHeight) else Vector2.zero
end
return table.freeze(Layout)
