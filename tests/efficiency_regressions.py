"""Exercise current catalog caching and visible-menu scheduling with deterministic mocks."""
from pathlib import Path


PREAMBLE = r'''
local now=0
local os={clock=function() return now end}
local counts={children=0,descendants=0,sort=0,values=0,refresh=0,status=0}
local realTable=table
local table=setmetatable({sort=function(items,less)
 counts.sort+=1; return realTable.sort(items,less)
end},{__index=realTable})
local mt={}; mt.__index=mt
function mt:FindFirstChild(name)
 for _,child in ipairs(self.children) do if child.Name==name then return child end end
end
function mt:FindFirstChildOfClass(class)
 for _,child in ipairs(self.children) do if child:IsA(class) then return child end end
end
function mt:GetChildren() counts.children+=1; return table.clone(self.children) end
function mt:GetDescendants()
 counts.descendants+=1
 local out={}
 local function visit(parent)
  for _,child in ipairs(parent.children) do out[#out+1]=child; visit(child) end
 end
 visit(self); return out
end
function mt:IsA(class)
 return self.ClassName==class or (class=="BasePart" and (self.ClassName=="Part" or self.ClassName=="MeshPart"))
end
function mt:IsDescendantOf(parent)
 local node=self.Parent
 while node do if node==parent then return true end; node=node.Parent end
 return false
end
local function object(name,class)
 return setmetatable({Name=name,ClassName=class or "Folder",children={},Transparency=0,TextureID=""},mt)
end
local function remove(child)
 local parent=child.Parent
 if parent then local index=table.find(parent.children,child); if index then table.remove(parent.children,index) end end
 child.Parent=nil
end
local function add(parent,child)
 if child.Parent then remove(child) end
 child.Parent=parent; table.insert(parent.children,child); return child
end
local RS=object("ReplicatedStorage")
local categories={"Blades","Auras","Outfits","Shirts","Pants","Accessories","ODM","Canisters","Cloaks"}
local clothingCats={Outfits=true,Shirts=true,Pants=true}
local settings={sortByValue=true,extraValues=true}
local states={}; for _,cat in ipairs(categories) do states[cat]={selected=nil} end
local requiredWings={["Angel Wings"]=true}
local bodyNames={UpperTorso=true}
local function bodyAllowed(cat,name) return name=="UpperTorso" and cat~="Pants" end
local function getPart(group,name)
 local candidate=group:FindFirstChild(name)
 return candidate and candidate:IsA("BasePart") and candidate or nil
end
local function parts(group)
 local out={}
 if group:IsA("BasePart") then out[#out+1]=group end
 for _,part in ipairs(group:GetDescendants()) do if part:IsA("BasePart") then out[#out+1]=part end end
 return out
end
local function lookupValue(cat,name)
 counts.values+=1
 if name=="Alpha" then return 1,"Hub" elseif name=="Zeta" then return 5,"Hub"
 elseif name=="Beta" and settings.extraValues then return 10,"Community" end
 return nil
end
local performance={options={lightMenu=false},nextMenuCheck=0}
local windowUI={searchAll=false,filter="All",launcher={},finishWidget=function() end}
local search={Text="",ReleaseFocus=function() end}
local panel={Visible=true}
local buttons={}; for _,cat in ipairs(categories) do buttons[cat]={} end
local tab="Blades"
local settingsTab="Settings & Misc"
local performanceTab="FPS & Weather"
local catalogSignature=nil
local list={}
local Vector2={zero={}}
windowUI.scroll={jump=function(y) list.CanvasPosition={X=0,Y=y} end,stop=function() end}
local close={}
local closed=false
local UIS={MouseIconEnabled=false,MouseBehavior="Locked"}
local Enum={MouseBehavior={Default="Default"}}
local cosmeticFit={colorUI={}}
local function fit() end
local function updateStatus() counts.status+=1 end
'''


