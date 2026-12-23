-- ZeroXVN Hub | AOT:R V7.0 | local cosmetic visualization only.
-- Value snapshot: https://aotrevolution.com/values (visible indexed entries, checked 2026-12-22).
-- No live scraping. Partial Hub snapshot + optional labeled community estimates; unknown/O/C stay unpriced.
-- No remotes, inventory changes, combat changes or external loaders.
-- V7.0: full-weapon local attack trails; fit all displayed blade pieces and visible handle per hand.
-- Native hand Trail drives attack VFX when available; optional animation/input fallback is approximate.
-- No attack inputs sent, remote calls or damage changes. Native cosmetic transparency is temporarily suppressed locally.
-- V7.0: 44 observed animation IDs, named mount observations; Ulquiorra uses Bambietta mount.
-- Bambietta uses automatic mounting. Legacy Angel/Susanoo position presets are ignored.
-- V7.0: multi-wing equip, independent accessory editors, higher-contrast menu and stable root-local body auras.
-- Body aura volume is calibrated once per root, not recentered on animated poses.
-- V7.0: optional FPS & Weather tab with reversible local rendering preferences, cosmetic particle budget and FPS meter.
-- No native gameplay particles, fog, hitboxes, physics, network state, FPS unlocker or engine flags changed.
-- V7.0: responsive grouped top navigation, global cosmetic search, resizable window and embedded user-supplied launcher icon.
-- Toji pants foot preservation and earlier visual settings are retained.
-- Existing blade/aura controls, body aura, stock VFX suppression and contributor settings are retained.
-- Contributor scanning is OFF until explicitly enabled; nothing is uploaded.
-- Only authorized/available local models and normal animation loading; no server state edits.
-- Reuses the V6.0 configuration schema and path intentionally.
-- Preserves learned anchors and migrates legacy selection keys.
-- Animations are optional; no remote calls or permission bypass. Runtime untested.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = assert(Players.LocalPlayer, "Client context required")
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("LocalBladePreview_AOTR")
if old then old:Destroy() end
local oldOverlay = workspace:FindFirstChild("LocalBladePreview")
if oldOverlay then oldOverlay:Destroy() end
local assets = RS:WaitForChild("Assets", 10)
assert(assets, "Assets missing")
local categories = {"Blades", "Auras", "Outfits", "Shirts", "Pants", "Accessories", "ODM", "Canisters", "Cloaks"}
local clothingCats={Outfits=true,Shirts=true,Pants=true}
local folders = {Blades="Blades", Auras="Auras", Outfits="Outfits", Shirts="Shirt", Pants="Pants", Accessories="Accessories", ODM="3DMGs", Canisters="Cannisters", Cloaks="Cloak"}
-- The first paths are from the original scan. Extra paths are optional fallbacks.
local alternatePaths={
    Outfits={{"Customisation","Outfits"}},
    Shirts={{"Customisation","Shirt"}},
    Pants={{"Customisation","Pants"}},
    Accessories={{"Accessory"},{"Customisation","Accessory"},{"Customisation","Accessories"}},
    ODM={{"Customisation","3DMGs"}},
    Canisters={{"Customisation","Cannisters"}},
    Cloaks={{"Customisation","Cloak"}},
}
local function atPath(path)
    local node=assets
    for _,name in ipairs(path) do
        node=node and node:FindFirstChild(name)
        if not node then return nil end
    end
    return node
end
local function isTemplate(obj,cat)
    if cat=="Auras" and obj:IsA("Trail") then return true end
    if cat=="Blades" or cat=="Auras" then
        return obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") or obj:IsA("ParticleEmitter") or obj:IsA("Attachment")
    end
    return obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") or obj:IsA("Accessory") or obj:IsA("ParticleEmitter") or obj:IsA("Attachment")
end
local function catalog(cat)
    local entries,roots={},{}
    local function add(path,prefix,partial)
        local f=atPath(path)
        if not f then return end
        table.insert(roots,f)
        for _,obj in ipairs(f:GetChildren()) do
            if isTemplate(obj,cat) then
                local name=(prefix or "")..obj.Name
                if not entries[name] then entries[name]={object=obj,partial=partial==true,slot=partial and path[#path] or nil} end
            end
        end
    end
    add({folders[cat]})
    for _,path in ipairs(alternatePaths[cat] or {}) do
        local last=path[#path]
        add(path,nil,last=="Shirt" or last=="Pants")
    end
    if cat=="Shirts" or cat=="Pants" then
        add({"Outfits"},"Attire / ",true)
        add({"Customisation","Outfits"},"Attire / ",true)
    end
    return entries,roots
end
local function sourceFor(cat,name)
    local entries=catalog(cat)
    return entries[name]
end

local overlay = Instance.new("Folder")
overlay.Name = "LocalBladePreview"
overlay.Parent = workspace
local states = {}
for _,cat in ipairs(categories) do states[cat] = {records={}, hidden={}, selected=nil, message="Not selected"} end
local accessoryAnchor = "Auto"
local anchors = {"Auto", "Head", "UpperTorso", "LowerTorso", "LeftHand", "RightHand"}
local settings={autoSave=true,autoHide=false,sortByValue=true,hideOnStart=false,animateWings=true,animateAccessories=true,replaceWings=true,liveWingRoot=true,autoCapture=true,previewBeforeEquip=false,extraValues=true,showValues=true,attackAuraEffects=true,attackAuraFallback=true,hideOriginalBladeAura=true,contributionScanner=false}
-- Performance and environment preferences are independent of cosmetic loadouts.
-- All scene changes are opt-in and only affect local rendering.
local performance={
    options={shadows=false,postEffects=false,thumbnails=false,lightMenu=false,particles=1,hud=false,time="Original",sky="Original"},
    times={"Original","Dawn","Day","Sunset","Night"},
    hours={Dawn=6.5,Day=12,Sunset=18,Night=0},
    skies={"Original","Clear","Cloudy","Overcast"},
    clouds={Clear={Cover=.05,Density=.15},Cloudy={Cover=.65,Density=.45},Overcast={Cover=.94,Density=.65}},
    lighting=game:GetService("Lighting"),
    overrides={},fps=0,frames=0,seconds=0,nextSync=0,nextMenuCheck=0,nextThumbnail=0,failures=0
}
function performance.load(v)
    if type(v)~="table" then return end
    local o=performance.options
    for _,k in ipairs({"shadows","postEffects","thumbnails","lightMenu","hud"}) do
        if type(v[k])=="boolean" then o[k]=v[k] end
    end
    if table.find({1,.5,.25,0},v.particles) then o.particles=v.particles end
    if table.find(performance.times,v.time) then o.time=v.time end
    if table.find(performance.skies,v.sky) then o.sky=v.sky end
end
function performance.read(obj,prop)
    return pcall(function() return obj[prop] end)
end
-- Remember the latest unmodified value, rather than forcing a guessed default.
function performance.original(obj,prop,current)
    local row=performance.overrides[obj]
    local entry=row and row[prop]
    if entry and current==entry.applied then return entry.original end
    return current
end
function performance.write(obj,prop,value)
    local ok,current=performance.read(obj,prop)
    if not ok then performance.failures+=1; return end
    local row=performance.overrides[obj] or {}
    local entry=row[prop]
    local original=performance.original(obj,prop,current)
    if current~=value then
        local wrote=pcall(function() obj[prop]=value end)
        if not wrote then performance.failures+=1; return end
        local readBack,actual=performance.read(obj,prop)
        if not readBack then performance.failures+=1; return end
        row[prop]={original=original,applied=actual}
    elseif entry then
        row[prop]={original=original,applied=current}
    end
    if next(row)~=nil then performance.overrides[obj]=row end
end
function performance.restore(obj,prop,entry)
    if not obj.Parent then return end
    local ok,current=performance.read(obj,prop)
    if ok and current==entry.applied then
        local restored=pcall(function() obj[prop]=entry.original end)
        if not restored then performance.failures+=1 end
    end
end
function performance.restoreAll()
    for obj,row in pairs(performance.overrides) do
        for prop,entry in pairs(row) do performance.restore(obj,prop,entry) end
    end
    table.clear(performance.overrides)
    if performance.ownClouds then
        performance.ownClouds:Destroy(); performance.ownClouds=nil
    end
end
function performance.sync()
    local o=performance.options
    local wanted={}
    performance.failures=0
    local function want(obj,prop,value)
        if not obj or not obj.Parent then return end
        local row=wanted[obj] or {}
        row[prop]=value; wanted[obj]=row
    end
    if o.shadows then want(performance.lighting,"GlobalShadows",false) end
    if o.postEffects then
        -- Limit to decorative bloom and sun rays. Do not suppress fog, blur,
        -- color corrections, damage overlays or other native gameplay VFX.
        local function decorativeEffects(parent)
            if not parent then return end
            for _,obj in ipairs(parent:GetChildren()) do
                if obj:IsA("BloomEffect") or obj:IsA("SunRaysEffect") then
                    want(obj,"Enabled",false)
                end
            end
        end
        decorativeEffects(performance.lighting)
        decorativeEffects(workspace.CurrentCamera)
    end
    if o.time~="Original" then
        want(performance.lighting,"ClockTime",performance.hours[o.time])
    end
    local cloudPreset=performance.clouds[o.sky]
    if cloudPreset then
        local terrain=workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            local clouds=nil
            for _,obj in ipairs(terrain:GetChildren()) do
                if obj:IsA("Clouds") and obj~=performance.ownClouds then clouds=obj; break end
            end
            if clouds then
                if performance.ownClouds then
                    performance.ownClouds:Destroy(); performance.ownClouds=nil
                end
            else
                if not performance.ownClouds or not performance.ownClouds.Parent then
                    local ok,created=pcall(function()
                        local obj=Instance.new("Clouds")
                        obj.Name="Preview_LocalWeatherClouds"
                        obj.Parent=terrain
                        return obj
                    end)
                    if ok then performance.ownClouds=created else performance.failures+=1 end
                end
                clouds=performance.ownClouds
            end
            if clouds then
                want(clouds,"Enabled",true)
                want(clouds,"Cover",cloudPreset.Cover)
                want(clouds,"Density",cloudPreset.Density)
            end
        else performance.failures+=1 end
    elseif performance.ownClouds then
        performance.ownClouds:Destroy(); performance.ownClouds=nil
    end
    if o.particles<1 then
        -- Only the previews created by this script; never the actual character,
        -- NPCs, map or attack-indicator emitters.
        for _,obj in ipairs(overlay:GetDescendants()) do
            if obj:IsA("ParticleEmitter") then
                local ok,current=performance.read(obj,"Rate")
                if ok then
                    local base=performance.original(obj,"Rate",current)
                    want(obj,"Rate",math.clamp(base*o.particles,0,1000))
                end
            end
        end
    end
    for obj,row in pairs(performance.overrides) do
        for prop,entry in pairs(row) do
            if not wanted[obj] or wanted[obj][prop]==nil then
                performance.restore(obj,prop,entry)
                row[prop]=nil
            end
        end
        if next(row)==nil then performance.overrides[obj]=nil end
    end
    for obj,row in pairs(wanted) do
        for prop,value in pairs(row) do performance.write(obj,prop,value) end
    end
end
function performance.apply()
    local ok=pcall(performance.sync)
    if not ok then performance.failures+=1 end
    performance.nextSync=os.clock()+1
end
function performance.tick(dt)
    if type(dt)=="number" and dt>0 and dt<math.huge then
        performance.frames+=1
        performance.seconds+=dt
        if performance.seconds>=.5 then
            performance.fps=math.round(performance.frames/performance.seconds)
            performance.frames=0; performance.seconds=0
            if performance.hud then performance.hud.Text="FPS: "..tostring(performance.fps) end
        end
    end
    if performance.hud then performance.hud.Visible=performance.options.hud end
    local o=performance.options
    if os.clock()>=performance.nextSync and (o.shadows or o.postEffects or o.time~="Original" or o.sky~="Original" or o.particles<1 or next(performance.overrides)) then
        performance.apply()
    end
end
function performance.preset(mode)
    local o=performance.options
    o.shadows=mode=="Maximum"
    o.postEffects=mode~="Original"
    o.thumbnails=mode~="Original"
    o.lightMenu=mode~="Original"
    o.particles=mode=="Maximum" and .25 or (mode=="Balanced" and .5 or 1)
    performance.apply()
end
local contribution={running=false,status="Local collection disabled"}
local profiles={}
local legacyConfigPath="AOTR_CosmeticLab_v5_"..tostring(player.UserId)..".json"
local v54ConfigPath="AOTR_CosmeticLab_v5_4_"..tostring(player.UserId)..".json"
local v55ConfigPath="AOTR_CosmeticLab_v5_5_"..tostring(player.UserId)..".json"
local v56ConfigPath="AOTR_CosmeticLab_v5_6_"..tostring(player.UserId)..".json"
local previousConfigPath="AOTR_CosmeticLab_v5_7_"..tostring(player.UserId)..".json"
local v58ConfigPath="AOTR_CosmeticLab_v5_8_"..tostring(player.UserId)..".json"
local v59ConfigPath="AOTR_CosmeticLab_v5_9_"..tostring(player.UserId)..".json"
local configPath="AOTR_CosmeticLab_v6_0_"..tostring(player.UserId)..".json"
local canPersist=type(readfile)=="function" and type(writefile)=="function"
local storageStatus=canPersist and "Not saved" or "Session only: storage unavailable"
local savedPosition=nil
local savedSize=nil
local clothingScale=1.04
local wingAdjustments={} -- optional corrections, keyed by model name
local anchorMemory={}
local wingPresets={}
local requiredWings={ ["Bambietta's Wings"]=true,["Ulquiorra's Wings"]=true }
local presetWings={} -- obsolete presets are never loaded or displayed
local presetOffsets={}
local bladeFit={adjustments={},side="Both",expanded=false}
bladeFit.bounds={
    scale={.25,4,1,.1},x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1},
    pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15}
}
function bladeFit.sanitize(v)
    local out={}
    for key,b in pairs(bladeFit.bounds) do
        local n=type(v)=="table" and v[key] or nil
        if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end
        out[key]=math.clamp(n,b[1],b[2])
    end
    return out
end
function bladeFit.get(name,side)
    local row=bladeFit.adjustments[name]
    return bladeFit.sanitize(row and row[side])
end
function bladeFit.change(name,key,sign)
    local row=bladeFit.adjustments[name] or {}
    local b=bladeFit.bounds[key]
    if not b then return end
    for _,side in ipairs(bladeFit.side=="Both" and {"Left","Right"} or {bladeFit.side}) do
        local v=bladeFit.get(name,side)
        v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2])
        row[side]=v
    end
    bladeFit.adjustments[name]=row
end
function bladeFit.reset(name)
    if bladeFit.side=="Both" then bladeFit.adjustments[name]=nil
    else
        local row=bladeFit.adjustments[name]
        if row then row[bladeFit.side]=nil; if next(row)==nil then bladeFit.adjustments[name]=nil end end
    end
end
local auraFit={adjustments={},side="Both",expanded=false,originals={},nextOriginalScan=0,bodyMountCache=setmetatable({},{__mode="k"})}
auraFit.bounds={
    scale={.25,4,1,.1},particle={.1,4,1,.1},rate={0,3,1,.1},
    x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1},
    pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15},
    trailSpan={.25,3,1,.1},trailTime={.25,3,1,.1}
}
function auraFit.isBody(name)
    local n=tostring(name or ""):lower():gsub("[^%a]","")
    return n:find("ultrainst",1,true)~=nil
end
function auraFit.sanitize(v)
    local out={}
    for key,b in pairs(auraFit.bounds) do
        local n=type(v)=="table" and v[key] or nil
        if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end
        out[key]=math.clamp(n,b[1],b[2])
    end
    return out
end
function auraFit.get(name,side)
    local row=auraFit.adjustments[name]
    return auraFit.sanitize(row and row[side])
end
function auraFit.change(name,key,sign)
    local row=auraFit.adjustments[name] or {}
    local b=auraFit.bounds[key]
    if not b then return end
    local sides=auraFit.isBody(name) and {"Body"} or (auraFit.side=="Both" and {"Left","Right"} or {auraFit.side})
    for _,side in ipairs(sides) do
        local v=auraFit.get(name,side)
        v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2])
        row[side]=v
    end
    auraFit.adjustments[name]=row
end
function auraFit.reset(name)
    local row=auraFit.adjustments[name]
    if not row then return end
    if auraFit.isBody(name) then row.Body=nil
    elseif auraFit.side=="Both" then row.Left=nil; row.Right=nil
    else row[auraFit.side]=nil end
    if next(row)==nil then auraFit.adjustments[name]=nil end
end
-- Category + catalog name avoids mixing variants or separately equipped accessories.
local cosmeticFit={adjustments={},expanded={},focus={},accessoryExpanded={},supported={
    Outfits=true,Shirts=true,Pants=true,Accessories=true,ODM=true,Canisters=true,Cloaks=true
}}
cosmeticFit.bounds={
    scale={.25,4,1,.1},x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1},
    pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15}
}
function cosmeticFit.sanitize(v)
    local out={}
    for key,b in pairs(cosmeticFit.bounds) do
        local n=type(v)=="table" and v[key] or nil
        if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end
        out[key]=math.clamp(n,b[1],b[2])
    end
    return out
end
function cosmeticFit.get(cat,name)
    local row=cosmeticFit.adjustments[cat]
    return cosmeticFit.sanitize(row and row[name])
end
function cosmeticFit.change(cat,name,key,sign)
    local b=cosmeticFit.bounds[key]
    if not cosmeticFit.supported[cat] or type(name)~="string" or not b then return end
    local row=cosmeticFit.adjustments[cat] or {}
    local v=cosmeticFit.get(cat,name)
    v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2])
    row[name]=v
    cosmeticFit.adjustments[cat]=row
end
function cosmeticFit.reset(cat,name)
    local row=cosmeticFit.adjustments[cat]
    if row then row[name]=nil; if next(row)==nil then cosmeticFit.adjustments[cat]=nil end end
end
function cosmeticFit.transform(cf,adj)
    return CFrame.new(adj.x,adj.y,adj.z)
        *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll))
        *CFrame.new(cf.Position*adj.scale)*cf.Rotation
end
function cosmeticFit.neutral(adj)
    return adj.scale==1 and adj.x==0 and adj.y==0 and adj.z==0
        and adj.pitch==0 and adj.yaw==0 and adj.roll==0
end
function cosmeticFit.keepFeet(source,cat)
    return (cat=="Pants" or cat=="Outfits") and source.Name:lower():find("toji",1,true)~=nil
end
-- Match named feet/shoes even when they are nested under a lower-leg group.
function cosmeticFit.footSide(obj,root)
    while obj and obj~=root do
        local n=obj.Name:lower():gsub("[^%a]","")
        if n:match("^leftfoot") or n:match("^leftshoe") or n:match("^leftboot") or n:match("^lfoot") then return "LeftFoot" end
        if n:match("^rightfoot") or n:match("^rightshoe") or n:match("^rightboot") or n:match("^rfoot") then return "RightFoot" end
        obj=obj.Parent
    end
end
local function validAnchor(v)
    if type(v)~="table" or type(v.body)~="string" or #v.body>60 or type(v.root)~="string" or #v.root>300 then return false end
    if type(v.cf)~="table" or #v.cf~=12 or type(v.size)~="table" or #v.size~=3 then return false end
    for i,n in ipairs(v.cf) do
        if type(n)~="number" or n~=n or math.abs(n)>(i<=3 and 100 or 1.001) then return false end
    end
    for _,n in ipairs(v.size) do if type(n)~="number" or n~=n or n<=0 or n>100 then return false end end
    return true
end
local function accessoryList(value)
    local result={}
    local seen={}
    local items=type(value)=="table" and value or {value}
    for _,name in ipairs(items) do
        if type(name)=="string" and #name<=200 and not seen[name] then
            seen[name]=true
            table.insert(result,name)
        end
    end
    return result
end
local legacyCategories={Blades="Espadas",Outfits="Ropa",Shirts="Playeras",Pants="Pantalones",Accessories="Accesorios",Canisters="Cartucheras",Cloaks="Capas"}
local function validSelection(t)
    local out={}
    if type(t)=="table" then
        for _,cat in ipairs(categories) do
            local value=t[cat] or (legacyCategories[cat] and t[legacyCategories[cat]])
            if cat=="Accessories" then
                local items=accessoryList(value)
                if #items>0 then out[cat]=items end
            elseif type(value)=="string" and #value<=200 then out[cat]=value end
        end
        -- Migrate the single clothing selection from V5.2.
        if out.Outfits then
            local shirt=out.Outfits:match("^Shirt / (.+)$")
            local pants=out.Outfits:match("^Pants / (.+)$")
            if shirt then out.Shirts=out.Shirts or shirt; out.Outfits=nil end
            if pants then out.Pants=out.Pants or pants; out.Outfits=nil end
        end
        if out.Shirts or out.Pants then out.Outfits=nil end
    end
    return out
end
local initialSelection={}
if canPersist then
    local ok,raw=pcall(readfile,configPath)
    if not ok then ok,raw=pcall(readfile,v59ConfigPath) end
    if not ok then ok,raw=pcall(readfile,v58ConfigPath) end
    if not ok then ok,raw=pcall(readfile,previousConfigPath) end
    if not ok then ok,raw=pcall(readfile,v56ConfigPath) end
    if not ok then ok,raw=pcall(readfile,v55ConfigPath) end
    if not ok then ok,raw=pcall(readfile,v54ConfigPath) end
    if not ok then ok,raw=pcall(readfile,legacyConfigPath) end
    if ok then
        local decoded,data=pcall(function() return HttpService:JSONDecode(raw) end)
        if decoded and type(data)=="table" then
            if type(data.settings)=="table" then
                for k,v in pairs(settings) do if type(data.settings[k])=="boolean" then settings[k]=data.settings[k] end end
            end
            performance.load(data.performance)
            if data.version~=6.0 and data.version~=5.9 then settings.previewBeforeEquip=false end
            if data.version~=6.0 and data.version~=5.9 and data.version~=5.8 and data.version~=5.7 and data.version~=5.6 then settings.sortByValue=true end
            if type(data.anchorMemory)=="table" then
                for k,v in pairs(data.anchorMemory) do
                    if type(k)=="string" and #k<=400 and validAnchor(v) then
                        local prefix,suffix=k:match("^([^|]+)(|.*)$")
                        for english,legacy in pairs(legacyCategories) do if prefix==legacy then prefix=english; break end end
                        anchorMemory[prefix and (prefix..suffix) or k]=v
                    end
                end
            end
            initialSelection=validSelection(data.selected)
            if type(data.clothingScale)=="number" then clothingScale=math.clamp(data.clothingScale,.9,1.25) end
            -- Do not migrate global offsets: they cause incorrect placement of other models.
            if type(data.wingAdjustments)=="table" then
                for name,v in pairs(data.wingAdjustments) do
                    if type(name)=="string" and #name<=200 and type(v)=="table" then
                        local function number(k,lo,hi)
                            local n=v[k]; return type(n)=="number" and math.clamp(n,lo,hi) or 0
                        end
                        wingAdjustments[name]={height=number("height",-8,8),depth=number("depth",-5,5),yaw=number("yaw",-180,180),pitch=number("pitch",-180,180)}
                    end
                end
            end
            if type(data.bladeAdjustments)=="table" then
                for name,v in pairs(data.bladeAdjustments) do
                    if type(name)=="string" and #name<=200 and type(v)=="table" then
                        bladeFit.adjustments[name]={Left=bladeFit.sanitize(v.Left),Right=bladeFit.sanitize(v.Right)}
                    end
                end
            end
            if type(data.auraAdjustments)=="table" then
                for name,v in pairs(data.auraAdjustments) do
                    if type(name)=="string" and #name<=200 and type(v)=="table" then
                        auraFit.adjustments[name]={Left=auraFit.sanitize(v.Left),Right=auraFit.sanitize(v.Right),Body=auraFit.sanitize(v.Body)}
                    end
                end
            end
            if type(data.cosmeticAdjustments)=="table" then
                for cat,row in pairs(data.cosmeticAdjustments) do
                    if cosmeticFit.supported[cat] and type(row)=="table" then
                        local out={}
                        for name,v in pairs(row) do
                            if type(name)=="string" and #name<=200 and type(v)=="table" then
                                out[name]=cosmeticFit.sanitize(v)
                            end
                        end
                        cosmeticFit.adjustments[cat]=out
                    end
                end
            end
            if type(data.wingPresets)=="table" then
                for name,mode in pairs(data.wingPresets) do
                    if presetWings[name] and presetOffsets[mode] then wingPresets[name]=mode end
                end
            end
            if table.find(anchors,data.anchor) then accessoryAnchor=data.anchor end
            if type(data.profiles)=="table" then
                for i=1,3 do
                    local item=data.profiles[tostring(i)]
                    if type(item)=="table" then profiles[tostring(i)]={selected=validSelection(item.selected),anchor=table.find(anchors,item.anchor) and item.anchor or "Auto"} end
                end
            end
            if type(data.position)=="table" and type(data.position.x)=="number" and type(data.position.y)=="number"
                and data.position.x==data.position.x and data.position.y==data.position.y
                and math.abs(data.position.x)<100000 and math.abs(data.position.y)<100000 then savedPosition=data.position end
            if type(data.windowSize)=="table" and type(data.windowSize.w)=="number" and type(data.windowSize.h)=="number"
                and data.windowSize.w==data.windowSize.w and data.windowSize.h==data.windowSize.h then
                savedSize={w=math.clamp(data.windowSize.w,520,2000),h=math.clamp(data.windowSize.h,420,1600)}
            end
            storageStatus="Settings loaded"
        else storageStatus="Invalid file; using defaults" end
    end
end
local function snapshot()
    local out={}
    for _,cat in ipairs(categories) do
        local selection=states[cat].selected
        out[cat]=type(selection)=="table" and table.clone(selection) or selection
    end
    return out
end
local function saveConfig(force)
    if not force and not settings.autoSave then return end
    if not canPersist then storageStatus="Session only: storage unavailable"; return end
    local ok,err=pcall(function()
        writefile(configPath,HttpService:JSONEncode({version=6.0,anchorMemory=anchorMemory,settings=settings,selected=snapshot(),profiles=profiles,anchor=accessoryAnchor,position=savedPosition,windowSize=savedSize,clothingScale=clothingScale,wingAdjustments=wingAdjustments,wingPresets=wingPresets,bladeAdjustments=bladeFit.adjustments,auraAdjustments=auraFit.adjustments,cosmeticAdjustments=cosmeticFit.adjustments,performance=performance.options}))
    end)
    storageStatus=ok and "Settings saved" or ("Save error: "..tostring(err))
end
local closed = false
local connections = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections,c)
    return c
end
local hiddenOwners={}
local function clear(cat)
    local s = states[cat]
    if cat=="Auras" and auraFit.restoreOriginal then auraFit.restoreOriginal() end
    for p in pairs(s.hidden) do
        local h=hiddenOwners[p]
        if h then
            h.owners[cat]=nil
            if next(h.owners)==nil then
                if p.Parent then p.LocalTransparencyModifier=h.original end
                hiddenOwners[p]=nil
            end
        end
    end
    for _,r in ipairs(s.records) do
        if r.track then pcall(function() r.track:Stop(0); r.track:Destroy() end) end
        r.visual:Destroy()
    end
    table.clear(s.hidden)
    table.clear(s.records)
    s.rig = nil
    s.character = nil
    s.missing=nil
    s.attackHands=nil
    s.visualByTarget=nil
    s.buildItem=nil
    s.itemErrors=nil
end
local function reset(cat)
    clear(cat)
    states[cat].selected = nil
    states[cat].retry=false
    states[cat].message = "Original restored"
end
local function hide(cat,p)
    local h = states[cat].hidden
    if not hiddenOwners[p] then
        hiddenOwners[p]={original=p.LocalTransparencyModifier,owners={}}
    end
    hiddenOwners[p].owners[cat]=true
    h[p]=true
    p.LocalTransparencyModifier = 1
end
local function getRig()
    local ch = player.Character
    return ch and ch:FindFirstChild("Rig_"..player.Name)
end
local function getPart(root,name)
    if not root then return nil end
    if root:IsA("BasePart") and (not name or root.Name==name) then return root end
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and (not name or p.Name==name) then return p end
    end
end
local function namedModel(root,name)
    if not root then return nil end
    for _,m in ipairs(root:GetChildren()) do
        if m.Name==name and (m:IsA("Model") or m:IsA("Folder")) then return m end
    end
end
local function hand(rig,side)
    return namedModel(namedModel(rig,side.."Blade"),side.."Hand") or namedModel(rig,side.."Hand")
