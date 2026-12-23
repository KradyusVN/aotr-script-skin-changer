"""Regression tests for native per-piece blades; generated from the current source."""
from pathlib import Path

mock = r'''
local pass=0
local function check(condition,message) assert(condition,message); pass=pass+1 end
local vectorMT={}
vectorMT.__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end end
vectorMT.__mul=function(a,b) if type(a)=="number" then a,b=b,a end return setmetatable({X=a.X*b,Y=a.Y*b,Z=a.Z*b},vectorMT) end
Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},vectorMT) end}
local cfMT={}
local function matrix(a) return setmetatable(a,cfMT) end
CFrame={}
function CFrame.new(x,y,z)
 if type(x)=="table" then x,y,z=x.X,x.Y,x.Z end
 return matrix({1,0,0,x or 0,0,1,0,y or 0,0,0,1,z or 0,0,0,0,1})
end
cfMT.__mul=function(a,b)
 local c={} for i=0,3 do for j=0,3 do local n=0 for k=0,3 do n=n+a[i*4+k+1]*b[k*4+j+1] end c[i*4+j+1]=n end end return matrix(c)
end
cfMT.__eq=function(a,b) for i=1,16 do if math.abs(a[i]-b[i])>1e-8 then return false end end return true end
function CFrame.Angles(x,y,z)
 local cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
 return matrix({1,0,0,0,0,cx,-sx,0,0,sx,cx,0,0,0,0,1})*matrix({cy,0,sy,0,0,1,0,0,-sy,0,cy,0,0,0,0,1})*matrix({cz,-sz,0,0,sz,cz,0,0,0,0,1,0,0,0,0,1})
end
function cfMT:Inverse()
 local a=self local x,y,z=a[4],a[8],a[12]
 return matrix({a[1],a[5],a[9],-a[1]*x-a[5]*y-a[9]*z,a[2],a[6],a[10],-a[2]*x-a[6]*y-a[10]*z,a[3],a[7],a[11],-a[3]*x-a[7]*y-a[11]*z,0,0,0,1})
end
function cfMT:ToObjectSpace(b) return self:Inverse()*b end
cfMT.__index=function(t,k)
 if k=="Position" then return Vector3.new(t[4],t[8],t[12]) end
 if k=="Rotation" then local a={} for i,v in ipairs(t) do a[i]=v end a[4]=0;a[8]=0;a[12]=0;return matrix(a) end
 return rawget(cfMT,k)
end
Enum={MeshType={FileMesh="FileMesh"}}
local instanceMT={}
instanceMT.__index=function(t,k)
 if k=="WorldCFrame" and t.ClassName=="Attachment" then return t.Parent.CFrame*t.CFrame end
 return rawget(instanceMT,k)
end
function instanceMT:IsA(kind) return kind==self.ClassName or (kind=="BasePart" and (self.ClassName=="MeshPart" or self.ClassName=="Part")) end
function instanceMT:GetDescendants() local result={} for _,child in ipairs(self.children) do table.insert(result,child); for _,desc in ipairs(child:GetDescendants()) do table.insert(result,desc) end end return result end
function instanceMT:GetChildren() return self.children end
function instanceMT:FindFirstChild(name,recursive) for _,child in ipairs(self.children) do if child.Name==name then return child end end if recursive then for _,child in ipairs(self.children) do local found=child:FindFirstChild(name,true) if found then return found end end end end
function instanceMT:FindFirstChildOfClass(class) for _,child in ipairs(self.children) do if child.ClassName==class then return child end end end
function instanceMT:GetPivot() if self.ClassName=="Model" then return self.PrimaryPart and self.PrimaryPart:GetPivot() or CFrame.new() end return self.CFrame*self.PivotOffset end
local function object(name,class,cf)
 return setmetatable({Name=name,ClassName=class or "MeshPart",CFrame=cf or CFrame.new(),PivotOffset=CFrame.new(),Size=Vector3.new(1,1,1),Transparency=0,LocalTransparencyModifier=0,children={}},instanceMT)
end
local function add(parent,child) child.Parent=parent;table.insert(parent.children,child);return child end
local function getPart(root,name) if not root then return end if root:IsA("BasePart") and (not name or root.Name==name) then return root end for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") and (not name or p.Name==name) then return p end end end
local function namedModel(root,name) if not root then return end for _,child in ipairs(root.children) do if child.Name==name and (child:IsA("Model") or child:IsA("Folder")) then return child end end end
local function hand(rig,side) return namedModel(namedModel(rig,side.."Blade"),side.."Hand") or namedModel(rig,side.."Hand") end
local function parts(root) local result={} if root:IsA("BasePart") then table.insert(result,root) end for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") then table.insert(result,p) end end return result end
local states={Blades={records={},hidden={}}}
local overlay=object("Preview","Folder")
local function cleanClone(src)
 if src.failClone then return nil end
 local clone=object(src.Name,src.ClassName,src.CFrame)
 clone.Size=src.Size; clone.Transparency=src.Transparency
 for _,child in ipairs(src.children) do
  if child.ClassName=="SpecialMesh" then
   local mesh=add(clone,object(child.Name,"SpecialMesh"))
   mesh.MeshType=child.MeshType; mesh.Scale=child.Scale; mesh.Offset=child.Offset
  end
 end
 return clone
end
local function hide(cat,part) states[cat].hidden[part]=true;part.LocalTransparencyModifier=1 end
local adjustment={scale=1,x=0,y=0,z=0,pitch=0,yaw=0,roll=0}
local bladeFit={get=function() return adjustment end}
local cosmeticFit={}
'''