CASES = r'''
local assertions=0
local function check(ok,message) assert(ok,message); assertions+=1 end
local function contains(items,name) return table.find(items,name)~=nil end
local function newAssets()
 local previous=RS:FindFirstChild("Assets"); if previous then remove(previous) end
 local assets=add(RS,object("Assets"))
 local blades=add(assets,object("Blades"))
 for _,name in ipairs({"Alpha","Beta","Zeta"}) do add(blades,object(name,"Model")) end
 local accessories=add(assets,object("Accessories")); add(accessories,object("Cape","Model"))
 return assets,blades,accessories
end
local empty=catalog("Accessories")
now=3
check(catalog("Accessories")==empty,"stable empty catalogs reuse their snapshot after the polling interval")
check(#names("Accessories")==0,"missing Assets does not add available-wing placeholders")
local assets,blades,accessories=newAssets()
check(contains(names("Accessories"),"Angel Wings"),"Assets appearing invalidates the empty snapshot immediately")
local items,entries=names("Blades")
check(items[1]=="Beta" and items[2]=="Zeta" and items[3]=="Alpha","value order is preserved")
local sorts,values,scans=counts.sort,counts.values,counts.children
check(names("Blades")==items,"repeated names lookups reuse the final ordered array")
check(counts.sort==sorts and counts.values==values and counts.children==scans,"unchanged lookups do not rescan, rerank or resort")
local revision=catalogState.cache.Blades.revision
now+=3
local later,laterEntries=names("Blades")
check(later==items and laterEntries==entries,"an unchanged source poll keeps both list and map identity")
check(catalogState.cache.Blades.revision==revision,"unchanged source polls retain their revision")
check(counts.sort==sorts and counts.values==values and counts.children>scans,"polling checks for new sources without rebuilding ranks or sorting")
local extra=add(blades,object("Late","Model"))
check(not contains(names("Blades"),"Late"),"new models respect the bounded source polling interval")
now+=3
check(contains(names("Blades"),"Late"),"late models appear when the source poll expires")
remove(extra)
check(sourceFor("Blades","Late")==nil,"removed models cannot be equipped from a cached entry")
now+=3
check(not contains(names("Blades"),"Late"),"removed models leave the list on the next poll")
local renamed=blades:FindFirstChild("Alpha"); renamed.Name="Renamed"
now+=3
items=names("Blades")
check(contains(items,"Renamed") and not contains(items,"Alpha"),"model renames replace their old catalog key")
renamed.Name="Alpha"; now+=3
local before=signature("Blades")
local old=blades:FindFirstChild("Alpha"); remove(old)
local replacement=add(blades,object("Alpha","Model"))
now+=3
check(signature("Blades")~=before,"same-name instance replacements invalidate the catalog signature")
check(sourceFor("Blades","Alpha").object==replacement,"same-name replacements resolve to the current object")
before=signature("Blades")
assets,blades,accessories=newAssets()
check(signature("Blades")~=before,"replacing Assets invalidates same-name cards before the TTL expires")
check(sourceFor("Blades","Alpha").object==blades:FindFirstChild("Alpha"),"root replacement never returns the old model")
local oldFolder=blades
remove(blades); blades=add(assets,object("Blades"))
for _,model in ipairs(table.clone(oldFolder.children)) do add(blades,model) end
before=signature("Blades"); now+=3
check(signature("Blades")~=before,"changing a source folder invalidates its snapshot even if its models survive")

catalogState.toggleFavorite("Blades","Unavailable favorite")
items=names("Blades")
check(contains(items,"Unavailable favorite"),"adding a favorite invalidates the ordered list")
check(names("Blades")==items,"a stable favorite list remains cached")
catalogState.toggleFavorite("Blades","Unavailable favorite")
check(not contains(names("Blades"),"Unavailable favorite"),"removing a favorite removes its unavailable placeholder")
catalogState.favorites.Blades={Loaded=true}
check(contains(names("Blades"),"Loaded"),"replacing a persisted favorite row invalidates its list")
catalogState.favorites.Blades=nil
states.Blades.selected="Selected missing"
check(contains(names("Blades"),"Selected missing"),"selecting an unavailable model adds its placeholder")
states.Blades.selected="Another missing"
items=names("Blades")
check(contains(items,"Another missing") and not contains(items,"Selected missing"),"replacing a selection invalidates its placeholder")
states.Blades.selected=nil
check(not contains(names("Blades"),"Another missing"),"clearing a selection invalidates its placeholder")
states.Accessories.selected={"Selected A","Selected B","Selected A"}
items=names("Accessories")
local occurrences=0; for _,name in ipairs(items) do if name=="Selected A" then occurrences+=1 end end
check(occurrences==1 and contains(items,"Selected B"),"accessory selection placeholders remain deduplicated")
states.Accessories.selected[2]="Selected C"
local changed=names("Accessories")
check(changed~=items and contains(changed,"Selected C") and not contains(changed,"Selected B"),"mutating the same accessory selection table invalidates the final list")
settings.sortByValue=false
check(names("Blades")[1]=="Alpha","changing sort preference immediately updates order")
settings.sortByValue=true; settings.extraValues=false
check(names("Blades")[1]=="Zeta","disabling community values refreshes cached rank data")
settings.extraValues=true
check(names("Blades")[1]=="Beta","reenabling community values refreshes cached rank data")

local outfits=add(assets,object("Outfits"))
local outfit=add(outfits,object("Late clothing","Model"))
local body=add(outfit,object("UpperTorso","Model"))
local anchor=add(body,object("UpperTorso","MeshPart"))
catalogState.invalidate()
check(not contains(names("Outfits"),"Late clothing"),"anchor-only clothing remains incompatible")
local descendantScans=counts.descendants
items=names("Outfits")
check(names("Outfits")==items and counts.descendants==descendantScans,"clothing compatibility is cached within the short interval")
local cloth=add(body,object("Cloth","MeshPart"))
check(not contains(names("Outfits"),"Late clothing"),"late clothing parts do not trigger a scan per lookup")
now+=3
check(contains(names("Outfits"),"Late clothing"),"late body geometry becomes compatible within the polling interval")
cloth.Transparency=1; now+=3
check(not contains(names("Outfits"),"Late clothing"),"compatibility rechecks changing transparency on an existing model")
anchor.TextureID="rbxassetid://1"; now+=3
check(contains(names("Outfits"),"Late clothing"),"late anchor textures are detected without a model replacement")

tab="Blades"; panel.Visible=true; performance.nextMenuCheck=0
check(performance.menuDue(true,now,false),"visible menus run the first catalog check")
windowUI.refreshCatalog()
setVisible(false)
local childScans,descScans,sortCount,refreshCount=counts.children,counts.descendants,counts.sort,counts.refresh
for _=1,5 do now+=1; if performance.menuDue(panel.Visible,now,false) then windowUI.refreshCatalog() end end
windowUI.refreshCatalog()
check(counts.children==childScans and counts.descendants==descScans and counts.sort==sortCount,"hidden menus perform no catalog scan, clothing traversal or sorting")
check(counts.refresh==refreshCount,"hidden menus do not rebuild cards")
assets,blades,accessories=newAssets(); add(blades,object("While hidden","Model"))
check(not performance.menuDue(false,now,true),"even root replacement defers hidden UI maintenance")
setVisible(true)
check(counts.refresh==refreshCount+1 and contains(names("Blades"),"While hidden"),"reopening immediately renders a root replacement and newly arrived names")
check(not performance.menuDirty and performance.nextMenuCheck==now+1,"reopening resets the normal visible-menu schedule")
check(not performance.menuDue(true,now+.5,false),"normal visible checks do not duplicate work within one second")
check(performance.menuDue(true,now+1,false),"normal visible checks resume after one second")
performance.options.lightMenu=true; performance.nextMenuCheck=0
check(performance.menuDue(true,now,false) and performance.nextMenuCheck==now+3,"light menus preserve their three-second maintenance interval")
check(not performance.menuDue(true,now+1,false),"light mode skips intermediate checks")
check(performance.menuDue(true,now+1,true),"a visible root replacement bypasses the light-menu delay")
check(not performance.menuDue(false,now+2,true),"light mode also suspends hidden UI maintenance")
check(performance.menuDue(true,now+2,false),"reopening dirty menus bypasses the remaining delay")
check(signature("Blades")==signature("Blades"),"repeated signatures preserve the current catalog value")
print("Catalog efficiency regression assertions passed:",assertions)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text(encoding="utf-8")
    start = source.index("local folders =")
    catalog = source[start:source.index("end local overlay =", start) + 3]
    start = source.index("local function accessoryList(value)")
    accessory_list = source[start:source.index("local legacyCategories=", start)]
    start = source.index("local function names(cat)")
    names = source[start:source.index("end local C={", start) + 3]
    start = source.index("local function signature(cat)")
    signature = source[start:source.index("local function diagnostic()", start)]
    start = source.index("function performance.menuDue(")
    scheduler = source[start:source.index("function performance.load(", start)]
    start = source.index("local tabs=table.clone(categories)")
    end = source.find("function windowUI.openSection(key)", start)
    if end < 0:
        end = source.index("for i,cat in ipairs(tabs) do local category=cat", start)
    refresh = source[start:end]
    start = source.index("local closePreview local cursorState=nil")
    visibility = source[start:source.index("local function updateStatus()", start)]
    assert "if performance.menuDue(panel.Visible,os.clock(),rootChanged) then\nwindowUI.refreshCatalog()" in source
    assert "setVisible(not panel.Visible); refresh()" not in source
    callback = "\nlocal function refresh() counts.refresh+=1; catalogSignature=signature(tab) end\n"
    path = Path(output_dir) / "test_efficiency.luau"
    path.write_text("\n".join((PREAMBLE, catalog, accessory_list, names, signature, scheduler, callback, refresh, visibility, CASES)), encoding="utf-8")
    return path


if __name__ == "__main__":
    import sys
    print(generate(sys.argv[1], Path(sys.argv[2])))
