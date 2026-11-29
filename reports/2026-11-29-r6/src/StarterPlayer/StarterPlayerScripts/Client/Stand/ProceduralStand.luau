--!strict
-- Fallback R6 dos Stands: seis segmentos rigidos, sem articulacoes de cotovelo/joelho.
-- Os clipes existentes continuam provisoriamente por compatibilidade no PosePlayer.
local ProceduralStand={}
local function part(model:Model,name:string,size:Vector3,position:Vector3,color:Color3,hidden:boolean?):Part
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Color=color
 p.Material=Enum.Material.Neon;p.Transparency=if hidden then 1 else .35
 p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Massless=true;p.Parent=model
 return p
end
function ProceduralStand.build(color:Color3):Model
 local model=Instance.new("Model");model.Name="ProceduralStand"
 local root=part(model,"HumanoidRootPart",Vector3.one*.2,Vector3.zero,color,true)
 root.Anchored=true;model.PrimaryPart=root
 local torso=part(model,"Torso",Vector3.new(2,2,1),Vector3.zero,color)
 local head=part(model,"Head",Vector3.new(1.2,1.2,1.2),Vector3.new(0,1.6,0),color)
 local rightArm=part(model,"Right Arm",Vector3.new(1,2,1),Vector3.new(1.5,0,0),color)
 local leftArm=part(model,"Left Arm",Vector3.new(1,2,1),Vector3.new(-1.5,0,0),color)
 local rightLeg=part(model,"Right Leg",Vector3.new(1,2,1),Vector3.new(.5,-2,0),color)
 local leftLeg=part(model,"Left Leg",Vector3.new(1,2,1),Vector3.new(-.5,-2,0),color)
 for _,j in {
  {"RootJoint",root,torso,Vector3.zero},
  {"Neck",torso,head,Vector3.new(0,1,0)},
  {"Right Shoulder",torso,rightArm,Vector3.new(1,1,0)},
  {"Left Shoulder",torso,leftArm,Vector3.new(-1,1,0)},
  {"Right Hip",torso,rightLeg,Vector3.new(.5,-1,0)},
  {"Left Hip",torso,leftLeg,Vector3.new(-.5,-1,0)},
 } do
  local joint=Instance.new("Motor6D");joint.Name=j[1];joint.Part0=j[2];joint.Part1=j[3]
  local cf=CFrame.new(j[4]);joint.C0=j[2].CFrame:ToObjectSpace(cf);joint.C1=j[3].CFrame:ToObjectSpace(cf);joint.Parent=j[2]
 end
 for _,e in {{"FistR",rightArm,Vector3.new(0,-1,0)},{"FistL",leftArm,Vector3.new(0,-1,0)},{"Aura",torso,Vector3.zero}} do
  local a=Instance.new("Attachment");a.Name=e[1];a.Position=e[3];a.Parent=e[2]
 end
 model:SetAttribute("StandRig",true);model:SetAttribute("RigType","R6");model:SetAttribute("RigVersion",2)
 return model
end
return ProceduralStand
