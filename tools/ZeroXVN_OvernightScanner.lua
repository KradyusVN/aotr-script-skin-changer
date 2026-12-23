-- ZeroXVN Overnight Scanner 2.4
-- Locally available cosmetic animation IDs and stable body-relative mounts.
-- Public-server hopping only through normal client teleports; no bypass or anti-AFK.
-- No maximum duration. F8 stops and saves. Auto-resume requires executor support.
local HOP_INTERVAL=20
local HOP_BACKOFF_MAX=900
local LOADER_URL="https://raw.githubusercontent.com/KradyusVN/aotr-script-skin-changer/main/tools/ZeroXVN_OvernightScanner.lua"
local RESUME_FILE="ZeroXVN_Overnight_Resume.txt"
local ANCHOR_FILE="AOTR_Overnight_Anchors.json"
local TRACK_INTERVAL=1
local DISCOVERY_INTERVAL=5
local TEMPLATE_INTERVAL=30
local SAVE_INTERVAL=5
local MAX_ROWS=10000
local MAX_BYTES=4000000
local FILE="AOTR_Overnight_Animations.json"
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local HttpService=game:GetService("HttpService")
local UIS=game:GetService("UserInputService")
local TeleportService=game:GetService("TeleportService")
print("[ZeroXVN Scanner 2.4] Starting")
if not Players.LocalPlayer then warn("[ZeroXVN Scanner] LocalPlayer not ready; run after joining."); return end
if type(readfile)~="function" or type(writefile)~="function" or type(isfile)~="function" then
    warn("[ZeroXVN Scanner] Missing file APIs: readfile="..type(readfile)..", writefile="..type(writefile)..", isfile="..type(isfile)); return