end
local function parts(root)
    local result = {}
    if root:IsA("BasePart") then table.insert(result,root) end
    for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") then table.insert(result,p) end end
    return result
end
local function cleanClone(p)
    local v = p:Clone()
    if not v then return nil end
    for _,child in ipairs(v:GetChildren()) do
        if not (child:IsA("SurfaceAppearance") or child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end
    end
    v.Anchored = true
    v.CanCollide = false
    v.CanTouch = false
    v.CanQuery = false
    v.CastShadow = false
    v.LocalTransparencyModifier = 0
    return v
end
local function addRecord(cat,v,target,offset,followTransparency,baseTransparency)
    v.CFrame = target.CFrame * offset
    v.Parent = overlay
    table.insert(states[cat].records,{visual=v,target=target,offset=offset,follow=followTransparency,base=baseTransparency or 0})
end
local function copyVisual(cat,source,target,offset,replace,follow)
    local v = cleanClone(source)
    if not v then return false end
    v.Name = "Preview_"..cat.."_"..source.Name
    if follow then v.Transparency = target.Transparency end
    addRecord(cat,v,target,offset,follow,v.Transparency)
    if replace then hide(cat,target) end
    return true
end
-- Resolve a grip in the model's own coordinates, without changing the real hand.
function bladeFit.namedGrip(model,side)
    for _,name in ipairs({side.."GripAttachment","GripAttachment","LeftGripAttachment","RightGripAttachment","Grip"}) do
        local match=nil
        for _,o in ipairs(model:GetDescendants()) do
            if o:IsA("Attachment") and o.Name==name and o.Parent and o.Parent:IsA("BasePart") then
                if match then match=nil; break end
                match=o
            end
        end
        if match then return match.WorldCFrame end
    end
end
function bladeFit.grips(sourceModel,targetModel,side,name)
    local gripS=bladeFit.namedGrip(sourceModel,side)
    local gripT=bladeFit.namedGrip(targetModel,side)
    if gripS and gripT then return gripS,gripT,"Matching grip attachments" end
    local sh=getPart(sourceModel,"Handle")
    local th=getPart(targetModel,"Handle")
    local lower=name:lower()
    local special=lower:find("kazeshini",1,true)~=nil or lower:find("kazenishi",1,true)~=nil
    -- Kazeshini has unusual geometry. Prefer the real handle to a blade center
    -- when both templates contain a handle. Do not invent a fixed angle.
    if special and sh and th then return sh.CFrame,th.CFrame,"Kazeshini handle alignment" end
    local sa=getPart(sourceModel,side.."Hand") or getPart(sourceModel,"LeftHand") or getPart(sourceModel,"RightHand")
    local ta=getPart(targetModel,side.."Hand") or getPart(targetModel,side=="Left" and "RightHand" or "LeftHand")
    if sa and ta then return sa.CFrame,ta.CFrame,"Hand anchor" end
    if sh and th then return sh.CFrame,th.CFrame,"Handle alignment" end
    if gripS and th then return gripS,gripT or th.CFrame,"Grip to handle (estimated)" end
    if sh and gripT then return sh.CFrame,gripT,"Handle to grip (estimated)" end
    -- If the source lacks a matching grip, keep the corresponding live part's
    -- rest position and scale around the nearest available hand/handle.
    return nil,(ta or th) and (ta or th).CFrame or nil,"Original-piece fallback (adjustable)"
end
function bladeFit.transform(relative,v)
    return CFrame.new(v.x,v.y,v.z)
        *CFrame.Angles(math.rad(v.pitch),math.rad(v.yaw),math.rad(v.roll))
        *CFrame.new(relative.Position*v.scale)*relative.Rotation
end
function bladeFit.rendered(target)
    local map=states.Blades.visualByTarget
    local visual=map and map[target]
    if visual and visual.Parent then return visual end
    return target
end
local function buildBlades(source,rig)
    local sState=states.Blades
    sState.visualByTarget={}
    for _,side in ipairs({"Left","Right"}) do
        local t=hand(rig,side)
        local s=namedModel(source,side.."Hand") or namedModel(source,"LeftHand") or namedModel(source,"RightHand")
        if t and s then
            local sourceGrip,targetGrip,method=bladeFit.grips(s,t,side,source.Name)
            local adj=bladeFit.get(source.Name,side)
            for _,p in ipairs(parts(t)) do
                if p.Name:match("^Blade_%d+$") or p.Name=="Handle" then
                    local template=getPart(s,p.Name)
                    if template then
                        local pivot=targetGrip or p.CFrame
                        local rel=sourceGrip and sourceGrip:ToObjectSpace(template.CFrame) or pivot:ToObjectSpace(p.CFrame)
                        local world=pivot*bladeFit.transform(rel,adj)
                        if copyVisual("Blades",template,p,p.CFrame:ToObjectSpace(world),true,true) then
                            local r=sState.records[#sState.records]
                            r.visual.Size=template.Size*adj.scale
                            local mesh=r.visual:FindFirstChildOfClass("SpecialMesh")
                            if mesh and mesh.MeshType==Enum.MeshType.FileMesh then
                                mesh.Scale=mesh.Scale*adj.scale
                                mesh.Offset=mesh.Offset*adj.scale
                            end
                            r.side=side
                            r.gripMethod=method
                            sState.visualByTarget[p]=r.visual
                        end
                    end
                end
            end
        end
    end
end
local bodyNames = {Head=true,UpperTorso=true,LowerTorso=true,LeftHand=true,RightHand=true,LeftUpperArm=true,RightUpperArm=true,LeftLowerArm=true,RightLowerArm=true,LeftUpperLeg=true,RightUpperLeg=true,LeftLowerLeg=true,RightLowerLeg=true,LeftFoot=true,RightFoot=true,Torso=true}
local lowerBody={LowerTorso=true,LeftUpperLeg=true,RightUpperLeg=true,LeftLowerLeg=true,RightLowerLeg=true,LeftFoot=true,RightFoot=true}
local function bodyAllowed(cat,name)
    if cat=="Shirts" then return not lowerBody[name] end
    if cat=="Pants" then return lowerBody[name]==true end
    return true
end
local function bodyGroups(source,ch,cat)
    local count,seen,covered=0,{},{}
    local keepFeet=cosmeticFit.keepFeet(source,cat)
    local groups=source:GetDescendants()
    table.insert(groups,1,source)
    for _,g in ipairs(groups) do
        if (g:IsA("Model") or g:IsA("Folder")) and bodyNames[g.Name] and bodyAllowed(cat,g.Name)
            and not (keepFeet and cosmeticFit.footSide(g,source)) then
            local a=g:FindFirstChild(g.Name)
            if not a or not a:IsA("BasePart") then a=getPart(g,g.Name) end
            if not a and g:IsA("Model") then a=g.PrimaryPart end
            local t=ch:FindFirstChild(g.Name)
            if a and t and t:IsA("BasePart") then
                local ratio=Vector3.new(1,1,1)
                if clothingCats[cat] then
                    ratio=Vector3.new(math.clamp(t.Size.X/math.max(a.Size.X,.01),.65,1.6),math.clamp(t.Size.Y/math.max(a.Size.Y,.01),.65,1.6),math.clamp(t.Size.Z/math.max(a.Size.Z,.01),.65,1.6))*clothingScale
                end
                for _,p in ipairs(parts(g)) do
                    local isVisualAnchor=clothingCats[cat] and p==a and (p:FindFirstChildOfClass("SurfaceAppearance") or p:FindFirstChildOfClass("Decal") or (p:IsA("MeshPart") and p.TextureID~=""))
                    if (p~=a or isVisualAnchor) and p.Transparency<1 and not seen[p]
                        and not (keepFeet and cosmeticFit.footSide(p,source)) then
                        local cf=a.CFrame:ToObjectSpace(p.CFrame)
                        local offset=CFrame.new(cf.Position*ratio)*cf.Rotation
                        if copyVisual(cat,p,t,offset,false,false) then
                            local r=states[cat].records[#states[cat].records]
                            if clothingCats[cat] then
                                r.visual.Size=p.Size*ratio
                                local mesh=r.visual:FindFirstChildOfClass("SpecialMesh")
                                if mesh and mesh.MeshType==Enum.MeshType.FileMesh then mesh.Scale=mesh.Scale*ratio end
                            end
                            seen[p]=true; count+=1; covered[g.Name]=true
                        end
                    end
                end
            end
        end
    end
    return count,covered
end
local function normalized(name)
    return (name:lower():gsub("'s attire$",""):gsub("_shirt$",""):gsub("_pants$",""):gsub(" shirt$",""):gsub(" pants$",""))
end
-- Toji's pants do not need to replace the existing foot geometry.
-- If the original foot is already transparent and no outfit foot is visible,
-- clone only a real available body foot mesh; never expose helper hitboxes.
function cosmeticFit.ensureFeet(ch,cat,known)
    for _,name in ipairs({"LeftFoot","RightFoot"}) do
        local foot=ch:FindFirstChild(name)
        if foot and foot:IsA("BasePart") then
            local function visible(p)
                return p:IsA("BasePart") and p.Transparency<.99 and p.LocalTransparencyModifier<.99
                    and math.min(p.Size.X,p.Size.Y,p.Size.Z)>.03
            end
            local found=visible(foot)
            if not found then
                for _,m in ipairs(ch:GetChildren()) do
                    if (m:IsA("Model") or m:IsA("Accessory")) and known[normalized(m.Name)] then
                        for _,p in ipairs(parts(m)) do
                            if cosmeticFit.footSide(p,m)==name and visible(p) then found=true; break end
                        end
                    end
                    if found then break end
                end
            end
            local mesh=foot:FindFirstChildOfClass("SpecialMesh")
            local actualMesh=(foot:IsA("MeshPart") and foot.MeshId~="") or (mesh and mesh.MeshType==Enum.MeshType.FileMesh and mesh.MeshId~="")
            if not found and actualMesh then
                local v=cleanClone(foot)
                if v then
                    v.Name="Preview_Preserved_"..name
                    v.Transparency=0; v.LocalTransparencyModifier=0
                    addRecord(cat,v,foot,CFrame.new(),false,0)
                    local r=states[cat].records[#states[cat].records]
                    r.keepUnadjusted=true
                    r.preservedFoot=true
                end
            elseif not found then
                warn("[V7.0 Toji] No visible foot mesh available for",name)
            end
        end
    end
end
local function hideOutfit(ch,covered,cat,keepFeet)
    local known={}
    for clothingCat in pairs(clothingCats) do
        for _,entry in pairs(catalog(clothingCat)) do known[normalized(entry.object.Name)]=true end
    end
    for _,m in ipairs(ch:GetChildren()) do
        if m:IsA("Model") and known[normalized(m.Name)] then
            for _,g in ipairs(m:GetChildren()) do
                if covered[g.Name] and (g:IsA("Model") or g:IsA("Folder") or g:IsA("BasePart")) then
                    for _,p in ipairs(parts(g)) do
                        if not (keepFeet and cosmeticFit.footSide(p,m)) then hide(cat,p) end
                    end
                end
            end
        end
    end
    if keepFeet then cosmeticFit.ensureFeet(ch,cat,known) end
end
local function isWings(name)
    name=name:lower()
    return name:find("wing",1,true)~=nil or name:find("alas",1,true)~=nil
end
local function findWingRoot(model)
    local root=getPart(model,"RootPart") or getPart(model,"Root")
    if root then return root end
    local counts={}
    for _,j in ipairs(model:GetDescendants()) do
        if j:IsA("Motor6D") and j.Part0 and j.Part0:IsDescendantOf(model) then
            counts[j.Part0]=(counts[j.Part0] or 0)+1
        end
    end
    local best,n=nil,0
    for p,count in pairs(counts) do if count>n then best,n=p,count end end
    if best then return best end
    if model:IsA("Model") and model.PrimaryPart then return model.PrimaryPart end
    return nil
end
local function wingRootOnCharacter(ch,name)
    for _,obj in ipairs(ch:GetDescendants()) do
        if obj.Name==name and (obj:IsA("Model") or obj:IsA("Accessory")) then
            local root=findWingRoot(obj) or getPart(obj)
            if root then return root,obj end
        end
    end
end

-- Resolve bind-pose geometry using internal joint frames. Template CFrames can
-- differ from the positions that the joints impose after the clone is unanchored.
local function wingRestFrames(model,root)
    local graph,relative={},{}
    local all=parts(model)
    for _,p in ipairs(all) do graph[p]={} end
    for _,j in ipairs(model:GetDescendants()) do
        if (j:IsA("JointInstance") or j:IsA("WeldConstraint")) and graph[j.Part0] and graph[j.Part1] then
            local a,b=j.Part0,j.Part1
            local delta=j:IsA("JointInstance") and j.C0*j.C1:Inverse() or a.CFrame:ToObjectSpace(b.CFrame)
            table.insert(graph[a],{part=b,cf=delta})
            table.insert(graph[b],{part=a,cf=delta:Inverse()})
        end
    end
    local function visit(p,cf)
        if relative[p] then return end
        relative[p]=cf
        for _,edge in ipairs(graph[p]) do visit(edge.part,cf*edge.cf) end
    end
    visit(root,CFrame.new())
    for _,p in ipairs(all) do
        if not relative[p] then visit(p,root.CFrame:ToObjectSpace(p.CFrame)) end
    end
    return relative
end
local function wingOffset(source,root,torso,reference,rest)
    if reference then return torso.CFrame:ToObjectSpace(reference.CFrame),"Same-model reference" end
    for _,j in ipairs(source:GetDescendants()) do
        if j:IsA("JointInstance") then
            if j.Part1==root and j.Part0 and (j.Part0.Name=="UpperTorso" or j.Part0.Name=="Torso") and not j.Part0:IsDescendantOf(source) then
                return j.C0*j.C1:Inverse(),"Original joint"
            elseif j.Part0==root and j.Part1 and (j.Part1.Name=="UpperTorso" or j.Part1.Name=="Torso") and not j.Part1:IsDescendantOf(source) then
                return j.C1*j.C0:Inverse(),"Original reversed joint"
            end
        end
    end
    if source.Name:lower()=="susanoo's wings" and root.Name=="RootPart" then
        return CFrame.new(0,-3,0),"Measured Susanoo mount"
    end
    -- A named back attachment is stronger evidence than a geometric estimate.
    for _,att in ipairs(root:GetChildren()) do
        if att.ClassName=="Attachment" then
            local name=att.Name:lower()
            local target=torso:FindFirstChild(att.Name)
            if target and target.ClassName=="Attachment" and name:find("back",1,true) then
                return target.CFrame*att.CFrame:Inverse(),"Back attachment"
            end
        end
    end
    -- Some templates retain the attachment weld but not the torso endpoint.
    -- Only use a recognizable root weld with a nontrivial offset; never an internal motor.
    for _,j in ipairs(root:GetChildren()) do
        if j:IsA("Weld") and not j.Part0 and (j.Part1==root or not j.Part1)
            and (j.Name=="W" or j.Name:lower():find("back",1,true)) then
            local cf=j.C0*j.C1:Inverse()
            if cf.Position.Magnitude>.001 and cf.Position.Magnitude<20 then
                return cf,"Template weld (inferred)"
            end
        end
    end
    -- Estimate using the bounding boxes in the articulated rest pose.
    -- Align horizontal center, vertical center and front face to the back.
    local lo=Vector3.new(math.huge,math.huge,math.huge)
    local hi=Vector3.new(-math.huge,-math.huge,-math.huge)
    local count=0
    for p,cf in pairs(rest) do
        local helper=p==root and not p:IsA("MeshPart") and (p.Name=="RootPart" or p.Name=="Root")
        if p.Transparency<.99 and not helper then
            local half=p.Size*.5
            for _,x in ipairs({-1,1}) do
                for _,y in ipairs({-1,1}) do
                    for _,z in ipairs({-1,1}) do
                        local q=cf:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z))
                        lo=Vector3.new(math.min(lo.X,q.X),math.min(lo.Y,q.Y),math.min(lo.Z,q.Z))
                        hi=Vector3.new(math.max(hi.X,q.X),math.max(hi.Y,q.Y),math.max(hi.Z,q.Z))
                    end
                end
            end
            count+=1
        end
    end
    if count==0 then return CFrame.new(0,.5,torso.Size.Z/2+.15),"No visible geometry" end
    return CFrame.new(-(lo.X+hi.X)/2,torso.Size.Y*.25-(lo.Y+hi.Y)/2,torso.Size.Z/2+.15-lo.Z),"Articulated geometry (estimated)"
end
local function wingWorld(torso,r)
    local offset=r.offset
    if settings.liveWingRoot and not r.preset and not r.captured and r.reference and r.reference.Parent
        and r.reference:IsDescendantOf(torso.Parent) then
        offset=torso.CFrame:ToObjectSpace(r.reference.CFrame)
    end
    local v=(r.preset or not r.captured) and wingAdjustments[r.sourceName]
    if v then
        offset=CFrame.new(0,v.height,v.depth)*offset*CFrame.Angles(math.rad(v.pitch),math.rad(v.yaw),0)
    end
    if r.cosmeticAdjustment and not cosmeticFit.neutral(r.cosmeticAdjustment) then
        offset=cosmeticFit.transform(offset,r.cosmeticAdjustment)
    end
    return torso.CFrame*offset
end
local function relativeKey(obj,root)
    local names={}
    while obj and obj~=root do
        table.insert(names,1,obj.ClassName..":"..obj.Name)
        obj=obj.Parent
    end
    return table.concat(names,"/")
end
local accessoryRig={}
-- Embedded observations from the supplied cumulative logs. No external HTTP or asset loaders.
-- Logs omit full joint paths and avatar sizes; JSON records (if present) take precedence.
accessoryRig.observedAnimations={
    ["Akatsuki's Cloak"]={id="rbxassetid://87727138305244",speed=0.2,length=1,priority="Action",looped=true},
    ["Angel's Wings"]={id="rbxassetid://77223331116187",speed=1,length=3,priority="Action",looped=true},
    ["Ape Tail"]={id="rbxassetid://108768618637409",speed=1,length=3.33333325,priority="Action",looped=true},
    ["Archer's Cloak"]={id="rbxassetid://136540164240547",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Astolfo's Cloak"]={id="rbxassetid://125604103159438",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Bambietta's Wings"]={id="rbxassetid://16860765610",speed=1,length=3.66666675},
    ["Bearer of Worlds"]={id="rbxassetid://83859006494313",speed=1,length=2.98333335},
    ["Berserker's Cloak"]={id="rbxassetid://139469423607978",speed=0.200000003,length=1,priority="Action",looped=true},
    ["Berserker's Mane"]={id="rbxassetid://103558492163333",speed=1,length=2.33333325,priority="Action",looped=true},
    ["Bikini's Cloak"]={id="rbxassetid://97463194643196",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Captain's Cloak"]={id="rbxassetid://16862785185",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Chainsaw Puppy"]={id="rbxassetid://80058970789555",speed=1,length=3,priority="Action",looped=true},
    ["Cloak"]={id="rbxassetid://98720069924433",speed=0.2,length=0.666666687,priority="Core",looped=true},
    ["Delta's Tail"]={id="rbxassetid://124189870682811",speed=1,length=2.5,priority="Action",looped=true},
    ["Devil's Wing"]={id="rbxassetid://103104533337343",speed=1,length=3,priority="Action",looped=true},
    ["Gilgamesh's Cloak"]={id="rbxassetid://135877983572098",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Giyuu's Cloak"]={id="rbxassetid://125558845127269",speed=0.200000003,length=0},
    ["Ichigo's Cloak"]={id="rbxassetid://99550676729532",speed=0.2,length=1,priority="Action",looped=true},
    ["Idol's Skirt"]={id="rbxassetid://72654971780781",speed=0.200000003,length=1,priority="Action",looped=true},
    ["Jinwoo's Cloak [2]"]={id="rbxassetid://95759597982060",speed=0.2,length=0.983333349,priority="Action",looped=true},
    ["Kisuke's Cloak"]={id="rbxassetid://16862777896",speed=0.200000003,length=0.666666687},
    ["Mahoraga's Wheel"]={id="rbxassetid://129189282394443",speed=1,length=6.66666651,priority="Action",looped=true},
    ["Miku's Attire"]={id="rbxassetid://110305595181223",speed=0.200000003,length=1,priority="Action",looped=true},
    ["Naruto's Cloak"]={id="rbxassetid://97736677242441",speed=0.2,length=1,priority="Action",looped=true},
    ["Nine Tail's Cloak"]={id="rbxassetid://127448891766436",speed=0.2,length=1,priority="Action",looped=true},
    ["Priest's Cloak"]={id="rbxassetid://93288492415950",speed=0.2,length=0.666666687,priority="Idle",looped=true},
    ["Primera's Cloak"]={id="rbxassetid://16862781652",speed=0.200000003,length=0.666666687},
    ["Rengoku's Cloak"]={id="rbxassetid://94944201822121",speed=0.200000003,length=0.666666687,priority="Core",looped=true},
    ["Rin's Skirt"]={id="rbxassetid://91525468098763",speed=0.200000003,length=1,priority="Action",looped=true},
    ["Saitama's Cape"]={id="rbxassetid://100422232430391",speed=0.2,length=1,priority="Action",looped=true},
    ["Sasuke's Cloak"]={id="rbxassetid://86849758722162",speed=0.200000003,length=1,priority="Action",looped=true},
    ["Scarf"]={id="rbxassetid://17680905188",speed=0.2,length=3.66666675,priority="Action",looped=true},
    ["Scathach's Cloak"]={id="rbxassetid://87330997076559",speed=0.2,length=0.666666687,priority="Core",looped=true},
    ["Scorched Cloak"]={id="rbxassetid://101663635712178",speed=0.2,length=3.3166666,priority="Action",looped=true},
    ["Shadow's Cloak"]={id="rbxassetid://92841254335525",speed=0.2,length=0.983333349,priority="Action",looped=true},
    ["Shinobu's Cloak"]={id="rbxassetid://119702976059042",speed=0.2,length=0.666666687,priority="Core",looped=true},
    ["Slime Pal"]={id="rbxassetid://78156019113322",speed=1,length=3.33333325,priority="Action",looped=true},
    ["Spirit's Wing"]={id="rbxassetid://117094423405507",speed=1,length=3,priority="Action",looped=true},
    ["Susanoo's Wings"]={id="rbxassetid://82821424093556",speed=1,length=3.33333325,priority="Action",looped=true},
    ["Tanjiro's Cloak"]={id="rbxassetid://97772927007851",speed=0.2,length=0.666666687,priority="Core",looped=true},
    ["Three Tailed Beast"]={id="rbxassetid://114795341988504",speed=1,length=4,priority="Action",looped=true},
    ["Ulquiorra's Cloak"]={id="rbxassetid://16862772341",speed=0.200000003,length=0.666666687,priority="Idle",looped=true},
    ["Ulquiorra's Wings"]={id="rbxassetid://16860777320",speed=1,length=3.66666675,priority="Core",looped=true},
    ["Vampiric Wings"]={id="rbxassetid://73116358266724",speed=1,length=3,priority="Action",looped=true},
}
accessoryRig.observedMounts={
    {accessory="Akatsuki_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000024,0,0,0,1.00000012,0,0,0,1.00000048}},
    {accessory="Akatsuki_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000036,0,0,0,1,0,0,0,1.00000036}},
    {accessory="Akatsuki_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,1.00000024}},
    {accessory="Akatsuki_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1.00000024,0,0,0,0.99999994,0,0,0,1.00000024}},
    {accessory="Akatsuki_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000024,0,0,0,0.999999881,0,0,0,1.00000024}},
    {accessory="Altar Chains",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,0.99999994}},
    {accessory="Altar Chains",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,1}},
    {accessory="Angel's Halo",body="Head",attachedPart="Plane",cf={0,1.00998855,-0.0308246613,-1,0,0,0,0.984812498,-0.173621133,0,-0.173621148,-0.984812558}},
    {accessory="Angel's Wings",body="UpperTorso",attachedPart="RootPart",cf={-7.62939453e-06,-3.99799991,0.0160064697,0.999999881,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Ape Tail",body="LowerTorso",attachedPart="Cube.012",cf={-3.81469727e-06,0,2.55001831,0.99999994,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Banana",body="Head",attachedPart="Head",cf={0,-0.0499994755,-1.90734863e-06,1,0,0,0,1,0,0,0,0.999999821}},
    {accessory="Banana_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Banana_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.999999881,0,0,0,0.99999994,0,0,0,0.999999881}},
    {accessory="Banana_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1.00000024}},
    {accessory="Banana_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Banana_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Bearer of Worlds",body="Head",attachedPart="Plane",cf={0,0.600000381,0.914001465,1,0,0,0,1.00000012,0,0,0,1.00000012}},
    {accessory="Bearer of Worlds",body="UpperTorso",attachedPart="RootPart",cf={0,-2.9000001,0.250003815,1.00000012,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Berserker's Mane",body="LeftUpperArm",attachedPart="LeftUpperArmb",cf={0.252853394,-0.204483032,0.204411507,0.999999881,0,0,0,0.999999404,0,0,0,0.999999464}},
    {accessory="Berserker's Mane",body="RightUpperArm",attachedPart="RightUpperArmb",cf={-0.252838135,-0.204483032,0.204414368,0.999999881,0,0,0,0.999999642,0,0,0,0.999999464}},
    {accessory="Berserker's Mane",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.99999994,0,0,0,0.999999583,0,0,0,0.999999404}},
    {accessory="Berserker_Shirt",body="Head",attachedPart="Head.001",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Berserker_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,1.00000012,0,0,0,0.999999821,0,0,0,0.99999994}},
    {accessory="Berserker_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000012,0,0,0,0.999999821,0,0,0,0.99999994}},
    {accessory="Berserker_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Berserker_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,1}},
    {accessory="Berserker_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,1}},
    {accessory="Berserker_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Berserker_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Bladed Gauntlets",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Bladed Gauntlets",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,0.99999994}},
    {accessory="Bowler Hat (Black)",body="Head",attachedPart="Inner",cf={-0.00399780273,0.600000143,-0.0260009766,-1.00000012,0,0,0,1.00000012,0,0,0,-1.00000012}},
    {accessory="Bunny Girl's Ears",body="Head",attachedPart="Plane.074",cf={0.029006958,0.947000265,-0.35100174,1.00000012,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Cap ‘n’ Bells",body="Head",attachedPart="Circle.002",cf={-0.00300216675,0.557001114,0.0379943848,1.00000012,0,0,0,0.999999821,0,0,0,1.00000012}},
    {accessory="Captain_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Captain_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,1.00000024,0,0,0,1}},
    {accessory="Captain_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1.00000024,0,0,0,1}},
    {accessory="Captain_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,1.00000024,0,0,0,0.99999994}},
    {accessory="Captain_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,0.999999881}},
    {accessory="Cleaning Mask",body="Head",attachedPart="Head",cf={0,0,0,1.00000024,0,0,0,1,0,0,0,1}},
    {accessory="Cloak",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Cloak",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Cloak",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,1}},
    {accessory="Cloak",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Cloak",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Conical Hat",body="Head",attachedPart="Inner",cf={0,0.850000679,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Cookie",body="Head",attachedPart="Inner",cf={0,-0.224998474,-0.800010681,1,0,0,0,1.00000012,0,0,0,1.00000012}},
    {accessory="Delta's Tail",body="LowerTorso",attachedPart="RootPart",cf={0,-2.2750001,0,0.99999994,0,0,0,1,0,0,0,1}},
    {accessory="Devil's Wing",body="UpperTorso",attachedPart="Plane.003",cf={-4.128479,1.4200002,1.20508575,0.984812379,0,0.173621148,0,1,0,-0.173621118,0,0.984812498}},
    {accessory="Drippy Glasses",body="Head",attachedPart="Inner",cf={1.52587891e-05,0.150000095,-0.5,0.999999881,0,0,0,0.999999821,0,0,0,1}},
    {accessory="Elf Ears",body="Head",attachedPart="Cube.060",cf={-0.0149993896,-0.0710010529,0.14402771,1.00000012,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Gnome's Head",body="Head",attachedPart="Sphere.010",cf={1.52587891e-05,0.140000343,-0.0909996033,0.999999762,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Gojo's Blindfold",body="Head",attachedPart="Inner",cf={0,0.156400204,0,1,0,0,0,1,0,0,0,0.99999994}},
    {accessory="Gojo's Glasses",body="Head",attachedPart="Inner",cf={1.52587891e-05,0.0459997654,-0.575000763,0.999999762,0,0,0,1,0,0,0,1.00000024}},
    {accessory="Green Skelosaur_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,1.00000024,0,0,0,1,0,0,0,1}},
    {accessory="Green Skelosaur_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000024,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Green Skelosaur_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,1.00000012,0,0,0,0.999999762}},
    {accessory="Green Skelosaur_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,0.99999994,0,0,0,1.00000012,0,0,0,1.00000024}},
    {accessory="Green Skelosaur_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.99999994,0,0,0,1.00000012,0,0,0,1.00000024}},
    {accessory="Green Skelosaur_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,1}},
    {accessory="Green Skelosaur_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,1.00000012,0,0,0,0.999999881}},
    {accessory="Grimmjow's Mask",body="Head",attachedPart="Inner",cf={0.309997559,-0.300000012,-0.280000687,1,0,0,0,1,0,0,0,1}},
    {accessory="Gunbai",body="UpperTorso",attachedPart="Cube.005",cf={0.287979126,0.318720341,0.589996338,-0.866007507,-0.500031471,0,0.500031412,-0.866007507,0,0,0,1}},
    {accessory="Icefall Halo",body="Head",attachedPart="Circle.006",cf={0,0.810804009,0.734451294,0.999999762,0,0,0,0.671353102,0.741137207,0,-0.741137445,0.671353281}},
    {accessory="Ichigo_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Ichigo_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.99999994,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Ichigo_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.99999994,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Ichigo_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,1,0,0,0,1.00000024,0,0,0,0.99999994}},
    {accessory="Ichigo_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,0.999999881}},
    {accessory="Ichigo_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Ichigo_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Idol_Pants",body="LeftFoot",attachedPart="LeftFoot",cf={0,0,0,1.00000012,0,0,0,1.00000024,0,0,0,1.00000012}},
    {accessory="Idol_Pants",body="LeftLowerLeg",attachedPart="LeftLowerLeg",cf={0,0,0,1.00000024,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Idol_Pants",body="LowerTorso",attachedPart="LowerTorso",cf={0,0,0,1.00000012,0,0,0,1,0,0,0,0.99999994}},
    {accessory="Idol_Pants",body="RightFoot",attachedPart="RightFoot",cf={0,0,0,1.00000012,0,0,0,1.00000036,0,0,0,1.00000024}},
    {accessory="Idol_Pants",body="RightLowerLeg",attachedPart="RightLowerLeg",cf={0,0,0,1,0,0,0,1.00000024,0,0,0,1.00000012}},
    {accessory="Jester's Mallet",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Kenny's Hat",body="Head",attachedPart="Inner",cf={-0.0009765625,0.588000298,0.00399780273,0.99999994,0,0,0,1.00000012,0,0,0,0.99999994}},
    {accessory="Kitsune Mask",body="Head",attachedPart="Inner",cf={0,0.025001049,-0.674999237,0.999999881,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Kitsune Ribbon",body="UpperTorso",attachedPart="Inner",cf={-7.62939453e-06,-0.649999917,1.25000763,1,0,0,0,1,0,0,0,1}},
    {accessory="Krampus' Horns",body="Head",attachedPart="BézierCurve.004",cf={1.52587891e-05,0.635999799,0.183002472,1.00000024,0,0,0,0.999999821,0,0,0,1.00000012}},
    {accessory="Mahoraga's Wheel",body="Head",attachedPart="Head",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Marleyan Patch",body="RightUpperArm",attachedPart="Inner",cf={-1.52587891e-05,0.271997452,0,1,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Midnight Mask",body="Head",attachedPart="Inner",cf={-1.52587891e-05,0.0750005245,-0.499999046,1.00000024,0,0,0,1.00000024,0,0,0,1}},
    {accessory="Miku_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Miku_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Miku_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,1}},
    {accessory="Miku_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Miku_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Moai",body="Head",attachedPart="Head",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Mushroom Hat",body="Head",attachedPart="Inner",cf={0,0.199999332,0.100006104,1,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Muzan's Fedora",body="Head",attachedPart="Plane",cf={-7.62939453e-06,0.600002289,0,1,0,0,0,1.00000012,0,0,0,1.00000012}},
    {accessory="Naruto_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1.00000024,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Naruto_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Naruto_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1.00000024}},
    {accessory="Naruto_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Naruto_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Nine Tail_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Nine Tail_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Nine Tail_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Nine Tail_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1.00000012,0,0,0,1,0,0,0,1}},
    {accessory="Nine Tail_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.99999994,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Nutcracker's Head",body="Head",attachedPart="Sphere.006",cf={1.52587891e-05,0.420999289,-0.358001709,1,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Obito's Mask",body="Head",attachedPart="Head.009",cf={0,0.00700092316,-0.0500030518,0.999999762,0,0,0,0.999999821,0,0,0,1.00000012}},
    {accessory="Power Scouter",body="Head",attachedPart="Cube.005",cf={-0.550003052,0.0999999046,-0.200004578,1,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Priest_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.99999994,0,0,0,0.99999994,0,0,0,0.99999994}},
    {accessory="Priest_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.99999994,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Priest_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Priest_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Priest_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Radiant Headband",body="Head",attachedPart="Inner",cf={1.52587891e-05,0.540000439,0.00900268555,-0.999999881,0,0,0,0.999999881,0,0,0,-0.99999994}},
    {accessory="Rengoku_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.999999821,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Rengoku_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.99999994,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Rengoku_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.999999821,0,0,0,1,0,0,0,0.999999762}},
    {accessory="Rengoku_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Rengoku_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.99999994,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Rin_Pants",body="LeftFoot",attachedPart="LeftFoot",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,1}},
    {accessory="Rin_Pants",body="LeftLowerLeg",attachedPart="LeftLowerLeg",cf={0,0,0,0.999999881,0,0,0,0.999999821,0,0,0,0.99999994}},
    {accessory="Rin_Pants",body="LeftUpperLeg",attachedPart="LeftUpperLeg",cf={0,0,0,0.999999881,0,0,0,0.99999994,0,0,0,0.99999994}},
    {accessory="Rin_Pants",body="LowerTorso",attachedPart="LowerTorso",cf={0,0,0,0.99999994,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Rin_Pants",body="RightFoot",attachedPart="RightFoot",cf={0,0,0,1.00000012,0,0,0,0.999999762,0,0,0,0.99999994}},
    {accessory="Rin_Pants",body="RightLowerLeg",attachedPart="RightLowerLeg",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,0.999999762}},
    {accessory="Rin_Pants",body="RightUpperLeg",attachedPart="RightUpperLeg",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Saitama_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,0.99999994,0,0,0,1.00000024,0,0,0,1}},
    {accessory="Saitama_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.99999994,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Saitama_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.99999994,0,0,0,1.00000024,0,0,0,0.99999994}},
    {accessory="Saitama_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,0.999999762,0,0,0,1.00000024,0,0,0,1.00000012}},
    {accessory="Saitama_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.999999762,0,0,0,1.00000024,0,0,0,1.00000012}},
    {accessory="Saitama_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.999999762,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Saitama_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.999999881,0,0,0,1.00000012,0,0,0,0.999999881}},
    {accessory="Scarf",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Scorched Cloak",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,1.00000012,0,0,0,0.999999881}},
    {accessory="Shadow_Shirt",body="Head",attachedPart="Head",cf={0,0,0,0.999999881,0,0,0,0.999999881,0,0,0,0.99999994}},
    {accessory="Shadow_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,0.99999994,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Shadow_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.99999994,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Shadow_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,0.999999881}},
    {accessory="Shadow_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,0.999999881,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Shadow_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.999999881,0,0,0,0.999999762,0,0,0,1}},
    {accessory="Shadow_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.999999881,0,0,0,0.999999762,0,0,0,1}},
    {accessory="Shadow_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Shinobi Headband",body="Head",attachedPart="Head.008",cf={0,-0.342999935,0.0500030518,0.99999994,0,0,0,1,0,0,0,0.999999762}},
    {accessory="Shinobu_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1.00000024}},
    {accessory="Shinobu_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1.00000012,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Shinobu_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1.00000024,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Shinobu_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Shinobu_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Skelosaur",body="Head",attachedPart="Head",cf={0,-0.500000119,0,1.00000036,0,0,0,1,0,0,0,0.99999994}},
    {accessory="Skelosaur",body="LowerTorso",attachedPart="LowerTorsoExtra",cf={-1.52587891e-05,-0.0110001564,1.45900726,1.00000012,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Slime Pal",body="Head",attachedPart="Cube.001",cf={0,0.949998856,-3.05175781e-05,-0.99999994,0,0,0,0.99999994,0,0,0,-0.99999994}},
    {accessory="Spirit's Wing",body="UpperTorso",attachedPart="Plane.005",cf={4.34483337,0.571999907,1.27371216,0.984812438,0,-0.173621088,0,1,0,0.173621178,0,0.984812498}},
    {accessory="Susanoo's Wings",body="UpperTorso",attachedPart="RootPart",cf={0,-3,0,0.99999994,0,0,0,0.99999994,0,0,0,0.999999881}},
    {accessory="Three Tailed Beast",body="LowerTorso",attachedPart="RootPart",cf={0,-2.25000048,0.0999984741,1.00000012,0,0,0,1,0,0,0,0.99999994}},
    {accessory="Truth Seeking Orbs",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,1,0,0,0,1.00000012}},
    {accessory="Ulquiorra_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.99999994,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Ulquiorra_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,1}},
    {accessory="Ulquiorra_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,0.999999881,0,0,0,0.99999994,0,0,0,1.00000024}},
    {accessory="Ulquiorra_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,0.999999881,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Ulquiorra_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,0.99999994,0,0,0,1}},
    {accessory="Vampiric Wings",body="UpperTorso",attachedPart="Plane.031",cf={0,1.62000012,0.708999634,1,0,0,0,0.99999994,0,0,0,1.00000012}},
    {accessory="Vizard's Mask",body="Head",attachedPart="Inner",cf={-0.160018921,0.199999809,-0.329999924,0.999999821,0,0,0,0.999999881,0,0,0,0.999999881}},
    {accessory="Warrior's Medallion",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.99999994,0,0,0,0.999999821,0,0,0,1}},
    {accessory="White Skelosaur_Shirt",body="LeftHand",attachedPart="LeftHand",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="White Skelosaur_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="White Skelosaur_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,0.99999994}},
    {accessory="White Skelosaur_Shirt",body="RightHand",attachedPart="RightHand",cf={0,0,0,1.00000012,0,0,0,1,0,0,0,1}},
    {accessory="White Skelosaur_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1.00000012,0,0,0,1.00000012,0,0,0,1}},
    {accessory="White Skelosaur_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1.00000012,0,0,0,0.99999994,0,0,0,0.99999994}},
    {accessory="White Skelosaur_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Winter Dripwoo_Shirt",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,0.999999881,0,0,0,1,0,0,0,1}},
    {accessory="Winter Dripwoo_Shirt",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,0.999999762,0,0,0,0.999999881,0,0,0,1.00000024}},
    {accessory="Winter Dripwoo_Shirt",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,1.00000012,0,0,0,1.00000012}},
    {accessory="Winter Dripwoo_Shirt",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,1,0,0,0,1}},
    {accessory="Winter Dripwoo_Shirt",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,0.999999881,0,0,0,1.00000012,0,0,0,1}},
    {accessory="Young Annie's Rain Poncho",body="LeftLowerArm",attachedPart="LeftLowerArm",cf={0,0,0,1,0,0,0,1,0,0,0,0.999999881}},
    {accessory="Young Annie's Rain Poncho",body="LeftUpperArm",attachedPart="LeftUpperArm",cf={0,0,0,1,0,0,0,1,0,0,0,0.999999821}},
    {accessory="Young Annie's Rain Poncho",body="RightLowerArm",attachedPart="RightLowerArm",cf={0,0,0,1,0,0,0,0.999999881,0,0,0,1.00000012}},
    {accessory="Young Annie's Rain Poncho",body="RightUpperArm",attachedPart="RightUpperArm",cf={0,0,0,1,0,0,0,0.999999702,0,0,0,1}},
    {accessory="Young Annie's Rain Poncho",body="UpperTorso",attachedPart="UpperTorso",cf={0,0,0,1.00000012,0,0,0,0.999999881,0,0,0,0.999999881}},
    {accessory="Z Sword",body="UpperTorso",attachedPart="Cube",cf={-0.332305908,-0.332353115,0.590000153,0.707134366,0.707079351,0,-0.707079351,0.707134366,0,0,0,1}},
    {accessory="Zero Two's Horns",body="Head",attachedPart="Plane.002",cf={1.52587891e-05,0.610000134,-0.247993469,1.00000012,0,0,0,0.999999821,0,0,0,1.00000012}},
}
function accessoryRig.isTail(name)
    name=name:lower()
    return name:find("tail",1,true)~=nil or name:find("cola",1,true)~=nil
end
function accessoryRig.root(model)
    return findWingRoot(model) or getPart(model,"Handle") or getPart(model,"Part") or getPart(model)
end
function accessoryRig.inside(p,model)
    return p and (p==model or p:IsDescendantOf(model))
end
function accessoryRig.body(ch,name)
    local part=ch:FindFirstChild(name)
    if not part and (name=="LowerTorso" or name=="UpperTorso") then part=ch:FindFirstChild("Torso") end
    return part and part:IsA("BasePart") and part or nil
end
function accessoryRig.reference(ch,name)
    local model=ch:FindFirstChild(name)
    if not model then
        local rig=getRig()
        if rig then model=rig:FindFirstChild(name,true) end
    end
    if not model then model=ch:FindFirstChild(name,true) end
    if model and (model:IsA("Model") or model:IsA("Accessory") or model:IsA("Folder") or model:IsA("BasePart")) then
        return accessoryRig.root(model),model
    end
end
function accessoryRig.anchor(source,root,ch,ref,refModel,cat)
    local tail=accessoryRig.isTail(source.Name)
    local name=source.Name:lower()
    local body=accessoryRig.body
    local rest=wingRestFrames(source,root)
    local function original(model,r,frames)
        if not model or not r then return end
        for _,j in ipairs(model:GetDescendants()) do
            if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
                local a,b=j.Part0,j.Part1
                local ai,bi=accessoryRig.inside(a,model),accessoryRig.inside(b,model)
                if ai~=bi and a and b then
                    local inner,outer,delta
                    if bi then
                        inner,outer=b,a
                        delta=j:IsA("JointInstance") and j.C0*j.C1:Inverse() or a.CFrame:ToObjectSpace(b.CFrame)
                    else
                        inner,outer=a,b
                        delta=j:IsA("JointInstance") and j.C1*j.C0:Inverse() or b.CFrame:ToObjectSpace(a.CFrame)
                    end
                    local target=body(ch,outer.Name)
                    if target and frames[inner] then return target,delta*frames[inner]:Inverse() end
                end
            end
        end
    end
    if ref and refModel then
        local target=original(refModel,ref,wingRestFrames(refModel,ref))
        target=target or (tail and body(ch,"LowerTorso")) or body(ch,"UpperTorso")
        if target then return target,target.CFrame:ToObjectSpace(ref.CFrame),"Same-model reference" end
    end
    local target,offset=original(source,root,rest)
    if target then return target,offset,"Original joint" end
    -- Match attachments on any part, not only on the root. Bones are not attachment points.
    local best,bestOffset,score
    for _,p in ipairs(parts(source)) do
        for _,att in ipairs(p:GetChildren()) do
            if att.ClassName=="Attachment" then
                for _,b in ipairs(ch:GetChildren()) do
                    if b:IsA("BasePart") and bodyNames[b.Name] then
                        local match=b:FindFirstChild(att.Name)
                        if match and match.ClassName=="Attachment" then
                            local n=att.Name:lower()
                            local rank=(p==root and 2 or 1)+(n:find("attachment",1,true) and 2 or 0)
                            if tail and b.Name=="LowerTorso" then rank+=5 end
                            if not score or rank>score then
                                best,bestOffset,score=b,match.CFrame*att.CFrame:Inverse()*rest[p]:Inverse(),rank
                            end
                        end
                    end
                end
            end
        end
    end
    if best then return best,bestOffset,"Matching attachment" end
    -- A body-named wrapper can provide the original local coordinate frame.
    for _,p in ipairs(parts(source)) do
        local t=bodyNames[p.Name] and body(ch,p.Name)
        if t and rest[p] then return t,rest[p]:Inverse(),"Body part" end
    end
    local anchor=accessoryAnchor
    if anchor=="Auto" or cat=="Cloaks" then
        if tail or name:find("waist",1,true) or name:find("belt",1,true) then anchor="LowerTorso"
        elseif cat=="Cloaks" or name:find("back",1,true) or name:find("cape",1,true) or name:find("shoulder",1,true) or name:find("bag",1,true) then anchor="UpperTorso"
        else anchor="Head" end
    end
    target=body(ch,anchor)
    if not target then return end
    -- Retained root weld with missing avatar endpoint, useful for known body region.
    for _,j in ipairs(root:GetChildren()) do
        if j:IsA("Weld") and not j.Part0 and (j.Part1==root or not j.Part1) and (j.Name=="W" or j.Name:lower():find("attach",1,true)) then
            local cf=j.C0*j.C1:Inverse()
            if cf.Position.Magnitude>.001 and cf.Position.Magnitude<20 then return target,cf,"Template weld (inferred)" end
        end
    end
    if tail then return target,CFrame.new(0,-target.Size.Y*.2,target.Size.Z*.5),"Tail base (estimated)" end
    if anchor=="UpperTorso" and (cat=="Cloaks" or name:find("back",1,true) or name:find("cape",1,true) or name:find("bag",1,true)) then
        return target,CFrame.new(0,0,target.Size.Z*.5),"Back (estimated)"
    end
    return target,CFrame.new(),"Anchor "..anchor.." (estimated)"
end
-- Capture only real equipped models belonging to the local character. Preview
-- clones live in overlay, not in this tree. Never learn from an estimate.
accessoryRig.samples=setmetatable({},{__mode="k"})
function accessoryRig.memoryKey(cat,source,ch)
    local rigType=ch:FindFirstChild("UpperTorso") and "R15" or "R6"
    return cat.."|"..rigType.."|"..source.Name
end
function accessoryRig.rootKey(model,root)
    return root.ClassName..":"..root.Name.."|"..relativeKey(root,model)
end
function accessoryRig.memory(source,root,ch,cat)
    if not settings.autoCapture then return end
    local saved=anchorMemory[accessoryRig.memoryKey(cat,source,ch)]
    if not saved or saved.root~=accessoryRig.rootKey(source,root) then return end
    local target=accessoryRig.body(ch,saved.body)
    if not target then return end
    local size=Vector3.new(table.unpack(saved.size))
    if (target.Size-size).Magnitude>.08 then return end
    return target,CFrame.new(table.unpack(saved.cf)),saved
end
function accessoryRig.sameFrame(a,b)
    local delta=a:ToObjectSpace(b)
    local _,angle=delta:ToAxisAngle()
    return delta.Position.Magnitude<.06 and math.abs(angle)<math.rad(3)
end
function accessoryRig.capture(ch)
    if not settings.autoCapture or not ch or not ch.Parent then return false end
    local changed=false
    local descendants=ch:GetDescendants()
    local candidates={}
    local joints={}
    for _,obj in ipairs(descendants) do
        if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") then table.insert(joints,obj) end
        if obj:IsA("Model") or obj:IsA("Accessory") or obj:IsA("Folder") or obj:IsA("BasePart") then
            local list=candidates[obj.Name] or {}; candidates[obj.Name]=list; table.insert(list,obj)
        end
    end
    for _,cat in ipairs({"Accessories","Cloaks"}) do
        local entries=catalog(cat)
        for _,entry in pairs(entries) do
            local source=entry.object
            local list=candidates[source.Name]
            if list and #list==1 then
                local model=list[1]
                local sourceRoot=accessoryRig.root(source)
                local root=accessoryRig.root(model)
                if sourceRoot and root and accessoryRig.rootKey(source,sourceRoot)==accessoryRig.rootKey(model,root) then
                    local target,rank=nil,0
                    for _,j in ipairs(joints) do
                        local a,b=j.Part0,j.Part1
                        local ai,bi=accessoryRig.inside(a,model),accessoryRig.inside(b,model)
                        if a and b and ai~=bi then
                            local inner,outer=ai and a or b,ai and b or a
                            if outer.Parent==ch and bodyNames[outer.Name] then
                                local n=inner==root and 3 or 2
                                if n>rank then target,rank=outer,n end
                            end
                        end
                    end
                    -- A stable observed relative transform is useful even if the
                    -- attachment joint is not replicated. Never save a guessed transform.
                    if not target then
                        target=accessoryRig.anchor(source,sourceRoot,ch,root,model,cat)
                    end
                    if target and target:IsDescendantOf(ch) then
                        local cf=target.CFrame:ToObjectSpace(root.CFrame)
                        if cf.Position.Magnitude<40 then
                            local key=accessoryRig.memoryKey(cat,source,ch)
                            local last=accessoryRig.samples[root]
                            if last and last.target==target and last.key==key and not last.locked and accessoryRig.sameFrame(last.cf,cf) then
                                local old=anchorMemory[key]
                                local value={body=target.Name,root=accessoryRig.rootKey(source,sourceRoot),cf={cf:GetComponents()},size={target.Size.X,target.Size.Y,target.Size.Z}}
                                if validAnchor(value) and (not old or old.body~=value.body or old.root~=value.root or (Vector3.new(table.unpack(old.size))-target.Size).Magnitude>.08 or not accessoryRig.sameFrame(CFrame.new(table.unpack(old.cf)),cf)) then
                                    anchorMemory[key]=value
                                    changed=true
                                    print("[V7.0 AutoCapture]",source.Name,target.Name,"Observed transform recorded")
                                end
                                -- Freeze the learned mount for this equipped instance.
                                -- A new instance on respawn gets a fresh measurement.
                                if validAnchor(value) then
                                    accessoryRig.samples[root]={target=target,key=key,cf=cf,locked=true}
                                end
                            end
                            local current=accessoryRig.samples[root]
                            if not current or not current.locked or current.target~=target or current.key~=key then
                                accessoryRig.samples[root]={target=target,key=key,cf=cf}
                            end
                        end
                    end
                end
            end
        end
    end
    return changed
end
-- Optional local databases produced by the scanner. Reads only; never overwrite them.
accessoryRig.dbAnimations={}
accessoryRig.dbMounts={}
accessoryRig.mountIndex={}
function accessoryRig.readRows(path)
    if type(readfile)~="function" then return {} end
    local ok,raw=pcall(readfile,path)
    if not ok or type(raw)~="string" then return {} end
    local decoded,rows=pcall(function() return HttpService:JSONDecode(raw) end)
    if not decoded or type(rows)~="table" then warn("[V7.0] Invalid database",path); return {} end
    return rows
end
function accessoryRig.validNumbers(a,n,limit)
    if type(a)~="table" or #a~=n then return false end
    for i=1,n do
        local x=a[i]
        if type(x)~="number" or x~=x or math.abs(x)>limit then return false end
    end
    return true
end
function accessoryRig.ingest()
    for _,a in ipairs(accessoryRig.readRows("AOTR_AnimationDatabase.json")) do
        if type(a)=="table" and type(a.accessory)=="string" and type(a.id)=="string"
            and a.id:match("^rbxassetid://%d+$") and type(a.speed)=="number" and a.speed==a.speed
            and a.speed>=0 and a.speed<=20 and type(a.length)=="number" and a.length>=0 and a.length<1000 then
            local group=accessoryRig.dbAnimations[a.accessory] or {}
            local old=group[a.id]
            if not old or a.length>0 then group[a.id]=a end
            accessoryRig.dbAnimations[a.accessory]=group
        end
    end
    for _,a in ipairs(accessoryRig.readRows("AOTR_AnchorDatabase.json")) do
        if type(a)=="table" and type(a.accessory)=="string" and bodyNames[a.body]
            and type(a.root)=="string" and accessoryRig.validNumbers(a.cf,12,100)
            and accessoryRig.validNumbers(a.size,3,100) and accessoryRig.validNumbers(a.rootSize,3,100) then
            local group=accessoryRig.dbMounts[a.accessory] or {}
            table.insert(group,a); accessoryRig.dbMounts[a.accessory]=group
        end
    end
    for _,a in ipairs(accessoryRig.observedMounts) do
        local group=accessoryRig.mountIndex[a.accessory] or {}
        table.insert(group,a); accessoryRig.mountIndex[a.accessory]=group
    end
end
function accessoryRig.animationData(name)
    local embedded=accessoryRig.observedAnimations[name]
    local group=accessoryRig.dbAnimations[name]
    if not group then return embedded end
    local count,only=0,nil
    for _,a in pairs(group) do count+=1; only=a end
    if count==1 and (not embedded or only.id==embedded.id) then
        if only.length>0 or not embedded then return only end
        return embedded
    end
    -- Do not automatically choose between different clips for the same model.
    if count>1 or (embedded and only and only.id~=embedded.id) then return nil end
    return embedded
end
function accessoryRig.uniquePart(source,name,key)
    local found=nil
    for _,p in ipairs(parts(source)) do
        if (key and accessoryRig.rootKey(source,p)==key) or (not key and p.Name==name) then
            if found then return nil end
            found=p
        end
    end
    return found
end
function accessoryRig.mounts(source,ch,cat)
    local candidates={}
    local rig=ch:FindFirstChild("UpperTorso") and "R15" or "R6"
    local function add(part,target,cf,rank,method)
        if not part or not target or not cf then return end
        local list=candidates[part]
        if not list or rank>list.rank then list={rank=rank}; candidates[part]=list end
        if rank==list.rank then table.insert(list,{target=target,offset=cf,method=method}) end
    end
    -- Exact full path, body size and attached-piece size are required for JSON records.
    for _,a in ipairs(accessoryRig.dbMounts[source.Name] or {}) do
        if a.rig==rig and (a.category==cat or a.category=="Ambiguous" or a.category=="Unclassified") then
            local p=accessoryRig.uniquePart(source,nil,a.root)
            local t=accessoryRig.body(ch,a.body)
            if p and t and (p.Size-Vector3.new(table.unpack(a.rootSize))).Magnitude<=.08
                and (t.Size-Vector3.new(table.unpack(a.size))).Magnitude<=.08 then
                local bind=accessoryRig.validNumbers(a.bindCF,12,100) and a.bindCF or a.cf
                add(p,t,CFrame.new(table.unpack(bind)),2,"Database joint")
            end
        end
    end
    -- Console fallback: name and unique attached-piece name must agree. Size and
    -- full hierarchy are unknown, so these are observed offsets, not exact rig matches.
    if rig=="R15" then
        for _,a in ipairs(accessoryRig.mountIndex[source.Name] or {}) do
            local p=accessoryRig.uniquePart(source,a.attachedPart)
            local t=accessoryRig.body(ch,a.body)
            add(p,t,CFrame.new(table.unpack(a.cf)),1,"Logged mount (size unverified)")
        end
    end
    local result={}
    for p,list in pairs(candidates) do
        local first=list[1]; local valid=true
        for i=2,#list do
            if list[i].target~=first.target or not accessoryRig.sameFrame(first.offset,list[i].offset) then valid=false; break end
        end
        if valid then result[p]=first end
    end
    return result
end
function accessoryRig.bestMount(mounts,root)
    local chosen,score,key=nil,-1,""
    for p,row in pairs(mounts) do
        local n=(p==root and 100 or 0)+(p.Name=="RootPart" and 30 or 0)
        if row.target.Name=="UpperTorso" or row.target.Name=="LowerTorso" then n+=10 end
        if n>score or (n==score and p.Name<key) then chosen,score,key=p,n,p.Name end
    end
    return chosen
end
-- Reuse Bambietta's mount, not her animation or bone transforms.
function accessoryRig.bambiettaMount(ch,torso)
    local entry=sourceFor("Accessories","Bambietta's Wings")
    local source=entry and entry.object
    local root=source and (findWingRoot(source) or getPart(source))
    if not root then return nil end
    local rest=wingRestFrames(source,root)
    local mounts=accessoryRig.mounts(source,ch,"Accessories")
    local picked=accessoryRig.bestMount(mounts,root)
    if picked and rest[picked] then
        local m=mounts[picked]
        return m.target,m.offset*rest[picked]:Inverse(),"Bambietta: "..m.method
    end
    local target,offset=accessoryRig.memory(source,root,ch,"Accessories")
    if target and offset then return target,offset,"Bambietta: learned mount" end
    local reference=wingRootOnCharacter(ch,"Bambietta's Wings")
    local cf,method=wingOffset(source,root,torso,reference,rest)
    if not cf then return nil end
    local adj=wingAdjustments["Bambietta's Wings"]
    if adj then
        cf=CFrame.new(0,adj.height,adj.depth)*cf*CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),0)
    end
    return torso,cf,"Bambietta: "..method.." (shared estimate)"
end
accessoryRig.ingest()
function accessoryRig.animated(r)
    if r.isWing then return settings.animateWings end
    return settings.animateAccessories
end
-- Only use clips explicitly supplied with the same cosmetic. Ambiguous sets
-- are left static rather than guessing a clip or borrowing another rig's asset.
function accessoryRig.originalClip(model)
    local all,idle,loop={}, {}, {}
    local seen={}
    for _,obj in ipairs(model:GetDescendants()) do
        if obj:IsA("Animation") and obj.AnimationId~="" then
            local id=obj.AnimationId
            local row=seen[id]
            if not row then
                row={animation=obj,idle=false,loop=false}
                seen[id]=row; table.insert(all,row)
            end
            local name=obj.Name:lower()
            row.idle=row.idle or name:find("idle",1,true)~=nil
            row.loop=row.loop or name:find("loop",1,true)~=nil
                or name:find("flap",1,true)~=nil or name:find("sway",1,true)~=nil
        end
    end
    for _,row in ipairs(all) do
        if row.idle then table.insert(idle,row) end
        if row.loop then table.insert(loop,row) end
    end
    if #all==1 then return all[1].animation end
    if #idle==1 then return idle[1].animation end
    if #idle==0 and #loop==1 then return loop[1].animation end
    return nil,#all==0 and "Static: no original clip" or "Static: ambiguous original clips"
end
function accessoryRig.restorePose(r)
    for _,item in ipairs(r.restJoints) do
        if item.joint.Parent then item.joint.Transform=item.rest end
    end
end
function accessoryRig.startOriginal(r)
    if r.track or r.clipAttempted or not accessoryRig.animated(r) then return end
    r.clipAttempted=true
    local candidate,reason=accessoryRig.originalClip(r.visual)
    local observed=accessoryRig.animationData(r.sourceName)
    if observed then
        candidate=Instance.new("Animation")
        candidate.Name="ObservedOriginalAnimation"
        candidate.AnimationId=observed.id
        candidate.Parent=r.visual
    end
    if not candidate then r.mode=reason; return end
    r.originalAnimationId=candidate.AnimationId
    local ok,track=pcall(function() return r.animator:LoadAnimation(candidate) end)
    if not ok or not track then
        r.mode="Static: original clip unavailable"
        warn("[V7.0 Original Animation]",r.sourceName,track)
        return
    end
    local played,err=pcall(function()
        if observed then
            -- Explicit observed metadata wins; when logs omit loop state use a
            -- continuous cosmetic loop, and leave unknown priority unchanged.
            track.Looped=observed.looped~=false
            if type(observed.priority)=="string" then
                local valid,p=pcall(function() return Enum.AnimationPriority[observed.priority] end)
                if valid and p then track.Priority=p end
            end
            track:Play(.15,1,observed.speed)
        else track:Play(.15) end
    end)
    if not played then
        pcall(function() track:Destroy() end)
        r.mode="Static: original clip could not play"
        warn("[V7.0 Original Animation]",r.sourceName,err)
        return
    end
    r.track=track; r.trackStarted=os.clock(); r.mode="Original clip: loading"
end
local function buildWings(source,ch,cat,generic)
    local torso=ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
    local originalRoot=generic and accessoryRig.root(source) or (findWingRoot(source) or getPart(source))
    if not torso or not originalRoot then return false end
    local observed=accessoryRig.mounts(source,ch,cat)
    local preset=nil
    local ref,refModel,offset,offsetMode,calibration
    if generic then ref,refModel=accessoryRig.reference(ch,source.Name)
    else ref,refModel=wingRootOnCharacter(ch,source.Name) end
    if not generic and source.Name=="Ulquiorra's Wings" then
        local target,cf,method=accessoryRig.bambiettaMount(ch,torso)
        if target and cf then
            preset="Bambietta"
            torso,offset,offsetMode=target,cf,method
        end
    end
    local chosen=not preset and accessoryRig.bestMount(observed,originalRoot)
    if preset=="Bambietta" then
        -- Fixed shared mount: do not follow the other model's live joints.
    elseif chosen then
        originalRoot=chosen
        local m=observed[chosen]
        torso,offset,offsetMode,calibration=m.target,m.offset,m.method,true
    else
        if generic then torso,offset,offsetMode=accessoryRig.anchor(source,originalRoot,ch,ref,refModel,cat)
        else offset,offsetMode=wingOffset(source,originalRoot,torso,ref,wingRestFrames(source,originalRoot)) end
        local measuredTarget,measuredOffset,learned=accessoryRig.memory(source,originalRoot,ch,cat)
        if measuredTarget then torso,offset,offsetMode,calibration=measuredTarget,measuredOffset,"Learned mount",learned end
    end
    if not torso or not offset then return false end
    local cloned=source:Clone()
    if not cloned then return false end
    local model=cloned
    if not cloned:IsA("Model") then
        model=Instance.new("Model")
        cloned.Parent=model
    end
    model.Name=(generic and "Preview_Accessory_" or "Preview_Wings_")..source.Name
    local root=accessoryRig.uniquePart(cloned,nil,accessoryRig.rootKey(source,originalRoot))
    if not root then root=generic and accessoryRig.root(cloned) or (findWingRoot(model) or getPart(model)) end
    if not root then model:Destroy(); return false end
    -- Strip executable behavior and external connections. Keep the complete visual rig.
    for _,obj in ipairs(model:GetDescendants()) do
        if obj:IsA("LuaSourceContainer") or obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")
            or obj:IsA("BindableEvent") or obj:IsA("BindableFunction")
            or obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") or obj:IsA("Sound") then
            obj:Destroy()
        elseif obj:IsA("JointInstance") or obj:IsA("WeldConstraint") then
            if not obj.Part0 or not obj.Part1 or not obj.Part0:IsDescendantOf(model)
                or not obj.Part1:IsDescendantOf(model) then obj:Destroy() end
        elseif obj:IsA("Constraint") then
            -- The preview is not a physics mechanism.
            obj:Destroy()
        end
    end
    local allParts=parts(model)
    local relative=wingRestFrames(model,root)
    for _,p in ipairs(allParts) do
        p.Anchored=true
        p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
        p.Massless=true; p.CastShadow=false; p.LocalTransparencyModifier=0
    end
    -- Connect only isolated visual assemblies; preserve existing internal joints.
    local graph={}
    for _,p in ipairs(allParts) do graph[p]={} end
    for _,j in ipairs(model:GetDescendants()) do
        if (j:IsA("JointInstance") or j:IsA("WeldConstraint")) and graph[j.Part0] and graph[j.Part1] then
            table.insert(graph[j.Part0],j.Part1); table.insert(graph[j.Part1],j.Part0)
        end
    end
    local seen,component={},{}
    local function visit(start,owner)
        if seen[start] then return end
        seen[start]=true; component[start]=owner
        for _,p in ipairs(graph[start]) do visit(p,owner) end
    end
    visit(root,root)
    local extras,extraByRoot={},{}
    if not preset then
        for _,p in ipairs(parts(source)) do
            local m=observed[p]
            if m and p~=originalRoot then
                local copy=accessoryRig.uniquePart(cloned,nil,accessoryRig.rootKey(source,p))
                if copy and not seen[copy] then
                    local extra={root=copy,target=m.target,offset=m.offset}
                    table.insert(extras,extra); extraByRoot[copy]=extra; visit(copy,copy)
                elseif copy and seen[copy] and component[copy]==root and m.target~=torso then
                    warn("[V7.0 Mount] Connected component has another body attachment",source.Name,p.Name)
                end
            end
        end
    end
    for _,p in ipairs(allParts) do
        if not seen[p] then
            local w=Instance.new("Weld")
            w.Name="PreviewInternalWeld"; w.Part0=root; w.Part1=p
            w.C0=relative[p]; w.Parent=root
            visit(p,root)
        end
    end
    -- Scale the whole stripped preview model before animation playback.
    -- Internal Motor6Ds, attachments and bones remain part of the same rig.
    local fitName=states[cat].buildItem or source.Name
    local adjustment=cosmeticFit.get(cat,fitName)
    model.PrimaryPart=root
    local scaleFailed=false
    if adjustment.scale~=1 then
        local ok=pcall(function() model:ScaleTo(model:GetScale()*adjustment.scale) end)
        if ok then relative=wingRestFrames(model,root)
        else
            adjustment.scale=1
            scaleFailed=true
            warn("[V7.0 Visual fit] Model scale unavailable:",source.Name)
        end
    end
    local r={visual=model,target=torso,offset=offset,reference=ref,wingRig=true,isWing=not generic,isTail=generic and accessoryRig.isTail(source.Name),root=root,restJoints={},posePairs={},mode="Static",referenceModel=refModel,sourceName=source.Name,offsetMode=offsetMode,captured=calibration,preset=preset,sourceRoot=originalRoot,sourceTemplate=source,extraMounts=extras,cosmeticAdjustment=adjustment,fitName=fitName,scaleFailed=scaleFailed}
    local world=wingWorld(torso,r)
    for _,p in ipairs(allParts) do
        local extra=extraByRoot[component[p]]
        if extra then p.CFrame=extra.target.CFrame*cosmeticFit.transform(extra.offset,adjustment)*relative[extra.root]:Inverse()*relative[p]
        else p.CFrame=world*relative[p] end
    end
    if not root:IsA("MeshPart") and (root.Name=="RootPart" or root.Name=="Root") then root.Transparency=1 end
    model.PrimaryPart=root
    model.Parent=overlay
    for _,p in ipairs(allParts) do p.Anchored=(p==root or extraByRoot[p]~=nil) end
    -- Register immediately so cleanup also covers an animation load failure.
    table.insert(states[cat].records,r)
    local animator=model:FindFirstChildWhichIsA("Animator",true)
    if not animator then
        local controller=model:FindFirstChildWhichIsA("AnimationController",true)
        if not controller then controller=Instance.new("AnimationController",model) end
        animator=Instance.new("Animator",controller)
    end
    r.animator=animator
    -- Match actual observed joints on the very same accessory by class and
    -- relative path. Do not retarget one accessory's motion to a different one.
    local referenceJoints={}
    local duplicate={}
    if refModel then
        for _,obj in ipairs(refModel:GetDescendants()) do
            if obj:IsA("Bone") or obj:IsA("Motor6D") then
                local key=relativeKey(obj,refModel)
                if referenceJoints[key] then duplicate[key]=true end
                referenceJoints[key]=obj
            end
        end
    end
    local destKeys={}
    for _,obj in ipairs(model:GetDescendants()) do
        if obj:IsA("Bone") or obj:IsA("Motor6D") then
            table.insert(r.restJoints,{joint=obj,rest=obj.Transform})
            local key=relativeKey(obj,cloned)
            if destKeys[key] then duplicate[key]=true end
            destKeys[key]=obj
        end
    end
    for key,obj in pairs(destKeys) do
        local match=not duplicate[key] and referenceJoints[key]
        if match then table.insert(r.posePairs,{dst=obj,src=match}) end
    end
    if not accessoryRig.animated(r) then
        r.mode="Static: animation disabled"
    elseif #r.posePairs>0 and #r.posePairs==#r.restJoints then
        r.mode="Observed original pose"
    else
        accessoryRig.startOriginal(r)
    end
    if r.isWing and settings.replaceWings then
        for _,obj in ipairs(ch:GetChildren()) do
            if (obj:IsA("Model") or obj:IsA("Accessory")) and isWings(obj.Name) then
                for _,p in ipairs(parts(obj)) do hide(cat,p) end
            end
        end
    end
    print("[V7.0 Accessories]",source.Name,torso.Name,offsetMode,r.mode,"joints",#r.restJoints,"matched",#r.posePairs)
    return true
end
local function buildAccessory(source,ch,cat)
    if cat=="Accessories" and isWings(source.Name) then return buildWings(source,ch,cat) end
    if cat=="Accessories" or cat=="Cloaks" then
        local animated=accessoryRig.animationData(source.Name) or accessoryRig.isTail(source.Name) or source:FindFirstChildWhichIsA("Bone",true)
            or source:FindFirstChildWhichIsA("Motor6D",true) or source:FindFirstChildWhichIsA("AnimationController",true)
        local sourceRoot=accessoryRig.root(source)
        if animated and sourceRoot then return buildWings(source,ch,cat,true) end
        if sourceRoot and (accessoryRig.mountIndex[source.Name] or accessoryRig.dbMounts[source.Name]) then
            return buildWings(source,ch,cat,true)
        end
        if bodyGroups(source,ch,cat)>0 then return true end
        if accessoryRig.root(source) then return buildWings(source,ch,cat,true) end
    elseif bodyGroups(source,ch,cat)>0 then return true end
    local anchor=accessoryAnchor
    if cat=="Cloaks" then anchor="UpperTorso"
    elseif anchor=="Auto" then anchor="Head" end
    local t=ch:FindFirstChild(anchor)
    local a=getPart(source,"RootPart") or getPart(source,"Part") or getPart(source,"Handle") or getPart(source)
    local offset=CFrame.new()
    if a then
        for _,att in ipairs(a:GetChildren()) do
            if att:IsA("Attachment") then
                local found=false
                for _,body in ipairs(ch:GetChildren()) do
                    if body:IsA("BasePart") then
                        local match=body:FindFirstChild(att.Name)
                        if match and match:IsA("Attachment") then
                            t=body; offset=match.CFrame*att.CFrame:Inverse(); found=true; break
                        end
                    end
                end
                if found then break end
            end
        end
    end
    if not t or not t:IsA("BasePart") then return false end
    local before=#states[cat].records
    if a then
        for _,p in ipairs(parts(source)) do
            if p.Transparency<1 then copyVisual(cat,p,t,offset*a.CFrame:ToObjectSpace(p.CFrame),false,false) end
        end
    end
    local emitters=source:GetDescendants()
    table.insert(emitters,1,source)
    for _,e in ipairs(emitters) do
        if e:IsA("ParticleEmitter") then
            local clone=e:Clone()
            if clone then
                local v=Instance.new("Part")
                v.Name="Preview_Effect_"..cat
                v.Size=Vector3.new(.2,.2,.2); v.Transparency=1
                v.Anchored=true; v.CanCollide=false; v.CanTouch=false; v.CanQuery=false
                local effectOffset=offset
                local ep=e.Parent
                if ep and ep:IsA("Attachment") then
                    if a and ep.Parent and ep.Parent:IsA("BasePart") then effectOffset=offset*a.CFrame:ToObjectSpace(ep.Parent.CFrame)*ep.CFrame else effectOffset=offset*ep.CFrame end
                elseif a and ep and ep:IsA("BasePart") then effectOffset=offset*a.CFrame:ToObjectSpace(ep.CFrame) end
                clone.Enabled=true; clone.Parent=v
                addRecord(cat,v,t,effectOffset,false,1)
            end
        end
    end
    return #states[cat].records>before
end
local function gearTarget(rig,cat)
    local wrapper = rig:FindFirstChild(cat=="ODM" and "ODMG" or "Cannisters")
    local t = namedModel(wrapper,"LowerTorso")
    if t then return t end
    local hint = cat=="ODM" and "3dmg" or "RightScabbard"
    for _,m in ipairs(rig:GetChildren()) do
        if m.Name=="LowerTorso" and m:IsA("Model") and getPart(m,hint) then return m end
    end
end
local function buildGear(source,rig,cat)
    local t=gearTarget(rig,cat)
    if not t then return end
    local candidates={source}
    for _,g in ipairs(source:GetDescendants()) do
        if g.Name=="LowerTorso" and (g:IsA("Model") or g:IsA("Folder")) then table.insert(candidates,g) end
    end
    local s,best=source,-1
    for _,g in ipairs(candidates) do
        local hits=0
        for _,p in ipairs(parts(t)) do
            if p.Name~="LowerTorso" and getPart(g,p.Name) then hits+=1 end
        end
        if hits>=best then s,best=g,hits end
    end
    local ta=getPart(t,"LowerTorso")
    local sa=getPart(s,"LowerTorso")
    for _,p in ipairs(parts(t)) do
        if p~=ta then
            local template=getPart(s,p.Name)
            if template then
                local offset=CFrame.new()
                if ta and sa then offset=p.CFrame:ToObjectSpace(ta.CFrame * sa.CFrame:ToObjectSpace(template.CFrame)) end
                if copyVisual(cat,template,p,offset,true,true) then
                    local r=states[cat].records[#states[cat].records]
                    r.fitPivot=ta or p
                end
            end
        end
    end
end
-- Visual-only attack aura layer. The native Trail Enabled state remains untouched.
local auraAttack={inputUntil=0,nextAnimCheck=0,animationActive=false,character=nil}
function auraAttack.attackName(name)
    local n=string.lower(tostring(name or ""))
    return n:find("slash",1,true)~=nil or n:find("swing",1,true)~=nil
        or n:find("attack",1,true)~=nil or n:match("^m1[%s_%d]*$")~=nil
end
function auraAttack.attackEmitter(emitter)
    return emitter:GetAttribute("AttackOnly")==true or auraAttack.attackName(emitter.Name)
        or string.lower(emitter.Name)=="burst"
end
function auraAttack.findNative(handModel)
    if not handModel or not handModel.Parent then return nil end
    local best
    for _,obj in ipairs(handModel:GetDescendants()) do
        if obj:IsA("Trail") and obj.Attachment0 and obj.Attachment1
            and obj.Attachment0:IsDescendantOf(handModel) and obj.Attachment1:IsDescendantOf(handModel) then
            if obj.Name=="Trail" then return obj end
            if not best or auraAttack.attackName(obj.Name) then best=obj end
        end
    end
    return best
end
function auraAttack.findTemplate(source)
    if source:IsA("Trail") then return source end
    local best
    for _,obj in ipairs(source:GetDescendants()) do
        if obj:IsA("Trail") then
            if auraAttack.attackName(obj.Name) or obj.Name=="Trail" then return obj end
            best=best or obj
        end
    end
    return best
end
function auraAttack.attach(source,handModel,records,emitters,template)
    if #records==0 then return end
    local carrier=records[1].visual
    local native=auraAttack.findNative(handModel)
    local trail=(template and template:Clone()) or (native and native:Clone()) or Instance.new("Trail")
    for _,child in ipairs(trail:GetChildren()) do child:Destroy() end
    trail.Name="Preview_Aura_AttackTrail"
    trail.Enabled=false
    -- Full distance between attachments: inherited WidthScale could shrink
    -- a correctly fitted trail to just a fraction of the weapon.
    trail.WidthScale=NumberSequence.new(1)
    local a0=Instance.new("Attachment",carrier); a0.Name="Preview_SlashStart"
    local a1=Instance.new("Attachment",carrier); a1.Name="Preview_SlashEnd"
    trail.Attachment0=a0; trail.Attachment1=a1
    if not template then
        -- No aura-specific slash template: use the game's trail shape when available,
        -- and derive the tint from the selected aura. A textured emitter can differ in hue.
        if emitters[1] then trail.Color=emitters[1].Color end
        trail.Lifetime=math.clamp(native and native.Lifetime or .20,.08,.40)
        if not native then
            trail.FaceCamera=true
            trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(.65,.4),NumberSequenceKeypoint.new(1,1)})
        end
    end
    trail.Parent=carrier
    local group={hand=handModel,records=records,carrier=carrier,trail=trail,a0=a0,a1=a1,native=native,baseLifetime=trail.Lifetime,active=false,nextFind=0,lastBurst=-math.huge,bladeMap=states.Blades.visualByTarget}
    local s=states.Auras
    s.attackHands=s.attackHands or {}
    table.insert(s.attackHands,group)
end
function auraAttack.noteInput()
    if settings.attackAuraEffects and settings.attackAuraFallback and states.Auras.selected then
        auraAttack.inputUntil=os.clock()+.28
    end
end
function auraAttack.namedAnimation(now)
    local ch=player.Character
    if auraAttack.character~=ch then
        auraAttack.character=ch; auraAttack.nextAnimCheck=0; auraAttack.animationActive=false
        auraAttack.inputUntil=0
    end
    if now<auraAttack.nextAnimCheck then return auraAttack.animationActive end
    auraAttack.nextAnimCheck=now+.08
    auraAttack.animationActive=false
    local humanoid=ch and ch:FindFirstChildOfClass("Humanoid")
    local animator=humanoid and humanoid:FindFirstChildOfClass("Animator")
    if animator then
        for _,track in ipairs(animator:GetPlayingAnimationTracks()) do
            if track.IsPlaying and (auraAttack.attackName(track.Name)
                or (track.Animation and auraAttack.attackName(track.Animation.Name))) then
                auraAttack.animationActive=true; break
            end
        end
    end
    return auraAttack.animationActive
end
function auraAttack.visibleRecord(group)
    local best,score
    for _,r in ipairs(group.records) do
        if r.visual.Parent and r.target.Parent and r.target.Transparency<.99
            and bladeFit.rendered(r.target).Transparency<.99 then
            local size=r.visual.Size
            local length=math.max(size.X,size.Y,size.Z)
            if not best or length>score then best=r; score=length end
        end
    end
    return best
end
-- Native attack timing is independent of the custom trail's geometry.
-- Fit a single continuous ribbon to the complete displayed weapon on each hand.
-- Bounds use each rendered part's oriented box, not its original hitbox size.
function auraAttack.weaponBounds(group,visible)
    local ref=visible.visual.CFrame
    local lo=Vector3.new(math.huge,math.huge,math.huge)
    local hi=Vector3.new(-math.huge,-math.huge,-math.huge)
    local count=0
    local function include(cf,size)
        local localCF=ref:ToObjectSpace(cf)
        local half=size*.5
        local x,y,z=localCF.RightVector,localCF.UpVector,localCF.LookVector
        -- Exact projection of an oriented part box into the reference axes.
        local radius=Vector3.new(
            math.abs(x.X)*half.X+math.abs(y.X)*half.Y+math.abs(z.X)*half.Z,
            math.abs(x.Y)*half.X+math.abs(y.Y)*half.Y+math.abs(z.Y)*half.Z,
            math.abs(x.Z)*half.X+math.abs(y.Z)*half.Y+math.abs(z.Z)*half.Z)
        local a,b=localCF.Position-radius,localCF.Position+radius
        lo=Vector3.new(math.min(lo.X,a.X),math.min(lo.Y,a.Y),math.min(lo.Z,a.Z))
        hi=Vector3.new(math.max(hi.X,b.X),math.max(hi.Y,b.Y),math.max(hi.Z,b.Z))
        count+=1
    end
    for _,r in ipairs(group.records) do
        if r.target.Parent and r.visual.Parent and r.target.Transparency<.99 then
            local rendered=bladeFit.rendered(r.target)
            if rendered.Parent and rendered.Transparency<.99 then
                -- Carriers are already fitted to the resized/rotated visual parts,
                -- with independent aura offsets and scale applied this frame.
                include(r.visual.CFrame,r.visual.Size)
            end
        end
    end
    if count==0 then return nil end
    local adj=visible.auraAdjustment
    local h=getPart(group.hand,"Handle")
    local grip=nil
    if h and h.Parent and h.Transparency<.99 then
        local shown=bladeFit.rendered(h)
        if shown and shown.Parent and shown.Transparency<.99 then
            local cf=shown.CFrame*CFrame.new(adj.x,adj.y,adj.z)
                *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll))
            include(cf,shown.Size*adj.scale)
            grip=cf.Position
        end
    end
    local center=(lo+hi)*.5
    local size=hi-lo
    local axis
    if size.X>=size.Y and size.X>=size.Z then axis=Vector3.new(size.X*.5,0,0)
    elseif size.Y>=size.Z then axis=Vector3.new(0,size.Y*.5,0)
    else axis=Vector3.new(0,0,size.Z*.5) end
    if axis.Magnitude<.005 then return nil end
    local a=ref:PointToWorldSpace(center-axis)
    local b=ref:PointToWorldSpace(center+axis)
    if grip and (b-grip).Magnitude<(a-grip).Magnitude then a,b=b,a end
    return a,b
end
function auraAttack.endpoints(group,visible)
    local a,b=auraAttack.weaponBounds(group,visible)
    if not a or not b then return false end
    local adj=visible.auraAdjustment
    local mid=(a+b)*.5
    a=mid+(a-mid)*adj.trailSpan
    b=mid+(b-mid)*adj.trailSpan
    group.a0.Position=group.carrier.CFrame:PointToObjectSpace(a)
    group.a1.Position=group.carrier.CFrame:PointToObjectSpace(b)
    local life=math.clamp(group.baseLifetime*adj.trailTime,.02,2)
    if group.trail.Lifetime~=life then group.trail.Lifetime=life end
    return true
end
function auraAttack.scaleSequence(sequence,scale)
    local points={}
    for _,point in ipairs(sequence.Keypoints) do
        table.insert(points,NumberSequenceKeypoint.new(point.Time,math.max(0,point.Value*scale),math.max(0,point.Envelope*scale)))
    end
    return NumberSequence.new(points)
end
-- Calibrate a stable root-local body volume from the rest joints, not the
-- current running/swinging pose. Cache it across manual aura adjustments.
-- Only direct avatar body parts are included, not gear or cosmetics.
function auraFit.bodyBounds(r)
    local root=r.target
    local cached=auraFit.bodyMountCache[root]
    if cached then return cached.center,cached.size end
    local ch=root.Parent
    local graph={[root]={}}
    local body={}
    for _,p in ipairs(ch:GetChildren()) do
        if p:IsA("BasePart") and (bodyNames[p.Name] or p.Name=="Left Arm" or p.Name=="Right Arm"
            or p.Name=="Left Leg" or p.Name=="Right Leg") then
            body[#body+1]=p
            graph[p]=graph[p] or {}
        end
    end
    for _,j in ipairs(ch:GetDescendants()) do
        if j:IsA("Motor6D") and graph[j.Part0] and graph[j.Part1] then
            local a,b=j.Part0,j.Part1
            local cf=j.C0*j.C1:Inverse()
            table.insert(graph[a],{part=b,cf=cf})
            table.insert(graph[b],{part=a,cf=cf:Inverse()})
        end
    end
    local rest={[root]=CFrame.new()}
    local queue={root}
    local i=1
    while i<=#queue do
        local p=queue[i]; i+=1
        for _,edge in ipairs(graph[p]) do
            if not rest[edge.part] then
                rest[edge.part]=rest[p]*edge.cf
                table.insert(queue,edge.part)
            end
        end
    end
    local lo=Vector3.new(math.huge,math.huge,math.huge)
    local hi=Vector3.new(-math.huge,-math.huge,-math.huge)
    local count=0
    for _,p in ipairs(body) do
        -- If a rig lacks a rest joint, use its current root-relative position
        -- once. Never repeatedly sample animation-dependent positions.
        local cf=rest[p] or root.CFrame:ToObjectSpace(p.CFrame)
        if cf.Position.Magnitude<15 then
            local half=p.Size*.5
            local x,y,z=cf.RightVector,cf.UpVector,cf.LookVector
            local radius=Vector3.new(
                math.abs(x.X)*half.X+math.abs(y.X)*half.Y+math.abs(z.X)*half.Z,
                math.abs(x.Y)*half.X+math.abs(y.Y)*half.Y+math.abs(z.Y)*half.Z,
                math.abs(x.Z)*half.X+math.abs(y.Z)*half.Y+math.abs(z.Z)*half.Z)
            local a,b=cf.Position-radius,cf.Position+radius
            lo=Vector3.new(math.min(lo.X,a.X),math.min(lo.Y,a.Y),math.min(lo.Z,a.Z))
            hi=Vector3.new(math.max(hi.X,b.X),math.max(hi.Y,b.Y),math.max(hi.Z,b.Z))
            count+=1
        end
    end
    local center,size
    if count==0 then center=Vector3.zero; size=Vector3.new(3,5,2)
    else
        center=(lo+hi)*.5
        local extent=hi-lo
        size=Vector3.new(math.clamp(extent.X+.35,.25,30),math.clamp(extent.Y+.35,.25,30),math.clamp(extent.Z+.35,.25,30))
    end
    auraFit.bodyMountCache[root]={center=center,size=size}
    return center,size
end
function auraAttack.fitCarrier(r)
    local displayed=r.bodyAura and r.target or bladeFit.rendered(r.target)
    if not displayed or not displayed.Parent then return end
    local adj=r.auraAdjustment
    local base=r.target.Size
    local size=displayed.Size
    local center=Vector3.zero
    if r.bodyAura then
        center,size=auraFit.bodyBounds(r)
        base=size
    end
    size=size*adj.scale
    r.visual.CFrame=displayed.CFrame*CFrame.new(center+Vector3.new(adj.x,adj.y,adj.z))
        *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll))
    local ratio=Vector3.new(size.X/math.max(base.X,.01),size.Y/math.max(base.Y,.01),size.Z/math.max(base.Z,.01))
    local scale=math.clamp(math.max(size.X,size.Y,size.Z)/math.max(base.X,base.Y,base.Z,.01)*adj.particle,.05,16)
    if r.visual.Size~=size then r.visual.Size=size end
    if r.lastAuraRatio and (ratio-r.lastAuraRatio).Magnitude<.001 and math.abs(scale-(r.lastParticleScale or 1))<.001 then return end
    r.lastAuraRatio=ratio; r.lastParticleScale=scale
    for _,binding in ipairs(r.auraBindings or {}) do
        if binding.emitter.Parent then
            binding.emitter.Size=auraAttack.scaleSequence(binding.size,scale)
            binding.emitter.Rate=math.clamp(binding.rate*adj.rate,0,1000)
            if binding.attachment and binding.attachment.Parent then
                local cf=binding.frame
                binding.attachment.CFrame=CFrame.new(cf.Position*ratio)*cf.Rotation
            end
        end
    end
end
-- Suppress only the local rig's blade VFX, never the native Enabled attack signal.
auraFit.invisible=NumberSequence.new(1)
function auraFit.fullyHidden(sequence)
    for _,k in ipairs(sequence.Keypoints) do
        if k.Value<1 or k.Envelope~=0 then return false end
    end
    return true
end
function auraFit.restoreOne(obj,entry)
    if obj.Parent then
        pcall(function()
            if auraFit.fullyHidden(obj.Transparency) then obj.Transparency=entry.original end
        end)
    end
    auraFit.originals[obj]=nil
end
function auraFit.restoreOriginal()
    for obj,entry in pairs(auraFit.originals) do auraFit.restoreOne(obj,entry) end
    auraFit.nextOriginalScan=0
end
function auraFit.isBladeVfx(obj,handModel,native,replaceNative)
    if not (obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")) then return false end
    if obj==native then return replaceNative end
    local p=obj
    local inBlade,inHandle,namedAura=false,false,false
    while p and p~=handModel do
        local n=p.Name:lower()
        if p:IsA("BasePart") and p.Name:match("^Blade_%d+$") then inBlade=true end
        if p:IsA("BasePart") and p.Name=="Handle" then inHandle=true end
        if n:find("aura",1,true) then namedAura=true end
        p=p.Parent
    end
    if p~=handModel then return false end
    return inBlade or (inHandle and namedAura)
end
function auraFit.syncOriginal(now)
    local state=states.Auras
    if not settings.hideOriginalBladeAura or not state.selected or #state.records==0 then
        if next(auraFit.originals) then auraFit.restoreOriginal() end
        return
    end
    local rig=getRig()
    if not rig then auraFit.restoreOriginal(); return end
    if now>=auraFit.nextOriginalScan then
        auraFit.nextOriginalScan=now+.35
        local wanted={}
        for _,side in ipairs({"Left","Right"}) do
            local model=hand(rig,side)
            if model then
                local native=auraAttack.findNative(model)
                local replaceNative=false
                for _,group in ipairs(state.attackHands or {}) do
                    if group.hand==model and group.trail.Parent and settings.attackAuraEffects then replaceNative=true; break end
                end
                for _,obj in ipairs(model:GetDescendants()) do
                    if auraFit.isBladeVfx(obj,model,native,replaceNative) then wanted[obj]=true end
                end
            end
        end
        for obj,entry in pairs(auraFit.originals) do
            if not wanted[obj] then auraFit.restoreOne(obj,entry) end
        end
        for obj in pairs(wanted) do
            if not auraFit.originals[obj] then
                local ok,value=pcall(function() return obj.Transparency end)
                if ok then auraFit.originals[obj]={original=value} end
            end
        end
    end
    for obj,entry in pairs(auraFit.originals) do
        if obj.Parent then
            pcall(function()
                local current=obj.Transparency
                if not auraFit.fullyHidden(current) then
                    entry.original=current
                    obj.Transparency=auraFit.invisible
                end
            end)
        else auraFit.originals[obj]=nil end
    end
end

function auraAttack.burst(group,visible,now)
    if performance.options.particles<=0 or visible.auraAdjustment.rate<=0 or now-group.lastBurst<.15 then return end
    group.lastBurst=now
    -- One visible blade piece per hand, not every Blade_N segment.
    local emitters=visible.attackEmitters
    if not emitters or #emitters==0 then emitters=visible.idleEmitters end
    local remaining=40
    for _,e in ipairs(emitters or {}) do
        if e.Parent and remaining>0 then
            local count=e:GetAttribute("EmitCount")
            if type(count)~="number" or count~=count then
                local base=performance.original(e,"Rate",e.Rate)
                count=math.clamp(math.floor(base*.10+.5),1,12)
            else count=count*visible.auraAdjustment.rate end
            count=math.min(remaining,math.clamp(math.floor(count*performance.options.particles+.5),1,24))
            e:Emit(count); remaining=remaining-count
        end
    end
end
function auraAttack.update(now)
    local groups=states.Auras.attackHands
    if not groups then return end
    local named=settings.attackAuraFallback and settings.attackAuraEffects and auraAttack.namedAnimation(now)
    local fallback=settings.attackAuraFallback and (named or now<auraAttack.inputUntil)
    for _,group in ipairs(groups) do
        if group.carrier.Parent and group.trail.Parent then
            local visible=auraAttack.visibleRecord(group)
            if not group.native or not group.native.Parent or not group.native:IsDescendantOf(group.hand) then
                if now>=group.nextFind then group.native=auraAttack.findNative(group.hand); group.nextFind=now+.5 end
            end
            local native=group.native
            local nativeActive=native and native.Parent and native.Enabled==true
            -- A resize, weapon swap or reset creates a new blade-map table.
            -- Discard old samples rather than stretching a previous-size ribbon.
            if group.bladeMap~=states.Blades.visualByTarget then
                group.trail:Clear()
                group.bladeMap=states.Blades.visualByTarget
                group.active=false
            end
            local fitted=visible~=nil and auraAttack.endpoints(group,visible)
            local active=settings.attackAuraEffects and fitted and (nativeActive or fallback) or false
            if active and not group.active then auraAttack.burst(group,visible,now) end
            if group.trail.Enabled~=active then group.trail.Enabled=active end
            if not fitted or not settings.attackAuraEffects then
                if group.active or not group.cleared then group.trail:Clear(); group.cleared=true end
            else group.cleared=false end
            group.active=active
        end
    end
end
-- One carrier per displayed blade piece; body auras get one character-volume carrier.
function auraFit.makeCarrier(source,target,emitters,side,body)
    local v=Instance.new("Part")
    v.Name=body and "Preview_BodyAura" or "Preview_Aura"
    v.Size=target.Size
    v.Anchored=true
    v.CanCollide=false
    v.CanTouch=false
    v.CanQuery=false
    v.CastShadow=false
    v.Transparency=1
    local idle,attack,bindings={},{},{}
    for _,e in ipairs(emitters) do
        local clone=e:Clone()
        if clone then
            for _,child in ipairs(clone:GetChildren()) do child:Destroy() end
            local onlyAttack=not body and auraAttack.attackEmitter(e)
            clone.Enabled=not onlyAttack and (body or target.Transparency<.99)
            local binding={emitter=clone,size=e.Size,rate=e.Rate}
            if body then
                -- A BasePart volume, rather than a point attachment, surrounds the avatar.
                clone.Parent=v
                -- Keep previously emitted particles in the local carrier frame.
                -- Separate guarded properties so a shape compatibility failure
                -- cannot prevent locking particles to the avatar.
                pcall(function() clone.LockedToPart=true end)
                pcall(function() clone.VelocityInheritance=0 end)
                pcall(function() clone.Shape=Enum.ParticleEmitterShape.Box end)
                pcall(function() clone.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume end)
            elseif e.Parent and e.Parent:IsA("Attachment") then
                local a=Instance.new("Attachment",v)
                a.CFrame=e.Parent.CFrame
                clone.Parent=a
                binding.attachment=a; binding.frame=e.Parent.CFrame
            else clone.Parent=v end
            table.insert(bindings,binding)
            table.insert(onlyAttack and attack or idle,clone)
        end
    end
    addRecord("Auras",v,target,CFrame.new(),false,1)
    local r=states.Auras.records[#states.Auras.records]
    r.idleEmitters=idle; r.attackEmitters=attack; r.auraBindings=bindings
    r.bodyAura=body
    r.auraAdjustment=auraFit.get(source.Name,side)
    auraAttack.fitCarrier(r)
    return r
end
local function buildAura(source,rig)
    local emitters={}
    if source:IsA("ParticleEmitter") then table.insert(emitters,source) end
    for _,e in ipairs(source:GetDescendants()) do if e:IsA("ParticleEmitter") then table.insert(emitters,e) end end
    if auraFit.isBody(source.Name) then
        local ch=player.Character
        local root=ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"))
        if root and root:IsA("BasePart") and #emitters>0 then
            auraFit.makeCarrier(source,root,emitters,"Body",true)
        end
        return
    end
    local template=auraAttack.findTemplate(source)
    for _,side in ipairs({"Left","Right"}) do
        local t=hand(rig,side)
        if t then
            local records={}
            for _,p in ipairs(parts(t)) do
                if p.Name:match("^Blade_%d+$") and (#emitters>0 or template) then
                    table.insert(records,auraFit.makeCarrier(source,p,emitters,side,false))
                end
            end
            auraAttack.attach(source,t,records,emitters,template)
        end
    end
end
-- Finalize rigid pieces after the original clothing-fit calculation. Each rebuild
-- starts from fresh clones, so adjustments never compound.
function cosmeticFit.rigidWorld(r)
    local pivot=r.fitPivot
    if pivot and pivot.Parent and r.fitBaseOffset and r.cosmeticAdjustment then
        local base=pivot.CFrame:ToObjectSpace(r.target.CFrame*r.fitBaseOffset)
        return pivot.CFrame*cosmeticFit.transform(base,r.cosmeticAdjustment)
    end
    return r.target.CFrame*r.offset
end
function cosmeticFit.finish(cat,name,first)
    if not cosmeticFit.supported[cat] then return end
    local adj=cosmeticFit.get(cat,name)
    local s=states[cat]
    for i=first,#s.records do
        local r=s.records[i]
        r.fitName=name
        if not r.wingRig and not r.keepUnadjusted and not cosmeticFit.neutral(adj) then
            r.cosmeticAdjustment=adj
            if adj.scale~=1 then
                r.visual.Size=r.visual.Size*adj.scale
                local mesh=r.visual:FindFirstChildOfClass("SpecialMesh")
                if mesh and mesh.MeshType==Enum.MeshType.FileMesh then
                    mesh.Scale=mesh.Scale*adj.scale
                    mesh.Offset=mesh.Offset*adj.scale
                end
                for _,obj in ipairs(r.visual:GetDescendants()) do
                    if obj:IsA("ParticleEmitter") then obj.Size=auraAttack.scaleSequence(obj.Size,adj.scale) end
                end
            end
            if r.fitPivot and r.fitPivot.Parent then
                r.fitBaseOffset=r.offset
            else
                r.offset=cosmeticFit.transform(r.offset,adj)
            end
            r.visual.CFrame=cosmeticFit.rigidWorld(r)
        end
    end
end
-- A single accessory is a separate transaction. Keep previously built items
-- if this item's model or animation raises an error.
function cosmeticFit.destroyRecord(r)
    if r.track then pcall(function() r.track:Stop(0); r.track:Destroy() end) end
    if r.visual then r.visual:Destroy() end
end
function cosmeticFit.appendAccessory(ch,item)
    local st=states.Accessories
    local entry=sourceFor("Accessories",item)
    if not entry then return false,"Model unavailable here" end
    local first=#st.records+1
    local previousHidden=table.clone(st.hidden)
    local previousChildren={}
    for _,obj in ipairs(overlay:GetChildren()) do previousChildren[obj]=true end
    local previousItem=st.buildItem
    st.buildItem=item
    local ok,built=pcall(function()
        local made=buildAccessory(entry.object,ch,"Accessories")
        if not made or #st.records<first then return false end
        cosmeticFit.finish("Accessories",item,first)
        return true
    end)
    st.buildItem=previousItem
    if ok and built then return true,first end
    -- Roll back only records, preview instances and hide ownership added by this attempt.
    for i=#st.records,first,-1 do
        cosmeticFit.destroyRecord(st.records[i])
        table.remove(st.records,i)
    end
    for _,obj in ipairs(overlay:GetChildren()) do
        if not previousChildren[obj] then obj:Destroy() end
    end
    for p in pairs(st.hidden) do
        if not previousHidden[p] then
            local h=hiddenOwners[p]
            if h then
                h.owners.Accessories=nil
                if next(h.owners)==nil then
                    if p.Parent then p.LocalTransparencyModifier=h.original end
                    hiddenOwners[p]=nil
                end
            end
            st.hidden[p]=nil
        end
    end
    if not ok then warn("[V7.0 Accessory fit]",item,tostring(built)) end
    return false,ok and "No compatible parts" or "Model could not be rebuilt"
end
function cosmeticFit.accessoryMessage()
    local st=states.Accessories
    local built={}
    for _,r in ipairs(st.records) do
        if r.fitName and r.visual.Parent then built[r.fitName]=true end
    end
    local count=0
    for _ in pairs(built) do count+=1 end
    local failed=0
    for _ in pairs(st.itemErrors or {}) do failed+=1 end
    return string.format("%d/%d accessories | %d records",count,#accessoryList(st.selected),#st.records)
        ..(failed>0 and string.format(" | %d item(s) need attention",failed) or "")
end
function cosmeticFit.updateAccessory(name)
    local st=states.Accessories
    local ch=player.Character
    if not table.find(accessoryList(st.selected),name) then return false end
    if not ch or st.character~=ch or st.rig~=getRig() then return nil end
    local ok,first=cosmeticFit.appendAccessory(ch,name)
    st.itemErrors=st.itemErrors or {}
    if not ok then
        st.itemErrors[name]=first
        st.message=name..": "..first.." (other accessories kept)"
        return false
    end
    -- Replace only the edited item's old records. All other models and their
    -- original animation tracks stay running and retain their own settings.
    for i=first-1,1,-1 do
        local r=st.records[i]
        if r.fitName==name then
            cosmeticFit.destroyRecord(r)
            table.remove(st.records,i)
        end
    end
    st.itemErrors[name]=nil
    if st.missing then st.missing[name]=nil end
    st.message=cosmeticFit.accessoryMessage()
    return true
end
local function build(cat,name)
    clear(cat)
    local s=states[cat]
    if cat=="Accessories" then
        local ch=player.Character
        if not ch or not (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")) then return false,"Waiting for character" end
        local items=accessoryList(name)
        local count,missing=0,0
        s.missing={}; s.itemErrors={}
        for _,item in ipairs(items) do
            local ok,reason=cosmeticFit.appendAccessory(ch,item)
            if ok then count+=1
            else
                s.itemErrors[item]=reason
                if reason=="Model unavailable here" then missing+=1; s.missing[item]=true end
            end
        end
        s.character=ch; s.rig=getRig()
        if count==0 then return false,missing>0 and "Model unavailable here" or "No compatible parts" end
        return true,cosmeticFit.accessoryMessage()
    end
    local entry=sourceFor(cat,name)
    local source=entry and entry.object
    local ch=player.Character
    local rig=getRig()
    if not source then return false,"Model unavailable here" end
    if not ch then return false,"Waiting for character" end
    if cat=="Blades" or (cat=="Auras" and not auraFit.isBody(source.Name)) or cat=="ODM" or cat=="Canisters" then
        if not rig then return false,"Waiting for rig" end
    end
    s.buildItem=name
    if cat=="Blades" then buildBlades(source,rig)
    elseif cat=="Auras" then
        if auraFit.isBody(source.Name) and not (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")) then return false,"Waiting for character" end
        buildAura(source,rig)
    elseif clothingCats[cat] then
        local animated=cat=="Outfits" and accessoryRig.animationData(source.Name)
            and source:FindFirstChildWhichIsA("AnimationController",true)
        if animated and not cosmeticFit.keepFeet(source,cat) and accessoryRig.root(source) and next(accessoryRig.mounts(source,ch,cat)) then
            buildWings(source,ch,cat,true)
        else
            local count,covered=bodyGroups(source,ch,cat)
            if count>0 then hideOutfit(ch,covered,cat,cosmeticFit.keepFeet(source,cat)) end
        end
    elseif cat=="ODM" or cat=="Canisters" then buildGear(source,rig,cat)
    else buildAccessory(source,ch,cat) end
    cosmeticFit.finish(cat,name,1)
    s.buildItem=nil
    if #s.records==0 then return false,"No compatible parts" end
    s.rig=rig
    s.character=ch
    return true,string.format("%s | %d parts",name,#s.records)
end
local function apply(cat,name)
    if cat=="Outfits" then
        if states.Shirts.selected then reset("Shirts") end
        if states.Pants.selected then reset("Pants") end
    elseif cat=="Shirts" or cat=="Pants" then
        if states.Outfits.selected then reset("Outfits") end
    end
    local s=states[cat]
    if cat=="Accessories" then
        name=accessoryList(name)
        if #name==0 then reset(cat); return true end
    end
    s.selected=name
    local success,ok,msg=pcall(build,cat,name)
    if not success then
        clear(cat)
        s.message="Error: "..tostring(ok)
    else s.message=msg end
    s.character=player.Character
    s.rig=getRig()
    s.retry=success and not ok and (msg=="Waiting for rig" or msg=="Waiting for character" or msg=="Model unavailable here")
    return success and ok
end
-- Values in keys, only unambiguous matches from the public official board snapshot.
-- O/C means owner's choice; it has no numeric value.
local values={
    Auras={ ["Third Eye"]=1200000,["Vulcan's Grace"]=574000,["Eclipse"]=473000,["Ad Astra"]=189000,["Seraphic"]=110000,["Matrix"]=81000,["Black Flash"]=13500,["Black Flash Aura"]=13500 },
    Outfits={ ["Toji's Attire"]=45900,["Primera's Attire"]=19800 },
    Blades={ ["Zangetsu"]=22500 },
    Accessories={ ["Ulquiorra's Wings"]=45000,["Bambietta's Wings"]=39600,["Cursed Markings"]=9900,["Mahoraga's Wheel"]=6300 },
}
local ownerChoice={Auras={["Monarch's Aura"]=true},Blades={["Kamish's Wrath [R]"]=true,["Kamish's Wrath [L]"]=true},Outfits={["Sung Dripwoo's Attire"]=true}}
-- Supplemental community estimates, not official prices. Board wins on conflicts.
-- game.guide/attack-on-titan-revolution-value-list (updated Dec 21, 2026).
local extraValues={
    ["Harugon"]=480000,["Bearer Of Worlds"]=235000,["Captain's Attire"]=4600,
    ["Split Soul Katana"]=3300,["Katen Kyokotsu"]=2350,["Icarus TS Set"]=2100,
    ["Onikiri"]=1750,["Kazeshini"]=1400,["Icarus Gear"]=1200,["Elderflame ODM Set"]=1150,
    ["Vizard's Mask"]=945,["Icarus Equipment"]=920,["Aincrad ODM Set"]=880,["Quincy's Attire"]=880,
    ["Azure Flames"]=825,["Geto's Attire"]=780,["Angel's Wings"]=735,["Ulquiorra's Attire"]=735,
    ["Ignited"]=650,["Explosion Art"]=645,["Cosmic Nova"]=625,["Witch Hat"]=605,
    ["Titanstrike"]=555,["Candy Cane Blades"]=550,["Elderflame Sheath"]=525,["Soul Reaper's Attire"]=475,
    ["Pointy Candy Cane Blades"]=445,["Equinox Moon"]=435,["Butcher Blade"]=430,["Elf Hat"]=430,
    ["Family Bag"]=430,["Forsaken"]=430,["Snowman Head"]=430,["Gilgamesh's Attire"]=370,
    ["Astolfo's Attire"]=365,["Elderflame Blade"]=365,["Giyuu's Attire"]=365,["Impure Savior"]=365,
    ["Nichirin Cleaver"]=355,["Christmas Sheath"]=345,["Jack 'o Lantern"]=345,["Santa Hat"]=345,
    ["Santa Sack"]=345,["Atomic Armageddon"]=330,["Shadow's Attire"]=330,["White Skeleton's Attire"]=280,
    ["Aincrad Blade"]=275,["Cursed Energy"]=275,["Deus Ex Machina"]=275,["Ink"]=275,["Memory Bag"]=275,
    ["Cthulhu"]=265,["Maid's Attire"]=265,["Sorcerer's Attire"]=265,["Tengen's Attire"]=265,
    ["Cat Ears"]=260,["Demonic Gaze"]=260,["Gingerbread Blades"]=260,["Grumpy"]=260,
    ["Inverted Spear Of Heaven"]=260,["Kisuke's Attire"]=260,["Kyokokukamusari"]=260,
    ["Onikiri ODM Set"]=260,["Spirit ODM Set"]=260,["Vulcano Caligorante"]=260,
    ["Nine Tail's Attire"]=190,["Bunny Girl's Attire"]=185,["Delta's Tail"]=185,
    ["Deus Ex Machina ODM Set"]=185,["Starry Night"]=185,["Susanoo's Wings"]=185,
    ["Blade Head"]=175,["Christmas Gear"]=175,["Elderflame Gear"]=175,["Flame Breath"]=175,
    ["Gae Bolg"]=175,["Moai"]=175,["Pajama's Attire"]=175,["Serum Bag"]=175,["Ski Mask"]=175,
    ["Utahime's Attire"]=175,["Zangetsu [M]"]=175,["Chainsaw Puppy"]=140,["Madara's Attire"]=140,
    ["Axe Head"]=130,["Berserker's Attire"]=130,["Dual Cosmetic"]=130,["Frostbite"]=130,
    ["Gojo's Blindfold"]=130,["Green Aura With Flies"]=130,["Green Skeleton's Attire"]=130,
    ["Internet Girl"]=130,["Kanshou"]=130,["Lightning Breath"]=130,["Katana"]=100,
    ["Feathered Bicorn"]=95,["Aincrad Gear"]=93,["Bunny Girl's Ears"]=93,["Gunbai"]=93,
    ["The Dragon Slayer"]=93,["Delta's Attire"]=92,["Shogun's Attire"]=92,["Nichirin Katana"]=89,
    ["Luminance"]=88,["Onikiri Blade"]=88,["Slime Sword"]=88,["Chroma Surge"]=87,["Dawnbreak"]=87,
    ["Onikiri Gear"]=87,["Onikiri Sheath"]=87,["Archer's Attire"]=86,["Berserker's Mane"]=86,
    ["Bloodletting"]=86,["Bunny Ears"]=86,["Easter Bunny's Attire"]=86,["Farmer Hat"]=86,
    ["Farmer's Attire"]=86,["Bladed Gauntlets"]=1,["Backpack"]=1,["Regiment Cloak (Green)"]=1,
    ["Glasses"]=.1,["Goggles"]=.1,["Hardened Blade"]=.1,
}
-- Additional board values from its recorded change list (Aug 12).
values.ODM={ ["Pulsar Gear"]=35,["Sunforge Gear"]=20,["Aincrad Gear"]=90 }
values.Canisters={ ["Pulsar Sheath"]=60,["Sunforge Sheath"]=50,["Aincrad Sheath"]=720 }
values.Blades["Pulsar Blade"]=40; values.Blades["Sunforge Blade"]=20
local function keyName(n)
    return (n:lower():gsub("^attire / ",""):gsub("[^%w]",""))
end
local function findEntry(t,name)
    if not t then return nil end
    if t[name]~=nil then return t[name] end
    local key=keyName(name)
    for k,v in pairs(t) do if keyName(k)==key then return v end end
end
local function lookupValue(cat,name)
    local entry=cat=="Shirts" or cat=="Pants"
    local lookupCat=entry and "Outfits" or cat
    -- Use outfit totals only as a clearly labeled ranking reference for outfit-derived slots.
    if entry and not name:match("^Attire / ") then return nil end
    local suffix=entry and " (outfit)" or ""
    local official=findEntry(values[lookupCat],name)
    if official~=nil then return official,"Hub"..suffix end
    if findEntry(ownerChoice[lookupCat],name) then return nil,"O/C" end
    if settings.extraValues then
        local extra=findEntry(extraValues,name)
        if extra~=nil then return extra,"Community"..suffix end
    end
    return nil
end
local function valueLabel(cat,name)
    local v,source=lookupValue(cat,name)
    if source=="O/C" then return "O/C | no numeric value" end
    if not v then return "Unverified value" end
    local amount=v>=1000000 and string.format("%.2fM",v/1000000)
        or (v>=1000 and string.format("%.1fK",v/1000) or string.format("%g",v))
    return amount.." keys | "..source
end
local function names(cat)
    local entries=catalog(cat)
    local out,rank={},{}
    for name,entry in pairs(entries) do
        local compatible=not clothingCats[cat]
        if not compatible then
            local groups=entry.object:GetDescendants(); table.insert(groups,1,entry.object)
            for _,g in ipairs(groups) do
                if (g:IsA("Model") or g:IsA("Folder")) and bodyNames[g.Name] and bodyAllowed(cat,g.Name) then
                    local a=getPart(g,g.Name) or (g:IsA("Model") and g.PrimaryPart)
                    if a then
                        for _,p in ipairs(parts(g)) do
                            if p.Transparency<1 and (p~=a or p:FindFirstChildOfClass("SurfaceAppearance") or p:FindFirstChildOfClass("Decal") or (p:IsA("MeshPart") and p.TextureID~="")) then compatible=true; break end
                        end
                    end
                end
                if compatible then break end
            end
        end
        if compatible then
            table.insert(out,name)
            local v,src=lookupValue(cat,name)
            rank[name]=v or (src=="O/C" and -1 or -2)
        end
    end
    if cat=="Accessories" then
        for name in pairs(requiredWings) do
            if not entries[name] then
                table.insert(out,name); rank[name]=lookupValue(cat,name) or -2
            end
        end
    end
    table.sort(out,function(a,b)
        if settings.sortByValue and rank[a]~=rank[b] then return rank[a]>rank[b] end
        if a:lower()==b:lower() then return a<b end
        return a:lower()<b:lower()
    end)
    return out
end
-- UI
local C={
    bg=Color3.fromRGB(10,14,22),panel=Color3.fromRGB(19,27,41),
    tile=Color3.fromRGB(36,49,67),accent=Color3.fromRGB(77,55,163),
    text=Color3.fromRGB(250,252,255),muted=Color3.fromRGB(212,224,239),
    edge=Color3.fromRGB(88,109,139),button=Color3.fromRGB(14,21,33),
    equip=Color3.fromRGB(22,90,65),remove=Color3.fromRGB(132,47,64)
}
function C.outline(obj,color)
    local line=Instance.new("UIStroke",obj)
    line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    line.Color=color or C.edge; line.Thickness=1; line.Transparency=.12
    return line
end
local gui=Instance.new("ScreenGui")
gui.Name="LocalBladePreview_AOTR"
gui.ResetOnSpawn=false
gui.DisplayOrder=50
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=pg
local function round(o,r) Instance.new("UICorner",o).CornerRadius=UDim.new(0,r or 8) end
local function frame(parent,pos,size,color)
    local o=Instance.new("Frame",parent)
    o.Position=pos; o.Size=size; o.BackgroundColor3=color; o.BorderSizePixel=0
    return o
end
local function text(parent,kind,value,pos,size,color,bg)
    local o=Instance.new(kind,parent)
    o.Position=pos; o.Size=size; o.Text=value
    o.Font=kind=="TextButton" and Enum.Font.GothamBold or Enum.Font.GothamMedium
    o.TextSize=14; o.TextColor3=color or C.text; o.BorderSizePixel=0
    o.TextTransparency=0
    o.BackgroundTransparency=bg and 0 or 1
    if bg then
        o.BackgroundColor3=bg; round(o)
        C.outline(o,bg==C.accent and C.muted or C.edge)
    end
    return o
end
local panel=frame(gui,UDim2.fromOffset(24,24),UDim2.fromOffset(740,560),C.bg)
panel.Active=true; round(panel,14)
local stroke=C.outline(panel); stroke.Thickness=1.5
local scale=Instance.new("UIScale",panel)
local windowUI={
    minW=520,minH=420,
    w=savedSize and savedSize.w or 740,h=savedSize and savedSize.h or 560,
    x=savedPosition and savedPosition.x or 24,y=savedPosition and savedPosition.y or 28,
    maximized=false,lastCategory="Accessories",searchAll=true,mainButtons={}
}
function windowUI.viewport()
    local v=gui.AbsoluteSize
    if v.X>0 and v.Y>0 then return v end
    local camera=workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1024,768)
end
local function fit()
    local v=windowUI.viewport()
    local availW,availH=math.max(1,v.X-16),math.max(1,v.Y-16)
    local factor=math.min(1,availW/windowUI.minW,availH/windowUI.minH)
    scale.Scale=factor
    local w,h=math.clamp(windowUI.w,windowUI.minW,math.max(windowUI.minW,availW/factor)),
        math.clamp(windowUI.h,windowUI.minH,math.max(windowUI.minH,availH/factor))
    local x,y
    if windowUI.maximized then
        w,h=availW/factor,availH/factor; x,y=8,8
    else
        x=math.clamp(windowUI.x,8,math.max(8,v.X-w*factor-8))
        y=math.clamp(windowUI.y,8,math.max(8,v.Y-h*factor-8))
    end
    panel.Size=UDim2.fromOffset(w,h)
    panel.Position=UDim2.fromOffset(x,y)
end
function windowUI.saveBounds()
    if not windowUI.maximized then
        savedPosition={x=windowUI.x,y=windowUI.y}
        savedSize={w=windowUI.w,h=windowUI.h}
    end
    saveConfig(false)
end
fit()
local title=text(panel,"TextLabel","ZeroXVN Hub",UDim2.fromOffset(14,5),UDim2.new(1,-138,0,29))
title.TextXAlignment=Enum.TextXAlignment.Left; title.TextSize=19; title.Font=Enum.Font.GothamBold; title.Active=true
local sub=text(panel,"TextLabel","V7.0  |  J: open / minimize",UDim2.fromOffset(15,32),UDim2.new(1,-144,0,17),C.muted)
sub.TextXAlignment=Enum.TextXAlignment.Left; sub.TextSize=11
local minimize=text(panel,"TextButton","-",UDim2.new(1,-109,0,10),UDim2.fromOffset(30,30),Color3.fromRGB(31,24,8),Color3.fromRGB(241,194,55))
local close=text(panel,"TextButton","X",UDim2.new(1,-37,0,10),UDim2.fromOffset(30,30),C.text,C.remove)
windowUI.maximize=text(panel,"TextButton","[]",UDim2.new(1,-73,0,10),UDim2.fromOffset(30,30),C.text,C.equip)
minimize.TextSize=20; close.TextSize=17; windowUI.maximize.TextSize=15
windowUI.mainBar=frame(panel,UDim2.fromOffset(12,54),UDim2.new(1,-24,0,38),C.panel)
round(windowUI.mainBar,8); C.outline(windowUI.mainBar)
windowUI.categoryBar=Instance.new("ScrollingFrame",panel)
windowUI.categoryBar.Position=UDim2.fromOffset(12,99)
windowUI.categoryBar.Size=UDim2.new(1,-24,0,37)
windowUI.categoryBar.BackgroundColor3=C.panel; windowUI.categoryBar.BorderSizePixel=0
windowUI.categoryBar.ScrollingDirection=Enum.ScrollingDirection.X
windowUI.categoryBar.ScrollBarThickness=3; windowUI.categoryBar.ScrollBarImageColor3=C.muted
windowUI.categoryBar.CanvasSize=UDim2.new(); windowUI.categoryBar.AutomaticCanvasSize=Enum.AutomaticSize.X
round(windowUI.categoryBar,7)
do
    local row=Instance.new("UIListLayout",windowUI.categoryBar)
    row.FillDirection=Enum.FillDirection.Horizontal; row.SortOrder=Enum.SortOrder.LayoutOrder
    row.Padding=UDim.new(0,5); row.VerticalAlignment=Enum.VerticalAlignment.Center
    local pad=Instance.new("UIPadding",windowUI.categoryBar)
    pad.PaddingLeft=UDim.new(0,4); pad.PaddingRight=UDim.new(0,4)
end
local search=text(panel,"TextBox","",UDim2.fromOffset(12,143),UDim2.new(1,-144,0,34),C.text,C.tile)
search.PlaceholderText="Search all cosmetics..."; search.PlaceholderColor3=C.muted; search.ClearTextOnFocus=false
search.TextXAlignment=Enum.TextXAlignment.Left
do local pad=Instance.new("UIPadding",search); pad.PaddingLeft=UDim.new(0,10); pad.PaddingRight=UDim.new(0,8) end
windowUI.searchScope=text(panel,"TextButton","All categories",UDim2.new(1,-126,0,143),UDim2.fromOffset(114,34),C.text,C.button)
windowUI.searchScope.TextSize=12
local info=text(panel,"TextLabel","",UDim2.fromOffset(14,181),UDim2.new(1,-28,0,22),C.muted)
info.TextXAlignment=Enum.TextXAlignment.Left; info.TextSize=12
local anchorButton=text(panel,"TextButton","Anchor: Auto",UDim2.fromOffset(12,206),UDim2.new(1,-24,0,28),C.text,C.tile)
anchorButton.Visible=false
local list=Instance.new("ScrollingFrame",panel)
list.Position=UDim2.fromOffset(12,207); list.Size=UDim2.new(1,-24,1,-295)
list.BackgroundTransparency=1; list.BorderSizePixel=0; list.ScrollBarThickness=6; list.ScrollBarImageColor3=C.muted
list.CanvasSize=UDim2.new(); list.AutomaticCanvasSize=Enum.AutomaticSize.Y
local layout=Instance.new("UIListLayout",list); layout.Padding=UDim.new(0,5); layout.SortOrder=Enum.SortOrder.LayoutOrder
local status=text(panel,"TextLabel","",UDim2.new(0,14,1,-86),UDim2.new(1,-28,0,37),C.muted)
status.TextWrapped=true; status.TextSize=12; status.TextXAlignment=Enum.TextXAlignment.Left
local resetTab=text(panel,"TextButton","Reset category",UDim2.new(0,12,1,-43),UDim2.new(.5,-32,0,32),C.text,C.tile)
local resetAll=text(panel,"TextButton","Reset all",UDim2.new(.5,-12,1,-43),UDim2.new(.5,-36,0,32),C.text,C.accent)
windowUI.resize=text(panel,"TextButton","↘",UDim2.new(1,-38,1,-43),UDim2.fromOffset(28,32),C.text,C.button)
windowUI.resize.TextSize=20; windowUI.resize.Active=true
-- User-provided eye artwork, downsampled to an 80x80 PNG. No remote image URL.
windowUI.launcher=Instance.new("ImageButton",gui)
windowUI.launcher.Name="MinimizedHubIcon"
windowUI.launcher.Size=UDim2.fromOffset(68,68)
windowUI.launcher.Position=UDim2.new(0,14,.5,-34)
windowUI.launcher.BackgroundColor3=Color3.fromRGB(213,239,250)
windowUI.launcher.BorderSizePixel=0; windowUI.launcher.ScaleType=Enum.ScaleType.Fit
windowUI.launcher.Visible=false; windowUI.launcher.AutoButtonColor=true
round(windowUI.launcher,10); C.outline(windowUI.launcher,Color3.fromRGB(126,183,217))
windowUI.launcherFallback=text(windowUI.launcher,"TextLabel","K",UDim2.new(),UDim2.fromScale(1,1),Color3.fromRGB(20,61,86))
windowUI.launcherFallback.TextSize=28; windowUI.launcherFallback.Font=Enum.Font.GothamBold
function windowUI.loadIcon()
    local asset=type(getcustomasset)=="function" and getcustomasset or (type(getsynasset)=="function" and getsynasset)
    if not asset or type(writefile)~="function" then return false end
    local encoded="iVBORw0KGgoAAAANSUhEUgAAAFAAAABQBAMAAAB8P++eAAAAMFBMVEX////6/f3w+Prk8/jX7vbO6vbE5/e14PoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACFX45VAAAIFUlEQVR42nWWwXMcx3XGf68XIXZBcuf1LCWRVMSdWSi2RFMhQShViSspylL5klOsyl+SS/6d5O7EviuWHJ5SqRALMBWLtomdWSgxEYmYfrOUhAEFzPMBkmU50Xfs+vX31et6r7vl75/aR6f9LnznR6f/qD8QEuHj/7n1z7x47/Je/PnfWfzkH/62/OKDQFymuwFYeJvG4kT12EQ40sFyecvgyo15WhuENNAbIgpndcjUMfB8fFDQI6/cmP0ryNv7qb49eHP98+7ghh/CxeHpaHBsUY7/l5MLh1xh+vDj/a1uNPrsv6ajoHW+OstXQEVui9QYMbmXUGdrafxXAZPNp7EdXI/hxW6VvOPk+26Dm6OIfD48iR8i14drz5//+58fRukffTeIKO38ToReytg82Nkx07ZaKekyb+5xSQrj7ivLoJqCv7ECvDLOHiySI+Kp4OxZ/exWcXlX0Cg7IZK4E/YUmNcS1TFiNiVCPU5v3w9zVGTSByxj0F6aAY22QNU6HpNACs3apXgKLvFuSC7GW+XDAnoDoIdylVq0smJva+/GTx1iCCBKCE0Bbq6KJ9qVaVtI34fTfJw/bs2YBiVGrfSNAVC7KrhBpuOidWz2n8XBK3NNTIJFMJXBXgGNioCaM0UDmaXwxrZvLZaZEQA3LN6YgZsIbgmP7XLpmpqU37/332f74h4AU3H0oeLWCkJjrIApZpVdGjT30lzb0LIA0zb0W7A0FLzCNMtULDXo7lufVkfC4GL2JDIcJv7oaQPXsmMZdYevj/rDbnTYvVTL9MkX6YWTX26F3rQCNJss7tBXKt6kvibPr4h4fseD9dNX67N6zVP0FAV2bwTwFiOPm+N8c/di6idZs1cY7Z+Gn62FJDGJhjSOe0VtbZ5vlnBKcyau1VSy6W5R6U/LwcWXmvzkRNf9wq9fyJ/wve9dv0Y67J9jJ37SXovrG8fSnYwvBlef+xghHM321FtNzSKl+5huxpgUoxRlVgWP7b5ZCyF7eLvkwX6qEh5NZfzQIJtVIpHVHw900n1uw/bq0Iavfr8+PnntanV8kD13PfzNxvDFIOsTLizj8euDcpUdP3ne3BS7VZAd2hfTQ9Ou2Pi8C+ujJ4X88rUnj/6CuBrc/NVLHB6vf3F1NkzH7XrVavfyhedx/G9bO4x85dcXw4l2frgWm5jAdn6AY8wWB4PtZl5W+2++L7mngzKFRfwPnWShHSPANm4osk1qdmLTbI7zWdlH7Q/6yGy7YLD52XPW7cq7buAb8ugF+81Eu43Crj15uYyPbq5LfPnm8JAwLZaobGMSVeaXW6qgs1ffkiuTd1wmZ8/eKReLuakP1tYffffk43e9Gx94+JOfHH10e+NkYxqiDmVE+9mnr8drG691iVBFF9nGGDyuHnxgk7f/LN3JxDCa1KatBG0BSjiKY7MtwN6Jmc22y+XfLCMKkEyloW0FYO32smhzc8mEXz/bpBCVDACSpHHIGD99f6tZTtcm9a37m9n45xqffvSO54Kwn7u2GSk4rZImBVkzDXYpKNmgoHn2bioNoMF3wXfmvVmxkC2lzdrg8aBPoZ6VoWxnMgX44eXKF9KnxmvyZZvMK6pgBwttyORxHaMiADk0lfe4mEdtICUh+Hgae8uePtxS5UtZFu5KwjHR8WLHMszXsFjn6Ww+E/mKo10EoYI2U08/dI7wGGCgjU2kKICmAegDkjBwQSaKV2DBKbeoT9uA4VQ1ydtxyEoXMI3JjAZdEFj1ufoH9xRHxBtiS/IlvUEt0pCo2wYLsjld0X+6SgnQ2M/JmnkbdQEo/qzQHgwPWoT6XiryG55qnKbZ2Ulelr4QROnFgalBCGqX7mcVYt4QUvSmSmEVfQmRUu9IqqUBD1E9bMaeOpnXbOdZmzJV3U+o5rpyx7MaCNHCrJ/1NZpokChaPMu3fAcT8h4zFzdIAfeqHZRztZiairwsZ1F5XIPINEUHFgBB0anp1pmbs//jmslsc1Y+fR/QPLVzw9wACSBNqYPbNbj1/1IDevRPBjHeMZmSLAEQIO1F2tIQlKP3dpr9935sID5wmbbmVArENZezXMmSxyTRaN6L51GlFDbrHcPPHc1Qd1kVqIoCyQBmTJrVuCIj0QK6RjyLRpudLV3OzQApPbyyqx+UXnk9TiCsAUQkM3VxqPhyobRZfpoSjhqIB4jJXIUiJpF8FhVoQtlfub0fWFBhgLImfatNY7H0pZKZegX5rKg0fbKY7sTezhtf1mAhlBHTaWARiXmEfmfy6mObVT321XgEN/UIQN5SxigzT83yyluLMi/Savw7cPCXnYzoToayLn1oJuuTC/lo9ddHH/5iIza75YejToYdco3gX+7wJVlzkGDJjWKezUVTFfvz1xycIIonIGXVym/3LPjZ8tLO0otqkbz+3QCzlgQhibcK0pK4XE1OtS2r6UITnHeEQvAEosndHPGItXc1aG9Z9XXFmBLaLKFklWMNWtHPPWseVH31NQY4g9gOD2fdcLFk2HWmNlyfnyyg+32MOJTB9UT/q6uy/ovDeLWjE06GNty4xvD30VE3GmyonVQ3FxuenpxEgJEwutp130geMRrEYcf4k5fq1JFSxwiGdF3zDY4RozUMwuJ26hOkxIzoLf5NDmCQCzB+Tnd+Yha7Djv+Zi0ylGFwV5BKKc7PoXKv/iAYNyUoLUg6/6UBXrUZ/48GI3EgO9Evs+F42P0hJTIM59NoJnx91/8fO4UAAmiDRr5dSuDc0k1Ev5Uzvirhq376dv0WDOp8jW9V2AQAAAAASUVORK5CYII="
    local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup={}
    for i=1,#alphabet do lookup[alphabet:byte(i)]=i-1 end
    local output={}
    for i=1,#encoded,4 do
        local a,b,c,d=lookup[encoded:byte(i)],lookup[encoded:byte(i+1)],lookup[encoded:byte(i+2)],lookup[encoded:byte(i+3)]
        if a and b then
            local n=a*262144+b*4096+(c or 0)*64+(d or 0)
            output[#output+1]=string.char(math.floor(n/65536)%256)
            if c then output[#output+1]=string.char(math.floor(n/256)%256) end
            if d then output[#output+1]=string.char(n%256) end
        end
    end
    local png=table.concat(output)
    if #png~=2186 then return false end
    local ok,path=pcall(function()
        local file="AOTR_HubIcon_v7_0.png"
        writefile(file,png)
        return asset(file)
    end)
    if ok and type(path)=="string" and path~="" then
        windowUI.launcher.Image=path
        windowUI.launcherFallback.Visible=false
        return true
    end
    return false
end
local iconOK,iconLoaded=pcall(windowUI.loadIcon)
if not iconOK or not iconLoaded then warn("[V7.0 UI] Custom image unavailable; using K launcher. J still works.") end
performance.hud=text(gui,"TextLabel","FPS: --",UDim2.new(1,-126,0,12),UDim2.fromOffset(112,28),C.text,C.button)
performance.hud.Visible=performance.options.hud
performance.hud.Font=Enum.Font.GothamBold
performance.hud.TextSize=14
local tab="Accessories"
local settingsTab="Settings & Misc"
local performanceTab="FPS & Weather"
local buttons={}
local closePreview
local cursorState=nil
local function setVisible(visible)
    panel.Visible=visible
    windowUI.launcher.Visible=not visible and not closed
    close.Modal=visible
    if visible then
        fit()
        if not cursorState then cursorState={icon=UIS.MouseIconEnabled,behavior=UIS.MouseBehavior} end
        UIS.MouseIconEnabled=true
        UIS.MouseBehavior=Enum.MouseBehavior.Default
    else
        search:ReleaseFocus(); if closePreview then closePreview() end
        if cursorState then
            UIS.MouseIconEnabled=cursorState.icon
            if UIS.MouseBehavior==Enum.MouseBehavior.Default then UIS.MouseBehavior=cursorState.behavior end
            cursorState=nil
        end
    end
end
local function updateStatus()
    local message
    if tab==settingsTab then message=storageStatus
    elseif tab==performanceTab then
        message=string.format("FPS: %d | %s | Sky: %s",performance.fps,performance.options.time,performance.options.sky)
        if performance.failures>0 then message=message.." | Some effects unavailable" end
    else message=states[tab].message end
    if tab=="Accessories" or tab=="Cloaks" then
        local original,static,loading=0,0,0
        for _,r in ipairs(states[tab].records) do
            if r.wingRig then
                if r.mode=="Original clip" or r.mode=="Observed original pose" then original+=1
                elseif r.mode=="Original clip: loading" then loading+=1
                else static+=1 end
            end
        end
        if original+static+loading>0 then
            message=message..string.format(" | Original: %d / Static: %d / Loading: %d",original,static,loading)
        end
    end
    status.Text=message
    for cat,b in pairs(buttons) do
        b.Text=(states[cat] and states[cat].selected and "* " or "  ")..cat
        b.BackgroundColor3=cat==tab and C.accent or C.tile
        local outline=b:FindFirstChildOfClass("UIStroke")
        if outline then outline.Color=cat==tab and C.muted or C.edge end
    end
    local section=(tab==performanceTab or tab==settingsTab) and tab or "Cosmetics"
    for key,b in pairs(windowUI.mainButtons) do
        b.BackgroundColor3=key==section and C.accent or C.tile
        local outline=b:FindFirstChildOfClass("UIStroke")
        if outline then outline.Color=key==section and C.muted or C.edge end
    end
end
local refresh
local settingsPage="Home"
local catalogSignature=nil
local function signature(cat)
    if windowUI.searchAll and search.Text~="" then
        local all={}
        for _,c in ipairs(categories) do all[#all+1]=c.."\n"..table.concat(names(c),"\n") end
        return table.concat(all,"\n")
    end
    return table.concat(names(cat),"\n")
end
local function diagnostic()
    print("===== ZeroXVN Hub V7.0 DIAGNOSTIC =====")
    print("PlaceId",game.PlaceId)
    print("Embedded animation IDs: 44; named mount observations: 74 (180 attached-part keys)")
    for name,mode in pairs(wingPresets) do print("  WING PRESET",name,mode,"approximate") end
    for key,value in pairs(anchorMemory) do print("  LEARNED ANCHOR",key,value.body,table.unpack(value.cf)) end
    for _,cat in ipairs(categories) do
        local entries,roots=catalog(cat)
        local count=0; for _ in pairs(entries) do count+=1 end
        print(cat,"MODELS",count,"STATUS",states[cat].message)
        if #roots==0 then print("  No folders found") end
        for _,root in ipairs(roots) do
            print("  FOLDER",root:GetFullName(),"CHILDREN",#root:GetChildren())
            local classes={}
            for _,obj in ipairs(root:GetChildren()) do classes[obj.ClassName]=(classes[obj.ClassName] or 0)+1 end
            for class,n in pairs(classes) do print("    CLASS",class,n) end
        end
        local selected=states[cat].selected
        local selectedItems=cat=="Accessories" and accessoryList(selected) or {selected}
        for _,name in ipairs(selectedItems) do
            local entry=entries[name]
            print("  SELECTION",name,"SOURCE",entry and entry.object:GetFullName() or "UNAVAILABLE","PARTS",#states[cat].records)
            if entry and (clothingCats[cat] or cat=="Accessories") then
                for _,p in ipairs(parts(entry.object)) do
                    print("    MODEL",p:GetFullName(),"SIZE",p.Size,"TRANSPARENCY",p.Transparency)
                end
            end
        end
    end
    for _,r in ipairs(states.Blades.records) do
        print("  BLADE",r.side,r.target.Name,"GRIP",r.gripMethod,"SIZE",r.visual.Size,"OFFSET",r.offset)
    end
    for _,cat in ipairs(categories) do
        if cosmeticFit.supported[cat] then
            for _,r in ipairs(states[cat].records) do
                if r.fitName then print("  VISUAL FIT",cat,r.fitName,r.scaleFailed and "Scale unavailable" or "Applied",r.preservedFoot and "Preserved foot" or "") end
            end
        end
    end
    for _,r in ipairs(states.Auras.records) do
        print("  AURA",r.bodyAura and "Body volume" or "Blade","SIZE",r.visual.Size,"ATTACHED",r.target.Name)
    end
    for _,r in ipairs(states.Accessories.records) do
        if r.wingRig then print("  ACCESSORY",r.sourceName,"ANCHOR",r.target.Name,"METHOD",r.offsetMode,"ANIMATION",r.mode,"CLIP_ID",r.originalAnimationId or "Not loaded","OFFSET",r.offset,"JOINTS",#r.restJoints,"MATCHED",#r.posePairs) end
    end
    print("===== END DIAGNOSTIC =====")
end
local function control(label,callback,color)
    local b=text(list,"TextButton",label,UDim2.new(),UDim2.new(1,-7,0,32),C.text,color or C.tile)
    b.LayoutOrder=#list:GetChildren(); b.TextWrapped=true; b.TextSize=13
    b.Activated:Connect(callback)
end
function performance.controls()
    local o=performance.options
    local function changed()
        performance.apply()
        performance.nextMenuCheck=0
        if performance.hud then performance.hud.Visible=o.hud end
        saveConfig(true); refresh()
    end
    local function heading(label)
        local h=text(list,"TextLabel",label,UDim2.new(),UDim2.new(1,-7,0,26),C.muted)
        h.LayoutOrder=#list:GetChildren()
        h.Font=Enum.Font.GothamBold
        h.TextSize=13
        h.TextXAlignment=Enum.TextXAlignment.Left
    end
    local function toggleOption(key,label)
        control(label..": "..(o[key] and "ON" or "OFF"),function()
            o[key]=not o[key]; changed()
        end,o[key] and C.accent or C.tile)
    end
    heading("PERFORMANCE PRESETS")
    control("Balanced FPS boost",function() performance.preset("Balanced"); changed() end,C.equip)
    control("Maximum FPS boost",function() performance.preset("Maximum"); changed() end,C.equip)
    control("Restore performance defaults",function() performance.preset("Original"); changed() end)
    heading("INDIVIDUAL OPTIONS")
    toggleOption("shadows","Disable dynamic shadows")
    toggleOption("postEffects","Disable bloom & sun rays")
    toggleOption("thumbnails","Disable catalog 3D thumbnails")
    toggleOption("lightMenu","Reduce background catalog updates")
    control("Cosmetic particles: "..math.round(o.particles*100).."% | change",function()
        local values={1,.5,.25,0}
        local index=table.find(values,o.particles) or 1
        o.particles=values[index%#values+1]; changed()
    end,o.particles<1 and C.accent or C.tile)
    toggleOption("hud","Show FPS counter")
    heading("TIME OF DAY | LOCAL")
    for _,mode in ipairs(performance.times) do
        local selected=mode
        control((o.time==selected and "* " or "")..selected,function()
            o.time=selected; changed()
        end,o.time==selected and C.accent or C.tile)
    end
    heading("SKY / CLOUD COVER | LOCAL")
    for _,mode in ipairs(performance.skies) do
        local selected=mode
        control((o.sky==selected and "* " or "")..selected,function()
            o.sky=selected; changed()
        end,o.sky==selected and C.accent or C.tile)
    end
    control("Restore original lighting & sky",function()
        o.time="Original"; o.sky="Original"; changed()
    end)
    control("Reset all FPS & weather settings",function()
        performance.preset("Original"); o.time="Original"; o.sky="Original"; o.hud=false
        changed()
    end,C.remove)
    local note=text(list,"TextLabel","Local rendering only. No changes to fog, gameplay or other players. FPS gains vary by device. Closing the script restores changed scene properties.",UDim2.new(),UDim2.new(1,-7,0,66),C.muted)
    note.LayoutOrder=#list:GetChildren(); note.TextWrapped=true; note.TextSize=12
end
function bladeFit.rebuild(name)
    if states.Blades.selected==name then apply("Blades",name) end
    saveConfig(false)
    refresh()
end
function bladeFit.controls()
    local name=states.Blades.selected
    if type(name)~="string" then return end
    control((bladeFit.expanded and "Hide" or "Show").." blade adjustments | "..name,function()
        bladeFit.expanded=not bladeFit.expanded
        list.CanvasPosition=Vector2.zero; refresh()
    end,C.accent)
    if not bladeFit.expanded then return end
    control("Adjusting: "..bladeFit.side.." | switch hand",function()
        local modes={"Both","Left","Right"}
        local i=table.find(modes,bladeFit.side) or 1
        bladeFit.side=modes[i%#modes+1]; refresh()
    end)
    for _,field in ipairs({{"scale","Scale"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}) do
        local key,label=field[1],field[2]
        local left=bladeFit.get(name,"Left")[key]
        local right=bladeFit.get(name,"Right")[key]
        local value=bladeFit.side=="Right" and right or left
        local display=string.format("%.2f",value)
        if bladeFit.side=="Both" and math.abs(left-right)>.001 then display=string.format("L %.2f / R %.2f",left,right) end
        local row=frame(list,UDim2.new(),UDim2.new(1,-7,0,34),C.tile)
        round(row,6); C.outline(row); row.LayoutOrder=#list:GetChildren()
        local caption=text(row,"TextLabel",label.."  "..display,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
        caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true
        for i,sign in ipairs({-1,1}) do
            local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button)
            b.TextSize=18
            b.Activated:Connect(function() bladeFit.change(name,key,sign); bladeFit.rebuild(name) end)
        end
    end
    control("Reset adjustments ("..bladeFit.side..")",function() bladeFit.reset(name); bladeFit.rebuild(name) end)
end
function auraFit.rebuild(name)
    if states.Auras.selected==name then apply("Auras",name) end
    saveConfig(false)
    refresh()
end
function auraFit.controls()
    local name=states.Auras.selected
    if type(name)~="string" then return end
    local body=auraFit.isBody(name)
    control((auraFit.expanded and "Hide" or "Show").." aura adjustments | "..name,function()
        auraFit.expanded=not auraFit.expanded
        list.CanvasPosition=Vector2.zero; refresh()
    end,C.accent)
    if not auraFit.expanded then return end
    control("Hide original blade aura: "..(settings.hideOriginalBladeAura and "ON" or "OFF"),function()
        settings.hideOriginalBladeAura=not settings.hideOriginalBladeAura
        if not settings.hideOriginalBladeAura then auraFit.restoreOriginal() end
        auraFit.nextOriginalScan=0
        saveConfig(true); refresh()
    end,settings.hideOriginalBladeAura and C.accent or C.tile)
    if body then control("Mount: Full character (body volume)",function() diagnostic() end)
    else
        control("Adjusting: "..auraFit.side.." | switch hand",function()
            local modes={"Both","Left","Right"}
            local i=table.find(modes,auraFit.side) or 1
            auraFit.side=modes[i%#modes+1]; refresh()
        end)
    end
    local fields={{"scale","Aura size"},{"particle","Particle size"},{"rate","Particle density"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}
    if not body then
        table.insert(fields,{"trailSpan","Attack trail span (1x = full weapon)"})
        table.insert(fields,{"trailTime","Attack trail duration"})
    end
    for _,field in ipairs(fields) do
        local key,label=field[1],field[2]
        local left=auraFit.get(name,body and "Body" or "Left")[key]
        local right=auraFit.get(name,"Right")[key]
        local value=not body and auraFit.side=="Right" and right or left
        local display=string.format("%.2f",value)
        if not body and auraFit.side=="Both" and math.abs(left-right)>.001 then display=string.format("L %.2f / R %.2f",left,right) end
        local row=frame(list,UDim2.new(),UDim2.new(1,-7,0,34),C.tile)
        round(row,6); C.outline(row); row.LayoutOrder=#list:GetChildren()
        local caption=text(row,"TextLabel",label.."  "..display,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
        caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true
        for i,sign in ipairs({-1,1}) do
            local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button)
            b.TextSize=18
            b.Activated:Connect(function() auraFit.change(name,key,sign); auraFit.rebuild(name) end)
        end
    end
    control("Reset aura adjustments ("..(body and "Body" or auraFit.side)..")",function() auraFit.reset(name); auraFit.rebuild(name) end)
end
function cosmeticFit.rebuild(cat,name)
    local selection=states[cat].selected
    if selection then
        if cat=="Accessories" and name then
            local result=cosmeticFit.updateAccessory(name)
            if result==nil then apply(cat,selection) end
        else apply(cat,selection) end
    end
    saveConfig(false)
    local scroll=list.CanvasPosition
    refresh()
    list.CanvasPosition=scroll
end
function cosmeticFit.fields(cat,name)
    local v=cosmeticFit.get(cat,name)
    for _,field in ipairs({{"scale","Scale"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}) do
        local key,label=field[1],field[2]
        local row=frame(list,UDim2.new(),UDim2.new(1,-7,0,34),C.tile)
        round(row,6); C.outline(row); row.LayoutOrder=#list:GetChildren()
        local unit=key=="scale" and "x" or ((key=="pitch" or key=="yaw" or key=="roll") and " deg" or "")
        local caption=text(row,"TextLabel",label.."  "..string.format("%.2f",v[key])..unit,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
        caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true
        for i,sign in ipairs({-1,1}) do
            local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button)
            b.TextSize=18
            b.Activated:Connect(function()
                cosmeticFit.change(cat,name,key,sign)
                cosmeticFit.rebuild(cat,name)
            end)
        end
    end
    control("Reset adjustments | "..name,function()
        cosmeticFit.reset(cat,name)
        cosmeticFit.rebuild(cat,name)
    end)
end
function cosmeticFit.openAccessory(name)
    if not table.find(accessoryList(states.Accessories.selected),name) then return end
    tab="Accessories"; windowUI.lastCategory=tab
    if search.Text~="" then search.Text="" end
    cosmeticFit.accessoryExpanded[name]=true
    cosmeticFit.focus.Accessories=name
    refresh()
    list.CanvasPosition=Vector2.zero
end
function cosmeticFit.controls(cat)
    if not cosmeticFit.supported[cat] then return end
    local selection=states[cat].selected
    if cat=="Accessories" then
        local items=accessoryList(selection)
        local open=cosmeticFit.accessoryExpanded
        for name in pairs(open) do
            if not table.find(items,name) then open[name]=nil end
        end
        if #items==0 then return end
        -- The selected row is brought to the top without changing equip order.
        local focus=cosmeticFit.focus.Accessories
        local index=focus and table.find(items,focus)
        if index and index>1 then table.remove(items,index); table.insert(items,1,focus) end
        local heading=text(list,"TextLabel","Equipped accessories | edit individually",UDim2.new(),UDim2.new(1,-7,0,26),C.muted)
        heading.LayoutOrder=#list:GetChildren(); heading.TextSize=12
        for _,item in ipairs(items) do
            local name=item
            local expanded=open[name]==true
            local errorText=states.Accessories.itemErrors and states.Accessories.itemErrors[name]
            control((expanded and "Close adjustments | " or "Edit adjustments | ")..name,function()
                open[name]=not expanded or nil
                local scroll=list.CanvasPosition
                refresh()
                list.CanvasPosition=scroll
            end,expanded and C.accent or C.tile)
            if expanded then
                if errorText then
                    local warning=text(list,"TextLabel",errorText,UDim2.new(),UDim2.new(1,-7,0,28),C.muted)
                    warning.LayoutOrder=#list:GetChildren(); warning.TextWrapped=true; warning.TextSize=11
                end
                cosmeticFit.fields("Accessories",name)
            end
        end
        return
    end
    local name=selection
    if type(name)~="string" then return end
    control((cosmeticFit.expanded[cat] and "Hide" or "Show").." visual adjustments | "..name,function()
        cosmeticFit.expanded[cat]=not cosmeticFit.expanded[cat]
        list.CanvasPosition=Vector2.zero; refresh()
    end,C.accent)
    if cosmeticFit.expanded[cat] then cosmeticFit.fields(cat,name) end
end
local function loadSelection(selected,anchor)
    accessoryAnchor=table.find(anchors,anchor) and anchor or "Auto"
    selected=validSelection(selected)
    for _,cat in ipairs(categories) do reset(cat) end
    for _,cat in ipairs(categories) do if selected[cat] then apply(cat,selected[cat]) end end
end
-- Confirmation modal: static 3D asset preview, never equips until confirmed.
local previewModal=nil
closePreview=function()
    if previewModal then previewModal:Destroy(); previewModal=nil end
end
local function selectedItem(cat,name)
    return cat=="Accessories" and table.find(accessoryList(states[cat].selected),name)~=nil
        or states[cat].selected==name
end
local function chooseItem(cat,name)
    local ok
    if cat=="Accessories" then
        local selected=accessoryList(states[cat].selected)
        local index=table.find(selected,name)
        if index then table.remove(selected,index)
        else
            -- Every distinct wing is an independent accessory.
            table.insert(selected,name)
        end
        ok=apply(cat,selected)
    else ok=apply(cat,name) end
    saveConfig(false); refresh()
    if ok and settings.autoHide then setVisible(false) end
end
local function openPreview(cat,name)
    closePreview()
    search:ReleaseFocus()
    local entry=sourceFor(cat,name)
    if not entry then states[cat].message="Model unavailable"; updateStatus(); return end
    local modal=frame(panel,UDim2.new(),UDim2.fromScale(1,1),C.bg)
    previewModal=modal; modal.ZIndex=20; modal.Active=true; round(modal,14)
    local function label(kind,value,pos,size,color,bg)
        local o=text(modal,kind,value,pos,size,color,bg); o.ZIndex=21; return o
    end
    local heading=label("TextLabel",name,UDim2.fromOffset(18,8),UDim2.new(1,-36,0,54),C.text)
    heading.TextWrapped=true; heading.TextSize=18; heading.Font=Enum.Font.GothamBold
    local meta=label("TextLabel",cat.." | "..valueLabel(cat,name),UDim2.fromOffset(12,62),UDim2.new(1,-24,0,24),C.muted)
    meta.TextWrapped=true
    local view=Instance.new("ViewportFrame",modal)
    view.Position=UDim2.fromOffset(18,94); view.Size=UDim2.new(1,-36,1,-193)
    view.BackgroundColor3=C.panel; view.BorderSizePixel=0; view.ZIndex=21; round(view,10)
    view.Ambient=Color3.fromRGB(180,180,180); view.LightColor=Color3.new(1,1,1)
    view.LightDirection=Vector3.new(-1,-1,-1)
    local world=Instance.new("WorldModel",view)
    local camera=Instance.new("Camera",view); camera.FieldOfView=40; view.CurrentCamera=camera
    local visual=Instance.new("Model",world)
    local hint="Static 3D view; pose and effects may differ when equipped."
    local success,err=pcall(function()
        local src=entry.object
        local sourceParts=parts(src)
        local rest=nil
        if cat=="Accessories" or cat=="Cloaks" then
            local root=accessoryRig.root(src)
            if root then rest=wingRestFrames(src,root) end
        end
        local function partAllowed(p)
            if cat~="Shirts" and cat~="Pants" then return true end
            local node=p
            while node and node~=src do
                if bodyNames[node.Name] then return bodyAllowed(cat,node.Name) end
                node=node.Parent
            end
            return true
        end
        local count=0
        for _,p in ipairs(sourceParts) do
            if count>=150 then hint="Partial view: 150-part limit."; break end
            if p.Transparency<.99 and p.Name~="RootPart" and partAllowed(p) then
                local copy=cleanClone(p)
                if copy then
                    copy.CFrame=rest and rest[p] or p.CFrame
                    copy.Parent=visual; count+=1
                end
            end
        end
        if #visual:GetChildren()==0 then
            -- Particle-only assets cannot be shown as a reliable 3D thumbnail.
            hint="No visible mesh for preview."
            local emitter=src:IsA("ParticleEmitter") and src or src:FindFirstChildWhichIsA("ParticleEmitter",true)
            if emitter and emitter.Texture~="" then
                local icon=Instance.new("ImageLabel",view)
                icon.BackgroundTransparency=1; icon.Size=UDim2.fromOffset(120,120)
                icon.AnchorPoint=Vector2.new(.5,.5); icon.Position=UDim2.fromScale(.5,.5)
                icon.Image=emitter.Texture; icon.ScaleType=Enum.ScaleType.Fit; icon.ZIndex=22
                hint="Particle texture (not an effect simulation)."
            end
            return
        end
        local cf,size=visual:GetBoundingBox()
        local center=cf.Position
        local radius=math.max(size.Magnitude/2,.1)
        local dist=radius/math.sin(math.rad(camera.FieldOfView/2))*1.15
        local direction=Vector3.new(.35,.18,1).Unit
        local function aim() camera.CFrame=CFrame.lookAt(center+direction*dist,center) end
        aim()
        local rotate=label("TextButton","Rotate view",UDim2.new(0,18,1,-91),UDim2.fromOffset(112,28),C.text,C.tile)
        rotate.Activated:Connect(function()
            direction=CFrame.Angles(0,math.rad(45),0):VectorToWorldSpace(direction); aim()
        end)
    end)
    if not success then hint="Preview unavailable"; warn("[Preview]",err) end
    local note=label("TextLabel",hint,UDim2.new(0,138,1,-93),UDim2.new(1,-150,0,32),C.muted)
    note.TextWrapped=true; note.TextSize=11
    local cancel=label("TextButton","Cancel",UDim2.new(0,18,1,-47),UDim2.new(.5,-26,0,35),C.text,C.tile)
    local confirm=label("TextButton",selectedItem(cat,name) and "Remove" or "Equip",UDim2.new(.5,8,1,-47),UDim2.new(.5,-26,0,35),C.text,C.accent)
    cancel.Activated:Connect(closePreview)
    confirm.Activated:Connect(function()
        closePreview()
        if selectedItem(cat,name) and cat~="Accessories" then reset(cat); saveConfig(false); refresh() else chooseItem(cat,name) end
    end)
end
local thumbnailQueue={}
local function renderThumbnail(item)
    local view=item.view
    local entry=sourceFor(item.cat,item.name)
    if not entry then return end
    local src=entry.object
    local model=Instance.new("Model",view)
    local root=accessoryRig.root(src)
    local rest=root and wingRestFrames(src,root)
    local count=0
    for _,p in ipairs(parts(src)) do
        if count>=35 then break end
        if p.Transparency<.99 and p.Name~="RootPart" then
            local allowed=true
            if item.cat=="Shirts" or item.cat=="Pants" then
                local node=p
                while node and node~=src do
                    if bodyNames[node.Name] then allowed=bodyAllowed(item.cat,node.Name); break end
                    node=node.Parent
                end
            end
            if allowed then
                local copy=cleanClone(p)
                if copy then copy.CFrame=rest and rest[p] or p.CFrame; copy.Parent=model; count+=1 end
            end
        end
    end
    if count>0 then
        local camera=Instance.new("Camera",view); camera.FieldOfView=40; view.CurrentCamera=camera
        local cf,size=model:GetBoundingBox()
        local distance=math.max(size.Magnitude/2,.1)/math.sin(math.rad(20))*1.2
        camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(.25,.1,1).Unit*distance,cf.Position)
        item.placeholder.Visible=false
    else
        local emitter=src:IsA("ParticleEmitter") and src or src:FindFirstChildWhichIsA("ParticleEmitter",true)
        if emitter and emitter.Texture~="" then
            local icon=Instance.new("ImageLabel",view); icon.BackgroundTransparency=1; icon.Size=UDim2.fromScale(1,1); icon.Image=emitter.Texture; icon.ScaleType=Enum.ScaleType.Fit
            item.placeholder.Visible=false
        end
    end
end
local function catalogRow(cat,name)
    local special=cat=="Accessories" and presetWings[name]
    local available=sourceFor(cat,name)~=nil
    local editable=cat=="Accessories" and selectedItem(cat,name)
    local row=frame(list,UDim2.new(),UDim2.new(1,-7,0,special and 116 or (editable and 100 or 70)),selectedItem(cat,name) and C.accent or C.tile)
    round(row,8); row.LayoutOrder=#list:GetChildren()
    C.outline(row,selectedItem(cat,name) and C.muted or C.edge)
    local view=Instance.new("ViewportFrame",row)
    view.Position=UDim2.fromOffset(5,5); view.Size=UDim2.fromOffset(60,60); view.BackgroundColor3=C.bg; view.BorderSizePixel=0; round(view,6)
    view.Ambient=Color3.fromRGB(190,190,190)
    local placeholder=text(view,"TextLabel",performance.options.thumbnails and "3D OFF" or "3D",UDim2.new(),UDim2.fromScale(1,1),C.muted)
    local preview=text(row,"TextButton","",UDim2.fromOffset(5,5),UDim2.fromOffset(60,60),C.text)
    preview.ZIndex=3; preview.Activated:Connect(function() openPreview(cat,name) end)
    local n=text(row,"TextLabel",name,UDim2.fromOffset(73,3),UDim2.new(1,-149,0,41),C.text)
    n.TextXAlignment=Enum.TextXAlignment.Left; n.TextWrapped=true; n.TextSize=14; n.Font=Enum.Font.GothamBold
    local desc=settings.showValues and valueLabel(cat,name) or (selectedItem(cat,name) and "Selected" or "Available")
    local v=text(row,"TextLabel",desc,UDim2.fromOffset(73,44),UDim2.new(1,-149,0,21),C.text)
    v.TextXAlignment=Enum.TextXAlignment.Left; v.TextSize=12; v.TextWrapped=true
    local action=text(row,"TextButton",not available and "Missing" or (selectedItem(cat,name) and "Remove" or "Equip"),UDim2.new(1,-70,0,18),UDim2.fromOffset(65,33),C.text,not available and C.button or (selectedItem(cat,name) and C.remove or C.equip))
    action.TextSize=13
    action.Activated:Connect(function()
        if not available then states[cat].message="Model unavailable in this place"; updateStatus(); return end
        if settings.previewBeforeEquip and not selectedItem(cat,name) then openPreview(cat,name)
        elseif selectedItem(cat,name) and cat~="Accessories" then reset(cat); saveConfig(false); refresh()
        else chooseItem(cat,name) end
    end)
    if editable and not special then
        local edit=text(row,"TextButton","Edit adjustments",UDim2.fromOffset(8,72),UDim2.new(1,-16,0,23),C.text,C.bg)
        edit.TextSize=13
        edit.Activated:Connect(function() cosmeticFit.openAccessory(name) end)
    end
    if special then
        local active=wingPresets[name]
        local note=text(row,"TextLabel",active and (active.." position (approx.)") or "Position: Auto (estimated)",UDim2.fromOffset(8,70),UDim2.new(1,-16,0,15),C.muted)
        note.TextSize=10; note.TextXAlignment=Enum.TextXAlignment.Left
        for i,mode in ipairs({"Angel","Susanoo"}) do
            local btn=text(row,"TextButton",mode.." position",UDim2.new((i-1)*.5,8,0,87),UDim2.new(.5,-12,0,24),C.text,active==mode and C.accent or C.bg)
            btn.TextSize=11
            btn.Activated:Connect(function()
                -- An explicit preset never borrows the other wing's animation.
                wingPresets[name]=mode
                if selectedItem(cat,name) then apply(cat,states[cat].selected); saveConfig(false); refresh()
                elseif available then chooseItem(cat,name)
                else saveConfig(false); states[cat].message="Preset saved; model not loaded"; refresh() end
            end)
        end
    end
    table.insert(thumbnailQueue,{view=view,row=row,cat=cat,name=name,placeholder=placeholder})
end
-- Only render visible thumbnails, at most two per frame; discard offscreen geometry.
local function updateThumbnails()
    if not panel.Visible or tab==settingsTab or tab==performanceTab or performance.options.thumbnails then return end
    if performance.options.lightMenu then
        local now=os.clock()
        if now<performance.nextThumbnail then return end
        performance.nextThumbnail=now+.15
    end
    local top=list.AbsolutePosition.Y
    local bottom=top+list.AbsoluteSize.Y
    local budget=performance.options.lightMenu and 1 or 2
    for _,item in ipairs(thumbnailQueue) do
        if item.row.Parent then
            local y=item.row.AbsolutePosition.Y
            local visible=y+item.row.AbsoluteSize.Y>=top-70 and y<=bottom+70
            if visible and not item.loaded and budget>0 then
                item.loaded=true; budget-=1
                local ok,err=pcall(renderThumbnail,item)
                if not ok then warn("[Thumbnail]",item.name,err) end
            elseif not visible and item.loaded then
                item.loaded=false; item.view.CurrentCamera=nil
                for _,child in ipairs(item.view:GetChildren()) do
                    if child:IsA("Model") or child:IsA("Camera") or child:IsA("ImageLabel") then child:Destroy() end
                end
                item.placeholder.Visible=true
            end
        end
    end
end
refresh=function()
    table.clear(thumbnailQueue)
    for _,o in ipairs(list:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
    local misc=tab==settingsTab or tab==performanceTab
    if not misc then windowUI.lastCategory=tab end
    windowUI.categoryBar.Visible=not misc
    search.Visible=not misc; windowUI.searchScope.Visible=not misc; resetTab.Visible=not misc
    search.PlaceholderText=windowUI.searchAll and "Search all cosmetics..." or ("Search "..tab.."...")
    windowUI.searchScope.Text=windowUI.searchAll and "All categories" or "This category"
    anchorButton.Visible=not misc and tab=="Accessories"
    local listTop=misc and 129 or (anchorButton.Visible and 242 or 207)
    list.Position=UDim2.fromOffset(12,listTop)
    list.Size=UDim2.new(1,-24,1,-(listTop+88))
    info.Position=UDim2.fromOffset(14,misc and 100 or 181)
    resetAll.Text=tab==performanceTab and "Reset cosmetics only" or (misc and "Reset cosmetics" or "Reset all")
    windowUI.resize.Visible=not windowUI.maximized
    if tab==performanceTab then
        info.Text="FPS Boost / Local Weather"
        performance.controls()
        updateStatus(); return
    end
    if misc then
        info.Text="Settings / "..settingsPage
        local pages={"Contribute","General","Catalog","Wings & Clothing","Accessories","Blade Auras","Loadouts","Diagnostics"}
        if settingsPage~="Home" then
            control("< All sections",function() settingsPage="Home"; list.CanvasPosition=Vector2.zero; refresh() end,C.accent)
        else
            for _,page in ipairs(pages) do
                control(page,function() settingsPage=page; list.CanvasPosition=Vector2.zero; refresh() end)
            end
            updateStatus(); return
        end
        local groups={General={{"autoSave","Auto Save"},{"autoHide","Auto-hide after equip"},{"hideOnStart","Hide on startup"}},
            Catalog={{"sortByValue","Sort by value"},{"showValues","Show values"},{"extraValues","Community estimates"},{"previewBeforeEquip","Confirm before equipping"}},
            ["Wings & Clothing"]={{"animateWings","Animate wings"},{"replaceWings","Hide original wings"}},
            Accessories={{"animateAccessories","Animate accessories and tails"},{"liveWingRoot","Follow observed anchor"},{"autoCapture","Learn equipped anchors"}},
            ["Blade Auras"]={{"attackAuraEffects","Attack trail & particles"},{"attackAuraFallback","Animation / click fallback"},{"hideOriginalBladeAura","Hide original blade aura"}}}
        for _,entry in ipairs(groups[settingsPage] or {}) do
            local k,label=entry[1],entry[2]
            control(label..": "..(settings[k] and "ON" or "OFF"),function()
                settings[k]=not settings[k]
                if k=="hideOriginalBladeAura" or k=="attackAuraEffects" then
                    auraFit.restoreOriginal()
                end
                if k=="replaceWings" or k=="animateWings" or k=="animateAccessories" or k=="liveWingRoot" or k=="autoCapture" then
                    for _,cat in ipairs({"Accessories","Cloaks"}) do if states[cat].selected then apply(cat,states[cat].selected) end end
                end
                saveConfig(true); refresh()
            end,settings[k] and C.accent or C.tile)
        end
        local function adjust(label,value,delta,lo,hi,cat,setter)
            control(string.format("%s: %.2f | +",label,value),function()
                setter(math.clamp(value+delta,lo,hi)); if cat=="Outfits" then for c in pairs(clothingCats) do if states[c].selected then apply(c,states[c].selected) end end elseif states[cat].selected then apply(cat,states[cat].selected) end; saveConfig(false); refresh()
            end)
            control(label.." | -",function()
                setter(math.clamp(value-delta,lo,hi)); if cat=="Outfits" then for c in pairs(clothingCats) do if states[c].selected then apply(c,states[c].selected) end end elseif states[cat].selected then apply(cat,states[cat].selected) end; saveConfig(false); refresh()
            end)
        end
        if settingsPage=="Wings & Clothing" then
        adjust("Clothing scale",clothingScale,.03,.9,1.25,"Outfits",function(v) clothingScale=v end)
        for _,equippedName in ipairs(accessoryList(states.Accessories.selected)) do
            local wingName=equippedName
            if isWings(wingName) then
            control("Edit "..wingName,function()
                tab="Accessories"; search.Text=""
                cosmeticFit.openAccessory(wingName)
            end,C.accent)
            local v=wingAdjustments[wingName] or {height=0,depth=0,yaw=0,pitch=0}
            control("Anchor: "..wingName..(wingName=="Ulquiorra's Wings" and " / Bambietta reference" or " / Auto"),function() diagnostic() end)
            local function setWing(key,value)
                local current=wingAdjustments[wingName] or {height=0,depth=0,yaw=0,pitch=0}
                current[key]=value; wingAdjustments[wingName]=current
            end
            adjust("Wing height",v.height,.15,-8,8,"Accessories",function(n) setWing("height",n) end)
            adjust("Wing depth",v.depth,.15,-5,5,"Accessories",function(n) setWing("depth",n) end)
            adjust("Wing yaw (degrees)",v.yaw,15,-180,180,"Accessories",function(n) setWing("yaw",n) end)
            adjust("Wing pitch (degrees)",v.pitch,15,-180,180,"Accessories",function(n) setWing("pitch",n) end)
            control("Reset this wing anchor",function()
                wingAdjustments[wingName]=nil; wingPresets[wingName]=nil
                apply("Accessories",states.Accessories.selected); saveConfig(false); refresh()
            end)
            end
        end
        control("Reset visual adjustments",function()
            clothingScale=1.04; table.clear(wingAdjustments); table.clear(wingPresets)
            for _,cat in ipairs({"Outfits","Shirts","Pants","Accessories"}) do if states[cat].selected then apply(cat,states[cat].selected) end end
            saveConfig(false); refresh()
        end)
        end
        if settingsPage=="Accessories" then
            control("Animation policy: original only",function() diagnostic() end)
            for _,cat in ipairs({"Accessories","Cloaks"}) do
                for _,r in ipairs(states[cat].records) do
                    if r.wingRig then control(r.sourceName.." | "..r.mode,function() diagnostic() end) end
                end
            end
            local learned=0; for _ in pairs(anchorMemory) do learned+=1 end
            control("Learned anchors: "..learned,function() diagnostic() end)
            control("Clear learned anchors",function()
                table.clear(anchorMemory); table.clear(accessoryRig.samples)
                for _,cat in ipairs({"Accessories","Cloaks"}) do if states[cat].selected then apply(cat,states[cat].selected) end end
                saveConfig(true); refresh()
            end)
        end
        if settingsPage=="General" then
            control("Save settings now",function() saveConfig(true); refresh() end)
        end
        if settingsPage=="Contribute" then
            local function note(value,height)
                local label=text(list,"TextLabel",value,UDim2.new(),UDim2.new(1,-7,0,height),C.muted)
                label.LayoutOrder=#list:GetChildren()
                label.TextWrapped=true; label.TextSize=12
            end
            note("Optional: scan visible, recognized cosmetic models and active animation IDs. Local reports only; no names, account IDs, chat or server IDs. No automatic upload.",70)
            control(settings.contributionScanner and "Disable local collection" or "Enable local collection (opt in)",function()
                settings.contributionScanner=not settings.contributionScanner
                if settings.contributionScanner then contribution.start() else contribution.status="Collection paused" end
                saveConfig(true); refresh()
            end,settings.contributionScanner and C.accent or C.tile)
            control("Status: "..contribution.status,function() refresh() end)
            note("Files: AOTR_Contribution_Animations.json and AOTR_Contribution_Anchors.json. Review them before sharing. Disabling collection keeps your existing reports.",62)
            control("Copy public contribution page URL",function()
                local url="https://github.com/KradyusVN/aotr-script-skin-changer/issues/new"
                if type(setclipboard)=="function" then
                    local ok=pcall(setclipboard,url)
                    storageStatus=ok and "URL copied. Review reports before sharing." or "URL printed to console"
                    if not ok then print(url) end
                else print(url); storageStatus="URL printed to console" end
                updateStatus()
            end)
        end
        if settingsPage=="Diagnostics" then
            control("Refresh catalog / diagnostics",function() diagnostic(); storageStatus="Diagnostics printed to console"; refresh() end)
        end
        if settingsPage=="Loadouts" then
        for i=1,3 do
            local key=tostring(i)
            control("Save loadout "..key..(profiles[key] and " (overwrite)" or " (empty)"),function()
                profiles[key]={selected=snapshot(),anchor=accessoryAnchor}; saveConfig(true); refresh()
            end)
            control("Load loadout "..key..(profiles[key] and "" or " (empty)"),function()
                local p=profiles[key]
                if p then loadSelection(p.selected,p.anchor); saveConfig(false); refresh(); if settings.autoHide then setVisible(false) end end
            end)
            if profiles[key] then control("Delete loadout "..key,function() profiles[key]=nil; saveConfig(true); refresh() end) end
        end
        end
        if settingsPage=="Catalog" then
            control("Source: AoTR Hub (partial)",function() storageStatus="Hub snapshot: Dec 22, 2026; board marked 12/08"; updateStatus() end)
            control("Additional source: Game.Guide",function() storageStatus="Unofficial estimates: Dec 21, 2026"; updateStatus() end)
        end
        updateStatus(); return
    end
    if tab=="Blades" then bladeFit.controls() end
    if tab=="Auras" then auraFit.controls() end
    if cosmeticFit.supported[tab] then cosmeticFit.controls(tab) end
    local q=search.Text:lower()
    local global=windowUI.searchAll and q~=""
    local shown,total=0,0
    catalogSignature=signature(tab)
    local sections=global and categories or {tab}
    for _,category in ipairs(sections) do
        local items=names(category)
        total+=#items
        local first=true
        for _,name in ipairs(items) do
            if name:lower():find(q,1,true) or (global and category:lower():find(q,1,true)) then
                if global and first then
                    local heading=text(list,"TextLabel",category,UDim2.new(),UDim2.new(1,-7,0,26),C.muted)
                    heading.Font=Enum.Font.GothamBold; heading.TextXAlignment=Enum.TextXAlignment.Left
                    heading.LayoutOrder=#list:GetChildren()
                    first=false
                end
                shown+=1; catalogRow(category,name)
            end
        end
    end
    info.Text=string.format("%d / %d models | %s",shown,total,global and "All categories" or (settings.sortByValue and "Value" or "A-Z"))
    if total==0 then
        control("No models available here - diagnostics",function() diagnostic(); states[tab].message="Diagnostics printed to console"; updateStatus() end)
    elseif shown==0 then
        control("No matches - clear search",function() search.Text="" end)
    end
    anchorButton.Text="Anchor: "..accessoryAnchor.." | multi-select"
    updateStatus()
end
-- Main bar groups cosmetics separately from performance and settings.
local tabs=table.clone(categories)
local function updateTabs()
    local activeVisible=false
    local first=nil
    for _,cat in ipairs(tabs) do
        local available=#names(cat)>0 or states[cat].selected~=nil
        local button=buttons[cat]
        if button then
            button.Visible=available
            if available then
                first=first or cat
                if cat==tab then activeVisible=true end
            end
        end
    end
    if tab~=settingsTab and tab~=performanceTab and not activeVisible and first then
        tab=first; windowUI.lastCategory=first
        search.Text=""; list.CanvasPosition=Vector2.zero
        return true
    end
    return false
end
for i,cat in ipairs(tabs) do
    local category=cat
    local width=(#cat>8) and 108 or 84
    local b=text(windowUI.categoryBar,"TextButton",cat,UDim2.new(),UDim2.fromOffset(width,30),C.text,C.tile)
    b.LayoutOrder=i; b.TextSize=13; b.TextWrapped=true
    buttons[cat]=b
    b.Activated:Connect(function()
        tab=category; windowUI.lastCategory=category
        search.Text=""; list.CanvasPosition=Vector2.zero; refresh()
    end)
end
do
    local main={{"Accessories","Cosmetics"},{"FPS & Weather",performanceTab},{"Settings",settingsTab}}
    for i,entry in ipairs(main) do
        local key=entry[2]
        local b=text(windowUI.mainBar,"TextButton",entry[1],UDim2.new((i-1)/3,4,0,3),UDim2.new(1/3,-8,0,32),C.text,C.tile)
        b.TextSize=14; b.TextWrapped=true
        windowUI.mainButtons[key]=b
        b.Activated:Connect(function()
            tab=key=="Cosmetics" and windowUI.lastCategory or key
            updateTabs()
            search.Text=""; list.CanvasPosition=Vector2.zero; refresh()
        end)
    end
end
updateTabs()
connect(search:GetPropertyChangedSignal("Text"),function() list.CanvasPosition=Vector2.zero; refresh() end)
windowUI.searchScope.Activated:Connect(function()
    windowUI.searchAll=not windowUI.searchAll
    list.CanvasPosition=Vector2.zero; refresh()
end)
resetTab.Activated:Connect(function() if states[tab] then reset(tab); saveConfig(false); refresh() end end)
resetAll.Activated:Connect(function() for _,cat in ipairs(categories) do reset(cat) end; saveConfig(false); refresh() end)
anchorButton.Activated:Connect(function()
    local index=table.find(anchors,accessoryAnchor) or 1
    accessoryAnchor=anchors[index%#anchors+1]
    if states.Accessories.selected then apply("Accessories",states.Accessories.selected) end
    saveConfig(false); refresh()
end)
local drag,origin,initial
local function toggle()
    setVisible(not panel.Visible); drag=nil
end
local function startDrag(i,mode)
    if windowUI.maximized then return end
    if i.UserInputType~=Enum.UserInputType.MouseButton1 and i.UserInputType~=Enum.UserInputType.Touch then return end
    drag=i; origin=i.Position
    initial={mode=mode,x=panel.Position.X.Offset,y=panel.Position.Y.Offset,w=panel.Size.X.Offset,h=panel.Size.Y.Offset}
end
title.InputBegan:Connect(function(i) startDrag(i,"move") end)
windowUI.resize.InputBegan:Connect(function(i) startDrag(i,"resize") end)
connect(UIS.InputChanged,function(i)
    if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
        local delta=i.Position-origin
        if initial.mode=="resize" then
            local v=windowUI.viewport()
            local f=math.max(scale.Scale,.01)
            windowUI.w=math.clamp(initial.w+delta.X/f,windowUI.minW,math.max(windowUI.minW,(v.X-16)/f))
            windowUI.h=math.clamp(initial.h+delta.Y/f,windowUI.minH,math.max(windowUI.minH,(v.Y-16)/f))
        else
            windowUI.x=initial.x+delta.X; windowUI.y=initial.y+delta.Y
        end
        fit()
    end
end)
local function finishDrag()
    if not drag then return end
    drag=nil
    if not windowUI.maximized then
        windowUI.x=panel.Position.X.Offset; windowUI.y=panel.Position.Y.Offset
        windowUI.w=panel.Size.X.Offset; windowUI.h=panel.Size.Y.Offset
        windowUI.saveBounds()
    end
end
connect(UIS.InputEnded,function(i)
    if i==drag or (drag and drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1) then finishDrag() end
end)
connect(UIS.WindowFocusReleased,finishDrag)
connect(UIS.InputBegan,function(i,processed)
    if i.KeyCode==Enum.KeyCode.J and not UIS:GetFocusedTextBox() then toggle() end
    if not processed and not panel.Visible and not UIS:GetFocusedTextBox()
        and i.UserInputType==Enum.UserInputType.MouseButton1 then auraAttack.noteInput() end
end)
minimize.Activated:Connect(function() finishDrag(); setVisible(false) end)
windowUI.launcher.Activated:Connect(function() setVisible(true); refresh() end)
windowUI.maximize.Activated:Connect(function()
    finishDrag()
    if not windowUI.maximized then windowUI.saveBounds() end
    windowUI.maximized=not windowUI.maximized
    windowUI.maximize.Text=windowUI.maximized and "Restore" or "[]"
    windowUI.maximize.TextSize=windowUI.maximized and 9 or 15
    windowUI.resize.Visible=not windowUI.maximized
    fit()
end)
close.Activated:Connect(function() finishDrag(); windowUI.saveBounds(); gui:Destroy() end)
connect(RunService.PreSimulation,function()
    if closed then return end
    local now=os.clock()
    for _,cat in ipairs({"Accessories","Cloaks","Outfits"}) do
        for _,r in ipairs(states[cat].records) do
            if r.wingRig and r.root.Parent and r.visual.Parent and accessoryRig.animated(r) then
                if r.track then
                    if r.track.Length>0 then
                        r.mode=r.track.IsPlaying and "Original clip" or "Original clip: finished"
                    elseif now-(r.trackStarted or 0)>12 then
                        pcall(function() r.track:Stop(0); r.track:Destroy() end)
                        r.track=nil
                        accessoryRig.restorePose(r)
                        r.mode="Static: original clip unavailable"
                        warn("[V7.0 Original Animation]",r.sourceName,r.mode)
                    end
                elseif not r.clipAttempted then
                    local valid=#r.posePairs>0 and #r.posePairs==#r.restJoints
                        and r.referenceModel and r.referenceModel.Parent
                        and player.Character and r.referenceModel:IsDescendantOf(player.Character)
                    if valid then
                        for _,pair in ipairs(r.posePairs) do
                            if not pair.src.Parent or not pair.dst.Parent
                                or not pair.src:IsDescendantOf(r.referenceModel)
                                or not pair.dst:IsDescendantOf(r.visual) then valid=false; break end
                        end
                    end
                    if valid then
                        for _,pair in ipairs(r.posePairs) do
                            local cf=pair.src.Transform
                            local scale=r.cosmeticAdjustment and r.cosmeticAdjustment.scale or 1
                            pair.dst.Transform=scale==1 and cf or CFrame.new(cf.Position*scale)*cf.Rotation
                        end
                        r.mode="Observed original pose"
                    else
                        accessoryRig.restorePose(r)
                        accessoryRig.startOriginal(r)
                    end
                end
            end
        end
    end
end)
local elapsed=0
connect(RunService.PreRender,function(dt)
    if closed then return end
    elapsed+=dt
    performance.tick(dt)
    if panel.Visible and not UIS.MouseIconEnabled then UIS.MouseIconEnabled=true end
    updateThumbnails()
    for _,cat in ipairs(categories) do
        local s=states[cat]
        for _,r in ipairs(s.records) do
            if r.target.Parent and r.visual.Parent then
                if r.wingRig then
                    r.root.CFrame=wingWorld(r.target,r)
                    for _,m in ipairs(r.extraMounts or {}) do
                        if m.root.Parent and m.target.Parent then
                            local off=r.cosmeticAdjustment and cosmeticFit.transform(m.offset,r.cosmeticAdjustment) or m.offset
                            m.root.CFrame=m.target.CFrame*off
                        end
                    end
                elseif cat~="Auras" then r.visual.CFrame=cosmeticFit.rigidWorld(r) end
                -- Aura carriers receive exactly one final world transform below.
                if r.preservedFoot then
                    local ch=player.Character
                    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
                    r.visual.Transparency=(hum and hum.Health<=0) and 1 or 0
                end
                if r.follow then r.visual.Transparency=r.target.Transparency end
                if cat=="Auras" then
                    auraAttack.fitCarrier(r)
                    local visible=r.target.Transparency<.99
                    if r.bodyAura then
                        local ch=player.Character
                        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
                        visible=ch~=nil and r.target:IsDescendantOf(ch) and (not hum or hum.Health>0)
                    end
                    if r.visible~=visible then
                        r.visible=visible
                        for _,e in ipairs(r.idleEmitters or {}) do if e.Parent then e.Enabled=visible end end
                    end
                end
            elseif r.visual.Parent then
                if r.wingRig then
                    for _,p in ipairs(parts(r.visual)) do p.LocalTransparencyModifier=1 end
                else r.visual.Transparency=1 end
                if cat=="Auras" then
                    r.visible=false
                    for _,e in ipairs(r.idleEmitters or {}) do if e.Parent then e.Enabled=false end end
                end
            end
        end
        for p in pairs(s.hidden) do if p.Parent then p.LocalTransparencyModifier=1 end end
    end
    auraAttack.update(os.clock())
    auraFit.syncOriginal(os.clock())
    if elapsed>=1 then
        elapsed=0
        fit()
        local ch=player.Character
        local rig=getRig()
        local learned=false
        if ch and settings.autoCapture then
            local ok,result=pcall(accessoryRig.capture,ch)
            if ok then learned=result else warn("[V7.0 AutoCapture]",result) end
        end
        for _,cat in ipairs(categories) do
            local s=states[cat]
            if s.selected then
                local stale=s.character~=ch or s.rig~=rig or s.retry==true
                if not stale then for _,r in ipairs(s.records) do if not r.target.Parent or not r.visual.Parent or not ch or not r.target:IsDescendantOf(ch) then stale=true; break end end end
                if not stale and cat=="Auras" and ch then
                    local root=ch:FindFirstChild("HumanoidRootPart")
                    if root then
                        for _,r in ipairs(s.records) do
                            if r.bodyAura and r.target~=root then stale=true; break end
                        end
                    end
                end
                if not stale and (cat=="Accessories" or cat=="Cloaks") and ch then
                    if s.missing then
                        for name in pairs(s.missing) do
                            if sourceFor(cat,name) then stale=true; break end
                        end
                    end
                    if learned then stale=true end
                    for _,r in ipairs(s.records) do
                        if r.wingRig then
                            local ref
                            if r.isWing then ref=wingRootOnCharacter(ch,r.sourceName) else ref=accessoryRig.reference(ch,r.sourceName) end
                            if not r.root.Parent or ref~=r.reference then stale=true; break end
                        end
                    end
                    if not stale and cat=="Accessories" and settings.replaceWings then
                        local hasWings=false
                        for _,r in ipairs(s.records) do if r.wingRig and r.isWing then hasWings=true; break end end
                        if hasWings then
                            for _,obj in ipairs(ch:GetChildren()) do
                                if (obj:IsA("Model") or obj:IsA("Accessory")) and isWings(obj.Name) then
                                    for _,p in ipairs(parts(obj)) do hide(cat,p) end
                                end
                            end
                        end
                    end
                end
                if stale then apply(cat,s.selected) end
            end
        end
        if learned then saveConfig(false) end
        if not performance.options.lightMenu or (panel.Visible and os.clock()>=performance.nextMenuCheck) then
            performance.nextMenuCheck=os.clock()+3
            if updateTabs() or (tab~=settingsTab and tab~=performanceTab and signature(tab)~=catalogSignature) then refresh() else updateStatus() end
        elseif panel.Visible then updateStatus() end
    end
end)
connect(player.CharacterAdded,function()
    auraAttack.inputUntil=0; auraAttack.nextAnimCheck=0; auraAttack.animationActive=false
    for _,cat in ipairs(categories) do clear(cat) end
end)
gui.Destroying:Connect(function()
    if closed then return end
    closed=true
    setVisible(false)
    for _,c in ipairs(connections) do c:Disconnect() end
    performance.restoreAll()
    for _,cat in ipairs(categories) do reset(cat) end
    overlay:Destroy()
end)

-- V7.0: optional local contributor. No HTTP, uploads, account identifiers,
-- server IDs, player names, chat, inventory or third-party credentials.
-- Inspect public cosmetic metadata only; voluntary manual submission.
function contribution.scan()
    local ANIMATION_FILE = "AOTR_Contribution_Animations.json"
    local ANCHOR_FILE = "AOTR_Contribution_Anchors.json"
    local SAMPLE_DELAY = 2
    local MAX_ROWS = 3000
    local MAX_BYTES = 4000000
    local read, write, exists = readfile, writefile, isfile
    local canSave = type(read) == "function" and type(write) == "function" and type(exists) == "function"
    if not canSave then return false, "Local file APIs unavailable" end
    
    local function finite(n)
        return type(n) == "number" and n == n and math.abs(n) < math.huge
    end
    local function nonempty(s)
        return type(s) == "string" and #s > 0 and #s <= 1024
    end
    local function vec(v) return {v.X, v.Y, v.Z} end
    local function cfArray(cf) return {cf:GetComponents()} end
    local function numbers(t, n)
        if type(t) ~= "table" or #t ~= n then return false end
        for i = 1, n do if not finite(t[i]) then return false end end
        return true
    end
    local function frameClose(a,b)
        local delta = a:ToObjectSpace(b)
        local _,angle = delta:ToAxisAngle()
        return delta.Position.Magnitude <= .06 and math.abs(angle) <= math.rad(3)
    end
    local function sameSize(a,b)
        for i=1,3 do if math.abs(a[i]-b[i]) > .04 then return false end end
        return true
    end
    local function normalizeAnimation(r)
        if type(r) ~= "table" or not nonempty(r.accessory) or not nonempty(r.id) then return nil end
        local id = r.id:match("^rbxassetid://(%d+)$") or r.id:match("^(%d+)$")
        if not id then return nil end
        if #id>24 or #r.accessory>200 then return nil end
        return {accessory=r.accessory,id="rbxassetid://"..id,
            speed=finite(r.speed) and r.speed or 1,
            length=finite(r.length) and math.max(0,r.length) or 0,
            looped=r.looped==true,priority=({Core=true,Idle=true,Movement=true,Action=true,Action2=true,Action3=true,Action4=true})[r.priority] and r.priority or "Unknown"}
    end
    local function validAnchor(r)
        if type(r) ~= "table" then return false end
        for _,k in ipairs({"accessory","category","rig","body","root","jointClass","jointName"}) do
            if not nonempty(r[k]) then return false end
        end
        if not numbers(r.cf,12) or not numbers(r.size,3) or not numbers(r.rootSize,3) then return false end
        for i=1,3 do if r.size[i]<=0 or r.rootSize[i]<=0 then return false end end
        if r.c0 ~= nil and not numbers(r.c0,12) then return false end
        if r.c1 ~= nil and not numbers(r.c1,12) then return false end
        if r.bindCF ~= nil and not numbers(r.bindCF,12) then return false end
        return true
    end
    local function newStore(file, kind)
        return {file=file,kind=kind,rows={},changed={},added=0,updated=0,safe=canSave}
    end
    local animations = newStore(ANIMATION_FILE,"animation")
    local anchors = newStore(ANCHOR_FILE,"anchor")
    local function animationKey(r) return r.accessory:lower().."|"..r.id end
    local function anchorKey(r)
        return table.concat({r.category,r.accessory,r.rig,r.body,r.root,r.jointClass,r.jointName},"|")
    end
    local function mergeAnimation(s,r,report)
        r = normalizeAnimation(r)
        if not r then return end
        for i,old in ipairs(s.rows) do
            if animationKey(old)==animationKey(r) then
                -- Do not replace a fully loaded observation with a zero-length sample.
                if old.length==0 and r.length>0 then
                    s.rows[i]=r
                    if report then s.updated=s.updated+1; s.changed[#s.changed+1]=r end
                end
                return
            end
        end
        if #s.rows>=MAX_ROWS then return end
        s.rows[#s.rows+1]=r
        if report then s.added=s.added+1; s.changed[#s.changed+1]=r end
    end
    local function mergeAnchor(s,r,report)
        if not validAnchor(r) then return end
        for _,old in ipairs(s.rows) do
            if anchorKey(old)==anchorKey(r) and sameSize(old.size,r.size) and sameSize(old.rootSize,r.rootSize)
                and frameClose(CFrame.new(table.unpack(old.cf)),CFrame.new(table.unpack(r.cf))) then return end
        end
        -- Preserve different body sizes and materially distinct mount variants.
        if #s.rows>=MAX_ROWS then return end
        s.rows[#s.rows+1]=r
        if report then s.added=s.added+1; s.changed[#s.changed+1]=r end
    end
    local function merge(s,r,report)
        if s.kind=="animation" then mergeAnimation(s,r,report) else mergeAnchor(s,r,report) end
    end
    local function readExisting(s)
        if not exists(s.file) then return nil end
        local raw=read(s.file)
        if type(raw)~="string" or #raw>MAX_BYTES or not raw:match("^%s*%[") then error("Expected a bounded JSON array") end
        local rows=HttpService:JSONDecode(raw)
        if type(rows)~="table" or #rows>MAX_ROWS then error("Invalid JSON database") end
        for k,r in pairs(rows) do
            if type(k)~="number" or k<1 or k%1~=0 or k>#rows then error("Invalid array index") end
            if s.kind=="animation" then
                if not normalizeAnimation(r) then error("Invalid animation record") end
            elseif not validAnchor(r) then error("Invalid anchor record") end
        end
        for _,r in ipairs(rows) do merge(s,r,false) end
        return raw
    end
    local function load(s)
        if s.safe then
            local ok,err=pcall(readExisting,s)
            if not ok then
                s.safe=false
                warn("[Contribute] Existing report will not be overwritten:",s.file)
            end
        end
        print("[Loaded]",s.file,#s.rows)
    end
    local function save(s)
        if #s.changed==0 then
            return s.safe
        end
        if s.safe then
            local ok,err=pcall(function()
                -- Re-read immediately before saving to preserve earlier discoveries.
                local original=readExisting(s)
                table.sort(s.rows,function(a,b)
                    local x=s.kind=="animation" and animationKey(a) or anchorKey(a)
                    local y=s.kind=="animation" and animationKey(b) or anchorKey(b)
                    return x<y
                end)
                local payload=HttpService:JSONEncode(s.rows)
                if #payload>MAX_BYTES then error("Report size limit") end
                if closed or not settings.contributionScanner then error("Collection disabled") end
                -- Back up the prior contents before replacing a valid file.
                if original then
                    write(s.file..".bak",original)
                    if read(s.file..".bak")~=original then error("Backup verification failed") end
                end
                write(s.file,payload)
                if read(s.file)~=payload then error("Write verification failed") end
            end)
            if ok then
                print("[Contribute] Saved",s.file,#s.rows,"entries")
                return true
            end
            warn("[Contribute] Save failed",s.file)
        end
        return false
    end
    
    local bodyNames={Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
        LeftHand=true,RightHand=true,LeftFoot=true,RightFoot=true,
        LeftUpperArm=true,LeftLowerArm=true,RightUpperArm=true,RightLowerArm=true,
        LeftUpperLeg=true,LeftLowerLeg=true,RightUpperLeg=true,RightLowerLeg=true,
        ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true,
        HumanoidRootPart=true}
    local function isModel(o)
        return o:IsA("Model") or o:IsA("Folder") or o:IsA("Accessory") or o:IsA("BasePart")
    end
    local function previewName(name)
        local lower=name:lower()
        return lower:find("preview",1,true) or lower:find("cosmeticlab",1,true)
            or lower:find("cosmeticchanger",1,true) or lower:find("localblade",1,true)
    end
    local function inside(o,m) return o and (o==m or o:IsDescendantOf(m)) end
    local function pathWithin(o,root)
        local segments={}
        while o and o~=root do
            table.insert(segments,1,o.ClassName..":"..o.Name)
            o=o.Parent
        end
        if o~=root then return nil end
        return table.concat(segments,"/")
    end
    local function rootKey(part,model)
        return part.ClassName..":"..part.Name.."|"..(pathWithin(part,model) or "")
    end
    local function rootPart(model)
        if model:IsA("BasePart") then return model end
        for _,name in ipairs({"RootPart","Root","Handle"}) do
            local p=model:FindFirstChild(name,true)
            if p and p:IsA("BasePart") then return p end
        end
        if model:IsA("Model") and model.PrimaryPart then return model.PrimaryPart end
        return nil
    end
    local catalog={}
    local canonicalParts={}
    local function safeName(name)
        return type(name)=="string" and #name>0 and #name<=200 and not name:match("^%d+$") and not name:lower():find("custom",1,true) and not previewName(name)
    end
    local assets=RS:FindFirstChild("Assets")
    local function catalogFolder(parent,name,category)
        local folder=parent and parent:FindFirstChild(name)
        if not folder then return end
        for _,o in ipairs(folder:GetChildren()) do
            if isModel(o) and safeName(o.Name) then
                local entry=catalog[o.Name] or {}
                entry[category]=true
                catalog[o.Name]=entry
                local keys=canonicalParts[o.Name] or {}
                if o:IsA("BasePart") then keys[rootKey(o,o)]=true end
                for _,p in ipairs(o:GetDescendants()) do
                    if p:IsA("BasePart") then keys[rootKey(p,o)]=true end
                end
                canonicalParts[o.Name]=keys
            end
        end
    end
    for _,parent in ipairs({assets,assets and assets:FindFirstChild("Customisation")}) do
        catalogFolder(parent,"Accessories","Accessories")
        catalogFolder(parent,"Accessory","Accessories")
        catalogFolder(parent,"Cloak","Cloaks")
        catalogFolder(parent,"Outfits","Outfits")
        catalogFolder(parent,"Shirt","Shirts")
        catalogFolder(parent,"Pants","Pants")
    end
    local function categoryFor(o)
        local known=catalog[o.Name]
        if known then
            local count,last=0,nil
            for cat in pairs(known) do count=count+1; last=cat end
            if count==1 then return last end
            return "Ambiguous"
        end
        return "Unclassified"
    end
    local function cosmeticAncestor(o,ch,allowUnknown)
        local known,fallback=nil,nil
        while o and o~=ch do
            if previewName(o.Name) then return nil end
            if isModel(o) and not bodyNames[o.Name] and not o.Name:match("^Rig_") then
                if not known and catalog[o.Name] then known=o end
                if not fallback and (o:IsA("Accessory") or (allowUnknown and o:IsA("Model"))) then fallback=o end
            end
            o=o.Parent
        end
        if o~=ch then return nil end
        -- No unnamed, user-customized, or unknown models in contribution reports.
        return known
    end
    local function scanAnimations(ch,desc)
        for _,obj in ipairs(desc) do
            if obj:IsA("Animator") and obj.Parent and obj.Parent:IsA("AnimationController") then
                local model=cosmeticAncestor(obj.Parent.Parent,ch,true)
                if model then
                    local ok,tracks=pcall(function() return obj:GetPlayingAnimationTracks() end)
                    if ok then
                        for _,track in ipairs(tracks) do
                            local success,row=pcall(function()
                                if not track.Animation or not track.IsPlaying then return nil end
                                return {accessory=model.Name,id=track.Animation.AnimationId,
                                    speed=track.Speed,length=track.Length,looped=track.Looped,priority=track.Priority.Name}
                            end)
                            if success and row then merge(animations,row,true) end
                        end
                    end
                end
            end
        end
    end
    local function isBody(p,ch)
        return p and p:IsA("BasePart") and p.Parent==ch and bodyNames[p.Name]==true
    end
    local function jointEnds(j)
        if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
            return j.Part0,j.Part1
        end
        if j:IsA("RigidConstraint") then
            local a,b=j.Attachment0,j.Attachment1
            if a and b then return a.Parent,b.Parent end
        end
    end
    local function anchorObservation(j,ch)
        local a,b=jointEnds(j)
        if not a or not b or not a:IsA("BasePart") or not b:IsA("BasePart") then return end
        local abody,bbody=isBody(a,ch),isBody(b,ch)
        if abody==bbody or not inside(a,ch) or not inside(b,ch) then return end
        local activeOk,active=pcall(function() return j.Active end)
        local enabledOk,enabled=pcall(function() return j.Enabled end)
        if (activeOk and active==false) or (enabledOk and enabled==false) then return end
        local body,inner=abody and a or b,abody and b or a
        local model=cosmeticAncestor(inner,ch,false)
        if not model then
            -- An equipped animated model can be absent from the template catalog.
            local fallback=cosmeticAncestor(inner,ch,true)
            if fallback and fallback:FindFirstChildWhichIsA("AnimationController",true) then model=fallback end
        end
        if not model or inside(body,model) then return end
        local key=rootKey(inner,model)
        if not (canonicalParts[model.Name] and canonicalParts[model.Name][key]) then return end
        local relative=body.CFrame:ToObjectSpace(inner.CFrame)
        if relative.Position.Magnitude>50 then return end
        local row={accessory=model.Name,category=categoryFor(model),
            rig=ch:FindFirstChild("UpperTorso") and "R15" or "R6",
            body=body.Name,root=rootKey(inner,model),attachedPart=inner.Name,
            cf=cfArray(relative),size=vec(body.Size),rootSize=vec(inner.Size),
            jointClass=j.ClassName,jointName=j.ClassName,bodyIsPart0=abody,
            evidence="Active joint; stable body-relative transform"}
        if j:IsA("JointInstance") then
            row.c0=cfArray(j.C0); row.c1=cfArray(j.C1)
            row.bindCF=cfArray(abody and j.C0*j.C1:Inverse() or j.C1*j.C0:Inverse())
        elseif j:IsA("RigidConstraint") then
            local p,q=j.Attachment0.CFrame,j.Attachment1.CFrame
            row.c0=cfArray(p); row.c1=cfArray(q)
            row.bindCF=cfArray(abody and p*q:Inverse() or q*p:Inverse())
        end
        local root=rootPart(model)
        if root and (not inside(root,model) or not canonicalParts[model.Name][rootKey(root,model)]) then root=nil end
        if root then
            row.modelRoot=rootKey(root,model)
            row.modelRootSize=vec(root.Size)
        end
        if row.bindCF then
            local bind=CFrame.new(table.unpack(row.bindCF))
            -- Use stable joint rest transforms instead of animated world positions.
            if j:IsA("Motor6D") or frameClose(relative,bind) then
                relative=bind
                row.cf=cfArray(bind)
                row.evidence="Observed joint rest transform"
            else
                -- A stale or inconsistent rigid joint is not trustworthy.
                return
            end
        end
        if not validAnchor(row) then return end
        return {row=row,cf=relative,body=body,inner=inner,model=model,
            modelRoot=root,rootCF=root and body.CFrame:ToObjectSpace(root.CFrame) or nil}
    end
    local skipped=0
    local function sample(previous)
        local current={}
        for _,plr in ipairs(Players:GetPlayers()) do
            if closed or not settings.contributionScanner then break end
            local ch=plr.Character
            if ch and ch.Parent then
                local ok=pcall(function()
                    local desc=ch:GetDescendants()
                    scanAnimations(ch,desc)
                    for _,obj in ipairs(desc) do
                        if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") or obj:IsA("RigidConstraint") then
                            local good,obs=pcall(anchorObservation,obj,ch)
                            if good and obs then
                                current[obj]=obs
                                if previous then
                                    local old=previous[obj]
                                    if old and old.model==obs.model and old.body==obs.body and old.inner==obs.inner
                                        and sameSize(old.row.size,obs.row.size) and sameSize(old.row.rootSize,obs.row.rootSize)
                                        and frameClose(old.cf,obs.cf) then
                                        if old.modelRoot==obs.modelRoot and old.rootCF and obs.rootCF and frameClose(old.rootCF,obs.rootCF) then
                                            obs.row.modelRootCF=cfArray(obs.rootCF)
                                        end
                                        merge(anchors,obs.row,true)
                                    else
                                        skipped=skipped+1
                                    end
                                end
                            end
                        end
                    end
                end)
                if not ok then skipped=skipped+1 end
            end
        end
        return current
    end
    
    
    -- Save to the two dedicated report files, never to personal settings or legacy databases.
    load(animations); load(anchors)
    if not animations.safe or not anchors.safe then return false,"Invalid report file; preserved" end
    if closed or not settings.contributionScanner then return false,"Collection paused" end
    local first=sample(nil)
    task.wait(SAMPLE_DELAY)
    if closed or not settings.contributionScanner then return false,"Collection paused" end
    sample(first)
    if closed or not settings.contributionScanner then return false,"Collection paused" end
    local aOK=save(animations)
    local bOK=save(anchors)
    return aOK and bOK, string.format("%d animations / %d mount records%s",#animations.rows,#anchors.rows,(aOK and bOK) and " saved" or " - save failed")
    
end
function contribution.start()
    if closed or not settings.contributionScanner or contribution.running then return end
    contribution.running=true
    task.spawn(function()
        while not closed and settings.contributionScanner do
            contribution.status="Scanning visible cosmetic metadata..."
            local success,saved,message=pcall(contribution.scan)
            contribution.status=success and message or "Scan failed (no details collected)"
            if closed or not settings.contributionScanner then break end
            print("[Contribute]",contribution.status)
            -- One scan at a time, with an interruptible interval.
            for _=1,30 do
                if closed or not settings.contributionScanner then break end
                task.wait(1)
            end
        end
        contribution.running=false
        if not settings.contributionScanner then contribution.status="Local collection disabled" end
    end)
end

if player.Character and settings.autoCapture then pcall(accessoryRig.capture,player.Character) end
loadSelection(initialSelection,accessoryAnchor)
performance.apply()
refresh()
setVisible(not settings.hideOnStart)
if settings.contributionScanner then contribution.start() else print("[Contribute] Optional local reports: Settings > Contribute. Nothing is uploaded.") end
