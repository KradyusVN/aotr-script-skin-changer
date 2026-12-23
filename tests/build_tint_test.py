from pathlib import Path
import argparse
parser=argparse.ArgumentParser()
parser.add_argument("source",type=Path)
parser.add_argument("output",type=Path)
args=parser.parse_args()
w=Path(__file__).resolve().parent
s=args.source.read_text()
block=s[s.index('cosmeticFit.colors={}'):s.index('function cosmeticFit.sanitize')]
select=s[s.index('function cosmeticFit.currentColors()'):s.index('function cosmeticFit.visibleMenu')]
init='''\nlocal saved=0\nlocal function saveConfig() saved+=1 end\nlocal states={}\nfor _,cat in ipairs(cosmeticFit.colorUI.slots) do states[cat]={records={}} end\nlocal function accessoryList(v) return type(v)=="table" and v or (v and {v} or {}) end\n'''
look_init='''
local session={grabEscape={options={enabled=false,speed=8}}}
local clothingScale=1.04 local wingAdjustments={} local wingPresets={} local presetWings={} local presetOffsets={}
local bladeFit={adjustments={},sanitize=function(value) return value or {} end}
local auraFit={adjustments={},sanitize=function(value) return value or {} end}
cosmeticFit.supported=cosmeticFit.colorSupported; cosmeticFit.adjustments={}
cosmeticFit.sanitize=function(value) return value or {} end
local HttpService={JSONEncode=function(_,value) return value end}
local anchorMemory,settings,profiles={},{},{}
local accessoryAnchor,savedPosition,savedSize="Auto",nil,nil
local performance={options={}} local catalogState={favorites={}}
local function snapshot() return {} end
'''
look=s[s.index('function session.finite'):s.index('function session.decodeConfig')]
payload=s[s.index('function session.configPayload'):s.index('function session.flushConfig')]
args.output.write_text((w/'test_tint_preamble.luau').read_text()+block+(w/'test_tint_cases.luau').read_text()+init+select+(w/'test_tint_selection.luau').read_text()+look_init+look+payload+(w/'test_solid_color_cases.luau').read_text())
print(f'Generated {args.output} from {args.source}')