end
local global=type(getgenv)=="function" and getgenv() or shared
if type(global.ZeroXVN_OvernightStop)=="function" then pcall(global.ZeroXVN_OvernightStop) end
local seeds={
    {accessory="Akatsuki's Cloak",id="rbxassetid://87727138305244",speed=0.2,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Angel's Wings",id="rbxassetid://77223331116187",speed=1,length=3,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Ape Tail",id="rbxassetid://108768618637409",speed=1,length=3.33333325,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Archer's Cloak",id="rbxassetid://136540164240547",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Astolfo's Cloak",id="rbxassetid://125604103159438",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Bambietta's Wings",id="rbxassetid://16860765610",speed=1,length=3.66666675,priority="Unknown",evidence="previously_observed"},
    {accessory="Bearer of Worlds",id="rbxassetid://83859006494313",speed=1,length=2.98333335,priority="Unknown",evidence="previously_observed"},
    {accessory="Berserker's Cloak",id="rbxassetid://139469423607978",speed=0.200000003,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Berserker's Mane",id="rbxassetid://103558492163333",speed=1,length=2.33333325,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Bikini's Cloak",id="rbxassetid://97463194643196",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Captain's Cloak",id="rbxassetid://16862785185",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Chainsaw Puppy",id="rbxassetid://80058970789555",speed=1,length=3,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Cloak",id="rbxassetid://98720069924433",speed=0.2,length=0.666666687,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Delta's Tail",id="rbxassetid://124189870682811",speed=1,length=2.5,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Devil's Wing",id="rbxassetid://103104533337343",speed=1,length=3,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Gilgamesh's Cloak",id="rbxassetid://135877983572098",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Giyuu's Cloak",id="rbxassetid://125558845127269",speed=0.200000003,length=0,priority="Unknown",evidence="previously_observed"},
    {accessory="Ichigo's Cloak",id="rbxassetid://99550676729532",speed=0.2,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Idol's Skirt",id="rbxassetid://72654971780781",speed=0.200000003,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Jinwoo's Cloak [2]",id="rbxassetid://95759597982060",speed=0.2,length=0.983333349,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Kisuke's Cloak",id="rbxassetid://16862777896",speed=0.200000003,length=0.666666687,priority="Unknown",evidence="previously_observed"},
    {accessory="Mahoraga's Wheel",id="rbxassetid://129189282394443",speed=1,length=6.66666651,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Miku's Attire",id="rbxassetid://110305595181223",speed=0.200000003,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Naruto's Cloak",id="rbxassetid://97736677242441",speed=0.2,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Nine Tail's Cloak",id="rbxassetid://127448891766436",speed=0.2,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Priest's Cloak",id="rbxassetid://93288492415950",speed=0.2,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Primera's Cloak",id="rbxassetid://16862781652",speed=0.200000003,length=0.666666687,priority="Unknown",evidence="previously_observed"},
    {accessory="Rengoku's Cloak",id="rbxassetid://94944201822121",speed=0.200000003,length=0.666666687,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Rin's Skirt",id="rbxassetid://91525468098763",speed=0.200000003,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Saitama's Cape",id="rbxassetid://100422232430391",speed=0.2,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Sasuke's Cloak",id="rbxassetid://86849758722162",speed=0.200000003,length=1,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Scarf",id="rbxassetid://17680905188",speed=0.2,length=3.66666675,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Scathach's Cloak",id="rbxassetid://87330997076559",speed=0.2,length=0.666666687,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Scorched Cloak",id="rbxassetid://101663635712178",speed=0.2,length=3.3166666,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Shadow's Cloak",id="rbxassetid://92841254335525",speed=0.2,length=0.983333349,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Shinobu's Cloak",id="rbxassetid://119702976059042",speed=0.2,length=0.666666687,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Slime Pal",id="rbxassetid://78156019113322",speed=1,length=3.33333325,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Spirit's Wing",id="rbxassetid://117094423405507",speed=1,length=3,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Susanoo's Wings",id="rbxassetid://82821424093556",speed=1,length=3.33333325,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Tanjiro's Cloak",id="rbxassetid://97772927007851",speed=0.2,length=0.666666687,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Three Tailed Beast",id="rbxassetid://114795341988504",speed=1,length=4,priority="Action",looped=true,evidence="previously_observed"},
    {accessory="Ulquiorra's Cloak",id="rbxassetid://16862772341",speed=0.200000003,length=0.666666687,priority="Idle",looped=true,evidence="previously_observed"},
    {accessory="Ulquiorra's Wings",id="rbxassetid://16860777320",speed=1,length=3.66666675,priority="Core",looped=true,evidence="previously_observed"},
    {accessory="Vampiric Wings",id="rbxassetid://73116358266724",speed=1,length=3,priority="Action",looped=true,evidence="previously_observed"},
}
local rows,known={},{}
local running,dirty=true,false
local newCount,improved=0,0
local observed={}
local priorities={Core=true,Idle=true,Movement=true,Action=true,Action2=true,Action3=true,Action4=true,Unknown=true}
local evidenceKinds={previously_observed=true,template=true,playing_track=true}
local function safeName(n)
    return type(n)=="string" and #n>0 and #n<=200 and not n:find("[%c]") and not n:match("^%d+$")
        and not n:lower():find("preview",1,true) and not n:lower():find("custom",1,true)
end
local function number(v,default,lo,hi)
    if type(v)~="number" or v~=v or v<lo or v>hi then return default end
    return v
end
local function normalize(r)
    if type(r)~="table" or not safeName(r.accessory) or type(r.id)~="string" then return nil end
    local id=r.id:match("^rbxassetid://(%d+)$") or r.id:match("^(%d+)$")
        or r.id:match("^https?://www%.roblox%.com/asset/%?id=(%d+)$")
    if not id or #id>24 or not id:find("[1-9]") then return nil end
    local out={accessory=r.accessory,id="rbxassetid://"..id,speed=number(r.speed,1,0,20),
        length=number(r.length,0,0,999.999),priority=priorities[r.priority] and r.priority or "Unknown",
        evidence=evidenceKinds[r.evidence] and r.evidence or "previously_observed"}
    if type(r.looped)=="boolean" then out.looped=r.looped end
    return out
end
local function key(r) return r.accessory:lower().."|"..r.id end
local function quality(r)
    return (r.evidence=="playing_track" and 8 or (r.evidence=="previously_observed" and 4 or 0))
        +(r.length>0 and 16 or 0)+(r.priority~="Unknown" and 2 or 0)+(r.looped~=nil and 1 or 0)
end
local function merge(r,report)
    r=normalize(r); if not r then return end
    local k=key(r); local index=known[k]
    if index then
        if quality(r)>quality(rows[index]) then rows[index]=r; dirty=true; if report then improved+=1 end end
        return
    end
    if #rows>=MAX_ROWS then return end
    rows[#rows+1]=r; known[k]=#rows; dirty=true
    if report then newCount+=1; print("[NEW ID]",r.accessory,r.id,r.evidence) end
end
local function readDatabase()
    if not isfile(FILE) then return nil end
    local raw=readfile(FILE)
    assert(type(raw)=="string" and #raw<=MAX_BYTES and raw:match("^%s*%["),"Invalid database")
    local data=HttpService:JSONDecode(raw)
    assert(type(data)=="table" and #data<=MAX_ROWS,"Invalid database array")
    for i,v in pairs(data) do
        assert(type(i)=="number" and i%1==0 and i>=1 and i<=#data and normalize(v),"Invalid database record")
    end
    return raw,data
end
local ok,raw,data=pcall(readDatabase)
if not ok then warn("[ZeroXVN Scanner] Animation database could not be read; preserved:",raw); return end
local lastWritten=raw
if data then for _,r in ipairs(data) do merge(r,false) end end
for _,r in ipairs(seeds) do merge(r,false) end
local function save()
    if not dirty then return true end
    local ok,err=pcall(function()
        local existing=readDatabase()
        if existing~=lastWritten then error("Database changed externally; stop other writers first") end
        local sorted=table.clone(rows)
        table.sort(sorted,function(a,b) return key(a)<key(b) end)
        local payload=HttpService:JSONEncode(sorted)
        assert(#payload<=MAX_BYTES,"Database size limit")
        if existing then
            writefile(FILE..".bak",existing)
            assert(readfile(FILE..".bak")==existing,"Backup verification failed")
        end
        writefile(FILE,payload)
        assert(readfile(FILE)==payload,"Save verification failed")
        lastWritten=payload
    end)
    if ok then
        dirty=false
        print(string.format("[SAVED] %d total | %d new this session | %d improved",#rows,newCount,improved))
    else warn("[ZeroXVN Scanner] Save failed:",err) end
    return ok
end
local mounts,mountIndex={},{}
local mountDirty=false
local mountLastWritten=nil
local newMounts=0
local mountSafe=true
local bodyNames={Head=true,Torso=true,UpperTorso=true,LowerTorso=true,HumanoidRootPart=true,
    LeftHand=true,RightHand=true,LeftFoot=true,RightFoot=true,
    LeftUpperArm=true,LeftLowerArm=true,RightUpperArm=true,RightLowerArm=true,
    LeftUpperLeg=true,LeftLowerLeg=true,RightUpperLeg=true,RightLowerLeg=true,
    ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true}
local categories={Blades=true,Accessories=true,Cloaks=true,Outfits=true,Shirts=true,Pants=true,Ambiguous=true}
local function numbers(v,n,limit,positive)
    if type(v)~="table" or #v~=n then return false end
    for i=1,n do
        local x=v[i]
        if type(x)~="number" or x~=x or math.abs(x)>limit or (positive and x<=0) then return false end
    end
    return true
end
local function pathSafe(s)
    return type(s)=="string" and #s>0 and #s<=1024 and not s:find("[%c]")
end
local function normalizeMount(r)
    if type(r)~="table" or not safeName(r.accessory) or not categories[r.category] or not bodyNames[r.body]
        or (r.rig~="R6" and r.rig~="R15") or not pathSafe(r.root) or not pathSafe(r.attachedPart)
        or not numbers(r.cf,12,100,false) or not numbers(r.size,3,100,true) or not numbers(r.rootSize,3,100,true)
        or not ({Weld=true,Motor6D=true,ManualWeld=true,WeldConstraint=true,RigidConstraint=true,Motor=true,Template=true})[r.jointClass] then return nil end
    local out={accessory=r.accessory,category=r.category,rig=r.rig,body=r.body,root=r.root,
        attachedPart=r.attachedPart,cf=r.cf,size=r.size,rootSize=r.rootSize,jointClass=r.jointClass,
        jointName=r.jointClass,bodyIsPart0=r.bodyIsPart0==true,
        evidence=r.evidence=="Observed joint rest transform" and r.evidence or (r.category=="Blades" and r.evidence=="Template hand-relative transform" and r.evidence or "Active joint; stable body-relative transform")}
    for _,k in ipairs({"c0","c1","bindCF","modelRootCF"}) do
        if r[k]~=nil then if not numbers(r[k],12,100,false) then return nil end; out[k]=r[k] end
    end
    if r.modelRoot~=nil then
        if not pathSafe(r.modelRoot) or not numbers(r.modelRootSize,3,100,true) then return nil end
        out.modelRoot=r.modelRoot; out.modelRootSize=r.modelRootSize
    end
    return out
end
local function mountKey(r)
    return table.concat({r.category,r.accessory:lower(),r.rig,r.body,r.root,r.jointClass},"|")
end
local function near(a,b,tolerance)
    if #a~=#b then return false end
    for i=1,#a do if math.abs(a[i]-b[i])>tolerance then return false end end
    return true
end
local function mergeMount(r,report)
    r=normalizeMount(r); if not r then return end
    local k=mountKey(r)
    local group=mountIndex[k] or {}
    for _,i in ipairs(group) do
        local old=mounts[i]
        if near(old.cf,r.cf,.06) and near(old.size,r.size,.04) and near(old.rootSize,r.rootSize,.04) then
            if (not old.modelRootCF and r.modelRootCF) or (not old.bindCF and r.bindCF) then
                mounts[i]=r; mountDirty=true
            end
            return
        end
    end
    if #mounts>=MAX_ROWS then return end
    mounts[#mounts+1]=r; group[#group+1]=#mounts; mountIndex[k]=group; mountDirty=true
    if report then newMounts+=1; print("[NEW MOUNT]",r.accessory,r.body,r.attachedPart) end
end
local function readMounts()
    if not isfile(ANCHOR_FILE) then return nil end
    local raw=readfile(ANCHOR_FILE)
    assert(type(raw)=="string" and #raw<=MAX_BYTES and raw:match("^%s*%["),"Invalid anchor JSON")
    local data=HttpService:JSONDecode(raw)
    assert(type(data)=="table" and #data<=MAX_ROWS,"Invalid anchor array")
    for i,row in pairs(data) do
        assert(type(i)=="number" and i%1==0 and i>=1 and i<=#data and normalizeMount(row),"Invalid anchor record")
    end
    return raw,data
end
do
    local ok,raw,data=pcall(readMounts)
    if ok then
        mountLastWritten=raw
        if data then for _,row in ipairs(data) do mergeMount(row,false) end end
        mountDirty=raw==nil
    else
        mountSafe=false
        warn("[ZeroXVN Scanner] Anchor database could not be read; preserved:",raw)
    end
end
local function saveMounts()
    if not mountSafe then return false end
    if not mountDirty then return true end
    local ok,err=pcall(function()
        local existing=readMounts()
        assert(existing==mountLastWritten,"Anchor file changed externally")
        local payload=#mounts==0 and "[]" or HttpService:JSONEncode(mounts)
        assert(#payload<=MAX_BYTES,"Anchor size limit")
        if existing then
            writefile(ANCHOR_FILE..".bak",existing)
            assert(readfile(ANCHOR_FILE..".bak")==existing,"Anchor backup verification failed")
        end
        writefile(ANCHOR_FILE,payload)
        assert(readfile(ANCHOR_FILE)==payload,"Anchor save verification failed")
        mountLastWritten=payload
    end)
    if ok then mountDirty=false; print("[SAVED MOUNTS]",#mounts,"total |",newMounts,"new")
    else warn("[Mount save]",err) end
    return ok
end
local function saveAll()
    local a=save()
    local b=saveMounts()
    return a and b
end
-- Initialize storage before optional server-hop and scanning setup.
if not saveAll() then
    warn("[ZeroXVN Scanner] Initial file save failed. Check executor file API support and previous warnings.")
else
    print("[ZeroXVN Scanner] Local files ready:",FILE,ANCHOR_FILE)
end
local canonical,canonicalParts={},{}
local bladeSignatures={}
local folders={Blades="Blades",Accessories="Accessories",Accessory="Accessories",Cloak="Cloaks",Cloaks="Cloaks",Outfits="Outfits",Shirt="Shirts",Pants="Pants"}
local function rootKey(part,model)
    local segments={}
    local o=part
    while o and o~=model do
        table.insert(segments,1,o.ClassName..":"..o.Name)
        o=o.Parent
    end
    if o~=model then return nil end
    return part.ClassName..":"..part.Name.."|"..table.concat(segments,"/")
end
local function rootPart(model)
    if model:IsA("BasePart") then return model end
    for _,name in ipairs({"RootPart","Root","Handle"}) do
        local p=model:FindFirstChild(name,true)
        if p and p:IsA("BasePart") then return p end
    end
    return model:IsA("Model") and model.PrimaryPart or nil
end
local function bladeSignature(p)
    if p:IsA("MeshPart") and p.MeshId~="" then return p.Name.."|"..p.MeshId.."|"..p.TextureID end
    local mesh=p:FindFirstChildOfClass("SpecialMesh")
    if mesh and mesh.MeshId~="" then return p.Name.."|"..mesh.MeshId.."|"..mesh.TextureId end
end
local function scanBladeTemplate(model)
    for _,side in ipairs({"Left","Right"}) do
        local hand=model:FindFirstChild(side.."Hand",true)
        if hand then
            local anchor=hand:IsA("BasePart") and hand or hand:FindFirstChild("Handle",true)
            if anchor and anchor:IsA("BasePart") then
                for _,p in ipairs(hand:GetDescendants()) do
                    if p:IsA("BasePart") and (p.Name=="Handle" or p.Name:match("^Blade_%d+$")) then
                        local row={accessory=model.Name,category="Blades",rig="R15",body=side.."Hand",
                            root=rootKey(p,model),attachedPart=p.Name,cf={anchor.CFrame:ToObjectSpace(p.CFrame):GetComponents()},
                            size={anchor.Size.X,anchor.Size.Y,anchor.Size.Z},rootSize={p.Size.X,p.Size.Y,p.Size.Z},
                            jointClass="Template",bodyIsPart0=true,evidence="Template hand-relative transform",
                            modelRoot=rootKey(anchor,model),modelRootSize={anchor.Size.X,anchor.Size.Y,anchor.Size.Z}}
                        -- Anchor is a template handle when no actual hand part exists; not a live grip.
                        mergeMount(row,true)
                    end
                end
            end
        end
    end
end
local function scanTemplates()
    local root=RS:FindFirstChild("Assets")
    if not root then canonical={}; canonicalParts={}; return end
    local names,partKeys={},{}
    local signatures={}
    local templates={}
    local parents={root}
    for _,name in ipairs({"Customisation","Customization"}) do
        local folder=root:FindFirstChild(name)
        if folder then parents[#parents+1]=folder end
    end
    for _,parent in ipairs(parents) do
        for folder,category in pairs(folders) do
            local f=parent:FindFirstChild(folder)
            if f then
                for _,model in ipairs(f:GetChildren()) do
                    if safeName(model.Name) and (model:IsA("Model") or model:IsA("Folder") or model:IsA("Accessory") or model:IsA("BasePart")) then
                        local previous=names[model.Name]
                        names[model.Name]=previous and previous~=category and "Ambiguous" or category
                        templates[#templates+1]=model
                    end
                end
            end
        end
    end
    -- Require an AOT:R cosmetic name already present in the known catalog.
    local recognized=false
    for _,row in ipairs(seeds) do if names[row.accessory] then recognized=true; break end end
    if not recognized then canonical={}; canonicalParts={}; return end
    canonical=names
    for _,model in ipairs(templates) do
        if not running then return end
        local work=0
        local keys=partKeys[model.Name] or {}
        if model:IsA("BasePart") then keys[rootKey(model,model)]=true end
        for _,obj in ipairs(model:GetDescendants()) do
            if not running then return end
            if obj:IsA("Animation") then
                merge({accessory=model.Name,id=obj.AnimationId,evidence="template",length=0,speed=1},true)
            elseif obj:IsA("BasePart") then
                local key=rootKey(obj,model); keys[key]=true
                if names[model.Name]=="Blades" then
                    local sig=bladeSignature(obj)
                    if sig then
                        local list=signatures[sig] or {}; signatures[sig]=list
                        list[#list+1]={name=model.Name,key=key,size=obj.Size}
                    end
                end
            end
            work+=1
            if work%300==0 then task.wait() end
        end
        if names[model.Name]=="Blades" then pcall(scanBladeTemplate,model) end
        partKeys[model.Name]=keys
    end
    canonicalParts=partKeys; bladeSignatures=signatures
end
local function cosmeticModel(obj,ch)
    local n=obj
    while n and n~=ch do
        if n.Name:lower():find("preview",1,true) then return nil end
        if canonical[n.Name] and (n:IsA("Model") or n:IsA("Accessory") or n:IsA("Folder") or n:IsA("BasePart")) then return n end
        n=n.Parent
    end
end
local function cosmeticName(obj,ch)
    local model=cosmeticModel(obj,ch)
    return model and model.Name
end
local previousMounts={}
local function vector(v) return {v.X,v.Y,v.Z} end
local function frameClose(a,b)
    local delta=a:ToObjectSpace(b)
    local _,angle=delta:ToAxisAngle()
    return delta.Position.Magnitude<=.06 and math.abs(angle)<=math.rad(3)
end
local function observeMount(j,ch,current)
    if not mountSafe then return end
    local a,b
    if j:IsA("JointInstance") or j:IsA("WeldConstraint") then a,b=j.Part0,j.Part1
    elseif j:IsA("RigidConstraint") then
        local p,q=j.Attachment0,j.Attachment1
        if p and q then a,b=p.Parent,q.Parent end
    else return end
    if not a or not b or not a:IsA("BasePart") or not b:IsA("BasePart") or not a:IsDescendantOf(ch) or not b:IsDescendantOf(ch) then return end
    local abody=a.Parent==ch and bodyNames[a.Name]==true
    local bbody=b.Parent==ch and bodyNames[b.Name]==true
    if abody==bbody then return end
    local ok,active=pcall(function() return j.Active end)
    if ok and active==false then return end
    local enabledOK,enabled=pcall(function() return j.Enabled end)
    if enabledOK and enabled==false then return end
    local body,inner=abody and a or b,abody and b or a
    local model=cosmeticModel(inner,ch)
    if model and body:IsDescendantOf(model) then return end
    local name=model and model.Name
    local key=model and rootKey(inner,model)
    local keys=name and canonicalParts[name]
    if not keys or not key or not keys[key] then
        if body.Name~="LeftHand" and body.Name~="RightHand" then return end
        local sig=bladeSignature(inner)
        local match=nil
        for _,candidate in ipairs(sig and bladeSignatures[sig] or {}) do
            if (candidate.size-inner.Size).Magnitude<=.08 then
                if match and (match.name~=candidate.name or match.key~=candidate.key) then return end
                match=candidate
            end
        end
        if not match then return end
        name=match.name; key=match.key; model=inner; keys=canonicalParts[name]
    end
    local cf=body.CFrame:ToObjectSpace(inner.CFrame)
    if cf.Position.Magnitude>50 then return end
    local row={accessory=name,category=canonical[name],rig=ch:FindFirstChild("UpperTorso") and "R15" or "R6",
        body=body.Name,root=key,attachedPart=inner.Name,cf={cf:GetComponents()},size=vector(body.Size),rootSize=vector(inner.Size),
        jointClass=j.ClassName,jointName=j.ClassName,bodyIsPart0=abody,evidence="Active joint; stable body-relative transform"}
    local c0,c1
    if j:IsA("JointInstance") then c0,c1=j.C0,j.C1
    elseif j:IsA("RigidConstraint") then c0,c1=j.Attachment0.CFrame,j.Attachment1.CFrame end
    if c0 and c1 then
        local bind=abody and c0*c1:Inverse() or c1*c0:Inverse()
        if not j:IsA("Motor6D") and not frameClose(cf,bind) then return end
        cf=bind
        row.cf={cf:GetComponents()}; row.c0={c0:GetComponents()}; row.c1={c1:GetComponents()}; row.bindCF=row.cf
        row.evidence="Observed joint rest transform"
    end
    local root=model~=inner and rootPart(model) or nil
    local rootCF=nil
    if root then
        local rootID=rootKey(root,model)
        if rootID and keys[rootID] then
            row.modelRoot=rootID; row.modelRootSize=vector(root.Size)
            rootCF=body.CFrame:ToObjectSpace(root.CFrame)
        else root=nil end
    end
    if not normalizeMount(row) then return end
    current[j]={row=row,cf=cf,model=model,body=body,inner=inner,root=root,rootCF=rootCF}
    local old=previousMounts[j]
    if old and old.model==model and old.body==body and old.inner==inner and frameClose(old.cf,cf)
        and near(old.row.size,row.size,.04) and near(old.row.rootSize,row.rootSize,.04) then
        if root and root==old.root and rootCF and old.rootCF and frameClose(old.rootCF,rootCF) then row.modelRootCF={rootCF:GetComponents()} end
        mergeMount(row,true)
    end
end
local function capture(animator,track,accessory)
    if not running or not canonical[accessory] or not animator.Parent then return end
    pcall(function()
        if track.Animation then
            merge({accessory=accessory,id=track.Animation.AnimationId,speed=track.Speed,
                length=track.Length,priority=track.Priority.Name,looped=track.Looped,evidence="playing_track"},true)
        end
    end)
end
local function discover()
    local active,currentMounts={},{}
    for _,p in ipairs(Players:GetPlayers()) do
        if not running then break end
        local ch=p.Character
        if ch and ch.Parent then
            for _,obj in ipairs(ch:GetDescendants()) do
                if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") or obj:IsA("RigidConstraint") then pcall(observeMount,obj,ch,currentMounts) end
                if obj:IsA("Animator") and obj.Parent and obj.Parent:IsA("AnimationController") then
                    local name=cosmeticName(obj.Parent.Parent,ch)
                    if name then
                        active[obj]=true
                        local old=observed[obj]
                        if old and old.name~=name then old.connection:Disconnect(); observed[obj]=nil end
                        if not observed[obj] then
                            local animator,accessory=obj,name
                            local connection=animator.AnimationPlayed:Connect(function(track) capture(animator,track,accessory) end)
                            observed[obj]={name=accessory,connection=connection}
                        end
                    end
                end
            end
        end
        task.wait()
    end
    for obj,v in pairs(observed) do
        if not active[obj] then v.connection:Disconnect(); observed[obj]=nil end
    end
    previousMounts=currentMounts
end
local function scanTracks()
    for animator,v in pairs(observed) do
        if animator.Parent then
            local ok,tracks=pcall(function() return animator:GetPlayingAnimationTracks() end)
            if ok then for _,track in ipairs(tracks) do capture(animator,track,v.name) end end
        end
    end
end
local keyConnection,assetConnection,hopConnection
local templatesDirty=true
local queue=type(queue_on_teleport)=="function" and queue_on_teleport or nil
if not queue and type(syn)=="table" and type(syn.queue_on_teleport)=="function" then queue=syn.queue_on_teleport end
local hopEnabled=queue~=nil
local hopping=false
local nextHop=os.clock()+HOP_INTERVAL
local backoff=120
local attemptedAt=0
local recent={}
local historyOK,history=pcall(function() return TeleportService:GetTeleportSetting("ZeroXVN_RecentPublicServers") end)
if historyOK and type(history)=="string" then
    local ok,list=pcall(function() return HttpService:JSONDecode(history) end)
    if ok and type(list)=="table" then
        for i,id in ipairs(list) do if i>24 then break end; if type(id)=="string" and #id<=80 then recent[#recent+1]=id end end
    end
end
if game.JobId~="" then recent[#recent+1]=game.JobId end
while #recent>24 do table.remove(recent,1) end
-- This transient local history is never written into either report or GitHub.
local function hopFailure(reason)
    hopping=false
    backoff=math.min(backoff*2,HOP_BACKOFF_MAX)
    nextHop=os.clock()+backoff
    warn("[HOP] "..reason.." | retry in "..backoff.."s")
end
local function pickPublicServer()
    local url="https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
    local candidates={}
    for _=1,2 do
        local raw=game:HttpGet(url)
        local result=HttpService:JSONDecode(raw)
        if type(result)~="table" or type(result.data)~="table" then error("Public server list unavailable") end
        for _,server in ipairs(result.data) do
            if type(server.id)=="string" and #server.id<=80 and server.id~=game.JobId and not table.find(recent,server.id)
                and type(server.playing)=="number" and type(server.maxPlayers)=="number"
                and server.playing>0 and server.playing<server.maxPlayers then candidates[#candidates+1]=server end
        end
        if #candidates>=8 or type(result.nextPageCursor)~="string" or result.nextPageCursor=="" then break end
        url="https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100&cursor="..HttpService:UrlEncode(result.nextPageCursor)
    end
    table.sort(candidates,function(a,b) return a.playing>b.playing end)
    if #candidates==0 then return nil end
    return candidates[math.random(1,math.min(8,#candidates))].id
end
local function attemptHop()
    if not running or not hopEnabled or hopping or not next(canonical) then return end
    if game.JobId=="" or game.PrivateServerId~="" then
        hopEnabled=false; warn("[HOP] Public live server required; local scanning continues."); return
    end
    if not saveAll() then hopFailure("Save incomplete; staying in current server"); return end
    local ok,target=pcall(pickPublicServer)
    if not ok or not target then
        hopFailure("No new public server available")
        if ok then table.clear(recent); recent[1]=game.JobId end
        return
    end
    if not running then return end
    local queued,err=pcall(function()
        writefile(RESUME_FILE,"ON")
        queue('if type(readfile)=="function" and type(isfile)=="function" and isfile("'..RESUME_FILE..'") and readfile("'..RESUME_FILE..'")=="ON" then repeat task.wait(.5) until game:IsLoaded() and game:GetService("Players").LocalPlayer; loadstring(game:HttpGet("'..LOADER_URL..'"))() end')
    end)
    if not queued then
        hopEnabled=false; warn("[HOP] Auto-resume unavailable; local scanning continues."); return
    end
    recent[#recent+1]=target
    while #recent>24 do table.remove(recent,1) end
    pcall(function() TeleportService:SetTeleportSetting("ZeroXVN_RecentPublicServers",HttpService:JSONEncode(recent)) end)
    hopping=true; attemptedAt=os.clock()
    print("[HOP] Saved both databases; joining another public server.")
    local moved=pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId,target,Players.LocalPlayer) end)
    if not moved then hopFailure("Teleport request failed") end
end
local function stop()
    if not running then return end
    running=false
    if keyConnection then keyConnection:Disconnect() end
    if assetConnection then assetConnection:Disconnect() end
    if hopConnection then hopConnection:Disconnect() end
    pcall(function() writefile(RESUME_FILE,"OFF") end)
    for _,v in pairs(observed) do v.connection:Disconnect() end
    table.clear(observed)
    table.clear(previousMounts)
    saveAll()
    if global.ZeroXVN_OvernightStop==stop then global.ZeroXVN_OvernightStop=nil end
    print("[ZeroXVN Scanner] Stopped. Animations:",#rows,"Mounts:",#mounts,"New:",newCount,newMounts)
end
global.ZeroXVN_OvernightStop=stop
keyConnection=UIS.InputBegan:Connect(function(input)
    if input.KeyCode==Enum.KeyCode.F8 then stop() end
end)
assetConnection=RS.DescendantAdded:Connect(function(obj)
    if obj:IsA("Animation") or obj.Name=="Assets" or obj.Name=="Customisation" or obj.Name=="Customization" then templatesDirty=true end
end)
local hopEventOK,hopEvent=pcall(function()
    return TeleportService.TeleportInitFailed:Connect(function(player)
        if running and hopping and player==Players.LocalPlayer then hopFailure("Teleport failed") end
    end)
end)
if hopEventOK then hopConnection=hopEvent else warn("[HOP] Failure event unavailable; timeout handling remains active.") end
print("[ZeroXVN Scanner] Baseline:",#rows,"| Mounts:",#mounts,"| F8 to stop | No time limit")
if not hopEnabled then warn("[HOP] Executor has no supported auto-resume function; scanning stays in this server.") end
saveAll()
task.spawn(function()
    local nextTemplates,nextDiscovery,nextSave=0,0,0
    while running do
        local now=os.clock()
        if now>=nextTemplates or (templatesDirty and now>=nextTemplates-TEMPLATE_INTERVAL+5) then
            templatesDirty=false; nextTemplates=now+TEMPLATE_INTERVAL
            local ok,err=pcall(scanTemplates); if not ok then warn("[Template scan]",err) end
            nextDiscovery=0
        end
        if not running then break end
        if now>=nextDiscovery then
            nextDiscovery=now+DISCOVERY_INTERVAL
            local ok,err=pcall(discover); if not ok then warn("[Discovery]",err) end
        end
        if not running then break end
        scanTracks()
        if now>=nextSave then nextSave=now+SAVE_INTERVAL; saveAll() end
        if hopping and os.clock()-attemptedAt>=45 then hopFailure("Teleport timed out") end
        if not hopping and hopEnabled and now>=nextHop then
            nextHop=now+HOP_INTERVAL
            local ok=pcall(attemptHop)
            if not ok then hopFailure("Public server request failed") end
        end
        task.wait(TRACK_INTERVAL)
    end
    stop()
end)
