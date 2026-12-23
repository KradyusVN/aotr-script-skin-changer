"""Exercise current floating-widget control logic with deterministic GUI/input mocks."""
from pathlib import Path

PREAMBLE = r'''
local now=0
local os={clock=function() return now end}
local vectorMT={}
vectorMT.__sub=function(a,b) return setmetatable({X=a.X-b.X,Y=a.Y-b.Y,Z=(a.Z or 0)-(b.Z or 0)},vectorMT) end
local function point(x,y) return setmetatable({X=x,Y=y,Z=0},vectorMT) end
local Vector2={zero=point(0,0)}
local UDim2={}
function UDim2.new(xs,xo,ys,yo) return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}} end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local Enum={UserInputType={MouseButton1="MouseButton1",MouseButton2="MouseButton2",MouseMovement="MouseMovement",Touch="Touch",Keyboard="Keyboard",Gamepad1="Gamepad1"}}
local session={widgetPositions={},grabEscape={options={enabled=false,speed=8}}}
function session.finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local viewport=point(800,600)
local windowUI={viewport=function() return viewport end}
local saves=0
local function saveConfig() saves+=1 end
local function connect(signal,fn) signal.callback=fn end
local function object(x,y,w,h)
 return {Parent={},Visible=true,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),AbsoluteSize=point(w,h),InputBegan={}}
end
local function input(kind,x,y) return {UserInputType=Enum.UserInputType[kind],Position=point(x,y)} end
local function approx(a,b) return math.abs(a-b)<1e-7 end
local tests=0
local function check(condition,message) assert(condition,message); tests+=1 end
'''

CASES = r'''
local original={launcher={x=.25,y=.75},fps={x=2,y=-1},unknown={x=.5,y=.5}}
local clean=session.cleanWidgetPositions(original)
check(clean.launcher.x==.25 and clean.launcher.y==.75,"valid normalized position")
check(clean.fps.x==1 and clean.fps.y==0,"loaded positions clamp into visible travel range")
check(clean.unknown==nil,"unknown widget names excluded")
original.launcher.x=.9
check(clean.launcher.x==.25,"loaded positions copied independently")
check(next(session.cleanWidgetPositions(nil))==nil,"legacy config without positions supported")
check(next(session.cleanWidgetPositions({launcher={x=0/0,y=1},fps={x=math.huge,y=0}}))==nil,"nonfinite positions rejected")
check(next(session.cleanWidgetPositions({launcher={x=".5",y=1},fps="invalid"}))==nil,"invalid position types rejected")

local launcher=object(14,266,68,68); launcher.Position=UDim2.new(0,14,.5,-34)
local fps=object(674,12,112,28); fps.Position=UDim2.new(1,-126,0,12)
windowUI.attachWidget("launcher",launcher); windowUI.attachWidget("fps",fps); windowUI.layoutWidgets()
check(launcher.Active and fps.Active,"both widgets receive GUI pointer input")
check(launcher.ZIndex==10 and fps.ZIndex==10,"widgets above hub and below color editor")
check(launcher.Position.X.Offset==14 and launcher.Position.Y.Offset==266,"launcher default local layout")
check(fps.Position.X.Offset==674 and fps.Position.Y.Offset==12,"FPS default top-right layout")
windowUI.beginWidget("launcher",input("Keyboard",20,270))
check(windowUI.widgetDrag==nil,"keyboard input cannot begin pointer drag")

local click=input("MouseButton1",20,280)
launcher.InputBegan.callback(click)
windowUI.moveWidget(input("MouseMovement",23,282),false)
check(launcher.Position.X.Offset==14 and launcher.Position.Y.Offset==266,"tiny click movement does not reposition")
check(windowUI.widgetActivated("launcher",click),"ordinary click still opens launcher")
windowUI.finishWidget(click)
check(saves==0 and session.widgetPositions.launcher==nil,"ordinary click does not save a position")

local press=input("MouseButton1",20,316) -- A nonzero top-bar offset must not add a jump.
windowUI.beginWidget("launcher",press)
windowUI.moveWidget(input("MouseMovement",60,341),false)
check(launcher.Position.X.Offset==54 and launcher.Position.Y.Offset==291,"pointer deltas preserve GUI-local origin with inset")
check(saves==0,"drag movement never writes configuration")
windowUI.beginWidget("fps",input("MouseButton1",700,20))
check(windowUI.widgetDrag.key=="launcher","only one widget owns a drag")
press.Position=point(60,341)
check(not windowUI.widgetActivated("launcher",press),"Activated before InputEnded is suppressed after drag")
windowUI.finishWidget(press)
check(saves==1 and windowUI.widgetDrag==nil,"release commits one position")
check(approx(session.widgetPositions.launcher.x,48/720) and approx(session.widgetPositions.launcher.y,285/520),"saved position normalized over actual available travel")
check(not windowUI.widgetActivated("launcher",press),"Activated after InputEnded is suppressed for same pointer")
check(not windowUI.widgetActivated("launcher",nil),"nil-input delayed activation has short suppression guard")
windowUI.beginWidget("launcher",press); windowUI.finishWidget(press)
check(windowUI.widgetActivated("launcher",press),"new press clears suppression even if engine reuses mouse InputObject")
check(saves==1,"deliberate click after drag does not write again")
now=1
check(windowUI.widgetActivated("launcher",input("Gamepad1",0,0)),"later deliberate activation remains enabled")

local touch=input("Touch",700,20)
windowUI.beginWidget("fps",touch)
local unrelated=input("Touch",0,0)
windowUI.moveWidget(unrelated,false); windowUI.finishWidget(unrelated)
check(windowUI.widgetDrag.input==touch and fps.Position.X.Offset==674,"other touch cannot move or end active drag")
touch.Position=point(500,120)
windowUI.moveWidget(touch,false)
check(fps.Position.X.Offset==474 and fps.Position.Y.Offset==112,"FPS follows its touch independently")
check(saves==1,"touch movement remains unsaved until release")
windowUI.finishWidget(touch)
check(saves==2 and session.widgetPositions.fps~=nil,"FPS release persists its own coordinates")
check(approx(session.widgetPositions.launcher.x,48/720),"FPS drag cannot alter saved icon position")

local iconPosition=table.clone(session.widgetPositions.launcher)
viewport=point(320,180); windowUI.layoutWidgets()
check(launcher.Position.X.Offset>=6 and launcher.Position.X.Offset+68<=314,"icon remains horizontally on screen after resize")
check(launcher.Position.Y.Offset>=6 and launcher.Position.Y.Offset+68<=174,"icon remains vertically on screen after resize")
check(fps.Position.X.Offset>=6 and fps.Position.X.Offset+112<=314,"FPS remains horizontally on screen after resize")
check(saves==2 and session.widgetPositions.launcher.x==iconPosition.x,"resizing preserves normalized preference without saves")

local edge=input("MouseButton1",0,0)
windowUI.beginWidget("fps",edge)
windowUI.moveWidget(input("MouseMovement",9999,9999),false)
edge.Position=point(9999,9999); windowUI.finishWidget(edge)
check(fps.Position.X.Offset==202 and fps.Position.Y.Offset==146,"drag clamps to bottom-right usable bounds")
check(session.widgetPositions.fps.x==1 and session.widgetPositions.fps.y==1,"edge placement persists as normalized endpoint")
check(saves==3,"clamped drag saves once")

local lost=input("MouseButton1",100,100)
windowUI.beginWidget("launcher",lost); windowUI.moveWidget(input("MouseMovement",120,110),false)
windowUI.finishWidget(nil)
check(windowUI.widgetDrag==nil and saves==4,"focus loss safely finishes and persists drag")
check(not windowUI.widgetActivated("launcher",lost),"focus-loss release cannot accidentally open menu")

local stale=input("MouseButton1",10,10)
local beforeX=fps.Position.X.Offset
windowUI.beginWidget("fps",stale)
windowUI.moveWidget(input("MouseMovement",-20,10),false)
windowUI.finishWidget(stale)
check(fps.Position.X.Offset==beforeX-30,"stale MouseButton1 release position cannot undo latest MouseMovement")
check(saves==5,"stale mouse release still saves exactly once")

viewport=point(40,20); windowUI.layoutWidgets()
check(fps.Position.X.Offset==0 and fps.Position.Y.Offset==0,"viewport smaller than widget has finite nonnegative placement")
check(saves==5,"small-viewport clamping does not write configuration")
'''

