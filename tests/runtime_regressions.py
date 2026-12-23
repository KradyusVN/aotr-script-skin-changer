"""Generate focused regression tests from the current hub source; no Roblox client emulation."""
from pathlib import Path
preamble=r'''
local files,decoded,writes,delays={},{},{},{}
local payload='{"save":1}'
local failWrite,corruptWrite,denyRead=nil,nil,nil
local lastEncoded=nil
local HttpService={}
function HttpService:JSONDecode(raw) if decoded[raw]==nil then error("invalid JSON") end return decoded[raw] end
function HttpService:JSONEncode(value) lastEncoded=value; return payload end
local readfile=function(path) if path==denyRead then error("access denied") end if files[path]==nil then error("missing") end return files[path] end
local writefile=function(path,value) if path==failWrite then error("disk write failed") end writes[path]=(writes[path] or 0)+1; files[path]=path==corruptWrite and "truncated" or value end
local isfile=function(path) return files[path]~=nil end
local task={delay=function(_,fn) table.insert(delays,fn) end}
local warn=function(...) end
local session={closed=false,grabEscape={options={enabled=false,speed=8}},configBlocked=false,config={maxBytes=2097152,revision=0,dirty=false,expected=nil,writing=false}}
local configPath="settings.json"
local v59ConfigPath="v59.json" local v58ConfigPath="v58.json" local previousConfigPath="v57.json"
local v56ConfigPath="v56.json" local v55ConfigPath="v55.json" local v54ConfigPath="v54.json" local legacyConfigPath="v5.json"
local canPersist=true local storageStatus=""
local categories={"Accessories","Blades","Outfits"}
local catalogState={favorites={}}
local anchorMemory,settings,profiles,accessoryAnchor,savedPosition,savedSize={},{autoSave=true},{},"Auto",nil,nil
local clothingScale=1.04 local wingAdjustments={} local wingPresets={} local presetWings={} local presetOffsets={}
local snapshot=function() return {} end
local performance={options={}}
local function sanitize(value)
 return {scale=type(value)=="table" and type(value.scale)=="number" and value.scale==value.scale and math.clamp(value.scale,.25,4) or 1}
end
local cosmeticFit={colors={},colorModes={},adjustments={},colorUI={slots={"Outfits","Accessories"}},supported={Outfits=true,Accessories=true},sanitize=sanitize}
function cosmeticFit.hex(value) return type(value)=="string" and value:match("^#%x%x%x%x%x%x$") and value:upper() or nil end
function cosmeticFit.loadColors(data) cosmeticFit.colors=data end
function cosmeticFit.cleanColorMode(value) return (value=="Texture" or value=="Solid") and value or nil end
function cosmeticFit.loadColorModes(data) cosmeticFit.colorModes=data end
local bladeFit={adjustments={},sanitize=sanitize}
local auraFit={adjustments={},sanitize=sanitize}
local accessoryRig={}
'''
cases=r'''
local tests=0
local function check(condition,message) assert(condition,message); tests+=1 end
local function reset()
 table.clear(files); table.clear(decoded); table.clear(writes); table.clear(delays)
 failWrite=nil; corruptWrite=nil; denyRead=nil; payload='{"save":1}'
 decoded[payload]={version=6.0}; session.closed=false; session.configBlocked=false
 session.config={maxBytes=2097152,revision=0,dirty=false,expected=nil,writing=false}
 settings.autoSave=true
end
local function drain() local pending=delays; delays={}; for _,fn in ipairs(pending) do fn() end end
reset()
check(session.loadConfig()==nil and not session.configBlocked,"new install must permit saving")
check(saveConfig(false),"queue initial save")
saveConfig(false); payload='{"save":3}'; decoded[payload]={version=6.0}; saveConfig(false)
check(files[configPath]==nil,"autosave must be deferred")
drain()
check(files[configPath]==payload and writes[configPath]==1,"burst autosave writes latest state once")
local first=payload; payload='{"save":4}'; decoded[payload]={version=6.0}
check(saveConfig(true),"forced save succeeds")
check(files[configPath..".bak"]==first,"verified previous-good backup")
local before=writes[configPath]; saveConfig(true)
check(writes[configPath]==before,"unchanged payload must not rewrite storage")
reset()
files[configPath]="damaged original"; files[configPath..".bak"]='{"good":true}'; decoded['{"good":true}']={version=6.0}
check(session.loadConfig().version==6.0 and session.configBlocked,"invalid main uses backup without replacing original")
check(not saveConfig(true) and files[configPath]=="damaged original","blocked autosave keeps damaged evidence")
check(session.recoverConfig(),"manual recovery succeeds after exact backup")
check(files[session.config.recoveryBackup]=="damaged original" and files[configPath]==payload,"recovery saves original separately")
reset()
files[configPath]='{"base":true}'; decoded[files[configPath]]={}; session.loadConfig()
files[configPath]='{"external":true}'; decoded[files[configPath]]={}
check(not saveConfig(true) and session.configBlocked,"external modifications must pause save")
check(files[configPath]=='{"external":true}',"external bytes preserved")
check(session.recoverConfig() and files[session.config.recoveryBackup]=='{"external":true}',"manual overwrite preserves external version")
reset()
files[configPath]='{"base":true}'; decoded[files[configPath]]={}; session.loadConfig()
corruptWrite=configPath..".bak"
check(not saveConfig(true) and files[configPath]=='{"base":true}',"unverified backup cannot permit primary write")
reset()
files[configPath]='{"base":true}'; decoded[files[configPath]]={}; session.loadConfig()
corruptWrite=configPath
check(not saveConfig(true) and session.configBlocked,"failed readback must block subsequent saves")
check(files[configPath..".bak"]=='{"base":true}',"known-good backup survives failed primary write")
reset()
saveConfig(false); session.closed=true; drain()
check(files[configPath]==nil,"retired session must not run delayed autosave")
reset()
files[configPath]='{"base":true}'; denyRead=configPath
check(session.loadConfig()==nil and session.configBlocked,"unreadable existing config must not be treated missing")
reset()
local tooBig=string.rep("x",2097153); decoded[tooBig]={}
check(session.decodeConfig(tooBig)==nil,"config byte limit")
decoded['[]']={}
check(session.decodeConfig('[]')==nil,"configuration must be an object")
local visual={clothingColors={Accessories={Cape="#112233"}},cosmeticAdjustments={Accessories={Cape={scale=2}}},clothingScale=0/0,
 wingAdjustments={Cape={height=math.huge,yaw=45}},bladeAdjustments={Kazeshini={Left={scale=2}}}}
local look=session.cleanLook(visual)
check(look.clothingScale==1.04 and look.wingAdjustments.Cape.height==0,"profile values cannot propagate nonfinite values")
visual.cosmeticAdjustments.Accessories.Cape.scale=4
check(look.cosmeticAdjustments.Accessories.Cape.scale==2,"profile transforms must be independent snapshots")
session.applyLook(look)
look.clothingColors.Accessories.Cape="#FFFFFF"
check(cosmeticFit.colors.Accessories.Cape=="#112233","loaded color maps must not alias stored loadout")
reset()
files.rows='[]'; decoded['[]']={}
check(#accessoryRig.readRows("rows")==0,"empty database accepted")
files.rows='[1]'; decoded['[1]']={{accessory="Cape"}}
check(#accessoryRig.readRows("rows")==1,"valid bounded array accepted")
files.rows='{}'; decoded['{}']={}
check(#accessoryRig.readRows("rows")==0,"object database rejected")
files.rows=string.rep(" ",4194305)
check(#accessoryRig.readRows("rows")==0,"database byte limit")
files.rows='[large]'; decoded['[large]']=table.create(10001,{})
check(#accessoryRig.readRows("rows")==0,"database row count limit")
files.rows='[bad]'; decoded['[bad]']={[1]={},extra={}}
check(#accessoryRig.readRows("rows")==0,"database mixed keys rejected")
print("Runtime reliability assertions passed:",tests)
'''

