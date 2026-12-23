"""Exercise the current native-driven smooth-scroll controller with GUI/input mocks.

The mocks model native CanvasPosition separately from the translated content.
They do not simulate the Roblox renderer or claim to establish engine timing.
"""
from pathlib import Path


PREAMBLE = r'''
local now=1
local os={clock=function() return now end}
local function point(x,y,z) return {X=x,Y=y,Z=z or 0} end
local Vector2={new=point,zero=point(0,0)}
local UDim2={}
function UDim2.new(xs,xo,ys,yo) return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}} end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local Enum={UserInputType={MouseWheel="MouseWheel",MouseButton1="MouseButton1",MouseButton2="MouseButton2",MouseMovement="MouseMovement",Touch="Touch",Keyboard="Keyboard",Gamepad1="Gamepad1"}}
local connections={}
local closed=false
local function signal()
 local event={listeners={}}
 function event:Connect(fn)
  local connection={callback=fn,Connected=true}
  function connection:Disconnect() self.Connected=false end
  table.insert(self.listeners,connection)
  return connection
 end
 function event:Fire(...)
  for _,connection in ipairs(self.listeners) do if connection.Connected then connection.callback(...) end end
 end
 return event
end
local function connect(event,fn)
 local connection=event:Connect(function(...) if not closed then fn(...) end end)
 table.insert(connections,connection)
 return connection
end
local function observable(properties,onWrite)
 local events={}
 local methods={}
 function methods:GetPropertyChangedSignal(name)
  if not events[name] then events[name]=signal() end
  return events[name]
 end
 return setmetatable({}, {
  __index=function(_,key) return methods[key] or properties[key] end,
  __newindex=function(_,key,value)
   local previous=properties[key]; properties[key]=value
   if onWrite then onWrite(key,value,previous) end
   if previous~=value and events[key] then events[key]:Fire() end
  end,
 }),properties
end
local canvasWrites=0
local sizeWrites=0
local contentWrites=0
local scale=observable({Scale=1})
local listData
local list
list,listData=observable({Parent=true,CanvasPosition=point(0,0),CanvasSize=UDim2.fromOffset(0,2000),AbsoluteCanvasSize=point(500,2000),AbsoluteWindowSize=point(500,200),AbsolutePosition=point(20,40),AbsoluteSize=point(500,200),ScrollBarThickness=6},function(key,value)
 if key=="CanvasPosition" then canvasWrites+=1 end
 if key=="CanvasSize" then
  sizeWrites+=1
  listData.AbsoluteCanvasSize=point(500,value.Y.Offset*scale.Scale)
  local maximum=math.max(0,listData.AbsoluteCanvasSize.Y-listData.AbsoluteWindowSize.Y)
  listData.CanvasPosition=point(listData.CanvasPosition.X,math.clamp(listData.CanvasPosition.Y,0,maximum))
 end
end)
local content=observable({Parent=list,Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,0,2000)},function(key)
 if key=="Position" then contentWrites+=1 end
end)
local layout=observable({AbsoluteContentSize=point(500,2000)})
local panel={Visible=true}
local windowUI={listContent=content,previewOpen=false}
local UIS={InputChanged=signal(),InputBegan=signal(),InputEnded=signal(),WindowFocusReleased=signal(),WindowFocused=signal()}
local deferred={}
local task={defer=function(fn) table.insert(deferred,fn) end}
local function flushDeferred()
 local pending=deferred; deferred={}
 for _,fn in ipairs(pending) do fn() end
end
local function input(kind,z,x,y) return {UserInputType=Enum.UserInputType[kind],Position=point(x or 0,y or 0,z or 0)} end
local assertions=0
local function check(ok,message) assert(ok,message); assertions+=1 end
local function near(a,b,tolerance) return math.abs(a-b)<(tolerance or 1e-7) end
'''


