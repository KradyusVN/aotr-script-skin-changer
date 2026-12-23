-- ZeroXVN Overnight Animation Scanner 1.0
-- Read-only collection of locally available cosmetic animation metadata.
-- No remotes, asset permission bypass, teleport automation or upload credentials.
-- Run once in AOT:R. F8 stops and saves. Default duration: 12 hours.
local DURATION_HOURS=12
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
if not Players.LocalPlayer or type(readfile)~="function" or type(writefile)~="function" or type(isfile)~="function" then
    warn("[ZeroXVN Scanner] A local client with file APIs is required."); return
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
if not ok then warn("[ZeroXVN Scanner] Existing JSON is invalid; preserved. Rename it before restarting."); return end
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
local canonical={}
local folders={"Accessories","Accessory","Cloak","Cloaks","Outfits","Shirt","Pants"}
local function scanTemplates()
    local root=RS:FindFirstChild("Assets")
    if not root then canonical={}; return end
    local names={}
    local templates={}
    local parents={root}
    for _,name in ipairs({"Customisation","Customization"}) do
        local folder=root:FindFirstChild(name)
        if folder then parents[#parents+1]=folder end
    end
    for _,parent in ipairs(parents) do
        for _,folder in ipairs(folders) do
            local f=parent:FindFirstChild(folder)
            if f then
                for _,model in ipairs(f:GetChildren()) do
                    if safeName(model.Name) and (model:IsA("Model") or model:IsA("Folder") or model:IsA("Accessory") or model:IsA("BasePart")) then
                        names[model.Name]=true; templates[#templates+1]=model
                    end
                end
            end
        end
    end
    -- Require an AOT:R cosmetic name already present in the known catalog.
    local recognized=false
    for _,row in ipairs(seeds) do if names[row.accessory] then recognized=true; break end end
    if not recognized then canonical={}; return end
    canonical=names
    for _,model in ipairs(templates) do
        if not running then return end
        local work=0
        for _,obj in ipairs(model:GetDescendants()) do
            if not running then return end
            if obj:IsA("Animation") then
                merge({accessory=model.Name,id=obj.AnimationId,evidence="template",length=0,speed=1},true)
            end
            work+=1
            if work%300==0 then task.wait() end
        end
    end
end
local function cosmeticName(obj,ch)
    local n=obj
    while n and n~=ch do
        if n.Name:lower():find("preview",1,true) then return nil end
        if canonical[n.Name] and (n:IsA("Model") or n:IsA("Accessory") or n:IsA("Folder") or n:IsA("BasePart")) then return n.Name end
        n=n.Parent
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
    local active={}
    for _,p in ipairs(Players:GetPlayers()) do
        if not running then break end
        local ch=p.Character
        if ch and ch.Parent then
            for _,obj in ipairs(ch:GetDescendants()) do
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
end
local function scanTracks()
    for animator,v in pairs(observed) do
        if animator.Parent then
            local ok,tracks=pcall(function() return animator:GetPlayingAnimationTracks() end)
            if ok then for _,track in ipairs(tracks) do capture(animator,track,v.name) end end
        end
    end
end
local keyConnection,assetConnection
local templatesDirty=true
local function stop()
    if not running then return end
    running=false
    if keyConnection then keyConnection:Disconnect() end
    if assetConnection then assetConnection:Disconnect() end
    for _,v in pairs(observed) do v.connection:Disconnect() end
    table.clear(observed)
    save()
    if global.ZeroXVN_OvernightStop==stop then global.ZeroXVN_OvernightStop=nil end
    print("[ZeroXVN Scanner] Stopped. Total:",#rows,"New:",newCount)
end
global.ZeroXVN_OvernightStop=stop
keyConnection=UIS.InputBegan:Connect(function(input)
    if input.KeyCode==Enum.KeyCode.F8 then stop() end
end)
assetConnection=RS.DescendantAdded:Connect(function(obj)
    if obj:IsA("Animation") or obj.Name=="Assets" or obj.Name=="Customisation" or obj.Name=="Customization" then templatesDirty=true end
end)
print("[ZeroXVN Scanner] Baseline:",#rows,"| F8 to stop | File:",FILE)
save()
task.spawn(function()
    local deadline=os.clock()+DURATION_HOURS*3600
    local nextTemplates,nextDiscovery,nextSave=0,0,0
    while running and os.clock()<deadline do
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
        if now>=nextSave then nextSave=now+SAVE_INTERVAL; save() end
        if #rows>=MAX_ROWS then warn("[ZeroXVN Scanner] Database limit reached"); break end
        task.wait(TRACK_INTERVAL)
    end
    stop()
end)