lifecycle_preamble='\nlocal closed=false\nlocal order={}\nlocal session={closed=false,config={dirty=true,revision=0},scope={}}\nlocal settings={autoSave=true}\nlocal cleanupCount=0\nlocal connections={{Disconnect=function() table.insert(order,"disconnect"); cleanupCount+=1 end}}\nlocal closePreview=function() table.insert(order,"preview") end\nlocal setVisible=function() table.insert(order,"hide") end\nlocal performance={restoreAll=function() table.insert(order,"restore") end}\nlocal categories={"Blades","Accessories"}\nlocal clear=function(cat) table.insert(order,cat); if cat=="Blades" then error("stale record") end end\nlocal overlay={Destroy=function() table.insert(order,"overlay") end}\nlocal gui={Destroy=function() table.insert(order,"gui") end}\nlocal windowUI={finishWidget=function() table.insert(order,"widgets") end,finishGrabSlider=function() table.insert(order,"slider") end}\nfunction session.flushConfig() assert(not closed and not session.closed,"save must precede close"); table.insert(order,"save") end\nsession.grabEscape={stop=function() table.insert(order,"grab") end}\nsession.scope.__ZeroXVNCosmeticHub=session\n'
lifecycle_cases='session.stop()\nassert(closed and session.closed and session.config.revision==1,"stop invalidates delayed operations")\nassert(order[1]=="widgets" and order[2]=="slider" and order[3]=="grab" and order[4]=="save" and cleanupCount==1,"finish widget/slider drags, release keys and flush before disconnect")\nassert(table.find(order,"Accessories") and table.find(order,"gui"),"one cleanup failure cannot stop other cleanup")\nassert(session.scope.__ZeroXVNCosmeticHub==nil,"release own session owner")\nlocal count=#order; session.stop(); assert(#order==count,"stop must be idempotent")\nclosed=false; session.closed=false\nlocal newer={}; session.scope.__ZeroXVNCosmeticHub=newer\nsession.stop(); assert(session.scope.__ZeroXVNCosmeticHub==newer,"late old shutdown cannot release new owner")\nprint("Lifecycle assertions passed: 6")\n'

def generate(source_path, output_dir):
    """Extract production helpers and run them in deterministic filesystem/lifecycle mocks."""
    source = Path(source_path).read_text()
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)
    def section(start, end):
        return source[source.index(start):source.index(end, source.index(start))]
    helpers = section('function session.finite', 'local function validAnchor(v)')
    storage = section('function session.configPayload', 'local closed=false local connections={}')
    rows = section('function accessoryRig.readRows', 'function accessoryRig.validNumbers')
    stop = section('function session.stop()', 'gui.Destroying:Connect(session.stop)')
    paths = [output_dir / 'test_runtime.luau', output_dir / 'test_runtime_lifecycle.luau']
    paths[0].write_text(preamble + helpers + storage + rows + cases)
    paths[1].write_text(lifecycle_preamble + stop + lifecycle_cases)
    return paths

if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Current SkinChanger.lua')
    parser.add_argument('output_dir', type=Path, help='Directory for generated Luau fixtures')
    args = parser.parse_args()
    for path in generate(args.source, args.output_dir):
        print(path)