CASES = r'''
local s=windowUI.scroll
local function native(y)
 -- Native writes are external to the controller and are not counted as custom writes.
 listData.CanvasPosition=point(listData.CanvasPosition.X,y)
end
local function visualOffset()
 -- Native scroll subtracts actual pixels; content Position offsets are scaled.
 return -list.CanvasPosition.Y+content.Position.Y.Offset*scale.Scale
end
local function settle(duration,fps)
 local dt=1/fps
 for _=1,math.floor(duration*fps+.5) do now+=dt; s.update(dt) end
end
local function reset(y,maximum,factor)
 closed=false; panel.Visible=true; windowUI.previewOpen=false
 s.focused=true; s.manual=false; s.moving=false; s.wheelUntil=0; s.measureQueued=false
 deferred={}; now=1
 scale.Scale=factor or 1
 listData.AbsoluteWindowSize=point(500,200*(factor or 1))
 listData.AbsolutePosition=point(20,40); listData.AbsoluteSize=point(500,200*(factor or 1)); listData.ScrollBarThickness=6
 listData.AbsoluteCanvasSize=point(500,(maximum or 1800)+listData.AbsoluteWindowSize.Y)
 listData.CanvasSize=UDim2.fromOffset(0,listData.AbsoluteCanvasSize.Y/scale.Scale)
 layout.AbsoluteContentSize=point(500,listData.AbsoluteCanvasSize.Y)
 content.Size=UDim2.new(1,0,0,listData.CanvasSize.Y.Offset)
 native(y or 0)
 s.current=y or 0; s.target=y or 0; s.lastNative=y or 0
 content.Position=UDim2.fromOffset(0,0)
 deferred={}; s.measureQueued=false
 canvasWrites=0; sizeWrites=0; contentWrites=0
end
local function wheel(destination,before)
 if before then native(destination) end
 UIS.InputChanged:Fire(input("MouseWheel",destination<s.lastNative and 1 or -1))
 if not before then native(destination) end
end

reset()
check(#connections>=8,"input and measurement listeners use the managed connection helper")
check(s.maximum()==1800,"scroll bounds use the native canvas and window")
wheel(120,false); s.update(0)
check(s.target==120 and s.current==0 and s.moving,"wheel records native destination without an initial visual jump")
check(list.CanvasPosition.Y==120 and canvasWrites==0,"first wheel destination is not added or written a second time")
check(near(visualOffset(),0),"wrapper compensates the complete native jump before easing begins")
now+=1/60; s.update(1/60)
local first=s.current
check(first>0 and first<120 and near(visualOffset(),-first),"one frame moves only part of the distance and content follows the displayed position")
check(list.CanvasPosition.Y==120 and canvasWrites==0,"animation does not fight native CanvasPosition each frame")
settle(1,60)
check(s.current==120 and not s.moving and content.Position.Y.Offset==0,"animation settles exactly with no stale compensation")

reset(); wheel(120,true); now+=1/60; s.update(1/60)
check(near(s.current,first),"native scrolling before input notification matches notification before native scrolling")

local frameResults={}
for _,fps in ipairs({30,60,144}) do
 reset(); wheel(600,false); settle(.5,fps)
 frameResults[fps]=s.current
 check(s.current>599 and s.current<=600,"easing reaches destination promptly at "..fps.." FPS")
end
check(near(frameResults[30],frameResults[60]) and near(frameResults[60],frameResults[144]),"equal elapsed time gives the same final position at 30, 60 and 144 FPS")

reset(); wheel(600,false); settle(1/6,60)
local at60=s.current
reset(); wheel(600,false); settle(1/6,144)
check(near(s.current,at60),"frame-rate independence also holds before the final snapping threshold")

reset()
wheel(100,false); wheel(200,true); wheel(300,false)
s.update(0)
check(s.target==300 and s.current==0 and canvasWrites==0,"several wheel events in one frame use the native total once")
settle(.1,60)
local partial=s.current
wheel(450,true); now+=1/60; s.update(1/60)
check(s.target==450 and s.current>partial and s.current<450,"continued scrolling extends the current animation without restarting at zero")

reset(400)
wheel(406.25,true); now+=1/60; s.update(1/60)
check(s.target==406.25 and s.current>400 and s.current<406.25,"fractional wheel movement is retained")
settle(.5,60)
check(s.current==406.25,"fractional destination is not rounded to a whole notch")

reset(400); wheel(800,false); now+=1/60; s.update(1/60)
local reversalStart=s.current
native(700); UIS.InputChanged:Fire(input("MouseWheel",1)); now+=1/60; s.update(1/60)
check(s.target<reversalStart and s.current<reversalStart,"upward reversal immediately cancels the downward backlog")
check(near(s.target,reversalStart-100) and canvasWrites==1,"reversal rebases only the remaining native delta once")
check(near(list.CanvasPosition.Y,s.target),"native scrollbar destination agrees with rebased reversal")
settle(1,60)
check(not s.moving and near(s.current,reversalStart-100),"reversed motion settles without overshoot")

reset(500); wheel(100,false); now+=1/60; s.update(1/60)
local downwardStart=s.current
native(200); UIS.InputChanged:Fire(input("MouseWheel",-1)); now+=1/60; s.update(1/60)
check(s.current>downwardStart and s.target>downwardStart,"downward reversal also cancels the upward backlog")

reset(1750); wheel(1800,false); settle(.5,60)
check(s.current==1800 and list.CanvasPosition.Y==1800,"bottom stop does not overshoot the canvas")
reset(50); wheel(0,false); settle(.5,60)
check(s.current==0 and content.Position.Y.Offset==0,"top stop does not leave a negative visual offset")
reset(0,0); wheel(0,false); s.update(1/60)
check(s.current==0 and not s.moving and canvasWrites==0,"a list shorter than its viewport never starts scrolling")

reset(100,900,.5); wheel(200,false); s.update(0)
check(content.Position.Y.Offset==200 and near(visualOffset(),-100),"scaled menu compensates native pixels in logical GUI offsets")
now+=1/60; s.update(1/60)
check(near(visualOffset(),-s.current),"scaled animation still displays the eased native position")

reset(); native(300); s.update(1/60)
check(s.current==300 and s.target==300 and not s.moving and content.Position.Y.Offset==0,"a programmatic jump without wheel input is immediate")
reset(); UIS.InputChanged:Fire(input("MouseMovement",0)); native(300); s.update(1/60)
check(s.current==300 and not s.moving,"mouse movement alone cannot arm wheel smoothing")
reset(); UIS.InputChanged:Fire(input("MouseWheel",0)); native(300); s.update(1/60)
check(s.current==300 and not s.moving,"zero wheel delta does not arm smoothing")
reset(); UIS.InputChanged:Fire(input("MouseWheel",-1)); now+=.3; native(300); s.update(1/60)
check(s.current==300 and not s.moving,"expired wheel ownership cannot smooth unrelated later jumps")

reset(400); wheel(0,false); now+=1/60; s.update(1/60)
check(s.current>0 and s.target==0 and list.CanvasPosition.Y==0,"upward animation can still be moving when its native target is already zero")
s.jump(0); s.stop(true); s.queueMeasure(); flushDeferred()
check(s.current==0 and s.target==0 and s.lastNative==0 and list.CanvasPosition.Y==0,"explicit same-value top reset survives a preserving refresh")
check(not s.moving and content.Position.Y.Offset==0,"explicit top reset leaves no queued animation or compensation")
s.jump(9999)
check(list.CanvasPosition.Y==s.maximum() and s.current==s.maximum(),"explicit navigation clamps at the native bottom")
s.jump(-100)
check(list.CanvasPosition.Y==0 and s.current==0,"explicit navigation clamps at the native top")

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
local clickPosition=s.current; local displayedBefore=visualOffset()
UIS.InputBegan:Fire(input("MouseButton1"))
check(not s.moving and s.manual and near(list.CanvasPosition.Y,clickPosition),"clicking during an animation rebases the native scroll at the displayed position")
check(near(visualOffset(),displayedBefore) and content.Position.Y.Offset==0,"a card stays under the pointer during mouse press and release")
native(700); s.update(1/60)
check(s.current==700 and not s.moving and content.Position.Y.Offset==0,"native scrollbar drag takes over immediately")
UIS.InputChanged:Fire(input("MouseWheel",-1)); native(720); s.update(1/60)
check(s.current==720 and not s.moving,"wheel input cannot steal ownership while the native scrollbar is held")
UIS.InputEnded:Fire(input("MouseButton1")); wheel(800,false); now+=1/60; s.update(1/60)
check(not s.manual and s.moving and s.current<800,"wheel smoothing resumes after releasing the scrollbar")

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
local scrollbarPress=input("MouseButton1",0,518,100)
check(s.onScrollbar(scrollbarPress),"native right scrollbar strip is recognized")
UIS.InputBegan:Fire(scrollbarPress)
check(list.CanvasPosition.Y==500 and s.current==500 and not s.moving,"grabbing the native thumb keeps the native scroll target under the pointer")
check(s.manual and content.Position.Y.Offset==0 and canvasWrites==0,"scrollbar takeover does not rebase or move the thumb")
native(650); s.update(1/60)
check(s.current==650 and content.Position.Y.Offset==0,"scrollbar dragging continues immediately after thumb takeover")
UIS.InputEnded:Fire(scrollbarPress)
check(not s.onScrollbar(input("MouseButton1",0,510,100)),"content outside the scrollbar strip is not mistaken for a thumb press")
check(not s.onScrollbar(input("MouseButton1",0,518,20)),"a press above the scroll viewport is not a thumb press")
check(not s.onScrollbar(input("Touch",0,518,100)),"touch does not use the mouse-only scrollbar hit test")
panel.Visible=false
check(not s.onScrollbar(scrollbarPress),"hidden menu scrollbar cannot claim a press")
panel.Visible=true; windowUI.previewOpen=true
check(not s.onScrollbar(scrollbarPress),"a preview overlay prevents scrollbar interception")
windowUI.previewOpen=false; reset(0,0)
check(not s.onScrollbar(scrollbarPress),"short content has no active native scrollbar strip")

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
native(650); UIS.InputBegan:Fire(input("MouseButton1"))
check(list.CanvasPosition.Y==650 and s.current==650 and not s.moving,"a native scrollbar jump that already happened is not overwritten by cancellation")

for _,kind in ipairs({"Keyboard","Gamepad1"}) do
 reset(100); wheel(500,false); now+=1/60; s.update(1/60)
 local before=s.current; UIS.InputBegan:Fire(input(kind))
 check(not s.moving and near(list.CanvasPosition.Y,before),kind.." takeover preserves visible content")
 native(700); s.update(1/60)
 check(s.current==700 and not s.moving,kind.." navigation remains immediate")
end

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
local touchPosition=s.current
UIS.InputBegan:Fire(input("Touch"))
check(s.manual and not s.moving and near(list.CanvasPosition.Y,touchPosition),"touch takeover preserves the displayed position")
native(750); s.update(1/60)
check(s.current==750 and content.Position.Y.Offset==0,"touch dragging is not eased a second time")
UIS.InputEnded:Fire(input("Touch")); now+=.3; native(780); s.update(1/60)
check(s.current==780 and not s.moving,"native touch inertia remains immediate after release")
UIS.InputBegan:Fire(input("Touch")); native(-25); s.update(1/60)
check(content.Position.Y.Offset==0 and near(visualOffset(),25),"native touch elasticity is not cancelled by the compensation layer")
UIS.InputEnded:Fire(input("Touch")); now+=.3; native(-10); s.update(1/60)
check(content.Position.Y.Offset==0 and near(visualOffset(),10),"native elastic return remains under engine ownership after touch release")

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
UIS.WindowFocusReleased:Fire()
local focusPosition=list.CanvasPosition.Y
check(not s.focused and not s.moving and not s.manual and content.Position.Y.Offset==0,"focus loss cancels movement and input ownership")
UIS.InputChanged:Fire(input("MouseWheel",-1)); s.update(1/60)
check(not s.moving and list.CanvasPosition.Y==focusPosition,"unfocused wheel notifications do not restart scrolling")
UIS.WindowFocused:Fire(); wheel(focusPosition+100,false); now+=1/60; s.update(1/60)
check(s.focused and s.moving,"wheel scrolling works again after focus returns")

reset(); wheel(500,false); now+=1/60; s.update(1/60)
panel.Visible=false; s.update(1/60)
check(not s.moving and content.Position.Y.Offset==0,"hidden menu retains no stale visual compensation")
local hiddenTarget=s.target; UIS.InputChanged:Fire(input("MouseWheel",-1)); native(700); s.update(1/60)
check(not s.moving and s.target==hiddenTarget,"hidden menus do not begin wheel animations")
panel.Visible=true; s.stop(false); s.update(1/60)
check(s.current==700 and not s.moving and content.Position.Y.Offset==0,"reopening can synchronize to the actual native offset")
reset(); wheel(500,false); now+=1/60; s.update(1/60)
windowUI.previewOpen=true; s.update(1/60)
check(not s.moving and content.Position.Y.Offset==0,"preview overlay cancels background animation")
UIS.InputChanged:Fire(input("MouseWheel",-1)); native(700); s.update(1/60)
check(not s.moving,"wheel input behind a preview cannot restart scrolling")

reset(900); wheel(1400,false); now+=1/60; s.update(1/60)
local beforeMeasure=s.current
layout.AbsoluteContentSize=point(500,800)
layout.AbsoluteContentSize=point(500,700)
layout.AbsoluteContentSize=point(500,600)
check(#deferred==1,"successive layout changes coalesce into one deferred canvas measurement")
flushDeferred()
check(list.CanvasSize.Y.Offset==600 and content.Size.Y.Offset==600 and sizeWrites==1,"measurement uses the final layout height exactly once")
check(s.current==400 and s.target==400 and not s.moving and list.CanvasPosition.Y==400,"shrinking content clamps native and visual offsets together")
check(content.Position.Y.Offset==0,"content shrink leaves no compensation beyond the new end")

reset(100,1800,.5)
layout.AbsoluteContentSize=point(500,1500); flushDeferred()
check(list.CanvasSize.Y.Offset==3000 and content.Size.Y.Offset==3000,"layout measurement converts physical size into logical canvas offsets")
local measured=list.CanvasSize.Y.Offset
content.Position=UDim2.fromOffset(0,999)
s.measure()
check(list.CanvasSize.Y.Offset==measured and sizeWrites==1,"translated content does not feed back into canvas height")
layout.AbsoluteContentSize=point(500,1500); flushDeferred()
check(sizeWrites==1,"unchanged measured size does not rewrite the canvas")

reset(100); wheel(500,false); now+=1/60; s.update(1/60)
list.AbsoluteWindowSize=point(500,300)
check(not s.moving and content.Position.Y.Offset==0,"resizing the scroll window cancels motion without stale offsets")
check(#deferred==1,"window resize queues a fresh canvas measurement")
flushDeferred()
reset(100); wheel(500,false); now+=1/60; s.update(1/60)
scale.Scale=.75
check(not s.moving and content.Position.Y.Offset==0 and #deferred==1,"scale change rebases scrolling and schedules measurement")

reset(); layout.AbsoluteContentSize=point(500,400); check(#deferred==1,"measurement pending before shutdown")
closed=true; flushDeferred()
check(sizeWrites==0,"a deferred layout callback cannot modify a closed hub")
local wheelUntil=s.wheelUntil
UIS.InputChanged:Fire(input("MouseWheel",-1))
check(s.wheelUntil==wheelUntil,"managed input callbacks are inert after shutdown")
closed=false
for _,connection in ipairs(connections) do connection:Disconnect() end
UIS.InputChanged:Fire(input("MouseWheel",-1))
check(s.wheelUntil==wheelUntil,"disconnected callbacks cannot revive wheel ownership")
print("Smooth scroll regression assertions passed:",assertions)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text(encoding="utf-8")
    start = source.index("windowUI.scroll={")
    end = source.index('local status=text(panel', start)
    controller = source[start:end]
    assert 'windowUI.listContent=frame(list,' in source, "Missing permanent content wrapper"
    assert 'list.AutomaticCanvasSize=Enum.AutomaticSize.None' in source, "Outer scroller must use explicit canvas dimensions"
    assert 'frame(list,' not in source.replace('windowUI.listContent=frame(list,', ''), "Catalog GUI still bypasses the content wrapper"
    assert 'text(list,' not in source, "A catalog control still bypasses the content wrapper"
    assert 'list:GetChildren()' not in source, "A refresh/count still treats the outer scroller as content"
    assert 'list.CanvasPosition=Vector2.zero' not in source, "Top resets must explicitly stop an existing same-value animation"
    assert 'for _,o in ipairs(windowUI.listContent:GetChildren()) do if o:IsA("GuiObject") then o:Destroy()' in source, "Refresh must preserve wrapper and layout"
    refresh_start = source.index("refresh=function()")
    assert 'windowUI.scroll.stop(true); windowUI.scroll.queueMeasure()' in source[refresh_start:refresh_start+300], "Refresh must resynchronize smooth scrolling"
    pre_render = source.index('connect(RunService.PreRender,function(dt)')
    assert source.index('windowUI.scroll.update(dt)', pre_render) < source.index('updateThumbnails()', pre_render), "Thumbnails must inspect displayed positions"
    path = Path(output_dir) / "test_scroll.luau"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(PREAMBLE + controller + CASES, encoding="utf-8")
    return path


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    print(generate(args.source, args.output_dir))
