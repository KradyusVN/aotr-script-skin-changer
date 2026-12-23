"""Exercise production profile migration, name editing, cards and persistence callbacks."""
from pathlib import Path
import re

PREAMBLE = r'''
local tests=0
local function check(condition,message) assert(condition,message); tests+=1 end
local function clone(value)
 if type(value)~="table" then return value end
 local out={} for key,item in pairs(value) do out[clone(key)]=clone(item) end return out
end
local files,encoded,delays={},{},{}
local lastEncoded=nil local encodeCount=0 local writeCount=0 local failWrite=nil
-- The engine JSON boundary returns independent values on decode, not table aliases.
local HttpService={}
function HttpService:JSONEncode(value)
 encodeCount+=1; local raw='{"fixture":'..encodeCount..'}'
 lastEncoded=clone(value); encoded[raw]=clone(value); return raw
end
function HttpService:JSONDecode(raw)
 assert(encoded[raw],"Invalid JSON fixture"); return clone(encoded[raw])
end
local readfile=function(path) assert(files[path],"missing"); return files[path] end
local writefile=function(path,value) assert(path~=failWrite,"disk full"); writeCount+=1; files[path]=value end
local isfile=function(path) return files[path]~=nil end
local warn=function(...) end
local task={delay=function(_,callback) table.insert(delays,callback) end}
local configPath="AOTR_CosmeticLab_v6_0_42.json"
local v59ConfigPath,v58ConfigPath,previousConfigPath,v56ConfigPath,v55ConfigPath,v54ConfigPath,legacyConfigPath="v59","v58","v57","v56","v55","v54","v5"
local session={closed=false,configBlocked=false,config={maxBytes=2097152,revision=0,dirty=false,expected=nil,writing=false}}
local canPersist=true local storageStatus=""
local anchorMemory,profiles,accessoryAnchor,savedPosition,savedSize={},{},"Auto",nil,nil
local settings={autoSave=true,autoHide=false}
local catalogState={favorites={}}
local performance={options={}}
local clothingScale=1.04 local wingAdjustments,wingPresets,presetWings,presetOffsets={},{},{},{}
local function sanitize(value)
 return {scale=type(value)=="table" and type(value.scale)=="number" and value.scale==value.scale and math.clamp(value.scale,.25,4) or 1}
end
local cosmeticFit={colors={},colorModes={},adjustments={},colorUI={slots={"Outfits","Shirts","Pants","Accessories"}},supported={Outfits=true,Shirts=true,Pants=true,Accessories=true},sanitize=sanitize}
function cosmeticFit.hex(value) return type(value)=="string" and value:match("^#%x%x%x%x%x%x$") and value:upper() or nil end
function cosmeticFit.loadColors(data) cosmeticFit.colors=clone(data) end
function cosmeticFit.cleanColorMode(value) return (value=="Texture" or value=="Solid") and value or nil end
function cosmeticFit.loadColorModes(data) cosmeticFit.colorModes=clone(data) end
local bladeFit={adjustments={},sanitize=sanitize}
local auraFit={adjustments={},sanitize=sanitize}
local function signal()
 local callbacks={}
 return {
  Connect=function(_,fn) callbacks[#callbacks+1]=fn; return {Disconnect=function() end} end,
  Fire=function(_,...) for _,fn in ipairs(callbacks) do fn(...) end end,
 }
end
local function node(kind,parent)
 local obj={ClassName=kind,Name=kind,Parent=parent,children={},Activated=signal(),FocusLost=signal()}
 function obj:GetChildren() return table.clone(self.children) end
 function obj:FindFirstChild(name,recursive)
  for _,child in ipairs(self.children) do if child.Name==name then return child end end
  if recursive then for _,child in ipairs(self.children) do local found=child:FindFirstChild(name,true); if found then return found end end end
 end
 if parent then table.insert(parent.children,obj) end
 return obj
end
local Instance={new=node}
local UDim={new=function(scale,offset) return {Scale=scale,Offset=offset} end}
local UDim2={}
function UDim2.new(xs,xo,ys,yo) return {X=UDim.new(xs or 0,xo or 0),Y=UDim.new(ys or 0,yo or 0)} end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local Enum={TextTruncate={AtEnd="AtEnd"},TextXAlignment={Left="Left",Right="Right"}}
local C={panel="panel",tile="tile",button="button",accent="white",text="text",muted="muted",outline=function() end}
local function round() end
local function frame(parent,pos,size,color)
 local obj=node("Frame",parent); obj.Position=pos; obj.Size=size; obj.BackgroundColor3=color; return obj
end
local function text(parent,kind,value,pos,size,color,bg)
 local obj=node(kind,parent); obj.Text=value; obj.Position=pos; obj.Size=size; obj.TextColor3=color; obj.BackgroundColor3=bg; return obj
end
local windowUI={listContent=node("Frame")}
local refreshCount,resetCount,applyCount,hiddenCount=0,0,0,0
local refresh
local function setVisible(value) if not value then hiddenCount+=1 end end
'''

