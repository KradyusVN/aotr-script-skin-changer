"""Exercise the current titan-grab controller with GUI, input, and timing doubles.

The test reads production functions on each run. It does not emulate Roblox or
establish that a particular live game build uses the observed prompt hierarchy.
"""
from pathlib import Path


PREAMBLE = r'''
local checked=0
local function check(value,message) assert(value,message); checked+=1 end
local function near(a,b) return math.abs(a-b)<1e-7 end
local now=1 local os={clock=function() return now end}
local function point(x,y) return {X=x,Y=y} end
local Vector2={new=point}
local UDim2={new=function(xs,xo,ys,yo) return {X={Scale=xs or 0,Offset=xo or 0},Y={Scale=ys or 0,Offset=yo or 0}} end}
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local Enum={KeyCode={}}
Enum.UserInputType={MouseButton1="MouseButton1",MouseButton2="MouseButton2",MouseMovement="MouseMovement",Touch="Touch",Keyboard="Keyboard"}
Enum.TextXAlignment={Left="Left",Right="Right"}
for c=65,90 do local name=string.char(c); Enum.KeyCode[name]={Name=name} end
for _,name in ipairs({"Space","Up","Down","Left","Right","Zero","One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Escape","Return","Unknown","LeftControl","Backquote"}) do Enum.KeyCode[name]={Name=name} end
setmetatable(Enum.KeyCode,{__index=function(_,name) error("Invalid key "..tostring(name)) end})
local guiKinds={Frame=true,CanvasGroup=true,TextLabel=true,TextButton=true,ImageLabel=true,ImageButton=true,ScrollingFrame=true}
local scans=0
local created=0
local function signal()
 local callbacks={}
 return {Connect=function(_,fn) callbacks[#callbacks+1]=fn; return {Disconnect=function() end} end,
  Fire=function(_,...) for _,fn in ipairs(callbacks) do fn(...) end end}
end
local function node(kind,name,parent)
 created+=1
 local o={ClassName=kind,Name=name or kind,Parent=parent,children={},Visible=true,Enabled=true,GroupTransparency=0,ClipsDescendants=false,
  AbsolutePosition=point(100,100),AbsoluteSize=point(200,100),Activated=signal(),InputBegan=signal()}
 if kind=="ScreenGui" or kind=="PlayerGui" then o.AbsolutePosition=point(0,0); o.AbsoluteSize=point(1200,800) end
 function o:IsA(class) return class==self.ClassName or class=="Instance" or (class=="GuiObject" and guiKinds[self.ClassName]==true) end
 function o:GetChildren() scans+=1; return table.clone(self.children) end
 function o:FindFirstChild(childName) for _,child in ipairs(self.children) do if child.Name==childName then return child end end end
 function o:FindFirstChildOfClass(class) for _,child in ipairs(self.children) do if child:IsA(class) then return child end end end
 if parent then parent.children[#parent.children+1]=o end
 return o
end
local function mount(object,parent)
 local previous=object.Parent
 if previous then for i,child in ipairs(previous.children) do if child==object then table.remove(previous.children,i); break end end end
 object.Parent=parent
 if parent then parent.children[#parent.children+1]=object end
end
local session,pg,player,UIS,game,guiService
local windowUI,list,panel,uiSaves,scrollStops,lastForce
local C={text="text",muted="muted",accent="white",tile="tile",panel="panel",edge="edge",outline=function() end}
function C.surface(object,color) object.BackgroundColor3=color end
local function round() end
local function frame(parent,position,size,color)
 local object=node("Frame","Frame",parent); object.Position=position; object.Size=size; object.BackgroundColor3=color; return object
end
local function text(parent,kind,value,position,size,color,background)
 local object=node(kind,kind,parent); object.Position=position; object.Size=size; object.Text=value; object.TextColor3=color; object.BackgroundColor3=background; return object
end
local function saveConfig(force) uiSaves+=1; lastForce=force; return true end
local delayed={}
local warnings=0 local warn=function() warnings+=1 end
local task={delay=function(delay,callback) delayed[#delayed+1]={at=now+delay,callback=callback} end}
local function runDelayed()
 local guard=0
 while #delayed>0 do
  guard+=1; assert(guard<100,"release retries must be bounded")
  local entry=table.remove(delayed,1); now=math.max(now,entry.at); entry.callback()
 end
end
local events,attempts,physical,virtual,createCount,managerCount,virtualMode,managerMode,failDown,failUp,onCreate,onSend
local function send(backend,down,key,repeated,target)
 attempts[#attempts+1]={backend=backend,down=down,key=key,time=now}
 if (down and failDown) or (not down and failUp) then error("Input rejected") end
 check(repeated==false,"game keys are not OS repeat events")
 if backend=="manager" then check(target==game,"legacy input remains inside the game DataModel") end
 events[#events+1]={backend=backend,down=down,key=key,time=now}
 virtual[key]=down or nil
 if onSend then onSend(down,key) end
end
local function environment()
 now=1; scans=0; created=0; session={closed=false}; delayed={}; warnings=0
 uiSaves=0; scrollStops=0; lastForce=nil
 list=node("ScrollingFrame","MainList"); list.ScrollingEnabled=true
 panel={Visible=true}
 windowUI={listContent=node("Frame","Content",list),drawerOpen=false,scroll={stop=function() scrollStops+=1 end}}
 events={}; attempts={}; physical={}; virtual={}; createCount=0; managerCount=0
 virtualMode=true; managerMode=true; failDown=false; failUp=false; onCreate=nil; onSend=nil
 pg=node("PlayerGui","PlayerGui",node("Player","Player"))
 local character=node("Model","Character",node("Folder","Workspace"))
 local humanoid=node("Humanoid","Humanoid",character); humanoid.Health=100
 player={Character=character}; guiService={MenuIsOpen=false}
 UIS={textBox=nil}
 function UIS:GetFocusedTextBox() return self.textBox end
 function UIS:IsKeyDown(key) return physical[key]==true or virtual[key]==true end
 function UIS:CreateVirtualInput()
  createCount+=1
  if not virtualMode then error("Virtual input unsupported") end
  if onCreate then onCreate() end
  return {SendKey=function(_,down,key,repeated) send("virtual",down,key,repeated) end}
 end
 local manager={SendKeyEvent=function(_,down,key,repeated,target) send("manager",down,key,repeated,target) end}
 game={}
 function game:GetService(name)
  if name=="GuiService" then return guiService end
  if name=="VirtualInputManager" then managerCount+=1; if not managerMode then error("Manager unsupported") end; return manager end
  error("Unexpected service "..name)
 end
end
local function makePanel(names)
 local interface=node("ScreenGui","Interface",pg)
 local buttons=node("Frame","Buttons",interface)
 local keys={}
 for i,name in ipairs(names or {"W","A","D"}) do
  local key=node("ImageButton",name,buttons)
  key.AbsolutePosition=point(110+(i-1)*30,110); key.AbsoluteSize=point(24,24)
  keys[#keys+1]=key
 end
 return buttons,keys,interface
end
local function presses()
 local out={}
 for _,event in ipairs(events) do if event.down then out[#out+1]=event end end
 return out
end
'''


