-- Converte a articulacao para R6 sem reconstruir as malhas ou repintar os Stands.
assert(game.PlaceId==120964848923529 and not game:GetService("RunService"):IsRunning())
local folder=game.ReplicatedStorage.Assets.StandModels
local backup=game.ServerStorage.PadraoR6_Antes_20261129.StandModels
local function visualSnapshot(model)
 local t={}
 for _,p in model:GetDescendants() do
  if p:IsA("BasePart") and p.Transparency<1 then
   local sa=p:FindFirstChildOfClass("SurfaceAppearance")
   t[p]={cf=p.CFrame,size=p.Size,color=p.Color,alpha=p.Transparency,mesh=p:IsA("MeshPart") and p.MeshId or "",texture=p:IsA("MeshPart") and p.TextureID or "",sa=sa and {sa.ColorMap,sa.NormalMap,sa.RoughnessMap,sa.MetalnessMap}}
  end
 end
 return t
end
-- Preflight de todos os templates antes da primeira alteracao.
for _,m in folder:GetChildren() do if m:IsA("Model") and m:GetAttribute("RigType")~="R6" then
 assert(m.PrimaryPart and m:FindFirstChild("Torso") and m:FindFirstChild("Head"),m.Name..": torso/cabeca ausente")
 for _,side in {"Right","Left"} do for _,limb in {"Arm","Leg"} do
  assert(m:FindFirstChild(side.."Upper"..limb) and m:FindFirstChild(side.."Lower"..limb),m.Name..": membro ausente")
 end end
end end
local result={}
for _,m in folder:GetChildren() do if m:IsA("Model") and m:GetAttribute("RigType")~="R6" then
 local before=visualSnapshot(m)
 local root=m.PrimaryPart
 local positions={}
 for _,d in m:GetDescendants() do if d:IsA("Motor6D") then positions[d.Name]=d.Part0.CFrame*d.C0 end end
 local torso=m.Torso
 local head=m.Head
 local drivers={}
 for _,side in {"Right","Left"} do for _,limb in {"Arm","Leg"} do
  local upper=m[side.."Upper"..limb]
  local lower=m[side.."Lower"..limb]
  local driver=Instance.new("Part")
  driver.Name=side.." "..limb;driver.Size=Vector3.one*.16;driver.Transparency=1
  driver.CFrame=CFrame.new((upper.Position+lower.Position)/2)*root.CFrame.Rotation
  driver.Anchored=false;driver.CanCollide=false;driver.CanQuery=false;driver.CanTouch=false
  driver.Massless=true;driver.CastShadow=false;driver.Parent=m
  for _,p in {upper,lower} do
   local weld=Instance.new("WeldConstraint");weld.Name="R6RigidSegment"
   weld.Part0=driver;weld.Part1=p;weld.Parent=p
   p:SetAttribute("R6Segment",driver.Name)
  end
  drivers[driver.Name]=driver
 end end
 for _,d in m:GetDescendants() do if d:IsA("Motor6D") then d:Destroy() end end
 root.Name="HumanoidRootPart"
 for _,j in {
  {"RootJoint",root,torso,positions.Torso},
  {"Neck",torso,head,positions.Neck},
  {"Right Shoulder",torso,drivers["Right Arm"],positions.RightShoulder},
  {"Left Shoulder",torso,drivers["Left Arm"],positions.LeftShoulder},
  {"Right Hip",torso,drivers["Right Leg"],positions.RightHip},
  {"Left Hip",torso,drivers["Left Leg"],positions.LeftHip},
 } do
  assert(j[4],m.Name..": pivo ausente "..j[1])
  local at=CFrame.new(j[4].Position)*root.CFrame.Rotation
  local motor=Instance.new("Motor6D");motor.Name=j[1];motor.Part0=j[2];motor.Part1=j[3]
  motor.C0=j[2].CFrame:ToObjectSpace(at);motor.C1=j[3].CFrame:ToObjectSpace(at);motor.Parent=j[2]
 end
 m:SetAttribute("RigType","R6");m:SetAttribute("RigVersion",2);m:SetAttribute("RigConvertedOn","2026-11-29")
 local n=0
 for p,old in before do
  assert(p.CFrame==old.cf and p.Size==old.size and p.Color==old.color and p.Transparency==old.alpha,m.Name..": visual alterado")
  assert(not p:IsA("MeshPart") or (p.MeshId==old.mesh and p.TextureID==old.texture),m.Name..": malha/textura alterada")
  local sa=p:FindFirstChildOfClass("SurfaceAppearance")
  if old.sa then assert(sa and sa.ColorMap==old.sa[1] and sa.NormalMap==old.sa[2] and sa.RoughnessMap==old.sa[3] and sa.MetalnessMap==old.sa[4],m.Name..": mapas alterados") end
  n+=1
 end
 local motors=0 for _,d in m:GetDescendants() do if d:IsA("Motor6D") then motors+=1 end end
 assert(motors==6,m.Name..": rig diferente de R6")
 table.insert(result,{name=m.Name,motors=motors,visualPartsPreserved=n,root=root.Name})
end end
game:GetService("ChangeHistoryService"):SetWaypoint("Converter Stands para articulacao R6")
return result
