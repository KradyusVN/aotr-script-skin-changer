"""Generate geometric regression checks from the current hub implementation."""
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
local function copyVisual(cat,src,target,offset)
 local clone=object(src.Name,src.ClassName,target.CFrame*offset)
 clone.Size=src.Size;clone.Transparency=src.Transparency;clone.Parent=overlay
 table.insert(states[cat].records,{visual=clone,target=target,offset=offset,base=src.Transparency})
 return true
end
local function hide(cat,part) states[cat].hidden[part]=true;part.LocalTransparencyModifier=1 end
local adjustment={scale=1,x=0,y=0,z=0,pitch=0,yaw=0,roll=0}
local bladeFit={get=function() return adjustment end}
local cosmeticFit={}
'''
tests = r'''
local source=object("Kazeshini","Model")
local sh=add(source,object("LeftHand","Model"))
local handleS=add(sh,object("Handle","MeshPart",CFrame.new(0,0,0)))
handleS.Size=Vector3.new(.293759,6.041603,.238964)
local bladeS1=add(sh,object("Blade_1","MeshPart",CFrame.new(0,-1.626091,.026154)))
local bladeS2=add(sh,object("Blade_2","MeshPart",CFrame.new(0,-1.626091,.026154)))
local ornament=add(sh,object("Decoration","MeshPart",CFrame.new(1,2,3)));ornament.Transparency=.35
local root=add(sh,object("RootPart","Part"));root.Transparency=1
local rig=object("Rig_Test","Model")
local left=add(rig,object("LeftHand","Model"))
local handleL=add(left,object("Handle","MeshPart",CFrame.new(5,10,3)*CFrame.Angles(.4,.5,.6)))
local bladeL1=add(left,object("Blade_1","MeshPart",CFrame.new(5,15,3)))
local bladeL2=add(left,object("Blade_2","MeshPart",CFrame.new(5,20,3)));bladeL2.Transparency=1
local right=add(rig,object("RightHand","Model"))
local handleR=add(right,object("Handle","MeshPart",CFrame.new(-5,10,3)*CFrame.Angles(.4,-.5,-.6)))
local bladeR1=add(right,object("Blade_1","MeshPart",CFrame.new(-5,15,3)))
local bladeR2=add(right,object("Blade_2","MeshPart",CFrame.new(-5,20,3)))
buildBlades(source,rig)
check(#states.Blades.records==8,"clone each visual source part once per hand; omit invisible root")
check(states.Blades.visualByTarget[bladeL1]~=nil and states.Blades.visualByTarget[bladeR1]~=nil,"map native pieces for aura carriers")
check(states.Blades.visualByTarget[bladeL2].Transparency==1,"broken native piece remains hidden")
check(handleS.LocalTransparencyModifier==0 and bladeS1.LocalTransparencyModifier==0,"do not hide source assets")
check(handleL.LocalTransparencyModifier==1 and bladeL2.LocalTransparencyModifier==1,"hide native handle and blade geometry")
for _,r in ipairs(states.Blades.records) do
 check(r.bladePivot==(r.side=="Left" and handleL or handleR),"single stable anchor per hand")
 local initial=cosmeticFit.rigidWorld(r)
 if r.target~=r.bladePivot then r.target.CFrame=CFrame.new(900,800,700)*CFrame.Angles(1,2,3) end
 check(cosmeticFit.rigidWorld(r)==initial,"native segment motion cannot split skin geometry")
end
handleL.CFrame=CFrame.new(30,-20,10)*CFrame.Angles(.8,1.2,-.4)
for _,r in ipairs(states.Blades.bladeHands.Left.records) do check(handleL.CFrame:ToObjectSpace(cosmeticFit.rigidWorld(r))==r.bladeOffset,"source assembly remains rigid after hand motion") end
check(bladeFit.handModel(source,"Right")==sh,"single-hand asset can be reused for opposite hand")
local sr=add(source,object("RightHand","Model"));add(sr,object("Handle"))
check(bladeFit.handModel(source,"Right")==sr,"prefer actual right-hand template")
local sg=add(handleS,object("LeftGripAttachment","Attachment",CFrame.new(.2,.3,.4)))
local tg=add(handleR,object("RightGripAttachment","Attachment",CFrame.new(-.2,-.3,-.4)))
local a,b,method,pivot=bladeFit.grips(sh,right,"Right","Kazeshini")
check(a==sg.WorldCFrame and b==tg.WorldCFrame and pivot==handleR and method=="Paired grip attachments","pair source and target hand-specific grips")
add(handleS,object("LeftGripAttachment","Attachment",CFrame.new(100,100,100)))
a,b,method,pivot=bladeFit.grips(sh,right,"Right","Kazeshini")
check(method~="Paired grip attachments","reject ambiguous duplicate grip attachments")
local sourceHand=add(sh,object("LeftHand","Part",CFrame.new(10,20,30)))
local targetHand=add(left,object("LeftHand","Part",CFrame.new(50,60,70)))
a,b,method,pivot=bladeFit.grips(sh,left,"Left","Kazeshini")
check(a==sourceHand.CFrame and b==targetHand.CFrame and pivot==targetHand and method=="Hand reference","Kazeshini does not override an actual hand reference")
sourceHand.Name="OldReference";targetHand.Name="OldReference"
handleS.PivotOffset=CFrame.new(0,1.25,0)*CFrame.Angles(0,0,.6)
handleL.PivotOffset=CFrame.new(.1,.2,.3)
a,b,method,pivot=bladeFit.grips(sh,left,"Left","Kazeshini")
check(a==handleS:GetPivot() and b==handleL:GetPivot() and method=="Handle grip pivots","preserve authored handle pivot offsets")
sh.PrimaryPart=handleS;left.PrimaryPart=handleL
a,b,method,pivot=bladeFit.grips(sh,left,"Left","Kazeshini")
check(method=="Handle grip pivots" and pivot==handleL,"handle pivots precede arbitrary primary-part selection")
sh.PrimaryPart=bladeS2;left.PrimaryPart=handleL
a,b,method,pivot=bladeFit.grips(sh,left,"Left","Kazeshini")
check(method=="Handle grip pivots" and pivot==handleL,"different primary parts must not override paired handles")
local fallbackSource=object("FallbackSource","Model")
local fallbackTarget=object("FallbackTarget","Model")
local fallbackS=add(fallbackSource,object("Reference"));fallbackSource.PrimaryPart=fallbackS
local fallbackT=add(fallbackTarget,object("Reference"));fallbackTarget.PrimaryPart=fallbackT
a,b,method,pivot=bladeFit.grips(fallbackSource,fallbackTarget,"Left","Unknown")
check(method=="Model reference (adjustable)","matching model references are explicitly adjustable fallback")
fallbackT.Name="OtherReference"
a,b,method,pivot=bladeFit.grips(fallbackSource,fallbackTarget,"Left","Unknown")
check(method=="Part reference (adjustable)","arbitrary mismatched primary parts are not presented as a grip")
local faintRecord
for _,r in ipairs(states.Blades.records) do if r.visual.Name=="Decoration" and r.side=="Left" then faintRecord=r end end
check(faintRecord and math.abs(faintRecord.visual.Transparency-.35)<1e-8,"original decorative transparency survives cloning")
faintRecord.target.Transparency=.5
check(math.abs(bladeFit.transparency(faintRecord)-.675)<1e-8,"native fading combines with original alpha")
faintRecord.target.Transparency=1
check(bladeFit.transparency(faintRecord)==1,"native sheath fully hides a translucent source")
faintRecord.target.Transparency=0
check(math.abs(bladeFit.transparency(faintRecord)-.35)<1e-8,"unsheathing restores exact source alpha")
adjustment={scale=2,x=.4,y=.2,z=-.6,pitch=30,yaw=-20,roll=15}
local r1=bladeFit.transform(CFrame.new(1,2,3)*CFrame.Angles(.2,.3,.4),adjustment)
local r2=bladeFit.transform(CFrame.new(2,4,6)*CFrame.Angles(.2,.3,.4),adjustment)
local d=r1:ToObjectSpace(r2).Position.Magnitude
check(math.abs(d-2*math.sqrt(14))<1e-7,"manual scaling preserves uniform relative distances")
local empty=object("Empty","Model")
check(bladeFit.grips(empty,empty,"Left","Kazeshini")==nil,"missing anchors fail without fabricated transforms")
print("Blade regression assertions passed: "..pass)
'''

def generate(source_path, output_dir):
    source=Path(source_path).read_text()
    impl=source[source.index('function bladeFit.gripAttachment('):source.index('local bodyNames =')]
    rigid=source[source.index('function cosmeticFit.rigidWorld('):source.index('function cosmeticFit.finish(')]
    path=Path(output_dir)/'test_blades.luau'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(mock+'\n'+impl+'\n'+rigid+'\n'+tests)
    return path