CASES = r'''
local g
local function fresh(names,enabled)
 environment(); install(); g=session.grabEscape
 local buttons,keys,interface=makePanel(names)
 g.focused=true -- The active scenarios represent an observed WindowFocused/input event.
 if enabled~=false then g.setEnabled(true) end
 return buttons,keys,interface
end
local function tick(time) now=time; g.tick(now) end

environment(); install(); g=session.grabEscape
check(not g.focused,"startup waits for observed window focus or physical input")
fresh(nil,false)
check(not g.options.enabled and g.options.speed==8 and g.status=="Disabled","automation defaults off at eight keys per second")
tick(1); tick(100)
check(#events==0 and createCount==0 and scans==0,"disabled automation neither scans nor acquires an input backend")
for _,case in ipairs({{0,1},{-5,1},{1,1},{8.4,8},{8.6,9},{20,20},{100,20},{math.huge,8},{-math.huge,8},{"10",8},{false,8}}) do
 check(g.cleanSpeed(case[1])==case[2],"speed sanitization: "..tostring(case[1]))
end
check(g.cleanSpeed(0/0)==8 and g.cleanSpeed(nil)==8,"NaN and missing speed use the default")
g.load({enabled=true,speed=13})
check(g.options.enabled and g.options.speed==13,"saved enabled flag and speed load together")
g.load({enabled="true",speed=100})
check(not g.options.enabled and g.options.speed==20,"invalid boolean cannot turn automation on and speed remains bounded")
g.load({enabled=true,speed=0/0})
check(g.options.enabled and g.options.speed==8,"invalid stored speed does not poison timing")
g.load(nil); check(g.options.enabled and g.options.speed==8,"missing legacy settings preserve defaults/current options")
for _,name in ipairs({"A","Z","W","Space","Left","Nine"}) do check(g.keyCode(name)==Enum.KeyCode[name],"supported prompt key: "..name) end
for _,name in ipairs({"Escape","Return","Unknown","LeftControl","Backquote","w"," W ","A+B","Settings","F1","",false,3}) do check(g.keyCode(name)==nil,"non-game or malformed prompt key is rejected: "..tostring(name)) end

local buttons,keys,interface=fresh()
local container,items=g.prompts()
check(container==buttons and #items==3 and items[1].key==Enum.KeyCode.W,"direct prompts are read from the exact supported hierarchy")
local wrapper=node("Frame","Decorations",buttons); node("TextLabel","S",wrapper)
node("Folder","Q",buttons); node("UIListLayout","Layout",buttons); node("ImageButton","Escape",buttons)
container,items=g.prompts()
check(#items==3,"nested, layout, non-GUI and system-key children are not sent")
buttons.Name="OtherButtons"; check(select(1,g.prompts())==nil,"no fallback to unrelated panels")
buttons.Name="Buttons"; interface.Name="AnotherInterface"; check(select(1,g.prompts())==nil,"UI root must have the exact observed name")
interface.Name="Interface"; buttons.Visible=false; check(select(1,g.prompts())==nil,"hidden minigame panel is inactive")
buttons.Visible=true; interface.Enabled=false; check(not g.visible(keys[1]),"disabled ScreenGui gates all nested prompts")
interface.Enabled=true; keys[1].Visible=false; check(not g.visible(keys[1]),"hidden individual prompts are ignored")
keys[1].Visible=true; keys[1].AbsoluteSize=point(0,24); check(not g.visible(keys[1]),"zero-width prompt cannot trigger input")
keys[1].AbsoluteSize=point(24,24)
local group=node("CanvasGroup","Fade",interface); group.GroupTransparency=1; mount(buttons,group)
check(not g.visible(keys[1]),"fully transparent CanvasGroup blocks input")
group.GroupTransparency=0; check(g.visible(keys[1]),"visible CanvasGroup allows the prompt")
mount(buttons,interface); buttons.ClipsDescendants=true; keys[1].AbsolutePosition=point(500,500)
check(not g.visible(keys[1]),"fully clipped prompts are inactive")
keys[1].AbsolutePosition=point(290,110); check(g.visible(keys[1]),"partly visible prompts remain eligible")
buttons.ClipsDescendants=false; keys[1].AbsolutePosition=point(1400,110)
check(not g.visible(keys[1]),"off-screen prompts are clipped by their ScreenGui viewport")
keys[1].AbsolutePosition=point(110,110); mount(buttons,node("Frame","UnrelatedRoot"))
check(not g.visible(keys[1]),"objects outside the current PlayerGui are rejected")
buttons,keys,interface=fresh({})
for i=1,100 do local key=node("ImageButton","W",buttons); key.AbsolutePosition=point(110,110); key.AbsoluteSize=point(24,24) end
container,items=g.prompts(); check(#items==64,"direct-child processing has a fixed upper bound")

buttons,keys=fresh()
tick(1)
check(#events==1 and events[1].down and events[1].key==Enum.KeyCode.W,"first step emits one current key-down")
check(g.heldKey==Enum.KeyCode.W and near(g.nextPress,1.125),"controller owns the held key and next interval")
tick(1.02); check(#events==1,"short frame preserves key hold without another press")
tick(1.04); check(#events==2 and not events[2].down and not g.heldKey,"key-up precedes every later key-down")
tick(1.124); check(#events==2,"default rate does not press before its deadline")
tick(1.125); check(#events==3 and events[3].key==Enum.KeyCode.A and events[3].down,"second pulse rereads and advances through current children")
tick(1.17); tick(1.25); check(presses()[3].key==Enum.KeyCode.D,"third current prompt is processed independently")
tick(1.30); tick(1.375); check(presses()[4].key==Enum.KeyCode.W,"remaining visible prompts can be retried in a new round")
check(createCount==1 and managerCount==0,"virtual input backend is acquired once and reused")

buttons,keys=fresh()
tick(1); mount(keys[2],nil); keys[1].Visible=false
tick(1.005)
check(#events==2 and not events[2].down,"prompt becoming hidden releases its held key immediately")
tick(1.125)
check(presses()[2].key==Enum.KeyCode.D,"removed prompts do not survive in a stale work queue")
buttons,keys=fresh({"W"})
tick(1); keys[1].Name="S"; tick(1.001)
check(#events==2 and not g.heldKey,"renaming a held prompt releases the old key")
tick(1.125); check(presses()[2].key==Enum.KeyCode.S,"changed prompt names are read before the next press")
buttons,keys=fresh()
tick(1); buttons.Visible=false; tick(1.001); tick(5)
check(#presses()==1 and not g.heldKey,"hidden panel ends input without a delayed extra key")
buttons,keys=fresh()
onCreate=function() keys[1].Name="S" end
tick(1); check(#events==0,"prompt is revalidated after input backend acquisition")
buttons,keys,interface=fresh()
onCreate=function() interface.Name="OldInterface"; makePanel({"D"}) end
tick(1); check(#events==0,"replaced Interface root cannot receive a stale selected key")

buttons,keys=fresh()
physical[Enum.KeyCode.W]=true; tick(1)
check(#events==0 and createCount==0,"a physically held target key is neither overwritten nor released")
physical[Enum.KeyCode.W]=nil; tick(1.06)
check(#presses()==1 and presses()[1].key==Enum.KeyCode.W,"input resumes after the user releases the key")
for _,pause in ipairs({"focus","typing","menu","editing","dead","noCharacter","closed"}) do
 fresh(); tick(1)
 if pause=="focus" then g.focused=false
 elseif pause=="typing" then UIS.textBox={}
 elseif pause=="menu" then guiService.MenuIsOpen=true
 elseif pause=="editing" then g.editing=true
 elseif pause=="dead" then player.Character:FindFirstChildOfClass("Humanoid").Health=0
 elseif pause=="noCharacter" then player.Character=nil
 else session.closed=true end
 tick(1.001); tick(2)
 check(#events==2 and not events[2].down and not g.heldKey,"pause releases the owned key: "..pause)
 check(#presses()==1,"paused state never sends another key: "..pause)
end
fresh(); g.focused=false; tick(1)
check(#events==0 and createCount==0,"unfocused window never acquires input")
g.focused=true; tick(1.1); check(#presses()==1,"returning focus resumes only current prompts")
fresh(); tick(1); g.setEnabled(false); tick(10)
check(#events==2 and not events[2].down and g.status=="Disabled","disabling cancels the current pulse immediately")
fresh(); tick(1); g.reset("Waiting for a living character")
check(not g.heldKey and next(g.seen)==nil and g.container==nil,"respawn reset releases input and drops the previous GUI round")
fresh(); tick(1); session.closed=true; g.stop(); tick(100)
check(#events==2 and not g.heldKey and g.send==nil,"session shutdown releases and discards the input backend")
fresh(); tick(1); failUp=true; session.closed=true; g.stop()
check(g.stopped and #delayed==1 and g.heldKey==Enum.KeyCode.W,"denied shutdown release schedules cleanup after the main tick stops")
before=#attempts; g.stop()
check(#delayed==1 and #attempts==before,"shutdown is idempotent and never adds another cleanup chain")
failUp=false; runDelayed()
check(not g.heldKey and g.send==nil and #presses()==1 and events[#events].down==false,"late key-up succeeds without any post-shutdown key-down")
fresh(); tick(1); failUp=true; session.closed=true; g.stop(); before=#attempts; runDelayed()
check(#attempts==before+5 and #delayed==0 and warnings==1,"permanently rejected shutdown release has exactly five bounded retries")
check(g.send==nil and #presses()==1,"exhausted cleanup releases resources without injecting another press")
fresh(); tick(1); failUp=true; session.closed=true; g.stop(); before=#attempts
session.scope={__ZeroXVNCosmeticHub={grabEscape={heldKey=Enum.KeyCode.W}}}
runDelayed()
check(#attempts==before and g.heldKey==nil and g.send==nil,"old cleanup does not release a key owned by a replacement session")
fresh(); tick(1); failUp=true; session.closed=true; g.stop(); failUp=false
session.scope={__ZeroXVNCosmeticHub={grabEscape={heldKey=Enum.KeyCode.A}}}
runDelayed()
check(not g.heldKey and events[#events].key==Enum.KeyCode.W and not events[#events].down,"replacement session holding another key does not prevent old-key cleanup")

fresh({"J"}); tick(1)
check(g.suppresses(Enum.KeyCode.J,1.01),"simulated hub-hotkey prompt is identified while held")
check(not g.suppresses(Enum.KeyCode.W,1.01),"unrelated physical hotkeys are not suppressed")
tick(1.04)
check(g.suppresses(Enum.KeyCode.J,1.1) and not g.suppresses(Enum.KeyCode.J,1.16),"late delivered synthetic key events have a short bounded suppression window")

fresh(); virtualMode=false; tick(1); tick(1.04)
check(createCount==1 and managerCount==1 and #events==2 and events[1].backend=="manager","permitted legacy backend sends both press and release")
fresh(); virtualMode=false; managerMode=false; tick(1); tick(2)
check(#events==0 and createCount==1 and managerCount==1 and g.inputError~=nil,"unsupported keyboard simulation is reported without repeated probing")
fresh(); failDown=true; tick(1)
check(#presses()==0 and g.inputError~=nil,"a rejected key-down never reports successful automation")
local before=#attempts; tick(2)
check(#attempts==before,"rejected input is not retried automatically every frame")
failDown=false; g.setEnabled(false); g.setEnabled(true); tick(3)
check(#presses()==1 and g.inputError==nil,"explicit toggle allows a corrected backend to retry")
fresh(); tick(1); failUp=true; tick(1.04)
check(g.heldKey==Enum.KeyCode.W and #presses()==1,"failed release retains ownership and blocks the next press")
before=#attempts; tick(1.08)
check(#attempts==before,"failed release retries are throttled")
tick(1.15); check(#attempts==before+1 and #presses()==1,"release retry never adds another key-down")
failUp=false; tick(1.26)
check(events[2].down==false and events[2].key==Enum.KeyCode.W,"pending release completes before resuming")
fresh(); tick(1); failUp=true; g.setEnabled(false); before=#presses(); failUp=false; tick(1.2)
check(not g.heldKey and #presses()==before and g.status=="Disabled","release retry remains active after disabling but cannot press more keys")

fresh(); g.setSpeed(20,1); tick(1); tick(4)
check(#presses()==2 and near(g.nextPress,4.05),"long frame schedules one pulse from now instead of a catch-up burst")
fresh(); tick(1); g.setSpeed(20,1.01)
check(near(g.nextPress,1.05),"faster rate applies relative to the previous press")
tick(1.04); tick(1.05); g.setSpeed(1,1.06)
check(near(g.nextPress,2.05),"slower rate extends the next key deadline")
tick(1.09); tick(2.04); check(#presses()==2,"slowing down cannot leak an old fast deadline")
tick(2.05); check(#presses()==3,"slow rate resumes at its new deadline")
for _,speed in ipairs({1,8,20}) do
 fresh({"W"}); g.setSpeed(speed,1)
 for i=0,300 do tick(1+i/100) end
 local sent=presses()
 check(#sent>=2 and #sent<=3*speed+1,"rate has a strict upper bound at "..speed.." keys/s")
 for i=2,#sent do check(sent[i].time-sent[i-1].time>=1/speed-1e-7,"consecutive pulses respect requested spacing at "..speed.." keys/s") end
end
print("Titan grab escape regression assertions passed:",checked)
'''


