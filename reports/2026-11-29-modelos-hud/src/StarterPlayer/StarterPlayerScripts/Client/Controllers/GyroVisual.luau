--!strict
-- Visual de cintura do Spin/Gyro. Nao troca o avatar nem cria regras de combate.
-- Usa apenas StandId confirmado pelo servidor; todos os jogadores veem os acessorios.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local GyroVisual={Name="GyroVisual",Dependencies={}}
local deps:any
local folder:Folder
local active:{[Player]:any}={}
local warned=false
local elapsed=0

local function remove(player:Player)
 local entry=active[player]
 if entry then active[player]=nil;entry.Model:Destroy() end
end

local function template():Model?
 local assets=ReplicatedStorage:FindFirstChild("Assets")
 local models=assets and assets:FindFirstChild("AvatarModels")
 local model=models and models:FindFirstChild("GyroSpin")
 return if model and model:IsA("Model") and model.PrimaryPart then model else nil
end

local function attach(player:Player,character:Model,torso:BasePart,model:Model)
 local copy=model:Clone()
 copy.Name="Gyro_"..player.UserId
 local root=copy.PrimaryPart :: BasePart
 local scale=math.clamp(torso.Size.X/2,.65,1.75)
 copy:ScaleTo(scale)
 for _,d in copy:GetDescendants() do
  if d:IsA("BasePart") then
   d.Anchored=false;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false
   d.Massless=true;d.CastShadow=false
  end
 end
 -- Centro do cinto junto a base do torso: R6 Torso ou R15 LowerTorso.
 local offset=CFrame.new(0,-torso.Size.Y/2+.075*scale,0)
 copy:PivotTo(torso.CFrame*offset)
 local weld=Instance.new("WeldConstraint")
 weld.Name="WaistAttachment";weld.Part0=torso;weld.Part1=root;weld.Parent=root
 copy.Parent=folder
 active[player]={Character=character,Torso=torso,Model=copy}
end

local function refresh()
 local visual=template()
 if not visual then
  if not warned then warned=true;warn("[GyroVisual] Template GyroSpin indisponivel") end
  for player in active do remove(player) end
  return
 end
 local camera=workspace.CurrentCamera
 local distance=deps.Config.Combat.Stand.Visual.RenderDistance
 for _,player in Players:GetPlayers() do
  local character=player.Character
  local hum=character and character:FindFirstChildOfClass("Humanoid")
  local torso=character and (character:FindFirstChild("LowerTorso") or character:FindFirstChild("Torso"))
  local eligible=character~=nil and hum~=nil and hum.Health>0 and torso~=nil and torso:IsA("BasePart")
   and character:GetAttribute(deps.Constants.Attributes.StandId)=="Spin"
  if eligible and player~=Players.LocalPlayer and camera then
   eligible=((torso :: BasePart).Position-camera.CFrame.Position).Magnitude<=distance
  end
  local entry=active[player]
  if entry and (not eligible or entry.Character~=character or entry.Torso~=torso or not entry.Model.Parent) then remove(player);entry=nil end
  if eligible and not entry then attach(player,character :: Model,torso :: BasePart,visual) end
 end
end

function GyroVisual.Init(injected:any) deps=injected end
function GyroVisual.Start()
 folder=Instance.new("Folder");folder.Name="ClientGyroVisuals";folder.Parent=workspace
 Players.PlayerRemoving:Connect(remove)
 RunService.Heartbeat:Connect(function(dt:number)
  elapsed+=dt
  if elapsed<.15 then return end
  elapsed=0;refresh()
 end)
 refresh()
end
return GyroVisual
