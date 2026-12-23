-- ZeroXVN Hub | AOT:R V7.10 | cosmetics and optional titan-grab input.
-- V7.10 hotfix: rebuild weapon aura on visibility recovery, missing emitters and topology changes; refresh native trail binding.
-- V7.10: English interface and Misc titan-grab key automation with a saved 1-20 keys/s slider.
-- V7.10: four primary sections, responsive grouped categories and compact settings cards.
-- V7.10: editable persistent loadout names, legacy migration and separate rename/save actions.
-- V7.10: Toji shirt/attire light arm pieces follow avatar skin tones independently of garment colors.
-- V7.10: smooth native mouse-wheel scrolling with synchronized navigation and touch/scrollbar handoff.
-- V7.10: responsive compact catalog, reversible per-item solid colors and bounded thumbnail cache.
-- Kazeshini: In progress; native per-piece blade mounting is unchanged.
-- Value snapshot: https://aotrevolution.com/values (visible indexed entries, checked 2026-12-22).
-- No live scraping. Partial Hub snapshot + optional labeled community estimates; unknown/O/C stay unpriced.
-- No remotes, inventory changes, combat changes or external loaders.
-- V7.10: full-weapon local attack trails; fit all displayed blade pieces and visible handle per hand.
-- Native hand Trail drives attack VFX when available; optional animation/input fallback is approximate.
-- No attack inputs sent, remote calls or damage changes. Native cosmetic transparency is temporarily suppressed locally.
-- V7.10: 45 embedded animation IDs, named mount observations; Ulquiorra uses Bambietta mount.
-- Bambietta uses automatic mounting. Legacy Angel/Susanoo position presets are ignored.
-- V7.10: multi-wing equip, independent accessory editors, higher-contrast menu and stable root-local body auras.
-- Body aura volume is calibrated once per root, not recentered on animated poses.
-- V7.10: optional FPS & Weather tab with reversible local rendering preferences, cosmetic particle budget and FPS meter.
-- No native gameplay particles, fog, hitboxes, physics, network state, FPS unlocker or engine flags changed.
-- V7.10: responsive grouped top navigation, global cosmetic search, resizable window and embedded user-supplied launcher icon.
-- Toji pants foot preservation and earlier visual settings are retained.
-- Existing blade/aura controls, body aura, stock VFX suppression and contributor settings are retained.
-- Contributor scanning is OFF until explicitly enabled; nothing is uploaded.
-- Only authorized/available local models and normal animation loading; no server state edits.
-- Reuses the V6.0 configuration schema and path intentionally.
-- Preserves learned anchors and migrates legacy selection keys.
-- Compact distribution; V7.10 removes the startup Assets requirement and supports late-loading compatible AOT:R places.
-- No PlaceId whitelist. Missing local models stay unavailable; no teleport, injection, asset permission bypass or remote requests are added.
-- V7.10: saved per-garment local RGB/hex tint, original-color reset, 3D color preview and optional Customization-menu companion.
-- Native menu detection is best-effort; no native inventory entries, preview avatar or purchase/color remotes are modified.
-- V7.10: restore native per-piece blade movement and visibility; hide only successful replacements.
-- Per-item accessory/cloak/gear tint keeps texture maps and materials; exact original-color reset.
-- Black/white UI; movable launcher and FPS widgets with saved positions.
-- Favorites, equipped filters, cached/debounced catalog, complete visual loadouts and verified saves.
-- Regression tests use mocks; actual rendering and asset permissions still depend on the live client.
local Players = game:GetService("Players") local RS = game:GetService("ReplicatedStorage") local RunService = game:GetService("RunService") local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService") local player=Players.LocalPlayer
local clientDeadline=os.clock()+30
while not player and os.clock()<clientDeadline do task.wait(.1); player=Players.LocalPlayer end
if not player then warn("[ZeroXVN Hub] Start in a Roblox client with a local player."); return end
local pg=player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui",30)
if not pg then warn("[ZeroXVN Hub] PlayerGui not ready; try again after joining."); return end
local session={closed=false,widgetPositions={},configBlocked=false,config={maxBytes=2097152,revision=0,dirty=false,expected=nil,writing=false}}
-- Keep one owner per client. A delayed shutdown may only release its own session.
do
 local scope=shared
 if type(getgenv)=="function" then local ok,result=pcall(getgenv); if ok and type(result)=="table" then scope=result end end
 if type(scope)=="table" then
  local previous=scope.__ZeroXVNCosmeticHub
  if type(previous)=="table" and type(previous.stop)=="function" then pcall(previous.stop) end
  scope.__ZeroXVNCosmeticHub=session; session.scope=scope
 end
 local old=pg:FindFirstChild("LocalBladePreview_AOTR") if old then old:Destroy() end
 local oldOverlay=workspace:FindFirstChild("LocalBladePreview") if oldOverlay then oldOverlay:Destroy() end
end
local locationState={lastRoot=RS:FindFirstChild("Assets"),rigCharacter=nil,rig=nil,nextRigCheck=0} local categories = {"Blades", "Auras", "Outfits", "Shirts", "Pants", "Accessories", "ODM", "Canisters", "Cloaks"}
local clothingCats={Outfits=true,Shirts=true,Pants=true}
local folders = {Blades="Blades", Auras="Auras", Outfits="Outfits", Shirts="Shirt", Pants="Pants", Accessories="Accessories", ODM="3DMGs", Canisters="Cannisters", Cloaks="Cloak"}
local alternatePaths={ Outfits={{"Customisation","Outfits"}}, Shirts={{"Customisation","Shirt"}}, Pants={{"Customisation","Pants"}},
Accessories={{"Accessory"},{"Customisation","Accessory"},{"Customisation","Accessories"}}, ODM={{"Customisation","3DMGs"}}, Canisters={{"Customisation","Cannisters"}},
Cloaks={{"Customisation","Cloak"}}, }
local function atPath(path) local node=RS:FindFirstChild("Assets")
for _,name in ipairs(path) do node=node and node:FindFirstChild(name); if not node then return nil end end return node end
local function isTemplate(obj,cat) if cat=="Auras" and obj:IsA("Trail") then return true end if cat=="Blades" or cat=="Auras" then
return obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") or obj:IsA("ParticleEmitter") or obj:IsA("Attachment") end
return obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart") or obj:IsA("Accessory") or obj:IsA("ParticleEmitter") or obj:IsA("Attachment") end
local catalogState={cache={},nameCache={},favorites={},favoriteRevision={},revision=0,ttl=2}
function catalogState.invalidate()
 table.clear(catalogState.cache)
 table.clear(catalogState.nameCache)
end
function catalogState.favorite(cat,name)
 local row=catalogState.favorites[cat]
 return row and row[name]==true or false
end
function catalogState.toggleFavorite(cat,name)
 local row=catalogState.favorites[cat] or {}
 row[name]=not row[name] or nil
 catalogState.favorites[cat]=next(row) and row or nil
 catalogState.favoriteRevision[cat]=(catalogState.favoriteRevision[cat] or 0)+1
end
function catalogState.inProgress(cat,name)
 if cat~="Blades" or type(name)~="string" then return false end
 local key=name:lower():gsub("kazenishi","kazeshini"):gsub("kazanishi","kazeshini")
 return key:find("kazeshini",1,true)~=nil
end
function catalogState.matches(cat,name,query)
 local haystack=(cat.." "..name):lower():gsub("kazenishi","kazeshini"):gsub("kazanishi","kazeshini"):gsub("’",""):gsub("'","")
 for word in query:sub(1,200):lower():gsub("kazenishi","kazeshini"):gsub("kazanishi","kazeshini"):gsub("’",""):gsub("'",""):gmatch("%S+") do
  if not haystack:find(word,1,true) then return false end
 end
 return true
end
local function catalog(cat)
 local root=RS:FindFirstChild("Assets")
 local cached=catalogState.cache[cat]
 if cached and cached.root==root and os.clock()<cached.expires then return cached.entries,cached.roots end
 local entries,roots,seenRoots={},{},{}
 local function add(path,prefix,partial)
  local paths={path}
  if path[1]=="Customisation" then local alternate=table.clone(path); alternate[1]="Customization"; paths[#paths+1]=alternate end
  for _,candidate in ipairs(paths) do
   local folder=atPath(candidate)
   if folder and not seenRoots[folder] then
    seenRoots[folder]=true; roots[#roots+1]=folder
    for _,obj in ipairs(folder:GetChildren()) do
     if isTemplate(obj,cat) then
      local name=(prefix or "")..obj.Name
      if not entries[name] then entries[name]={object=obj,partial=partial==true,slot=partial and candidate[#candidate] or nil} end
     end
    end
   end
  end
 end
 add({folders[cat]})
for _,path in ipairs(alternatePaths[cat] or {}) do local last=path[#path] add(path,nil,last=="Shirt" or last=="Pants") end if cat=="Shirts" or cat=="Pants" then add({"Outfits"},"Attire / ",true)
add({"Customisation","Outfits"},"Attire / ",true) end
 -- Keep unchanged snapshots stable so consumers can reuse compatibility and sorting.
 local unchanged=cached and cached.root==root and #cached.roots==#roots
 if unchanged then
  for i,folder in ipairs(roots) do if folder~=cached.roots[i] then unchanged=false; break end end
 end
 if unchanged then
  for name,entry in pairs(entries) do
   local previous=cached.entries[name]
   if not previous or previous.object~=entry.object or previous.partial~=entry.partial or previous.slot~=entry.slot then unchanged=false; break end
  end
 end
 if unchanged then
  for name in pairs(cached.entries) do if not entries[name] then unchanged=false; break end end
 end
 if unchanged then
  cached.expires=os.clock()+catalogState.ttl
  return cached.entries,cached.roots
 end
 catalogState.revision+=1
 catalogState.cache[cat]={root=root,entries=entries,roots=roots,revision=catalogState.revision,expires=os.clock()+catalogState.ttl}
 return entries,roots
end
local function sourceFor(cat,name)
 local entries=catalog(cat) local entry=entries[name]
 if entry and entry.object.Parent and entry.object:IsDescendantOf(RS) then return entry end
end local overlay = Instance.new("Folder") overlay.Name = "LocalBladePreview" overlay.Parent = workspace
local states = {} for _,cat in ipairs(categories) do states[cat] = {records={}, hidden={}, selected=nil, message="Not selected"} end local accessoryAnchor = "Auto"
local anchors = {"Auto", "Head", "UpperTorso", "LowerTorso", "LeftHand", "RightHand"}
local settings={autoSave=true,autoHide=false,sortByValue=true,hideOnStart=false,animateWings=true,animateAccessories=true,replaceWings=true,liveWingRoot=true,autoCapture=true,previewBeforeEquip=false,extraValues=true,showValues=true,attackAuraEffects=true,attackAuraFallback=true,hideOriginalBladeAura=true,contributionScanner=false,clothingColorDock=true}
local performance={ options={shadows=false,postEffects=false,thumbnails=false,lightMenu=false,particles=1,hud=false,time="Original",sky="Original"}, times={"Original","Dawn","Day","Sunset","Night"},
hours={Dawn=6.5,Day=12,Sunset=18,Night=0}, skies={"Original","Clear","Cloudy","Overcast"}, clouds={Clear={Cover=.05,Density=.15},Cloudy={Cover=.65,Density=.45},Overcast={Cover=.94,Density=.65}},
lighting=game:GetService("Lighting"), overrides={},fps=0,frames=0,seconds=0,nextSync=0,nextMenuCheck=0,nextThumbnail=0,failures=0 }
function performance.menuDue(visible,now,changed)
 if not visible then performance.menuDirty=true; return false end
 if not changed and not performance.menuDirty and now<performance.nextMenuCheck then return false end
 performance.menuDirty=false
 performance.nextMenuCheck=now+(performance.options.lightMenu and 3 or 1)
 return true
end
function performance.load(v) if type(v)~="table" then return end local o=performance.options for _,k in ipairs({"shadows","postEffects","thumbnails","lightMenu","hud"}) do
if type(v[k])=="boolean" then o[k]=v[k] end end if table.find({1,.5,.25,0},v.particles) then o.particles=v.particles end if table.find(performance.times,v.time) then o.time=v.time end
if table.find(performance.skies,v.sky) then o.sky=v.sky end end
function performance.read(obj,prop) return pcall(function() return obj[prop] end) end
function performance.original(obj,prop,current) local row=performance.overrides[obj] local entry=row and row[prop] if entry and current==entry.applied then return entry.original end return current end
function performance.write(obj,prop,value) local ok,current=performance.read(obj,prop) if not ok then performance.failures+=1; return end local row=performance.overrides[obj] or {}
local entry=row[prop] local original=performance.original(obj,prop,current) if current~=value then local wrote=pcall(function() obj[prop]=value end)
if not wrote then performance.failures+=1; return end local readBack,actual=performance.read(obj,prop) if not readBack then performance.failures+=1; return end
row[prop]={original=original,applied=actual} elseif entry then row[prop]={original=original,applied=current} end if next(row)~=nil then performance.overrides[obj]=row end end
function performance.restore(obj,prop,entry) if not obj.Parent then return end local ok,current=performance.read(obj,prop) if ok and current==entry.applied then
local restored=pcall(function() obj[prop]=entry.original end) if not restored then performance.failures+=1 end end end
function performance.restoreAll() for obj,row in pairs(performance.overrides) do for prop,entry in pairs(row) do performance.restore(obj,prop,entry) end end table.clear(performance.overrides)
if performance.ownClouds then performance.ownClouds:Destroy(); performance.ownClouds=nil end end
function performance.sync() local o=performance.options local wanted={} performance.failures=0
local function want(obj,prop,value) if not obj or not obj.Parent then return end local row=wanted[obj] or {} row[prop]=value; wanted[obj]=row end
if o.shadows then want(performance.lighting,"GlobalShadows",false) end if o.postEffects then
local function decorativeEffects(parent) if not parent then return end for _,obj in ipairs(parent:GetChildren()) do if obj:IsA("BloomEffect") or obj:IsA("SunRaysEffect") then want(obj,"Enabled",false)
end end end decorativeEffects(performance.lighting) decorativeEffects(workspace.CurrentCamera) end if o.time~="Original" then want(performance.lighting,"ClockTime",performance.hours[o.time]) end
local cloudPreset=performance.clouds[o.sky] if cloudPreset then local terrain=workspace:FindFirstChildOfClass("Terrain") if terrain then local clouds=nil for _,obj in ipairs(terrain:GetChildren()) do
if obj:IsA("Clouds") and obj~=performance.ownClouds then clouds=obj; break end end if clouds then if performance.ownClouds then performance.ownClouds:Destroy(); performance.ownClouds=nil end else
if not performance.ownClouds or not performance.ownClouds.Parent then local ok,created=pcall(function() local obj=Instance.new("Clouds") obj.Name="Preview_LocalWeatherClouds" obj.Parent=terrain
return obj end) if ok then performance.ownClouds=created else performance.failures+=1 end end clouds=performance.ownClouds end if clouds then want(clouds,"Enabled",true)
want(clouds,"Cover",cloudPreset.Cover) want(clouds,"Density",cloudPreset.Density) end else performance.failures+=1 end elseif performance.ownClouds then
performance.ownClouds:Destroy(); performance.ownClouds=nil end if o.particles<1 then for _,obj in ipairs(overlay:GetDescendants()) do if obj:IsA("ParticleEmitter") then
local ok,current=performance.read(obj,"Rate") if ok then local base=performance.original(obj,"Rate",current) want(obj,"Rate",math.clamp(base*o.particles,0,1000)) end end end end
for obj,row in pairs(performance.overrides) do for prop,entry in pairs(row) do if not wanted[obj] or wanted[obj][prop]==nil then performance.restore(obj,prop,entry) row[prop]=nil end end
if next(row)==nil then performance.overrides[obj]=nil end end for obj,row in pairs(wanted) do for prop,value in pairs(row) do performance.write(obj,prop,value) end end end
function performance.apply() local ok=pcall(performance.sync) if not ok then performance.failures+=1 end performance.nextSync=os.clock()+1 end
function performance.tick(dt) if type(dt)=="number" and dt>0 and dt<math.huge then performance.frames+=1 performance.seconds+=dt if performance.seconds>=.5 then
performance.fps=math.round(performance.frames/performance.seconds) performance.frames=0; performance.seconds=0 if performance.hud then performance.hud.Text="FPS: "..tostring(performance.fps) end end
end if performance.hud then performance.hud.Visible=performance.options.hud end local o=performance.options
if os.clock()>=performance.nextSync and (o.shadows or o.postEffects or o.time~="Original" or o.sky~="Original" or o.particles<1 or next(performance.overrides)) then performance.apply() end end
function performance.preset(mode) local o=performance.options o.shadows=mode=="Maximum" o.postEffects=mode~="Original" o.thumbnails=mode~="Original" o.lightMenu=mode~="Original"
o.particles=mode=="Maximum" and .25 or (mode=="Balanced" and .5 or 1) performance.apply() end local contribution={running=false,status="Local collection disabled"} local profiles={}
local legacyConfigPath="AOTR_CosmeticLab_v5_"..tostring(player.UserId)..".json" local v54ConfigPath="AOTR_CosmeticLab_v5_4_"..tostring(player.UserId)..".json"
local v55ConfigPath="AOTR_CosmeticLab_v5_5_"..tostring(player.UserId)..".json" local v56ConfigPath="AOTR_CosmeticLab_v5_6_"..tostring(player.UserId)..".json"
local previousConfigPath="AOTR_CosmeticLab_v5_7_"..tostring(player.UserId)..".json" local v58ConfigPath="AOTR_CosmeticLab_v5_8_"..tostring(player.UserId)..".json"
local v59ConfigPath="AOTR_CosmeticLab_v5_9_"..tostring(player.UserId)..".json" local configPath="AOTR_CosmeticLab_v6_0_"..tostring(player.UserId)..".json"
local canPersist=type(readfile)=="function" and type(writefile)=="function" local storageStatus=canPersist and "Not saved" or "Session only: storage unavailable" local savedPosition=nil
local savedSize=nil local clothingScale=1.04 local wingAdjustments={} local anchorMemory={} local wingPresets={} local requiredWings={ ["Bambietta's Wings"]=true,["Ulquiorra's Wings"]=true }
local presetWings={} local presetOffsets={} local bladeFit={adjustments={},side="Both",expanded=false} bladeFit.bounds={ scale={.25,4,1,.1},x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1},
pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15} }
function bladeFit.sanitize(v) local out={} for key,b in pairs(bladeFit.bounds) do local n=type(v)=="table" and v[key] or nil if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end
out[key]=math.clamp(n,b[1],b[2]) end return out end
function bladeFit.get(name,side) local row=bladeFit.adjustments[name] return bladeFit.sanitize(row and row[side]) end
function bladeFit.change(name,key,sign) local row=bladeFit.adjustments[name] or {} local b=bladeFit.bounds[key] if not b then return end
for _,side in ipairs(bladeFit.side=="Both" and {"Left","Right"} or {bladeFit.side}) do local v=bladeFit.get(name,side) v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2]) row[side]=v
end bladeFit.adjustments[name]=row end
function bladeFit.reset(name) if bladeFit.side=="Both" then bladeFit.adjustments[name]=nil else local row=bladeFit.adjustments[name]
if row then row[bladeFit.side]=nil; if next(row)==nil then bladeFit.adjustments[name]=nil end end end end
local auraFit={adjustments={},side="Both",expanded=false,originals={},nextOriginalScan=0,bodyMountCache=setmetatable({},{__mode="k"})} auraFit.bounds={
scale={.25,4,1,.1},particle={.1,4,1,.1},rate={0,3,1,.1}, x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1}, pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15},
trailSpan={.25,3,1,.1},trailTime={.25,3,1,.1} }
function auraFit.isBody(name) local n=tostring(name or ""):lower():gsub("[^%a]","") return n:find("ultrainst",1,true)~=nil end
function auraFit.sanitize(v) local out={} for key,b in pairs(auraFit.bounds) do local n=type(v)=="table" and v[key] or nil if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end
out[key]=math.clamp(n,b[1],b[2]) end return out end
function auraFit.get(name,side) local row=auraFit.adjustments[name] return auraFit.sanitize(row and row[side]) end
function auraFit.change(name,key,sign) local row=auraFit.adjustments[name] or {} local b=auraFit.bounds[key] if not b then return end
local sides=auraFit.isBody(name) and {"Body"} or (auraFit.side=="Both" and {"Left","Right"} or {auraFit.side}) for _,side in ipairs(sides) do local v=auraFit.get(name,side)
v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2]) row[side]=v end auraFit.adjustments[name]=row end
function auraFit.reset(name) local row=auraFit.adjustments[name] if not row then return end if auraFit.isBody(name) then row.Body=nil elseif auraFit.side=="Both" then row.Left=nil; row.Right=nil
else row[auraFit.side]=nil end if next(row)==nil then auraFit.adjustments[name]=nil end end local cosmeticFit={adjustments={},expanded={},focus={},accessoryExpanded={},supported={
Outfits=true,Shirts=true,Pants=true,Accessories=true,ODM=true,Canisters=true,Cloaks=true }} cosmeticFit.bounds={ scale={.25,4,1,.1},x={-5,5,0,.1},y={-5,5,0,.1},z={-5,5,0,.1},
pitch={-180,180,0,15},yaw={-180,180,0,15},roll={-180,180,0,15} }
cosmeticFit.colors={}
cosmeticFit.colorModes={}
cosmeticFit.colorOriginals=setmetatable({},{__mode="k"})
cosmeticFit.skinCopies=setmetatable({},{__mode="k"})
cosmeticFit.skinSlots={LeftUpperArm="LeftArmColor3",LeftLowerArm="LeftArmColor3",LeftHand="LeftArmColor3",RightUpperArm="RightArmColor3",RightLowerArm="RightArmColor3",RightHand="RightArmColor3"}
cosmeticFit.colorSupported={Accessories=true,Cloaks=true,Outfits=true,Shirts=true,Pants=true,ODM=true,Canisters=true}
cosmeticFit.colorUI={nextCheck=0,manual=false,open=false,slots={"Accessories","Cloaks","Outfits","Shirts","Pants","ODM","Canisters"},cat="Accessories",name=nil}
function cosmeticFit.hex(value)
 if type(value)~="string" then return nil end
 local h=value:match("^%s*#?(%x%x%x%x%x%x)%s*$")
 return h and "#"..h:upper() or nil
end
function cosmeticFit.colorValue(hex)
 local h=cosmeticFit.hex(hex)
 if not h then return nil end
 return Color3.fromRGB(tonumber(h:sub(2,3),16),tonumber(h:sub(4,5),16),tonumber(h:sub(6,7),16))
end
function cosmeticFit.colorHex(color)
 return string.format("#%02X%02X%02X",math.round(color.R*255),math.round(color.G*255),math.round(color.B*255))
end
function cosmeticFit.loadColors(data)
 if type(data)~="table" then return end
 for _,cat in ipairs(cosmeticFit.colorUI.slots) do
  local row=data[cat]
  if type(row)=="table" then
   local clean={} local count=0
   for name,value in pairs(row) do
    local h=cosmeticFit.hex(value)
    if type(name)=="string" and #name<=200 and h and count<2000 then clean[name]=h; count+=1 end
   end
   cosmeticFit.colors[cat]=clean
  end
 end
end
function cosmeticFit.getColor(cat,name)
 local row=cosmeticFit.colors[cat]
 return row and row[name] or nil
end
function cosmeticFit.cleanColorMode(value)
 return (value=="Texture" or value=="Solid") and value or nil
end
function cosmeticFit.loadColorModes(data)
 if type(data)~="table" then return end
 for _,cat in ipairs(cosmeticFit.colorUI.slots) do
  if type(data[cat])=="table" then
   local row={} local count=0
   for name,value in pairs(data[cat]) do
    local mode=cosmeticFit.cleanColorMode(value)
    if type(name)=="string" and #name>0 and #name<=200 and mode and count<2000 then row[name]=mode; count+=1 end
   end
   cosmeticFit.colorModes[cat]=row
  end
 end
end
function cosmeticFit.getColorMode(cat,name)
 local row=cosmeticFit.colorModes[cat]
 return row and row[name]=="Solid" and "Solid" or "Texture"
end
function cosmeticFit.captureTexture(obj,key,entry)
 local idOK,id=pcall(function() return obj[key] end)
 if idOK then entry.texture=id end
 local contentOK,content=pcall(function() return obj.TextureContent end)
 if contentOK then entry.textureContent=content end
 entry.textured=idOK and type(id)=="string" and id~="" or false
 if contentOK and content~=nil then pcall(function() entry.textured=entry.textured or content.SourceType~=Enum.ContentSourceType.None end) end
end
function cosmeticFit.applyTexture(obj,key,entry,solid)
 if entry.texture==nil and entry.textureContent==nil then return end
 if solid then
  local ok=pcall(function() obj[key]="" end)
  if not ok then pcall(function() obj.TextureContent=Content.none end) end
 elseif entry.textureContent~=nil then
  local ok=pcall(function() obj.TextureContent=entry.textureContent end)
  if not ok and entry.texture~=nil then pcall(function() obj[key]=entry.texture end) end
 elseif entry.texture~=nil then pcall(function() obj[key]=entry.texture end) end
end
function cosmeticFit.tojiTop(cat,source)
 if (cat~="Shirts" and cat~="Outfits") or not source then return false end
 local name=source.Name:lower()
 if name:find("pants",1,true) then return false end
 local key=name:gsub("[^%a]","")
 return name:find("%f[%a]toji%f[%A]")~=nil or key=="tojishirt" or key=="tojisshirt" or key=="tojisattire"
end
function cosmeticFit.skinNeutral(c)
 local low=math.min(c.R,c.G,c.B) local high=math.max(c.R,c.G,c.B)
 return low>=.6 and high-low<=.08
end
function cosmeticFit.skinBody(cat,source,p)
 if not cosmeticFit.tojiTop(cat,source) or not p:IsA("BasePart") or p.Transparency>=.99 then return nil end
 -- Toji's exposed arm pieces are neutral/light in the template. The black
 -- sleeve pieces and every torso, leg and foot remain ordinary clothing.
 if not cosmeticFit.skinNeutral(p.Color) then return nil end
 for _,child in ipairs(p:GetChildren()) do
  if child:IsA("SurfaceAppearance") then
   local ok,c=pcall(function() return child.Color end)
   if ok and typeof(c)=="Color3" and not cosmeticFit.skinNeutral(c) then return nil end
  elseif child:IsA("SpecialMesh") and child.MeshType==Enum.MeshType.FileMesh then
   local texture={}; cosmeticFit.captureTexture(child,"TextureId",texture)
   local v=child.VertexColor
   if texture.textured and not cosmeticFit.skinNeutral(Color3.new(v.X,v.Y,v.Z)) then return nil end
  end
 end
 local node=p
 while node and node~=source do
  if cosmeticFit.skinSlots[node.Name] then return node.Name end
  node=node.Parent
 end
end
function cosmeticFit.skinColor(body)
 local ch=player.Character
 if not ch or not cosmeticFit.skinSlots[body] then return nil end
 local limb=ch:FindFirstChild(body)
 if limb and limb:IsA("BasePart") then return limb.Color end
 local colors=ch:FindFirstChildOfClass("BodyColors")
 if colors then return colors[cosmeticFit.skinSlots[body]] end
end
function cosmeticFit.paintSkin(p)
 local binding=cosmeticFit.skinCopies[p]
 if not binding then return false end
 local color=cosmeticFit.skinColor(binding.body)
 if not color then return true end
 if binding.color~=color then
  -- Always use textured tint for skin, even when the garment uses Solid.
  -- Original texture maps, overlays, materials and black details are retained.
  cosmeticFit.tintPart(p,cosmeticFit.colorHex(color),"Texture",true)
  local original=cosmeticFit.colorOriginals[p]
  for _,surface in ipairs(original.surfaces) do
   if surface.color and surface.object.Parent==p then pcall(function() surface.object.Color=color end) end
  end
  local texturedMesh=false
  for _,mesh in ipairs(original.meshes) do
   if mesh.file and mesh.textured and mesh.object.Parent==p then
    mesh.object.VertexColor=Vector3.new(color.R,color.G,color.B); texturedMesh=true
   end
  end
  p.Color=texturedMesh and Color3.new(1,1,1) or color
  binding.color=color
 end
 return true
end
function cosmeticFit.bindSkin(cat,source,original,copy)
 local body=cosmeticFit.skinBody(cat,source,original)
 if not body then return false end
 cosmeticFit.skinCopies[copy]={body=body}
 cosmeticFit.paintSkin(copy)
 return true
end
function cosmeticFit.syncSkin()
 for p in pairs(cosmeticFit.skinCopies) do
  if p.Parent then cosmeticFit.paintSkin(p) else cosmeticFit.skinCopies[p]=nil end
 end
end
function cosmeticFit.tintPart(p,hex,mode,skinPass)
 if not p:IsA("BasePart") then return end
 if not skinPass and cosmeticFit.paintSkin(p) then return end
 local color=cosmeticFit.colorValue(hex)
 local original=cosmeticFit.colorOriginals[p]
 if not original then
  if not color then return end
  original={part=p.Color,material=p.Material,reflectance=p.Reflectance,decals={},surfaces={},meshes={}}
  local variantOK,variant=pcall(function() return p.MaterialVariant end)
  if variantOK then original.materialVariant=variant end
  if p:IsA("MeshPart") then cosmeticFit.captureTexture(p,"TextureID",original) end
  for _,child in ipairs(p:GetChildren()) do
   if child:IsA("SurfaceAppearance") then
    local entry={object=child,detached=false}
    local ok,value=pcall(function() return child.Color end)
    if ok and typeof(value)=="Color3" then entry.color=value end
    original.surfaces[#original.surfaces+1]=entry
   elseif child:IsA("SpecialMesh") then
    local entry={object=child,vertex=child.VertexColor,file=child.MeshType==Enum.MeshType.FileMesh}
    cosmeticFit.captureTexture(child,"TextureId",entry); original.meshes[#original.meshes+1]=entry
   elseif child:IsA("Decal") or child:IsA("Texture") then
    original.decals[#original.decals+1]={object=child,color=child.Color3,transparency=child.Transparency}
   end
  end
  -- Snapshots belong only to hub-created copies. Detached PBR objects must be
  -- released when an equipped copy or either kind of preview is destroyed.
  if #original.surfaces>0 then
   original.cleanup=p.Destroying:Connect(function()
    for _,entry in ipairs(original.surfaces) do
     if entry.detached then pcall(function() entry.object:Destroy() end); entry.detached=false end
    end
    if original.cleanup then original.cleanup:Disconnect(); original.cleanup=nil end
    table.clear(original.surfaces)
   end)
  end
  cosmeticFit.colorOriginals[p]=original
 end
 -- Every mode is derived from the same untouched snapshot. Part transparency,
 -- mesh geometry and source assets are never changed by the color editor.
 local solid=color~=nil and mode=="Solid"
 p.Color=solid and color or original.part
 p.Material=solid and Enum.Material.SmoothPlastic or original.material
 if original.reflectance~=nil then p.Reflectance=solid and 0 or original.reflectance end
 if original.materialVariant~=nil then pcall(function() p.MaterialVariant=solid and "" or original.materialVariant end) end
 cosmeticFit.applyTexture(p,"TextureID",original,solid)
 local function multiply(base)
  return Color3.new(base.R*color.R,base.G*color.G,base.B*color.B)
 end
 local surfaceTint=false local meshTint=false
 for _,entry in ipairs(original.surfaces) do
  local surface=entry.object
  if solid then
   if not entry.detached and surface.Parent==p then surface.Parent=nil; entry.detached=true end
  elseif entry.detached then
   local ok=pcall(function() surface.Parent=p end)
   if ok then entry.detached=false end
  end
  if entry.color then
   pcall(function() surface.Color=color and not solid and multiply(entry.color) or entry.color end)
   if surface.Parent==p then surfaceTint=true end
  end
 end
 for _,entry in ipairs(original.meshes) do
  local mesh=entry.object
  if mesh.Parent==p then
   cosmeticFit.applyTexture(mesh,"TextureId",entry,solid)
   local v=entry.vertex
   if solid then mesh.VertexColor=Vector3.new(1,1,1)
   elseif color and not surfaceTint and entry.file and entry.textured then
    mesh.VertexColor=Vector3.new(v.X*color.R,v.Y*color.G,v.Z*color.B); meshTint=true
   else mesh.VertexColor=v end
  end
 end
 if color and not solid and not meshTint then p.Color=multiply(original.part) end
 for _,entry in ipairs(original.decals) do
  if entry.object.Parent==p then
   entry.object.Transparency=solid and 1 or entry.transparency
   entry.object.Color3=color and not solid and multiply(entry.color) or entry.color
  end
 end
end
function cosmeticFit.tintEffect(obj,hex,mode)
 if not (obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")) then return end
 local original=cosmeticFit.colorOriginals[obj]
 if not original then
  if not hex then return end
  original={sequence=obj.Color}; cosmeticFit.colorOriginals[obj]=original
 end
 local color=cosmeticFit.colorValue(hex)
 if not color then obj.Color=original.sequence; return end
 local points={}
 for _,point in ipairs(original.sequence.Keypoints) do
  local base=point.Value
  points[#points+1]=ColorSequenceKeypoint.new(point.Time,mode=="Solid" and color or Color3.new(base.R*color.R,base.G*color.G,base.B*color.B))
 end
 obj.Color=ColorSequence.new(points)
end
function cosmeticFit.tintRecord(r,hex,mode)
 if r.keepUnadjusted or r.preservedFoot or not r.visual or not r.visual.Parent then return end
 if r.visual:IsA("BasePart") then cosmeticFit.tintPart(r.visual,hex,mode) else cosmeticFit.tintEffect(r.visual,hex,mode) end
 for _,obj in ipairs(r.visual:GetDescendants()) do
  if obj:IsA("BasePart") then cosmeticFit.tintPart(obj,hex,mode) else cosmeticFit.tintEffect(obj,hex,mode) end
 end
end
function cosmeticFit.sanitize(v) local out={} for key,b in pairs(cosmeticFit.bounds) do local n=type(v)=="table" and v[key] or nil
if type(n)~="number" or n~=n or math.abs(n)==math.huge then n=b[3] end out[key]=math.clamp(n,b[1],b[2]) end return out end
function cosmeticFit.get(cat,name) local row=cosmeticFit.adjustments[cat] return cosmeticFit.sanitize(row and row[name]) end
function cosmeticFit.change(cat,name,key,sign) local b=cosmeticFit.bounds[key] if not cosmeticFit.supported[cat] or type(name)~="string" or not b then return end
local row=cosmeticFit.adjustments[cat] or {} local v=cosmeticFit.get(cat,name) v[key]=math.clamp(math.round((v[key]+sign*b[4])*100)/100,b[1],b[2]) row[name]=v cosmeticFit.adjustments[cat]=row end
function cosmeticFit.reset(cat,name) local row=cosmeticFit.adjustments[cat] if row then row[name]=nil; if next(row)==nil then cosmeticFit.adjustments[cat]=nil end end end
function cosmeticFit.transform(cf,adj) return CFrame.new(adj.x,adj.y,adj.z) *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll)) *CFrame.new(cf.Position*adj.scale)*cf.Rotation end
function cosmeticFit.neutral(adj) return adj.scale==1 and adj.x==0 and adj.y==0 and adj.z==0 and adj.pitch==0 and adj.yaw==0 and adj.roll==0 end
function cosmeticFit.keepFeet(source,cat) return (cat=="Pants" or cat=="Outfits") and source.Name:lower():find("toji",1,true)~=nil end
function cosmeticFit.footSide(obj,root) while obj and obj~=root do local n=obj.Name:lower():gsub("[^%a]","")
if n:match("^leftfoot") or n:match("^leftshoe") or n:match("^leftboot") or n:match("^lfoot") then return "LeftFoot" end
if n:match("^rightfoot") or n:match("^rightshoe") or n:match("^rightboot") or n:match("^rfoot") then return "RightFoot" end obj=obj.Parent end end
function session.finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
function session.cleanWidgetPositions(input)
 local out={}
 if type(input)=="table" then for _,key in ipairs({"launcher","fps"}) do
  local point=input[key]
  if type(point)=="table" and session.finite(point.x) and session.finite(point.y) then
   out[key]={x=math.clamp(point.x,0,1),y=math.clamp(point.y,0,1)}
  end
 end end
 return out
end
function session.namedMap(input,clean)
 local out={} local count=0
 if type(input)=="table" then for name,value in pairs(input) do
  if type(name)=="string" and #name>0 and #name<=200 and count<2000 then
   local item=clean(value); if item~=nil then out[name]=item; count+=1 end
  end
 end end
 return out
end
function session.cleanLook(input)
 if type(input)~="table" then return nil end
 local out={clothingColors={},colorModes={},cosmeticAdjustments={},bladeAdjustments={},auraAdjustments={},wingAdjustments={},wingPresets={},clothingScale=1.04}
 if session.finite(input.clothingScale) then out.clothingScale=math.clamp(input.clothingScale,.9,1.25) end
 for _,cat in ipairs(cosmeticFit.colorUI.slots) do
  out.clothingColors[cat]=session.namedMap(type(input.clothingColors)=="table" and input.clothingColors[cat],cosmeticFit.hex)
  out.colorModes[cat]=session.namedMap(type(input.colorModes)=="table" and input.colorModes[cat],cosmeticFit.cleanColorMode)
 end
 for cat in pairs(cosmeticFit.supported) do
  out.cosmeticAdjustments[cat]=session.namedMap(type(input.cosmeticAdjustments)=="table" and input.cosmeticAdjustments[cat],function(value)
   return type(value)=="table" and cosmeticFit.sanitize(value) or nil
  end)
 end
 out.bladeAdjustments=session.namedMap(input.bladeAdjustments,function(value)
  if type(value)=="table" then return {Left=bladeFit.sanitize(value.Left),Right=bladeFit.sanitize(value.Right)} end
 end)
 out.auraAdjustments=session.namedMap(input.auraAdjustments,function(value)
  if type(value)=="table" then return {Left=auraFit.sanitize(value.Left),Right=auraFit.sanitize(value.Right),Body=auraFit.sanitize(value.Body)} end
 end)
 out.wingAdjustments=session.namedMap(input.wingAdjustments,function(value)
  if type(value)~="table" then return nil end
  local function number(key,lo,hi) local n=value[key]; return session.finite(n) and math.clamp(n,lo,hi) or 0 end
  return {height=number("height",-8,8),depth=number("depth",-5,5),yaw=number("yaw",-180,180),pitch=number("pitch",-180,180)}
 end)
 if type(input.wingPresets)=="table" then for name,mode in pairs(input.wingPresets) do
  if presetWings[name] and presetOffsets[mode] then out.wingPresets[name]=mode end
 end end
 return out
end
function session.captureLook()
 return session.cleanLook({clothingColors=cosmeticFit.colors,colorModes=cosmeticFit.colorModes,cosmeticAdjustments=cosmeticFit.adjustments,bladeAdjustments=bladeFit.adjustments,
  auraAdjustments=auraFit.adjustments,wingAdjustments=wingAdjustments,wingPresets=wingPresets,clothingScale=clothingScale})
end
function session.applyLook(value)
 local look=session.cleanLook(value); if not look then return end
 cosmeticFit.colors={}; cosmeticFit.loadColors(look.clothingColors)
 cosmeticFit.colorModes={}; cosmeticFit.loadColorModes(look.colorModes)
 cosmeticFit.adjustments=look.cosmeticAdjustments; bladeFit.adjustments=look.bladeAdjustments; auraFit.adjustments=look.auraAdjustments
 wingAdjustments=look.wingAdjustments; wingPresets=look.wingPresets; clothingScale=look.clothingScale
end
function session.decodeConfig(raw)
 if type(raw)~="string" or #raw>session.config.maxBytes then return nil end
 local ok,data=pcall(function() return HttpService:JSONDecode(raw) end)
 if not ok or type(data)~="table" or raw:match("^%s*%[") then return nil end
 return data
end
function session.readFile(path)
 local ok,raw=pcall(readfile,path)
 if ok and type(raw)=="string" then return raw,true end
 if type(isfile)=="function" then local checked,exists=pcall(isfile,path); if checked and not exists then return nil,false end end
 return nil,true,"File cannot be read"
end
function session.blockConfig(message)
 session.configBlocked=true; session.config.reason=message; storageStatus=message
end
function session.loadConfig()
 local raw,exists,err=session.readFile(configPath)
 session.config.expected=raw
 if err then session.blockConfig("Settings unreadable; saves paused"); return nil end
 if exists then
  local data=session.decodeConfig(raw)
  if data then return data end
  session.blockConfig("Invalid settings preserved; saves paused")
  local backup=session.readFile(configPath..".bak")
  local recovered=session.decodeConfig(backup)
  if recovered then storageStatus="Backup loaded; recover settings to resume saves" end
  return recovered
 end
 for _,path in ipairs({v59ConfigPath,v58ConfigPath,previousConfigPath,v56ConfigPath,v55ConfigPath,v54ConfigPath,legacyConfigPath}) do
  local previous=session.readFile(path)
  local data=session.decodeConfig(previous)
  if data then return data end
 end
end
local function validAnchor(v) if type(v)~="table" or type(v.body)~="string" or #v.body>60 or type(v.root)~="string" or #v.root>300 then return false end
if type(v.cf)~="table" or #v.cf~=12 or type(v.size)~="table" or #v.size~=3 then return false end for i,n in ipairs(v.cf) do
if type(n)~="number" or n~=n or math.abs(n)>(i<=3 and 100 or 1.001) then return false end end for _,n in ipairs(v.size) do if type(n)~="number" or n~=n or n<=0 or n>100 then return false end end
return true end
local function accessoryList(value) local result={} local seen={} local items=type(value)=="table" and value or {value} for _,name in ipairs(items) do
if type(name)=="string" and #name<=200 and not seen[name] then seen[name]=true table.insert(result,name) end end return result end
local legacyCategories={Blades="Espadas",Outfits="Ropa",Shirts="Playeras",Pants="Pantalones",Accessories="Accesorios",Canisters="Cartucheras",Cloaks="Capas"}
local function validSelection(t) local out={} if type(t)=="table" then for _,cat in ipairs(categories) do local value=t[cat] or (legacyCategories[cat] and t[legacyCategories[cat]])
if cat=="Accessories" then local items=accessoryList(value) if #items>0 then out[cat]=items end elseif type(value)=="string" and #value<=200 then out[cat]=value end end if out.Outfits then
local shirt=out.Outfits:match("^Shirt / (.+)$") local pants=out.Outfits:match("^Pants / (.+)$") if shirt then out.Shirts=out.Shirts or shirt; out.Outfits=nil end
if pants then out.Pants=out.Pants or pants; out.Outfits=nil end end if out.Shirts or out.Pants then out.Outfits=nil end end return out end

-- A profile name is metadata. It never changes the saved selection or visual tables.
function session.cleanProfileName(value)
 if type(value)~="string" or not utf8.len(value) then return nil end
 local out={} local used=0 local pendingSpace=false
 for _,point in utf8.codes(value) do
  local whitespace=point<=32 or (point>=127 and point<=160) or point==0x1680
   or (point>=0x2000 and point<=0x200B) or (point>=0x2028 and point<=0x202F)
   or point==0x205F or (point>=0x2066 and point<=0x2069) or point==0x3000 or point==0xFEFF
  if whitespace then
   pendingSpace=used>0
  else
   if used>=40 or (pendingSpace and used+1>=40) then break end
   if pendingSpace then out[#out+1]=" "; used+=1; pendingSpace=false end
   out[#out+1]=utf8.char(point); used+=1
  end
 end
 return used>0 and table.concat(out) or nil
end
function session.profileLabel(item,slot)
 return session.cleanProfileName(type(item)=="table" and item.name) or "Loadout "..tostring(slot)
end
function session.profileSaved(item)
 -- A named empty slot has no selected table; a deliberately saved empty look has {}.
 return type(item)=="table" and type(item.selected)=="table"
end
function session.cleanProfiles(input)
 local out={}
 if type(input)~="table" then return out end
 for i=1,3 do
  local key=tostring(i) local item=input[key]
  if type(item)=="table" then
   local row={name=session.profileLabel(item,i)}
   if session.profileSaved(item) then
    row.selected=validSelection(item.selected)
    row.anchor=table.find(anchors,item.anchor) and item.anchor or "Auto"
    row.visual=session.cleanLook(item.visual)
   end
   out[key]=row
  end
 end
 return out
end
function session.renameProfile(key,value)
 local name=session.cleanProfileName(value)
 if not name or not table.find({"1","2","3"},key) then return nil end
 local item=profiles[key]
 if type(item)~="table" then item={}; profiles[key]=item end
 item.name=name
 return name
end
function session.profileCounts(item)
 local items,groups=0,0
 if session.profileSaved(item) then for _,cat in ipairs(categories) do
  local value=item.selected[cat]
  local count=cat=="Accessories" and #accessoryList(value) or (type(value)=="string" and #value>0 and 1 or 0)
  if count>0 then items+=count; groups+=1 end
 end end
 return items,groups
end
-- Titan grab escape: read the game's current key prompts, one press at a time.
-- Observed AOT:R path: PlayerGui.Interface.Buttons; key names are direct children.
session.grabEscape={options={enabled=false,speed=8},minSpeed=1,maxSpeed=20,status="Disabled",focused=false,
 nextCheck=0,nextPress=0,releaseAt=0,releaseRetry=0,seen=setmetatable({},{__mode="k"})}
function session.grabEscape.cleanSpeed(value)
 if type(value)~="number" or value~=value or math.abs(value)==math.huge then return 8 end
 return math.clamp(math.round(value),1,20)
end
function session.grabEscape.load(value)
 local g=session.grabEscape
 if type(value)~="table" then return end
 g.options.enabled=value.enabled==true
 g.options.speed=g.cleanSpeed(value.speed)
 g.status=g.options.enabled and "Waiting for the titan grab minigame" or "Disabled"
end
function session.grabEscape.setStatus(message)
 local g=session.grabEscape
 if g.status~=message then g.status=message; if g.paint then g.paint() end end
end
function session.grabEscape.keyCode(name)
 if type(name)~="string" or not (name:match("^[A-Z]$") or table.find({"Space","Up","Down","Left","Right","Zero","One","Two","Three","Four","Five","Six","Seven","Eight","Nine"},name)) then return nil end
 local ok,key=pcall(function() return Enum.KeyCode[name] end)
 return ok and key or nil
end
function session.grabEscape.visible(object)
 if not object or not object.Parent or not object:IsA("GuiObject") then return false end
 local size=object.AbsoluteSize
 if size.X<=0 or size.Y<=0 then return false end
 local origin=object.AbsolutePosition
 local left,top,right,bottom=origin.X,origin.Y,origin.X+size.X,origin.Y+size.Y
 local node=object
 for _=1,32 do
  if node==pg then return right>left and bottom>top end
  if not node then return false end
  if node:IsA("ScreenGui") then
   if not node.Enabled then return false end
   local p,s=node.AbsolutePosition,node.AbsoluteSize
   left=math.max(left,p.X); top=math.max(top,p.Y); right=math.min(right,p.X+s.X); bottom=math.min(bottom,p.Y+s.Y)
   if right<=left or bottom<=top then return false end
  end
  if node:IsA("GuiObject") then
   if not node.Visible or (node:IsA("CanvasGroup") and node.GroupTransparency>=.99) then return false end
   if node.ClipsDescendants then
    local p,s=node.AbsolutePosition,node.AbsoluteSize
    left=math.max(left,p.X); top=math.max(top,p.Y); right=math.min(right,p.X+s.X); bottom=math.min(bottom,p.Y+s.Y)
    if right<=left or bottom<=top then return false end
   end
  end
  node=node.Parent
 end
 return false
end
function session.grabEscape.currentContainer()
 local interface=pg:FindFirstChild("Interface")
 return interface and interface:FindFirstChild("Buttons")
end
function session.grabEscape.prompts()
 local g=session.grabEscape
 local container=g.currentContainer()
 if not g.visible(container) then return nil,{} end
 local out={} local children=container:GetChildren()
 for i=1,math.min(#children,64) do
  local child=children[i]
  if child:IsA("GuiObject") and g.visible(child) then
   local key=g.keyCode(child.Name)
   if key then out[#out+1]={object=child,key=key,name=child.Name} end
  end
 end
 return container,out
end
function session.grabEscape.ensureInput()
 local g=session.grabEscape
 if g.send then return true end
 -- Prefer the supported virtual-input API where the current context permits it.
 local ok,input=pcall(function() return UIS:CreateVirtualInput() end)
 if ok and input then
  g.send=function(down,key) input:SendKey(down,key,false) end
  return true
 end
 local success,manager=pcall(function() return game:GetService("VirtualInputManager") end)
 local callable,method=pcall(function() return manager and manager.SendKeyEvent end)
 if success and callable and type(method)=="function" then
  g.send=function(down,key) manager:SendKeyEvent(down,key,false,game) end
  return true
 end
 g.inputError="Keyboard simulation is unavailable in this client"
 g.setStatus(g.inputError)
 return false
end
function session.grabEscape.release(now)
 local g=session.grabEscape
 if not g.heldKey then return true end
 local ok=g.send and pcall(g.send,false,g.heldKey)
 if ok then
  g.heldKey=nil; g.heldPrompt=nil; g.releaseAt=0; g.releaseRetry=0
  return true
 end
 g.releaseRetry=(now or os.clock())+.1
 g.setStatus("Key release pending; automation paused")
 return false
end
function session.grabEscape.reset(message)
 local g=session.grabEscape
 g.release(os.clock()); g.container=nil; table.clear(g.seen); g.nextCheck=0; g.nextPress=0
 if message and not g.heldKey then g.setStatus(message) end
end
function session.grabEscape.setEnabled(value)
 local g=session.grabEscape
 g.options.enabled=value==true
 g.inputError=nil
 g.reset(g.options.enabled and "Waiting for the titan grab minigame" or "Disabled")
 if g.paint then g.paint() end
end
function session.grabEscape.setSpeed(value,now)
 local g=session.grabEscape
 g.options.speed=g.cleanSpeed(value)
 g.nextPress=math.max(now or os.clock(),(g.lastPress or 0)+1/g.options.speed)
 if g.paint then g.paint() end
end
function session.grabEscape.paused()
 local g=session.grabEscape
 if session.closed or g.stopped then return "Stopped" end
 if not g.options.enabled then return "Disabled" end
 if not g.focused then return "Paused while the window is unfocused" end
 if UIS:GetFocusedTextBox() then return "Paused while typing" end
 if g.editing then return "Adjusting key speed" end
 if not g.guiService then
  local ok,service=pcall(function() return game:GetService("GuiService") end)
  if ok then g.guiService=service end
 end
 if g.guiService then
  local ok,open=pcall(function() return g.guiService.MenuIsOpen end)
  if ok and open then return "Paused while the Roblox menu is open" end
 end
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not character or not character.Parent or not humanoid or humanoid.Health<=0 then return "Waiting for a living character" end
 return nil
end
function session.grabEscape.suppresses(key,now)
 local g=session.grabEscape
 return key==g.lastKey and (g.heldKey==key or (now or os.clock())<(g.suppressUntil or 0))
end
function session.grabEscape.tick(now)
 local g=session.grabEscape
 if not g.options.enabled and not g.heldKey then return end
 now=now or os.clock()
 local pause=g.paused()
 if g.heldKey then
  local stale=g.currentContainer()~=g.container or not g.heldPrompt or not g.visible(g.heldPrompt) or g.heldPrompt.Parent~=g.container or g.heldPrompt.Name~=g.heldName
  if (pause or stale or now>=g.releaseAt) and now>=g.releaseRetry then g.release(now) end
  if g.heldKey then return end
 end
 if pause then g.setStatus(pause); g.container=nil; table.clear(g.seen); return end
 if g.inputError then g.setStatus(g.inputError); return end
 if now<g.nextCheck or now<g.nextPress then return end
 -- Never retain a queue: an accepted key can change the panel immediately.
 local container,items=g.prompts()
 if container~=g.container then g.container=container; table.clear(g.seen) end
 if #items==0 then
  table.clear(g.seen); g.nextCheck=now+.1
  g.setStatus("Waiting for the titan grab minigame"); return
 end
 g.nextCheck=0
 local target=nil
 for _,item in ipairs(items) do if g.seen[item.object]~=item.name then target=item; break end end
 if not target then table.clear(g.seen); target=items[1] end
 local ok,down=pcall(function() return UIS:IsKeyDown(target.key) end)
 if ok and down then g.nextCheck=now+.05; g.setStatus("Waiting for the held key to be released"); return end
 if not g.ensureInput() then return end
 -- Recheck the selected prompt after obtaining the input backend.
 if g.currentContainer()~=container or g.paused() or target.object.Parent~=container or target.object.Name~=target.name or not g.visible(target.object) then return end
 g.heldKey=target.key; g.heldPrompt=target.object; g.heldName=target.name
 g.lastKey=target.key; g.suppressUntil=now+.15
 local sent=pcall(g.send,true,target.key)
 if not sent then
  g.inputError="Keyboard simulation was rejected; toggle the option to retry"
  g.release(now); if not g.heldKey then g.setStatus(g.inputError) end
  return
 end
 local interval=1/g.options.speed
 g.lastPress=now; g.nextPress=now+interval; g.releaseAt=now+math.min(.035,interval*.45)
 g.seen[target.object]=target.name
 g.setStatus("Pressing "..target.name.." · "..g.options.speed.." keys/s")
end
function session.grabEscape.stop()
 local g=session.grabEscape
 if g.stopped then return end
 g.stopped=true
 g.release(os.clock()); table.clear(g.seen); g.container=nil; g.editing=false
 if not g.heldKey then g.send=nil; g.setStatus("Stopped"); return end
 -- A denied key-up must not lose its cleanup just because the main tick stopped.
 -- These bounded callbacks can only release the old key, never press a new one.
 local attempts=0
 local function retry()
  if not g.heldKey then g.send=nil; return end
  local owner=session.scope and session.scope.__ZeroXVNCosmeticHub
  if owner and owner~=session and owner.grabEscape and owner.grabEscape.heldKey==g.heldKey then
   g.heldKey=nil; g.heldPrompt=nil; g.send=nil
   return -- The replacement session now owns that key and its release.
  end
  attempts+=1
  if g.release(os.clock()) then g.send=nil; g.setStatus("Stopped"); return end
  if attempts<5 then task.delay(.1*2^attempts,retry)
  else warn("[ZeroXVN Hub] The client rejected a simulated key release after shutdown."); g.send=nil end
 end
 task.delay(.1,retry)
end
-- End titan grab runtime.


local initialSelection={} if canPersist then
local data=session.loadConfig() if data then session.widgetPositions=session.cleanWidgetPositions(data.widgetPositions) if type(data.settings)=="table" then
for k,v in pairs(settings) do if type(data.settings[k])=="boolean" then settings[k]=data.settings[k] end end end performance.load(data.performance) session.grabEscape.load(data.grabEscape) cosmeticFit.loadColors(data.clothingColors); cosmeticFit.loadColorModes(data.colorModes)
if data.version~=6.0 and data.version~=5.9 then settings.previewBeforeEquip=false end
if data.version~=6.0 and data.version~=5.9 and data.version~=5.8 and data.version~=5.7 and data.version~=5.6 then settings.sortByValue=true end if type(data.anchorMemory)=="table" then
for k,v in pairs(data.anchorMemory) do if type(k)=="string" and #k<=400 and validAnchor(v) then local prefix,suffix=k:match("^([^|]+)(|.*)$")
for english,legacy in pairs(legacyCategories) do if prefix==legacy then prefix=english; break end end anchorMemory[prefix and (prefix..suffix) or k]=v end end end
initialSelection=validSelection(data.selected) if session.finite(data.clothingScale) then clothingScale=math.clamp(data.clothingScale,.9,1.25) end if type(data.wingAdjustments)=="table" then
for name,v in pairs(data.wingAdjustments) do if type(name)=="string" and #name<=200 and type(v)=="table" then
local function number(k,lo,hi) local n=v[k]; return session.finite(n) and math.clamp(n,lo,hi) or 0 end
wingAdjustments[name]={height=number("height",-8,8),depth=number("depth",-5,5),yaw=number("yaw",-180,180),pitch=number("pitch",-180,180)} end end end if type(data.bladeAdjustments)=="table" then
for name,v in pairs(data.bladeAdjustments) do if type(name)=="string" and #name<=200 and type(v)=="table" then
bladeFit.adjustments[name]={Left=bladeFit.sanitize(v.Left),Right=bladeFit.sanitize(v.Right)} end end end if type(data.auraAdjustments)=="table" then for name,v in pairs(data.auraAdjustments) do
if type(name)=="string" and #name<=200 and type(v)=="table" then auraFit.adjustments[name]={Left=auraFit.sanitize(v.Left),Right=auraFit.sanitize(v.Right),Body=auraFit.sanitize(v.Body)} end end end
if type(data.cosmeticAdjustments)=="table" then for cat,row in pairs(data.cosmeticAdjustments) do if cosmeticFit.supported[cat] and type(row)=="table" then local out={} for name,v in pairs(row) do
if type(name)=="string" and #name<=200 and type(v)=="table" then out[name]=cosmeticFit.sanitize(v) end end cosmeticFit.adjustments[cat]=out end end end if type(data.wingPresets)=="table" then
for name,mode in pairs(data.wingPresets) do if presetWings[name] and presetOffsets[mode] then wingPresets[name]=mode end end end if table.find(anchors,data.anchor) then accessoryAnchor=data.anchor end
profiles=session.cleanProfiles(data.profiles)
if type(data.position)=="table" and type(data.position.x)=="number" and type(data.position.y)=="number" and data.position.x==data.position.x and data.position.y==data.position.y
and math.abs(data.position.x)<100000 and math.abs(data.position.y)<100000 then savedPosition=data.position end
if type(data.windowSize)=="table" and type(data.windowSize.w)=="number" and type(data.windowSize.h)=="number" and session.finite(data.windowSize.w) and session.finite(data.windowSize.h) then
savedSize={w=math.clamp(data.windowSize.w,520,2000),h=math.clamp(data.windowSize.h,420,1600)} end
if type(data.favorites)=="table" then for _,cat in ipairs(categories) do
 catalogState.favorites[cat]=session.namedMap(data.favorites[cat],function(value) return value==true and true or nil end)
end end
if not session.configBlocked then storageStatus="Settings loaded" end end end
local function snapshot() local out={} for _,cat in ipairs(categories) do local selection=states[cat].selected out[cat]=type(selection)=="table" and table.clone(selection) or selection end return out
end
function session.configPayload()
 return HttpService:JSONEncode({version=6.0,anchorMemory=anchorMemory,settings=settings,selected=snapshot(),profiles=profiles,anchor=accessoryAnchor,
  position=savedPosition,windowSize=savedSize,clothingScale=clothingScale,wingAdjustments=wingAdjustments,wingPresets=wingPresets,bladeAdjustments=bladeFit.adjustments,
  auraAdjustments=auraFit.adjustments,cosmeticAdjustments=cosmeticFit.adjustments,clothingColors=cosmeticFit.colors,colorModes=cosmeticFit.colorModes,performance=performance.options,grabEscape=session.grabEscape.options,favorites=catalogState.favorites,widgetPositions=session.widgetPositions})
end
function session.flushConfig()
 local state=session.config
 if session.closed or state.writing or not state.dirty or not canPersist or session.configBlocked then return false end
 state.writing=true
 local revision=state.revision
 local ok,err=pcall(function()
  local payload=session.configPayload()
  if #payload>state.maxBytes then error("Settings exceed the file size limit") end
  local current,_,readError=session.readFile(configPath)
  if readError then session.blockConfig("Settings unreadable; saves paused"); return end
  if current~=state.expected then session.blockConfig("Settings changed externally; file preserved"); return end
  if current~=payload then
   if current then
    if not session.decodeConfig(current) then session.blockConfig("Invalid settings preserved; saves paused"); return end
    writefile(configPath..".bak",current)
    if readfile(configPath..".bak")~=current then error("Backup verification failed") end
   end
   local latest,_,latestError=session.readFile(configPath)
   if latestError or latest~=current then session.blockConfig("Settings changed during save; file preserved"); return end
   writefile(configPath,payload)
   if readfile(configPath)~=payload then session.blockConfig("Save verification failed; backup preserved"); return end
   state.expected=payload
  end
  if state.revision==revision then state.dirty=false end
  storageStatus="Settings saved"
 end)
 state.writing=false
 if not ok then storageStatus="Save failed; retry in Misc"; warn("[ZeroXVN Hub] Save failed:",err) end
 return ok and not session.configBlocked and not state.dirty
end
local function saveConfig(force)
 if session.closed or (not force and not settings.autoSave) then return false end
 if not canPersist then storageStatus="Session only: storage unavailable"; return false end
 if session.configBlocked then storageStatus=session.config.reason or "Settings preserved; saves paused"; return false end
 local state=session.config; state.dirty=true; state.revision+=1
 if force then return session.flushConfig() end
 storageStatus="Saving settings..."
 local revision=state.revision
 task.delay(.5,function()
  if not session.closed and state.revision==revision and settings.autoSave then session.flushConfig() end
 end)
 return true
end
function session.recoverConfig()
 if not canPersist or session.closed then return false end
 local raw,_,readError=session.readFile(configPath)
 if readError then session.blockConfig("Settings unreadable; recovery stopped"); return false end
 if raw then
  local backup=configPath..".recovery_"..tostring(os.time()).."_"..tostring(math.random(100000,999999))..".bak"
  local ok=pcall(function() writefile(backup,raw); assert(readfile(backup)==raw,"Recovery backup verification failed") end)
  if not ok then session.blockConfig("Recovery backup failed; original preserved"); return false end
  session.config.recoveryBackup=backup
 end
 -- The manual recovery action keeps an exact copy before replacing damaged/external data.
 local latest,_,latestError=session.readFile(configPath)
 if latestError or latest~=raw then session.blockConfig("Settings changed during recovery; file preserved"); return false end
 session.config.expected=raw; session.configBlocked=false; session.config.reason=nil
 if raw and not session.decodeConfig(raw) then
  local payloadOK,payload=pcall(session.configPayload)
  if not payloadOK or #payload>session.config.maxBytes then session.blockConfig("Recovery payload invalid; original preserved"); return false end
  local ok=pcall(function() writefile(configPath,payload); assert(readfile(configPath)==payload,"Recovery verification failed") end)
  if not ok then session.blockConfig("Recovery write failed; original copy preserved"); return false end
  session.config.expected=payload
 end
 return saveConfig(true)
end
local closed=false local connections={}
local function connect(signal,fn)
 local c=signal:Connect(function(...) if not closed then fn(...) end end)
 table.insert(connections,c); return c
end
local hiddenOwners={}
local function clear(cat) local s = states[cat] if cat=="Auras" and auraFit.restoreOriginal then auraFit.restoreOriginal() end for p in pairs(s.hidden) do local h=hiddenOwners[p] if h then
h.owners[cat]=nil if next(h.owners)==nil then if p.Parent then pcall(function() p.LocalTransparencyModifier=h.original end) end hiddenOwners[p]=nil end end end for _,r in ipairs(s.records) do
if r.track then pcall(function() r.track:Stop(0); r.track:Destroy() end) end pcall(function() r.visual:Destroy() end) end table.clear(s.hidden) table.clear(s.records) s.rig = nil s.character = nil s.missing=nil
s.attackHands=nil s.visualByTarget=nil s.bladeTargets=nil s.auraNeedsRebind=nil s.buildItem=nil s.itemErrors=nil end
local function reset(cat) clear(cat) states[cat].selected = nil states[cat].retry=false states[cat].message = "Original restored" end
local function hide(cat,p) local h = states[cat].hidden if not hiddenOwners[p] then hiddenOwners[p]={original=p.LocalTransparencyModifier,owners={}} end hiddenOwners[p].owners[cat]=true h[p]=true
p.LocalTransparencyModifier = 1 end
local function getRig()
 local ch=player.Character if not ch then locationState.rigCharacter=nil; locationState.rig=nil; return nil end
 local name="Rig_"..player.Name
 local direct=ch:FindFirstChild(name)
 if direct and (direct:IsA("Model") or direct:IsA("Folder")) then return direct end
 local now=os.clock()
 if locationState.rigCharacter==ch and now<locationState.nextRigCheck then
  local rig=locationState.rig
  if rig and rig:IsDescendantOf(ch) then return rig end
  return nil
 end
 locationState.rigCharacter=ch; locationState.nextRigCheck=now+1
 local nested=ch:FindFirstChild(name,true)
 locationState.rig=nested and (nested:IsA("Model") or nested:IsA("Folder")) and nested or nil
 return locationState.rig
end
local function getPart(root,name) if not root then return nil end if root:IsA("BasePart") and (not name or root.Name==name) then return root end for _,p in ipairs(root:GetDescendants()) do
if p:IsA("BasePart") and (not name or p.Name==name) then return p end end end
local function namedModel(root,name) if not root then return nil end for _,m in ipairs(root:GetChildren()) do if m.Name==name and (m:IsA("Model") or m:IsA("Folder")) then return m end end end
local function hand(rig,side) return namedModel(namedModel(rig,side.."Blade"),side.."Hand") or namedModel(rig,side.."Hand") end
local function parts(root) local result = {} if root:IsA("BasePart") then table.insert(result,root) end
for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") then table.insert(result,p) end end return result end
local function cleanClone(p) local v = p:Clone() if not v then return nil end for _,child in ipairs(v:GetChildren()) do
if not (child:IsA("SurfaceAppearance") or child:IsA("SpecialMesh") or child:IsA("Decal") or child:IsA("Texture")) then child:Destroy() end end v.Anchored = true v.CanCollide = false v.CanTouch = false
v.CanQuery = false v.CastShadow = false v.LocalTransparencyModifier = 0 return v end
local function addRecord(cat,v,target,offset,followTransparency,baseTransparency) v.CFrame = target.CFrame * offset v.Parent = overlay
table.insert(states[cat].records,{visual=v,target=target,offset=offset,follow=followTransparency,base=baseTransparency or 0}) end
local function copyVisual(cat,source,target,offset,replace,follow) local v = cleanClone(source) if not v then return false end v.Name = "Preview_"..cat.."_"..source.Name
if follow then v.Transparency = target.Transparency end addRecord(cat,v,target,offset,follow,v.Transparency) if replace then hide(cat,target) end return true end
-- Blade templates can be stored hidden. Live native pieces own visibility and
-- movement; replace a piece only after its matching visual cloned successfully.
function bladeFit.namedGrip(model,side) for _,name in ipairs({side.."GripAttachment","GripAttachment","LeftGripAttachment","RightGripAttachment","Grip"}) do local match=nil
for _,o in ipairs(model:GetDescendants()) do if o:IsA("Attachment") and o.Name==name and o.Parent and o.Parent:IsA("BasePart") then if match then match=nil; break end match=o end end
if match then return match.WorldCFrame end end end
function bladeFit.grips(sourceModel,targetModel,side,name) local gripS=bladeFit.namedGrip(sourceModel,side) local gripT=bladeFit.namedGrip(targetModel,side)
if gripS and gripT then return gripS,gripT,"Matching grip attachments" end local sh=getPart(sourceModel,"Handle") local th=getPart(targetModel,"Handle") local lower=name:lower()
local special=lower:find("kazeshini",1,true)~=nil or lower:find("kazenishi",1,true)~=nil if special and sh and th then return sh.CFrame,th.CFrame,"Kazeshini handle alignment" end
local sa=getPart(sourceModel,side.."Hand") or getPart(sourceModel,"LeftHand") or getPart(sourceModel,"RightHand")
local ta=getPart(targetModel,side.."Hand") or getPart(targetModel,side=="Left" and "RightHand" or "LeftHand") if sa and ta then return sa.CFrame,ta.CFrame,"Hand anchor" end
if sh and th then return sh.CFrame,th.CFrame,"Handle alignment" end if gripS and th then return gripS,gripT or th.CFrame,"Grip to handle (estimated)" end
if sh and gripT then return sh.CFrame,gripT,"Handle to grip (estimated)" end return nil,(ta or th) and (ta or th).CFrame or nil,"Original-piece fallback (adjustable)" end
function bladeFit.transform(relative,v) return CFrame.new(v.x,v.y,v.z) *CFrame.Angles(math.rad(v.pitch),math.rad(v.yaw),math.rad(v.roll)) *CFrame.new(relative.Position*v.scale)*relative.Rotation end
function bladeFit.rendered(target) local map=states.Blades.visualByTarget local visual=map and map[target] if visual and visual.Parent then return visual end return target end
-- Track native weapon topology, independently of successful cosmetic clones.
function bladeFit.liveHand(rig,side)
 local t=hand(rig,side)
 if not t then return nil end
 -- A generic hand/skill prop with only a Handle is not a blade.
 for _,p in ipairs(parts(t)) do if p.Name:match("^Blade_%d+$") then return t end end
 return nil
end
function bladeFit.snapshot(rig)
 local out={}
 for _,side in ipairs({"Left","Right"}) do
  local t=bladeFit.liveHand(rig,side)
  if t then
   out[t]=side
   for _,p in ipairs(parts(t)) do
    if p.Name:match("^Blade_%d+$") or p.Name=="Handle" then out[p]=side end
   end
  end
 end
 return out
end
function bladeFit.targetsChanged(old,current)
 if not old then return true end
 for obj,side in pairs(current) do if old[obj]~=side then return true end end
 for obj,side in pairs(old) do if current[obj]~=side then return true end end
 return false
end
local function buildBlades(source,rig) local sState=states.Blades sState.visualByTarget={} sState.bladeTargets=bladeFit.snapshot(rig) for _,side in ipairs({"Left","Right"}) do local t=bladeFit.liveHand(rig,side)
local s=namedModel(source,side.."Hand") or namedModel(source,"LeftHand") or namedModel(source,"RightHand") if t and s then local sourceGrip,targetGrip,method=bladeFit.grips(s,t,side,source.Name)
local adj=bladeFit.get(source.Name,side) for _,p in ipairs(parts(t)) do if p.Name:match("^Blade_%d+$") or p.Name=="Handle" then local template=getPart(s,p.Name) if template then
local pivot=targetGrip or p.CFrame local rel=sourceGrip and sourceGrip:ToObjectSpace(template.CFrame) or pivot:ToObjectSpace(p.CFrame) local world=pivot*bladeFit.transform(rel,adj)
if copyVisual("Blades",template,p,p.CFrame:ToObjectSpace(world),true,true) then local r=sState.records[#sState.records] r.visual.Size=template.Size*adj.scale
local mesh=r.visual:FindFirstChildOfClass("SpecialMesh") if mesh and mesh.MeshType==Enum.MeshType.FileMesh then mesh.Scale=mesh.Scale*adj.scale mesh.Offset=mesh.Offset*adj.scale end r.side=side
r.gripMethod=method sState.visualByTarget[p]=r.visual end end end end end end end
local bodyNames = {Head=true,UpperTorso=true,LowerTorso=true,LeftHand=true,RightHand=true,LeftUpperArm=true,RightUpperArm=true,LeftLowerArm=true,RightLowerArm=true,LeftUpperLeg=true,RightUpperLeg=true,LeftLowerLeg=true,RightLowerLeg=true,LeftFoot=true,RightFoot=true,Torso=true}
local lowerBody={LowerTorso=true,LeftUpperLeg=true,RightUpperLeg=true,LeftLowerLeg=true,RightLowerLeg=true,LeftFoot=true,RightFoot=true}
local function bodyAllowed(cat,name) if cat=="Shirts" then return not lowerBody[name] end if cat=="Pants" then return lowerBody[name]==true end return true end
local function bodyGroups(source,ch,cat) local count,seen,covered=0,{},{} local keepFeet=cosmeticFit.keepFeet(source,cat) local groups=source:GetDescendants() table.insert(groups,1,source)
for _,g in ipairs(groups) do if (g:IsA("Model") or g:IsA("Folder")) and bodyNames[g.Name] and bodyAllowed(cat,g.Name) and not (keepFeet and cosmeticFit.footSide(g,source)) then
local a=g:FindFirstChild(g.Name) if not a or not a:IsA("BasePart") then a=getPart(g,g.Name) end if not a and g:IsA("Model") then a=g.PrimaryPart end local t=ch:FindFirstChild(g.Name)
if a and t and t:IsA("BasePart") then local ratio=Vector3.new(1,1,1) if clothingCats[cat] then
ratio=Vector3.new(math.clamp(t.Size.X/math.max(a.Size.X,.01),.65,1.6),math.clamp(t.Size.Y/math.max(a.Size.Y,.01),.65,1.6),math.clamp(t.Size.Z/math.max(a.Size.Z,.01),.65,1.6))*clothingScale end
for _,p in ipairs(parts(g)) do
local isVisualAnchor=clothingCats[cat] and p==a and (p:FindFirstChildOfClass("SurfaceAppearance") or p:FindFirstChildOfClass("Decal") or (p:IsA("MeshPart") and p.TextureID~=""))
if (p~=a or isVisualAnchor) and p.Transparency<1 and not seen[p] and not (keepFeet and cosmeticFit.footSide(p,source)) then local cf=a.CFrame:ToObjectSpace(p.CFrame)
local offset=CFrame.new(cf.Position*ratio)*cf.Rotation if copyVisual(cat,p,t,offset,false,false) then local r=states[cat].records[#states[cat].records] cosmeticFit.bindSkin(cat,source,p,r.visual) if clothingCats[cat] then
r.visual.Size=p.Size*ratio local mesh=r.visual:FindFirstChildOfClass("SpecialMesh") if mesh and mesh.MeshType==Enum.MeshType.FileMesh then mesh.Scale=mesh.Scale*ratio end end
seen[p]=true; count+=1; covered[g.Name]=true end end end end end end return count,covered end
local function normalized(name) return (name:lower():gsub("'s attire$",""):gsub("_shirt$",""):gsub("_pants$",""):gsub(" shirt$",""):gsub(" pants$","")) end
function cosmeticFit.ensureFeet(ch,cat,known) for _,name in ipairs({"LeftFoot","RightFoot"}) do local foot=ch:FindFirstChild(name) if foot and foot:IsA("BasePart") then
local function visible(p) return p:IsA("BasePart") and p.Transparency<.99 and p.LocalTransparencyModifier<.99 and math.min(p.Size.X,p.Size.Y,p.Size.Z)>.03 end local found=visible(foot)
if not found then for _,m in ipairs(ch:GetChildren()) do if (m:IsA("Model") or m:IsA("Accessory")) and known[normalized(m.Name)] then for _,p in ipairs(parts(m)) do
if cosmeticFit.footSide(p,m)==name and visible(p) then found=true; break end end end if found then break end end end local mesh=foot:FindFirstChildOfClass("SpecialMesh")
local actualMesh=(foot:IsA("MeshPart") and foot.MeshId~="") or (mesh and mesh.MeshType==Enum.MeshType.FileMesh and mesh.MeshId~="") if not found and actualMesh then local v=cleanClone(foot) if v then
v.Name="Preview_Preserved_"..name v.Transparency=0; v.LocalTransparencyModifier=0 addRecord(cat,v,foot,CFrame.new(),false,0) local r=states[cat].records[#states[cat].records] r.keepUnadjusted=true
r.preservedFoot=true end elseif not found then warn("[V7.10 Toji] No visible foot mesh available for",name) end end end end
local function hideOutfit(ch,covered,cat,keepFeet) local known={} for clothingCat in pairs(clothingCats) do for _,entry in pairs(catalog(clothingCat)) do known[normalized(entry.object.Name)]=true end
end for _,m in ipairs(ch:GetChildren()) do if m:IsA("Model") and known[normalized(m.Name)] then for _,g in ipairs(m:GetChildren()) do
if covered[g.Name] and (g:IsA("Model") or g:IsA("Folder") or g:IsA("BasePart")) then for _,p in ipairs(parts(g)) do if not (keepFeet and cosmeticFit.footSide(p,m)) then hide(cat,p) end end end end end
end if keepFeet then cosmeticFit.ensureFeet(ch,cat,known) end end
local function isWings(name) name=name:lower() return name:find("wing",1,true)~=nil or name:find("alas",1,true)~=nil end
local function findWingRoot(model) local root=getPart(model,"RootPart") or getPart(model,"Root") if root then return root end local counts={} for _,j in ipairs(model:GetDescendants()) do
if j:IsA("Motor6D") and j.Part0 and j.Part0:IsDescendantOf(model) then counts[j.Part0]=(counts[j.Part0] or 0)+1 end end local best,n=nil,0
for p,count in pairs(counts) do if count>n then best,n=p,count end end if best then return best end if model:IsA("Model") and model.PrimaryPart then return model.PrimaryPart end return nil end
local function wingRootOnCharacter(ch,name) for _,obj in ipairs(ch:GetDescendants()) do if obj.Name==name and (obj:IsA("Model") or obj:IsA("Accessory")) then
local root=findWingRoot(obj) or getPart(obj) if root then return root,obj end end end end
local function wingRestFrames(model,root) local graph,relative={},{} local all=parts(model) for _,p in ipairs(all) do graph[p]={} end for _,j in ipairs(model:GetDescendants()) do
if (j:IsA("JointInstance") or j:IsA("WeldConstraint")) and graph[j.Part0] and graph[j.Part1] then local a,b=j.Part0,j.Part1
local delta=j:IsA("JointInstance") and j.C0*j.C1:Inverse() or a.CFrame:ToObjectSpace(b.CFrame) table.insert(graph[a],{part=b,cf=delta}) table.insert(graph[b],{part=a,cf=delta:Inverse()}) end end
local function visit(p,cf) if relative[p] then return end relative[p]=cf for _,edge in ipairs(graph[p]) do visit(edge.part,cf*edge.cf) end end visit(root,CFrame.new()) for _,p in ipairs(all) do
if not relative[p] then visit(p,root.CFrame:ToObjectSpace(p.CFrame)) end end return relative end
local function wingOffset(source,root,torso,reference,rest) if reference then return torso.CFrame:ToObjectSpace(reference.CFrame),"Same-model reference" end
for _,j in ipairs(source:GetDescendants()) do if j:IsA("JointInstance") then
if j.Part1==root and j.Part0 and (j.Part0.Name=="UpperTorso" or j.Part0.Name=="Torso") and not j.Part0:IsDescendantOf(source) then return j.C0*j.C1:Inverse(),"Original joint"
elseif j.Part0==root and j.Part1 and (j.Part1.Name=="UpperTorso" or j.Part1.Name=="Torso") and not j.Part1:IsDescendantOf(source) then return j.C1*j.C0:Inverse(),"Original reversed joint" end end end
if source.Name:lower()=="susanoo's wings" and root.Name=="RootPart" then return CFrame.new(0,-3,0),"Measured Susanoo mount" end for _,att in ipairs(root:GetChildren()) do
if att.ClassName=="Attachment" then local name=att.Name:lower() local target=torso:FindFirstChild(att.Name) if target and target.ClassName=="Attachment" and name:find("back",1,true) then
return target.CFrame*att.CFrame:Inverse(),"Back attachment" end end end for _,j in ipairs(root:GetChildren()) do if j:IsA("Weld") and not j.Part0 and (j.Part1==root or not j.Part1)
and (j.Name=="W" or j.Name:lower():find("back",1,true)) then local cf=j.C0*j.C1:Inverse() if cf.Position.Magnitude>.001 and cf.Position.Magnitude<20 then return cf,"Template weld (inferred)" end end
end local lo=Vector3.new(math.huge,math.huge,math.huge) local hi=Vector3.new(-math.huge,-math.huge,-math.huge) local count=0 for p,cf in pairs(rest) do
local helper=p==root and not p:IsA("MeshPart") and (p.Name=="RootPart" or p.Name=="Root") if p.Transparency<.99 and not helper then local half=p.Size*.5 for _,x in ipairs({-1,1}) do
for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do local q=cf:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z)) lo=Vector3.new(math.min(lo.X,q.X),math.min(lo.Y,q.Y),math.min(lo.Z,q.Z))
hi=Vector3.new(math.max(hi.X,q.X),math.max(hi.Y,q.Y),math.max(hi.Z,q.Z)) end end end count+=1 end end if count==0 then return CFrame.new(0,.5,torso.Size.Z/2+.15),"No visible geometry" end
return CFrame.new(-(lo.X+hi.X)/2,torso.Size.Y*.25-(lo.Y+hi.Y)/2,torso.Size.Z/2+.15-lo.Z),"Articulated geometry (estimated)" end
local function wingWorld(torso,r) local offset=r.offset if settings.liveWingRoot and not r.preset and not r.captured and r.reference and r.reference.Parent
and r.reference:IsDescendantOf(torso.Parent) then offset=torso.CFrame:ToObjectSpace(r.reference.CFrame) end local v=(r.preset or not r.captured) and wingAdjustments[r.sourceName] if v then
offset=CFrame.new(0,v.height,v.depth)*offset*CFrame.Angles(math.rad(v.pitch),math.rad(v.yaw),0) end if r.cosmeticAdjustment and not cosmeticFit.neutral(r.cosmeticAdjustment) then
offset=cosmeticFit.transform(offset,r.cosmeticAdjustment) end return torso.CFrame*offset end
local function relativeKey(obj,root) local names={} while obj and obj~=root do table.insert(names,1,obj.ClassName..":"..obj.Name) obj=obj.Parent end return table.concat(names,"/") end
local accessoryRig={} accessoryRig.observedAnimations={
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
["Vampiric Wings"]={id="rbxassetid://73116358266724",speed=1,length=3,priority="Action",looped=true}, } accessoryRig.observedMounts={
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
{accessory="Zero Two's Horns",body="Head",attachedPart="Plane.002",cf={1.52587891e-05,0.610000134,-0.247993469,1.00000012,0,0,0,0.999999821,0,0,0,1.00000012}}, }
function accessoryRig.isTail(name) name=name:lower() return name:find("tail",1,true)~=nil or name:find("cola",1,true)~=nil end
function accessoryRig.root(model) return findWingRoot(model) or getPart(model,"Handle") or getPart(model,"Part") or getPart(model) end
function accessoryRig.inside(p,model) return p and (p==model or p:IsDescendantOf(model)) end
function accessoryRig.body(ch,name) local part=ch:FindFirstChild(name) if not part and (name=="LowerTorso" or name=="UpperTorso") then part=ch:FindFirstChild("Torso") end
return part and part:IsA("BasePart") and part or nil end
function accessoryRig.reference(ch,name) local model=ch:FindFirstChild(name) if not model then local rig=getRig() if rig then model=rig:FindFirstChild(name,true) end end
if not model then model=ch:FindFirstChild(name,true) end if model and (model:IsA("Model") or model:IsA("Accessory") or model:IsA("Folder") or model:IsA("BasePart")) then
return accessoryRig.root(model),model end end
function accessoryRig.anchor(source,root,ch,ref,refModel,cat) local tail=accessoryRig.isTail(source.Name) local name=source.Name:lower() local body=accessoryRig.body
local rest=wingRestFrames(source,root)
local function original(model,r,frames) if not model or not r then return end for _,j in ipairs(model:GetDescendants()) do if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
local a,b=j.Part0,j.Part1 local ai,bi=accessoryRig.inside(a,model),accessoryRig.inside(b,model) if ai~=bi and a and b then local inner,outer,delta if bi then inner,outer=b,a
delta=j:IsA("JointInstance") and j.C0*j.C1:Inverse() or a.CFrame:ToObjectSpace(b.CFrame) else inner,outer=a,b delta=j:IsA("JointInstance") and j.C1*j.C0:Inverse() or b.CFrame:ToObjectSpace(a.CFrame)
end local target=body(ch,outer.Name) if target and frames[inner] then return target,delta*frames[inner]:Inverse() end end end end end if ref and refModel then
local target=original(refModel,ref,wingRestFrames(refModel,ref)) target=target or (tail and body(ch,"LowerTorso")) or body(ch,"UpperTorso")
if target then return target,target.CFrame:ToObjectSpace(ref.CFrame),"Same-model reference" end end local target,offset=original(source,root,rest)
if target then return target,offset,"Original joint" end local best,bestOffset,score for _,p in ipairs(parts(source)) do for _,att in ipairs(p:GetChildren()) do if att.ClassName=="Attachment" then
for _,b in ipairs(ch:GetChildren()) do if b:IsA("BasePart") and bodyNames[b.Name] then local match=b:FindFirstChild(att.Name) if match and match.ClassName=="Attachment" then local n=att.Name:lower()
local rank=(p==root and 2 or 1)+(n:find("attachment",1,true) and 2 or 0) if tail and b.Name=="LowerTorso" then rank+=5 end if not score or rank>score then
best,bestOffset,score=b,match.CFrame*att.CFrame:Inverse()*rest[p]:Inverse(),rank end end end end end end end if best then return best,bestOffset,"Matching attachment" end
for _,p in ipairs(parts(source)) do local t=bodyNames[p.Name] and body(ch,p.Name) if t and rest[p] then return t,rest[p]:Inverse(),"Body part" end end local anchor=accessoryAnchor
if anchor=="Auto" or cat=="Cloaks" then if tail or name:find("waist",1,true) or name:find("belt",1,true) then anchor="LowerTorso"
elseif cat=="Cloaks" or name:find("back",1,true) or name:find("cape",1,true) or name:find("shoulder",1,true) or name:find("bag",1,true) then anchor="UpperTorso" else anchor="Head" end end
target=body(ch,anchor) if not target then return end for _,j in ipairs(root:GetChildren()) do
if j:IsA("Weld") and not j.Part0 and (j.Part1==root or not j.Part1) and (j.Name=="W" or j.Name:lower():find("attach",1,true)) then local cf=j.C0*j.C1:Inverse()
if cf.Position.Magnitude>.001 and cf.Position.Magnitude<20 then return target,cf,"Template weld (inferred)" end end end
if tail then return target,CFrame.new(0,-target.Size.Y*.2,target.Size.Z*.5),"Tail base (estimated)" end
if anchor=="UpperTorso" and (cat=="Cloaks" or name:find("back",1,true) or name:find("cape",1,true) or name:find("bag",1,true)) then return target,CFrame.new(0,0,target.Size.Z*.5),"Back (estimated)"
end return target,CFrame.new(),"Anchor "..anchor.." (estimated)" end accessoryRig.samples=setmetatable({},{__mode="k"})
function accessoryRig.memoryKey(cat,source,ch) local rigType=ch:FindFirstChild("UpperTorso") and "R15" or "R6" return cat.."|"..rigType.."|"..source.Name end
function accessoryRig.rootKey(model,root) return root.ClassName..":"..root.Name.."|"..relativeKey(root,model) end
function accessoryRig.memory(source,root,ch,cat) if not settings.autoCapture then return end local saved=anchorMemory[accessoryRig.memoryKey(cat,source,ch)]
if not saved or saved.root~=accessoryRig.rootKey(source,root) then return end local target=accessoryRig.body(ch,saved.body) if not target then return end
local size=Vector3.new(table.unpack(saved.size)) if (target.Size-size).Magnitude>.08 then return end return target,CFrame.new(table.unpack(saved.cf)),saved end
function accessoryRig.sameFrame(a,b) local delta=a:ToObjectSpace(b) local _,angle=delta:ToAxisAngle() return delta.Position.Magnitude<.06 and math.abs(angle)<math.rad(3) end
function accessoryRig.capture(ch) if not settings.autoCapture or not ch or not ch.Parent then return false end local changed=false local descendants=ch:GetDescendants() local candidates={}
local joints={} for _,obj in ipairs(descendants) do if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") then table.insert(joints,obj) end
if obj:IsA("Model") or obj:IsA("Accessory") or obj:IsA("Folder") or obj:IsA("BasePart") then local list=candidates[obj.Name] or {}; candidates[obj.Name]=list; table.insert(list,obj) end end
for _,cat in ipairs({"Accessories","Cloaks"}) do local entries=catalog(cat) for _,entry in pairs(entries) do local source=entry.object local list=candidates[source.Name] if list and #list==1 then
local model=list[1] local sourceRoot=accessoryRig.root(source) local root=accessoryRig.root(model)
if sourceRoot and root and accessoryRig.rootKey(source,sourceRoot)==accessoryRig.rootKey(model,root) then local target,rank=nil,0 for _,j in ipairs(joints) do local a,b=j.Part0,j.Part1
local ai,bi=accessoryRig.inside(a,model),accessoryRig.inside(b,model) if a and b and ai~=bi then local inner,outer=ai and a or b,ai and b or a if outer.Parent==ch and bodyNames[outer.Name] then
local n=inner==root and 3 or 2 if n>rank then target,rank=outer,n end end end end if not target then target=accessoryRig.anchor(source,sourceRoot,ch,root,model,cat) end
if target and target:IsDescendantOf(ch) then local cf=target.CFrame:ToObjectSpace(root.CFrame) if cf.Position.Magnitude<40 then local key=accessoryRig.memoryKey(cat,source,ch)
local last=accessoryRig.samples[root] if last and last.target==target and last.key==key and not last.locked and accessoryRig.sameFrame(last.cf,cf) then local old=anchorMemory[key]
local value={body=target.Name,root=accessoryRig.rootKey(source,sourceRoot),cf={cf:GetComponents()},size={target.Size.X,target.Size.Y,target.Size.Z}}
if validAnchor(value) and (not old or old.body~=value.body or old.root~=value.root or (Vector3.new(table.unpack(old.size))-target.Size).Magnitude>.08 or not accessoryRig.sameFrame(CFrame.new(table.unpack(old.cf)),cf)) then
anchorMemory[key]=value changed=true print("[V7.10 AutoCapture]",source.Name,target.Name,"Observed transform recorded") end if validAnchor(value) then
accessoryRig.samples[root]={target=target,key=key,cf=cf,locked=true} end end local current=accessoryRig.samples[root]
if not current or not current.locked or current.target~=target or current.key~=key then accessoryRig.samples[root]={target=target,key=key,cf=cf} end end end end end end end return changed end
accessoryRig.dbAnimations={} accessoryRig.dbMounts={} accessoryRig.mountIndex={}
function accessoryRig.readRows(path)
 if type(readfile)~="function" then return {} end
 local ok,raw=pcall(readfile,path); if not ok or type(raw)~="string" then return {} end
 if #raw>4194304 then warn("[ZeroXVN Hub] Database size limit:",path); return {} end
 local decoded,rows=pcall(function() return HttpService:JSONDecode(raw) end)
 if not decoded or type(rows)~="table" or not raw:match("^%s*%[") or #rows>10000 then
  warn("[ZeroXVN Hub] Invalid or oversized database:",path); return {}
 end
 for key in pairs(rows) do
  if type(key)~="number" or key%1~=0 or key<1 or key>#rows then warn("[ZeroXVN Hub] Database must be an array:",path); return {} end
 end
 return rows
end
function accessoryRig.validNumbers(a,n,limit) if type(a)~="table" or #a~=n then return false end for i=1,n do local x=a[i] if type(x)~="number" or x~=x or math.abs(x)>limit then return false end end
return true end
function accessoryRig.ingest() local animationRows=HttpService:JSONDecode([===[[{"accessory":"Akatsuki's Cloak","id":"rbxassetid://87727138305244","speed":0.2,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Angel's Wings","id":"rbxassetid://77223331116187","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Ape Tail","id":"rbxassetid://108768618637409","speed":1,"length":3.3333332538604736,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Archer's Cloak","id":"rbxassetid://136540164240547","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Astolfo's Cloak","id":"rbxassetid://125604103159438","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Bambietta's Wings","id":"rbxassetid://16860765610","speed":1,"length":3.6666667461395264,"priority":"Core","evidence":"playing_track","looped":true},{"accessory":"Bearer of Worlds","id":"rbxassetid://83859006494313","speed":1,"length":2.9833333492279053,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Berserker's Cloak","id":"rbxassetid://139469423607978","speed":0.200000003,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Berserker's Mane","id":"rbxassetid://103558492163333","speed":1,"length":2.3333332538604736,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Bikini's Cloak","id":"rbxassetid://97463194643196","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Captain's Cloak","id":"rbxassetid://16862785185","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Chainsaw Puppy","id":"rbxassetid://80058970789555","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Cloak","id":"rbxassetid://98720069924433","speed":0.2,"length":0.666666687,"priority":"Core","evidence":"previously_observed","looped":true},{"accessory":"Delta's Tail","id":"rbxassetid://124189870682811","speed":1,"length":2.5,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Devil's Wing","id":"rbxassetid://103104533337343","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Gilgamesh's Cloak","id":"rbxassetid://135877983572098","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Giyuu's Cloak","id":"rbxassetid://125558845127269","speed":0.200000003,"length":0,"priority":"Unknown","evidence":"previously_observed"},{"accessory":"Ichigo's Cloak","id":"rbxassetid://99550676729532","speed":0.2,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Idol's Skirt","id":"rbxassetid://72654971780781","speed":0.200000003,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Jinwoo's Cloak [2]","id":"rbxassetid://95759597982060","speed":0.2,"length":0.983333349,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Kisuke's Cloak","id":"rbxassetid://16862777896","speed":0.200000003,"length":0.666666687,"priority":"Unknown","evidence":"previously_observed"},{"accessory":"Mahoraga's Wheel","id":"rbxassetid://129189282394443","speed":1,"length":6.666666507720947,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Miku's Attire","id":"rbxassetid://110305595181223","speed":0.20000000298023224,"length":1,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Naruto's Cloak","id":"rbxassetid://97736677242441","speed":0.2,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Nine Tail's Cloak","id":"rbxassetid://127448891766436","speed":0.2,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Priest's Cloak","id":"rbxassetid://93288492415950","speed":0.2,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Primera's Cloak","id":"rbxassetid://16862781652","speed":0.200000003,"length":0.666666687,"priority":"Unknown","evidence":"previously_observed"},{"accessory":"Rengoku's Cloak","id":"rbxassetid://94944201822121","speed":0.200000003,"length":0.666666687,"priority":"Core","evidence":"previously_observed","looped":true},{"accessory":"Rin's Skirt","id":"rbxassetid://91525468098763","speed":0.200000003,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Saitama's Cape","id":"rbxassetid://100422232430391","speed":0.2,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Sasuke's Cloak","id":"rbxassetid://86849758722162","speed":0.200000003,"length":1,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Scarf","id":"rbxassetid://17680905188","speed":0.2,"length":3.66666675,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Scathach's Cloak","id":"rbxassetid://87330997076559","speed":0.2,"length":0.666666687,"priority":"Core","evidence":"previously_observed","looped":true},{"accessory":"Scorched Cloak","id":"rbxassetid://101663635712178","speed":0.2,"length":3.3166666,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Shadow's Cloak","id":"rbxassetid://92841254335525","speed":0.2,"length":0.983333349,"priority":"Action","evidence":"previously_observed","looped":true},{"accessory":"Shinobu's Cloak","id":"rbxassetid://119702976059042","speed":0.2,"length":0.666666687,"priority":"Core","evidence":"previously_observed","looped":true},{"accessory":"Slime Pal","id":"rbxassetid://78156019113322","speed":1,"length":3.3333332538604736,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Spirit's Wing","id":"rbxassetid://117094423405507","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Susanoo's Wings","id":"rbxassetid://82821424093556","speed":1,"length":3.3333332538604736,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Tanjiro's Cloak","id":"rbxassetid://97772927007851","speed":0.2,"length":0.666666687,"priority":"Core","evidence":"previously_observed","looped":true},{"accessory":"Three Tailed Beast","id":"rbxassetid://114795341988504","speed":1,"length":4,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Ulquiorra's Cloak","id":"rbxassetid://16862772341","speed":0.200000003,"length":0.666666687,"priority":"Idle","evidence":"previously_observed","looped":true},{"accessory":"Ulquiorra's Wings","id":"rbxassetid://16860777320","speed":1,"length":3.6666667461395264,"priority":"Core","evidence":"playing_track","looped":true},{"accessory":"Vampiric Wings","id":"rbxassetid://73116358266724","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true},{"accessory":"Yhwach's Cloak","id":"rbxassetid://135954223652129","speed":1,"length":3,"priority":"Action","evidence":"playing_track","looped":true}]]===]) local mountRows=HttpService:JSONDecode([===[[{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Altar Chains","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Angel's Halo","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[0,1.0099875926971436,-0.030823320150375366,-1,0,0,0,0.9848124980926514,-0.17362114787101746,0,-0.17362114787101746,-0.9848126173019409],"size":[2,1,1],"rootSize":[2.2043423652648926,0.09829235076904297,1.5279052257537842],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1,0.14499999582767487,-1,0,0,0,0.9848124980926514,-0.17362114787101746,0,-0.17362114787101746,-0.9848126173019409],"bindCF":[0,1.0099875926971436,-0.030823320150375366,-1,0,0,0,0.9848124980926514,-0.17362114787101746,0,-0.17362114787101746,-0.9848126173019409],"modelRootCF":[-0.000003814697265625,1.0099879503250122,-0.03082275390625,-1.0000001192092896,-7.450580596923828e-9,-4.470348358154297e-8,-3.725290298461914e-9,0.9848125576972961,-0.17362113296985626,-2.9802322387695312e-8,-0.17362119257450104,-0.9848129153251648],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[2.2043423652648926,0.09829235076904297,1.5279052257537842]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.9980006217956543,0.015995025634765625,1,4.656612873077393e-10,-7.450580596923828e-9,4.656612873077393e-10,1,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.997999906539917,0.0159912109375,1.0000001192092896,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,0.9999999403953552,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.997999668121338,0.0160064697265625,0.9999999403953552,9.313225746154785e-10,-7.450580596923828e-9,9.313225746154785e-10,1,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.998000144958496,0.0160064697265625,1,-7.450580596923828e-9,-2.9802322387695312e-8,-7.450580596923828e-9,1,0,-2.9802322387695312e-8,0,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.998000144958496,0.01599884033203125,1.0000001192092896,-2.3283064365386963e-10,-7.450580596923828e-9,-2.3283064365386963e-10,1.0000001192092896,0,-7.450580596923828e-9,0,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000019073486328125,-3.997999906539917,0.0160064697265625,1.0000001192092896,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,1.0000001192092896,-2.3283064365386963e-10,2.9802322387695312e-8,-2.3283064365386963e-10,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.998000383377075,0.01599884033203125,1,-4.656612873077393e-10,0,-4.656612873077393e-10,1,3.725290298461914e-9,0,3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.998000144958496,0.01601409912109375,1.0000001192092896,-7.450580596923828e-9,-8.940696716308594e-8,-7.450580596923828e-9,1,-3.725290298461914e-9,-8.940696716308594e-8,-3.725290298461914e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.997999668121338,0.0160064697265625,1,9.313225746154785e-10,0,9.313225746154785e-10,0.9999999403953552,1.862645149230957e-9,0,1.862645149230957e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-3.997999906539917,0.015995025634765625,0.9999999403953552,-6.984919309616089e-10,0,-6.984919309616089e-10,1,3.725290298461914e-9,0,3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.9979987144470215,0.0160064697265625,1,-1.4901161193847656e-8,5.960464477539063e-8,-1.4901161193847656e-8,1,-2.9802322387695312e-8,5.960464477539063e-8,-2.9802322387695312e-8,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.997999429702759,0.016002655029296875,1,9.313225746154785e-10,-7.450580596923828e-9,9.313225746154785e-10,0.9999998807907104,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.998000144958496,0.0159912109375,1,0,0,0,1,2.561137080192566e-9,0,2.561137080192566e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-3.9979984760284424,0.0160064697265625,0.9999998807907104,0,-1.1920928955078125e-7,0,0.9999997019767761,0,-1.1920928955078125e-7,0,0.9999997019767761],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.440000057220459,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.000030517578125,-3.9979991912841797,0.016000747680664062,1,-2.3283064365386963e-10,0,-2.3283064365386963e-10,0.9999998807907104,0,0,0,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Angel's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"size":[2,1.5200001001358032,1.0000003576278687],"rootSize":[2.499999761581421,2.499999761581421,1.2499998807907104],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3.997999906539917,-0.01600000075995922,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3.997999906539917,0.01600000075995922,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.997999906539917,0.01599884033203125,0.9999999403953552,4.656612873077393e-10,0,4.656612873077393e-10,0.9999999403953552,0,0,0,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2.499999761581421,2.499999761581421,1.2499998807907104]},{"accessory":"Ape Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"MeshPart:Cube.012|MeshPart:Cube.012","attachedPart":"Cube.012","cf":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.35999995470046997,1.0000001192092896],"rootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-2.549999952316284,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,2.5500030517578125,0.9999999403953552,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,0.9999999403953552,0,2.9802322387695312e-8,0,0.9999998807907104],"modelRoot":"MeshPart:Cube.012|MeshPart:Cube.012","modelRootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828]},{"accessory":"Ape Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"MeshPart:Cube.012|MeshPart:Cube.012","attachedPart":"Cube.012","cf":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"size":[1.999999761581421,0.3999999761581421,1.0000001192092896],"rootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-2.549999952316284,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.384185791015625e-7,2.549999237060547,0.9999999403953552,-1.1641532182693481e-10,3.725290298461914e-9,-1.1641532182693481e-10,1,0,3.725290298461914e-9,0,1],"modelRoot":"MeshPart:Cube.012|MeshPart:Cube.012","modelRootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828]},{"accessory":"Ape Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"MeshPart:Cube.012|MeshPart:Cube.012","attachedPart":"Cube.012","cf":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.41999995708465576,1.0000001192092896],"rootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-2.549999952316284,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.384185791015625e-7,2.5500030517578125,1,-3.725290298461914e-9,0,-3.725290298461914e-9,1,0,0,0,1],"modelRoot":"MeshPart:Cube.012|MeshPart:Cube.012","modelRootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828]},{"accessory":"Ape Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"MeshPart:Cube.012|MeshPart:Cube.012","attachedPart":"Cube.012","cf":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"size":[1.799999713897705,0.37999996542930603,1.0000001192092896],"rootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-2.549999952316284,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,2.384185791015625e-7,2.5499954223632812,1,2.3283064365386963e-10,-3.725290298461914e-9,2.3283064365386963e-10,1,0,-3.725290298461914e-9,0,1],"modelRoot":"MeshPart:Cube.012|MeshPart:Cube.012","modelRootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828]},{"accessory":"Ape Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"MeshPart:Cube.012|MeshPart:Cube.012","attachedPart":"Cube.012","cf":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"size":[1.6999998092651367,0.3999999761581421,1.0000001192092896],"rootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-2.549999952316284,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,2.549999952316284,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.1920928955078125e-7,2.5499954223632812,0.9999998807907104,3.725290298461914e-9,-2.9802322387695312e-8,3.725290298461914e-9,1.0000001192092896,7.450580596923828e-9,-2.9802322387695312e-8,7.450580596923828e-9,0.9999999403953552],"modelRoot":"MeshPart:Cube.012|MeshPart:Cube.012","modelRootSize":[0.3120839595794678,0.31208157539367676,4.192768096923828]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.072998046875,0.8050000667572021,0.9040069580078125,1,-1.862645149230957e-9,-5.960464477539063e-8,-1.862645149230957e-9,1,-2.7939677238464355e-9,-5.960464477539063e-8,-2.7939677238464355e-9,0.9999998807907104],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.07300567626953125,0.8050001263618469,0.9039993286132812,1,-7.450580596923828e-9,-2.9802322387695312e-8,-7.450580596923828e-9,1,-9.313225746154785e-9,-2.9802322387695312e-8,-9.313225746154785e-9,1],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.072998046875,0.8050003051757812,0.9040069580078125,1.0000001192092896,3.4924596548080444e-9,-2.9802322387695312e-8,3.4924596548080444e-9,1,1.6152625903487206e-9,-2.9802322387695312e-8,1.6152625903487206e-9,0.9999998807907104],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.072998046875,0.804999828338623,0.9039993286132812,1,1.3969838619232178e-9,-2.9802322387695312e-8,1.3969838619232178e-9,1,-4.6566128730773926e-9,-2.9802322387695312e-8,-4.6566128730773926e-9,1],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.07300567626953125,0.8050000667572021,0.9039993286132812,1,-2.3283064365386963e-9,-2.9802322387695312e-8,-2.3283064365386963e-9,1,-5.587935447692871e-9,-2.9802322387695312e-8,-5.587935447692871e-9,0.9999998807907104],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Atomic Bomb","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:nuke.005|MeshPart:nuke.005","attachedPart":"nuke.005","cf":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[2.312875986099243,3.558939218521118,3.47098970413208],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0729999989271164,-0.8050000071525574,-0.9039999842643738,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0729999989271164,0.8050000071525574,0.9039999842643738,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0730133056640625,0.804999828338623,0.9039993286132812,0.9999998807907104,0,-2.9802322387695312e-8,0,1,-9.313225746154785e-10,-2.9802322387695312e-8,-9.313225746154785e-10,1],"modelRoot":"MeshPart:nuke.005|MeshPart:nuke.005","modelRootSize":[2.312875986099243,3.558939218521118,3.47098970413208]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0070037841796875,0.5719996690750122,1.8499984741210938,1,4.656612873077393e-10,-7.450580596923828e-9,4.656612873077393e-10,1,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0070037841796875,0.5720005035400391,1.8499755859375,1,-3.725290298461914e-9,1.4901161193847656e-8,-3.725290298461914e-9,1,-4.3655745685100555e-9,1.4901161193847656e-8,-4.3655745685100555e-9,1.0000001192092896],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0070037841796875,0.5719985961914062,1.8500022888183594,0.9999998807907104,1.862645149230957e-9,0,1.862645149230957e-9,1,3.725290298461914e-9,0,3.725290298461914e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.006988525390625,0.57200026512146,1.8499984741210938,1,5.587935447692871e-9,-5.960464477539063e-8,5.587935447692871e-9,1,-1.4901161193847656e-8,-5.960464477539063e-8,-1.4901161193847656e-8,0.9999998807907104],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00701904296875,0.5719999074935913,1.850006103515625,1.0000001192092896,-5.587935447692871e-9,-5.960464477539063e-8,-5.587935447692871e-9,1,-1.1175870895385742e-8,-5.960464477539063e-8,-1.1175870895385742e-8,0.9999998807907104],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Bambietta's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[16.238771438598633,4.480216026306152,3.052381992340088],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.007000000216066837,-0.5720000267028809,-1.850000023841858,1,0,0,0,1,0,0,0,1],"bindCF":[-0.007000000216066837,0.5720000267028809,1.850000023841858,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0070037841796875,0.5720000267028809,1.8500137329101562,1.0000001192092896,5.587935447692871e-9,0,5.587935447692871e-9,1,6.51925802230835e-9,0,6.51925802230835e-9,0.9999998807907104],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[16.238771438598633,4.480216026306152,3.052381992340088]},{"accessory":"Baseball Cap","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.028|MeshPart:Circle.028","attachedPart":"Circle.028","cf":[0,0.6320000290870667,-0.17100000381469727,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.3297920227050781,0.7199668884277344,1.6859233379364014],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.6320000290870667,0.17100000381469727,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.6320000290870667,-0.17100000381469727,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.6319997310638428,-0.17099761962890625,0.9999998211860657,-4.802132025361061e-9,-5.21540641784668e-8,-4.802132025361061e-9,0.9999999403953552,-4.190951585769653e-9,-5.21540641784668e-8,-4.190951585769653e-9,0.9999998807907104],"modelRoot":"MeshPart:Circle.028|MeshPart:Circle.028","modelRootSize":[1.3297920227050781,0.7199668884277344,1.6859233379364014]},{"accessory":"Bearer of Worlds","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[0,0.6000000238418579,0.9139999747276306,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.2054256200790405,1.53070068359375,0.017693400382995605],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.6000000238418579,-0.9139999747276306,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.6000000238418579,0.9139999747276306,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0505523681640625,-4.167243003845215,0.0829010009765625,0.9954266548156738,0.007303398102521896,-0.09524986147880554,-0.011575739830732346,0.9989477396011353,-0.04437903314828873,0.09482547640800476,0.04527862370014191,0.9944638013839722],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Bearer of Worlds","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.9000000953674316,0.25,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.9000000953674316,-0.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.9000000953674316,0.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.000003814697265625,-2.9000000953674316,0.25000762939453125,1,9.313225746154785e-10,-2.9802322387695312e-8,9.313225746154785e-10,1,-8.847564458847046e-9,-2.9802322387695312e-8,-8.847564458847046e-9,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Berserker's Mane","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.6627960205078125,0.20440673828125,0.9999997615814209,-3.725290298461914e-9,2.9802322387695312e-8,-3.725290298461914e-9,1.0000001192092896,5.587935447692871e-9,2.9802322387695312e-8,5.587935447692871e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Model:Berserker's Mane/Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Berserker's Mane","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-2.6627957820892334,0.20441055297851562,1.0000001192092896,4.656612873077393e-10,0,4.656612873077393e-10,0.9999999403953552,0,0,0,1],"modelRoot":"Part:RootPart|Model:Berserker's Mane/Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Berserker's Mane","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,-2.6627964973449707,0.20441055297851562,1.0000001192092896,-2.3283064365386963e-10,-1.4901161193847656e-8,-2.3283064365386963e-10,1,0,-1.4901161193847656e-8,0,1],"modelRoot":"Part:RootPart|Model:Berserker's Mane/Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Berserker's Mane","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.6627957820892334,0.20441436767578125,1,4.656612873077393e-10,2.9802322387695312e-8,4.656612873077393e-10,1,-9.313225746154785e-10,2.9802322387695312e-8,-9.313225746154785e-10,0.9999998807907104],"modelRoot":"Part:RootPart|Model:Berserker's Mane/Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Berserker's Mane","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-2.6627960205078125,0.20441055297851562,1,-6.984919309616089e-10,0,-6.984919309616089e-10,1,3.725290298461914e-9,0,3.725290298461914e-9,0.9999998211860657],"modelRoot":"Part:RootPart|Model:Berserker's Mane/Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.200000286102295,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.260000228881836,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Bladed Gauntlets","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.1400002241134644,1],"rootSize":[0.9999997615814209,1.200000286102295,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.5499999523162842,-0.02500009536743164,1.0000001192092896,-3.4924596548080444e-10,-7.450580596923828e-9,-3.4924596548080444e-10,1.0000001192092896,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.5499998331069946,-0.024993896484375,0.9999998807907104,4.656612873077393e-10,0,4.656612873077393e-10,1,3.725290298461914e-9,0,3.725290298461914e-9,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.5499997138977051,-0.024999618530273438,0.9999999403953552,1.9208528101444244e-9,-2.60770320892334e-8,1.9208528101444244e-9,0.999999463558197,3.725290298461914e-9,-2.60770320892334e-8,3.725290298461914e-9,0.999999463558197],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.5499998331069946,-0.024997711181640625,1,4.656612873077393e-10,-7.450580596923828e-9,4.656612873077393e-10,1,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.5500001907348633,-0.024997711181640625,1,4.656612873077393e-10,-1.4901161193847656e-8,4.656612873077393e-10,1.0000001192092896,1.1175870895385742e-8,-1.4901161193847656e-8,1.1175870895385742e-8,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Blood Vial","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.02500000037252903,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.02500000037252903,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.5499999523162842,-0.02500152587890625,0.9999999403953552,-9.313225746154785e-10,7.450580596923828e-9,-9.313225746154785e-10,1.0000001192092896,0,7.450580596923828e-9,0,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2255220413208008,0.6053857803344727,1.0709505081176758]},{"accessory":"Bowler Hat (Black)","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[-0.004000000189989805,0.6000000238418579,-0.026000000536441803,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[1.4573746919631958,0.7932396531105042,1.7544655799865723],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.004000000189989805,-0.6000000238418579,-0.026000000536441803,-1,0,0,0,1,0,0,0,-1],"bindCF":[-0.004000000189989805,0.6000000238418579,-0.026000000536441803,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[-0.0040130615234375,0.5999999046325684,-0.0260009765625,-0.9999999403953552,5.820766091346741e-10,0,-5.820766091346741e-10,1,-7.450580596923828e-9,0,7.450580596923828e-9,-1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.4573746919631958,0.7932396531105042,1.7544655799865723]},{"accessory":"Bunny Ears","category":"Accessories","rig":"R15","body":"Head","root":"Part:Fake_Head|Part:Fake_Head","attachedPart":"Fake_Head","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2,1,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999999403953552,-5.296897143125534e-9,-5.587935447692871e-8,-5.296897143125534e-9,1.0000001192092896,-7.450580596923828e-9,-5.587935447692871e-8,-7.450580596923828e-9,0.9999998211860657],"modelRoot":"Part:Fake_Head|Part:Fake_Head","modelRootSize":[2,1,1]},{"accessory":"Bunny Girl's Ears","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane.074|MeshPart:Plane.074","attachedPart":"Plane.074","cf":[0.028999999165534973,0.9470000267028809,-0.35100001096725464,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.3329391479492188,2.00479793548584,0.9159971475601196],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.028999999165534973,-0.9470000267028809,0.35100001096725464,1,0,0,0,1,0,0,0,1],"bindCF":[0.028999999165534973,0.9470000267028809,-0.35100001096725464,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.028995513916015625,0.9469995498657227,-0.3509979248046875,1.0000001192092896,-3.725290298461914e-9,2.9802322387695312e-8,-3.725290298461914e-9,1.0000001192092896,2.7939677238464355e-9,2.9802322387695312e-8,2.7939677238464355e-9,1],"modelRoot":"MeshPart:Plane.074|MeshPart:Plane.074","modelRootSize":[1.3329391479492188,2.00479793548584,0.9159971475601196]},{"accessory":"Cap ‘n’ Bells","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.002|MeshPart:Circle.002","attachedPart":"Circle.002","cf":[-0.003000000026077032,0.5569999814033508,0.03799999877810478,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[4.335152626037598,1.6208624839782715,1.4138786792755127],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.003000000026077032,-0.5569999814033508,-0.03799999877810478,1,0,0,0,1,0,0,0,1],"bindCF":[-0.003000000026077032,0.5569999814033508,0.03799999877810478,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00299072265625,0.556999921798706,0.037998199462890625,1,-6.984919309616089e-10,6.332993507385254e-8,-6.984919309616089e-10,1.0000001192092896,1.862645149230957e-9,6.332993507385254e-8,1.862645149230957e-9,0.9999998807907104],"modelRoot":"MeshPart:Circle.002|MeshPart:Circle.002","modelRootSize":[4.335152626037598,1.6208624839782715,1.4138786792755127]},{"accessory":"Cat Ears","category":"Accessories","rig":"R15","body":"Head","root":"Part:Inner|Part:Inner","attachedPart":"Inner","cf":[-0.0020000000949949026,0.6499999761581421,-0.004000000189989805,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1,1,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0020000000949949026,-0.6499999761581421,0.004000000189989805,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0020000000949949026,0.6499999761581421,-0.004000000189989805,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00200653076171875,0.6500015258789062,-0.003997802734375,0.9999998807907104,1.4901161193847656e-8,-4.470348358154297e-8,1.4901161193847656e-8,1,0,-4.470348358154297e-8,0,1],"modelRoot":"Part:Inner|Part:Inner","modelRootSize":[1,1,1]},{"accessory":"Chainsaw Puppy","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.013|MeshPart:Circle.013","attachedPart":"Circle.013","cf":[0.004976313561201096,1.051177978515625,-0.05000000074505806,0.9986317753791809,0.05229324474930763,0,-0.05229324474930763,0.9986317753791809,0,0,0,1],"size":[2,1,1],"rootSize":[1.0753690004348755,1.2698562145233154,1.9742039442062378],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.05000000074505806,-1.0499999523162842,0.05000000074505806,0.9986317753791809,-0.05229324474930763,0,0.05229324474930763,0.9986317753791809,0,0,0,1],"bindCF":[0.004976313561201096,1.051177978515625,-0.05000000074505806,0.9986317753791809,0.05229324474930763,0,-0.05229324474930763,0.9986317753791809,0,0,0,1],"modelRootCF":[0.004974365234375,1.051177740097046,-0.049999237060546875,0.9986318349838257,0.05229324847459793,2.9802322387695312e-8,-0.05229324847459793,0.9986318349838257,6.752088665962219e-9,2.60770320892334e-8,8.381903171539307e-9,1.0000001192092896],"modelRoot":"MeshPart:Circle.013|MeshPart:Circle.013","modelRootSize":[1.0753690004348755,1.2698562145233154,1.9742039442062378]},{"accessory":"Cleaning Mask","category":"Accessories","rig":"R15","body":"Head","root":"Part:Head|Part:Head","attachedPart":"Head","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2,1,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,2.0489096641540527e-8,-2.9802322387695312e-8,2.0489096641540527e-8,1,1.4901161193847656e-8,-2.9802322387695312e-8,1.4901161193847656e-8,0.9999998807907104],"modelRoot":"Part:Head|Part:Head","modelRootSize":[2,1,1]},{"accessory":"Conical Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.844407320022583,1.7456910610198975,2.844407320022583],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.8500006198883057,-0.0000019073486328125,0.9999998807907104,-1.1175870895385742e-8,-1.1175870895385742e-8,-1.1175870895385742e-8,1.000000238418579,0,-1.1175870895385742e-8,0,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.844407320022583,1.7456910610198975,2.844407320022583]},{"accessory":"Cookie","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.22499999403953552,-0.800000011920929,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.6961587071418762,0.16874288022518158,0.6961594820022583],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.22499999403953552,0.800000011920929,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.22499999403953552,-0.800000011920929,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-0.22499975562095642,-0.7999992370605469,1,4.6566128730773926e-9,5.21540641784668e-8,4.6566128730773926e-9,1,-5.587935447692871e-9,5.21540641784668e-8,-5.587935447692871e-9,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[0.6961587071418762,0.16874288022518158,0.6961594820022583]},{"accessory":"Cursed Markings","category":"Accessories","rig":"R15","body":"Head","root":"Part:Inner|Part:Inner","attachedPart":"Inner","cf":[0,0,-0.4691999852657318,0,0,-1,0,1,0,1,0,0],"size":[2,1,1],"rootSize":[0.9200000166893005,0.9200000166893005,0.9200000166893005],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.4691999852657318,0,0,0,0,1,0,1,0,-1,0,0],"bindCF":[0,0,-0.4691999852657318,0,0,-1,0,1,0,1,0,0],"modelRootCF":[0,-2.384185791015625e-7,-0.4691963195800781,0,-1.862645149230957e-9,-0.9999997615814209,0,1.0000001192092896,1.862645149230957e-9,1.0000001192092896,0,0],"modelRoot":"Part:Inner|Part:Inner","modelRootSize":[0.9200000166893005,0.9200000166893005,0.9200000166893005]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.2750000953674316,-0.00000762939453125,1.0000001192092896,0,0,0,1,7.450580596923828e-9,0,7.450580596923828e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.999999761581421,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.2750003337860107,0,0.9999998211860657,0,0,0,1,-1.673470251262188e-10,0,-1.673470251262188e-10,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.799999713897705,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.2749996185302734,-0.0000152587890625,1.0000001192092896,-4.656612873077393e-10,-1.862645149230957e-9,-4.656612873077393e-10,0.9999999403953552,4.5656634029001e-10,-1.862645149230957e-9,4.5656634029001e-10,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.35999995470046997,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,-2.2750000953674316,0,1.0000001192092896,-1.3969838619232178e-9,5.960464477539063e-8,-1.3969838619232178e-9,0.9999999403953552,0,5.960464477539063e-8,0,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.6999998092651367,0.35999995470046997,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.2750000953674316,0,1,-2.3283064365386963e-10,-3.725290298461914e-9,-2.3283064365386963e-10,0.9999999403953552,1.862645149230957e-9,-3.725290298461914e-9,1.862645149230957e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.6999998092651367,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.2750000953674316,0,1,1.862645149230957e-9,0,1.862645149230957e-9,0.9999999403953552,3.725290298461914e-9,0,3.725290298461914e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Delta's Tail","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"size":[1.899999737739563,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.2750000953674316,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.274998664855957,4.76837158203125e-7,0.9999999403953552,-1.0186340659856796e-9,-7.450580596923828e-9,-1.0186340659856796e-9,0.9999995231628418,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,0.9999995231628418],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200000762939453,1.2050933837890625,0.9848124980926514,-9.313225746154785e-9,0.17362114787101746,-5.587935447692871e-9,1,-3.725290298461914e-9,-0.17362111806869507,-3.725290298461914e-9,0.9848123788833618],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.419999599456787,1.2050933837890625,0.9848126769065857,-4.656612873077393e-10,0.17362117767333984,1.3969838619232178e-9,1,-7.450580596923828e-9,-0.17362117767333984,-7.450580596923828e-9,0.9848126173019409],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200000762939453,1.2050933837890625,0.9848125576972961,3.725290298461914e-9,0.17362117767333984,3.725290298461914e-9,1.0000001192092896,-1.4901161193847656e-8,-0.17362111806869507,-1.1175870895385742e-8,0.9848125576972961],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200005531311035,1.2051010131835938,0.9848124980926514,7.450580596923828e-9,0.17362120747566223,0,1,0,-0.17362114787101746,-1.4901161193847656e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4199998378753662,1.2050933837890625,0.9848125576972961,9.313225746154785e-10,0.17362114787101746,0,1,7.450580596923828e-9,-0.17362116277217865,0,0.9848125576972961],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128471374511719,1.4200003147125244,1.2050933837890625,0.9848125576972961,1.862645149230957e-9,0.17362111806869507,0,1.0000001192092896,7.450580596923828e-9,-0.17362120747566223,7.450580596923828e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128456115722656,1.4200000762939453,1.205078125,0.9848124384880066,1.862645149230957e-9,0.17362117767333984,3.725290298461914e-9,1.0000001192092896,-1.862645149230957e-8,-0.17362111806869507,-1.862645149230957e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.1284637451171875,1.4199998378753662,1.205078125,0.9848124980926514,-1.1641532182693481e-9,0.17362117767333984,-2.0954757928848267e-9,0.9999998211860657,1.862645149230957e-9,-0.17362108826637268,2.3283064365386963e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.1284637451171875,1.4199997186660767,1.2050933837890625,0.9848125576972961,-2.3283064365386963e-10,0.17362116277217865,-9.313225746154785e-10,1,-3.725290298461914e-9,-0.17362114787101746,0,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200003147125244,1.2050933837890625,0.9848124980926514,0,0.17362113296985626,-4.656612873077393e-10,1,7.450580596923828e-9,-0.17362116277217865,3.725290298461914e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128471374511719,1.4200010299682617,1.2050933837890625,0.9848123788833618,9.313225746154785e-10,0.17362111806869507,-2.3283064365386963e-9,1,1.0943040251731873e-8,-0.17362117767333984,6.868503987789154e-9,0.9848124384880066],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.1284637451171875,1.4199998378753662,1.2050933837890625,0.9848125576972961,-9.313225746154785e-10,0.17362108826637268,1.862645149230957e-9,1,-9.313225746154785e-9,-0.17362117767333984,-8.381903171539307e-9,0.9848124384880066],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.440000057220459,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128486633300781,1.4199998378753662,1.2050933837890625,0.9848124980926514,2.3283064365386963e-9,0.17362114787101746,2.7939677238464355e-9,0.9999999403953552,-2.7939677238464355e-9,-0.17362120747566223,-2.7939677238464355e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200003147125244,1.2050933837890625,0.9848124980926514,-5.587935447692871e-9,0.173621267080307,-5.587935447692871e-9,1,0,-0.17362111806869507,1.862645149230957e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128456115722656,1.4199999570846558,1.2050933837890625,0.9848126173019409,5.587935447692871e-9,0.1736210584640503,9.313225746154785e-9,0.9999998807907104,-1.1175870895385742e-8,-0.17362123727798462,-1.1175870895385742e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.128471374511719,1.4199997186660767,1.2050933837890625,0.9848124384880066,-7.450580596923828e-9,0.17362117767333984,-1.1175870895385742e-8,1,1.1175870895385742e-8,-0.1736210584640503,1.1175870895385742e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.5200001001358032,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.12847900390625,1.4200005531311035,1.2050952911376953,0.9848124384880066,4.656612873077393e-10,0.17362114787101746,0,1.0000001192092896,0,-0.17362117767333984,-3.725290298461914e-9,0.9848126769065857],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Devil's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.6000001430511475,1.0000003576278687],"rootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[4.275000095367432,-1.4199999570846558,-0.4699999988079071,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"bindCF":[-4.128471374511719,1.4199999570846558,1.2050923109054565,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"modelRootCF":[-4.1284637451171875,1.4200000762939453,1.2050933837890625,0.9848125576972961,-2.7939677238464355e-9,0.17362117767333984,-3.259629011154175e-9,1.0000001192092896,-1.862645149230957e-9,-0.1736210584640503,-1.862645149230957e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[8.08917236328125,3.3377134799957275,0.10999999940395355]},{"accessory":"Drippy Glasses","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.15000000596046448,-0.5,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.6133394241333008,0.6133909225463867,0.22575977444648743],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.15000000596046448,0.5,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.15000000596046448,-0.5,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.15000057220458984,-0.5,1.000000238418579,-1.0244548320770264e-8,7.82310962677002e-8,-1.0244548320770264e-8,1,1.4901161193847656e-8,7.82310962677002e-8,1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.6133394241333008,0.6133909225463867,0.22575977444648743]},{"accessory":"Elf Ears","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Cube.060|MeshPart:Cube.060","attachedPart":"Cube.060","cf":[-0.014999999664723873,-0.07100000232458115,0.14399999380111694,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.550464391708374,0.8577291965484619,0.5799044370651245],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.014999999664723873,0.07100000232458115,-0.14399999380111694,1,0,0,0,1,0,0,0,1],"bindCF":[-0.014999999664723873,-0.07100000232458115,0.14399999380111694,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.014984130859375,-0.0709996223449707,0.14400100708007812,1,6.984919309616089e-10,-9.313225746154785e-9,6.984919309616089e-10,0.9999998211860657,-1.4901161193847656e-8,-9.313225746154785e-9,-1.4901161193847656e-8,1],"modelRoot":"MeshPart:Cube.060|MeshPart:Cube.060","modelRootSize":[1.550464391708374,0.8577291965484619,0.5799044370651245]},{"accessory":"Gnome's Head","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Sphere.010|MeshPart:Sphere.010","attachedPart":"Sphere.010","cf":[0,0.14000000059604645,-0.09099999815225601,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.9671707153320312,3.19156551361084,1.7766625881195068],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.14000000059604645,0.09099999815225601,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.14000000059604645,-0.09099999815225601,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.1400003433227539,-0.09099960327148438,1.0000001192092896,5.587935447692871e-9,4.470348358154297e-8,5.587935447692871e-9,0.9999999403953552,7.450580596923828e-9,4.470348358154297e-8,7.450580596923828e-9,1.0000001192092896],"modelRoot":"MeshPart:Sphere.010|MeshPart:Sphere.010","modelRootSize":[1.9671707153320312,3.19156551361084,1.7766625881195068]},{"accessory":"Gojo's Blindfold","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.15639999508857727,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.152958631515503,0.335329532623291,1.1559425592422485],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.15639999508857727,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.15639999508857727,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,0.15640082955360413,0,1.0000001192092896,3.725290298461914e-9,2.9802322387695312e-8,3.725290298461914e-9,1,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,1.000000238418579],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.152958631515503,0.335329532623291,1.1559425592422485]},{"accessory":"Gojo's Glasses","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.04600000008940697,-0.574999988079071,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.8099351525306702,0.3261626362800598,0.002540400018915534],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.04600000008940697,0.574999988079071,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.04600000008940697,-0.574999988079071,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.04599952697753906,-0.5749969482421875,1,-3.725290298461914e-9,3.725290298461914e-8,-3.725290298461914e-9,0.9999999403953552,0,3.725290298461914e-8,0,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[0.8099351525306702,0.3261626362800598,0.002540400018915534]},{"accessory":"Green Aura with Flies","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.4000003337860107,0.9999999403953552],"rootSize":[1.1406606435775757,0.8528386950492859,1.1406608819961548],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.3466415405273438,0.07350540161132812,-0.0240936279296875,0.9862064123153687,-0.15832267701625824,-0.04828125238418579,0.14421719312667847,0.9650585651397705,-0.21877677738666534,0.08123153448104858,0.20879602432250977,0.9745796918869019],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2.400794506072998,1.9959205389022827,1.2855292558670044]},{"accessory":"Green Aura with Flies","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"size":[0.849999725818634,1.4000003337860107,0.9999999403953552],"rootSize":[1.1406606435775757,0.8528386950492859,1.1406608819961548],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.3081817626953125,0.06602668762207031,0.2746124267578125,0.9529014825820923,0.15515166521072388,0.2605893611907959,-0.14270269870758057,0.9875522255897522,-0.0661531463265419,-0.26760950684547424,0.025850631296634674,0.963180661201477],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2.400794506072998,1.9959205389022827,1.2855292558670044]},{"accessory":"Green Aura with Flies","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,-0.10000000149011612,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2.400794506072998,1.9959205389022827,1.2855292558670044],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.10000000149011612,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.10000000149011612,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.10000014305114746,0,1.0000001192092896,1.862645149230957e-9,0,1.862645149230957e-9,0.9999998807907104,1.862645149230957e-9,0,1.862645149230957e-9,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2.400794506072998,1.9959205389022827,1.2855292558670044]},{"accessory":"Grimmjow's Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0.3100000023841858,-0.30000001192092896,-0.2800000011920929,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.6927580833435059,0.816333532333374,0.6602119207382202],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.3100000023841858,0.30000001192092896,0.2800000011920929,1,0,0,0,1,0,0,0,1],"bindCF":[0.3100000023841858,-0.30000001192092896,-0.2800000011920929,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.30999755859375,-0.30000001192092896,-0.2800025939941406,1,-8.32369551062584e-9,2.2351741790771484e-8,-8.32369551062584e-9,1.0000001192092896,0,2.2351741790771484e-8,0,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[0.6927580833435059,0.816333532333374,0.6602119207382202]},{"accessory":"Gunbai","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.005|MeshPart:Cube.005","attachedPart":"Cube.005","cf":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.09000000357627869,0.41999998688697815,-0.5899999737739563,-0.8660074472427368,0.5000314116477966,0,-0.5000314116477966,-0.8660074472427368,0,0,0,1],"bindCF":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"modelRootCF":[0.2879486083984375,0.31872010231018066,0.5900039672851562,-0.8660075068473816,-0.5000314712524414,-5.960464477539063e-8,0.5000312924385071,-0.8660073280334473,-4.6566128730773926e-9,2.9802322387695312e-8,2.9802322387695312e-8,0.9999998807907104],"modelRoot":"MeshPart:Cube.005|MeshPart:Cube.005","modelRootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466]},{"accessory":"Gunbai","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.005|MeshPart:Cube.005","attachedPart":"Cube.005","cf":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.09000000357627869,0.41999998688697815,-0.5899999737739563,-0.8660074472427368,0.5000314116477966,0,-0.5000314116477966,-0.8660074472427368,0,0,0,1],"bindCF":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"modelRootCF":[0.2879638671875,0.31872034072875977,0.5900020599365234,-0.8660074472427368,-0.5000314116477966,1.4901161193847656e-8,0.5000314712524414,-0.8660075068473816,0,-2.2351741790771484e-8,-1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:Cube.005|MeshPart:Cube.005","modelRootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466]},{"accessory":"Gunbai","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.005|MeshPart:Cube.005","attachedPart":"Cube.005","cf":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.09000000357627869,0.41999998688697815,-0.5899999737739563,-0.8660074472427368,0.5000314116477966,0,-0.5000314116477966,-0.8660074472427368,0,0,0,1],"bindCF":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"modelRootCF":[0.2879638671875,0.31872034072875977,0.5900001525878906,-0.8660075068473816,-0.5000314712524414,-1.4901161193847656e-8,0.5000314116477966,-0.866007387638092,0,1.4901161193847656e-8,5.122274160385132e-9,0.9999998211860657],"modelRoot":"MeshPart:Cube.005|MeshPart:Cube.005","modelRootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466]},{"accessory":"Gunbai","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.005|MeshPart:Cube.005","attachedPart":"Cube.005","cf":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.09000000357627869,0.41999998688697815,-0.5899999737739563,-0.8660074472427368,0.5000314116477966,0,-0.5000314116477966,-0.8660074472427368,0,0,0,1],"bindCF":[0.28795385360717773,0.3187203109264374,0.5899999737739563,-0.8660074472427368,-0.5000314116477966,0,0.5000314116477966,-0.8660074472427368,0,0,0,1],"modelRootCF":[0.2879638671875,0.3187199831008911,0.5900001525878906,-0.8660073280334473,-0.5000313520431519,7.450580596923828e-9,0.5000314116477966,-0.8660075068473816,0,-7.450580596923828e-9,-4.6566128730773926e-9,0.9999998807907104],"modelRoot":"MeshPart:Cube.005|MeshPart:Cube.005","modelRootSize":[2.210306167602539,5.6526689529418945,0.2643786668777466]},{"accessory":"Hardened Shield","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.019999999552965164,0.10000000149011612,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"bindCF":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"modelRootCF":[-0.0452117919921875,-0.09141707420349121,0.7000007629394531,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659295082092285,3.725290298461914e-9,7.450580596923828e-9,-7.450580596923828e-9,-0.9999999403953552],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865]},{"accessory":"Hardened Shield","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.019999999552965164,0.10000000149011612,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"bindCF":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"modelRootCF":[-0.045196533203125,-0.09141731262207031,0.7000007629394531,-0.9659296274185181,0.2588047683238983,7.450580596923828e-9,0.2588047683238983,0.9659295678138733,0,7.450580596923828e-9,-1.862645149230957e-9,-0.9999998807907104],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865]},{"accessory":"Hardened Shield","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.003|MeshPart:Plane.003","attachedPart":"Plane.003","cf":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.019999999552965164,0.10000000149011612,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"bindCF":[-0.04519907385110855,-0.0914168655872345,0.699999988079071,-0.9659297466278076,0.2588047981262207,0,0.2588047981262207,0.9659296274185181,0,0,0,-1],"modelRootCF":[-0.045196533203125,-0.09141695499420166,0.7000045776367188,-0.9659297466278076,0.2588047981262207,-5.960464477539063e-8,0.2588047981262207,0.9659296870231628,-3.725290298461914e-9,-8.940696716308594e-8,2.2351741790771484e-8,-1],"modelRoot":"MeshPart:Plane.003|MeshPart:Plane.003","modelRootSize":[2.2173407077789307,2.889836072921753,0.7984694838523865]},{"accessory":"Headband","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.28999999165534973,0,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[1.2973566055297852,0.24762678146362305,1.276139736175537],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.28999999165534973,0,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.28999999165534973,0,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[-0.0000152587890625,0.28999972343444824,-0.000003814697265625,-0.9999999403953552,0,1.862645149230957e-9,0,1,7.450580596923828e-9,1.862645149230957e-9,-7.450580596923828e-9,-1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2973566055297852,0.24762678146362305,1.276139736175537]},{"accessory":"Icefall Halo","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.006|MeshPart:Circle.006","attachedPart":"Circle.006","cf":[0,0.8108044266700745,0.7344604730606079,1,0,0,0,0.671353280544281,0.7411375045776367,0,-0.7411375045776367,0.671353280544281],"size":[2,1,1],"rootSize":[2.1884660720825195,2.1884665489196777,0.06244846433401108],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,-1.093999981880188,1,0,0,0,0.671353280544281,-0.7411375045776367,0,0.7411375045776367,0.671353280544281],"bindCF":[0,0.8108044266700745,0.7344604730606079,1,0,0,0,0.671353280544281,0.7411375045776367,0,-0.7411375045776367,0.671353280544281],"modelRootCF":[0,0.8108046054840088,0.7344608306884766,0.9999998807907104,3.725290298461914e-9,9.313225746154785e-10,2.561137080192566e-9,0.6713533401489258,0.7411376237869263,-3.725290298461914e-9,-0.7411373853683472,0.671353280544281],"modelRoot":"MeshPart:Circle.006|MeshPart:Circle.006","modelRootSize":[2.1884660720825195,2.1884665489196777,0.06244846433401108]},{"accessory":"Jester's Mallet","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,0,-7.450580596923828e-9,0,1.0000001192092896,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Jester's Mallet","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.000000238418579,9.313225746154785e-10,-7.450580596923828e-9,9.313225746154785e-10,1,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Kenny's Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[-0.0010000000474974513,0.5879999995231628,0.004000000189989805,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.9007596969604492,0.7978620529174805,2.0641629695892334],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.0010000000474974513,-0.5879999995231628,-0.004000000189989805,1,0,0,0,1,0,0,0,1],"bindCF":[-0.0010000000474974513,0.5879999995231628,0.004000000189989805,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.001007080078125,0.5880002975463867,0.004000663757324219,1.0000001192092896,0,5.587935447692871e-9,0,1.0000001192092896,2.2351741790771484e-8,5.587935447692871e-9,2.2351741790771484e-8,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.9007596969604492,0.7978620529174805,2.0641629695892334]},{"accessory":"Kitsune Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.02500000037252903,-0.675000011920929,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.4137706756591797,1.198981761932373,0.7665393352508545],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.02500000037252903,0.675000011920929,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.02500000037252903,-0.675000011920929,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.025000333786010742,-0.6749992370605469,0.9999999403953552,-5.005858838558197e-9,-6.332993507385254e-8,-5.005858838558197e-9,1,-3.725290298461914e-9,-6.332993507385254e-8,-3.725290298461914e-9,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.4137706756591797,1.198981761932373,0.7665393352508545]},{"accessory":"Kitsune Ribbon","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.6499999761581421,-1.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.649999737739563,1.2499923706054688,1,3.725290298461914e-9,0,3.725290298461914e-9,0.9999999403953552,1.30385160446167e-8,0,1.30385160446167e-8,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639]},{"accessory":"Kitsune Ribbon","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.6499999761581421,-1.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.6500003337860107,1.2500076293945312,1.0000001192092896,1.6763806343078613e-8,-8.940696716308594e-8,1.6763806343078613e-8,0.9999998807907104,-3.725290298461914e-9,-8.940696716308594e-8,-3.725290298461914e-9,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639]},{"accessory":"Kitsune Ribbon","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.6499999761581421,-1.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.6499999761581421,1.25,1,1.862645149230957e-9,2.9802322387695312e-8,1.862645149230957e-9,1,1.1175870895385742e-8,2.9802322387695312e-8,1.1175870895385742e-8,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639]},{"accessory":"Kitsune Ribbon","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.6499999761581421,-1.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-0.6499999761581421,1.25,0.9999998807907104,1.862645149230957e-9,5.960464477539063e-8,1.862645149230957e-9,1,-7.450580596923828e-9,5.960464477539063e-8,-7.450580596923828e-9,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639]},{"accessory":"Kitsune Ribbon","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.6499999761581421,-1.25,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.6499999761581421,1.25,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-0.6499996185302734,1.2499847412109375,1,-2.7939677238464355e-9,-2.9802322387695312e-8,-2.7939677238464355e-9,0.9999999403953552,1.862645149230957e-9,-2.9802322387695312e-8,1.862645149230957e-9,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.9300386905670166,2.3406407833099365,1.6816661357879639]},{"accessory":"Krampus' Horns","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:BézierCurve.004|MeshPart:BézierCurve.004","attachedPart":"BézierCurve.004","cf":[0,0.6359999775886536,0.18299999833106995,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.355478286743164,1.461824893951416,1.5313575267791748],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.6359999775886536,-0.18299999833106995,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.6359999775886536,0.18299999833106995,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.6360001564025879,0.1829986572265625,0.9999998807907104,2.561137080192566e-9,-3.725290298461914e-9,2.561137080192566e-9,1.0000001192092896,1.4901161193847656e-8,-3.725290298461914e-9,1.4901161193847656e-8,0.9999998807907104],"modelRoot":"MeshPart:BézierCurve.004|MeshPart:BézierCurve.004","modelRootSize":[2.355478286743164,1.461824893951416,1.5313575267791748]},{"accessory":"Luminosité Eternelle","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Main|MeshPart:Main","attachedPart":"Main","cf":[-0.15258102118968964,0.28085485100746155,0.5665373802185059,0.8712005615234375,-0.4310753345489502,0.23491212725639343,0.40623629093170166,0.9016913175582886,0.1480705738067627,-0.2756477892398834,-0.0335693359375,0.9606723785400391],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[0.3117184638977051,6.747145175933838,0.31171855330467224],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.17499999701976776,-0.30000001192092896,-0.550000011920929,0.8712005615234375,0.40623629093170166,-0.2756477892398834,-0.4310753345489502,0.9016913175582886,-0.0335693359375,0.23491212725639343,0.1480705738067627,0.9606723785400391],"bindCF":[-0.15258102118968964,0.28085485100746155,0.5665373802185059,0.8712005615234375,-0.4310753345489502,0.23491212725639343,0.40623629093170166,0.9016913175582886,0.1480705738067627,-0.2756477892398834,-0.0335693359375,0.9606723785400391],"modelRootCF":[-0.152587890625,0.2808547616004944,0.5665359497070312,0.8712005615234375,-0.4310753345489502,0.23491215705871582,0.40623629093170166,0.9016913175582886,0.1480705738067627,-0.2756478190422058,-0.033569350838661194,0.9606723785400391],"modelRoot":"MeshPart:Main|MeshPart:Main","modelRootSize":[0.3117184638977051,6.747145175933838,0.31171855330467224]},{"accessory":"Luminosité Eternelle","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Main|MeshPart:Main","attachedPart":"Main","cf":[-0.15258102118968964,0.28085485100746155,0.5665373802185059,0.8712005615234375,-0.4310753345489502,0.23491212725639343,0.40623629093170166,0.9016913175582886,0.1480705738067627,-0.2756477892398834,-0.0335693359375,0.9606723785400391],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[0.3117184638977051,6.747145175933838,0.31171855330467224],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.17499999701976776,-0.30000001192092896,-0.550000011920929,0.8712005615234375,0.40623629093170166,-0.2756477892398834,-0.4310753345489502,0.9016913175582886,-0.0335693359375,0.23491212725639343,0.1480705738067627,0.9606723785400391],"bindCF":[-0.15258102118968964,0.28085485100746155,0.5665373802185059,0.8712005615234375,-0.4310753345489502,0.23491212725639343,0.40623629093170166,0.9016913175582886,0.1480705738067627,-0.2756477892398834,-0.0335693359375,0.9606723785400391],"modelRootCF":[-0.1525726318359375,0.280853271484375,0.5665388107299805,0.8712006211280823,-0.4310753345489502,0.23491215705871582,0.40623629093170166,0.9016913771629333,0.1480705440044403,-0.2756478190422058,-0.03356942534446716,0.9606725573539734],"modelRoot":"MeshPart:Main|MeshPart:Main","modelRootSize":[0.3117184638977051,6.747145175933838,0.31171855330467224]},{"accessory":"Mahoraga's Wheel","category":"Accessories","rig":"R15","body":"Head","root":"Part:Head|Part:Head","attachedPart":"Head","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2,1,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.000003814697265625,-4.10200309753418,0.0000152587890625,1.0000001192092896,3.725290298461914e-9,8.940696716308594e-8,3.725290298461914e-9,1.0000001192092896,-3.725290298461914e-9,8.940696716308594e-8,-3.725290298461914e-9,1.000000238418579],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Maiden's Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.016|MeshPart:Circle.016","attachedPart":"Circle.016","cf":[0,0.5299999713897705,0.017000000923871994,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[2.9380435943603516,0.947176456451416,2.9202895164489746],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.5299999713897705,0.017000000923871994,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.5299999713897705,0.017000000923871994,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[0,0.5299911499023438,0.0170135498046875,-0.9999998807907104,7.450580596923828e-9,4.470348358154297e-8,-7.450580596923828e-9,0.9999997019767761,2.2351741790771484e-8,4.470348358154297e-8,-2.2351741790771484e-8,-0.9999998807907104],"modelRoot":"MeshPart:Circle.016|MeshPart:Circle.016","modelRootSize":[2.9380435943603516,0.947176456451416,2.9202895164489746]},{"accessory":"Marleyan Patch","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.2720000147819519,0,1,0,0,0,1,0,0,0,1],"size":[0.849999725818634,1.260000228881836,0.9999999403953552],"rootSize":[1.0802795886993408,0.5002467632293701,1.0788589715957642],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.2720000147819519,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.2720000147819519,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.2719993591308594,0,0.9999998807907104,2.9802322387695312e-8,2.9802322387695312e-8,2.9802322387695312e-8,1,0,2.9802322387695312e-8,0,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.0802795886993408,0.5002467632293701,1.0788589715957642]},{"accessory":"Mask of The Devil","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane.025|MeshPart:Plane.025","attachedPart":"Plane.025","cf":[0,0.15600000321865082,-0.45899999141693115,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.9975414276123047,1.7089903354644775,0.7225306034088135],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.15600000321865082,0.45899999141693115,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.15600000321865082,-0.45899999141693115,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.15600037574768066,-0.4589996337890625,1.0000001192092896,-2.561137080192566e-9,7.450580596923828e-9,-2.561137080192566e-9,0.9999998211860657,-1.4901161193847656e-8,7.450580596923828e-9,-1.4901161193847656e-8,1],"modelRoot":"MeshPart:Plane.025|MeshPart:Plane.025","modelRootSize":[1.9975414276123047,1.7089903354644775,0.7225306034088135]},{"accessory":"Midnight Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.07500000298023224,-0.5,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.9849643707275391,0.6012201309204102,0.286565899848938],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.07500000298023224,0.5,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.07500000298023224,-0.5,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.07499980926513672,-0.5,1,1.862645149230957e-9,-1.1175870895385742e-8,1.862645149230957e-9,1,1.4901161193847656e-8,-1.1175870895385742e-8,1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[0.9849643707275391,0.6012201309204102,0.286565899848938]},{"accessory":"Mouth Guard","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.20999999344348907,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.1387932300567627,0.26101231575012207,1.3336704969406128],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.20999999344348907,0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.20999999344348907,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.2100067138671875,-0.09999847412109375,1.0000001192092896,0,0,0,1,-1.7881393432617188e-7,0,-1.7881393432617188e-7,1.0000004768371582],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.1387932300567627,0.26101231575012207,1.3336704969406128]},{"accessory":"Mushroom Cloud","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.004|MeshPart:Circle.004","attachedPart":"Circle.004","cf":[0,1.25,0,0,0,-1,0,1,0,1,0,0],"size":[2,1,1],"rootSize":[0.878239631652832,1.5638420581817627,0.861777663230896],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.25,0,0,0,1,0,1,0,-1,0,0],"bindCF":[0,1.25,0,0,0,-1,0,1,0,1,0,0],"modelRootCF":[0,1.249999761581421,0,3.3527612686157227e-8,2.7939677238464355e-9,-1.0000001192092896,1.862645149230957e-9,0.9999999403953552,-2.7939677238464355e-9,1,1.862645149230957e-9,-3.3527612686157227e-8],"modelRoot":"MeshPart:Circle.004|MeshPart:Circle.004","modelRootSize":[0.878239631652832,1.5638420581817627,0.861777663230896]},{"accessory":"Mushroom Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.20000000298023224,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.556577682495117,1.6382956504821777,2.511293888092041],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.20000000298023224,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.20000000298023224,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.2000003457069397,0.10000228881835938,1.000000238418579,3.259629011154175e-9,3.725290298461914e-9,3.259629011154175e-9,1,-7.450580596923828e-9,3.725290298461914e-9,-7.450580596923828e-9,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.556577682495117,1.6382956504821777,2.511293888092041]},{"accessory":"Muzan's Fedora","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane|MeshPart:Plane","attachedPart":"Plane","cf":[0,0.6000000238418579,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.9363346099853516,0.7365188598632812,2.0720903873443604],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.6000000238418579,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.6000000238418579,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.5999999046325684,0,1.000000238418579,-2.3283064365386963e-10,-3.725290298461914e-9,-2.3283064365386963e-10,0.9999999403953552,0,-3.725290298461914e-9,0,1],"modelRoot":"MeshPart:Plane|MeshPart:Plane","modelRootSize":[1.9363346099853516,0.7365188598632812,2.0720903873443604]},{"accessory":"Nel's Broken Horn","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Cube.003|MeshPart:Cube.003","attachedPart":"Cube.003","cf":[0,0.32499998807907104,-0.12999999523162842,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.8574142456054688,0.9024829864501953,1.2494070529937744],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.32499998807907104,0.12999999523162842,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.32499998807907104,-0.12999999523162842,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.3250002861022949,-0.13000106811523438,1.0000001192092896,9.080395102500916e-9,-1.1175870895385742e-8,9.080395102500916e-9,1.0000001192092896,0,-1.1175870895385742e-8,0,1.0000001192092896],"modelRoot":"MeshPart:Cube.003|MeshPart:Cube.003","modelRootSize":[1.8574142456054688,0.9024829864501953,1.2494070529937744]},{"accessory":"Nutcracker's Head","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Sphere.006|MeshPart:Sphere.006","attachedPart":"Sphere.006","cf":[0,0.42100000381469727,-0.3580000102519989,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.693138599395752,3.938861846923828,2.5300683975219727],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.42100000381469727,0.3580000102519989,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.42100000381469727,-0.3580000102519989,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.42100048065185547,-0.358001708984375,1.0000001192092896,-7.450580596923828e-9,-1.4901161193847656e-8,-7.450580596923828e-9,1,0,-1.4901161193847656e-8,0,1.0000001192092896],"modelRoot":"MeshPart:Sphere.006|MeshPart:Sphere.006","modelRootSize":[2.693138599395752,3.938861846923828,2.5300683975219727]},{"accessory":"Obito's Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Head.009|MeshPart:Head.009","attachedPart":"Head.009","cf":[0,0.007000000216066837,-0.05000000074505806,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.2408227920532227,1.2559993267059326,1.3351008892059326],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.007000000216066837,0.05000000074505806,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.007000000216066837,-0.05000000074505806,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.007000446319580078,-0.05000114440917969,1,1.1641532182693481e-8,-4.0978193283081055e-8,1.1641532182693481e-8,1,0,-4.0978193283081055e-8,0,1],"modelRoot":"MeshPart:Head.009|MeshPart:Head.009","modelRootSize":[1.2408227920532227,1.2559993267059326,1.3351008892059326]},{"accessory":"Pajama Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[-0.12099999934434891,0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.5853958129882812,1.3242950439453125,1.3629955053329468],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.12099999934434891,-0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"bindCF":[-0.12099999934434891,0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.1210174560546875,0.4500002861022949,-0.0000019073486328125,1,1.210719347000122e-8,-2.60770320892334e-8,1.210719347000122e-8,1.000000238418579,1.4901161193847656e-8,-2.60770320892334e-8,1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.5853958129882812,1.3242950439453125,1.3629955053329468]},{"accessory":"Pirate's Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.046|MeshPart:Circle.046","attachedPart":"Circle.046","cf":[0.057999998331069946,0.5460000038146973,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.133451461791992,0.7006349563598633,2.489706516265869],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.057999998331069946,-0.5460000038146973,0,1,0,0,0,1,0,0,0,1],"bindCF":[0.057999998331069946,0.5460000038146973,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0579986572265625,0.5460000038146973,0,1,5.005858838558197e-9,1.1175870895385742e-7,5.005858838558197e-9,0.9999999403953552,5.587935447692871e-9,1.1175870895385742e-7,5.587935447692871e-9,1],"modelRoot":"MeshPart:Circle.046|MeshPart:Circle.046","modelRootSize":[2.133451461791992,0.7006349563598633,2.489706516265869]},{"accessory":"Plague Doctor's Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Dummy162.023|MeshPart:Dummy162.023","attachedPart":"Dummy162.023","cf":[0,0.20200000703334808,-0.30300000309944153,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.0950489044189453,1.6496210098266602,2.7043566703796387],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.20200000703334808,0.30300000309944153,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.20200000703334808,-0.30300000309944153,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.20200014114379883,-0.30299949645996094,0.9999999403953552,1.3969838619232178e-9,-1.1175870895385742e-8,1.3969838619232178e-9,0.9999999403953552,-1.4901161193847656e-8,-1.1175870895385742e-8,-1.4901161193847656e-8,1.0000001192092896],"modelRoot":"MeshPart:Dummy162.023|MeshPart:Dummy162.023","modelRootSize":[2.0950489044189453,1.6496210098266602,2.7043566703796387]},{"accessory":"Power Scouter","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Cube.005|MeshPart:Cube.005","attachedPart":"Cube.005","cf":[-0.550000011920929,0.10000000149011612,-0.20000000298023224,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.34958696365356445,0.4846005439758301,0.7435867786407471],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.550000011920929,-0.10000000149011612,0.20000000298023224,1,0,0,0,1,0,0,0,1],"bindCF":[-0.550000011920929,0.10000000149011612,-0.20000000298023224,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.550018310546875,0.10000038146972656,-0.20000076293945312,0.9999999403953552,6.984919309616089e-10,-1.1175870895385742e-8,6.984919309616089e-10,1,7.450580596923828e-9,-1.1175870895385742e-8,7.450580596923828e-9,1],"modelRoot":"MeshPart:Cube.005|MeshPart:Cube.005","modelRootSize":[0.34958696365356445,0.4846005439758301,0.7435867786407471]},{"accessory":"Quincy Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.550000011920929,-0.1899999976158142,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.3168601989746094,0.7193026542663574,1.7360472679138184],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.550000011920929,0.1899999976158142,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.550000011920929,-0.1899999976158142,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,0.5499992370605469,-0.18999481201171875,1.0000001192092896,3.725290298461914e-9,-5.960464477539063e-8,3.725290298461914e-9,1,-1.4901161193847656e-8,-5.960464477539063e-8,-1.4901161193847656e-8,1.000000238418579],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.3168601989746094,0.7193026542663574,1.7360472679138184]},{"accessory":"Radiant Headband","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.5400000214576721,0.008999999612569809,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[1.4921191930770874,0.38975679874420166,1.501418113708496],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.5400000214576721,0.008999999612569809,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.5400000214576721,0.008999999612569809,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[0,0.5399994850158691,0.008998870849609375,-1.0000001192092896,5.587935447692871e-9,1.1548399925231934e-7,-5.587935447692871e-9,0.9999998807907104,7.450580596923828e-9,1.1548399925231934e-7,-7.450580596923828e-9,-1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.4921191930770874,0.38975679874420166,1.501418113708496]},{"accessory":"Recon Visor","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.15000000596046448,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.2572822570800781,0.5654878616333008,1.3387091159820557],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.15000000596046448,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.15000000596046448,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.1499994397163391,0.0000019073486328125,1,5.122274160385132e-9,4.470348358154297e-8,5.122274160385132e-9,0.9999999403953552,-1.862645149230957e-9,4.470348358154297e-8,-1.862645149230957e-9,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.2572822570800781,0.5654878616333008,1.3387091159820557]},{"accessory":"Rudolph Headband","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.7200000286102295,-0.3700000047683716,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[2.3890833854675293,2.1115951538085938,0.8944662809371948],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.7200000286102295,-0.3700000047683716,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.7200000286102295,-0.3700000047683716,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[-0.0000152587890625,0.7199996709823608,-0.37000083923339844,-1.000000238418579,1.525040715932846e-8,-7.82310962677002e-8,-1.525040715932846e-8,1,-3.725290298461914e-9,-7.82310962677002e-8,3.725290298461914e-9,-1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.3890833854675293,2.1115951538085938,0.8944662809371948]},{"accessory":"Sand Jar","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.002|MeshPart:Cube.002","attachedPart":"Cube.002","cf":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2.705362319946289,4.276050567626953,2.7053616046905518],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.20000000298023224,0.20999999344348907,-1.4299999475479126,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[0.007049560546875,-0.289914071559906,1.42999267578125,0.7071343660354614,-0.707079291343689,0,0.707079291343689,0.7071341872215271,-1.30385160446167e-8,-5.960464477539063e-8,0,1],"modelRoot":"MeshPart:Cube.002|MeshPart:Cube.002","modelRootSize":[2.705362319946289,4.276050567626953,2.7053616046905518]},{"accessory":"Sand Jar","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.002|MeshPart:Cube.002","attachedPart":"Cube.002","cf":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2.705362319946289,4.276050567626953,2.7053616046905518],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.20000000298023224,0.20999999344348907,-1.4299999475479126,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[0.0070648193359375,-0.2899138927459717,1.4300003051757812,0.7071341872215271,-0.707079291343689,0,0.7070794105529785,0.7071343064308167,7.450580596923828e-9,2.9802322387695312e-8,2.9802322387695312e-8,0.9999998807907104],"modelRoot":"MeshPart:Cube.002|MeshPart:Cube.002","modelRootSize":[2.705362319946289,4.276050567626953,2.7053616046905518]},{"accessory":"Sand Jar","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.002|MeshPart:Cube.002","attachedPart":"Cube.002","cf":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2.705362319946289,4.276050567626953,2.7053616046905518],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.20000000298023224,0.20999999344348907,-1.4299999475479126,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[0.00705718994140625,-0.28991401195526123,1.4300003051757812,0.7071343064308167,-0.7070793509483337,-2.9802322387695312e-8,0.7070794105529785,0.7071343660354614,-3.725290298461914e-9,0,0,1],"modelRoot":"MeshPart:Cube.002|MeshPart:Cube.002","modelRootSize":[2.705362319946289,4.276050567626953,2.7053616046905518]},{"accessory":"Sand Jar","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.002|MeshPart:Cube.002","attachedPart":"Cube.002","cf":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2.705362319946289,4.276050567626953,2.7053616046905518],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.20000000298023224,0.20999999344348907,-1.4299999475479126,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[0.007061004638671875,-0.289914608001709,1.42999267578125,0.7071343660354614,-0.7070794105529785,0,0.707079291343689,0.7071342468261719,-5.587935447692871e-9,0,2.9802322387695312e-8,1],"modelRoot":"MeshPart:Cube.002|MeshPart:Cube.002","modelRootSize":[2.705362319946289,4.276050567626953,2.7053616046905518]},{"accessory":"Sand Jar","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube.002|MeshPart:Cube.002","attachedPart":"Cube.002","cf":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[2.705362319946289,4.276050567626953,2.7053616046905518],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.20000000298023224,0.20999999344348907,-1.4299999475479126,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[0.007059797644615173,-0.289914071559906,1.4299999475479126,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[0.0070648193359375,-0.28991425037384033,1.42999267578125,0.7071341872215271,-0.7070791721343994,0,0.707079291343689,0.7071342468261719,-1.862645149230957e-8,-2.9802322387695312e-8,0,0.9999999403953552],"modelRoot":"MeshPart:Cube.002|MeshPart:Cube.002","modelRootSize":[2.705362319946289,4.276050567626953,2.7053616046905518]},{"accessory":"Santa Sack","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Circle.032|Model:UpperTorso/MeshPart:Circle.032","attachedPart":"Circle.032","cf":[0.6000000238418579,-0.20000000298023224,1,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2.656374931335449,3.373080253601074,3.817176103591919],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-0.6000000238418579,0.20000000298023224,-1,1,0,0,0,1,0,0,0,1],"bindCF":[0.6000000238418579,-0.20000000298023224,1,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.600006103515625,-0.20000004768371582,1,1.000000238418579,0,-7.450580596923828e-9,0,1,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,0.9999999403953552],"modelRoot":"MeshPart:Circle.032|Model:UpperTorso/MeshPart:Circle.032","modelRootSize":[2.656374931335449,3.373080253601074,3.817176103591919]},{"accessory":"Shinobi Headband","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Head.008|MeshPart:Head.008","attachedPart":"Head.008","cf":[0,-0.34299999475479126,0.05000000074505806,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.2431831359863281,1.6372606754302979,1.380267858505249],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.34299999475479126,-0.05000000074505806,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.34299999475479126,0.05000000074505806,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-0.34300047159194946,0.049999237060546875,1,-8.32369551062584e-9,2.2351741790771484e-8,-8.32369551062584e-9,1.0000001192092896,0,2.2351741790771484e-8,0,1],"modelRoot":"MeshPart:Head.008|MeshPart:Head.008","modelRootSize":[1.2431831359863281,1.6372606754302979,1.380267858505249]},{"accessory":"Shogun's Helm","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.968520164489746,1.3254470825195312,1.8925590515136719],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.30000001192092896,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.3000001907348633,0,1.0000001192092896,-3.725290298461914e-9,4.0978193283081055e-8,-3.725290298461914e-9,0.9999998807907104,0,4.0978193283081055e-8,0,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.968520164489746,1.3254470825195312,1.8925590515136719]},{"accessory":"Slayer Box","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,-0.029999999329447746,1.190000057220459,-1,0,0,0,1,0,0,0,-1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[1.630894422531128,2.8848042488098145,1.3370970487594604],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.029999999329447746,1.190000057220459,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,-0.029999999329447746,1.190000057220459,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[0.0000152587890625,-0.030000686645507812,1.1899948120117188,-1,0,0,0,1,-5.587935447692871e-9,0,5.587935447692871e-9,-1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.630894422531128,2.8848042488098145,1.3370970487594604]},{"accessory":"Slayer Mask 1","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.1705901622772217,1.4629024267196655,0.5297989249229431],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0.5609999895095825,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.1920928955078125e-7,-0.561004638671875,0.9999999403953552,7.450580596923828e-9,-2.9802322387695312e-8,7.450580596923828e-9,1,1.4901161193847656e-8,-2.9802322387695312e-8,1.4901161193847656e-8,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.1705901622772217,1.4629024267196655,0.5297989249229431]},{"accessory":"Slayer Mask 2","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.1714749336242676,1.4629795551300049,0.5298774242401123],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0.5609999895095825,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,4.76837158203125e-7,-0.5610008239746094,1,-6.984919309616089e-10,1.862645149230957e-9,-6.984919309616089e-10,0.9999998211860657,-2.9802322387695312e-8,1.862645149230957e-9,-2.9802322387695312e-8,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.1714749336242676,1.4629795551300049,0.5298774242401123]},{"accessory":"Slayer Mask 3","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.1714750528335571,1.4629795551300049,0.5298774242401123],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0.5609999895095825,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,-0.5609999895095825,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,3.5762786865234375e-7,-0.5610008239746094,1,8.381903171539307e-9,-5.21540641784668e-8,8.381903171539307e-9,0.9999999403953552,3.725290298461914e-9,-5.21540641784668e-8,3.725290298461914e-9,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.1714750528335571,1.4629795551300049,0.5298774242401123]},{"accessory":"Slime Pal","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Cube.001|MeshPart:Cube.001","attachedPart":"Cube.001","cf":[0,0.949999988079071,0,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[1.3237029314041138,0.9557071924209595,1.3236865997314453],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.949999988079071,0,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.949999988079071,0,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[-0.0000152587890625,0.9500002861022949,0,-1.0000001192092896,5.587935447692871e-9,5.21540641784668e-8,-5.587935447692871e-9,1.0000001192092896,-2.9802322387695312e-8,5.21540641784668e-8,2.9802322387695312e-8,-0.9999998807907104],"modelRoot":"MeshPart:Cube.001|MeshPart:Cube.001","modelRootSize":[1.3237029314041138,0.9557071924209595,1.3236865997314453]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344841003417969,0.5720000267028809,1.2737045288085938,0.984812319278717,9.313225746154785e-10,-0.17362114787101746,1.862645149230957e-9,1,0,0.1736210584640503,-3.725290298461914e-9,0.9848124384880066],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344856262207031,0.5720000267028809,1.2736892700195312,0.9848125576972961,-3.4924596548080444e-9,-0.17362111806869507,-3.725290298461914e-9,1.0000001192092896,1.862645149230957e-9,0.17362111806869507,9.313225746154785e-10,0.9848123788833618],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.6000001430511475,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344856262207031,0.5720000267028809,1.2737045288085938,0.9848124980926514,-3.725290298461914e-9,-0.1736210286617279,-3.725290298461914e-9,1,5.122274160385132e-9,0.173621267080307,4.190951585769653e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.5719998478889465,1.2736968994140625,0.9848124980926514,-5.587935447692871e-9,-0.17362114787101746,-7.450580596923828e-9,1,0,0.17362111806869507,-3.725290298461914e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344856262207031,0.5720001459121704,1.2736968994140625,0.9848123788833618,-7.450580596923828e-9,-0.1736210584640503,-5.587935447692871e-9,0.9999999403953552,1.862645149230957e-9,0.17362120747566223,3.725290298461914e-9,0.9848123788833618],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.5720000863075256,1.2736968994140625,0.9848126173019409,1.862645149230957e-9,-0.173621267080307,2.7939677238464355e-9,1.0000001192092896,9.313225746154785e-9,0.17362108826637268,7.450580596923828e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.5720000267028809,1.2736968994140625,0.9848124980926514,1.862645149230957e-9,-0.17362114787101746,0,1.0000001192092896,-2.2351741790771484e-8,0.17362111806869507,-1.862645149230957e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.5720000267028809,1.2737045288085938,0.9848126173019409,3.259629011154175e-9,-0.17362114787101746,3.725290298461914e-9,1,-3.725290298461914e-9,0.17362114787101746,-4.6566128730773926e-9,0.9848123788833618],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.571999728679657,1.2737045288085938,0.9848124384880066,-1.862645149230957e-9,-0.17362114787101746,-1.862645149230957e-9,1.0000001192092896,0,0.17362111806869507,0,0.9848126173019409],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.57200026512146,1.2737045288085938,0.984812319278717,0,-0.1736210286617279,0,1,-7.450580596923828e-9,0.17362117767333984,-5.587935447692871e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.5720000267028809,1.2736968994140625,0.9848124980926514,-1.1641532182693481e-9,-0.17362108826637268,-4.656612873077393e-10,0.9999998211860657,2.3283064365386963e-9,0.17362117767333984,2.3283064365386963e-9,0.9848124384880066],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.5719997882843018,1.2737007141113281,0.9848124980926514,0,-0.17362114787101746,0,1,3.725290298461914e-9,0.17362113296985626,3.725290298461914e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.57200026512146,1.273712158203125,0.9848125576972961,0,-0.17362114787101746,-2.3283064365386963e-10,1,1.3969838619232178e-9,0.17362114787101746,1.3969838619232178e-9,0.9848124384880066],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344841003417969,0.57200026512146,1.273712158203125,0.9848125576972961,-5.587935447692871e-9,-0.17362111806869507,-9.313225746154785e-9,1.0000001192092896,-1.4901161193847656e-8,0.17362117767333984,-1.862645149230957e-8,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.5719999074935913,1.2737007141113281,0.9848124980926514,0,-0.17362114787101746,9.313225746154785e-10,1,0,0.17362111806869507,0,0.9848124384880066],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.7999999523162842,1.440000057220459,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.344841003417969,0.5719997882843018,1.273712158203125,0.9848124980926514,2.3283064365386963e-9,-0.17362114787101746,1.862645149230957e-9,0.9999999403953552,-3.725290298461914e-9,0.17362108826637268,-2.7939677238464355e-9,0.9848124980926514],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.440000057220459,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.5719999074935913,1.2737007141113281,0.9848125576972961,0,-0.17362117767333984,-1.862645149230957e-9,1,-3.725290298461914e-9,0.17362117767333984,-7.450580596923828e-9,0.9848126769065857],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[2,1.5200001001358032,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448333740234375,0.5719999074935913,1.2736968994140625,0.9848124980926514,4.656612873077393e-10,-0.17362117767333984,-9.313225746154785e-10,0.9999998807907104,0,0.17362111806869507,0,0.9848124384880066],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Spirit's Wing","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.005|MeshPart:Plane.005","attachedPart":"Plane.005","cf":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"size":[1.899999976158142,1.5200001001358032,1.0000003576278687],"rootSize":[8.222908973693848,6.309301853179932,0.708694338798523],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[-4.5,-0.5720000267028809,-0.5,0.9848124980926514,0,0.17362114787101746,0,1,0,-0.17362114787101746,0,0.9848124980926514],"bindCF":[4.344845771789551,0.5720000267028809,1.2737014293670654,0.9848124980926514,0,-0.17362114787101746,0,1,0,0.17362114787101746,0,0.9848124980926514],"modelRootCF":[4.3448486328125,0.5720000267028809,1.273702621459961,0.9848124384880066,4.656612873077393e-10,-0.17362111806869507,9.313225746154785e-10,1.0000001192092896,-3.725290298461914e-9,0.17362117767333984,-3.725290298461914e-9,0.9848126769065857],"modelRoot":"MeshPart:Plane.005|MeshPart:Plane.005","modelRootSize":[8.222908973693848,6.309301853179932,0.708694338798523]},{"accessory":"Steampunker's Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Circle.045|MeshPart:Circle.045","attachedPart":"Circle.045","cf":[0,0.8429999947547913,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.6950311660766602,1.2988214492797852,1.857025384902954],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.8429999947547913,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.8429999947547913,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.8430001735687256,-0.000003814697265625,0.9999999403953552,-2.3283064365386963e-10,7.450580596923828e-9,-2.3283064365386963e-10,1,7.450580596923828e-9,7.450580596923828e-9,7.450580596923828e-9,0.9999998211860657],"modelRoot":"MeshPart:Circle.045|MeshPart:Circle.045","modelRootSize":[1.6950311660766602,1.2988214492797852,1.857025384902954]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-3.000000238418579,0,1,-8.381903171539307e-9,-2.9802322387695312e-8,-8.381903171539307e-9,1.0000001192092896,4.6566128730773926e-9,-2.9802322387695312e-8,4.6566128730773926e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.9999990463256836,0,1.0000001192092896,7.450580596923828e-9,0,7.450580596923828e-9,1,-1.4901161193847656e-8,0,-1.4901161193847656e-8,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-3,0,1,-3.725290298461914e-9,-2.9802322387695312e-8,-3.725290298461914e-9,1,-1.862645149230957e-9,-2.9802322387695312e-8,-1.862645149230957e-9,0.9999997615814209],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-3.000000476837158,0.00000762939453125,0.9999998807907104,-4.190951585769653e-9,0,-4.190951585769653e-9,1.0000001192092896,1.862645149230957e-9,0,1.862645149230957e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,-3,0.00000762939453125,1.000000238418579,-2.7939677238464355e-9,-2.9802322387695312e-8,-2.7939677238464355e-9,0.9999999403953552,-1.862645149230957e-9,-2.9802322387695312e-8,-1.862645149230957e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.000003814697265625,-2.999999523162842,-0.0000152587890625,1,2.7939677238464355e-9,0,2.7939677238464355e-9,0.9999998807907104,6.984919309616089e-10,0,6.984919309616089e-10,0.9999998807907104],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.999999523162842,0.00000762939453125,0.9999997615814209,0,2.9802322387695312e-8,0,1,0,2.9802322387695312e-8,0,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-2.999999523162842,0,1,-1.4901161193847656e-8,5.960464477539063e-8,-1.4901161193847656e-8,1,-2.9802322387695312e-8,5.960464477539063e-8,-2.9802322387695312e-8,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-3.000000238418579,-0.0000019073486328125,0.9999999403953552,-4.656612873077393e-10,7.450580596923828e-9,-4.656612873077393e-10,1,-3.725290298461914e-9,7.450580596923828e-9,-3.725290298461914e-9,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.000000238418579,0.0000152587890625,0.9999998807907104,0,2.9802322387695312e-8,0,1,3.725290298461914e-9,2.9802322387695312e-8,3.725290298461914e-9,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-2.999999761581421,-0.00000762939453125,1.0000001192092896,3.725290298461914e-9,-8.940696716308594e-8,3.725290298461914e-9,0.9999999403953552,-9.313225746154785e-10,-8.940696716308594e-8,-9.313225746154785e-10,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.000000238418579,0.00000762939453125,1,-5.587935447692871e-9,-8.940696716308594e-8,-5.587935447692871e-9,1,-9.313225746154785e-9,-8.940696716308594e-8,-9.313225746154785e-9,0.9999998807907104],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-3.000000476837158,0,1.0000001192092896,1.3969838619232178e-9,-2.2351741790771484e-8,1.3969838619232178e-9,1.0000001192092896,3.725290298461914e-9,-2.2351741790771484e-8,3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3,-0.000003814697265625,0.9999999403953552,4.656612873077393e-10,-7.450580596923828e-9,4.656612873077393e-10,0.9999999403953552,7.450580596923828e-9,-7.450580596923828e-9,7.450580596923828e-9,0.9999998807907104],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.999997854232788,0.00000762939453125,1,7.450580596923828e-9,-1.1920928955078125e-7,7.450580596923828e-9,0.9999993443489075,-7.450580596923828e-9,-1.1920928955078125e-7,-7.450580596923828e-9,0.999999463558197],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[2,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-2.999999523162842,0.00000762939453125,0.9999998211860657,-2.7939677238464355e-9,2.9802322387695312e-8,-2.7939677238464355e-9,0.9999999403953552,-3.725290298461914e-9,2.9802322387695312e-8,-3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Susanoo's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-3,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,3,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,-3,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3,0.0000152587890625,1,-7.450580596923828e-9,-5.960464477539063e-8,-7.450580596923828e-9,0.9999999403953552,1.1175870895385742e-8,-5.960464477539063e-8,1.1175870895385742e-8,1.0000001192092896],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.799999713897705,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-2.250000476837158,0.100006103515625,0.9999999403953552,-9.313225746154785e-10,5.960464477539063e-8,-9.313225746154785e-10,1,1.862645149230957e-9,5.960464477539063e-8,1.862645149230957e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.6999998092651367,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.249999761581421,0.100006103515625,1,3.725290298461914e-9,0,3.725290298461914e-9,1,7.450580596923828e-9,0,7.450580596923828e-9,0.9999998807907104],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.899999737739563,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.25,0.09999847412109375,1,2.9103830456733704e-10,-3.725290298461914e-9,2.9103830456733704e-10,0.9999999403953552,-1.862645149230957e-9,-3.725290298461914e-9,-1.862645149230957e-9,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.250000476837158,0.09999847412109375,1,0,2.9802322387695312e-8,0,1,7.450580596923828e-9,2.9802322387695312e-8,7.450580596923828e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.999999761581421,0.41999995708465576,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-2.25,0.10000038146972656,1,5.373145030578182e-16,0,5.373145030578182e-16,1,0,0,0,1],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Three Tailed Beast","category":"Accessories","rig":"R15","body":"LowerTorso","root":"Part:RootPart|Part:RootPart","attachedPart":"RootPart","cf":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"size":[1.5999997854232788,0.35999995470046997,1.0000001192092896],"rootSize":[2,2,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,2.25,-0.10000000149011612,1,0,0,0,1,0,0,0,1],"bindCF":[0,-2.25,0.10000000149011612,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,-2.249999761581421,0.09999847412109375,1.0000001192092896,-7.450580596923828e-9,-2.9802322387695312e-8,-7.450580596923828e-9,1,-7.450580596923828e-9,-2.9802322387695312e-8,-7.450580596923828e-9,0.9999999403953552],"modelRoot":"Part:RootPart|Part:RootPart","modelRootSize":[2,2,1]},{"accessory":"Tiara","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.20000000298023224,0,-1,0,0,0,1,0,0,0,-1],"size":[2,1,1],"rootSize":[1.3988418579101562,0.9196925163269043,1.4113616943359375],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.20000000298023224,0,-1,0,0,0,1,0,0,0,-1],"bindCF":[0,0.20000000298023224,0,-1,0,0,0,1,0,0,0,-1],"modelRootCF":[0,0.19999980926513672,-0.0000019073486328125,-1.000000238418579,1.955777406692505e-8,3.3527612686157227e-8,-1.955777406692505e-8,1,0,3.3527612686157227e-8,0,-1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.3988418579101562,0.9196925163269043,1.4113616943359375]},{"accessory":"Toshiro's Scarf","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.33000001311302185,0.11999999731779099,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,0.330000102519989,-0.12000274658203125,1.0000001192092896,7.450580596923828e-9,-5.960464477539063e-8,7.450580596923828e-9,1.0000001192092896,-1.862645149230957e-9,-5.960464477539063e-8,-1.862645149230957e-9,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099]},{"accessory":"Toshiro's Scarf","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.33000001311302185,0.11999999731779099,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,0.3300001621246338,-0.12000274658203125,1.0000001192092896,2.3283064365386963e-10,-1.4901161193847656e-8,2.3283064365386963e-10,0.9999999403953552,0,-1.4901161193847656e-8,0,0.9999999403953552],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099]},{"accessory":"Toshiro's Scarf","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.33000001311302185,0.11999999731779099,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,0.3299999237060547,-0.11998748779296875,0.9999998807907104,5.587935447692871e-9,0,5.587935447692871e-9,1,0,0,0,0.9999998807907104],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099]},{"accessory":"Toshiro's Scarf","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.33000001311302185,0.11999999731779099,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.33000001311302185,-0.11999999731779099,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,0.3300001621246338,-0.11999893188476562,0.9999999403953552,0,0,0,1.0000001192092896,0,0,0,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.8022332191467285,1.5841234922409058,1.5438710451126099]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,0,-2.9802322387695312e-8,0,0.9999999403953552,-1.4901161193847656e-8,-2.9802322387695312e-8,-1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,3.725290298461914e-9,0,3.725290298461914e-9,1,4.190951585769653e-9,0,4.190951585769653e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.000000238418579,-2.7939677238464355e-9,-2.9802322387695312e-8,-2.7939677238464355e-9,0.9999999403953552,-1.862645149230957e-9,-2.9802322387695312e-8,-1.862645149230957e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999999403953552,-6.984919309616089e-10,0,-6.984919309616089e-10,1,3.725290298461914e-9,0,3.725290298461914e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,9.313225746154785e-10,-7.450580596923828e-9,9.313225746154785e-10,0.9999999403953552,0,-7.450580596923828e-9,0,0.9999998807907104],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,0,2.9802322387695312e-8,0,1.0000001192092896,1.862645149230957e-9,2.9802322387695312e-8,1.862645149230957e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,0,0,0,1,3.725290298461914e-9,0,3.725290298461914e-9,0.9999999403953552],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.000000238418579,-1.862645149230957e-9,-5.960464477539063e-8,-1.862645149230957e-9,1.0000001192092896,1.30385160446167e-8,-5.960464477539063e-8,1.30385160446167e-8,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999998211860657,4.656612873077393e-10,-7.450580596923828e-9,4.656612873077393e-10,1.0000001192092896,0,-7.450580596923828e-9,0,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-1.3969838619232178e-9,-5.960464477539063e-8,-1.3969838619232178e-9,0.9999998807907104,-6.51925802230835e-9,-5.960464477539063e-8,-6.51925802230835e-9,0.9999998211860657],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,-1.862645149230957e-9,-1.1920928955078125e-7,-1.862645149230957e-9,1,-2.7939677238464355e-9,-1.1920928955078125e-7,-2.7939677238464355e-9,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.0000001192092896,-5.122274160385132e-9,5.960464477539063e-8,-5.122274160385132e-9,1.0000001192092896,-9.313225746154785e-9,5.960464477539063e-8,-9.313225746154785e-9,0.9999999403953552],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Truth Seeking Orbs","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999999403953552,-9.313225746154785e-10,0,-9.313225746154785e-10,1.0000001192092896,0,0,0,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,-0.551999568939209,2.4500045776367188,1,9.313225746154785e-10,-2.9802322387695312e-8,9.313225746154785e-10,0.9999998807907104,-3.725290298461914e-9,-2.9802322387695312e-8,-3.725290298461914e-9,1],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.552001953125,2.45001220703125,0.9999998211860657,-9.313225746154785e-10,-4.470348358154297e-8,-9.313225746154785e-10,0.9999997019767761,1.3387762010097504e-8,-4.470348358154297e-8,1.3387762010097504e-8,0.9999998211860657],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,-0.5519999265670776,2.450000762939453,1,-6.984919309616089e-10,-7.450580596923828e-9,-6.984919309616089e-10,1.0000001192092896,0,-7.450580596923828e-9,0,1.0000001192092896],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.5520000457763672,2.4499988555908203,1,-9.313225746154785e-10,0,-9.313225746154785e-10,1,2.9802322387695312e-8,0,2.9802322387695312e-8,0.9999998807907104],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,-0.5519999265670776,2.450000762939453,1.000000238418579,0,-7.450580596923828e-9,0,1,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.551999568939209,2.4500045776367188,0.9999997615814209,0,-2.9802322387695312e-8,0,0.9999999403953552,1.1175870895385742e-8,-2.9802322387695312e-8,1.1175870895385742e-8,0.9999998211860657],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ulquiorra's Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.001|MeshPart:Plane.001","attachedPart":"Plane.001","cf":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[15.247550964355469,8.155107498168945,3.8893580436706543],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.5519999861717224,-2.450000047683716,1,0,0,0,1,0,0,0,1],"bindCF":[0,-0.5519999861717224,2.450000047683716,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-0.5519998073577881,2.4499998092651367,0.9999999403953552,-9.313225746154785e-10,-1.3969838619232178e-9,-9.313225746154785e-10,1,-1.862645149230957e-8,-1.3969838619232178e-9,-1.862645149230957e-8,1.000000238418579],"modelRoot":"MeshPart:Plane.001|MeshPart:Plane.001","modelRootSize":[15.247550964355469,8.155107498168945,3.8893580436706543]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Head|Model:Head/MeshPart:Head","attachedPart":"Head","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.5989198684692383,0.6012001037597656,0.5989503860473633],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerLeg","root":"MeshPart:LeftLowerLeg|Model:LeftLowerLeg/MeshPart:LeftLowerLeg","attachedPart":"LeftLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999999523162842,1.5000003576278687,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerLeg","root":"MeshPart:LeftLowerLeg|Model:LeftLowerLeg/MeshPart:LeftLowerLeg","attachedPart":"LeftLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999999523162842,1.575000286102295,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftLowerLeg","root":"MeshPart:LeftLowerLeg|Model:LeftLowerLeg/MeshPart:LeftLowerLeg","attachedPart":"LeftLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499999642372131,1.575000286102295,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.4000003337860107,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.4700002670288086,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.4700002670288086,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperLeg","root":"MeshPart:LeftUpperLeg|Model:LeftUpperLeg/MeshPart:LeftUpperLeg","attachedPart":"LeftUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8000003099441528,1.499999761581421,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperLeg","root":"MeshPart:LeftUpperLeg|Model:LeftUpperLeg/MeshPart:LeftUpperLeg","attachedPart":"LeftUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8000003099441528,1.5749996900558472,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"LeftUpperLeg","root":"MeshPart:LeftUpperLeg|Model:LeftUpperLeg/MeshPart:LeftUpperLeg","attachedPart":"LeftUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8500003218650818,1.5749996900558472,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499998450279236,1.260000228881836,1],"rootSize":[0.5,0.5259494781494141,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerLeg","root":"MeshPart:RightLowerLeg|Model:RightLowerLeg/MeshPart:RightLowerLeg","attachedPart":"RightLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999999523162842,1.5000003576278687,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerLeg","root":"MeshPart:RightLowerLeg|Model:RightLowerLeg/MeshPart:RightLowerLeg","attachedPart":"RightLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999999523162842,1.575000286102295,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightLowerLeg","root":"MeshPart:RightLowerLeg|Model:RightLowerLeg/MeshPart:RightLowerLeg","attachedPart":"RightLowerLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8499999642372131,1.575000286102295,1.0000001192092896],"rootSize":[0.5,0.5965499877929688,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999997138977051,1.4000003337860107,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999997138977051,1.4700002670288086,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.849999725818634,1.4700002670288086,0.9999999403953552],"rootSize":[0.5,0.5843496322631836,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperLeg","root":"MeshPart:RightUpperLeg|Model:RightUpperLeg/MeshPart:RightUpperLeg","attachedPart":"RightUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8000003695487976,1.499999761581421,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperLeg","root":"MeshPart:RightUpperLeg|Model:RightUpperLeg/MeshPart:RightUpperLeg","attachedPart":"RightUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8000003695487976,1.5749996900558472,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"RightUpperLeg","root":"MeshPart:RightUpperLeg|Model:RightUpperLeg/MeshPart:RightUpperLeg","attachedPart":"RightUpperLeg","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8500004410743713,1.5749996900558472,0.9999998807907104],"rootSize":[0.5,0.6083002090454102,0.49994945526123047],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[1,0.8000001907348633,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[1,0.8000001907348633,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Ultra Instinct","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[1,0.8000001907348633,0.5],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.5200001001358032,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,1.6200001239776611,0.7089996337890625,1,3.725290298461914e-9,-5.960464477539063e-8,3.725290298461914e-9,1,-3.725290298461914e-9,-5.960464477539063e-8,-3.725290298461914e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,1.619999885559082,0.7089996337890625,0.9999998807907104,-4.6566128730773926e-9,1.4901161193847656e-8,-4.6566128730773926e-9,0.9999998807907104,-7.450580596923828e-9,1.4901161193847656e-8,-7.450580596923828e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.6200002431869507,0.7090072631835938,1,0,-2.9802322387695312e-8,0,0.9999999403953552,-1.4901161193847656e-8,-2.9802322387695312e-8,-1.4901161193847656e-8,0.9999999403953552],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.619999647140503,0.7089996337890625,0.9999998807907104,-9.313225746154785e-10,7.450580596923828e-9,-9.313225746154785e-10,0.9999998807907104,-7.450580596923828e-9,7.450580596923828e-9,-7.450580596923828e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,1.6200002431869507,0.7089920043945312,1,0,-2.9802322387695312e-8,0,1.0000001192092896,-1.862645149230957e-9,-2.9802322387695312e-8,-1.862645149230957e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.619999647140503,0.7089920043945312,1.0000001192092896,2.3283064365386963e-9,0,2.3283064365386963e-9,0.9999999403953552,1.1641532182693481e-9,0,1.1641532182693481e-9,0.9999998807907104],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6000001430511475,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.6199997663497925,0.709014892578125,1,0,2.9802322387695312e-8,0,1,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.6200001239776611,0.7089996337890625,1,1.1175870895385742e-8,-5.960464477539063e-8,1.1175870895385742e-8,1.0000001192092896,-3.725290298461914e-9,-5.960464477539063e-8,-3.725290298461914e-9,0.9999998807907104],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.619999885559082,0.7089996337890625,0.9999998807907104,1.862645149230957e-9,2.9802322387695312e-8,1.862645149230957e-9,1.0000001192092896,3.725290298461914e-9,2.9802322387695312e-8,3.725290298461914e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.000030517578125,1.619999885559082,0.7089996337890625,0.9999999403953552,6.984919309616089e-10,-1.4901161193847656e-8,6.984919309616089e-10,0.9999999403953552,0,-1.4901161193847656e-8,0,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,1.619999885559082,0.7089920043945312,1.0000001192092896,-5.587935447692871e-9,-5.960464477539063e-8,-5.587935447692871e-9,0.9999999403953552,3.725290298461914e-9,-5.960464477539063e-8,3.725290298461914e-9,1.0000001192092896],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.00000762939453125,1.619999885559082,0.7090072631835938,0.9999998807907104,-9.313225746154785e-10,0,-9.313225746154785e-10,1.000000238418579,1.862645149230957e-9,0,1.862645149230957e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6000001430511475,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.6200001239776611,0.7089920043945312,1,-3.259629011154175e-9,0,-3.259629011154175e-9,1,-4.6566128730773926e-9,0,-4.6566128730773926e-9,0.9999998807907104],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.619999647140503,0.7090072631835938,1.000000238418579,-2.3283064365386963e-9,-8.940696716308594e-8,-2.3283064365386963e-9,0.9999999403953552,-2.3283064365386963e-9,-8.940696716308594e-8,-2.3283064365386963e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.440000057220459,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.619999885559082,0.7089996337890625,1.0000001192092896,6.984919309616089e-9,-5.960464477539063e-8,6.984919309616089e-9,0.9999999403953552,-7.450580596923828e-9,-5.960464477539063e-8,-7.450580596923828e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.619999885559082,0.7090072631835938,1,-5.587935447692871e-9,2.9802322387695312e-8,-5.587935447692871e-9,1.0000001192092896,-5.587935447692871e-9,2.9802322387695312e-8,-5.587935447692871e-9,0.9999999403953552],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[2,1.6000001430511475,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.00000762939453125,1.619999885559082,0.7089996337890625,1.000000238418579,-1.862645149230957e-9,-5.960464477539063e-8,-1.862645149230957e-9,1.0000001192092896,1.30385160446167e-8,-5.960464477539063e-8,1.30385160446167e-8,1.0000001192092896],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[2,1.5200001001358032,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,1.619999885559082,0.7089996337890625,1,-2.7939677238464355e-9,-8.940696716308594e-8,-2.7939677238464355e-9,1,0,-8.940696716308594e-8,0,0.9999998807907104],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,1.619999885559082,0.7090034484863281,0.9999999403953552,2.3283064365386963e-10,-7.450580596923828e-9,2.3283064365386963e-10,0.9999998211860657,-7.450580596923828e-9,-7.450580596923828e-9,-7.450580596923828e-9,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vampiric Wings","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Plane.031|MeshPart:Plane.031","attachedPart":"Plane.031","cf":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.440000057220459,1.0000003576278687],"rootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-1.6200000047683716,-0.7089999914169312,1,0,0,0,1,0,0,0,1],"bindCF":[0,1.6200000047683716,0.7089999914169312,1,0,0,0,1,0,0,0,1],"modelRootCF":[0.0000152587890625,1.6200002431869507,0.7090015411376953,0.9999998807907104,0,-7.450580596923828e-9,0,0.9999998807907104,0,-7.450580596923828e-9,0,1],"modelRoot":"MeshPart:Plane.031|MeshPart:Plane.031","modelRootSize":[9.793659210205078,3.6948044300079346,0.49324315786361694]},{"accessory":"Vizard's Mask","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[-0.1599999964237213,0.20000000298023224,-0.33000001311302185,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[0.8167340755462646,0.9543313980102539,0.5454831123352051],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0.1599999964237213,-0.20000000298023224,0.33000001311302185,1,0,0,0,1,0,0,0,1],"bindCF":[-0.1599999964237213,0.20000000298023224,-0.33000001311302185,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.1600189208984375,0.20000028610229492,-0.3299980163574219,1,4.6566128730773926e-9,-1.862645149230957e-9,4.6566128730773926e-9,1.0000001192092896,2.9802322387695312e-8,-1.862645149230957e-9,2.9802322387695312e-8,0.9999998211860657],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[0.8167340755462646,0.9543313980102539,0.5454831123352051]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.000000238418579,2.3283064365386963e-10,-7.450580596923828e-9,2.3283064365386963e-10,1,0,-7.450580596923828e-9,0,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1.000000238418579,4.6566128730773926e-9,-1.1920928955078125e-7,4.6566128730773926e-9,1.0000001192092896,-1.30385160446167e-8,-1.1920928955078125e-7,-1.30385160446167e-8,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999999403953552,-6.984919309616089e-10,0,-6.984919309616089e-10,0.9999999403953552,3.725290298461914e-9,0,3.725290298461914e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.440000057220459,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-4.656612873077393e-10,0,-4.656612873077393e-10,1.0000001192092896,2.3283064365386963e-9,0,2.3283064365386963e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-6.984919309616089e-10,-7.450580596923828e-9,-6.984919309616089e-10,1.0000001192092896,0,-7.450580596923828e-9,0,1.0000001192092896],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,0,0,0,0.9999999403953552,-7.450580596923828e-9,0,-7.450580596923828e-9,0.9999999403953552],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-1.862645149230957e-9,2.9802322387695312e-8,-1.862645149230957e-9,0.9999999403953552,-4.6566128730773926e-9,2.9802322387695312e-8,-4.6566128730773926e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Warrior's Medallion","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,0,-7.450580596923828e-9,0,0.9999999403953552,-3.725290298461914e-9,-7.450580596923828e-9,-3.725290298461914e-9,1],"modelRoot":"MeshPart:UpperTorso|MeshPart:UpperTorso","modelRootSize":[2,1.6000001430511475,1.0000003576278687]},{"accessory":"Witch Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.8584537506103516,1.955268144607544,2.8584542274475098],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.44999998807907104,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.4500002861022949,0,1.0000001192092896,2.3283064365386963e-9,-1.955777406692505e-8,2.3283064365386963e-9,1.0000001192092896,-2.2351741790771484e-8,-1.955777406692505e-8,-2.2351741790771484e-8,1.0000001192092896],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.8584537506103516,1.955268144607544,2.8584542274475098]},{"accessory":"Wizard Hat","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[2.844407320022583,1.7456910610198975,2.844407320022583],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.8500000238418579,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.8499996662139893,0,1,2.3283064365386963e-10,1.862645149230957e-9,2.3283064365386963e-10,1,1.4901161193847656e-8,1.862645149230957e-9,1.4901161193847656e-8,1],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[2.844407320022583,1.7456910610198975,2.844407320022583]},{"accessory":"Wreath Halo","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Inner|MeshPart:Inner","attachedPart":"Inner","cf":[0,0.4924062490463257,0.08681057393550873,1,0,0,0,0.9848124980926514,-0.17362114787101746,0,0.17362114787101746,0.9848124980926514],"size":[2,1,1],"rootSize":[1.9505785703659058,0.8326040506362915,1.8788584470748901],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.5,0,1,0,0,0,0.9848124980926514,0.17362114787101746,0,-0.17362114787101746,0.9848124980926514],"bindCF":[0,0.4924062490463257,0.08681057393550873,1,0,0,0,0.9848124980926514,-0.17362114787101746,0,0.17362114787101746,0.9848124980926514],"modelRootCF":[0,0.49240660667419434,0.0868072509765625,1,0,0,-3.725290298461914e-9,0.9848124980926514,-0.17362114787101746,0,0.17362117767333984,0.9848126173019409],"modelRoot":"MeshPart:Inner|MeshPart:Inner","modelRootSize":[1.9505785703659058,0.8326040506362915,1.8788584470748901]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.231780529022217,-0.0200042724609375,0.9999997615814209,0,2.9802322387695312e-8,0,1,0,2.9802322387695312e-8,0,1],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.231780767440796,-0.020000457763671875,1,-4.656612873077393e-10,-7.450580596923828e-9,-4.656612873077393e-10,1,3.725290298461914e-9,-7.450580596923828e-9,3.725290298461914e-9,1],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-0.0000152587890625,-3.231780529022217,-0.01999664306640625,0.9999998807907104,-9.313225746154785e-10,1.4901161193847656e-8,-9.313225746154785e-10,1,3.725290298461914e-9,1.4901161193847656e-8,3.725290298461914e-9,1.0000001192092896],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.231781005859375,-0.0200042724609375,1,-1.3969838619232178e-9,-8.940696716308594e-8,-1.3969838619232178e-9,1,-1.0244548320770264e-8,-8.940696716308594e-8,-1.0244548320770264e-8,1],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[2,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.231780529022217,-0.020002365112304688,1,-2.3283064365386963e-10,-7.450580596923828e-9,-2.3283064365386963e-10,0.9999998807907104,0,-7.450580596923828e-9,0,0.9999999403953552],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Yhwach's Cloak","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7000000476837158,1.5200001001358032,1.0000003576278687],"rootSize":[2,1.6000001430511475,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,-3.231781005859375,-0.0200042724609375,0.9999998807907104,-9.313225746154785e-10,0,-9.313225746154785e-10,1,5.587935447692871e-9,0,5.587935447692871e-9,0.9999998807907104],"modelRoot":"Part:RootPart|Model:Yhwach's Cloak/Part:RootPart","modelRootSize":[2.0964295864105225,2.0964295864105225,1.0482147932052612]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999996423721313,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.2556915283203125,0.5940055847167969,-0.117889404296875,0.9885514974594116,-0.14261439442634583,-0.04926593229174614,0.14545026421546936,0.9875579476356506,0.05977972596883774,0.04012751579284668,-0.06626111268997192,0.9969950914382935],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999996423721313,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.260000228881836,1],"rootSize":[0.9999996423721313,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.409423828125,0.6309089660644531,-0.11527442932128906,0.9861446619033813,-0.15883731842041016,-0.04784857854247093,0.16200093924999237,0.9841809272766113,0.07172057777643204,0.035699766129255295,-0.0784783661365509,0.996276319026947],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999996423721313,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.25042724609375,0.5707359313964844,-0.10239028930664062,0.9846253991127014,-0.16864627599716187,-0.045511551201343536,0.1715172976255417,0.9827601313591003,0.06902585923671722,0.033085957169532776,-0.07577066123485565,0.996576189994812],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftLowerArm","root":"MeshPart:LeftLowerArm|Model:LeftLowerArm/MeshPart:LeftLowerArm","attachedPart":"LeftLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.200000286102295,1],"rootSize":[0.9999996423721313,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.4700002670288086,0.9999999403953552],"rootSize":[0.9999997615814209,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.255889892578125,0.14037704467773438,-0.017965316772460938,0.98846834897995,-0.1427878588438034,-0.05041762813925743,0.12802189588546753,0.9658256769180298,-0.22536911070346832,0.08087462186813354,0.21631565690040588,0.9729681015014648],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.4000003337860107,0.9999999403953552],"rootSize":[0.9999997615814209,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.4700002670288086,0.9999999403953552],"rootSize":[0.9999997615814209,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.4094696044921875,0.17564010620117188,-0.0037822723388671875,0.9861242175102234,-0.15886004269123077,-0.04819251224398613,0.14477410912513733,0.9650095105171204,-0.21862618625164032,0.08123719692230225,0.20861560106277466,0.9746178388595581],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,0.9999999403953552],"rootSize":[0.9999997615814209,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[1.2504425048828125,0.18036842346191406,0.0022182464599609375,0.9846152663230896,-0.16865818202495575,-0.04568406566977501,0.1545708030462265,0.9626203775405884,-0.22241854667663574,0.08148909360170364,0.21193529665470123,0.9738803505897522],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"LeftUpperArm","root":"MeshPart:LeftUpperArm|Model:LeftUpperArm/MeshPart:LeftUpperArm","attachedPart":"LeftUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.4000003337860107,0.9999999403953552],"rootSize":[0.9999997615814209,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.260000228881836,1],"rootSize":[0.9999997615814209,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.2181854248046875,0.6258640289306641,0.22072601318359375,0.9557529091835022,0.13760192692279816,0.26000407338142395,-0.14848767220973969,0.9886559247970581,0.02260170876979828,-0.2539445161819458,-0.06020907312631607,0.9653429388999939],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.200000286102295,1],"rootSize":[0.9999997615814209,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.899999737739563,1.260000228881836,1],"rootSize":[0.9999997615814209,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.369049072265625,0.6704311370849609,0.25336456298828125,0.9527555704116821,0.1563664972782135,0.2603968381881714,-0.17004886269569397,0.984956681728363,0.030725544318556786,-0.2516751289367676,-0.073554128408432,0.9650126695632935],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999998331069946,1.0800002813339233,1],"rootSize":[0.9999997615814209,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.2172393798828125,0.6152439117431641,0.2209625244140625,0.9498155117034912,0.17737901210784912,0.257656991481781,-0.18828047811985016,0.9819490909576416,0.018064938485622406,-0.24980176985263824,-0.06567015498876572,0.9660675525665283],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightLowerArm","root":"MeshPart:RightLowerArm|Model:RightLowerArm/MeshPart:RightLowerArm","attachedPart":"RightLowerArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499997496604919,1.200000286102295,1],"rootSize":[0.9999997615814209,1.0519180297851562,1],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999997138977051,1.4700002670288086,0.9999999403953552],"rootSize":[0.9999996423721313,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.21856689453125,0.1286296844482422,0.25562286376953125,0.9558244943618774,0.13549749553203583,0.26084449887275696,-0.12137563526630402,0.9901645183563232,-0.06958556920289993,-0.26770761609077454,0.034851402044296265,0.9628695845603943],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999997138977051,1.4000003337860107,0.9999999403953552],"rootSize":[0.9999996423721313,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.8999996781349182,1.4700002670288086,0.9999999403953552],"rootSize":[0.9999996423721313,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.3691864013671875,0.1698284149169922,0.29328155517578125,0.9528020024299622,0.15578722953796387,0.2605738341808319,-0.1433601826429367,0.9874569177627563,-0.06615874171257019,-0.267612099647522,0.025680281221866608,0.9631844758987427],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.7999997138977051,1.260000228881836,0.9999999403953552],"rootSize":[0.9999996423721313,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[-1.217376708984375,0.1856212615966797,0.259185791015625,0.9498695731163025,0.1766946017742157,0.25792795419692993,-0.1617099791765213,0.9837211966514587,-0.07837389409542084,-0.26757749915122986,0.03273544833064079,0.9629800915718079],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"RightUpperArm","root":"MeshPart:RightUpperArm|Model:RightUpperArm/MeshPart:RightUpperArm","attachedPart":"RightUpperArm","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[0.9499996304512024,1.4000003337860107,0.9999999403953552],"rootSize":[0.9999996423721313,1.168670654296875,0.9999999403953552],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.600034236907959,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-4.656612873077393e-10,7.450580596923828e-9,-4.656612873077393e-10,1,0,7.450580596923828e-9,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.600034236907959,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999998807907104,3.725290298461914e-9,2.9802322387695312e-8,3.725290298461914e-9,0.9999998807907104,-2.7939677238464355e-9,2.9802322387695312e-8,-2.7939677238464355e-9,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.7999999523162842,1.6800000667572021,1.0000003576278687],"rootSize":[2,1.600034236907959,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-6.984919309616089e-10,7.450580596923828e-9,-6.984919309616089e-10,1.0000001192092896,0,7.450580596923828e-9,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[2,1.600034236907959,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,1,-2.3283064365386963e-10,-7.450580596923828e-9,-2.3283064365386963e-10,1,0,-7.450580596923828e-9,0,1],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Young Annie's Rain Poncho","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","attachedPart":"UpperTorso","cf":[0,0,0,1,0,0,0,1,0,0,0,1],"size":[1.899999976158142,1.6000001430511475,1.0000003576278687],"rootSize":[2,1.600034236907959,1.0000003576278687],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0,0,1,0,0,0,1,0,0,0,1],"bindCF":[0,0,0,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0,0,0.9999998211860657,-7.2177499532699585e-9,2.9802322387695312e-8,-7.2177499532699585e-9,0.9999999403953552,-4.656612873077393e-10,2.9802322387695312e-8,-4.656612873077393e-10,1.000000238418579],"modelRoot":"MeshPart:UpperTorso|Model:UpperTorso/MeshPart:UpperTorso","modelRootSize":[2,1.600034236907959,1.0000003576278687]},{"accessory":"Z Sword","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube|MeshPart:Cube","attachedPart":"Cube","cf":[-0.332327276468277,-0.3323530852794647,0.5899999737739563,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.600000023841858,1.440000057220459,1.0000003576278687],"rootSize":[0.5711269378662109,4.038704872131348,0.30220961570739746],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.4699999988079071,-0.5899999737739563,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[-0.332327276468277,-0.3323530852794647,0.5899999737739563,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[-0.33232879638671875,-0.3323533535003662,0.5900115966796875,0.7071342468261719,0.707079291343689,-2.9802322387695312e-8,-0.7070794105529785,0.7071343660354614,5.122274160385132e-9,-2.9802322387695312e-8,-4.470348358154297e-8,0.9999998211860657],"modelRoot":"MeshPart:Cube|MeshPart:Cube","modelRootSize":[0.5711269378662109,4.038704872131348,0.30220961570739746]},{"accessory":"Z Sword","category":"Accessories","rig":"R15","body":"UpperTorso","root":"MeshPart:Cube|MeshPart:Cube","attachedPart":"Cube","cf":[-0.332327276468277,-0.3323530852794647,0.5899999737739563,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"size":[1.7000000476837158,1.6000001430511475,1.0000003576278687],"rootSize":[0.5711269378662109,4.038704872131348,0.30220961570739746],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,0.4699999988079071,-0.5899999737739563,0.7071342468261719,-0.707079291343689,0,0.707079291343689,0.7071342468261719,0,0,0,1],"bindCF":[-0.332327276468277,-0.3323530852794647,0.5899999737739563,0.7071342468261719,0.707079291343689,0,-0.707079291343689,0.7071342468261719,0,0,0,1],"modelRootCF":[-0.3323211669921875,-0.3323531150817871,0.5900001525878906,0.7071342468261719,0.7070793509483337,-7.450580596923828e-9,-0.7070792317390442,0.7071342468261719,0,0,-2.7939677238464355e-9,0.9999999403953552],"modelRoot":"MeshPart:Cube|MeshPart:Cube","modelRootSize":[0.5711269378662109,4.038704872131348,0.30220961570739746]},{"accessory":"Zero Two's Horns","category":"Accessories","rig":"R15","body":"Head","root":"MeshPart:Plane.002|MeshPart:Plane.002","attachedPart":"Plane.002","cf":[0,0.6100000143051147,-0.24799999594688416,1,0,0,0,1,0,0,0,1],"size":[2,1,1],"rootSize":[1.2795010805130005,0.8294752836227417,0.22575439512729645],"jointClass":"Weld","jointName":"Weld","bodyIsPart0":true,"evidence":"Observed joint rest transform","c0":[0,0,0,1,0,0,0,1,0,0,0,1],"c1":[0,-0.6100000143051147,0.24799999594688416,1,0,0,0,1,0,0,0,1],"bindCF":[0,0.6100000143051147,-0.24799999594688416,1,0,0,0,1,0,0,0,1],"modelRootCF":[0,0.6100003719329834,-0.2480010986328125,1.0000001192092896,5.587935447692871e-9,-1.1548399925231934e-7,5.587935447692871e-9,0.9999998807907104,-7.450580596923828e-9,-1.1548399925231934e-7,-7.450580596923828e-9,1],"modelRoot":"MeshPart:Plane.002|MeshPart:Plane.002","modelRootSize":[1.2795010805130005,0.8294752836227417,0.22575439512729645]}]]===])
for _,a in ipairs(accessoryRig.readRows("AOTR_AnimationDatabase.json")) do table.insert(animationRows,a) end for _,a in ipairs(accessoryRig.readRows("AOTR_AnchorDatabase.json")) do table.insert(mountRows,a) end
for _,a in ipairs(animationRows) do if type(a)=="table" and type(a.accessory)=="string" and type(a.id)=="string"
and a.id:match("^rbxassetid://%d+$") and type(a.speed)=="number" and a.speed==a.speed and a.speed>=0 and a.speed<=20 and type(a.length)=="number" and a.length>=0 and a.length<1000 then
local group=accessoryRig.dbAnimations[a.accessory] or {} local old=group[a.id] if not old or a.length>0 then group[a.id]=a end accessoryRig.dbAnimations[a.accessory]=group end end
for _,a in ipairs(mountRows) do if type(a)=="table" and a.category~="Blades" and a.jointClass~="Template" and type(a.accessory)=="string" and bodyNames[a.body]
and type(a.root)=="string" and accessoryRig.validNumbers(a.cf,12,100) and accessoryRig.validNumbers(a.size,3,100) and accessoryRig.validNumbers(a.rootSize,3,100) then
local group=accessoryRig.dbMounts[a.accessory] or {} table.insert(group,a); accessoryRig.dbMounts[a.accessory]=group end end for _,a in ipairs(accessoryRig.observedMounts) do
local group=accessoryRig.mountIndex[a.accessory] or {} table.insert(group,a); accessoryRig.mountIndex[a.accessory]=group end end
function accessoryRig.animationData(name) local embedded=accessoryRig.observedAnimations[name] local group=accessoryRig.dbAnimations[name] if not group then return embedded end local count,only=0,nil
for _,a in pairs(group) do count+=1; only=a end if count==1 and (not embedded or only.id==embedded.id) then if only.length>0 or not embedded then return only end return embedded end
if count>1 or (embedded and only and only.id~=embedded.id) then return nil end return embedded end
function accessoryRig.uniquePart(source,name,key) local found=nil for _,p in ipairs(parts(source)) do if (key and accessoryRig.rootKey(source,p)==key) or (not key and p.Name==name) then
if found then return nil end found=p end end return found end
function accessoryRig.mounts(source,ch,cat) local candidates={} local rig=ch:FindFirstChild("UpperTorso") and "R15" or "R6"
local function add(part,target,cf,rank,method) if not part or not target or not cf then return end local list=candidates[part]
if not list or rank>list.rank then list={rank=rank}; candidates[part]=list end if rank==list.rank then table.insert(list,{target=target,offset=cf,method=method}) end end
for _,a in ipairs(accessoryRig.dbMounts[source.Name] or {}) do if a.rig==rig and (a.category==cat or a.category=="Ambiguous" or a.category=="Unclassified") then
local p=accessoryRig.uniquePart(source,nil,a.root) local t=accessoryRig.body(ch,a.body) if p and t and (p.Size-Vector3.new(table.unpack(a.rootSize))).Magnitude<=.08
and (t.Size-Vector3.new(table.unpack(a.size))).Magnitude<=.08 then local bind=accessoryRig.validNumbers(a.bindCF,12,100) and a.bindCF or a.cf add(p,t,CFrame.new(table.unpack(bind)),2,"Database joint")
end end end if rig=="R15" then for _,a in ipairs(accessoryRig.mountIndex[source.Name] or {}) do local p=accessoryRig.uniquePart(source,a.attachedPart) local t=accessoryRig.body(ch,a.body)
add(p,t,CFrame.new(table.unpack(a.cf)),1,"Logged mount (size unverified)") end end local result={} for p,list in pairs(candidates) do local first=list[1]; local valid=true for i=2,#list do
if list[i].target~=first.target or not accessoryRig.sameFrame(first.offset,list[i].offset) then valid=false; break end end if valid then result[p]=first end end return result end
function accessoryRig.bestMount(mounts,root) local chosen,score,key=nil,-1,"" for p,row in pairs(mounts) do local n=(p==root and 100 or 0)+(p.Name=="RootPart" and 30 or 0)
if row.target.Name=="UpperTorso" or row.target.Name=="LowerTorso" then n+=10 end if n>score or (n==score and p.Name<key) then chosen,score,key=p,n,p.Name end end return chosen end
function accessoryRig.bambiettaMount(ch,torso) local entry=sourceFor("Accessories","Bambietta's Wings") local source=entry and entry.object
local root=source and (findWingRoot(source) or getPart(source)) if not root then return nil end local rest=wingRestFrames(source,root) local mounts=accessoryRig.mounts(source,ch,"Accessories")
local picked=accessoryRig.bestMount(mounts,root) if picked and rest[picked] then local m=mounts[picked] return m.target,m.offset*rest[picked]:Inverse(),"Bambietta: "..m.method end
local target,offset=accessoryRig.memory(source,root,ch,"Accessories") if target and offset then return target,offset,"Bambietta: learned mount" end
local reference=wingRootOnCharacter(ch,"Bambietta's Wings") local cf,method=wingOffset(source,root,torso,reference,rest) if not cf then return nil end local adj=wingAdjustments["Bambietta's Wings"]
if adj then cf=CFrame.new(0,adj.height,adj.depth)*cf*CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),0) end return torso,cf,"Bambietta: "..method.." (shared estimate)" end accessoryRig.ingest()
function accessoryRig.animated(r) if r.isWing then return settings.animateWings end return settings.animateAccessories end
function accessoryRig.originalClip(model) local all,idle,loop={}, {}, {} local seen={} for _,obj in ipairs(model:GetDescendants()) do if obj:IsA("Animation") and obj.AnimationId~="" then
local id=obj.AnimationId local row=seen[id] if not row then row={animation=obj,idle=false,loop=false} seen[id]=row; table.insert(all,row) end local name=obj.Name:lower()
row.idle=row.idle or name:find("idle",1,true)~=nil row.loop=row.loop or name:find("loop",1,true)~=nil or name:find("flap",1,true)~=nil or name:find("sway",1,true)~=nil end end
for _,row in ipairs(all) do if row.idle then table.insert(idle,row) end if row.loop then table.insert(loop,row) end end if #all==1 then return all[1].animation end
if #idle==1 then return idle[1].animation end if #idle==0 and #loop==1 then return loop[1].animation end return nil,#all==0 and "Static: no original clip" or "Static: ambiguous original clips" end
function accessoryRig.restorePose(r) for _,item in ipairs(r.restJoints) do if item.joint.Parent then item.joint.Transform=item.rest end end end
function accessoryRig.startOriginal(r) if r.track or r.clipAttempted or not accessoryRig.animated(r) then return end r.clipAttempted=true local candidate,reason=accessoryRig.originalClip(r.visual)
local observed=accessoryRig.animationData(r.sourceName) if observed then candidate=Instance.new("Animation") candidate.Name="ObservedOriginalAnimation" candidate.AnimationId=observed.id
candidate.Parent=r.visual end if not candidate then r.mode=reason; return end r.originalAnimationId=candidate.AnimationId
local ok,track=pcall(function() return r.animator:LoadAnimation(candidate) end) if not ok or not track then r.mode="Static: original clip unavailable"
warn("[V7.10 Original Animation]",r.sourceName,track) return end local played,err=pcall(function() if observed then track.Looped=observed.looped~=false if type(observed.priority)=="string" then
local valid,p=pcall(function() return Enum.AnimationPriority[observed.priority] end) if valid and p then track.Priority=p end end track:Play(.15,1,observed.speed) else track:Play(.15) end end)
if not played then pcall(function() track:Destroy() end) r.mode="Static: original clip could not play" warn("[V7.10 Original Animation]",r.sourceName,err) return end
r.track=track; r.trackStarted=os.clock(); r.mode="Original clip: loading" end
local function buildWings(source,ch,cat,generic) local torso=ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
local originalRoot=generic and accessoryRig.root(source) or (findWingRoot(source) or getPart(source)) if not torso or not originalRoot then return false end
local observed=accessoryRig.mounts(source,ch,cat) local preset=nil local ref,refModel,offset,offsetMode,calibration if generic then ref,refModel=accessoryRig.reference(ch,source.Name)
else ref,refModel=wingRootOnCharacter(ch,source.Name) end if not generic and source.Name=="Ulquiorra's Wings" then local target,cf,method=accessoryRig.bambiettaMount(ch,torso) if target and cf then
preset="Bambietta" torso,offset,offsetMode=target,cf,method end end local chosen=not preset and accessoryRig.bestMount(observed,originalRoot) if preset=="Bambietta" then elseif chosen then
originalRoot=chosen local m=observed[chosen] torso,offset,offsetMode,calibration=m.target,m.offset,m.method,true else
if generic then torso,offset,offsetMode=accessoryRig.anchor(source,originalRoot,ch,ref,refModel,cat)
else offset,offsetMode=wingOffset(source,originalRoot,torso,ref,wingRestFrames(source,originalRoot)) end local measuredTarget,measuredOffset,learned=accessoryRig.memory(source,originalRoot,ch,cat)
if measuredTarget then torso,offset,offsetMode,calibration=measuredTarget,measuredOffset,"Learned mount",learned end end if not torso or not offset then return false end local cloned=source:Clone()
if not cloned then return false end local model=cloned if not cloned:IsA("Model") then model=Instance.new("Model") cloned.Parent=model end
model.Name=(generic and "Preview_Accessory_" or "Preview_Wings_")..source.Name local root=accessoryRig.uniquePart(cloned,nil,accessoryRig.rootKey(source,originalRoot))
if not root then root=generic and accessoryRig.root(cloned) or (findWingRoot(model) or getPart(model)) end if not root then model:Destroy(); return false end
for _,obj in ipairs(model:GetDescendants()) do if obj:IsA("LuaSourceContainer") or obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("BindableEvent") or obj:IsA("BindableFunction")
or obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") or obj:IsA("Sound") then obj:Destroy() elseif obj:IsA("JointInstance") or obj:IsA("WeldConstraint") then
if not obj.Part0 or not obj.Part1 or not obj.Part0:IsDescendantOf(model) or not obj.Part1:IsDescendantOf(model) then obj:Destroy() end elseif obj:IsA("Constraint") then obj:Destroy() end end
local allParts=parts(model) local relative=wingRestFrames(model,root) for _,p in ipairs(allParts) do p.Anchored=true p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
p.Massless=true; p.CastShadow=false; p.LocalTransparencyModifier=0 end local graph={} for _,p in ipairs(allParts) do graph[p]={} end for _,j in ipairs(model:GetDescendants()) do
if (j:IsA("JointInstance") or j:IsA("WeldConstraint")) and graph[j.Part0] and graph[j.Part1] then table.insert(graph[j.Part0],j.Part1); table.insert(graph[j.Part1],j.Part0) end end
local seen,component={},{}
local function visit(start,owner) if seen[start] then return end seen[start]=true; component[start]=owner for _,p in ipairs(graph[start]) do visit(p,owner) end end visit(root,root)
local extras,extraByRoot={},{} if not preset then for _,p in ipairs(parts(source)) do local m=observed[p] if m and p~=originalRoot then
local copy=accessoryRig.uniquePart(cloned,nil,accessoryRig.rootKey(source,p)) if copy and not seen[copy] then local extra={root=copy,target=m.target,offset=m.offset}
table.insert(extras,extra); extraByRoot[copy]=extra; visit(copy,copy) elseif copy and seen[copy] and component[copy]==root and m.target~=torso then
warn("[V7.10 Mount] Connected component has another body attachment",source.Name,p.Name) end end end end for _,p in ipairs(allParts) do if not seen[p] then local w=Instance.new("Weld")
w.Name="PreviewInternalWeld"; w.Part0=root; w.Part1=p w.C0=relative[p]; w.Parent=root visit(p,root) end end local fitName=states[cat].buildItem or source.Name
local adjustment=cosmeticFit.get(cat,fitName) model.PrimaryPart=root local scaleFailed=false if adjustment.scale~=1 then local ok=pcall(function() model:ScaleTo(model:GetScale()*adjustment.scale) end)
if ok then relative=wingRestFrames(model,root) else adjustment.scale=1 scaleFailed=true warn("[V7.10 Visual fit] Model scale unavailable:",source.Name) end end
local r={visual=model,target=torso,offset=offset,reference=ref,wingRig=true,isWing=not generic,isTail=generic and accessoryRig.isTail(source.Name),root=root,restJoints={},posePairs={},mode="Static",referenceModel=refModel,sourceName=source.Name,offsetMode=offsetMode,captured=calibration,preset=preset,sourceRoot=originalRoot,sourceTemplate=source,extraMounts=extras,cosmeticAdjustment=adjustment,fitName=fitName,scaleFailed=scaleFailed}
local world=wingWorld(torso,r) for _,p in ipairs(allParts) do local extra=extraByRoot[component[p]]
if extra then p.CFrame=extra.target.CFrame*cosmeticFit.transform(extra.offset,adjustment)*relative[extra.root]:Inverse()*relative[p] else p.CFrame=world*relative[p] end end
if not root:IsA("MeshPart") and (root.Name=="RootPart" or root.Name=="Root") then root.Transparency=1 end model.PrimaryPart=root model.Parent=overlay
for _,p in ipairs(allParts) do p.Anchored=(p==root or extraByRoot[p]~=nil) end table.insert(states[cat].records,r) local animator=model:FindFirstChildWhichIsA("Animator",true) if not animator then
local controller=model:FindFirstChildWhichIsA("AnimationController",true) if not controller then controller=Instance.new("AnimationController",model) end animator=Instance.new("Animator",controller)
end r.animator=animator local referenceJoints={} local duplicate={} if refModel then for _,obj in ipairs(refModel:GetDescendants()) do if obj:IsA("Bone") or obj:IsA("Motor6D") then
local key=relativeKey(obj,refModel) if referenceJoints[key] then duplicate[key]=true end referenceJoints[key]=obj end end end local destKeys={} for _,obj in ipairs(model:GetDescendants()) do
if obj:IsA("Bone") or obj:IsA("Motor6D") then table.insert(r.restJoints,{joint=obj,rest=obj.Transform}) local key=relativeKey(obj,cloned) if destKeys[key] then duplicate[key]=true end
destKeys[key]=obj end end for key,obj in pairs(destKeys) do local match=not duplicate[key] and referenceJoints[key] if match then table.insert(r.posePairs,{dst=obj,src=match}) end end
if not accessoryRig.animated(r) then r.mode="Static: animation disabled" elseif #r.posePairs>0 and #r.posePairs==#r.restJoints then r.mode="Observed original pose" else accessoryRig.startOriginal(r)
end if r.isWing and settings.replaceWings then for _,obj in ipairs(ch:GetChildren()) do if (obj:IsA("Model") or obj:IsA("Accessory")) and isWings(obj.Name) then
for _,p in ipairs(parts(obj)) do hide(cat,p) end end end end print("[V7.10 Accessories]",source.Name,torso.Name,offsetMode,r.mode,"joints",#r.restJoints,"matched",#r.posePairs) return true end
local function buildAccessory(source,ch,cat) if cat=="Accessories" and isWings(source.Name) then return buildWings(source,ch,cat) end if cat=="Accessories" or cat=="Cloaks" then
local animated=accessoryRig.animationData(source.Name) or accessoryRig.isTail(source.Name) or source:FindFirstChildWhichIsA("Bone",true)
or source:FindFirstChildWhichIsA("Motor6D",true) or source:FindFirstChildWhichIsA("AnimationController",true) local sourceRoot=accessoryRig.root(source)
if animated and sourceRoot then return buildWings(source,ch,cat,true) end if sourceRoot and (accessoryRig.mountIndex[source.Name] or accessoryRig.dbMounts[source.Name]) then
return buildWings(source,ch,cat,true) end if bodyGroups(source,ch,cat)>0 then return true end if accessoryRig.root(source) then return buildWings(source,ch,cat,true) end
elseif bodyGroups(source,ch,cat)>0 then return true end local anchor=accessoryAnchor if cat=="Cloaks" then anchor="UpperTorso" elseif anchor=="Auto" then anchor="Head" end
local t=ch:FindFirstChild(anchor) local a=getPart(source,"RootPart") or getPart(source,"Part") or getPart(source,"Handle") or getPart(source) local offset=CFrame.new() if a then
for _,att in ipairs(a:GetChildren()) do if att:IsA("Attachment") then local found=false for _,body in ipairs(ch:GetChildren()) do if body:IsA("BasePart") then local match=body:FindFirstChild(att.Name)
if match and match:IsA("Attachment") then t=body; offset=match.CFrame*att.CFrame:Inverse(); found=true; break end end end if found then break end end end end
if not t or not t:IsA("BasePart") then return false end local before=#states[cat].records if a then for _,p in ipairs(parts(source)) do
if p.Transparency<1 then copyVisual(cat,p,t,offset*a.CFrame:ToObjectSpace(p.CFrame),false,false) end end end local emitters=source:GetDescendants() table.insert(emitters,1,source)
for _,e in ipairs(emitters) do if e:IsA("ParticleEmitter") then local clone=e:Clone() if clone then local v=Instance.new("Part") v.Name="Preview_Effect_"..cat
v.Size=Vector3.new(.2,.2,.2); v.Transparency=1 v.Anchored=true; v.CanCollide=false; v.CanTouch=false; v.CanQuery=false local effectOffset=offset local ep=e.Parent if ep and ep:IsA("Attachment") then
if a and ep.Parent and ep.Parent:IsA("BasePart") then effectOffset=offset*a.CFrame:ToObjectSpace(ep.Parent.CFrame)*ep.CFrame else effectOffset=offset*ep.CFrame end
elseif a and ep and ep:IsA("BasePart") then effectOffset=offset*a.CFrame:ToObjectSpace(ep.CFrame) end clone.Enabled=true; clone.Parent=v addRecord(cat,v,t,effectOffset,false,1) end end end
return #states[cat].records>before end
local function gearTarget(rig,cat) local wrapper = rig:FindFirstChild(cat=="ODM" and "ODMG" or "Cannisters") local t = namedModel(wrapper,"LowerTorso") if t then return t end
local hint = cat=="ODM" and "3dmg" or "RightScabbard" for _,m in ipairs(rig:GetChildren()) do if m.Name=="LowerTorso" and m:IsA("Model") and getPart(m,hint) then return m end end end
local function buildGear(source,rig,cat) local t=gearTarget(rig,cat) if not t then return end local candidates={source} for _,g in ipairs(source:GetDescendants()) do
if g.Name=="LowerTorso" and (g:IsA("Model") or g:IsA("Folder")) then table.insert(candidates,g) end end local s,best=source,-1 for _,g in ipairs(candidates) do local hits=0
for _,p in ipairs(parts(t)) do if p.Name~="LowerTorso" and getPart(g,p.Name) then hits+=1 end end if hits>=best then s,best=g,hits end end local ta=getPart(t,"LowerTorso")
local sa=getPart(s,"LowerTorso") for _,p in ipairs(parts(t)) do if p~=ta then local template=getPart(s,p.Name) if template then local offset=CFrame.new()
if ta and sa then offset=p.CFrame:ToObjectSpace(ta.CFrame * sa.CFrame:ToObjectSpace(template.CFrame)) end if copyVisual(cat,template,p,offset,true,true) then
local r=states[cat].records[#states[cat].records] r.fitPivot=ta or p end end end end end local auraAttack={inputUntil=0,nextAnimCheck=0,animationActive=false,character=nil}
function auraAttack.attackName(name) local n=string.lower(tostring(name or "")) return n:find("slash",1,true)~=nil or n:find("swing",1,true)~=nil
or n:find("attack",1,true)~=nil or n:match("^m1[%s_%d]*$")~=nil end
function auraAttack.attackEmitter(emitter) return emitter:GetAttribute("AttackOnly")==true or auraAttack.attackName(emitter.Name) or string.lower(emitter.Name)=="burst" end
function auraAttack.findNative(handModel) if not handModel or not handModel.Parent then return nil end local best for _,obj in ipairs(handModel:GetDescendants()) do
if obj:IsA("Trail") and obj.Attachment0 and obj.Attachment1 and obj.Attachment0:IsDescendantOf(handModel) and obj.Attachment1:IsDescendantOf(handModel) then if obj.Name=="Trail" then return obj end
if not best or auraAttack.attackName(obj.Name) then best=obj end end end return best end
function auraAttack.findTemplate(source) if source:IsA("Trail") then return source end local best for _,obj in ipairs(source:GetDescendants()) do if obj:IsA("Trail") then
if auraAttack.attackName(obj.Name) or obj.Name=="Trail" then return obj end best=best or obj end end return best end
function auraAttack.attach(source,handModel,records,emitters,template) if #records==0 then return end local carrier=records[1].visual local native=auraAttack.findNative(handModel)
local trail=(template and template:Clone()) or (native and native:Clone()) or Instance.new("Trail") for _,child in ipairs(trail:GetChildren()) do child:Destroy() end
trail.Name="Preview_Aura_AttackTrail" trail.Enabled=false trail.WidthScale=NumberSequence.new(1) local a0=Instance.new("Attachment",carrier); a0.Name="Preview_SlashStart"
local a1=Instance.new("Attachment",carrier); a1.Name="Preview_SlashEnd" trail.Attachment0=a0; trail.Attachment1=a1 if not template then if emitters[1] then trail.Color=emitters[1].Color end
trail.Lifetime=math.clamp(native and native.Lifetime or .20,.08,.40) if not native then trail.FaceCamera=true
trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(.65,.4),NumberSequenceKeypoint.new(1,1)}) end end trail.Parent=carrier
local group={hand=handModel,records=records,carrier=carrier,trail=trail,a0=a0,a1=a1,native=native,baseLifetime=trail.Lifetime,active=false,nextFind=0,lastBurst=-math.huge,bladeMap=states.Blades.visualByTarget}
local s=states.Auras s.attackHands=s.attackHands or {} table.insert(s.attackHands,group) end
function auraAttack.noteInput() if settings.attackAuraEffects and settings.attackAuraFallback and states.Auras.selected then auraAttack.inputUntil=os.clock()+.28 end end
function auraAttack.namedAnimation(now) local ch=player.Character if auraAttack.character~=ch then auraAttack.character=ch; auraAttack.nextAnimCheck=0; auraAttack.animationActive=false
auraAttack.inputUntil=0 end if now<auraAttack.nextAnimCheck then return auraAttack.animationActive end auraAttack.nextAnimCheck=now+.08 auraAttack.animationActive=false
local humanoid=ch and ch:FindFirstChildOfClass("Humanoid") local animator=humanoid and humanoid:FindFirstChildOfClass("Animator") if animator then
for _,track in ipairs(animator:GetPlayingAnimationTracks()) do if track.IsPlaying and (auraAttack.attackName(track.Name) or (track.Animation and auraAttack.attackName(track.Animation.Name))) then
auraAttack.animationActive=true; break end end end return auraAttack.animationActive end
function auraFit.weaponVisible(target)
 local ch=player.Character
 if not ch or not target.Parent or not target:IsDescendantOf(ch) then return false end
 local shown=bladeFit.rendered(target)
 return shown and shown.Parent~=nil and shown.Transparency<.99 and shown.LocalTransparencyModifier<.99 or false
end
function auraAttack.visibleRecord(group) local best,score for _,r in ipairs(group.records) do if r.visual.Parent and auraFit.weaponVisible(r.target) then local size=r.visual.Size local length=math.max(size.X,size.Y,size.Z) if not best or length>score then best=r; score=length end end end return best
end
function auraAttack.weaponBounds(group,visible) local ref=visible.visual.CFrame local lo=Vector3.new(math.huge,math.huge,math.huge) local hi=Vector3.new(-math.huge,-math.huge,-math.huge) local count=0
local function include(cf,size) local localCF=ref:ToObjectSpace(cf) local half=size*.5 local x,y,z=localCF.RightVector,localCF.UpVector,localCF.LookVector local radius=Vector3.new(
math.abs(x.X)*half.X+math.abs(y.X)*half.Y+math.abs(z.X)*half.Z, math.abs(x.Y)*half.X+math.abs(y.Y)*half.Y+math.abs(z.Y)*half.Z, math.abs(x.Z)*half.X+math.abs(y.Z)*half.Y+math.abs(z.Z)*half.Z)
local a,b=localCF.Position-radius,localCF.Position+radius lo=Vector3.new(math.min(lo.X,a.X),math.min(lo.Y,a.Y),math.min(lo.Z,a.Z))
hi=Vector3.new(math.max(hi.X,b.X),math.max(hi.Y,b.Y),math.max(hi.Z,b.Z)) count+=1 end for _,r in ipairs(group.records) do if r.target.Parent and r.visual.Parent and r.target.Transparency<.99 then
local rendered=bladeFit.rendered(r.target) if rendered.Parent and rendered.Transparency<.99 then include(r.visual.CFrame,r.visual.Size) end end end if count==0 then return nil end
local adj=visible.auraAdjustment local h=getPart(group.hand,"Handle") local grip=nil if h and h.Parent and h.Transparency<.99 then local shown=bladeFit.rendered(h)
if shown and shown.Parent and shown.Transparency<.99 then local cf=shown.CFrame*CFrame.new(adj.x,adj.y,adj.z) *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll))
include(cf,shown.Size*adj.scale) grip=cf.Position end end local center=(lo+hi)*.5 local size=hi-lo local axis if size.X>=size.Y and size.X>=size.Z then axis=Vector3.new(size.X*.5,0,0)
elseif size.Y>=size.Z then axis=Vector3.new(0,size.Y*.5,0) else axis=Vector3.new(0,0,size.Z*.5) end if axis.Magnitude<.005 then return nil end local a=ref:PointToWorldSpace(center-axis)
local b=ref:PointToWorldSpace(center+axis) if grip and (b-grip).Magnitude<(a-grip).Magnitude then a,b=b,a end return a,b end
function auraAttack.endpoints(group,visible) local a,b=auraAttack.weaponBounds(group,visible) if not a or not b then return false end local adj=visible.auraAdjustment local mid=(a+b)*.5
a=mid+(a-mid)*adj.trailSpan b=mid+(b-mid)*adj.trailSpan group.a0.Position=group.carrier.CFrame:PointToObjectSpace(a) group.a1.Position=group.carrier.CFrame:PointToObjectSpace(b)
local life=math.clamp(group.baseLifetime*adj.trailTime,.02,2) if group.trail.Lifetime~=life then group.trail.Lifetime=life end return true end
function auraAttack.scaleSequence(sequence,scale) local points={} for _,point in ipairs(sequence.Keypoints) do
table.insert(points,NumberSequenceKeypoint.new(point.Time,math.max(0,point.Value*scale),math.max(0,point.Envelope*scale))) end return NumberSequence.new(points) end
function auraFit.bodyBounds(r) local root=r.target local cached=auraFit.bodyMountCache[root] if cached then return cached.center,cached.size end local ch=root.Parent local graph={[root]={}}
local body={} for _,p in ipairs(ch:GetChildren()) do if p:IsA("BasePart") and (bodyNames[p.Name] or p.Name=="Left Arm" or p.Name=="Right Arm" or p.Name=="Left Leg" or p.Name=="Right Leg") then
body[#body+1]=p graph[p]=graph[p] or {} end end for _,j in ipairs(ch:GetDescendants()) do if j:IsA("Motor6D") and graph[j.Part0] and graph[j.Part1] then local a,b=j.Part0,j.Part1
local cf=j.C0*j.C1:Inverse() table.insert(graph[a],{part=b,cf=cf}) table.insert(graph[b],{part=a,cf=cf:Inverse()}) end end local rest={[root]=CFrame.new()} local queue={root} local i=1
while i<=#queue do local p=queue[i]; i+=1 for _,edge in ipairs(graph[p]) do if not rest[edge.part] then rest[edge.part]=rest[p]*edge.cf table.insert(queue,edge.part) end end end
local lo=Vector3.new(math.huge,math.huge,math.huge) local hi=Vector3.new(-math.huge,-math.huge,-math.huge) local count=0 for _,p in ipairs(body) do
local cf=rest[p] or root.CFrame:ToObjectSpace(p.CFrame) if cf.Position.Magnitude<15 then local half=p.Size*.5 local x,y,z=cf.RightVector,cf.UpVector,cf.LookVector local radius=Vector3.new(
math.abs(x.X)*half.X+math.abs(y.X)*half.Y+math.abs(z.X)*half.Z, math.abs(x.Y)*half.X+math.abs(y.Y)*half.Y+math.abs(z.Y)*half.Z, math.abs(x.Z)*half.X+math.abs(y.Z)*half.Y+math.abs(z.Z)*half.Z)
local a,b=cf.Position-radius,cf.Position+radius lo=Vector3.new(math.min(lo.X,a.X),math.min(lo.Y,a.Y),math.min(lo.Z,a.Z)) hi=Vector3.new(math.max(hi.X,b.X),math.max(hi.Y,b.Y),math.max(hi.Z,b.Z))
count+=1 end end local center,size if count==0 then center=Vector3.zero; size=Vector3.new(3,5,2) else center=(lo+hi)*.5 local extent=hi-lo
size=Vector3.new(math.clamp(extent.X+.35,.25,30),math.clamp(extent.Y+.35,.25,30),math.clamp(extent.Z+.35,.25,30)) end auraFit.bodyMountCache[root]={center=center,size=size} return center,size end
function auraAttack.fitCarrier(r) local displayed=r.bodyAura and r.target or bladeFit.rendered(r.target) if not displayed or not displayed.Parent then return end local adj=r.auraAdjustment
local base=r.target.Size local size=displayed.Size local center=Vector3.zero if r.bodyAura then center,size=auraFit.bodyBounds(r) base=size end size=size*adj.scale
r.visual.CFrame=displayed.CFrame*CFrame.new(center+Vector3.new(adj.x,adj.y,adj.z)) *CFrame.Angles(math.rad(adj.pitch),math.rad(adj.yaw),math.rad(adj.roll))
local ratio=Vector3.new(size.X/math.max(base.X,.01),size.Y/math.max(base.Y,.01),size.Z/math.max(base.Z,.01))
local scale=math.clamp(math.max(size.X,size.Y,size.Z)/math.max(base.X,base.Y,base.Z,.01)*adj.particle,.05,16) if r.visual.Size~=size then r.visual.Size=size end
if r.lastAuraRatio and (ratio-r.lastAuraRatio).Magnitude<.001 and math.abs(scale-(r.lastParticleScale or 1))<.001 then return end r.lastAuraRatio=ratio; r.lastParticleScale=scale
for _,binding in ipairs(r.auraBindings or {}) do if binding.emitter.Parent then binding.emitter.Size=auraAttack.scaleSequence(binding.size,scale)
binding.emitter.Rate=math.clamp(binding.rate*adj.rate,0,1000) if binding.attachment and binding.attachment.Parent then local cf=binding.frame
binding.attachment.CFrame=CFrame.new(cf.Position*ratio)*cf.Rotation end end end end auraFit.invisible=NumberSequence.new(1)
function auraFit.fullyHidden(sequence) for _,k in ipairs(sequence.Keypoints) do if k.Value<1 or k.Envelope~=0 then return false end end return true end
function auraFit.restoreOne(obj,entry) if obj.Parent then pcall(function() if auraFit.fullyHidden(obj.Transparency) then obj.Transparency=entry.original end end) end auraFit.originals[obj]=nil end
function auraFit.restoreOriginal() for obj,entry in pairs(auraFit.originals) do auraFit.restoreOne(obj,entry) end auraFit.nextOriginalScan=0 end
function auraFit.isBladeVfx(obj,handModel,native,replaceNative) if not (obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail")) then return false end
if obj==native then return replaceNative end local p=obj local inBlade,inHandle,namedAura=false,false,false while p and p~=handModel do local n=p.Name:lower()
if p:IsA("BasePart") and p.Name:match("^Blade_%d+$") then inBlade=true end if p:IsA("BasePart") and p.Name=="Handle" then inHandle=true end if n:find("aura",1,true) then namedAura=true end p=p.Parent
end if p~=handModel then return false end return inBlade or (inHandle and namedAura) end
function auraFit.syncOriginal(now) local state=states.Auras if not settings.hideOriginalBladeAura or not state.selected or #state.records==0 then
if next(auraFit.originals) then auraFit.restoreOriginal() end return end local rig=getRig() if not rig then auraFit.restoreOriginal(); return end if now>=auraFit.nextOriginalScan then
auraFit.nextOriginalScan=now+.35 local wanted={} for _,side in ipairs({"Left","Right"}) do local model=bladeFit.liveHand(rig,side) if model then local native=auraAttack.findNative(model) local replaceNative=false
for _,group in ipairs(state.attackHands or {}) do if group.hand==model and group.trail.Parent and settings.attackAuraEffects then replaceNative=true; break end end
local covered=false for _,record in ipairs(state.records) do if not record.bodyAura and record.visual.Parent and record.target:IsDescendantOf(model) and auraFit.weaponVisible(record.target) then covered=true; break end end
if covered then for _,obj in ipairs(model:GetDescendants()) do if auraFit.isBladeVfx(obj,model,native,replaceNative) then wanted[obj]=true end end end end end for obj,entry in pairs(auraFit.originals) do
if not wanted[obj] then auraFit.restoreOne(obj,entry) end end for obj in pairs(wanted) do if not auraFit.originals[obj] then local ok,value=pcall(function() return obj.Transparency end)
if ok then auraFit.originals[obj]={original=value} end end end end for obj,entry in pairs(auraFit.originals) do if obj.Parent then pcall(function() local current=obj.Transparency
if not auraFit.fullyHidden(current) then entry.original=current obj.Transparency=auraFit.invisible end end) else auraFit.originals[obj]=nil end end end
function auraAttack.burst(group,visible,now) if performance.options.particles<=0 or visible.auraAdjustment.rate<=0 or now-group.lastBurst<.15 then return end group.lastBurst=now
local emitters=visible.attackEmitters if not emitters or #emitters==0 then emitters=visible.idleEmitters end local remaining=40 for _,e in ipairs(emitters or {}) do if e.Parent and remaining>0 then
local count=e:GetAttribute("EmitCount") if type(count)~="number" or count~=count then local base=performance.original(e,"Rate",e.Rate) count=math.clamp(math.floor(base*.10+.5),1,12)
else count=count*visible.auraAdjustment.rate end count=math.min(remaining,math.clamp(math.floor(count*performance.options.particles+.5),1,24)) e:Emit(count); remaining=remaining-count end end end
function auraAttack.update(now) local groups=states.Auras.attackHands if not groups then return end
local named=settings.attackAuraFallback and settings.attackAuraEffects and auraAttack.namedAnimation(now) local fallback=settings.attackAuraFallback and (named or now<auraAttack.inputUntil)
for _,group in ipairs(groups) do if group.carrier.Parent and group.trail.Parent then local visible=auraAttack.visibleRecord(group)
if now>=group.nextFind then group.native=auraAttack.findNative(group.hand); group.nextFind=now+.5 end local native=group.native local nativeActive=native and native.Parent and native.Enabled==true if group.bladeMap~=states.Blades.visualByTarget then group.trail:Clear()
group.bladeMap=states.Blades.visualByTarget group.active=false end local fitted=visible~=nil and auraAttack.endpoints(group,visible)
local active=settings.attackAuraEffects and fitted and (nativeActive or fallback) or false if active and not group.active then auraAttack.burst(group,visible,now) end
if group.trail.Enabled~=active then group.trail.Enabled=active end if not fitted or not settings.attackAuraEffects then
if group.active or not group.cleared then group.trail:Clear(); group.cleared=true end else group.cleared=false end group.active=active end end end
function auraFit.makeCarrier(source,target,emitters,side,body) local v=Instance.new("Part") v.Name=body and "Preview_BodyAura" or "Preview_Aura" v.Size=target.Size v.Anchored=true v.CanCollide=false
v.CanTouch=false v.CanQuery=false v.CastShadow=false v.Transparency=1 local idle,attack,bindings={},{},{} for _,e in ipairs(emitters) do local clone=e:Clone() if clone then
for _,child in ipairs(clone:GetChildren()) do child:Destroy() end local onlyAttack=not body and auraAttack.attackEmitter(e) clone.Enabled=not onlyAttack and (body or target.Transparency<.99)
local binding={emitter=clone,size=e.Size,rate=e.Rate} if body then clone.Parent=v pcall(function() clone.LockedToPart=true end) pcall(function() clone.VelocityInheritance=0 end)
pcall(function() clone.Shape=Enum.ParticleEmitterShape.Box end) pcall(function() clone.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume end) elseif e.Parent and e.Parent:IsA("Attachment") then
local a=Instance.new("Attachment",v) a.CFrame=e.Parent.CFrame clone.Parent=a binding.attachment=a; binding.frame=e.Parent.CFrame else clone.Parent=v end table.insert(bindings,binding)
table.insert(onlyAttack and attack or idle,clone) end end addRecord("Auras",v,target,CFrame.new(),false,1) local r=states.Auras.records[#states.Auras.records]
r.idleEmitters=idle; r.attackEmitters=attack; r.auraBindings=bindings r.bodyAura=body r.auraAdjustment=auraFit.get(source.Name,side) auraAttack.fitCarrier(r) return r end
local function buildAura(source,rig) local emitters={} if source:IsA("ParticleEmitter") then table.insert(emitters,source) end
for _,e in ipairs(source:GetDescendants()) do if e:IsA("ParticleEmitter") then table.insert(emitters,e) end end if auraFit.isBody(source.Name) then local ch=player.Character
local root=ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")) if root and root:IsA("BasePart") and #emitters>0 then
auraFit.makeCarrier(source,root,emitters,"Body",true) end return end states.Auras.bladeTargets=bladeFit.snapshot(rig) local template=auraAttack.findTemplate(source) for _,side in ipairs({"Left","Right"}) do local t=bladeFit.liveHand(rig,side) if t then
local records={} for _,p in ipairs(parts(t)) do if p.Name:match("^Blade_%d+$") and (#emitters>0 or template) then table.insert(records,auraFit.makeCarrier(source,p,emitters,side,false)) end end
auraAttack.attach(source,t,records,emitters,template) end end end
function cosmeticFit.rigidWorld(r) local pivot=r.fitPivot if pivot and pivot.Parent and r.fitBaseOffset and r.cosmeticAdjustment then
local base=pivot.CFrame:ToObjectSpace(r.target.CFrame*r.fitBaseOffset) return pivot.CFrame*cosmeticFit.transform(base,r.cosmeticAdjustment) end return r.target.CFrame*r.offset end
function cosmeticFit.finish(cat,name,first) if not cosmeticFit.supported[cat] then return end local adj=cosmeticFit.get(cat,name) local s=states[cat] for i=first,#s.records do local r=s.records[i]
r.fitName=name if not r.wingRig and not r.keepUnadjusted and not cosmeticFit.neutral(adj) then r.cosmeticAdjustment=adj if adj.scale~=1 then r.visual.Size=r.visual.Size*adj.scale
local mesh=r.visual:FindFirstChildOfClass("SpecialMesh") if mesh and mesh.MeshType==Enum.MeshType.FileMesh then mesh.Scale=mesh.Scale*adj.scale mesh.Offset=mesh.Offset*adj.scale end
for _,obj in ipairs(r.visual:GetDescendants()) do if obj:IsA("ParticleEmitter") then obj.Size=auraAttack.scaleSequence(obj.Size,adj.scale) end end end if r.fitPivot and r.fitPivot.Parent then
r.fitBaseOffset=r.offset else r.offset=cosmeticFit.transform(r.offset,adj) end r.visual.CFrame=cosmeticFit.rigidWorld(r) end if cosmeticFit.colorSupported[cat] then cosmeticFit.tintRecord(r,cosmeticFit.getColor(cat,name),cosmeticFit.getColorMode(cat,name)) end end end
function cosmeticFit.destroyRecord(r) if r.track then pcall(function() r.track:Stop(0); r.track:Destroy() end) end if r.visual then r.visual:Destroy() end end
function cosmeticFit.appendAccessory(ch,item) local st=states.Accessories local entry=sourceFor("Accessories",item) if not entry then return false,"Model unavailable here" end
local first=#st.records+1 local previousHidden=table.clone(st.hidden) local previousChildren={} for _,obj in ipairs(overlay:GetChildren()) do previousChildren[obj]=true end
local previousItem=st.buildItem st.buildItem=item local ok,built=pcall(function() local made=buildAccessory(entry.object,ch,"Accessories") if not made or #st.records<first then return false end
cosmeticFit.finish("Accessories",item,first) return true end) st.buildItem=previousItem if ok and built then return true,first end for i=#st.records,first,-1 do
cosmeticFit.destroyRecord(st.records[i]) table.remove(st.records,i) end for _,obj in ipairs(overlay:GetChildren()) do if not previousChildren[obj] then obj:Destroy() end end
for p in pairs(st.hidden) do if not previousHidden[p] then local h=hiddenOwners[p] if h then h.owners.Accessories=nil if next(h.owners)==nil then
if p.Parent then p.LocalTransparencyModifier=h.original end hiddenOwners[p]=nil end end st.hidden[p]=nil end end if not ok then warn("[V7.10 Accessory fit]",item,tostring(built)) end
return false,ok and "No compatible parts" or "Model could not be rebuilt" end
function cosmeticFit.accessoryMessage() local st=states.Accessories local built={} for _,r in ipairs(st.records) do if r.fitName and r.visual.Parent then built[r.fitName]=true end end local count=0
for _ in pairs(built) do count+=1 end local failed=0 for _ in pairs(st.itemErrors or {}) do failed+=1 end
return string.format("%d/%d accessories | %d records",count,#accessoryList(st.selected),#st.records) ..(failed>0 and string.format(" | %d item(s) need attention",failed) or "") end
function cosmeticFit.updateAccessory(name) local st=states.Accessories local ch=player.Character if not table.find(accessoryList(st.selected),name) then return false end
if not ch or st.character~=ch or st.rig~=getRig() then return nil end local ok,first=cosmeticFit.appendAccessory(ch,name) st.itemErrors=st.itemErrors or {} if not ok then st.itemErrors[name]=first
st.message=name..": "..first.." (other accessories kept)" return false end for i=first-1,1,-1 do local r=st.records[i] if r.fitName==name then cosmeticFit.destroyRecord(r) table.remove(st.records,i)
end end st.itemErrors[name]=nil if st.missing then st.missing[name]=nil end st.message=cosmeticFit.accessoryMessage() return true end
local function build(cat,name) clear(cat) local s=states[cat]
if not RS:FindFirstChild("Assets") then return false,"Waiting for cosmetic assets" end
if cat=="Accessories" then local ch=player.Character
if not ch or not (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")) then return false,"Waiting for character" end local items=accessoryList(name) local count,missing=0,0
s.missing={}; s.itemErrors={} for _,item in ipairs(items) do local ok,reason=cosmeticFit.appendAccessory(ch,item) if ok then count+=1 else s.itemErrors[item]=reason
if reason=="Model unavailable here" then missing+=1; s.missing[item]=true end end end s.character=ch; s.rig=getRig()
if count==0 then return false,missing>0 and "Model unavailable here" or "No compatible parts" end return true,cosmeticFit.accessoryMessage() end local entry=sourceFor(cat,name)
local source=entry and entry.object local ch=player.Character local rig=getRig() if not source then return false,"Model unavailable here" end if not ch then return false,"Waiting for character" end
if cat=="Blades" or (cat=="Auras" and not auraFit.isBody(source.Name)) or cat=="ODM" or cat=="Canisters" then if not rig then return false,"Waiting for rig" end end s.buildItem=name
if cat=="Blades" then buildBlades(source,rig) elseif cat=="Auras" then
if auraFit.isBody(source.Name) and not (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")) then return false,"Waiting for character" end
buildAura(source,rig) elseif clothingCats[cat] then local animated=cat=="Outfits" and accessoryRig.animationData(source.Name) and source:FindFirstChildWhichIsA("AnimationController",true)
if animated and not cosmeticFit.keepFeet(source,cat) and accessoryRig.root(source) and next(accessoryRig.mounts(source,ch,cat)) then buildWings(source,ch,cat,true) else
local count,covered=bodyGroups(source,ch,cat) if count>0 then hideOutfit(ch,covered,cat,cosmeticFit.keepFeet(source,cat)) end end elseif cat=="ODM" or cat=="Canisters" then buildGear(source,rig,cat)
else buildAccessory(source,ch,cat) end cosmeticFit.finish(cat,name,1) s.buildItem=nil if #s.records==0 then return false,"No compatible parts" end s.rig=rig s.character=ch
return true,string.format("%s | %d parts",name,#s.records) end
local function apply(cat,name) if cat=="Outfits" then if states.Shirts.selected then reset("Shirts") end if states.Pants.selected then reset("Pants") end elseif cat=="Shirts" or cat=="Pants" then
if states.Outfits.selected then reset("Outfits") end end local s=states[cat] if cat=="Accessories" then name=accessoryList(name) if #name==0 then reset(cat); return true end end s.selected=name
local success,ok,msg=pcall(build,cat,name) if not success then clear(cat) s.message="Error: "..tostring(ok) else s.message=msg end s.character=player.Character s.rig=getRig()
s.retry=success and not ok and (msg=="Waiting for rig" or msg=="Waiting for character" or msg=="Waiting for cosmetic assets" or msg=="Model unavailable here" or msg=="No compatible parts")
s.retryAt=os.clock()+3
return success and ok end local values={
Auras={ ["Third Eye"]=1200000,["Vulcan's Grace"]=574000,["Eclipse"]=473000,["Ad Astra"]=189000,["Seraphic"]=110000,["Matrix"]=81000,["Black Flash"]=13500,["Black Flash Aura"]=13500 },
Outfits={ ["Toji's Attire"]=45900,["Primera's Attire"]=19800 }, Blades={ ["Zangetsu"]=22500 },
Accessories={ ["Ulquiorra's Wings"]=45000,["Bambietta's Wings"]=39600,["Cursed Markings"]=9900,["Mahoraga's Wheel"]=6300 }, }
local ownerChoice={Auras={["Monarch's Aura"]=true},Blades={["Kamish's Wrath [R]"]=true,["Kamish's Wrath [L]"]=true},Outfits={["Sung Dripwoo's Attire"]=true}} local extraValues={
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
["Glasses"]=.1,["Goggles"]=.1,["Hardened Blade"]=.1, } values.ODM={ ["Pulsar Gear"]=35,["Sunforge Gear"]=20,["Aincrad Gear"]=90 }
values.Canisters={ ["Pulsar Sheath"]=60,["Sunforge Sheath"]=50,["Aincrad Sheath"]=720 } values.Blades["Pulsar Blade"]=40; values.Blades["Sunforge Blade"]=20
local function keyName(n) return (n:lower():gsub("^attire / ",""):gsub("[^%w]","")) end
local function findEntry(t,name) if not t then return nil end if t[name]~=nil then return t[name] end local key=keyName(name) for k,v in pairs(t) do if keyName(k)==key then return v end end end
local function lookupValue(cat,name) local entry=cat=="Shirts" or cat=="Pants" local lookupCat=entry and "Outfits" or cat if entry and not name:match("^Attire / ") then return nil end
local suffix=entry and " (outfit)" or "" local official=findEntry(values[lookupCat],name) if official~=nil then return official,"Hub"..suffix end
if findEntry(ownerChoice[lookupCat],name) then return nil,"O/C" end if settings.extraValues then local extra=findEntry(extraValues,name) if extra~=nil then return extra,"Community"..suffix end end
return nil end
local function valueLabel(cat,name) local v,source=lookupValue(cat,name) if source=="O/C" then return "O/C | no numeric value" end if not v then return "Unverified value" end
local amount=v>=1000000 and string.format("%.2fM",v/1000000) or (v>=1000 and string.format("%.1fK",v/1000) or string.format("%g",v)) return amount.." keys | "..source end
local function names(cat)
 local entries=catalog(cat)
 local cached=catalogState.nameCache[cat]
 local now=os.clock()
 -- Clothing can stream body groups into an existing model without replacing it.
 if not cached or cached.entries~=entries or cached.extra~=settings.extraValues or (clothingCats[cat] and now>=cached.expires) then
  local items,rank={},{}
  for name,entry in pairs(entries) do
   local compatible=not clothingCats[cat]
   if not compatible then
    local groups=entry.object:GetDescendants(); table.insert(groups,1,entry.object)
    for _,g in ipairs(groups) do
     if (g:IsA("Model") or g:IsA("Folder")) and bodyNames[g.Name] and bodyAllowed(cat,g.Name) then
      local anchor=getPart(g,g.Name) or (g:IsA("Model") and g.PrimaryPart)
      if anchor then for _,p in ipairs(parts(g)) do
       if p.Transparency<1 and (p~=anchor or p:FindFirstChildOfClass("SurfaceAppearance") or p:FindFirstChildOfClass("Decal") or (p:IsA("MeshPart") and p.TextureID~="")) then compatible=true; break end
      end end
     end
     if compatible then break end
    end
   end
   if compatible then
    items[#items+1]=name
    local value,source=lookupValue(cat,name)
    rank[name]=value or (source=="O/C" and -1 or -2)
   end
  end
  cached={entries=entries,items=items,rank=rank,extra=settings.extraValues,expires=now+catalogState.ttl}
  catalogState.nameCache[cat]=cached
 end
 local selected=cat=="Accessories" and accessoryList(states[cat].selected) or {states[cat].selected}
 local sameSelection=cached.selected and #cached.selected==#selected
 if sameSelection then
  for i,name in ipairs(selected) do if cached.selected[i]~=name then sameSelection=false; break end end
 end
 local favorites=catalogState.favorites[cat]
 local favoriteRevision=catalogState.favoriteRevision[cat] or 0
 if cached.result and sameSelection and cached.sort==settings.sortByValue and cached.favorites==favorites and cached.favoriteRevision==favoriteRevision then
  return cached.result,entries
 end
 local out,rank=table.clone(cached.items),table.clone(cached.rank)
 local function include(name)
  if rank[name]==nil then out[#out+1]=name; rank[name]=lookupValue(cat,name) or -2 end
 end
 if cat=="Accessories" and RS:FindFirstChild("Assets") then for name in pairs(requiredWings) do include(name) end end
 for name in pairs(favorites or {}) do include(name) end
 for _,name in ipairs(selected) do include(name) end
 table.sort(out,function(a,b)
  if settings.sortByValue and rank[a]~=rank[b] then return rank[a]>rank[b] end
  if a:lower()==b:lower() then return a<b end
  return a:lower()<b:lower()
 end)
 cached.result=out; cached.selected=selected; cached.sort=settings.sortByValue
 cached.favorites=favorites; cached.favoriteRevision=favoriteRevision
 return out,entries
end local C={
bg=Color3.fromRGB(0,0,0),panel=Color3.fromRGB(10,10,10),tile=Color3.fromRGB(22,22,22),accent=Color3.fromRGB(255,255,255),text=Color3.fromRGB(245,245,245),muted=Color3.fromRGB(184,184,184),
edge=Color3.fromRGB(78,78,78),button=Color3.fromRGB(8,8,8),equip=Color3.fromRGB(235,235,235),remove=Color3.fromRGB(36,36,36) }
function C.ink(background,preferred)
 if background and (background.R*.2126+background.G*.7152+background.B*.0722)>.55 then return C.bg end
 return preferred or C.text
end
function C.surface(button,background,preferred)
 button.BackgroundColor3=background
 button.TextColor3=C.ink(background,preferred)
end
function C.outline(obj,color) local line=Instance.new("UIStroke",obj) line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border line.Color=color or C.edge; line.Thickness=1; line.Transparency=.12 return line
end local gui=Instance.new("ScreenGui") gui.Name="LocalBladePreview_AOTR" gui.AutoLocalize=false gui.ResetOnSpawn=false gui.DisplayOrder=50 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.Parent=pg
local function round(o,r) Instance.new("UICorner",o).CornerRadius=UDim.new(0,r or 8) end
local function frame(parent,pos,size,color) local o=Instance.new("Frame",parent) o.Position=pos; o.Size=size; o.BackgroundColor3=color; o.BorderSizePixel=0 return o end
local function text(parent,kind,value,pos,size,color,bg) local o=Instance.new(kind,parent) o.AutoLocalize=false; o.Position=pos; o.Size=size; o.Text=value
o.Font=kind=="TextButton" and Enum.Font.GothamBold or Enum.Font.GothamMedium o.TextSize=14; o.TextColor3=C.ink(bg,color); o.BorderSizePixel=0 o.TextTransparency=0
o.BackgroundTransparency=bg and 0 or 1 if bg then o.BackgroundColor3=bg; round(o) C.outline(o,bg==C.accent and C.muted or C.edge) end return o end
local panel=frame(gui,UDim2.fromOffset(24,24),UDim2.fromOffset(740,560),C.bg) panel.Active=true; round(panel,14) local stroke=C.outline(panel); stroke.Thickness=1.5
local scale=Instance.new("UIScale",panel) local windowUI={ minW=560,minH=460, w=savedSize and savedSize.w or 800,h=savedSize and savedSize.h or 620,
x=savedPosition and savedPosition.x or 24,y=savedPosition and savedPosition.y or 28, maximized=false,lastCategory="Accessories",searchAll=true,mainButtons={},filter="All",filterButtons={},searchEpoch=0 }
windowUI.categoryLabels={Blades="Blades",Auras="Auras",ODM="ODM Gear",Canisters="Canisters",Outfits="Outfits",Shirts="Shirts",Pants="Pants",Cloaks="Cloaks",Accessories="Accessories"}
windowUI.categoryGroups={{label="EQUIPMENT",items={"Blades","Auras","ODM","Canisters"}},{label="CLOTHING",items={"Outfits","Shirts","Pants","Cloaks"}},{label="ACCESSORIES",items={"Accessories"}}}
windowUI.pageLabels={Home="Home",General="Preferences",Catalog="Catalog",["Wings & Clothing"]="Wings & Clothing",Accessories="Accessories",["Blade Auras"]="Blade Auras",Loadouts="Loadouts",Diagnostics="Diagnostics",Contribute="Contributions",["Titan Grab"]="Titan Grab Escape"}
windowUI.drawerOpen=false; windowUI.settingsGroups={}
function windowUI.viewport() local v=gui.AbsoluteSize if v.X>0 and v.Y>0 then return v end local camera=workspace.CurrentCamera return camera and camera.ViewportSize or Vector2.new(1024,768) end
windowUI.widgets={}
-- Widgets use ScreenGui-local offsets. Input deltas need no top-bar correction;
-- the ScreenGui's usable size already accounts for its safe-area inset.
function windowUI.widgetBounds(row)
 local viewport=windowUI.viewport()
 local size=row.object.AbsoluteSize
 local width=size.X>0 and size.X or row.object.Size.X.Offset
 local height=size.Y>0 and size.Y or row.object.Size.Y.Offset
 local travelX=math.max(0,viewport.X-width)
 local travelY=math.max(0,viewport.Y-height)
 local left=math.min(6,travelX/2)
 local top=math.min(6,travelY/2)
 return left,top,math.max(left,travelX-left),math.max(top,travelY-top)
end
function windowUI.placeWidget(row,x,y)
 local left,top,right,bottom=windowUI.widgetBounds(row)
 x=math.clamp(x,left,right); y=math.clamp(y,top,bottom)
 row.object.Position=UDim2.fromOffset(x,y)
 return x,y
end
function windowUI.layoutWidgets()
 local viewport=windowUI.viewport()
 for key,row in pairs(windowUI.widgets) do
  if row.object.Parent and (not windowUI.widgetDrag or windowUI.widgetDrag.row~=row) then
   local point=session.widgetPositions[key]
   if point then
    local left,top,right,bottom=windowUI.widgetBounds(row)
    windowUI.placeWidget(row,left+point.x*(right-left),top+point.y*(bottom-top))
   else
    windowUI.placeWidget(row,row.default.X.Scale*viewport.X+row.default.X.Offset,row.default.Y.Scale*viewport.Y+row.default.Y.Offset)
   end
  end
 end
end
function windowUI.beginWidget(key,input)
 if windowUI.widgetDrag then return end
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 local row=windowUI.widgets[key]
 if not row or not row.object.Visible then return end
 windowUI.layoutWidgets()
 row.blockedInput=nil; row.suppressUntil=0
 windowUI.widgetDrag={row=row,key=key,input=input,origin=input.Position,
  x=row.object.Position.X.Offset,y=row.object.Position.Y.Offset,moved=false}
end
function windowUI.moveWidget(input,ending)
 local drag=windowUI.widgetDrag
 if not drag or not input then return end
 local mouse=drag.input.UserInputType==Enum.UserInputType.MouseButton1
 local matches=(mouse and (input.UserInputType==Enum.UserInputType.MouseMovement or (ending and input.UserInputType==Enum.UserInputType.MouseButton1)))
  or (not mouse and input==drag.input)
 if not matches then return end
 local position=input.Position
 if mouse then
  if input.UserInputType==Enum.UserInputType.MouseMovement then drag.lastPointer=position
  elseif ending and drag.lastPointer then position=drag.lastPointer end
 end
 local delta=position-drag.origin
 if delta.X*delta.X+delta.Y*delta.Y>=25 then drag.moved=true end
 if drag.moved then windowUI.placeWidget(drag.row,drag.x+delta.X,drag.y+delta.Y) end
end
function windowUI.finishWidget(input)
 local drag=windowUI.widgetDrag
 if not drag then return end
 if input and input~=drag.input and not (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1) then return end
 if input then windowUI.moveWidget(input,true) end
 windowUI.widgetDrag=nil
 local row=drag.row
 if drag.moved then
  -- Activated may arrive before or after InputEnded. Keep the exact released
  -- input blocked as well as a short fallback guard for nil input callbacks.
  row.blockedInput=input or drag.input; row.suppressUntil=os.clock()+.25
  local left,top,right,bottom=windowUI.widgetBounds(row)
  local x,y=windowUI.placeWidget(row,row.object.Position.X.Offset,row.object.Position.Y.Offset)
  session.widgetPositions[drag.key]={x=right>left and (x-left)/(right-left) or 0,y=bottom>top and (y-top)/(bottom-top) or 0}
  saveConfig(false)
 else row.suppressUntil=0 end
end
function windowUI.widgetActivated(key,input)
 local row=windowUI.widgets[key]
 if not row then return true end
 local drag=windowUI.widgetDrag
 if drag and drag.row==row then
  if input and not drag.moved then windowUI.moveWidget(input,true) end
  return not drag.moved
 end
 if input and input==row.blockedInput then return false end
 return os.clock()>=(row.suppressUntil or 0)
end
function windowUI.attachWidget(key,object)
 object.Active=true; object.AnchorPoint=Vector2.zero; object.ZIndex=10
 windowUI.widgets[key]={object=object,default=object.Position}
 connect(object.InputBegan,function(input) windowUI.beginWidget(key,input) end)
end
local function fit() local v=windowUI.viewport() local availW,availH=math.max(1,v.X-16),math.max(1,v.Y-16) local factor=math.min(1,availW/windowUI.minW,availH/windowUI.minH) scale.Scale=factor
local w,h=math.clamp(windowUI.w,windowUI.minW,math.max(windowUI.minW,availW/factor)), math.clamp(windowUI.h,windowUI.minH,math.max(windowUI.minH,availH/factor)) local x,y if windowUI.maximized then
w,h=availW/factor,availH/factor; x,y=8,8 else x=math.clamp(windowUI.x,8,math.max(8,v.X-w*factor-8)) y=math.clamp(windowUI.y,8,math.max(8,v.Y-h*factor-8)) end panel.Size=UDim2.fromOffset(w,h)
panel.Position=UDim2.fromOffset(x,y) windowUI.layoutWidgets() if windowUI.layout then windowUI.layout() end end
function windowUI.saveBounds() if not windowUI.maximized then savedPosition={x=windowUI.x,y=windowUI.y} savedSize={w=windowUI.w,h=windowUI.h} end saveConfig(false) end fit()
local title=text(panel,"TextLabel","ZeroXVN Hub",UDim2.fromOffset(14,5),UDim2.new(1,-138,0,29))
title.TextXAlignment=Enum.TextXAlignment.Left; title.TextSize=19; title.Font=Enum.Font.GothamBold; title.Active=true
local sub=text(panel,"TextLabel","V7.10  |  J: open / minimize",UDim2.fromOffset(15,32),UDim2.new(1,-144,0,17),C.muted) sub.TextXAlignment=Enum.TextXAlignment.Left; sub.TextSize=11
local minimize=text(panel,"TextButton","-",UDim2.new(1,-109,0,10),UDim2.fromOffset(30,30),C.text,C.tile)
local close=text(panel,"TextButton","X",UDim2.new(1,-37,0,10),UDim2.fromOffset(30,30),C.text,C.remove)
windowUI.maximize=text(panel,"TextButton","[]",UDim2.new(1,-73,0,10),UDim2.fromOffset(30,30),C.text,C.equip) minimize.TextSize=20; close.TextSize=17; windowUI.maximize.TextSize=15
windowUI.mainBar=frame(panel,UDim2.fromOffset(12,54),UDim2.new(1,-24,0,38),C.panel) round(windowUI.mainBar,8); C.outline(windowUI.mainBar)
windowUI.categoryBar=Instance.new("ScrollingFrame",panel)
windowUI.categoryBar.Name="CategoryNavigation"; windowUI.categoryBar.Position=UDim2.fromOffset(12,100); windowUI.categoryBar.Size=UDim2.fromOffset(164,360)
windowUI.categoryBar.BackgroundColor3=C.panel; windowUI.categoryBar.BorderSizePixel=0; windowUI.categoryBar.Visible=false; windowUI.categoryBar.Active=true
windowUI.categoryBar.ScrollingDirection=Enum.ScrollingDirection.Y; windowUI.categoryBar.ScrollBarThickness=3; windowUI.categoryBar.ScrollBarImageColor3=C.muted
windowUI.categoryBar.CanvasSize=UDim2.new(); windowUI.categoryBar.AutomaticCanvasSize=Enum.AutomaticSize.Y; windowUI.categoryBar.ZIndex=8
round(windowUI.categoryBar,8); C.outline(windowUI.categoryBar)
do local row=Instance.new("UIListLayout",windowUI.categoryBar)
 row.FillDirection=Enum.FillDirection.Vertical; row.SortOrder=Enum.SortOrder.LayoutOrder; row.Padding=UDim.new(0,4)
 local pad=Instance.new("UIPadding",windowUI.categoryBar)
 pad.PaddingTop=UDim.new(0,7); pad.PaddingBottom=UDim.new(0,7); pad.PaddingLeft=UDim.new(0,6); pad.PaddingRight=UDim.new(0,6)
end
windowUI.categoryToggle=text(panel,"TextButton","Accessories  v",UDim2.fromOffset(12,100),UDim2.fromOffset(144,32),C.text,C.tile); windowUI.categoryToggle.TextSize=12
local search=text(panel,"TextBox","",UDim2.fromOffset(162,100),UDim2.new(1,-286,0,32),C.text,C.tile)
search.PlaceholderText="Search cosmetics..."; search.PlaceholderColor3=C.muted; search.ClearTextOnFocus=false search.TextXAlignment=Enum.TextXAlignment.Left
do local pad=Instance.new("UIPadding",search); pad.PaddingLeft=UDim.new(0,10); pad.PaddingRight=UDim.new(0,8) end
windowUI.searchScope=text(panel,"TextButton","All",UDim2.new(1,-118,0,100),UDim2.fromOffset(106,32),C.text,C.button) windowUI.searchScope.TextSize=12
windowUI.filterBar=frame(panel,UDim2.fromOffset(12,138),UDim2.new(1,-24,0,28),C.bg)
local info=text(panel,"TextLabel","",UDim2.fromOffset(14,171),UDim2.new(1,-28,0,20),C.muted) info.TextXAlignment=Enum.TextXAlignment.Left; info.TextSize=12; info.TextTruncate=Enum.TextTruncate.AtEnd
local anchorButton=text(panel,"TextButton","Anchor: Auto",UDim2.fromOffset(12,195),UDim2.new(1,-24,0,26),C.text,C.tile) anchorButton.Visible=false local list=Instance.new("ScrollingFrame",panel)
list.Position=UDim2.fromOffset(12,207); list.Size=UDim2.new(1,-24,1,-295) list.BackgroundTransparency=1; list.BorderSizePixel=0; list.ScrollBarThickness=6; list.ScrollBarImageColor3=C.muted
list.CanvasSize=UDim2.new(); list.AutomaticCanvasSize=Enum.AutomaticSize.None; list.ScrollingDirection=Enum.ScrollingDirection.Y; list.Active=true
windowUI.listContent=frame(list,UDim2.new(),UDim2.new(1,0,0,0),C.bg)
windowUI.listContent.Name="SmoothScrollContent"; windowUI.listContent.BackgroundTransparency=1; windowUI.listContent.ClipsDescendants=false
local layout=Instance.new("UIListLayout",windowUI.listContent); layout.Padding=UDim.new(0,5); layout.SortOrder=Enum.SortOrder.LayoutOrder
-- Native scrolling owns input and the scrollbar. Only the content is eased,
-- so wheel events cannot be counted twice and touch/drag controls stay native.
windowUI.scroll={current=0,target=0,lastNative=0,wheelUntil=-math.huge,moving=false,manual=false,focused=true,rate=22,epsilon=.2}
function windowUI.scroll.maximum()
 return math.max(0,list.AbsoluteCanvasSize.Y-list.AbsoluteWindowSize.Y)
end
function windowUI.scroll.paint()
 local s=windowUI.scroll
 local offset=(list.CanvasPosition.Y-s.current)/math.max(scale.Scale,.01)
 if math.abs(windowUI.listContent.Position.Y.Offset-offset)>.001 then
  windowUI.listContent.Position=UDim2.fromOffset(0,offset)
 end
end
function windowUI.scroll.stop(preserve)
 local s=windowUI.scroll
 local native=list.CanvasPosition.Y
 -- Honor an explicit navigation/scrollbar jump, but keep a clicked card under
 -- the pointer when interrupting an in-progress wheel animation.
 if preserve and s.moving and math.abs(native-s.lastNative)<.5 then
  native=math.clamp(s.current,0,s.maximum())
  list.CanvasPosition=Vector2.new(list.CanvasPosition.X,native)
 end
 s.current=native; s.target=native; s.lastNative=native
 s.moving=false; s.wheelUntil=-math.huge
 s.paint()
end
function windowUI.scroll.wheel(input)
 local s=windowUI.scroll
 if input.UserInputType==Enum.UserInputType.MouseWheel and input.Position.Z~=0
  and panel.Visible and not windowUI.previewOpen and not windowUI.drawerOpen and not windowUI.grabDrag and s.focused and not s.manual then
  s.wheelUntil=os.clock()+.16
 end
end
function windowUI.scroll.jump(y)
 list.CanvasPosition=Vector2.new(0,math.clamp(y,0,windowUI.scroll.maximum()))
 windowUI.scroll.stop(false)
end
function windowUI.scroll.onScrollbar(input)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 or not panel.Visible or windowUI.previewOpen or windowUI.drawerOpen or windowUI.grabDrag
  or windowUI.scroll.maximum()<=0 then return false end
 local p=input.Position local a=list.AbsolutePosition local size=list.AbsoluteSize
 local width=math.max(6,list.ScrollBarThickness*scale.Scale)
 return p.X>=a.X+size.X-width and p.X<=a.X+size.X and p.Y>=a.Y and p.Y<=a.Y+size.Y
end
function windowUI.scroll.update(dt)
 local s=windowUI.scroll
 if not panel.Visible or windowUI.previewOpen or windowUI.drawerOpen or windowUI.grabDrag or not s.focused then
  if s.moving then s.stop(false) end
  return
 end
 local maximum=s.maximum()
 local native=list.CanvasPosition.Y
 local delta=native-s.lastNative
 if math.abs(delta)>.001 then
  if not s.manual and os.clock()<=s.wheelUntil and native>=0 and native<=maximum then
   s.current=math.clamp(s.current,0,maximum)
   -- A reversal cancels the queued distance in the old direction immediately.
   if s.moving and delta*(s.target-s.current)<0 then
    native=math.clamp(s.current+delta,0,maximum)
    list.CanvasPosition=Vector2.new(list.CanvasPosition.X,native)
   end
   s.target=native; s.moving=math.abs(s.target-s.current)>s.epsilon
  else
   s.current=native; s.target=native; s.moving=false
  end
  s.lastNative=native
 end
 if s.moving then
  s.current=math.clamp(s.current,0,maximum); s.target=math.clamp(s.target,0,maximum)
  local alpha=1-math.exp(-s.rate*math.max(0,dt))
  s.current+=(s.target-s.current)*alpha
  if math.abs(s.target-s.current)<=s.epsilon then s.current=s.target; s.moving=false end
 else s.current=s.target end
 s.paint()
end
function windowUI.scroll.measure()
 local s=windowUI.scroll
 if closed or not list.Parent or not windowUI.listContent.Parent then return end
 -- Measuring the layout instead of the translated frame prevents the smooth
 -- offset from growing the canvas and feeding back into the scroll range.
 local height=layout.AbsoluteContentSize.Y/math.max(scale.Scale,.01)
 if math.abs(list.CanvasSize.Y.Offset-height)>.01 then
  s.stop(true)
  windowUI.listContent.Size=UDim2.new(1,0,0,height)
  list.CanvasSize=UDim2.fromOffset(0,height)
  s.stop(false)
 end
end
function windowUI.scroll.queueMeasure()
 local s=windowUI.scroll
 if s.measureQueued then return end
 s.measureQueued=true
 task.defer(function()
  s.measureQueued=false
  if not closed then s.measure() end
 end)
end
connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"),windowUI.scroll.queueMeasure)
connect(list:GetPropertyChangedSignal("AbsoluteWindowSize"),function()
 windowUI.scroll.stop(true); windowUI.scroll.queueMeasure()
end)
connect(scale:GetPropertyChangedSignal("Scale"),function()
 windowUI.scroll.stop(true); windowUI.scroll.queueMeasure()
end)
connect(UIS.InputChanged,windowUI.scroll.wheel)
connect(UIS.InputBegan,function(input)
 local kind=input.UserInputType
 if kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.Touch then windowUI.scroll.manual=true end
 windowUI.scroll.stop(not windowUI.scroll.onScrollbar(input))
end)
connect(UIS.InputEnded,function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  windowUI.scroll.manual=false
 end
end)
connect(UIS.WindowFocusReleased,function()
 windowUI.scroll.focused=false; windowUI.scroll.manual=false; windowUI.scroll.stop(true)
end)
connect(UIS.WindowFocused,function() windowUI.scroll.focused=true end)

local status=text(panel,"TextLabel","",UDim2.new(0,14,1,-86),UDim2.new(1,-28,0,37),C.muted) status.TextWrapped=true; status.TextSize=12; status.TextXAlignment=Enum.TextXAlignment.Left
local resetTab=text(panel,"TextButton","Clear category",UDim2.new(0,12,1,-43),UDim2.new(.5,-32,0,32),C.text,C.tile)
local resetAll=text(panel,"TextButton","Clear all",UDim2.new(.5,-12,1,-43),UDim2.new(.5,-36,0,32),C.text,C.accent)
windowUI.resize=text(panel,"TextButton","↘",UDim2.new(1,-38,1,-43),UDim2.fromOffset(28,32),C.text,C.button) windowUI.resize.TextSize=20; windowUI.resize.Active=true
windowUI.launcher=Instance.new("ImageButton",gui) windowUI.launcher.Name="MinimizedHubIcon" windowUI.launcher.Size=UDim2.fromOffset(68,68) windowUI.launcher.Position=UDim2.new(0,14,.5,-34)
windowUI.launcher.BackgroundColor3=C.bg windowUI.launcher.BorderSizePixel=0; windowUI.launcher.ScaleType=Enum.ScaleType.Fit
windowUI.launcher.Visible=false; windowUI.launcher.AutoButtonColor=true round(windowUI.launcher,10); C.outline(windowUI.launcher,C.text)
windowUI.launcherFallback=text(windowUI.launcher,"TextLabel","K",UDim2.new(),UDim2.fromScale(1,1),C.text)
windowUI.launcherFallback.TextSize=28; windowUI.launcherFallback.Font=Enum.Font.GothamBold
function windowUI.loadIcon() local asset=type(getcustomasset)=="function" and getcustomasset or (type(getsynasset)=="function" and getsynasset)
if not asset or type(writefile)~="function" then return false end
local encoded="iVBORw0KGgoAAAANSUhEUgAAAFAAAABQBAMAAAB8P++eAAAAMFBMVEX////6/f3w+Prk8/jX7vbO6vbE5/e14PoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACFX45VAAAIFUlEQVR42nWWwXMcx3XGf68XIXZBcuf1LCWRVMSdWSi2RFMhQShViSspylL5klOsyl+SS/6d5O7EviuWHJ5SqRALMBWLtomdWSgxEYmYfrOUhAEFzPMBkmU50Xfs+vX31et6r7vl75/aR6f9LnznR6f/qD8QEuHj/7n1z7x47/Je/PnfWfzkH/62/OKDQFymuwFYeJvG4kT12EQ40sFyecvgyo15WhuENNAbIgpndcjUMfB8fFDQI6/cmP0ryNv7qb49eHP98+7ghh/CxeHpaHBsUY7/l5MLh1xh+vDj/a1uNPrsv6ajoHW+OstXQEVui9QYMbmXUGdrafxXAZPNp7EdXI/hxW6VvOPk+26Dm6OIfD48iR8i14drz5//+58fRukffTeIKO38ToReytg82Nkx07ZaKekyb+5xSQrj7ivLoJqCv7ECvDLOHiySI+Kp4OxZ/exWcXlX0Cg7IZK4E/YUmNcS1TFiNiVCPU5v3w9zVGTSByxj0F6aAY22QNU6HpNACs3apXgKLvFuSC7GW+XDAnoDoIdylVq0smJva+/GTx1iCCBKCE0Bbq6KJ9qVaVtI34fTfJw/bs2YBiVGrfSNAVC7KrhBpuOidWz2n8XBK3NNTIJFMJXBXgGNioCaM0UDmaXwxrZvLZaZEQA3LN6YgZsIbgmP7XLpmpqU37/332f74h4AU3H0oeLWCkJjrIApZpVdGjT30lzb0LIA0zb0W7A0FLzCNMtULDXo7lufVkfC4GL2JDIcJv7oaQPXsmMZdYevj/rDbnTYvVTL9MkX6YWTX26F3rQCNJss7tBXKt6kvibPr4h4fseD9dNX67N6zVP0FAV2bwTwFiOPm+N8c/di6idZs1cY7Z+Gn62FJDGJhjSOe0VtbZ5vlnBKcyau1VSy6W5R6U/LwcWXmvzkRNf9wq9fyJ/wve9dv0Y67J9jJ37SXovrG8fSnYwvBlef+xghHM321FtNzSKl+5huxpgUoxRlVgWP7b5ZCyF7eLvkwX6qEh5NZfzQIJtVIpHVHw900n1uw/bq0Iavfr8+PnntanV8kD13PfzNxvDFIOsTLizj8euDcpUdP3ne3BS7VZAd2hfTQ9Ou2Pi8C+ujJ4X88rUnj/6CuBrc/NVLHB6vf3F1NkzH7XrVavfyhedx/G9bO4x85dcXw4l2frgWm5jAdn6AY8wWB4PtZl5W+2++L7mngzKFRfwPnWShHSPANm4osk1qdmLTbI7zWdlH7Q/6yGy7YLD52XPW7cq7buAb8ugF+81Eu43Crj15uYyPbq5LfPnm8JAwLZaobGMSVeaXW6qgs1ffkiuTd1wmZ8/eKReLuakP1tYffffk43e9Gx94+JOfHH10e+NkYxqiDmVE+9mnr8drG691iVBFF9nGGDyuHnxgk7f/LN3JxDCa1KatBG0BSjiKY7MtwN6Jmc22y+XfLCMKkEyloW0FYO32smhzc8mEXz/bpBCVDACSpHHIGD99f6tZTtcm9a37m9n45xqffvSO54Kwn7u2GSk4rZImBVkzDXYpKNmgoHn2bioNoMF3wXfmvVmxkC2lzdrg8aBPoZ6VoWxnMgX44eXKF9KnxmvyZZvMK6pgBwttyORxHaMiADk0lfe4mEdtICUh+Hgae8uePtxS5UtZFu5KwjHR8WLHMszXsFjn6Ww+E/mKo10EoYI2U08/dI7wGGCgjU2kKICmAegDkjBwQSaKV2DBKbeoT9uA4VQ1ydtxyEoXMI3JjAZdEFj1ufoH9xRHxBtiS/IlvUEt0pCo2wYLsjld0X+6SgnQ2M/JmnkbdQEo/qzQHgwPWoT6XiryG55qnKbZ2Ulelr4QROnFgalBCGqX7mcVYt4QUvSmSmEVfQmRUu9IqqUBD1E9bMaeOpnXbOdZmzJV3U+o5rpyx7MaCNHCrJ/1NZpokChaPMu3fAcT8h4zFzdIAfeqHZRztZiairwsZ1F5XIPINEUHFgBB0anp1pmbs//jmslsc1Y+fR/QPLVzw9wACSBNqYPbNbj1/1IDevRPBjHeMZmSLAEQIO1F2tIQlKP3dpr9935sID5wmbbmVArENZezXMmSxyTRaN6L51GlFDbrHcPPHc1Qd1kVqIoCyQBmTJrVuCIj0QK6RjyLRpudLV3OzQApPbyyqx+UXnk9TiCsAUQkM3VxqPhyobRZfpoSjhqIB4jJXIUiJpF8FhVoQtlfub0fWFBhgLImfatNY7H0pZKZegX5rKg0fbKY7sTezhtf1mAhlBHTaWARiXmEfmfy6mObVT321XgEN/UIQN5SxigzT83yyluLMi/Savw7cPCXnYzoToayLn1oJuuTC/lo9ddHH/5iIza75YejToYdco3gX+7wJVlzkGDJjWKezUVTFfvz1xycIIonIGXVym/3LPjZ8tLO0otqkbz+3QCzlgQhibcK0pK4XE1OtS2r6UITnHeEQvAEosndHPGItXc1aG9Z9XXFmBLaLKFklWMNWtHPPWseVH31NQY4g9gOD2fdcLFk2HWmNlyfnyyg+32MOJTB9UT/q6uy/ovDeLWjE06GNty4xvD30VE3GmyonVQ3FxuenpxEgJEwutp130geMRrEYcf4k5fq1JFSxwiGdF3zDY4RozUMwuJ26hOkxIzoLf5NDmCQCzB+Tnd+Yha7Djv+Zi0ylGFwV5BKKc7PoXKv/iAYNyUoLUg6/6UBXrUZ/48GI3EgO9Evs+F42P0hJTIM59NoJnx91/8fO4UAAmiDRr5dSuDc0k1Ev5Uzvirhq376dv0WDOp8jW9V2AQAAAAASUVORK5CYII="
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" local lookup={} for i=1,#alphabet do lookup[alphabet:byte(i)]=i-1 end local output={} for i=1,#encoded,4 do
local a,b,c,d=lookup[encoded:byte(i)],lookup[encoded:byte(i+1)],lookup[encoded:byte(i+2)],lookup[encoded:byte(i+3)] if a and b then local n=a*262144+b*4096+(c or 0)*64+(d or 0)
output[#output+1]=string.char(math.floor(n/65536)%256) if c then output[#output+1]=string.char(math.floor(n/256)%256) end if d then output[#output+1]=string.char(n%256) end end end
local png=table.concat(output) if #png~=2186 then return false end local ok,path=pcall(function() local file="AOTR_HubIcon_v7_0.png" writefile(file,png) return asset(file) end)
if ok and type(path)=="string" and path~="" then windowUI.launcher.Image=path windowUI.launcherFallback.Visible=false return true end return false end local iconOK,iconLoaded=pcall(windowUI.loadIcon)
if not iconOK or not iconLoaded then warn("[V7.10 UI] Custom image unavailable; using K launcher. J still works.") end
performance.hud=text(gui,"TextLabel","FPS: --",UDim2.new(1,-126,0,12),UDim2.fromOffset(112,28),C.text,C.button) performance.hud.Visible=performance.options.hud
performance.hud.Font=Enum.Font.GothamBold performance.hud.TextSize=14
windowUI.attachWidget("launcher",windowUI.launcher); windowUI.attachWidget("fps",performance.hud); windowUI.layoutWidgets()
windowUI.launcherFallback.ZIndex=11
connect(UIS.InputChanged,function(input) windowUI.moveWidget(input,false) end)
connect(UIS.InputEnded,windowUI.finishWidget)
connect(UIS.WindowFocusReleased,function() windowUI.finishWidget(nil) end)
local tab="Accessories" local settingsTab="Settings & Misc" local performanceTab="FPS & Weather" local buttons={} local settingsPage="Home"
local closePreview local cursorState=nil
local function setVisible(visible) if windowUI.finishGrabSlider then windowUI.finishGrabSlider(nil) end if windowUI.scroll then windowUI.scroll.stop(true) end if windowUI.setCategoryDrawer then windowUI.setCategoryDrawer(false) end windowUI.finishWidget(nil) panel.Visible=visible windowUI.launcher.Visible=not closed close.Modal=visible if visible then fit()
local editor=cosmeticFit.colorUI if editor.panel then editor.open=false; editor.manual=false; editor.panel.Visible=false; editor.dock.Visible=false end
if not cursorState then cursorState={icon=UIS.MouseIconEnabled,behavior=UIS.MouseBehavior} end UIS.MouseIconEnabled=true UIS.MouseBehavior=Enum.MouseBehavior.Default
if windowUI.refreshCatalog then windowUI.refreshCatalog(true) end else
search:ReleaseFocus(); if closePreview then closePreview() end if cursorState then UIS.MouseIconEnabled=cursorState.icon
if UIS.MouseBehavior==Enum.MouseBehavior.Default then UIS.MouseBehavior=cursorState.behavior end cursorState=nil end end end
function windowUI.activeSection()
 if tab==settingsTab then return settingsPage=="Loadouts" and "Loadouts" or settingsTab end
 return tab==performanceTab and performanceTab or "Cosmetics"
end
local function updateStatus() local message if tab==settingsTab then message=storageStatus elseif tab==performanceTab then
message=string.format("FPS: %d | %s | Sky: %s",performance.fps,performance.options.time,performance.options.sky) if performance.failures>0 then message=message.." | Some effects unavailable" end
else message=states[tab].message end if tab=="Accessories" or tab=="Cloaks" then local original,static,loading=0,0,0 for _,r in ipairs(states[tab].records) do if r.wingRig then
if r.mode=="Original clip" or r.mode=="Observed original pose" then original+=1 elseif r.mode=="Original clip: loading" then loading+=1 else static+=1 end end end if original+static+loading>0 then
message=message..string.format(" | Original: %d / Static: %d / Loading: %d",original,static,loading) end end
if tab=="Blades" and catalogState.inProgress(tab,states.Blades.selected) then message=message.." | Kazeshini: In progress" end
status.Text=message for cat,b in pairs(buttons) do
b.Text=(states[cat] and states[cat].selected and "* " or "")..(windowUI.categoryLabels[cat] or cat) C.surface(b,cat==tab and C.accent or C.tile) local outline=b:FindFirstChildOfClass("UIStroke")
if outline then outline.Color=cat==tab and C.muted or C.edge end end
windowUI.categoryToggle.Text=(windowUI.categoryLabels[tab] or "Categories")..(windowUI.drawerOpen and "  ^" or "  v")
local section=windowUI.activeSection() for key,b in pairs(windowUI.mainButtons) do
C.surface(b,key==section and C.accent or C.tile) local outline=b:FindFirstChildOfClass("UIStroke") if outline then outline.Color=key==section and C.muted or C.edge end end end local refresh
local catalogSignature=nil
local function signature(cat)
 local function categorySignature(c)
  local items,entries=names(c) local out={}
  local cached=catalogState.nameCache[c]
  local revision=catalogState.cache[c].revision
  if cached.signatureItems==items and cached.signatureRevision==revision then return cached.signature end
  out[1]=tostring(revision)
  for _,name in ipairs(items) do out[#out+1]=name..(entries[name] and "\tavailable" or "\tunavailable") end
  cached.signatureItems=items; cached.signatureRevision=revision; cached.signature=table.concat(out,"\n")
  return cached.signature
 end
 local rootState=RS:FindFirstChild("Assets") and "assets:" or "waiting:"
 if windowUI.searchAll and (search.Text~="" or windowUI.filter~="All") then local all={} for _,c in ipairs(categories) do all[#all+1]=c.."\n"..categorySignature(c) end
 return rootState..table.concat(all,"\n") end return rootState..categorySignature(cat)
end
local function diagnostic() print("===== ZeroXVN Hub V7.10 DIAGNOSTIC =====") print("PlaceId",game.PlaceId) print("Embedded overnight animation IDs: 45; embedded non-blade mount candidates: 350")
for name,mode in pairs(wingPresets) do print("  WING PRESET",name,mode,"approximate") end for key,value in pairs(anchorMemory) do print("  LEARNED ANCHOR",key,value.body,table.unpack(value.cf)) end
for _,cat in ipairs(categories) do local entries,roots=catalog(cat) local count=0; for _ in pairs(entries) do count+=1 end print(cat,"MODELS",count,"STATUS",states[cat].message)
if #roots==0 then print("  No folders found") end for _,root in ipairs(roots) do print("  FOLDER",root:GetFullName(),"CHILDREN",#root:GetChildren()) local classes={}
for _,obj in ipairs(root:GetChildren()) do classes[obj.ClassName]=(classes[obj.ClassName] or 0)+1 end for class,n in pairs(classes) do print("    CLASS",class,n) end end
local selected=states[cat].selected local selectedItems=cat=="Accessories" and accessoryList(selected) or {selected} for _,name in ipairs(selectedItems) do local entry=entries[name]
print("  SELECTION",name,"SOURCE",entry and entry.object:GetFullName() or "UNAVAILABLE","PARTS",#states[cat].records) if entry and (clothingCats[cat] or cat=="Accessories") then
for _,p in ipairs(parts(entry.object)) do print("    MODEL",p:GetFullName(),"SIZE",p.Size,"TRANSPARENCY",p.Transparency) end end end end for _,r in ipairs(states.Blades.records) do
print("  BLADE",r.side,r.target.Name,"GRIP",r.gripMethod,"SIZE",r.visual.Size,"OFFSET",r.offset) end for _,cat in ipairs(categories) do if cosmeticFit.supported[cat] then
for _,r in ipairs(states[cat].records) do if r.fitName then print("  VISUAL FIT",cat,r.fitName,r.scaleFailed and "Scale unavailable" or "Applied",r.preservedFoot and "Preserved foot" or "") end end
end end for _,r in ipairs(states.Auras.records) do print("  AURA",r.bodyAura and "Body volume" or "Blade","SIZE",r.visual.Size,"ATTACHED",r.target.Name) end
for _,r in ipairs(states.Accessories.records) do
if r.wingRig then print("  ACCESSORY",r.sourceName,"ANCHOR",r.target.Name,"METHOD",r.offsetMode,"ANIMATION",r.mode,"CLIP_ID",r.originalAnimationId or "Not loaded","OFFSET",r.offset,"JOINTS",#r.restJoints,"MATCHED",#r.posePairs) end
end print("===== END DIAGNOSTIC =====") end
local function control(label,callback,color) local b=text(windowUI.listContent,"TextButton",label,UDim2.new(),UDim2.new(1,-7,0,32),C.text,color or C.tile)
b.LayoutOrder=#windowUI.listContent:GetChildren(); b.TextWrapped=true; b.TextSize=13 b.Activated:Connect(callback) end
-- Titan grab controls share the existing main-list and session lifecycle.
function session.grabEscape.paint()
 local g=session.grabEscape local u=g.ui
 if not u or not u.card.Parent then return end
 local speed=g.options.speed local fraction=(speed-g.minSpeed)/(g.maxSpeed-g.minSpeed)
 u.toggle.Text="Auto Titan Grab Escape: "..(g.options.enabled and "ON" or "OFF")
 C.surface(u.toggle,g.options.enabled and C.accent or C.tile)
 u.value.Text=string.format("%d keys/s  |  %d ms",speed,math.round(1000/speed))
 u.fill.Size=UDim2.new(fraction,0,1,0)
 u.knob.Position=UDim2.new(fraction,0,.5,0)
 u.status.Text=g.status
end
function windowUI.grabSliderAt(x)
 local g=session.grabEscape local u=g.ui
 if not u or not u.card.Parent or u.track.AbsoluteSize.X<=0 then return end
 local fraction=math.clamp((x-u.track.AbsolutePosition.X)/u.track.AbsoluteSize.X,0,1)
 g.setSpeed(g.minSpeed+fraction*(g.maxSpeed-g.minSpeed))
end
function windowUI.finishGrabSlider(input)
 local drag=windowUI.grabDrag
 if not drag then return end
 if input and input~=drag.input and not (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1) then return end
 local g=session.grabEscape
 windowUI.grabDrag=nil; g.editing=false
 list.ScrollingEnabled=drag.scrolling and not windowUI.drawerOpen
 if g.options.speed~=drag.speed then saveConfig(false) end
 if not g.heldKey then g.setStatus(g.options.enabled and "Waiting for the titan grab minigame" or "Disabled") end
end
function windowUI.beginGrabSlider(input)
 local g=session.grabEscape local u=g.ui local kind=input.UserInputType
 if (kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch) or windowUI.grabDrag or not panel.Visible or not u or not u.card.Parent then return end
 windowUI.scroll.stop(true)
 windowUI.grabDrag={input=input,speed=g.options.speed,scrolling=list.ScrollingEnabled}
 list.ScrollingEnabled=false; g.editing=true; g.release(os.clock())
 if not g.heldKey then g.setStatus("Adjusting key speed") end
 windowUI.grabSliderAt(input.Position.X)
end
function windowUI.moveGrabSlider(input)
 local drag=windowUI.grabDrag
 if not drag then return end
 if not panel.Visible or not session.grabEscape.ui or not session.grabEscape.ui.card.Parent then windowUI.finishGrabSlider(nil); return end
 if input==drag.input or (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
  windowUI.grabSliderAt(input.Position.X)
 end
end
function windowUI.grabControls()
 local g=session.grabEscape
 local toggle=text(windowUI.listContent,"TextButton","",UDim2.new(),UDim2.new(1,-7,0,34),C.text,C.tile)
 toggle.Name="AutoTitanGrabToggle"; toggle.LayoutOrder=#windowUI.listContent:GetChildren(); toggle.TextSize=13
 toggle.Activated:Connect(function() g.setEnabled(not g.options.enabled); saveConfig(false) end)
 local card=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,112),C.panel)
 card.Name="TitanGrabSpeed"; card.LayoutOrder=#windowUI.listContent:GetChildren(); round(card,8); C.outline(card)
 local label=text(card,"TextLabel","Key speed",UDim2.fromOffset(12,10),UDim2.new(.5,-12,0,22),C.text)
 label.TextXAlignment=Enum.TextXAlignment.Left; label.TextSize=13
 local value=text(card,"TextLabel","",UDim2.new(.5,0,0,10),UDim2.new(.5,-12,0,22),C.muted)
 value.TextXAlignment=Enum.TextXAlignment.Right; value.TextSize=12
 local slower=text(card,"TextButton","-",UDim2.fromOffset(12,46),UDim2.fromOffset(28,30),C.text,C.tile)
 slower.Name="SlowerTitanGrab"; slower.TextSize=19
 local faster=text(card,"TextButton","+",UDim2.new(1,-40,0,46),UDim2.fromOffset(28,30),C.text,C.tile)
 faster.Name="FasterTitanGrab"; faster.TextSize=19
 local track=text(card,"TextButton","",UDim2.fromOffset(54,50),UDim2.new(1,-108,0,22),C.text,C.panel)
 track.Name="TitanGrabSpeedSlider"; track.AutoButtonColor=false; track.BackgroundTransparency=1
 local rail=frame(track,UDim2.new(0,0,.5,-3),UDim2.new(1,0,0,6),C.edge); round(rail,3)
 local fill=frame(rail,UDim2.new(),UDim2.new(0,0,1,0),C.accent); round(fill,3)
 local knob=frame(track,UDim2.new(0,0,.5,0),UDim2.fromOffset(18,18),C.accent)
 knob.AnchorPoint=Vector2.new(.5,.5); round(knob,9)
 local low=text(card,"TextLabel","1 key/s · slower",UDim2.fromOffset(12,85),UDim2.new(.5,-12,0,16),C.muted)
 low.TextSize=11; low.TextXAlignment=Enum.TextXAlignment.Left
 local high=text(card,"TextLabel","20 keys/s · faster",UDim2.new(.5,0,0,85),UDim2.new(.5,-12,0,16),C.muted)
 high.TextSize=11; high.TextXAlignment=Enum.TextXAlignment.Right
 local status=text(windowUI.listContent,"TextLabel",g.status,UDim2.new(),UDim2.new(1,-7,0,40),C.muted)
 status.Name="TitanGrabStatus"; status.LayoutOrder=#windowUI.listContent:GetChildren(); status.TextSize=12
 status.TextWrapped=true; status.TextXAlignment=Enum.TextXAlignment.Left; status.RichText=false
 local hint=text(windowUI.listContent,"TextLabel","Presses the keys currently shown by the titan grab minigame. Pauses while typing, adjusting the slider, or switching away from Roblox.",UDim2.new(),UDim2.new(1,-7,0,46),C.muted)
 hint.Name="TitanGrabHelp"; hint.LayoutOrder=#windowUI.listContent:GetChildren(); hint.TextSize=12
 hint.TextWrapped=true; hint.TextXAlignment=Enum.TextXAlignment.Left
 g.ui={card=card,toggle=toggle,value=value,track=track,fill=fill,knob=knob,status=status}
 track.InputBegan:Connect(windowUI.beginGrabSlider)
 slower.Activated:Connect(function() g.setSpeed(g.options.speed-1); saveConfig(false) end)
 faster.Activated:Connect(function() g.setSpeed(g.options.speed+1); saveConfig(false) end)
 g.paint()
end
-- End titan grab controls.


-- Layout changes move existing containers. Catalog cards and their scroll
-- position survive a resize; only a deliberate page/filter change rebuilds them.
function windowUI.layoutMetrics(width,height,isCatalog,hasAnchor)
 local wide=isCatalog and width>=960
 local left=wide and 188 or 12
 local contentWidth=width-left-12
 local listTop=isCatalog and (hasAnchor and 226 or 195) or 128
 local searchLeft=left+(wide and 0 or 150)
 return {wide=wide,left=left,contentWidth=contentWidth,listTop=listTop,listHeight=math.max(1,height-listTop-88),
  searchLeft=searchLeft,searchWidth=width-searchLeft-124,
  sidebarTop=wide and 100 or 138,sidebarWidth=wide and 164 or 188,sidebarHeight=math.max(96,height-(wide and 188 or 226))}
end
function windowUI.layoutSettingsCards(width)
 local usable=math.max(1,width-7)
 local columns=usable>=680 and 2 or 1
 local cardWidth=math.floor((usable-(columns-1)*8)/columns)
 for _,group in ipairs(windowUI.settingsGroups) do
  if group.frame.Parent then
   local rows=math.ceil(#group.cards/columns)
   group.frame.Size=UDim2.new(1,-7,0,22+rows*72+math.max(0,rows-1)*8)
   for index,card in ipairs(group.cards) do
    local column=(index-1)%columns; local row=math.floor((index-1)/columns)
    card.Position=UDim2.fromOffset(column*(cardWidth+8),22+row*80)
    card.Size=UDim2.fromOffset(cardWidth,72)
   end
  end
 end
end
function windowUI.layout()
 local width,height=panel.Size.X.Offset,panel.Size.Y.Offset
 local isCatalog=tab~=settingsTab and tab~=performanceTab
 local metrics=windowUI.layoutMetrics(width,height,isCatalog,anchorButton.Visible)
 if metrics.wide or not isCatalog or (windowUI.layoutWidth and (width~=windowUI.layoutWidth or height~=windowUI.layoutHeight)) then
  windowUI.drawerOpen=false
 end
 windowUI.layoutWidth=width; windowUI.layoutHeight=height; windowUI.wideNavigation=metrics.wide
 windowUI.categoryToggle.Visible=isCatalog and not metrics.wide
 windowUI.categoryToggle.Text=(windowUI.categoryLabels[tab] or "Categories")..(windowUI.drawerOpen and "  ^" or "  v")
 C.surface(windowUI.categoryToggle,windowUI.drawerOpen and C.accent or C.tile)
 windowUI.categoryBar.Visible=isCatalog and (metrics.wide or windowUI.drawerOpen)
 windowUI.categoryBar.Position=UDim2.fromOffset(12,metrics.sidebarTop)
 windowUI.categoryBar.Size=UDim2.fromOffset(metrics.sidebarWidth,metrics.sidebarHeight)
 -- Only the drawer receives native wheel input while it covers the catalog.
 -- No full-screen hit target remains to intercept input when the drawer closes.
 list.ScrollingEnabled=not windowUI.drawerOpen and not windowUI.grabDrag
 search.Visible=isCatalog; windowUI.searchScope.Visible=isCatalog; windowUI.filterBar.Visible=isCatalog
 search.Position=UDim2.fromOffset(metrics.searchLeft,100); search.Size=UDim2.fromOffset(metrics.searchWidth,32)
 windowUI.searchScope.Position=UDim2.fromOffset(width-118,100)
 windowUI.filterBar.Position=UDim2.fromOffset(metrics.left,138); windowUI.filterBar.Size=UDim2.fromOffset(metrics.contentWidth,28)
 info.Position=UDim2.fromOffset(metrics.left+2,isCatalog and 171 or 102); info.Size=UDim2.fromOffset(metrics.contentWidth-4,20)
 anchorButton.Position=UDim2.fromOffset(metrics.left,195); anchorButton.Size=UDim2.fromOffset(metrics.contentWidth,26)
 list.Position=UDim2.fromOffset(metrics.left,metrics.listTop); list.Size=UDim2.fromOffset(metrics.contentWidth,metrics.listHeight)
 resetTab.Visible=isCatalog
 resetAll.Position=isCatalog and UDim2.new(.5,-12,1,-43) or UDim2.new(0,12,1,-43)
 resetAll.Size=isCatalog and UDim2.new(.5,-36,0,32) or UDim2.new(1,-62,0,32)
 windowUI.layoutSettingsCards(metrics.contentWidth)
end
function windowUI.setCategoryDrawer(open)
 local allowed=tab~=settingsTab and tab~=performanceTab and panel.Visible and not windowUI.previewOpen and panel.Size.X.Offset<960
 local nextOpen=open and allowed or false
 if windowUI.drawerOpen~=nextOpen then windowUI.scroll.stop(true) end
 windowUI.drawerOpen=nextOpen
 windowUI.layout()
end
function windowUI.dismissCategoryDrawer(input)
 if not windowUI.drawerOpen then return end
 local kind=input.UserInputType
 if kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch then return end
 local function contains(object)
  local point,origin,size=input.Position,object.AbsolutePosition,object.AbsoluteSize
  return point.X>=origin.X and point.X<=origin.X+size.X and point.Y>=origin.Y and point.Y<=origin.Y+size.Y
 end
 if not contains(windowUI.categoryBar) and not contains(windowUI.categoryToggle) then windowUI.setCategoryDrawer(false) end
end
function windowUI.settingsHome()
 local sections={
  {title="EVERYDAY USE",pages={{"General","Autosave and menu behavior."},{"Catalog","Values, sorting and equip confirmation."},{"Titan Grab","Automatic titan escape and adjustable key speed."}}},
  {title="APPEARANCE & ANIMATION",pages={{"Wings & Clothing","Scale, wings and clothing adjustments."},{"Accessories","Animations and learned attachment points."},{"Blade Auras","Particles and effects during attacks."}}},
  {title="ADVANCED TOOLS",pages={{"Diagnostics","Refresh the catalog and inspect details."},{"Contribute","Optionally collect local cosmetic data."}}},
 }
 for _,section in ipairs(sections) do
  local container=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,22),C.bg)
  container.BackgroundTransparency=1; container.LayoutOrder=#windowUI.listContent:GetChildren()
  local heading=text(container,"TextLabel",section.title,UDim2.new(),UDim2.new(1,0,0,18),C.muted)
  heading.TextSize=11; heading.Font=Enum.Font.GothamBold; heading.TextXAlignment=Enum.TextXAlignment.Left
  local group={frame=container,cards={}}; table.insert(windowUI.settingsGroups,group)
  for _,entry in ipairs(section.pages) do
   local page=entry[1]
   local card=text(container,"TextButton","",UDim2.new(),UDim2.fromOffset(300,72),C.text,C.tile)
   local name=text(card,"TextLabel",windowUI.pageLabels[page] or page,UDim2.fromOffset(12,8),UDim2.new(1,-42,0,21),C.text)
   name.Font=Enum.Font.GothamBold; name.TextSize=14; name.TextXAlignment=Enum.TextXAlignment.Left
   local detail=text(card,"TextLabel",entry[2],UDim2.fromOffset(12,31),UDim2.new(1,-42,0,33),C.muted)
   detail.TextSize=11; detail.TextWrapped=true; detail.TextXAlignment=Enum.TextXAlignment.Left; detail.TextYAlignment=Enum.TextYAlignment.Top
   local arrow=text(card,"TextLabel",">",UDim2.new(1,-28,0,22),UDim2.fromOffset(18,25),C.muted); arrow.TextSize=18
   table.insert(group.cards,card)
   card.Activated:Connect(function() settingsPage=page; windowUI.scroll.jump(0); refresh() end)
  end
 end
 windowUI.layout()
end
-- Companion editor owns all of its UI and preview instances. It never alters
-- the game's catalog, native avatar preview or customization callbacks.
function cosmeticFit.currentColors()
 local out={} for _,cat in ipairs(cosmeticFit.colorUI.slots) do
  local selection=states[cat].selected
  local items=cat=="Accessories" and accessoryList(selection) or {selection}
  for _,name in ipairs(items) do
   if type(name)=="string" then out[#out+1]={cat=cat,name=name} end
  end
 end return out
end
function cosmeticFit.colorSelected(cat,name)
 if not cosmeticFit.colorSupported[cat] or type(name)~="string" then return false end
 if cat=="Accessories" then return table.find(accessoryList(states.Accessories.selected),name)~=nil end
 return states[cat].selected==name
end
function cosmeticFit.refreshItemColor(cat,name)
 local hex=cosmeticFit.getColor(cat,name) local mode=cosmeticFit.getColorMode(cat,name)
 for _,r in ipairs(states[cat].records) do
  if r.fitName==name then cosmeticFit.tintRecord(r,hex,mode) end
 end
 if cosmeticFit.colorChanged then cosmeticFit.colorChanged(cat,name) end
end
function cosmeticFit.setColor(cat,name,value)
 if not cosmeticFit.colorSelected(cat,name) then return false end
 local hex=value and cosmeticFit.hex(value) or nil
 if value and not hex then return false end
 local row=cosmeticFit.colors[cat] or {}
 row[name]=hex; cosmeticFit.colors[cat]=row
 if not hex and cosmeticFit.colorModes[cat] then cosmeticFit.colorModes[cat][name]=nil end
 cosmeticFit.refreshItemColor(cat,name)
 saveConfig(false)
 return true
end
function cosmeticFit.setColorMode(cat,name,mode)
 if not cosmeticFit.colorSelected(cat,name) or not cosmeticFit.cleanColorMode(mode) then return false end
 if cosmeticFit.getColorMode(cat,name)==mode then return true end
 local row=cosmeticFit.colorModes[cat] or {}; row[name]=mode; cosmeticFit.colorModes[cat]=row
 cosmeticFit.refreshItemColor(cat,name)
 saveConfig(false)
 return true
end
function cosmeticFit.visibleMenu(node)
 local o=node
 while o and o~=pg do
  if o==gui then return false end
  if o:IsA("ScreenGui") and not o.Enabled then return false end
  if o:IsA("GuiObject") and not o.Visible then return false end
  o=o.Parent
 end return o==pg
end
function cosmeticFit.findCustomization()
 for _,o in ipairs(pg:GetDescendants()) do
  if (o:IsA("ScreenGui") or o:IsA("Frame") or o:IsA("ScrollingFrame") or o:IsA("CanvasGroup"))
   and not o:IsDescendantOf(gui) then
   local n=o.Name:lower():gsub("[^%a]","")
   local matched=n=="customization" or n=="customisation" or n=="customize" or n=="customise"
    
   -- Recognize only the named menu containers; do not hook native controls.
   if not matched then
    for _,suffix in ipairs({"menu","frame","panel","gui","ui","screen","window"}) do
     if n=="customization"..suffix or n=="customisation"..suffix then matched=true; break end
    end
   end
   if matched and cosmeticFit.visibleMenu(o) then
    if o:IsA("GuiObject") and o.AbsoluteSize.X>=120 and o.AbsoluteSize.Y>=80 then return o end
    if o:IsA("ScreenGui") then
     for _,child in ipairs(o:GetDescendants()) do
      if (child:IsA("Frame") or child:IsA("ScrollingFrame") or child:IsA("CanvasGroup")) and child.AbsoluteSize.X>=120
       and child.AbsoluteSize.Y>=80 and cosmeticFit.visibleMenu(child) then return o end
     end
    end
   end
  end
 end
end
function cosmeticFit.colorPreview(cat,name)
 local u=cosmeticFit.colorUI
 u.view.CurrentCamera=nil
 for _,o in ipairs(u.view:GetChildren()) do if o:IsA("Model") or o:IsA("Camera") or o:IsA("WorldModel") then o:Destroy() end end
 local source=sourceFor(cat,name)
 if not source then u.previewHint.Text="Model unavailable in this place"; u.previewHint.Visible=true; return end
 local ok,err=pcall(function()
  local src=source.object local model=Instance.new("Model",u.view)
  local count=0 local hex=cosmeticFit.getColor(cat,name) local mode=cosmeticFit.getColorMode(cat,name)
  local root=accessoryRig.root(src) local rest=root and wingRestFrames(src,root)
  for _,p in ipairs(parts(src)) do
   if count>=150 then break end
   local allowed=cat~="Shirts" and cat~="Pants"
   if not allowed then
    local node=p
    while node and node~=src do
     if bodyNames[node.Name] then allowed=bodyAllowed(cat,node.Name); break end
     node=node.Parent
    end
    if not src:FindFirstChildWhichIsA("Model",true) then allowed=true end
   end
   if allowed and p.Transparency<.99 and p.Name~="RootPart" then
    local copy=cleanClone(p)
    if copy then copy.CFrame=rest and rest[p] or p.CFrame; copy.Parent=model; cosmeticFit.bindSkin(cat,src,p,copy); cosmeticFit.tintPart(copy,hex,mode); count+=1 end
   end
  end
  if count==0 then
   model:Destroy(); u.previewHint.Text="No compatible preview mesh"
   if mode=="Solid" then local effects=src:GetDescendants(); effects[#effects+1]=src for _,obj in ipairs(effects) do
    if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
     u.previewHint.Text="Effects only: their shape textures stay intact."; break
    end
   end end
   u.previewHint.Visible=true; return
  end
  local cf,size=model:GetBoundingBox()
  local camera=Instance.new("Camera",u.view); camera.FieldOfView=40; u.view.CurrentCamera=camera
  camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(.35,.15,1).Unit*math.max(size.Magnitude/2,.1)/math.sin(math.rad(20))*1.15,cf.Position)
  u.previewHint.Visible=false
 end)
 if not ok then u.previewHint.Text="Preview unavailable"; u.previewHint.Visible=true; warn("[ZeroXVN Color preview]",err) end
end
function cosmeticFit.updateColorFields()
 local u=cosmeticFit.colorUI local name=u.name
 if not cosmeticFit.colorSelected(u.cat,name) then return end
 local hex=cosmeticFit.getColor(u.cat,name)
 local c=cosmeticFit.colorValue(hex) or Color3.new(1,1,1)
 u.hex.Text=hex or "#FFFFFF"
 u.rgb[1].Text=tostring(math.round(c.R*255)); u.rgb[2].Text=tostring(math.round(c.G*255)); u.rgb[3].Text=tostring(math.round(c.B*255))
 u.swatch.BackgroundColor3=c
 local mode=cosmeticFit.getColorMode(u.cat,name)
 for key,button in pairs(u.modeButtons) do C.surface(button,key==mode and C.accent or C.tile) end
 u.note.Text=hex and ((mode=="Solid" and "Solid color: " or "Preserve texture: ")..hex)
  or (mode=="Solid" and "Solid mode ready: choose a color." or "Original colors and textures")
 u.tip.Text=mode=="Solid" and "Mesh textures removed; effects keep their shape."
  or "Textures stay intact; dark details remain dark."
end
function cosmeticFit.refreshColorEditor()
 local u=cosmeticFit.colorUI
 if not u.panel then return end
 local items=cosmeticFit.currentColors()
 if #items==0 then cosmeticFit.closeColorEditor(); u.dock.Visible=false; return end
 local present=false for _,item in ipairs(items) do if item.cat==u.cat and item.name==u.name then present=true; break end end
 if not present then u.cat=items[1].cat; u.name=items[1].name end
 local scroll=u.itemList.CanvasPosition
 for _,button in ipairs(u.buttons) do button:Destroy() end
 u.buttons={}
 for i,item in ipairs(items) do
  local cat,name=item.cat,item.name
  local selected=cat==u.cat and name==u.name
  local b=text(u.itemList,"TextButton",cat..": "..name,UDim2.new(),UDim2.new(1,-7,0,27),C.text,selected and C.accent or C.tile)
  b.TextSize=12; b.TextTruncate=Enum.TextTruncate.AtEnd; b.LayoutOrder=i; b.ZIndex=32
  b.Activated:Connect(function() u.cat=cat; u.name=name; cosmeticFit.refreshColorEditor() end)
  u.buttons[#u.buttons+1]=b
 end
 u.items=items; u.itemList.CanvasPosition=scroll
 cosmeticFit.updateColorFields()
 if u.open then cosmeticFit.colorPreview(u.cat,u.name) end
end
function cosmeticFit.commitColor(hex)
 local u=cosmeticFit.colorUI local name=u.name
 if not cosmeticFit.colorSelected(u.cat,name) then cosmeticFit.refreshColorEditor(); return end
 if not cosmeticFit.setColor(u.cat,name,hex) then
  u.note.Text="Enter a valid #RRGGBB color"; return
 end
 cosmeticFit.updateColorFields(); cosmeticFit.colorPreview(u.cat,name)
end
function cosmeticFit.openColorEditor(cat,manual,name)
 local u=cosmeticFit.colorUI
 if not u.panel or #cosmeticFit.currentColors()==0 then return end
 if windowUI.setCategoryDrawer then windowUI.setCategoryDrawer(false) end
 if cat and cosmeticFit.colorSupported[cat] then
  name=name or (cat=="Accessories" and (cosmeticFit.focus.Accessories or accessoryList(states.Accessories.selected)[1]) or states[cat].selected)
  if cosmeticFit.colorSelected(cat,name) then u.cat=cat; u.name=name end
 end
 if manual then setVisible(false) end
 if not cursorState then cursorState={icon=UIS.MouseIconEnabled,behavior=UIS.MouseBehavior} end
 UIS.MouseIconEnabled=true; UIS.MouseBehavior=Enum.MouseBehavior.Default
 u.manual=manual==true; u.open=true; u.panel.Visible=true; u.dock.Visible=false
 cosmeticFit.refreshColorEditor()
end
function cosmeticFit.closeColorEditor()
 local u=cosmeticFit.colorUI local returnToHub=u.open and u.manual
 u.open=false; u.manual=false; u.panel.Visible=false
 u.nextCheck=0
 if returnToHub and not closed then setVisible(true)
 elseif not panel.Visible then setVisible(false) end
end
function cosmeticFit.makeColorEditor()
 local u=cosmeticFit.colorUI
 u.dock=text(gui,"TextButton","ZeroXVN | Cosmetic colors",UDim2.new(1,-14,.5,-20),UDim2.fromOffset(232,40),C.text,C.accent)
 u.dock.AnchorPoint=Vector2.new(1,.5); u.dock.Visible=false; u.dock.ZIndex=30; u.dock.TextWrapped=true
 u.dock.Activated:Connect(function() cosmeticFit.openColorEditor(nil,false) end)
 u.panel=frame(gui,UDim2.new(1,-14,.5,0),UDim2.fromOffset(316,496),C.bg)
 u.panel.Name="ZeroXVN_LocalCosmeticColors"; u.panel.AnchorPoint=Vector2.new(1,.5); u.panel.Visible=false; u.panel.Active=true; u.panel.ZIndex=30
 round(u.panel,12); C.outline(u.panel); u.scale=Instance.new("UIScale",u.panel)
 local function label(kind,value,x,y,w,h,bg)
  local obj=text(u.panel,kind,value,UDim2.fromOffset(x,y),UDim2.fromOffset(w,h),C.text,bg)
  obj.ZIndex=31; return obj
 end
 local title=label("TextLabel","Cosmetic colors",10,5,258,30); title.Font=Enum.Font.GothamBold; title.TextSize=16
 local closeButton=label("TextButton","X",278,7,28,28,C.remove); closeButton.Modal=true
 closeButton.Activated:Connect(cosmeticFit.closeColorEditor)
 u.buttons={}
 u.itemList=Instance.new("ScrollingFrame",u.panel)
 u.itemList.Name="EquippedCosmetics"; u.itemList.Position=UDim2.fromOffset(10,40); u.itemList.Size=UDim2.fromOffset(296,84)
 u.itemList.BackgroundTransparency=1; u.itemList.BorderSizePixel=0; u.itemList.ScrollBarThickness=4
 u.itemList.ScrollingDirection=Enum.ScrollingDirection.Y; u.itemList.CanvasSize=UDim2.new(); u.itemList.AutomaticCanvasSize=Enum.AutomaticSize.Y; u.itemList.ZIndex=31
 local layout=Instance.new("UIListLayout",u.itemList); layout.Padding=UDim.new(0,3); layout.SortOrder=Enum.SortOrder.LayoutOrder
 u.view=Instance.new("ViewportFrame",u.panel)
 u.view.Position=UDim2.fromOffset(10,132); u.view.Size=UDim2.fromOffset(296,132); u.view.BackgroundColor3=C.panel; u.view.BorderSizePixel=0; u.view.ZIndex=31
 round(u.view,6); u.view.Ambient=Color3.fromRGB(190,190,190); u.view.LightColor=Color3.new(1,1,1); u.view.LightDirection=Vector3.new(-1,-1,-1)
 u.previewHint=text(u.view,"TextLabel","",UDim2.new(),UDim2.fromScale(1,1),C.muted); u.previewHint.TextWrapped=true; u.previewHint.ZIndex=32
 u.modeButtons={}
 for i,item in ipairs({{"Texture","Preserve texture"},{"Solid","Solid color"}}) do
  local mode=item[1]
  local button=label("TextButton",item[2],10+(i-1)*151,271,145,28,C.tile); button.TextSize=12
  u.modeButtons[mode]=button
  button.Activated:Connect(function()
   if cosmeticFit.setColorMode(u.cat,u.name,mode) then cosmeticFit.updateColorFields(); cosmeticFit.colorPreview(u.cat,u.name) end
  end)
 end
 u.hex=label("TextBox","#FFFFFF",10,307,111,30,C.tile); u.hex.ClearTextOnFocus=false
 u.swatch=frame(u.panel,UDim2.fromOffset(128,307),UDim2.fromOffset(30,30),Color3.new(1,1,1)); u.swatch.ZIndex=31; round(u.swatch,5); C.outline(u.swatch)
 local hexApply=label("TextButton","Apply HEX",165,307,141,30,C.accent)
 local function applyHex() local hex=cosmeticFit.hex(u.hex.Text) if hex then cosmeticFit.commitColor(hex) else u.note.Text="Use #RRGGBB" end end
 hexApply.Activated:Connect(applyHex)
 u.hex.FocusLost:Connect(function(enterPressed) if enterPressed then applyHex() end end)
 u.rgb={}
 for i,key in ipairs({"R","G","B"}) do
  local x=10+(i-1)*64
  local k=label("TextLabel",key,x,345,15,28); k.TextSize=12
  local field=label("TextBox","255",x+16,345,44,28,C.tile); field.ClearTextOnFocus=false; field.TextSize=12; u.rgb[i]=field
 end
 local rgbApply=label("TextButton","Apply RGB",208,345,98,28,C.accent); rgbApply.TextSize=12
 rgbApply.Activated:Connect(function()
  local a={}
  for _,f in ipairs(u.rgb) do local n=tonumber(f.Text) if not n or n~=n or n<0 or n>255 then u.note.Text="RGB must be 0-255"; return end a[#a+1]=math.round(n) end
  cosmeticFit.commitColor(string.format("#%02X%02X%02X",a[1],a[2],a[3]))
 end)
 for i,hex in ipairs({"#FFFFFF","#151515","#B92F45","#316BC8","#24A47E","#9C5BD0","#E1B354","#A4B6CC"}) do
  local value=hex local sw=label("TextButton","",10+(i-1)*37,380,32,27,cosmeticFit.colorValue(value))
  sw.Activated:Connect(function() cosmeticFit.commitColor(value) end)
 end
 local restore=label("TextButton","Restore original appearance",10,415,296,28,C.tile)
 restore.Activated:Connect(function() cosmeticFit.commitColor(nil) end)
 u.note=label("TextLabel","Original colors",10,445,296,19); u.note.TextSize=11
 u.tip=label("TextLabel","",10,468,296,20); u.tip.TextSize=10; u.tip.TextColor3=C.muted; u.tip.TextWrapped=true
end
function cosmeticFit.tickColorEditor()
 local u=cosmeticFit.colorUI
 if not u.panel or os.clock()<u.nextCheck then return end
 u.nextCheck=os.clock()+1
 local items=cosmeticFit.currentColors()
 local key={} for _,item in ipairs(items) do key[#key+1]=item.cat.."|"..item.name end
 local signature=table.concat(key,";")
 if u.signature~=signature then
  u.signature=signature
  cosmeticFit.refreshColorEditor()
 end
 local native=nil
 if settings.clothingColorDock and #items>0 and not panel.Visible then native=cosmeticFit.findCustomization() end
 if u.open and not u.manual and not native then cosmeticFit.closeColorEditor() end
 local visible=#items>0 and not panel.Visible
 u.dock.Visible=visible and native~=nil and not u.open
 u.panel.Visible=visible and u.open
 local v=windowUI.viewport()
 u.scale.Scale=math.clamp(math.min((v.X-28)/316,(v.Y-28)/496),.5,1)
end
function performance.controls() local o=performance.options
local function changed() performance.apply() performance.nextMenuCheck=0 if performance.hud then performance.hud.Visible=o.hud end saveConfig(true); refresh() end
local function heading(label) local h=text(windowUI.listContent,"TextLabel",label,UDim2.new(),UDim2.new(1,-7,0,26),C.muted) h.LayoutOrder=#windowUI.listContent:GetChildren() h.Font=Enum.Font.GothamBold h.TextSize=13
h.TextXAlignment=Enum.TextXAlignment.Left end
local function toggleOption(key,label) control(label..": "..(o[key] and "ON" or "OFF"),function() o[key]=not o[key]; changed() end,o[key] and C.accent or C.tile) end heading("PERFORMANCE PRESETS")
control("Balanced FPS boost",function() performance.preset("Balanced"); changed() end,C.equip) control("Maximum FPS boost",function() performance.preset("Maximum"); changed() end,C.equip)
control("Restore performance defaults",function() performance.preset("Original"); changed() end) heading("INDIVIDUAL OPTIONS") toggleOption("shadows","Disable dynamic shadows")
toggleOption("postEffects","Disable bloom & sun rays") toggleOption("thumbnails","Disable catalog 3D thumbnails") toggleOption("lightMenu","Reduce background catalog updates")
control("Cosmetic particles: "..math.round(o.particles*100).."% | change",function() local values={1,.5,.25,0} local index=table.find(values,o.particles) or 1
o.particles=values[index%#values+1]; changed() end,o.particles<1 and C.accent or C.tile) toggleOption("hud","Show FPS counter") heading("TIME OF DAY | LOCAL")
for _,mode in ipairs(performance.times) do local selected=mode control((o.time==selected and "* " or "")..selected,function() o.time=selected; changed() end,o.time==selected and C.accent or C.tile)
end heading("SKY / CLOUD COVER | LOCAL") for _,mode in ipairs(performance.skies) do local selected=mode control((o.sky==selected and "* " or "")..selected,function() o.sky=selected; changed()
end,o.sky==selected and C.accent or C.tile) end control("Restore original lighting & sky",function() o.time="Original"; o.sky="Original"; changed() end)
control("Reset all FPS & weather settings",function() performance.preset("Original"); o.time="Original"; o.sky="Original"; o.hud=false changed() end,C.remove)
local note=text(windowUI.listContent,"TextLabel","Local rendering only. No changes to fog, gameplay or other players. FPS gains vary by device. Closing the script restores changed scene properties.",UDim2.new(),UDim2.new(1,-7,0,66),C.muted)
note.LayoutOrder=#windowUI.listContent:GetChildren(); note.TextWrapped=true; note.TextSize=12 end
function bladeFit.rebuild(name) if states.Blades.selected==name then apply("Blades",name) end saveConfig(false) refresh() end
function bladeFit.controls() local name=states.Blades.selected if type(name)~="string" then return end control((bladeFit.expanded and "Hide" or "Show").." blade adjustments | "..name,function()
bladeFit.expanded=not bladeFit.expanded windowUI.scroll.jump(0); refresh() end,C.accent) if not bladeFit.expanded then return end
control("Adjusting: "..bladeFit.side.." | switch hand",function() local modes={"Both","Left","Right"} local i=table.find(modes,bladeFit.side) or 1 bladeFit.side=modes[i%#modes+1]; refresh() end)
for _,field in ipairs({{"scale","Scale"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}) do
local key,label=field[1],field[2] local left=bladeFit.get(name,"Left")[key] local right=bladeFit.get(name,"Right")[key] local value=bladeFit.side=="Right" and right or left
local display=string.format("%.2f",value) if bladeFit.side=="Both" and math.abs(left-right)>.001 then display=string.format("L %.2f / R %.2f",left,right) end
local row=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,34),C.tile) round(row,6); C.outline(row); row.LayoutOrder=#windowUI.listContent:GetChildren()
local caption=text(row,"TextLabel",label.."  "..display,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true for i,sign in ipairs({-1,1}) do
local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button) b.TextSize=18
b.Activated:Connect(function() bladeFit.change(name,key,sign); bladeFit.rebuild(name) end) end end
control("Reset adjustments ("..bladeFit.side..")",function() bladeFit.reset(name); bladeFit.rebuild(name) end) end
function auraFit.rebuild(name) if states.Auras.selected==name then apply("Auras",name) end saveConfig(false) refresh() end
function auraFit.controls() local name=states.Auras.selected if type(name)~="string" then return end local body=auraFit.isBody(name)
control((auraFit.expanded and "Hide" or "Show").." aura adjustments | "..name,function() auraFit.expanded=not auraFit.expanded windowUI.scroll.jump(0); refresh() end,C.accent)
if not auraFit.expanded then return end control("Hide original blade aura: "..(settings.hideOriginalBladeAura and "ON" or "OFF"),function()
settings.hideOriginalBladeAura=not settings.hideOriginalBladeAura if not settings.hideOriginalBladeAura then auraFit.restoreOriginal() end auraFit.nextOriginalScan=0 saveConfig(true); refresh()
end,settings.hideOriginalBladeAura and C.accent or C.tile) if body then control("Mount: Full character (body volume)",function() diagnostic() end) else
control("Adjusting: "..auraFit.side.." | switch hand",function() local modes={"Both","Left","Right"} local i=table.find(modes,auraFit.side) or 1 auraFit.side=modes[i%#modes+1]; refresh() end) end
local fields={{"scale","Aura size"},{"particle","Particle size"},{"rate","Particle density"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}
if not body then table.insert(fields,{"trailSpan","Attack trail span (1x = full weapon)"}) table.insert(fields,{"trailTime","Attack trail duration"}) end for _,field in ipairs(fields) do
local key,label=field[1],field[2] local left=auraFit.get(name,body and "Body" or "Left")[key] local right=auraFit.get(name,"Right")[key]
local value=not body and auraFit.side=="Right" and right or left local display=string.format("%.2f",value)
if not body and auraFit.side=="Both" and math.abs(left-right)>.001 then display=string.format("L %.2f / R %.2f",left,right) end local row=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,34),C.tile)
round(row,6); C.outline(row); row.LayoutOrder=#windowUI.listContent:GetChildren() local caption=text(row,"TextLabel",label.."  "..display,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true for i,sign in ipairs({-1,1}) do
local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button) b.TextSize=18
b.Activated:Connect(function() auraFit.change(name,key,sign); auraFit.rebuild(name) end) end end
control("Reset aura adjustments ("..(body and "Body" or auraFit.side)..")",function() auraFit.reset(name); auraFit.rebuild(name) end) end
function cosmeticFit.rebuild(cat,name) local selection=states[cat].selected if selection then if cat=="Accessories" and name then local result=cosmeticFit.updateAccessory(name)
if result==nil then apply(cat,selection) end else apply(cat,selection) end end saveConfig(false) local scroll=list.CanvasPosition refresh() windowUI.scroll.jump(scroll.Y) end
function cosmeticFit.fields(cat,name) local v=cosmeticFit.get(cat,name)
for _,field in ipairs({{"scale","Scale"},{"x","Position X"},{"y","Position Y"},{"z","Position Z"},{"pitch","Rotation X"},{"yaw","Rotation Y"},{"roll","Rotation Z"}}) do
local key,label=field[1],field[2] local row=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,34),C.tile) round(row,6); C.outline(row); row.LayoutOrder=#windowUI.listContent:GetChildren()
local unit=key=="scale" and "x" or ((key=="pitch" or key=="yaw" or key=="roll") and " deg" or "")
local caption=text(row,"TextLabel",label.."  "..string.format("%.2f",v[key])..unit,UDim2.fromOffset(6,0),UDim2.new(1,-82,1,0),C.text)
caption.TextXAlignment=Enum.TextXAlignment.Left; caption.TextSize=13; caption.TextWrapped=true for i,sign in ipairs({-1,1}) do
local b=text(row,"TextButton",sign<0 and "-" or "+",UDim2.new(1,i==1 and -72 or -36,0,3),UDim2.fromOffset(31,28),C.text,C.button) b.TextSize=18 b.Activated:Connect(function()
cosmeticFit.change(cat,name,key,sign) cosmeticFit.rebuild(cat,name) end) end end control("Reset adjustments | "..name,function() cosmeticFit.reset(cat,name) cosmeticFit.rebuild(cat,name) end) end
function cosmeticFit.openAccessory(name) if not table.find(accessoryList(states.Accessories.selected),name) then return end tab="Accessories"; windowUI.lastCategory=tab; windowUI.filter="All"
if search.Text~="" then search.Text="" end cosmeticFit.accessoryExpanded[name]=true cosmeticFit.focus.Accessories=name refresh() windowUI.scroll.jump(0) end
function cosmeticFit.controls(cat) if not cosmeticFit.supported[cat] then return end local selection=states[cat].selected if cat=="Accessories" then local items=accessoryList(selection)
local open=cosmeticFit.accessoryExpanded for name in pairs(open) do if not table.find(items,name) then open[name]=nil end end if #items==0 then return end local focus=cosmeticFit.focus.Accessories
local index=focus and table.find(items,focus) if index and index>1 then table.remove(items,index); table.insert(items,1,focus) end
local heading=text(windowUI.listContent,"TextLabel","Equipped accessories | edit individually",UDim2.new(),UDim2.new(1,-7,0,26),C.muted) heading.LayoutOrder=#windowUI.listContent:GetChildren(); heading.TextSize=12
for _,item in ipairs(items) do local name=item local expanded=open[name]==true local errorText=states.Accessories.itemErrors and states.Accessories.itemErrors[name]
control((expanded and "Close adjustments | " or "Edit adjustments | ")..name,function() open[name]=not expanded or nil local scroll=list.CanvasPosition refresh() windowUI.scroll.jump(scroll.Y)
end,expanded and C.accent or C.tile) if expanded then if errorText then local warning=text(windowUI.listContent,"TextLabel",errorText,UDim2.new(),UDim2.new(1,-7,0,28),C.muted)
warning.LayoutOrder=#windowUI.listContent:GetChildren(); warning.TextWrapped=true; warning.TextSize=11 end control("Color / texture mode | "..name,function() cosmeticFit.openColorEditor("Accessories",true,name) end,C.accent) cosmeticFit.fields("Accessories",name) end end return end local name=selection
if type(name)~="string" then return end
if cosmeticFit.colorSupported[cat] then control("Color / texture mode | "..name,function() cosmeticFit.openColorEditor(cat,true,name) end,C.accent) end
control((cosmeticFit.expanded[cat] and "Hide" or "Show").." visual adjustments | "..name,function() cosmeticFit.expanded[cat]=not cosmeticFit.expanded[cat]
windowUI.scroll.jump(0); refresh() end,C.accent) if cosmeticFit.expanded[cat] then cosmeticFit.fields(cat,name) end end
local function loadSelection(selected,anchor) accessoryAnchor=table.find(anchors,anchor) and anchor or "Auto" selected=validSelection(selected) for _,cat in ipairs(categories) do reset(cat) end
for _,cat in ipairs(categories) do if selected[cat] then apply(cat,selected[cat]) end end end local previewModal=nil closePreview=function()
if previewModal then previewModal:Destroy(); previewModal=nil end windowUI.previewOpen=false end
local function selectedItem(cat,name) return cat=="Accessories" and table.find(accessoryList(states[cat].selected),name)~=nil or states[cat].selected==name end
local function chooseItem(cat,name) local ok if cat=="Accessories" then local selected=accessoryList(states[cat].selected) local index=table.find(selected,name)
if index then table.remove(selected,index) else table.insert(selected,name) end ok=apply(cat,selected) else ok=apply(cat,name) end saveConfig(false); refresh()
if ok and settings.autoHide then setVisible(false) end end
local function openPreview(cat,name) closePreview() search:ReleaseFocus() local entry=sourceFor(cat,name) if not entry then states[cat].message="Model unavailable"; updateStatus(); return end
windowUI.scroll.stop(true); windowUI.previewOpen=true
windowUI.setCategoryDrawer(false)
local modal=frame(panel,UDim2.new(),UDim2.fromScale(1,1),C.bg) previewModal=modal; modal.ZIndex=20; modal.Active=true; round(modal,14)
local function label(kind,value,pos,size,color,bg) local o=text(modal,kind,value,pos,size,color,bg); o.ZIndex=21; return o end
local heading=label("TextLabel",name,UDim2.fromOffset(18,8),UDim2.new(1,-36,0,54),C.text) heading.TextWrapped=true; heading.TextSize=18; heading.Font=Enum.Font.GothamBold
local meta=label("TextLabel",cat.." | "..valueLabel(cat,name)..(catalogState.inProgress(cat,name) and " | In progress" or ""),UDim2.fromOffset(12,62),UDim2.new(1,-24,0,24),C.muted) meta.TextWrapped=true local view=Instance.new("ViewportFrame",modal)
view.Position=UDim2.fromOffset(18,94); view.Size=UDim2.new(1,-36,1,-193) view.BackgroundColor3=C.panel; view.BorderSizePixel=0; view.ZIndex=21; round(view,10)
view.Ambient=Color3.fromRGB(180,180,180); view.LightColor=Color3.new(1,1,1) view.LightDirection=Vector3.new(-1,-1,-1) local world=Instance.new("WorldModel",view)
local camera=Instance.new("Camera",view); camera.FieldOfView=40; view.CurrentCamera=camera local visual=Instance.new("Model",world)
local hint="Static 3D view; pose and effects may differ when equipped." local success,err=pcall(function() local src=entry.object local sourceParts=parts(src) local rest=nil
if cat=="Accessories" or cat=="Cloaks" then local root=accessoryRig.root(src) if root then rest=wingRestFrames(src,root) end end
local function partAllowed(p) if cat~="Shirts" and cat~="Pants" then return true end local node=p while node and node~=src do if bodyNames[node.Name] then return bodyAllowed(cat,node.Name) end
node=node.Parent end return true end local count=0 for _,p in ipairs(sourceParts) do if count>=150 then hint="Partial view: 150-part limit."; break end
if p.Transparency<.99 and p.Name~="RootPart" and partAllowed(p) then local copy=cleanClone(p) if copy then copy.CFrame=rest and rest[p] or p.CFrame copy.Parent=visual; cosmeticFit.bindSkin(cat,src,p,copy); if cosmeticFit.colorSupported[cat] then cosmeticFit.tintPart(copy,cosmeticFit.getColor(cat,name),cosmeticFit.getColorMode(cat,name)) end count+=1 end end end
if #visual:GetChildren()==0 then hint="No visible mesh for preview." local emitter=src:IsA("ParticleEmitter") and src or src:FindFirstChildWhichIsA("ParticleEmitter",true)
if emitter and emitter.Texture~="" then local icon=Instance.new("ImageLabel",view) icon.BackgroundTransparency=1; icon.Size=UDim2.fromOffset(120,120)
icon.AnchorPoint=Vector2.new(.5,.5); icon.Position=UDim2.fromScale(.5,.5) icon.Image=emitter.Texture; icon.ScaleType=Enum.ScaleType.Fit; icon.ZIndex=22
hint="Particle texture (not an effect simulation)." end return end local cf,size=visual:GetBoundingBox() local center=cf.Position local radius=math.max(size.Magnitude/2,.1)
local dist=radius/math.sin(math.rad(camera.FieldOfView/2))*1.15 local direction=Vector3.new(.35,.18,1).Unit
local function aim() camera.CFrame=CFrame.lookAt(center+direction*dist,center) end aim() local rotate=label("TextButton","Rotate view",UDim2.new(0,18,1,-91),UDim2.fromOffset(112,28),C.text,C.tile)
rotate.Activated:Connect(function() direction=CFrame.Angles(0,math.rad(45),0):VectorToWorldSpace(direction); aim() end) end) if not success then hint="Preview unavailable"; warn("[Preview]",err) end
local note=label("TextLabel",hint,UDim2.new(0,138,1,-93),UDim2.new(1,-150,0,32),C.muted) note.TextWrapped=true; note.TextSize=11
local cancel=label("TextButton","Cancel",UDim2.new(0,18,1,-47),UDim2.new(.5,-26,0,35),C.text,C.tile)
local confirm=label("TextButton",selectedItem(cat,name) and "Remove" or "Equip",UDim2.new(.5,8,1,-47),UDim2.new(.5,-26,0,35),C.text,C.accent) cancel.Activated:Connect(closePreview)
confirm.Activated:Connect(function() closePreview() if selectedItem(cat,name) and cat~="Accessories" then reset(cat); saveConfig(false); refresh() else chooseItem(cat,name) end end) end
local thumbnailQueue={}
windowUI.catalogGrid={groups={},resident={},wanted={},byCategory={},nextTick=0,stamp=0,minWidth=176,cellHeight=118,gap=6,maxColumns=6,maxResident=64}
-- Catalog geometry is independent from the full-width controls above each grid.
function windowUI.catalogGrid.metrics(width,count)
 local grid=windowUI.catalogGrid
 width=math.max(1,width)
 local columns=math.clamp(math.floor((width+grid.gap)/(grid.minWidth+grid.gap)),1,grid.maxColumns)
 local cellWidth=(width-(columns-1)*grid.gap)/columns
 local rows=math.ceil(count/columns)
 return columns,cellWidth,rows>0 and rows*grid.cellHeight+(rows-1)*grid.gap or 0
end
function windowUI.catalogGrid.range(origin,top,bottom,columns,count,factor,padding)
 local grid=windowUI.catalogGrid
 if count==0 or columns<1 or factor<=0 then return 1,0 end
 local step=(grid.cellHeight+grid.gap)*factor
 local firstRow=math.max(0,math.ceil((top-padding-origin-grid.cellHeight*factor)/step))
 local lastRow=math.min(math.ceil(count/columns)-1,math.floor((bottom+padding-origin)/step))
 if firstRow>lastRow then return 1,0 end
 return firstRow*columns+1,math.min(count,(lastRow+1)*columns)
end
function windowUI.catalogGrid.create(category)
 local container=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,0),C.bg)
 container.Name=category.."CatalogGrid"; container.BackgroundTransparency=1
 container.LayoutOrder=#windowUI.listContent:GetChildren()
 local cells=Instance.new("UIGridLayout",container)
 cells.SortOrder=Enum.SortOrder.LayoutOrder; cells.FillDirection=Enum.FillDirection.Horizontal
 cells.CellPadding=UDim2.fromOffset(windowUI.catalogGrid.gap,windowUI.catalogGrid.gap)
 local group={frame=container,layout=cells,items={},columns=1}
 table.insert(windowUI.catalogGrid.groups,group)
 return group
end
function windowUI.catalogGrid.reflow()
 local grid=windowUI.catalogGrid
 local factor=math.max(scale.Scale,.01)
 local width=(list.AbsoluteSize.X>0 and list.AbsoluteSize.X/factor or panel.Size.X.Offset-24)-7
 for _,group in ipairs(grid.groups) do
  if group.frame.Parent then
   local columns,cellWidth,height=grid.metrics(width,#group.items)
   group.columns=columns
   group.layout.FillDirectionMaxCells=columns
   group.layout.CellSize=UDim2.fromOffset(cellWidth,grid.cellHeight)
   group.frame.Size=UDim2.new(1,-7,0,height)
  end
 end
 grid.nextTick=0
end
function windowUI.catalogGrid.clampScroll()
 -- Preserve the current offset; only shorten it when the new canvas is smaller.
 local maximum=math.max(0,list.AbsoluteCanvasSize.Y-list.AbsoluteWindowSize.Y)
 if list.CanvasPosition.Y>maximum then list.CanvasPosition=Vector2.new(list.CanvasPosition.X,maximum) end
end
function windowUI.catalogGrid.release(item)
 if item.view.Parent then item.view.CurrentCamera=nil end
 if item.model then item.model:Destroy(); item.model=nil end
 if item.camera then item.camera:Destroy(); item.camera=nil end
 if item.icon then item.icon:Destroy(); item.icon=nil end
 item.loaded=false
 if item.placeholder.Parent then item.placeholder.Visible=true end
end
function windowUI.catalogGrid.evict(stamp)
 local grid=windowUI.catalogGrid
 local oldest,oldestTime=nil,math.huge
 for index,item in ipairs(grid.resident) do
  if item.wantedStamp~=stamp and (item.lastSeen or 0)<oldestTime then
   oldest=index; oldestTime=item.lastSeen or 0
  end
 end
 if not oldest then return false end
 grid.release(table.remove(grid.resident,oldest))
 return true
end
function cosmeticFit.colorChanged(cat,name)
 local grid=windowUI.catalogGrid
 local indexed=grid.byCategory[cat]
 if not indexed then return end
 local function invalidate(item)
  if not item then return end
  local residentIndex=table.find(grid.resident,item)
  if residentIndex then table.remove(grid.resident,residentIndex) end
  grid.release(item)
  item.retryAt=nil; item.unrenderable=sourceFor(item.cat,item.name)==nil
 end
 if name then invalidate(indexed[name]) else for _,item in pairs(indexed) do invalidate(item) end end
 grid.nextTick=0
end
connect(list:GetPropertyChangedSignal("AbsoluteSize"),function() windowUI.catalogGrid.reflow() end)
connect(list:GetPropertyChangedSignal("AbsoluteCanvasSize"),function() windowUI.catalogGrid.clampScroll() end)
connect(list:GetPropertyChangedSignal("AbsoluteWindowSize"),function() windowUI.catalogGrid.clampScroll() end)
local function renderThumbnail(item)
 local view=item.view
 local entry=sourceFor(item.cat,item.name)
 if not entry then return false end
 local src=entry.object
 local model=Instance.new("Model",view); item.model=model
 local rest=nil
 if item.cat=="Accessories" or item.cat=="Cloaks" then
  local root=accessoryRig.root(src); rest=root and wingRestFrames(src,root)
 end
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
    if copy then
     copy.CFrame=rest and rest[p] or p.CFrame; copy.Parent=model
     cosmeticFit.bindSkin(item.cat,src,p,copy)
     if cosmeticFit.colorSupported[item.cat] then cosmeticFit.tintPart(copy,cosmeticFit.getColor(item.cat,item.name),cosmeticFit.getColorMode(item.cat,item.name)) end
     count+=1
    end
   end
  end
 end
 if count>0 then
  local camera=Instance.new("Camera",view); item.camera=camera
  camera.FieldOfView=40; view.CurrentCamera=camera
  local cf,size=model:GetBoundingBox()
  local distance=math.max(size.Magnitude/2,.1)/math.sin(math.rad(20))*1.2
  camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(.25,.1,1).Unit*distance,cf.Position)
  item.placeholder.Visible=false
  return true
 end
 model:Destroy(); item.model=nil
 local emitter=src:IsA("ParticleEmitter") and src or src:FindFirstChildWhichIsA("ParticleEmitter",true)
 if emitter and emitter.Texture~="" then
  local icon=Instance.new("ImageLabel",view); item.icon=icon
  icon.BackgroundTransparency=1; icon.Size=UDim2.fromScale(1,1)
  icon.Image=emitter.Texture; icon.ScaleType=Enum.ScaleType.Fit
  item.placeholder.Visible=false
  return true
 end
 return false
end
local function catalogRow(cat,name,group)
 local available=sourceFor(cat,name)~=nil
 local selected=selectedItem(cat,name)
 local editable=cosmeticFit.supported[cat] and selected
 local row=frame(group.frame,UDim2.new(),UDim2.fromOffset(176,118),selected and C.panel or C.tile)
 round(row,8); row.LayoutOrder=#group.items+1; C.outline(row,selected and C.accent or C.edge)
 local view=Instance.new("ViewportFrame",row)
 view.Position=UDim2.fromOffset(7,42); view.Size=UDim2.fromOffset(38,38); view.BackgroundColor3=C.bg
 view.BorderSizePixel=0; round(view,6); view.Ambient=Color3.fromRGB(190,190,190)
 local placeholder=text(view,"TextLabel",performance.options.thumbnails and "3D OFF" or "3D",UDim2.new(),UDim2.fromScale(1,1),C.muted)
 placeholder.TextSize=10
 local preview=text(row,"TextButton","",UDim2.fromOffset(7,42),UDim2.fromOffset(38,38),C.text)
 preview.ZIndex=3; preview.Activated:Connect(function() openPreview(cat,name) end)
 local titleLabel=text(row,"TextButton",name,UDim2.fromOffset(7,4),UDim2.new(1,-41,0,34),C.text)
 titleLabel.TextXAlignment=Enum.TextXAlignment.Left; titleLabel.TextWrapped=true; titleLabel.TextScaled=true; titleLabel.Font=Enum.Font.GothamBold
 local nameSize=Instance.new("UITextSizeConstraint",titleLabel); nameSize.MinTextSize=11; nameSize.MaxTextSize=13
 titleLabel.Activated:Connect(function() openPreview(cat,name) end)
 local desc=not available and "Unavailable here" or (settings.showValues and valueLabel(cat,name) or "Available")
 if catalogState.inProgress(cat,name) then desc="In progress\n"..desc
 elseif selected then desc="Equipped\n"..desc end
 local detail=text(row,"TextLabel",desc,UDim2.fromOffset(52,41),UDim2.new(1,-59,0,40),C.muted)
 detail.TextXAlignment=Enum.TextXAlignment.Left; detail.TextSize=11; detail.TextWrapped=true
 local starred=catalogState.favorite(cat,name)
 local star=text(row,"TextButton",starred and "★" or "☆",UDim2.new(1,-30,0,5),UDim2.fromOffset(24,27),starred and C.text or C.muted,C.bg)
 star.TextSize=19
 star.Activated:Connect(function() catalogState.toggleFavorite(cat,name); saveConfig(false); refresh() end)
 local action=text(row,"TextButton",selected and "Remove" or (available and "Equip" or "Missing"),UDim2.fromOffset(7,85),editable and UDim2.new(.4,-9,0,27) or UDim2.new(1,-14,0,27),C.text,selected and C.remove or (available and C.equip or C.button))
 action.TextSize=12
 action.Activated:Connect(function()
  if not sourceFor(cat,name) and not selectedItem(cat,name) then states[cat].message="Model unavailable in this place"; updateStatus(); return end
  if settings.previewBeforeEquip and not selectedItem(cat,name) then openPreview(cat,name)
  elseif selectedItem(cat,name) and cat~="Accessories" then reset(cat); saveConfig(false); refresh()
  else chooseItem(cat,name) end
 end)
 if editable then
  local edit=text(row,"TextButton","Edit",UDim2.new(.4,2,0,85),UDim2.new(.3,-6,0,27),C.text,C.bg)
  edit.TextSize=11
  edit.Activated:Connect(function()
   if cat=="Accessories" then cosmeticFit.openAccessory(name)
   else tab=cat; windowUI.lastCategory=cat; windowUI.filter="All"; cosmeticFit.expanded[cat]=true; search.Text=""; windowUI.scroll.jump(0); refresh() end
  end)
  local color=text(row,"TextButton","Color",UDim2.new(.7,0,0,85),UDim2.new(.3,-7,0,27),C.text,C.bg)
  color.TextSize=11
  color.Activated:Connect(function() cosmeticFit.openColorEditor(cat,true,name) end)
 end
 local item={view=view,row=row,cat=cat,name=name,placeholder=placeholder,unrenderable=not available}
 table.insert(group.items,item); table.insert(thumbnailQueue,item)
 local indexed=windowUI.catalogGrid.byCategory[cat] or {}
 indexed[name]=item; windowUI.catalogGrid.byCategory[cat]=indexed
end
local function updateThumbnails()
 if not panel.Visible or windowUI.drawerOpen or tab==settingsTab or tab==performanceTab or performance.options.thumbnails then return end
 local grid=windowUI.catalogGrid
 local now=os.clock()
 if now<grid.nextTick then return end
 local light=performance.options.lightMenu
 grid.nextTick=now+(light and .18 or .10); grid.stamp+=1
 local stamp=grid.stamp
 local top=list.AbsolutePosition.Y; local bottom=top+list.AbsoluteSize.Y
 local factor=math.max(scale.Scale,.01)
 local hardLimit=light and 32 or grid.maxResident
 local maxColumns=1
 local wanted=grid.wanted; table.clear(wanted)
 -- Index visible rows directly. A long catalogue does not add per-frame work.
 local function collect(padding)
  for _,group in ipairs(grid.groups) do
   if #wanted>=hardLimit then break end
   if group.frame.Parent then
    maxColumns=math.max(maxColumns,group.columns)
    local first,last=grid.range(group.frame.AbsolutePosition.Y,top,bottom,group.columns,#group.items,factor,padding)
    for index=first,last do
     if #wanted>=hardLimit then break end
     local item=group.items[index]
     if item.row.Parent and not item.unrenderable and (not item.retryAt or now>=item.retryAt) and item.wantedStamp~=stamp then
      item.wantedStamp=stamp; item.lastSeen=now; table.insert(wanted,item)
     end
    end
   end
  end
 end
 collect(0)
 collect((grid.cellHeight+grid.gap)*factor)
 local limit=math.min(hardLimit,math.max(16,#wanted+maxColumns))
 while #grid.resident>limit do if not grid.evict(stamp) then break end end
 local budget=light and 1 or 2
 local started=os.clock(); local rendered=0
 for _,item in ipairs(wanted) do
  if not item.loaded then
   if budget<=0 or (rendered>0 and os.clock()-started>=.004) then break end
   if #grid.resident>=limit and not grid.evict(stamp) then break end
   budget-=1; rendered+=1
   local ok,result=pcall(renderThumbnail,item)
   if ok and result then
    item.loaded=true; item.retryAt=nil; table.insert(grid.resident,item)
   else
    grid.release(item); item.retryAt=now+2
    if not ok and not item.warned then item.warned=true; warn("[Thumbnail]",item.name,result) end
   end
  end
 end
end
-- Compact full-width cards keep name-only edits separate from capturing a new look.
function windowUI.loadoutCards()
 if windowUI.loadoutNotice then
  local note=text(windowUI.listContent,"TextLabel",windowUI.loadoutNotice,UDim2.new(),UDim2.new(1,-7,0,42),C.muted)
  note.Name="LoadoutNotice"; note.LayoutOrder=#windowUI.listContent:GetChildren(); note.TextSize=12
  note.RichText=false; note.TextWrapped=true; note.TextTruncate=Enum.TextTruncate.AtEnd; note.TextXAlignment=Enum.TextXAlignment.Left
 end
 for i=1,3 do
  local key=tostring(i) local item=profiles[key] local occupied=session.profileSaved(item)
  local card=frame(windowUI.listContent,UDim2.new(),UDim2.new(1,-7,0,136),C.panel)
  card.Name="LoadoutSlot"..key; card.LayoutOrder=#windowUI.listContent:GetChildren(); round(card,8); C.outline(card)
  local slot=text(card,"TextLabel",string.format("SLOT %02d",i),UDim2.fromOffset(12,10),UDim2.fromOffset(96,16),C.muted)
  slot.TextXAlignment=Enum.TextXAlignment.Left; slot.TextSize=11; slot.RichText=false
  local count,groups=session.profileCounts(item)
  local description=occupied and (count>0 and ("Saved · "..count.." item"..(count==1 and "" or "s").." · "..groups.." categor"..(groups==1 and "y" or "ies")) or "Saved · no cosmetics") or "Empty · save your current selection"
  local summary=text(card,"TextLabel",description,UDim2.fromOffset(114,10),UDim2.new(1,-126,0,16),C.muted)
  summary.Name="LoadoutSummary"; summary.TextSize=11; summary.TextXAlignment=Enum.TextXAlignment.Right; summary.TextTruncate=Enum.TextTruncate.AtEnd; summary.RichText=false
  local nameBox=text(card,"TextBox",session.profileLabel(item,i),UDim2.fromOffset(12,34),UDim2.new(1,-150,0,32),C.text,C.button)
  nameBox.Name="LoadoutName"; nameBox.ClearTextOnFocus=false; nameBox.MultiLine=false; nameBox.RichText=false
  nameBox.PlaceholderText="Loadout name"; nameBox.PlaceholderColor3=C.muted; nameBox.TextXAlignment=Enum.TextXAlignment.Left; nameBox.TextSize=13
  nameBox.TextWrapped=false; nameBox.TextTruncate=Enum.TextTruncate.AtEnd
  local padding=Instance.new("UIPadding",nameBox); padding.PaddingLeft=UDim.new(0,9); padding.PaddingRight=UDim.new(0,9)
  local rename=text(card,"TextButton","Rename",UDim2.new(1,-130,0,34),UDim2.fromOffset(118,32),C.text,C.tile)
  rename.Name="RenameLoadout"; rename.TextSize=12
  local hint=text(card,"TextLabel","Up to 40 characters · Enter or Rename",UDim2.fromOffset(12,112),UDim2.new(1,-24,0,16),C.muted)
  hint.Name="LoadoutHint"; hint.TextSize=11; hint.TextXAlignment=Enum.TextXAlignment.Left; hint.TextTruncate=Enum.TextTruncate.AtEnd; hint.RichText=false
  local function visibleName()
   local name=session.cleanProfileName(nameBox.Text)
   if not name then hint.Text="Enter a valid name with 1 to 40 characters." end
   return name
  end
  local function persist(message)
   local saved=saveConfig(true)
   windowUI.loadoutNotice=saved and message or ("Change available only for this session. "..storageStatus)
   refresh()
  end
  local function renameOnly()
   local name=visibleName(); if not name then return end
   session.renameProfile(key,name)
   persist("Name updated: "..name)
  end
  rename.Activated:Connect(renameOnly)
  nameBox.FocusLost:Connect(function(enterPressed) if enterPressed then renameOnly() end end)
  local actions=frame(card,UDim2.fromOffset(12,76),UDim2.new(1,-24,0,30),C.panel); actions.BackgroundTransparency=1
  local save=text(actions,"TextButton",occupied and "Update" or "Save loadout",UDim2.new(),UDim2.new(1/3,-4,1,0),C.text,C.accent)
  save.Name="SaveLoadout"; save.TextSize=12
  save.Activated:Connect(function()
   local name=visibleName(); if not name then return end
   profiles[key]={name=name,selected=snapshot(),anchor=accessoryAnchor,visual=session.captureLook()}
   persist("Loadout saved: "..name)
  end)
  local load=text(actions,"TextButton","Load",UDim2.new(1/3,2,0,0),UDim2.new(1/3,-4,1,0),C.text,C.tile)
  load.Name="LoadLoadout"; load.TextSize=12; load.Active=occupied; load.Selectable=occupied; load.AutoButtonColor=occupied; load.TextTransparency=occupied and 0 or .55
  load.Activated:Connect(function()
   local saved=profiles[key]; if not session.profileSaved(saved) then return end
   if type(saved.visual)=="table" then session.applyLook(saved.visual) end
   loadSelection(saved.selected,saved.anchor)
   local queued=saveConfig(false)
   local message="Loadout loaded: "..session.profileLabel(saved,i)
   if not queued and settings.autoSave then message=message..". "..storageStatus end
   windowUI.loadoutNotice=message; refresh()
   if settings.autoHide then setVisible(false) end
  end)
  local remove=text(actions,"TextButton","Delete",UDim2.new(2/3,4,0,0),UDim2.new(1/3,-4,1,0),C.text,C.tile)
  remove.Name="DeleteLoadout"; remove.TextSize=12; remove.Active=item~=nil; remove.Selectable=item~=nil; remove.AutoButtonColor=item~=nil; remove.TextTransparency=item and 0 or .55
  remove.Activated:Connect(function()
   if profiles[key]==nil then return end
   local name=session.profileLabel(profiles[key],i); profiles[key]=nil
   persist("Loadout deleted: "..name)
  end)
 end
end
refresh=function()
  windowUI.finishGrabSlider(nil); session.grabEscape.ui=nil
 windowUI.scroll.stop(true); windowUI.scroll.queueMeasure()
 windowUI.drawerOpen=false; table.clear(windowUI.settingsGroups)
 windowUI.searchEpoch+=1; table.clear(thumbnailQueue)
 table.clear(windowUI.catalogGrid.groups); table.clear(windowUI.catalogGrid.resident); table.clear(windowUI.catalogGrid.wanted)
 table.clear(windowUI.catalogGrid.byCategory)
 windowUI.catalogGrid.nextTick=0
for _,o in ipairs(windowUI.listContent:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end local misc=tab==settingsTab or tab==performanceTab if not misc then windowUI.lastCategory=tab end
for key,button in pairs(windowUI.filterButtons) do
 C.surface(button,windowUI.filter==key and C.accent or C.tile)
 if key=="Sort" then button.Text=settings.sortByValue and "Sort: value" or "Sort: A-Z" end
end
search.PlaceholderText=windowUI.searchAll and "Search the entire catalog..." or ("Search in "..(windowUI.categoryLabels[tab] or tab).."...")
windowUI.searchScope.Text=windowUI.searchAll and "All categories" or "This category"
anchorButton.Visible=not misc and tab=="Accessories" and search.Text=="" and windowUI.filter=="All"
windowUI.layout()
resetAll.Text=misc and "Clear all cosmetics" or "Clear all"; windowUI.resize.Visible=not windowUI.maximized
if tab==performanceTab then info.Text="Performance  /  FPS and local environment"; performance.controls(); updateStatus(); return end
if misc then
 info.Text=settingsPage=="Loadouts" and "Loadouts  /  Save and restore your looks" or ("Misc  /  "..(windowUI.pageLabels[settingsPage] or settingsPage))
 if settingsPage=="Home" then windowUI.settingsHome(); updateStatus(); return
 elseif settingsPage~="Loadouts" then control("< Back to Misc",function() settingsPage="Home"; windowUI.scroll.jump(0); refresh() end,C.accent) end
local groups={General={{"autoSave","Autosave"},{"autoHide","Hide menu after equipping"},{"hideOnStart","Start with the menu hidden"},{"clothingColorDock","Color editor in customization"}},
Catalog={{"sortByValue","Sort by value"},{"showValues","Show values"},{"extraValues","Community estimates"},{"previewBeforeEquip","Confirm before equipping"}},
["Wings & Clothing"]={{"animateWings","Animate wings"},{"replaceWings","Hide original wings"}},
Accessories={{"animateAccessories","Animate accessories and tails"},{"liveWingRoot","Follow the observed attachment point"},{"autoCapture","Learn equipped attachment points"}},
["Blade Auras"]={{"attackAuraEffects","Attack trails and particles"},{"attackAuraFallback","Animation / click fallback"},{"hideOriginalBladeAura","Hide the original blade aura"}}}
for _,entry in ipairs(groups[settingsPage] or {}) do local k,label=entry[1],entry[2] control(label..": "..(settings[k] and "ON" or "OFF"),function() settings[k]=not settings[k]
if k=="hideOriginalBladeAura" or k=="attackAuraEffects" then auraFit.restoreOriginal() end
if k=="replaceWings" or k=="animateWings" or k=="animateAccessories" or k=="liveWingRoot" or k=="autoCapture" then
for _,cat in ipairs({"Accessories","Cloaks"}) do if states[cat].selected then apply(cat,states[cat].selected) end end end saveConfig(true); refresh() end,settings[k] and C.accent or C.tile) end
local function adjust(label,value,delta,lo,hi,cat,setter) control(string.format("%s: %.2f | +",label,value),function()
setter(math.clamp(value+delta,lo,hi)); if cat=="Outfits" then for c in pairs(clothingCats) do if states[c].selected then apply(c,states[c].selected) end end elseif states[cat].selected then apply(cat,states[cat].selected) end; saveConfig(false); refresh()
end) control(label.." | -",function()
setter(math.clamp(value-delta,lo,hi)); if cat=="Outfits" then for c in pairs(clothingCats) do if states[c].selected then apply(c,states[c].selected) end end elseif states[cat].selected then apply(cat,states[cat].selected) end; saveConfig(false); refresh()
end) end if settingsPage=="Wings & Clothing" then adjust("Clothing scale",clothingScale,.03,.9,1.25,"Outfits",function(v) clothingScale=v end)
for _,equippedName in ipairs(accessoryList(states.Accessories.selected)) do local wingName=equippedName if isWings(wingName) then control("Edit "..wingName,function() tab="Accessories"; search.Text=""
cosmeticFit.openAccessory(wingName) end,C.accent) local v=wingAdjustments[wingName] or {height=0,depth=0,yaw=0,pitch=0}
control("Anchor: "..wingName..(wingName=="Ulquiorra's Wings" and " / Bambietta reference" or " / Auto"),function() diagnostic() end)
local function setWing(key,value) local current=wingAdjustments[wingName] or {height=0,depth=0,yaw=0,pitch=0} current[key]=value; wingAdjustments[wingName]=current end
adjust("Wing height",v.height,.15,-8,8,"Accessories",function(n) setWing("height",n) end) adjust("Wing depth",v.depth,.15,-5,5,"Accessories",function(n) setWing("depth",n) end)
adjust("Wing yaw (degrees)",v.yaw,15,-180,180,"Accessories",function(n) setWing("yaw",n) end) adjust("Wing pitch (degrees)",v.pitch,15,-180,180,"Accessories",function(n) setWing("pitch",n) end)
control("Reset this wing anchor",function() wingAdjustments[wingName]=nil; wingPresets[wingName]=nil apply("Accessories",states.Accessories.selected); saveConfig(false); refresh() end) end end
control("Reset visual adjustments",function() clothingScale=1.04; table.clear(wingAdjustments); table.clear(wingPresets)
for _,cat in ipairs({"Outfits","Shirts","Pants","Accessories"}) do if states[cat].selected then apply(cat,states[cat].selected) end end saveConfig(false); refresh() end) end
if settingsPage=="Accessories" then control("Animation policy: original only",function() diagnostic() end) for _,cat in ipairs({"Accessories","Cloaks"}) do for _,r in ipairs(states[cat].records) do
if r.wingRig then control(r.sourceName.." | "..r.mode,function() diagnostic() end) end end end local learned=0; for _ in pairs(anchorMemory) do learned+=1 end
control("Learned anchors: "..learned,function() diagnostic() end) control("Clear learned anchors",function() table.clear(anchorMemory); table.clear(accessoryRig.samples)
for _,cat in ipairs({"Accessories","Cloaks"}) do if states[cat].selected then apply(cat,states[cat].selected) end end saveConfig(true); refresh() end) end if settingsPage=="General" then
control("Save settings now",function() saveConfig(true); refresh() end)
if session.configBlocked then
 control("Back up the preserved file and resume saving",function() session.recoverConfig(); refresh() end,C.accent)
end end if settingsPage=="Contribute" then
local function note(value,height) local label=text(windowUI.listContent,"TextLabel",value,UDim2.new(),UDim2.new(1,-7,0,height),C.muted) label.LayoutOrder=#windowUI.listContent:GetChildren() label.TextWrapped=true; label.TextSize=12
end note("Optional: scan visible, recognized cosmetic models and active animation IDs. Local reports only; no names, account IDs, chat or server IDs. No automatic upload.",70)
control(settings.contributionScanner and "Disable local collection" or "Enable local collection (opt in)",function() settings.contributionScanner=not settings.contributionScanner
if settings.contributionScanner then contribution.start() else contribution.status="Collection paused" end saveConfig(true); refresh() end,settings.contributionScanner and C.accent or C.tile)
control("Status: "..contribution.status,function() refresh() end)
note("Files: AOTR_Contribution_Animations.json and AOTR_Contribution_Anchors.json. Review them before sharing. Disabling collection keeps your existing reports.",62)
control("Copy public contribution page URL",function() local url="https://github.com/KradyusVN/aotr-script-skin-changer/issues/new" if type(setclipboard)=="function" then
local ok=pcall(setclipboard,url) storageStatus=ok and "URL copied. Review reports before sharing." or "URL printed to console" if not ok then print(url) end
else print(url); storageStatus="URL printed to console" end updateStatus() end) end if settingsPage=="Diagnostics" then
control("Refresh catalog / diagnostics",function() diagnostic(); storageStatus="Diagnostics printed to console"; refresh() end) end if settingsPage=="Loadouts" then windowUI.loadoutCards() end if settingsPage=="Titan Grab" then windowUI.grabControls() end if settingsPage=="Catalog" then
control("Source: AoTR Hub (partial)",function() storageStatus="Hub snapshot: Dec 22, 2026; board marked 12/08"; updateStatus() end)
control("Additional source: Game.Guide",function() storageStatus="Unofficial estimates: Dec 21, 2026"; updateStatus() end) end updateStatus(); return end
local q=search.Text:match("^%s*(.-)%s*$") or ""
local global=windowUI.searchAll and (q~="" or windowUI.filter~="All")
if q=="" and windowUI.filter=="All" then
 if tab=="Blades" then bladeFit.controls() end
 if tab=="Auras" then auraFit.controls() end
 if cosmeticFit.supported[tab] then cosmeticFit.controls(tab) end
end
local shown,total,equipped=0,0,0
catalogSignature=signature(tab)
local sections=global and categories or {tab}
for _,category in ipairs(sections) do
 local items=names(category); total+=#items
 local group=nil
 for _,name in ipairs(items) do
  local selected=selectedItem(category,name)
  if selected then equipped+=1 end
  local included=windowUI.filter=="All" or (windowUI.filter=="Favorites" and catalogState.favorite(category,name)) or (windowUI.filter=="Equipped" and selected)
  if included and catalogState.matches(category,name,q) then
   if not group then
    if global then
     local heading=text(windowUI.listContent,"TextLabel",windowUI.categoryLabels[category] or category,UDim2.new(),UDim2.new(1,-7,0,22),C.muted)
     heading.Font=Enum.Font.GothamBold; heading.TextXAlignment=Enum.TextXAlignment.Left
     heading.LayoutOrder=#windowUI.listContent:GetChildren()
    end
    group=windowUI.catalogGrid.create(category)
   end
   shown+=1; catalogRow(category,name,group)
  end
 end
end
windowUI.catalogGrid.reflow()
info.Text=string.format("%d / %d models  |  %d equipped  |  %s",shown,total,equipped,global and "All categories" or (windowUI.categoryLabels[tab] or tab))
if not RS:FindFirstChild("Assets") then
 info.Text="Waiting for compatible cosmetics..."
 control("Models are still loading. Open Performance",function() windowUI.openSection(performanceTab) end)
elseif total==0 then
 control("No compatible models here  |  Refresh catalog",function() catalogState.invalidate(); states[tab].message="Waiting for available models"; refresh() end)
elseif shown==0 then
 local label=windowUI.filter=="Favorites" and "No favorites here: star a model to save it" or (windowUI.filter=="Equipped" and "No cosmetics equipped here" or "No models found")
 control(label.."  |  Ver todos",function() windowUI.filter="All"; search.Text=""; windowUI.scroll.jump(0); refresh() end)
end
anchorButton.Text="Anchor: "..accessoryAnchor.."  |  You can combine accessories"
updateStatus()
end
do
 local labels={All="All",Favorites="Favorites",Equipped="Equipped",Sort="Sort: A-Z",Refresh="Refresh"}
 for i,key in ipairs({"All","Favorites","Equipped","Sort","Refresh"}) do
  local button=text(windowUI.filterBar,"TextButton",labels[key],UDim2.new((i-1)/5,2,0,0),UDim2.new(1/5,-4,1,0),C.text,C.tile)
  button.TextSize=11; windowUI.filterButtons[key]=button
  button.Activated:Connect(function()
   if key=="Sort" then settings.sortByValue=not settings.sortByValue; saveConfig(false)
   elseif key=="Refresh" then catalogState.invalidate(); states[tab].message="Catalog refreshed"
   else windowUI.filter=key end
   windowUI.scroll.jump(0); refresh()
  end)
 end
end
local tabs=table.clone(categories)
local function updateTabs()
 local activeVisible=false local first=nil
 for _,cat in ipairs(tabs) do
  local available=cat=="Accessories" or #names(cat)>0 or states[cat].selected~=nil
  local button=buttons[cat]
  if button then button.Visible=available; if available then first=first or cat; if cat==tab then activeVisible=true end end end
 end
 for _,group in ipairs(windowUI.categoryGroups or {}) do
  local visible=false
  for _,cat in ipairs(group.items) do if buttons[cat] and buttons[cat].Visible then visible=true; break end end
  if group.heading then group.heading.Visible=visible end
 end
 if tab~=settingsTab and tab~=performanceTab and not activeVisible and first then
  tab=first; windowUI.lastCategory=first; search.Text=""; windowUI.scroll.jump(0); return true
 end
 return false
end
function windowUI.refreshCatalog(reopened)
 if not panel.Visible then return end
 if reopened then performance.menuDue(true,os.clock(),true) end
 if updateTabs() or (tab~=settingsTab and tab~=performanceTab and signature(tab)~=catalogSignature) then refresh() else updateStatus() end
end
function windowUI.openSection(key)
 windowUI.setCategoryDrawer(false)
 if key=="Loadouts" then tab=settingsTab; settingsPage="Loadouts"
 elseif key==settingsTab then tab=settingsTab; settingsPage="Home"
 elseif key==performanceTab then tab=performanceTab
 else tab=windowUI.lastCategory end
 updateTabs(); search.Text=""; windowUI.scroll.jump(0); refresh()
end
windowUI.categoryOrders={}
for index,group in ipairs(windowUI.categoryGroups or {}) do
 local heading=text(windowUI.categoryBar,"TextLabel",group.label,UDim2.new(),UDim2.new(1,-16,0,20),C.muted)
 heading.LayoutOrder=index*20; heading.TextXAlignment=Enum.TextXAlignment.Left; heading.TextSize=10; heading.Font=Enum.Font.GothamBold; heading.ZIndex=9
 group.heading=heading
 for order,category in ipairs(group.items) do windowUI.categoryOrders[category]=index*20+order end
end
for i,cat in ipairs(tabs) do local category=cat
 local b=text(windowUI.categoryBar,"TextButton",windowUI.categoryLabels[cat] or cat,UDim2.new(),UDim2.new(1,-16,0,30),C.text,C.tile)
 b.LayoutOrder=windowUI.categoryOrders[cat] or 100+i; b.TextSize=12; b.TextXAlignment=Enum.TextXAlignment.Left; b.ZIndex=9
 local padding=Instance.new("UIPadding",b); padding.PaddingLeft=UDim.new(0,8); padding.PaddingRight=UDim.new(0,4)
 buttons[cat]=b
 b.Activated:Connect(function()
  windowUI.setCategoryDrawer(false); tab=category; windowUI.lastCategory=category; search.Text=""; windowUI.scroll.jump(0); refresh()
 end)
end
do
 local main={{"Cosmetics","Cosmetics"},{"Loadouts","Loadouts"},{"Performance",performanceTab},{"Misc",settingsTab}}
 for i,entry in ipairs(main) do
  local key=entry[2]
  local b=text(windowUI.mainBar,"TextButton",entry[1],UDim2.new((i-1)/4,4,0,3),UDim2.new(1/4,-8,0,32),C.text,C.tile)
  b.TextSize=14; b.TextWrapped=true; windowUI.mainButtons[key]=b
  b.Activated:Connect(function() windowUI.openSection(key) end)
 end
end
windowUI.categoryToggle.Activated:Connect(function() windowUI.setCategoryDrawer(not windowUI.drawerOpen) end)
connect(UIS.InputBegan,windowUI.dismissCategoryDrawer)
updateTabs()
connect(search:GetPropertyChangedSignal("Text"),function()
 windowUI.searchEpoch+=1
 local epoch=windowUI.searchEpoch
 task.delay(.16,function()
  if closed or not gui.Parent or epoch~=windowUI.searchEpoch then return end
  windowUI.scroll.jump(0); refresh()
 end)
end) windowUI.searchScope.Activated:Connect(function() windowUI.searchAll=not windowUI.searchAll
windowUI.scroll.jump(0); refresh() end) resetTab.Activated:Connect(function() if states[tab] then reset(tab); saveConfig(false); refresh() end end)
resetAll.Activated:Connect(function() for _,cat in ipairs(categories) do reset(cat) end; saveConfig(false); refresh() end) anchorButton.Activated:Connect(function()
local index=table.find(anchors,accessoryAnchor) or 1 accessoryAnchor=anchors[index%#anchors+1] if states.Accessories.selected then apply("Accessories",states.Accessories.selected) end
saveConfig(false); refresh() end) local drag,origin,initial
local function toggle() setVisible(not panel.Visible); drag=nil end
local function startDrag(i,mode) if windowUI.maximized then return end if i.UserInputType~=Enum.UserInputType.MouseButton1 and i.UserInputType~=Enum.UserInputType.Touch then return end
drag=i; origin=i.Position initial={mode=mode,x=panel.Position.X.Offset,y=panel.Position.Y.Offset,w=panel.Size.X.Offset,h=panel.Size.Y.Offset} end
title.InputBegan:Connect(function(i) startDrag(i,"move") end) windowUI.resize.InputBegan:Connect(function(i) startDrag(i,"resize") end) connect(UIS.InputChanged,function(i)
if drag and (i==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then local delta=i.Position-origin if initial.mode=="resize" then
local v=windowUI.viewport() local f=math.max(scale.Scale,.01) windowUI.w=math.clamp(initial.w+delta.X/f,windowUI.minW,math.max(windowUI.minW,(v.X-16)/f))
windowUI.h=math.clamp(initial.h+delta.Y/f,windowUI.minH,math.max(windowUI.minH,(v.Y-16)/f)) else windowUI.x=initial.x+delta.X; windowUI.y=initial.y+delta.Y end fit() end end)
local function finishDrag() if not drag then return end drag=nil if not windowUI.maximized then windowUI.x=panel.Position.X.Offset; windowUI.y=panel.Position.Y.Offset
windowUI.w=panel.Size.X.Offset; windowUI.h=panel.Size.Y.Offset windowUI.saveBounds() end end connect(UIS.InputEnded,function(i)
if i==drag or (drag and drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1) then finishDrag() end end) connect(UIS.WindowFocusReleased,finishDrag)
connect(UIS.InputBegan,function(i,processed) if i.KeyCode==Enum.KeyCode.J and not session.grabEscape.suppresses(i.KeyCode) and not UIS:GetFocusedTextBox() then toggle() end if not processed and not panel.Visible and not UIS:GetFocusedTextBox()
and i.UserInputType==Enum.UserInputType.MouseButton1 then auraAttack.noteInput() end end) minimize.Activated:Connect(function() finishDrag(); setVisible(false) end)
windowUI.launcher.Activated:Connect(function(input) if windowUI.widgetActivated("launcher",input) then setVisible(not panel.Visible) end end) windowUI.maximize.Activated:Connect(function() finishDrag() if not windowUI.maximized then windowUI.saveBounds() end
windowUI.maximized=not windowUI.maximized windowUI.maximize.Text=windowUI.maximized and "Restore" or "[]" windowUI.maximize.TextSize=windowUI.maximized and 9 or 15
windowUI.resize.Visible=not windowUI.maximized fit() end) close.Activated:Connect(function() finishDrag(); windowUI.saveBounds(); gui:Destroy() end) connect(RunService.PreSimulation,function()
if closed then return end local now=os.clock() for _,cat in ipairs({"Accessories","Cloaks","Outfits"}) do for _,r in ipairs(states[cat].records) do
if r.wingRig and r.root.Parent and r.visual.Parent and accessoryRig.animated(r) then if r.track then if r.track.Length>0 then r.mode=r.track.IsPlaying and "Original clip" or "Original clip: finished"
elseif now-(r.trackStarted or 0)>12 then pcall(function() r.track:Stop(0); r.track:Destroy() end) r.track=nil accessoryRig.restorePose(r) r.mode="Static: original clip unavailable"
warn("[V7.10 Original Animation]",r.sourceName,r.mode) end elseif not r.clipAttempted then local valid=#r.posePairs>0 and #r.posePairs==#r.restJoints and r.referenceModel and r.referenceModel.Parent
and player.Character and r.referenceModel:IsDescendantOf(player.Character) if valid then for _,pair in ipairs(r.posePairs) do if not pair.src.Parent or not pair.dst.Parent
or not pair.src:IsDescendantOf(r.referenceModel) or not pair.dst:IsDescendantOf(r.visual) then valid=false; break end end end if valid then for _,pair in ipairs(r.posePairs) do
local cf=pair.src.Transform local scale=r.cosmeticAdjustment and r.cosmeticAdjustment.scale or 1 pair.dst.Transform=scale==1 and cf or CFrame.new(cf.Position*scale)*cf.Rotation end
r.mode="Observed original pose" else accessoryRig.restorePose(r) accessoryRig.startOriginal(r) end end end end end end) local elapsed=0 connect(RunService.PreRender,function(dt)
if closed then return end elapsed+=dt windowUI.scroll.update(dt) performance.tick(dt) cosmeticFit.tickColorEditor() if panel.Visible and not UIS.MouseIconEnabled then UIS.MouseIconEnabled=true end updateThumbnails() for _,cat in ipairs(categories) do
local s=states[cat] for _,r in ipairs(s.records) do if r.target.Parent and r.visual.Parent then if r.wingRig then r.root.CFrame=wingWorld(r.target,r) for _,m in ipairs(r.extraMounts or {}) do
if m.root.Parent and m.target.Parent then local off=r.cosmeticAdjustment and cosmeticFit.transform(m.offset,r.cosmeticAdjustment) or m.offset m.root.CFrame=m.target.CFrame*off end end
elseif cat~="Auras" then r.visual.CFrame=cosmeticFit.rigidWorld(r) end if r.preservedFoot then local ch=player.Character local hum=ch and ch:FindFirstChildOfClass("Humanoid")
r.visual.Transparency=(hum and hum.Health<=0) and 1 or 0 end if r.follow then r.visual.Transparency=r.target.Transparency end if cat=="Auras" then auraAttack.fitCarrier(r)
local visible=auraFit.weaponVisible(r.target) if r.bodyAura then local ch=player.Character local hum=ch and ch:FindFirstChildOfClass("Humanoid")
visible=ch~=nil and r.target:IsDescendantOf(ch) and (not hum or hum.Health>0) end if not r.bodyAura then
 if r.visible==false and visible then s.auraNeedsRebind=true end
 for _,binding in ipairs(r.auraBindings or {}) do
  if not binding.emitter.Parent or not binding.emitter:IsDescendantOf(r.visual) then s.auraNeedsRebind=true; break end
 end
end
r.visible=visible
for _,e in ipairs(r.idleEmitters or {}) do if e.Parent and e.Enabled~=visible then e.Enabled=visible end end end elseif r.visual.Parent then if r.wingRig then
for _,p in ipairs(parts(r.visual)) do p.LocalTransparencyModifier=1 end else r.visual.Transparency=1 end if cat=="Auras" then r.visible=false
for _,e in ipairs(r.idleEmitters or {}) do if e.Parent then e.Enabled=false end end end end end for p in pairs(s.hidden) do if p.Parent then p.LocalTransparencyModifier=1 end end end
auraAttack.update(os.clock()) auraFit.syncOriginal(os.clock()) if elapsed>=1 then elapsed=0 cosmeticFit.syncSkin() fit() local ch=player.Character local rig=getRig()
local currentRoot=RS:FindFirstChild("Assets")
local rootChanged=currentRoot~=locationState.lastRoot
locationState.lastRoot=currentRoot
local learned=false if currentRoot and ch and settings.autoCapture then
local ok,result=pcall(accessoryRig.capture,ch) if ok then learned=result else warn("[V7.10 AutoCapture]",result) end end for _,cat in ipairs(categories) do local s=states[cat] if s.selected then
local stale=rootChanged or s.character~=ch or s.rig~=rig or (s.retry==true and os.clock()>=(s.retryAt or 0)) or (cat=="Auras" and s.auraNeedsRebind==true)
if not stale then for _,r in ipairs(s.records) do if not r.target.Parent or not r.visual.Parent or not ch or not r.target:IsDescendantOf(ch) then stale=true; break end end end
if not stale and rig and (cat=="Blades" or (cat=="Auras" and not auraFit.isBody(s.selected))) then
 stale=bladeFit.targetsChanged(s.bladeTargets,bladeFit.snapshot(rig))
end
if not stale and cat=="Auras" and ch then local root=ch:FindFirstChild("HumanoidRootPart") if root then for _,r in ipairs(s.records) do if r.bodyAura and r.target~=root then stale=true; break end end
end end if not stale and (cat=="Accessories" or cat=="Cloaks") and ch then if s.missing and os.clock()>=(s.retryAt or 0) then for name in pairs(s.missing) do if sourceFor(cat,name) then stale=true; break end end end
if learned then stale=true end for _,r in ipairs(s.records) do if r.wingRig then local ref
if r.isWing then ref=wingRootOnCharacter(ch,r.sourceName) else ref=accessoryRig.reference(ch,r.sourceName) end if not r.root.Parent or ref~=r.reference then stale=true; break end end end
if not stale and cat=="Accessories" and settings.replaceWings then local hasWings=false for _,r in ipairs(s.records) do if r.wingRig and r.isWing then hasWings=true; break end end if hasWings then
for _,obj in ipairs(ch:GetChildren()) do if (obj:IsA("Model") or obj:IsA("Accessory")) and isWings(obj.Name) then for _,p in ipairs(parts(obj)) do hide(cat,p) end end end end end end
if stale then apply(cat,s.selected)
 if cat=="Blades" and states.Auras.selected and not auraFit.isBody(states.Auras.selected) then
  apply("Auras",states.Auras.selected)
 end
end end end if learned then saveConfig(false) end if performance.menuDue(panel.Visible,os.clock(),rootChanged) then
windowUI.refreshCatalog()
elseif panel.Visible then updateStatus() end end end) function session.clearCharacter()
  session.grabEscape.reset("Waiting for a living character")
 auraAttack.inputUntil=0; auraAttack.nextAnimCheck=0; auraAttack.animationActive=false
 locationState.rigCharacter=nil; locationState.rig=nil; locationState.nextRigCheck=0
 table.clear(accessoryRig.samples)
 for _,cat in ipairs(categories) do clear(cat) end
end
connect(player.CharacterRemoving,session.clearCharacter)
connect(player.CharacterAdded,session.clearCharacter)
function session.stop()
 if closed then return end
 pcall(function() windowUI.finishWidget(nil) end)
 pcall(function() windowUI.finishGrabSlider(nil) end)
 pcall(session.grabEscape.stop)
 if session.config.dirty and settings.autoSave then session.flushConfig() end
 closed=true; session.closed=true; session.config.revision+=1
 for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
 table.clear(connections)
 pcall(closePreview)
 pcall(function() setVisible(false) end)
 pcall(performance.restoreAll)
 for _,cat in ipairs(categories) do pcall(clear,cat) end
 pcall(function() overlay:Destroy() end)
 if session.scope and session.scope.__ZeroXVNCosmeticHub==session then session.scope.__ZeroXVNCosmeticHub=nil end
 pcall(function() gui:Destroy() end)
end
gui.Destroying:Connect(session.stop)
-- Establish focus from this session's input instead of assuming a background window is active.
connect(UIS.InputBegan,function(input)
 if not session.grabEscape.suppresses(input.KeyCode) then session.grabEscape.focused=true end
end)
connect(UIS.InputChanged,function(input)
 if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then session.grabEscape.focused=true end
 windowUI.moveGrabSlider(input)
end)
connect(UIS.InputEnded,windowUI.finishGrabSlider)
connect(UIS.WindowFocused,function() session.grabEscape.focused=true end)
connect(UIS.WindowFocusReleased,function()
 session.grabEscape.focused=false; windowUI.finishGrabSlider(nil)
 session.grabEscape.reset("Paused while the window is unfocused")
end)
connect(RunService.Heartbeat,function() session.grabEscape.tick(os.clock()) end)
function contribution.scan() local ANIMATION_FILE = "AOTR_Contribution_Animations.json" local ANCHOR_FILE = "AOTR_Contribution_Anchors.json" local SAMPLE_DELAY = 2 local MAX_ROWS = 3000
local MAX_BYTES = 4000000 local read, write, exists = readfile, writefile, isfile local canSave = type(read) == "function" and type(write) == "function" and type(exists) == "function"
if not canSave then return false, "Local file APIs unavailable" end
local function finite(n) return type(n) == "number" and n == n and math.abs(n) < math.huge end
local function nonempty(s) return type(s) == "string" and #s > 0 and #s <= 1024 end
local function vec(v) return {v.X, v.Y, v.Z} end
local function cfArray(cf) return {cf:GetComponents()} end
local function numbers(t, n) if type(t) ~= "table" or #t ~= n then return false end for i = 1, n do if not finite(t[i]) then return false end end return true end
local function frameClose(a,b) local delta = a:ToObjectSpace(b) local _,angle = delta:ToAxisAngle() return delta.Position.Magnitude <= .06 and math.abs(angle) <= math.rad(3) end
local function sameSize(a,b) for i=1,3 do if math.abs(a[i]-b[i]) > .04 then return false end end return true end
local function normalizeAnimation(r) if type(r) ~= "table" or not nonempty(r.accessory) or not nonempty(r.id) then return nil end local id = r.id:match("^rbxassetid://(%d+)$") or r.id:match("^(%d+)$")
if not id then return nil end if #id>24 or #r.accessory>200 then return nil end return {accessory=r.accessory,id="rbxassetid://"..id, speed=finite(r.speed) and r.speed or 1,
length=finite(r.length) and math.max(0,r.length) or 0,
looped=r.looped==true,priority=({Core=true,Idle=true,Movement=true,Action=true,Action2=true,Action3=true,Action4=true})[r.priority] and r.priority or "Unknown"} end
local function validAnchor(r) if type(r) ~= "table" then return false end for _,k in ipairs({"accessory","category","rig","body","root","jointClass","jointName"}) do
if not nonempty(r[k]) then return false end end if not numbers(r.cf,12) or not numbers(r.size,3) or not numbers(r.rootSize,3) then return false end
for i=1,3 do if r.size[i]<=0 or r.rootSize[i]<=0 then return false end end if r.c0 ~= nil and not numbers(r.c0,12) then return false end if r.c1 ~= nil and not numbers(r.c1,12) then return false end
if r.bindCF ~= nil and not numbers(r.bindCF,12) then return false end return true end
local function newStore(file, kind) return {file=file,kind=kind,rows={},changed={},added=0,updated=0,safe=canSave} end local animations = newStore(ANIMATION_FILE,"animation")
local anchors = newStore(ANCHOR_FILE,"anchor")
local function animationKey(r) return r.accessory:lower().."|"..r.id end
local function anchorKey(r) return table.concat({r.category,r.accessory,r.rig,r.body,r.root,r.jointClass,r.jointName},"|") end
local function mergeAnimation(s,r,report) r = normalizeAnimation(r) if not r then return end for i,old in ipairs(s.rows) do if animationKey(old)==animationKey(r) then
if old.length==0 and r.length>0 then s.rows[i]=r if report then s.updated=s.updated+1; s.changed[#s.changed+1]=r end end return end end if #s.rows>=MAX_ROWS then return end s.rows[#s.rows+1]=r
if report then s.added=s.added+1; s.changed[#s.changed+1]=r end end
local function mergeAnchor(s,r,report) if not validAnchor(r) then return end for _,old in ipairs(s.rows) do
if anchorKey(old)==anchorKey(r) and sameSize(old.size,r.size) and sameSize(old.rootSize,r.rootSize) and frameClose(CFrame.new(table.unpack(old.cf)),CFrame.new(table.unpack(r.cf))) then return end end
if #s.rows>=MAX_ROWS then return end s.rows[#s.rows+1]=r if report then s.added=s.added+1; s.changed[#s.changed+1]=r end end
local function merge(s,r,report) if s.kind=="animation" then mergeAnimation(s,r,report) else mergeAnchor(s,r,report) end end
local function readExisting(s) if not exists(s.file) then return nil end local raw=read(s.file)
if type(raw)~="string" or #raw>MAX_BYTES or not raw:match("^%s*%[") then error("Expected a bounded JSON array") end local rows=HttpService:JSONDecode(raw)
if type(rows)~="table" or #rows>MAX_ROWS then error("Invalid JSON database") end for k,r in pairs(rows) do if type(k)~="number" or k<1 or k%1~=0 or k>#rows then error("Invalid array index") end
if s.kind=="animation" then if not normalizeAnimation(r) then error("Invalid animation record") end elseif not validAnchor(r) then error("Invalid anchor record") end end
for _,r in ipairs(rows) do merge(s,r,false) end return raw end
local function load(s) if s.safe then local ok,err=pcall(readExisting,s) if not ok then s.safe=false warn("[Contribute] Existing report will not be overwritten:",s.file) end end
print("[Loaded]",s.file,#s.rows) end
local function save(s) if #s.changed==0 then return s.safe end if s.safe then local ok,err=pcall(function() local original=readExisting(s) table.sort(s.rows,function(a,b)
local x=s.kind=="animation" and animationKey(a) or anchorKey(a) local y=s.kind=="animation" and animationKey(b) or anchorKey(b) return x<y end) local payload=HttpService:JSONEncode(s.rows)
if #payload>MAX_BYTES then error("Report size limit") end if closed or not settings.contributionScanner then error("Collection disabled") end if original then write(s.file..".bak",original)
if read(s.file..".bak")~=original then error("Backup verification failed") end end write(s.file,payload) if read(s.file)~=payload then error("Write verification failed") end end) if ok then
print("[Contribute] Saved",s.file,#s.rows,"entries") return true end warn("[Contribute] Save failed",s.file) end return false end local bodyNames={Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
LeftHand=true,RightHand=true,LeftFoot=true,RightFoot=true, LeftUpperArm=true,LeftLowerArm=true,RightUpperArm=true,RightLowerArm=true,
LeftUpperLeg=true,LeftLowerLeg=true,RightUpperLeg=true,RightLowerLeg=true,
["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true, HumanoidRootPart=true}
local function isModel(o) return o:IsA("Model") or o:IsA("Folder") or o:IsA("Accessory") or o:IsA("BasePart") end
local function previewName(name) local lower=name:lower() return lower:find("preview",1,true) or lower:find("cosmeticlab",1,true)
or lower:find("cosmeticchanger",1,true) or lower:find("localblade",1,true) end
local function inside(o,m) return o and (o==m or o:IsDescendantOf(m)) end
local function pathWithin(o,root) local segments={} while o and o~=root do table.insert(segments,1,o.ClassName..":"..o.Name) o=o.Parent end if o~=root then return nil end
return table.concat(segments,"/") end
local function rootKey(part,model) return part.ClassName..":"..part.Name.."|"..(pathWithin(part,model) or "") end
local function rootPart(model) if model:IsA("BasePart") then return model end for _,name in ipairs({"RootPart","Root","Handle"}) do local p=model:FindFirstChild(name,true)
if p and p:IsA("BasePart") then return p end end if model:IsA("Model") and model.PrimaryPart then return model.PrimaryPart end return nil end local catalog={} local canonicalParts={}
local function safeName(name) return type(name)=="string" and #name>0 and #name<=200 and not name:match("^%d+$") and not name:lower():find("custom",1,true) and not previewName(name) end
local assets=RS:FindFirstChild("Assets")
if not assets then return false,"Waiting for compatible cosmetic assets" end
local function catalogFolder(parent,name,category) local folder=parent and parent:FindFirstChild(name) if not folder then return end for _,o in ipairs(folder:GetChildren()) do
if isModel(o) and safeName(o.Name) then local entry=catalog[o.Name] or {} entry[category]=true catalog[o.Name]=entry local keys=canonicalParts[o.Name] or {}
if o:IsA("BasePart") then keys[rootKey(o,o)]=true end for _,p in ipairs(o:GetDescendants()) do if p:IsA("BasePart") then keys[rootKey(p,o)]=true end end canonicalParts[o.Name]=keys end end end
for _,parent in ipairs({assets,assets and assets:FindFirstChild("Customisation")}) do catalogFolder(parent,"Accessories","Accessories") catalogFolder(parent,"Accessory","Accessories")
catalogFolder(parent,"Cloak","Cloaks") catalogFolder(parent,"Outfits","Outfits") catalogFolder(parent,"Shirt","Shirts") catalogFolder(parent,"Pants","Pants") end
local recognized=false
for name in pairs(catalog) do if accessoryRig.observedAnimations[name] or accessoryRig.mountIndex[name] then recognized=true; break end end
if not recognized then return false,"Waiting for recognized AOT:R cosmetic templates" end
local function categoryFor(o) local known=catalog[o.Name] if known then local count,last=0,nil for cat in pairs(known) do count=count+1; last=cat end if count==1 then return last end
return "Ambiguous" end return "Unclassified" end
local function cosmeticAncestor(o,ch,allowUnknown) local known,fallback=nil,nil while o and o~=ch do if previewName(o.Name) then return nil end
if isModel(o) and not bodyNames[o.Name] and not o.Name:match("^Rig_") then if not known and catalog[o.Name] then known=o end
if not fallback and (o:IsA("Accessory") or (allowUnknown and o:IsA("Model"))) then fallback=o end end o=o.Parent end if o~=ch then return nil end return known end
local function scanAnimations(ch,desc) for _,obj in ipairs(desc) do if obj:IsA("Animator") and obj.Parent and obj.Parent:IsA("AnimationController") then
local model=cosmeticAncestor(obj.Parent.Parent,ch,true) if model then local ok,tracks=pcall(function() return obj:GetPlayingAnimationTracks() end) if ok then for _,track in ipairs(tracks) do
local success,row=pcall(function() if not track.Animation or not track.IsPlaying then return nil end return {accessory=model.Name,id=track.Animation.AnimationId,
speed=track.Speed,length=track.Length,looped=track.Looped,priority=track.Priority.Name} end) if success and row then merge(animations,row,true) end end end end end end end
local function isBody(p,ch) return p and p:IsA("BasePart") and p.Parent==ch and bodyNames[p.Name]==true end
local function jointEnds(j) if j:IsA("JointInstance") or j:IsA("WeldConstraint") then return j.Part0,j.Part1 end if j:IsA("RigidConstraint") then local a,b=j.Attachment0,j.Attachment1
if a and b then return a.Parent,b.Parent end end end
local function anchorObservation(j,ch) local a,b=jointEnds(j) if not a or not b or not a:IsA("BasePart") or not b:IsA("BasePart") then return end local abody,bbody=isBody(a,ch),isBody(b,ch)
if abody==bbody or not inside(a,ch) or not inside(b,ch) then return end local activeOk,active=pcall(function() return j.Active end) local enabledOk,enabled=pcall(function() return j.Enabled end)
if (activeOk and active==false) or (enabledOk and enabled==false) then return end local body,inner=abody and a or b,abody and b or a local model=cosmeticAncestor(inner,ch,false) if not model then
local fallback=cosmeticAncestor(inner,ch,true) if fallback and fallback:FindFirstChildWhichIsA("AnimationController",true) then model=fallback end end
if not model or inside(body,model) then return end local key=rootKey(inner,model) if not (canonicalParts[model.Name] and canonicalParts[model.Name][key]) then return end
local relative=body.CFrame:ToObjectSpace(inner.CFrame) if relative.Position.Magnitude>50 then return end local row={accessory=model.Name,category=categoryFor(model),
rig=ch:FindFirstChild("UpperTorso") and "R15" or "R6", body=body.Name,root=rootKey(inner,model),attachedPart=inner.Name, cf=cfArray(relative),size=vec(body.Size),rootSize=vec(inner.Size),
jointClass=j.ClassName,jointName=j.ClassName,bodyIsPart0=abody, evidence="Active joint; stable body-relative transform"} if j:IsA("JointInstance") then row.c0=cfArray(j.C0); row.c1=cfArray(j.C1)
row.bindCF=cfArray(abody and j.C0*j.C1:Inverse() or j.C1*j.C0:Inverse()) elseif j:IsA("RigidConstraint") then local p,q=j.Attachment0.CFrame,j.Attachment1.CFrame row.c0=cfArray(p); row.c1=cfArray(q)
row.bindCF=cfArray(abody and p*q:Inverse() or q*p:Inverse()) end local root=rootPart(model)
if root and (not inside(root,model) or not canonicalParts[model.Name][rootKey(root,model)]) then root=nil end if root then row.modelRoot=rootKey(root,model) row.modelRootSize=vec(root.Size) end
if row.bindCF then local bind=CFrame.new(table.unpack(row.bindCF)) if j:IsA("Motor6D") or frameClose(relative,bind) then relative=bind row.cf=cfArray(bind) row.evidence="Observed joint rest transform"
else return end end if not validAnchor(row) then return end return {row=row,cf=relative,body=body,inner=inner,model=model, modelRoot=root,rootCF=root and body.CFrame:ToObjectSpace(root.CFrame) or nil}
end local skipped=0
local function sample(previous) local current={} for _,plr in ipairs(Players:GetPlayers()) do if closed or not settings.contributionScanner then break end local ch=plr.Character
if ch and ch.Parent then local ok=pcall(function() local desc=ch:GetDescendants() scanAnimations(ch,desc) for _,obj in ipairs(desc) do
if obj:IsA("JointInstance") or obj:IsA("WeldConstraint") or obj:IsA("RigidConstraint") then local good,obs=pcall(anchorObservation,obj,ch) if good and obs then current[obj]=obs if previous then
local old=previous[obj] if old and old.model==obs.model and old.body==obs.body and old.inner==obs.inner and sameSize(old.row.size,obs.row.size) and sameSize(old.row.rootSize,obs.row.rootSize)
and frameClose(old.cf,obs.cf) then if old.modelRoot==obs.modelRoot and old.rootCF and obs.rootCF and frameClose(old.rootCF,obs.rootCF) then obs.row.modelRootCF=cfArray(obs.rootCF) end
merge(anchors,obs.row,true) else skipped=skipped+1 end end end end end end) if not ok then skipped=skipped+1 end end end return current end load(animations); load(anchors)
if not animations.safe or not anchors.safe then return false,"Invalid report file; preserved" end if closed or not settings.contributionScanner then return false,"Collection paused" end
local first=sample(nil) task.wait(SAMPLE_DELAY) if closed or not settings.contributionScanner then return false,"Collection paused" end sample(first)
if closed or not settings.contributionScanner then return false,"Collection paused" end local aOK=save(animations) local bOK=save(anchors)
return aOK and bOK, string.format("%d animations / %d mount records%s",#animations.rows,#anchors.rows,(aOK and bOK) and " saved" or " - save failed") end
function contribution.start() if closed or not settings.contributionScanner or contribution.running then return end contribution.running=true task.spawn(function()
while not closed and settings.contributionScanner do contribution.status="Scanning visible cosmetic metadata..." local success,saved,message=pcall(contribution.scan)
contribution.status=success and message or "Scan failed (no details collected)" if closed or not settings.contributionScanner then break end print("[Contribute]",contribution.status) for _=1,30 do
if closed or not settings.contributionScanner then break end task.wait(1) end end contribution.running=false
if not settings.contributionScanner then contribution.status="Local collection disabled" end end) end if player.Character and settings.autoCapture then pcall(accessoryRig.capture,player.Character) end
loadSelection(initialSelection,accessoryAnchor) performance.apply() cosmeticFit.makeColorEditor() refresh() setVisible(not settings.hideOnStart)
if settings.contributionScanner then contribution.start() else print("[Contribute] Optional local reports: Misc > Contributions. Nothing is uploaded.") end

