-- Regression harness for color operations; no Roblox rendering is simulated.
local checks=0
local function check(ok,message) checks+=1; assert(ok,message) end
local function near(a,b) return math.abs(a-b)<1e-8 end
local Color3={}
function Color3.new(r,g,b) return {R=r or 0,G=g or 0,B=b or 0,__kind="Color3"} end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
local Vector3={}
function Vector3.new(x,y,z) return {X=x,Y=y,Z=z,__kind="Vector3"} end
local realTypeof=typeof
local function typeof(v) return type(v)=="table" and v.__kind or realTypeof(v) end
local Enum={MeshType={FileMesh="FileMesh"},Material={SmoothPlastic="SmoothPlastic"},ContentSourceType={None="None",Object="Object",Uri="Uri"}}
local Content={none={SourceType="None"}}
local ColorSequence={}; local ColorSequenceKeypoint={}
function ColorSequenceKeypoint.new(time,value) return {Time=time,Value=value} end
function ColorSequence.new(points) return {Keypoints=points} end
local function colorIs(v,r,g,b) return near(v.R,r) and near(v.G,g) and near(v.B,b) end
local function vertexIs(v,x,y,z) return near(v.X,x) and near(v.Y,y) and near(v.Z,z) end
local function signal()
 local event={listeners={}}
 function event:Connect(fn)
  local connection={Connected=true,callback=fn}
  function connection:Disconnect() self.Connected=false end
  self.listeners[#self.listeners+1]=connection; return connection
 end
 function event:Fire() for _,connection in ipairs(self.listeners) do if connection.Connected then connection.callback() end end end
 return event
end
local function object(class,props,children)
 local o=props or {}; o.ClassName=class; o.children=children or {}; o.Parent=o.Parent or true
 o.Destroying=signal()
 if class=="Part" or class=="MeshPart" then
  o.Material=o.Material or "Plastic"; o.MaterialVariant=o.MaterialVariant or ""; o.Reflectance=o.Reflectance or 0
 end
 function o:IsA(kind) return kind==self.ClassName or kind=="BasePart" and (self.ClassName=="MeshPart" or self.ClassName=="Part") end
 function o:GetChildren() local out={} for _,c in ipairs(self.children) do if c.Parent==self then out[#out+1]=c end end return out end
 function o:GetDescendants() local out={} local function walk(p) for _,c in ipairs(p:GetChildren()) do out[#out+1]=c; walk(c) end end; walk(self); return out end
 function o:FindFirstChildOfClass(kind) for _,c in ipairs(self:GetChildren()) do if c:IsA(kind) then return c end end end
 function o:Destroy()
  if self.destroyed then return end
  self.Destroying:Fire()
  for _,child in ipairs(self:GetChildren()) do child:Destroy() end
  self.destroyed=true; self.Parent=nil
 end
 for _,c in ipairs(o.children) do c.Parent=o end
 return o
end
local cosmeticFit={}