PAYLOAD_PREAMBLE = r'''
local HttpService={JSONEncode=function(_,value) return value end}
local performance={options={}}
local cosmeticFit={adjustments={},colors={}}
local bladeFit={adjustments={}}
local auraFit={adjustments={}}
local catalogState={favorites={}}
local function snapshot() return {} end
'''

PAYLOAD_CASES = r'''
local payload=session.configPayload()
check(payload.widgetPositions.fps.x==session.widgetPositions.fps.x,"actual config payload includes normalized FPS position")
check(payload.widgetPositions.launcher.y==session.widgetPositions.launcher.y,"actual config payload includes normalized icon position")
local recovered=session.cleanWidgetPositions(payload.widgetPositions)
check(recovered.fps~=session.widgetPositions.fps and recovered.fps.x==session.widgetPositions.fps.x,"saved positions restore through validated independent copy")
print("Widget regression assertions passed:",tests)
'''


def generate(source_path, output_dir):
    source=Path(source_path).read_text()
    sanitizer=source[source.index('function session.cleanWidgetPositions('):source.index('function session.namedMap(')]
    controller=source[source.index('windowUI.widgets={}'):source.index('local function fit()',source.index('windowUI.widgets={}'))]
    payload=source[source.index('function session.configPayload()'):source.index('function session.flushConfig()')]
    path=Path(output_dir)/'test_widgets.luau'
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(PREAMBLE+sanitizer+controller+CASES+PAYLOAD_PREAMBLE+payload+PAYLOAD_CASES)
    return path


if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('output_dir',type=Path)
    args=parser.parse_args()
    print(generate(args.source,args.output_dir))