CASES = r'''
local function draw()
 windowUI.listContent=node("Frame")
 windowUI.loadoutCards()
end
refresh=function() refreshCount+=1; draw() end
local function widget(slot,name)
 local card=windowUI.listContent:FindFirstChild("LoadoutSlot"..slot)
 assert(card,"missing card "..slot)
 return name and assert(card:FindFirstChild(name,true),"missing widget "..name) or card
end
local function click(slot,name) widget(slot,name).Activated:Fire() end
local function resetStorage()
 table.clear(files); table.clear(encoded); table.clear(delays)
 session.closed=false; session.configBlocked=false
 session.config={maxBytes=2097152,revision=0,dirty=false,expected=nil,writing=false}
 canPersist=true; failWrite=nil; storageStatus=""; lastEncoded=nil; writeCount=0
 settings.autoSave=true; settings.autoHide=false; windowUI.loadoutNotice=nil
end
local function currentLook()
 for _,cat in ipairs(categories) do states[cat].selected=nil end
 states.Blades.selected="Katana"; states.Shirts.selected="Toji Shirt"; states.Accessories.selected={"Cape","Halo"}
 cosmeticFit.colors={Accessories={Cape="#123456"}}
 cosmeticFit.colorModes={Accessories={Cape="Solid"}}
 cosmeticFit.adjustments={Accessories={Cape={scale=1.4}}}
 bladeFit.adjustments={Katana={Left={scale=1.5},Right={scale=.9}}}
 auraFit.adjustments={}; wingAdjustments={}; wingPresets={}; clothingScale=1.06; accessoryAnchor="UpperTorso"
end
resetStorage(); currentLook()
check(session.cleanProfileName("  Mi\t conjunto\r\n favorito  ")=="Mi conjunto favorito","trim and collapse ASCII spacing")
check(session.cleanProfileName("A\0\1\127B")=="A B","control characters become a single space")
check(session.cleanProfileName("\u{A0}A\u{2028}\u{2029}B\u{3000}")=="A B","Unicode line separators and spaces")
check(session.cleanProfileName("A\u{202E}B\u{2066}C")=="A B C","directional control characters do not alter labels")
check(session.cleanProfileName("Espada 🗡️ · José 👩‍💻")=="Espada 🗡️ · José 👩‍💻","accents, emoji and joiner preserved")
check(session.cleanProfileName(string.rep("é",41))==string.rep("é",40),"truncate by UTF-8 characters, not bytes")
check(session.cleanProfileName(string.rep("😀",41))==string.rep("😀",40),"four-byte emoji length limit")
check(utf8.len(session.cleanProfileName(string.rep("a",39).." b"))==39,"truncation must not leave a trailing separator")
check(session.cleanProfileName(string.rep("a",39).."é")==string.rep("a",39).."é","40th multibyte character fits")
check(session.cleanProfileName(" \t\r\n\0\u{200B}\u{FEFF}")==nil,"all-whitespace name rejected")
check(session.cleanProfileName("")==nil and session.cleanProfileName(nil)==nil,"blank and missing names rejected")
check(session.cleanProfileName(4)==nil and session.cleanProfileName({})==nil and session.cleanProfileName(false)==nil,"non-string names rejected")
check(session.cleanProfileName("bad"..string.char(255))==nil,"invalid UTF-8 rejected")
check(session.cleanProfileName(string.rep("x",40)..string.char(255))==nil,"invalid suffix is not silently discarded")
check(session.cleanProfileName('<b>José</b> "A" \\')=='<b>José</b> "A" \\',"literal markup and punctuation retained")
local legacy={
 ["1"]={selected={Espadas="Legacy blade",Accesorios="Old Cape",Ropa="Shirt / Legacy shirt"},anchor="Head"},
 ["2"]={name="  Noche  ",selected={},anchor="Unknown",visual={clothingScale=math.huge}},
 ["3"]={name="Sólo nombre"},["4"]={name="Ignored",selected={}},
}
profiles=session.cleanProfiles(legacy)
check(profiles["1"].name=="Conjunto 1","legacy profile gets stable slot label")
check(profiles["1"].selected.Blades=="Legacy blade" and profiles["1"].selected.Shirts=="Legacy shirt","legacy selection aliases migrate")
check(profiles["1"].selected.Outfits==nil and profiles["1"].selected.Accessories[1]=="Old Cape","legacy outfits and accessory migrate")
check(profiles["1"].anchor=="Head" and profiles["2"].anchor=="Auto","anchor compatibility retained")
check(profiles["2"].name=="Noche" and session.profileSaved(profiles["2"]),"saved empty look remains occupied")
check(profiles["2"].visual.clothingScale==1.04,"legacy visual values sanitized")
check(profiles["3"].selected==nil and not session.profileSaved(profiles["3"]),"named empty profile stays empty")
check(profiles["4"]==nil and #session.cleanProfiles(nil)==0,"only three supported slots migrate")
local invalid=session.cleanProfiles({["1"]={name=string.char(255),selected="not a selection",visual={clothingScale=1.1}},["2"]={selected={}},["3"]={selected={}}})
check(invalid["1"].name=="Conjunto 1" and not session.profileSaved(invalid["1"]),"invalid name/selection never creates a saved empty look")
check(invalid["1"].visual==nil,"named empty profiles cannot carry partial visual changes")
check(invalid["2"].name=="Conjunto 2" and invalid["3"].name=="Conjunto 3","every legacy slot receives its own label")
check(session.profileLabel(nil,2)=="Conjunto 2","empty slot default label")
local count,groups=session.profileCounts({selected={Accessories={"Cape","Cape","Halo"},Blades="Blade",Shirts="Shirt",Unrecognized="Ignored"}})
check(count==4 and groups==3,"summary counts accessories separately, no duplicate/category inflation")
count,groups=session.profileCounts({name="Vacío"})
check(count==0 and groups==0,"named empty summary has zero cosmetics")
local prior=profiles["1"] local selected=prior.selected local visual={clothingColors={Accessories={Cape="#ABCDEF"}}}; prior.visual=visual
check(session.renameProfile("1","  Bosque 🌲  ")=="Bosque 🌲","rename sanitizes label")
check(profiles["1"]==prior and prior.selected==selected and prior.visual==visual,"rename preserves the entry and both snapshots by identity")
check(prior.anchor=="Head" and prior.selected.Blades=="Legacy blade","rename leaves selected cosmetics and anchor untouched")
check(session.renameProfile("1"," \n ")==nil and prior.name=="Bosque 🌲","invalid rename retains old label")
check(session.renameProfile("4","Unreachable")==nil and profiles["4"]==nil,"unsupported slot cannot be created")
profiles={}; draw()
check(#windowUI.listContent:GetChildren()==3,"three full-width cards render without extra slot")
for i=1,3 do
 check(widget(i,"LoadoutName").Text=="Conjunto "..i,"card displays default name")
 check(widget(i,"LoadoutName").RichText==false and widget(i,"LoadoutName").ClearTextOnFocus==false,"editor is literal and retains text on focus")
 check(not widget(i,"LoadLoadout").Active and not widget(i,"LoadLoadout").Selectable,"empty slot cannot load by mouse or controller")
 check(not widget(i,"DeleteLoadout").Active,"empty slot has no removable data")
end
local beforeReset,beforeApply=resetCount,applyCount
click(1,"LoadLoadout"); click(1,"DeleteLoadout")
check(resetCount==beforeReset and applyCount==beforeApply and writeCount==0,"programmatic empty actions are also harmless")
widget(1,"LoadoutName").Text="Mi conjunto 🗡️"
click(1,"RenameLoadout")
check(profiles["1"].name=="Mi conjunto 🗡️" and profiles["1"].selected==nil,"rename can reserve an empty slot name")
check(widget(1,"LoadoutSummary").Text:find("Vacío",1,true)~=nil and not widget(1,"LoadLoadout").Active,"reserved name still displays empty state")
check(widget(1,"DeleteLoadout").Active,"reserved empty name can be deleted")
check(files[configPath]~=nil and lastEncoded.profiles["1"].name=="Mi conjunto 🗡️","explicit rename persists through existing config path")
check(windowUI.loadoutNotice=="Nombre actualizado: Mi conjunto 🗡️" and storageStatus=="Settings saved","successful rename has named status")
local unchanged=profiles["1"]; beforeReset=resetCount; beforeApply=applyCount
click(1,"LoadLoadout")
check(resetCount==beforeReset and applyCount==beforeApply and profiles["1"]==unchanged,"name-only load cannot clear live avatar")
local writes,refreshes=writeCount,refreshCount
widget(1,"LoadoutName").Text=" \n "
click(1,"RenameLoadout")
check(profiles["1"].name=="Mi conjunto 🗡️" and profiles["1"]==unchanged,"blank UI rename preserves existing profile")
check(writeCount==writes and refreshCount==refreshes,"invalid name causes no disk write or UI rebuild")
check(widget(1,"LoadoutHint").Text:find("válido",1,true)~=nil,"invalid name displays an inline error")
widget(1,"LoadoutName").Text="name"..string.char(255)
click(1,"SaveLoadout")
check(profiles["1"]==unchanged and profiles["1"].selected==nil and writeCount==writes,"invalid UTF-8 blocks snapshot capture")
widget(1,"LoadoutName").Text="   Estilo    nocturno   "
click(1,"SaveLoadout")
check(profiles["1"].name=="Estilo nocturno" and session.profileSaved(profiles["1"]),"save commits visible sanitized name and snapshot together")
check(profiles["1"].selected.Blades=="Katana" and profiles["1"].selected.Accessories[2]=="Halo","save captures current selection")
check(profiles["1"].visual.clothingColors.Accessories.Cape=="#123456" and profiles["1"].visual.colorModes.Accessories.Cape=="Solid","save retains colors and solid mode")
check(profiles["1"].anchor=="UpperTorso" and profiles["1"].visual.clothingScale==1.06,"save captures anchor and scale")
check(widget(1,"SaveLoadout").Text=="Actualizar" and widget(1,"LoadLoadout").Active,"saved card actions switch to update/load")
check(widget(1,"LoadoutSummary").Text=="Guardado · 4 elementos · 3 categorías","saved card summary uses selection counts")
states.Accessories.selected[1]="Changed live"; cosmeticFit.colors.Accessories.Cape="#FFFFFF"
check(profiles["1"].selected.Accessories[1]=="Cape" and profiles["1"].visual.clothingColors.Accessories.Cape=="#123456","saved selection and visuals are independent snapshots")
prior=profiles["1"]; selected=prior.selected; visual=prior.visual
writes=writeCount; refreshes=refreshCount
widget(1,"LoadoutName").Text='<b>José</b> 🌙'
widget(1,"LoadoutName").FocusLost:Fire(false)
check(writeCount==writes and profiles["1"].name=="Estilo nocturno","ordinary blur does not rename or recapture")
widget(1,"LoadoutName").FocusLost:Fire(true)
check(profiles["1"]==prior and prior.name=='<b>José</b> 🌙',"Enter commits the label")
check(prior.selected==selected and prior.visual==visual and prior.anchor=="UpperTorso","Enter preserves snapshots and anchor by identity")
check(widget(1,"LoadoutName").RichText==false and windowUI.listContent:FindFirstChild("LoadoutNotice").RichText==false,"user markup never renders rich text in editor or feedback")
widget(1,"LoadoutName").Text=""
writes=writeCount; click(1,"SaveLoadout")
check(profiles["1"]==prior and prior.selected==selected and prior.visual==visual and writeCount==writes,"blank update preserves saved outfit and name")
draw(); states.Blades.selected="Updated blade"
click(1,"SaveLoadout")
check(profiles["1"].name=='<b>José</b> 🌙' and profiles["1"].selected.Blades=="Updated blade","updating selection retains the established name")
check(windowUI.loadoutNotice=='Conjunto guardado: <b>José</b> 🌙',"save status uses current label")
local decoded=session.decodeConfig(files[configPath])
check(decoded.version==6.0 and decoded.profiles["1"].name=='<b>José</b> 🌙',"name is serialized inside existing version/schema")
profiles=session.cleanProfiles(decoded.profiles)
check(profiles["1"].selected.Blades=="Updated blade" and profiles["1"].visual.clothingColors.Accessories.Cape=="#FFFFFF","configuration reload preserves selection and visual snapshot")
check(profiles["1"]~=decoded.profiles["1"] and profiles["1"].selected~=decoded.profiles["1"].selected,"reload does not alias decoded table")
-- A name-only record stays empty through the same serialization/load pipeline.
session.renameProfile("2","Por preparar 🎨"); check(saveConfig(true),"persist named empty slot")
profiles=session.cleanProfiles(session.decodeConfig(files[configPath]).profiles); draw()
check(profiles["2"].name=="Por preparar 🎨" and profiles["2"].selected==nil,"named empty slot survives reload without a fabricated snapshot")
beforeReset=resetCount; beforeApply=applyCount; click(2,"LoadLoadout")
check(resetCount==beforeReset and applyCount==beforeApply,"reloaded named empty slot is harmless")
-- Real production loadSelection runs against category reset/apply stand-ins.
currentLook(); draw(); settings.autoHide=true
local oldHidden=hiddenCount
click(1,"LoadLoadout")
check(states.Blades.selected=="Updated blade" and states.Accessories.selected[1]=="Changed live","load restores saved cosmetics using original selection logic")
check(cosmeticFit.colors.Accessories.Cape=="#FFFFFF" and cosmeticFit.colorModes.Accessories.Cape=="Solid","load restores independent visual settings")
check(accessoryAnchor=="UpperTorso" and hiddenCount==oldHidden+1,"load retains anchor and auto-hide behavior")
check(windowUI.loadoutNotice=='Conjunto cargado: <b>José</b> 🌙',"load message identifies the named outfit")
profiles["3"]={name="Original",selected={},anchor="Auto"}; draw()
click(3,"LoadLoadout")
local empty=true for _,cat in ipairs(categories) do if states[cat].selected~=nil then empty=false end end
check(empty and accessoryAnchor=="Auto","deliberately saved empty look restores original avatar")
check(widget(3,"LoadoutSummary").Text=="Guardado · sin cosméticos","saved empty state is distinct from unused slot")
settings.autoHide=false
local liveReset=resetCount; click(2,"DeleteLoadout")
check(profiles["2"]==nil and widget(2,"LoadoutName").Text=="Conjunto 2","deleting name-only slot restores default name")
check(windowUI.loadoutNotice=="Conjunto eliminado: Por preparar 🎨" and resetCount==liveReset,"deleting saved metadata never changes live avatar")
click(1,"DeleteLoadout")
check(profiles["1"]==nil and lastEncoded.profiles["1"]==nil,"delete persists removal through same schema")
-- Persist errors stay truthful and must not be replaced with optimistic success.
currentLook(); draw(); widget(1,"LoadoutName").Text="Protegido"; click(1,"SaveLoadout")
prior=profiles["1"]; selected=prior.selected; visual=prior.visual
local diskBefore=files[configPath]
failWrite=configPath; widget(1,"LoadoutName").Text="Cambio local"; click(1,"RenameLoadout")
check(profiles["1"]==prior and prior.selected==selected and prior.visual==visual,"failed persistence still cannot replace snapshots during rename")
check(storageStatus=="Save failed; retry in Settings" and files[configPath]==diskBefore,"save failure retains diagnostics and previous disk bytes")
check(windowUI.loadoutNotice:find(storageStatus,1,true)~=nil and windowUI.loadoutNotice:find("solo en esta sesión",1,true)~=nil,"save failure is visible as session-only, not success")
failWrite=nil; session.configBlocked=true; session.config.reason="Settings changed externally; file preserved"
widget(1,"LoadoutName").Text="Bloqueado"; click(1,"SaveLoadout")
check(storageStatus==session.config.reason and files[configPath]==diskBefore,"blocked persistence reason and original file preserved")
check(windowUI.loadoutNotice:find(session.config.reason,1,true)~=nil and not windowUI.loadoutNotice:find("Conjunto guardado",1,true),"blocked update never reports saved success")
click(1,"LoadLoadout")
check(windowUI.loadoutNotice:find("Conjunto cargado: Bloqueado",1,true)~=nil and windowUI.loadoutNotice:find(session.config.reason,1,true)~=nil,"successful in-session load includes autosave failure separately")
session.configBlocked=false; canPersist=false
widget(1,"LoadoutName").Text="Sin almacenamiento"; click(1,"RenameLoadout")
check(storageStatus=="Session only: storage unavailable" and windowUI.loadoutNotice:find(storageStatus,1,true)~=nil,"unavailable storage remains explicit")
-- Relative geometry remains valid at compact and expanded content widths.
for _,width in ipairs({536,650,770}) do
 local card=widget(1); local cardWidth=width*card.Size.X.Scale+card.Size.X.Offset
 local box=widget(1,"LoadoutName"); local rename=widget(1,"RenameLoadout")
 local boxX=cardWidth*box.Position.X.Scale+box.Position.X.Offset
 local boxW=cardWidth*box.Size.X.Scale+box.Size.X.Offset
 local renameX=cardWidth*rename.Position.X.Scale+rename.Position.X.Offset
 check(boxW>=300 and boxX+boxW<=renameX-6,"name and rename action never overlap at width "..width)
 check(renameX+rename.Size.X.Offset<=cardWidth-10,"rename action remains within card at width "..width)
 local actionWidth=cardWidth-24 local last=0
 for _,name in ipairs({"SaveLoadout","LoadLoadout","DeleteLoadout"}) do
  local b=widget(1,name); local x=actionWidth*b.Position.X.Scale+b.Position.X.Offset; local w=actionWidth*b.Size.X.Scale+b.Size.X.Offset
  check(w>140 and x>=last-.001 and x+w<=actionWidth+.001,"action fits without overlap at width "..width)
  last=x+w
 end
end
print("Named loadout assertions passed:",tests)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text()
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    def section(start, end):
        begin = source.index(start)
        return source[begin:source.index(end, begin)]

    assert 'profiles=session.cleanProfiles(data.profiles)' in source
    assert 'if settingsPage=="Loadouts" then windowUI.loadoutCards() end' in source
    categories = re.search(r'local categories\s*=\s*(\{[^\n]+?\})', source).group(0)
    anchors = re.search(r'local anchors\s*=\s*(\{[^\n]+?\})', source).group(0)
    helper_scope = categories + '\n' + anchors + r'''
local states={} for _,cat in ipairs(categories) do states[cat]={selected=nil} end
local function reset(cat) states[cat].selected=nil; resetCount+=1 end
local function apply(cat,value) states[cat].selected=clone(value); applyCount+=1; return true end
'''
    helpers = section('function session.finite', 'local function validAnchor(v)')
    profiles = section('local function accessoryList(value)', 'local initialSelection={} if canPersist then')
    snapshot = section('local function snapshot()', 'function session.configPayload()')
    storage = section('function session.configPayload()', 'local closed=false local connections={}')
    load_selection = section('local function loadSelection(selected,anchor)', 'local previewModal=nil')
    cards = section('function windowUI.loadoutCards()', 'refresh=function()')
    path = output_dir / 'test_loadouts.luau'
    path.write_text(PREAMBLE + helper_scope + helpers + profiles + snapshot + storage + load_selection + '\n' + cards + CASES)
    return [path]


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output_dir', type=Path)
    args = parser.parse_args()
    for output in generate(args.source, args.output_dir):
        print(output)