tests = r'''
local function fixture()
 states.Blades={records={},hidden={}}
 local src=object("Kazeshini","Model")
 local sourceHand=add(src,object("LeftHand","Model"))
 local handleS=add(sourceHand,object("Handle","MeshPart",CFrame.new(0,0,0)));handleS.Transparency=1
 local bladeS1=add(sourceHand,object("Blade_1","MeshPart",CFrame.new(0,-1.626091,.026154)));bladeS1.Transparency=1
 local bladeS2=add(sourceHand,object("Blade_2","MeshPart",CFrame.new(0,-1.626091,.026154)));bladeS2.Transparency=1
 local decoration=add(sourceHand,object("Decoration","MeshPart"))
 local rig=object("Rig_Test","Model")
 local targets={}
 for _,side in ipairs({"Left","Right"}) do
  local handModel=add(rig,object(side.."Hand","Model"))
  local x=side=="Left" and 5 or -5
  local handle=add(handModel,object("Handle","MeshPart",CFrame.new(x,10,3)))
  local blade1=add(handModel,object("Blade_1","MeshPart",CFrame.new(x,15,3)))
  local blade2=add(handModel,object("Blade_2","MeshPart",CFrame.new(x,20,3)))
  targets[side]={model=handModel,handle=handle,blade1=blade1,blade2=blade2}
 end
 return src,rig,{hand=sourceHand,handle=handleS,blade1=bladeS1,blade2=bladeS2,decoration=decoration},targets
end
local function recordFor(target)
 for _,record in ipairs(states.Blades.records) do if record.target==target then return record end end
end
local source,rig,templates,targets=fixture()
targets.Left.blade2.Transparency=1; targets.Right.blade1.Transparency=.4
buildBlades(source,rig)
check(states.Blades.visualByTarget[targets.Left.blade1].Transparency==0,"hidden source template must display when its native piece is visible")
check(#states.Blades.records==6,"replace only matching Handle and Blade_i pieces per hand")
check(states.Blades.visualByTarget[targets.Left.handle].Transparency==0,"hidden template handle must follow native handle visibility")
check(states.Blades.visualByTarget[targets.Left.blade2].Transparency==1,"native hidden blade remains hidden")
check(states.Blades.visualByTarget[targets.Right.blade1].Transparency==.4,"native partial transparency is preserved")
check(templates.handle.Transparency==1 and templates.blade1.Transparency==1,"source template transparency remains unchanged")
check(templates.handle.LocalTransparencyModifier==0 and templates.blade1.LocalTransparencyModifier==0,"source assets remain untouched")
check(not states.Blades.hidden[templates.decoration],"unmatched decoration is not used as a blade stage")
check(targets.Left.handle.LocalTransparencyModifier==1 and targets.Left.blade1.LocalTransparencyModifier==1,"matched originals are hidden after creating replacements")
local segment=recordFor(targets.Left.blade1)
local handle=recordFor(targets.Left.handle)
local initialSegment=cosmeticFit.rigidWorld(segment)
local initialHandle=cosmeticFit.rigidWorld(handle)
local motion=CFrame.new(1,2,3)*CFrame.Angles(.1,.2,.3)
targets.Left.blade1.CFrame=motion*targets.Left.blade1.CFrame
check(cosmeticFit.rigidWorld(segment)==motion*initialSegment,"native segment movement is followed by its own replacement")
check(cosmeticFit.rigidWorld(handle)==initialHandle,"moving a native blade segment does not move the handle")
for _,record in ipairs(states.Blades.records) do
 check(record.follow==true and record.bladePivot==nil,"records use native per-piece motion and visibility")
end
targets.Left.blade1.Transparency=1; followVisibility(segment)
check(segment.visual.Transparency==1,"sheathing or breaking hides the blade on the next render")
targets.Left.blade1.Transparency=0; followVisibility(segment)
check(segment.visual.Transparency==0,"unsheathing restores a hidden-template visual")
check(bladeFit.rendered(targets.Left.blade1)==segment.visual,"auras resolve the displayed native counterpart")
segment.visual.Parent=nil
check(bladeFit.rendered(targets.Left.blade1)==targets.Left.blade1,"stale aura mappings fall back to native parts")
source,rig,templates,targets=fixture()
local missing=add(targets.Left.model,object("Blade_3","MeshPart"))
templates.blade2.failClone=true
buildBlades(source,rig)
check(missing.LocalTransparencyModifier==0 and not states.Blades.hidden[missing],"native piece without source counterpart stays visible")
check(targets.Left.blade2.LocalTransparencyModifier==0 and not states.Blades.hidden[targets.Left.blade2],"failed clone leaves its native counterpart visible")
check(states.Blades.visualByTarget[targets.Left.blade2]==nil,"failed clone never adds an aura mapping")
check(states.Blades.visualByTarget[targets.Left.blade1]~=nil,"a missing counterpart does not prevent other replacements")
source,rig,templates,targets=fixture()
local rightTemplate=add(source,object("RightHand","Model"))
local rightHandle=add(rightTemplate,object("Handle","MeshPart"));rightHandle.Size=Vector3.new(9,8,7);rightHandle.Transparency=1
buildBlades(source,rig)
check(states.Blades.visualByTarget[targets.Right.handle].Size.X==9,"actual right-hand template is preferred")
check(states.Blades.visualByTarget[targets.Left.handle].Size.X==1,"left hand retains its own source")
check(targets.Right.blade1.LocalTransparencyModifier==0,"incomplete right template does not hide unprovided pieces")
source,rig,templates,targets=fixture()
adjustment={scale=2,x=.4,y=.2,z=-.6,pitch=30,yaw=-20,roll=15}
local sourceSize=templates.blade1.Size
local mesh=add(templates.blade1,object("Mesh","SpecialMesh"));mesh.MeshType=Enum.MeshType.FileMesh;mesh.Scale=Vector3.new(1,2,3);mesh.Offset=Vector3.new(.1,.2,.3)
buildBlades(source,rig)
local scaled=states.Blades.visualByTarget[targets.Left.blade1]
check(scaled.Size.X==sourceSize.X*2,"manual size adjustment remains supported")
check(templates.blade1.Size.X==sourceSize.X and mesh.Scale.Y==2,"scaling never mutates source assets")
check(scaled:FindFirstChildOfClass("SpecialMesh").Scale.Y==4,"file-mesh scale remains supported")
check(math.abs(scaled:FindFirstChildOfClass("SpecialMesh").Offset.X-.2)<1e-8,"file-mesh offset scales coherently")
local r1=bladeFit.transform(CFrame.new(1,2,3),adjustment)
local r2=bladeFit.transform(CFrame.new(2,4,6),adjustment)
check(math.abs(r1:ToObjectSpace(r2).Position.Magnitude-2*math.sqrt(14))<1e-7,"manual scaling retains relative distances")
adjustment={scale=1,x=0,y=0,z=0,pitch=0,yaw=0,roll=0}
source=object("BladeWithoutGrip","Model");local sourceHand=add(source,object("LeftHand","Model"));add(sourceHand,object("Blade_1","MeshPart"))
rig=object("Rig_NoGrip","Model");local targetHand=add(rig,object("LeftHand","Model"));local native=add(targetHand,object("Blade_1","MeshPart",CFrame.new(2,3,4)))
states.Blades={records={},hidden={}};buildBlades(source,rig)
check(#states.Blades.records==1 and cosmeticFit.rigidWorld(states.Blades.records[1])==native.CFrame,"no grip metadata still uses the existing native piece frame")
print("Blade compatibility assertions passed: "..pass)
'''

def generate(source_path, output_dir):
    source=Path(source_path).read_text()
    record_helpers=source[source.index('local function addRecord('):source.index('function bladeFit.namedGrip(')]
    impl=source[source.index('function bladeFit.namedGrip('):source.index('local bodyNames =')]
    rigid=source[source.index('function cosmeticFit.rigidWorld('):source.index('function cosmeticFit.finish(')]
    start=source.index('if r.follow then')
    end=source.index(' if cat=="Auras"',start)
    follow='local function followVisibility(r) '+source[start:end]+' end\n'
    path=Path(output_dir)/'test_blades.luau'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(mock+'\n'+record_helpers+'\n'+impl+'\n'+rigid+'\n'+follow+'\n'+tests)
    return path