UI_CASES = r'''
local function arrange(root,width,factor)
 root.AbsolutePosition=point(20,40); root.AbsoluteSize=point(width*factor,600*factor)
 local function visit(parent)
  for _,child in ipairs(parent.children) do
   if child.Position and child.Size then
    local w=parent.AbsoluteSize.X*child.Size.X.Scale+child.Size.X.Offset*factor
    local h=parent.AbsoluteSize.Y*child.Size.Y.Scale+child.Size.Y.Offset*factor
    local anchor=child.AnchorPoint or point(0,0)
    child.AbsoluteSize=point(w,h)
    child.AbsolutePosition=point(parent.AbsolutePosition.X+parent.AbsoluteSize.X*child.Position.X.Scale+child.Position.X.Offset*factor-w*anchor.X,
     parent.AbsolutePosition.Y+parent.AbsoluteSize.Y*child.Position.Y.Scale+child.Position.Y.Offset*factor-h*anchor.Y)
   end
   visit(child)
  end
 end
 visit(root)
end
local function controls(enabled)
 fresh({"W"},enabled); windowUI.grabControls(); arrange(windowUI.listContent,536,1)
 return g.ui
end
local function pointer(kind,x) return {UserInputType=Enum.UserInputType[kind],Position=point(x,100)} end
local u=controls(false)
check(u.toggle.Text=="Auto Titan Grab Escape: OFF" and u.value.Text=="8 keys/s  |  125 ms","controls display saved state and meaningful speed units")
check(near(u.fill.Size.X.Scale,7/19) and near(u.knob.Position.X.Scale,7/19),"slider fill and thumb correspond to the actual numeric speed")
check(u.status.Text=="Disabled" and u.status.RichText==false,"status uses plain readable feedback")
u.toggle.Activated:Fire()
check(g.options.enabled and u.toggle.Text=="Auto Titan Grab Escape: ON" and uiSaves==1 and lastForce==false,"toggle updates live state and uses existing autosave")
local card=u.card; local beforeCreated=created
tick(1)
check(u.status.Text:find("Pressing W",1,true)~=nil and g.ui.card==card and created==beforeCreated,"runtime status updates the current controls without rebuilding them")
u.card:FindFirstChild("SlowerTitanGrab").Activated:Fire()
check(g.options.speed==7 and uiSaves==2 and u.value.Text:find("7 keys/s",1,true)~=nil,"minus button changes speed, feedback and persistence")
u.card:FindFirstChild("FasterTitanGrab").Activated:Fire()
check(g.options.speed==8 and uiSaves==3,"plus button uses the same bounded speed setting")
g.setSpeed(20); u.card:FindFirstChild("FasterTitanGrab").Activated:Fire(); check(g.options.speed==20,"plus button clamps at the maximum")
g.setSpeed(1); u.card:FindFirstChild("SlowerTitanGrab").Activated:Fire(); check(g.options.speed==1,"minus button clamps at the minimum")
windowUI.grabSliderAt(u.track.AbsolutePosition.X-100); check(g.options.speed==1,"dragging left of the track clamps to one key per second")
windowUI.grabSliderAt(u.track.AbsolutePosition.X+u.track.AbsoluteSize.X+100); check(g.options.speed==20,"dragging right of the track clamps to twenty keys per second")
windowUI.grabSliderAt(u.track.AbsolutePosition.X+u.track.AbsoluteSize.X*.5); check(g.options.speed==11,"slider rounds to whole keys per second")

u=controls(true); tick(1)
local mouse=pointer("MouseButton1",u.track.AbsolutePosition.X)
u.track.InputBegan:Fire(mouse)
check(windowUI.grabDrag and g.editing and not list.ScrollingEnabled and scrollStops==1,"slider captures drag and pauses background scrolling")
check(g.options.speed==1 and not g.heldKey and #events==2,"starting a speed drag releases an active simulated key")
check(uiSaves==0,"slider does not save on every pixel movement")
windowUI.moveGrabSlider(pointer("Touch",u.track.AbsolutePosition.X+u.track.AbsoluteSize.X))
check(g.options.speed==1,"unrelated touch cannot move a mouse drag")
windowUI.moveGrabSlider(pointer("MouseMovement",u.track.AbsolutePosition.X+u.track.AbsoluteSize.X))
check(g.options.speed==20 and uiSaves==0,"mouse movement updates speed in real time without repeated writes")
windowUI.finishGrabSlider(pointer("Touch",0)); check(windowUI.grabDrag~=nil,"unrelated release cannot end the current mouse drag")
windowUI.finishGrabSlider(pointer("MouseButton1",0))
check(not windowUI.grabDrag and not g.editing and list.ScrollingEnabled and uiSaves==1,"mouse release restores scrolling and saves once")
windowUI.finishGrabSlider(nil); check(uiSaves==1,"drag completion is idempotent")

u=controls(false)
local same=pointer("MouseButton1",u.track.AbsolutePosition.X+u.track.AbsoluteSize.X*7/19)
windowUI.beginGrabSlider(same); windowUI.finishGrabSlider(same)
check(g.options.speed==8 and uiSaves==0,"unchanged slider value does not write configuration")
local touch=pointer("Touch",u.track.AbsolutePosition.X)
windowUI.beginGrabSlider(touch)
windowUI.moveGrabSlider(pointer("Touch",u.track.AbsolutePosition.X+u.track.AbsoluteSize.X))
check(g.options.speed==1,"a second touch cannot commandeer the captured finger")
windowUI.finishGrabSlider(pointer("Touch",0)); check(windowUI.grabDrag~=nil,"a second finger release does not stop the captured drag")
touch.Position=point(u.track.AbsolutePosition.X+u.track.AbsoluteSize.X,100)
windowUI.moveGrabSlider(touch); windowUI.finishGrabSlider(touch)
check(g.options.speed==20 and not g.editing and uiSaves==1,"captured touch moves and releases the same slider")
u=controls(false); list.ScrollingEnabled=false
windowUI.beginGrabSlider(pointer("MouseButton1",u.track.AbsolutePosition.X)); windowUI.finishGrabSlider(nil)
check(not list.ScrollingEnabled,"finishing a drag preserves a previously disabled scroller")
u=controls(false)
windowUI.beginGrabSlider(pointer("MouseButton1",u.track.AbsolutePosition.X)); windowUI.drawerOpen=true; windowUI.finishGrabSlider(nil)
check(not list.ScrollingEnabled,"finishing a drag does not override another navigation scroll lock")
u=controls(false); panel.Visible=false
windowUI.beginGrabSlider(pointer("MouseButton1",u.track.AbsolutePosition.X)); check(not windowUI.grabDrag,"hidden hub cannot capture a slider drag")
panel.Visible=true; windowUI.beginGrabSlider(pointer("MouseButton2",u.track.AbsolutePosition.X)); check(not windowUI.grabDrag,"right-click does not start the slider")
windowUI.beginGrabSlider(pointer("MouseButton1",u.track.AbsolutePosition.X)); panel.Visible=false
windowUI.moveGrabSlider(pointer("MouseMovement",u.track.AbsolutePosition.X+10))
check(not windowUI.grabDrag and not g.editing and list.ScrollingEnabled,"hidden hub ends an in-progress drag and releases its scroll lock")
u=controls(false)
windowUI.beginGrabSlider(pointer("MouseButton1",u.track.AbsolutePosition.X)); u.card.Parent=nil
windowUI.moveGrabSlider(pointer("MouseMovement",u.track.AbsolutePosition.X+10))
check(not windowUI.grabDrag and not g.editing,"destroyed controls cannot leave an editing gate stuck on")
check(pcall(g.paint),"late status updates tolerate destroyed controls")
for _,dimensions in ipairs({{536,1},{776,1},{1000,.7}}) do
 u=controls(false); arrange(windowUI.listContent,dimensions[1],dimensions[2])
 local track=u.track
 windowUI.beginGrabSlider(pointer("MouseButton1",track.AbsolutePosition.X+track.AbsoluteSize.X*.5)); windowUI.finishGrabSlider(nil)
 check(g.options.speed==11,"slider position uses physical pixels at width/scale "..dimensions[1].."/"..dimensions[2])
 local slower=u.card:FindFirstChild("SlowerTitanGrab"); local faster=u.card:FindFirstChild("FasterTitanGrab")
 check(slower.AbsolutePosition.X+slower.AbsoluteSize.X<track.AbsolutePosition.X and track.AbsolutePosition.X+track.AbsoluteSize.X<faster.AbsolutePosition.X,"slider and step buttons do not overlap at width "..dimensions[1])
 check(faster.AbsolutePosition.X+faster.AbsoluteSize.X<u.card.AbsolutePosition.X+u.card.AbsoluteSize.X,"right step button remains inside its card")
end
print("Titan grab runtime and slider assertions passed:",checked)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text(encoding="utf-8")
    start = source.index("-- Titan grab escape:")
    end = source.index("-- End titan grab runtime.", start)
    runtime = source[start:end]
    controls = ""
    if "-- Titan grab controls" in source:
        start = source.index("-- Titan grab controls")
        end = source.index("-- End titan grab controls.", start)
        controls = source[start:end]
    path = Path(output_dir) / "test_grab_escape.luau"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(PREAMBLE + "\nlocal function install()\n" + runtime + "\n" + controls + "\nend\n" + CASES + (UI_CASES if controls else ""), encoding="utf-8")
    return path


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    print(generate(args.source, args.output_dir))
