"""Exercise actual hub navigation and responsive layout with deterministic UI mocks.

The checks verify routing, bounds, drawer input ownership and container reuse.
They do not render Roblox or claim visual validation of text/font metrics.
"""
from pathlib import Path


PREAMBLE = r'''
local checked=0
local function expect(value,message)
 checked+=1
 assert(value,message)
end
local function signal()
 local handlers={}
 return {Connect=function(_,callback) table.insert(handlers,callback); return {Disconnect=function() end} end,
  Fire=function(_,...) for _,callback in ipairs(handlers) do callback(...) end end}
end
local UDim={new=function(scale,offset) return {Scale=scale,Offset=offset} end}
local UDim2={}
function UDim2.new(xs,xo,ys,yo) return {X={Scale=xs or 0,Offset=xo or 0},Y={Scale=ys or 0,Offset=yo or 0}} end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
local Vector2={new=function(x,y) return {X=x,Y=y} end}
local Enum={TextXAlignment={Left="Left"},TextYAlignment={Top="Top"},Font={GothamBold="Bold"},
 UserInputType={MouseButton1="MouseButton1",MouseButton2="MouseButton2",MouseWheel="MouseWheel",Touch="Touch"}}
local created=0
local function object(kind,parent)
 created+=1
 local item={ClassName=kind,Parent=parent,Position=UDim2.new(),Size=UDim2.new(),Visible=true,
  AbsolutePosition=Vector2.new(0,0),AbsoluteSize=Vector2.new(0,0),Activated=signal(),children={}}
 function item:GetChildren() return self.children end
 function item:IsA(class) return class=="GuiObject" and self.ClassName~="UIPadding" or class==self.ClassName end
 if parent then table.insert(parent.children,item) end
 return item
end
local Instance={new=object}
local function frame(parent,position,size,color)
 local item=object("Frame",parent); item.Position=position; item.Size=size; item.BackgroundColor3=color; return item
end
local function text(parent,kind,value,position,size,color,background)
 local item=object(kind,parent); item.Position=position; item.Size=size; item.Text=value; item.TextColor3=color; item.BackgroundColor3=background; return item
end
local C={bg="Black",panel="Panel",tile="Tile",text="White",muted="Muted",accent="White"}
function C.surface(item,background) item.BackgroundColor3=background end
local function connect(event,callback) return event:Connect(callback) end
local UIS={InputBegan=signal()}
local panel=object("Frame"); panel.Size=UDim2.fromOffset(800,620); panel.Visible=true
local windowUI={mainButtons={},lastCategory="Accessories",filter="All",filterButtons={},previewOpen=false}
windowUI.mainBar=object("Frame",panel)
windowUI.categoryBar=object("ScrollingFrame",panel)
windowUI.categoryToggle=object("TextButton",panel); windowUI.categoryToggle.Position=UDim2.fromOffset(12,100); windowUI.categoryToggle.Size=UDim2.fromOffset(144,32)
windowUI.searchScope=object("TextButton",panel); windowUI.searchScope.Size=UDim2.fromOffset(106,32)
windowUI.filterBar=object("Frame",panel)
local search=object("TextBox",panel); search.Text=""
local info=object("TextLabel",panel)
local anchorButton=object("TextButton",panel); anchorButton.Visible=true
local list=object("ScrollingFrame",panel); list.CanvasPosition=Vector2.new(0,321); list.ScrollingEnabled=true
windowUI.listContent=object("Frame",list)
local resetTab=object("TextButton",panel)
local resetAll=object("TextButton",panel)
local scrollStops,scrollJumps,lastPreserve=0,0,nil
windowUI.scroll={stop=function(preserve) scrollStops+=1; lastPreserve=preserve end,
 jump=function(y) scrollJumps+=1; list.CanvasPosition=Vector2.new(0,y) end}
local categories={"Blades","Auras","Outfits","Shirts","Pants","Accessories","ODM","Canisters","Cloaks"}
local tab="Accessories"
local settingsTab="Settings & Misc"
local performanceTab="FPS & Weather"
local settingsPage="Home"
local states,catalog,buttons={},{},{}
for _,cat in ipairs(categories) do states[cat]={records={}}; catalog[cat]={cat.." model"} end
local function names(cat) return catalog[cat] or {} end
local performance={menuDue=function() end}
local catalogSignature=""
local function signature() return "" end
local function updateStatus() end
local refreshCount=0
local function refresh()
 refreshCount+=1
 anchorButton.Visible=tab=="Accessories" and search.Text=="" and windowUI.filter=="All"
 windowUI.layout()
end
local function syncGeometry(factor)
 panel.AbsolutePosition=Vector2.new(24,28)
 panel.AbsoluteSize=Vector2.new(panel.Size.X.Offset*factor,panel.Size.Y.Offset*factor)
 local function visit(parent)
  for _,child in ipairs(parent.children) do
   child.AbsolutePosition=Vector2.new(parent.AbsolutePosition.X+parent.AbsoluteSize.X*child.Position.X.Scale+child.Position.X.Offset*factor,
    parent.AbsolutePosition.Y+parent.AbsoluteSize.Y*child.Position.Y.Scale+child.Position.Y.Offset*factor)
   child.AbsoluteSize=Vector2.new(parent.AbsoluteSize.X*child.Size.X.Scale+child.Size.X.Offset*factor,
    parent.AbsoluteSize.Y*child.Size.Y.Scale+child.Size.Y.Offset*factor)
   visit(child)
  end
 end
 visit(panel)
end
'''


CASES = r'''
-- Geometry is checked through the actual placed GUI containers, including
-- logical widths that straddle the sidebar breakpoint and reduced UIScale.
local wrapper=windowUI.listContent
local contentToken=object("Frame",wrapper)
for _,case in ipairs({{560,460,.6},{560,460,1},{800,620,1},{800,460,1},{959,620,1},{960,620,1},{960,460,.75},{1280,720,1},{1904,1000,1}}) do
 local width,height,factor=table.unpack(case)
 panel.Size=UDim2.fromOffset(width,height); tab="Accessories"; anchorButton.Visible=true
 list.CanvasPosition=Vector2.new(0,321)
 local beforeCreated,beforeRefresh,beforeJumps=created,refreshCount,scrollJumps
 windowUI.layout(); syncGeometry(factor)
 expect(search.Size.X.Offset>=274,"search remains usable at supported window widths")
 expect(search.Position.X.Offset+search.Size.X.Offset+6<=windowUI.searchScope.Position.X.Offset,"search and scope do not overlap")
 expect(windowUI.filterBar.Position.X.Offset==list.Position.X.Offset,"filters align with catalog")
 expect(list.Position.Y.Offset>=anchorButton.Position.Y.Offset+anchorButton.Size.Y.Offset+5,"anchor remains above cards")
 expect(list.Position.X.Offset>=12 and list.Position.X.Offset+list.Size.X.Offset<=width-12,"list horizontal bounds")
 expect(list.Size.Y.Offset>0 and list.Position.Y.Offset+list.Size.Y.Offset<=height-88,"list leaves footer usable")
 expect(list.AbsolutePosition.X+list.AbsoluteSize.X<=panel.AbsolutePosition.X+panel.AbsoluteSize.X-12*factor+.001,"scaled list stays inside panel")
 expect(windowUI.categoryBar.Visible==(width>=960),"wide sidebar visibility follows logical width")
 expect(windowUI.categoryToggle.Visible==(width<960),"compact category toggle follows logical width")
 if width>=960 then
  expect(windowUI.categoryBar.Position.X.Offset+windowUI.categoryBar.Size.X.Offset+12<=list.Position.X.Offset,"sidebar never overlaps catalog")
  expect(windowUI.categoryBar.Position.Y.Offset+windowUI.categoryBar.Size.Y.Offset<=height-88,"sidebar stays above footer")
 else
  expect(list.Size.X.Offset==width-24,"compact layout preserves full catalog width")
  expect(windowUI.categoryToggle.Position.X.Offset+windowUI.categoryToggle.Size.X.Offset+6<=search.Position.X.Offset,"compact trigger does not overlap search")
 end
 expect(windowUI.listContent==wrapper and contentToken.Parent==wrapper,"resize retains permanent content and cards")
 expect(created==beforeCreated and refreshCount==beforeRefresh,"resize does not rebuild controls")
 expect(scrollJumps==beforeJumps and list.CanvasPosition.Y==321,"resize does not reset native scroll")
end
panel.Size=UDim2.fromOffset(800,620); tab="Blades"; anchorButton.Visible=false; windowUI.layout()
expect(list.Size.X.Offset==776,"default catalog retains room for four existing compact columns")
expect(list.Position.Y.Offset==195,"ordinary catalog has compact toolbar")
tab="Accessories"; anchorButton.Visible=true; windowUI.layout()
expect(list.Position.Y.Offset==226,"accessory anchor adds one compact row")

-- The drawer receives input only when visible; closing restores the same native list.
list.CanvasPosition=Vector2.new(0,287)
local beforeRefresh,beforeCreated,beforeStops=refreshCount,created,scrollStops
windowUI.categoryToggle.Activated:Fire(); syncGeometry(.7)
expect(windowUI.drawerOpen and windowUI.categoryBar.Visible,"compact trigger opens category drawer")
expect(not list.ScrollingEnabled,"background native wheel is disabled under drawer")
expect(scrollStops==beforeStops+1 and lastPreserve==true,"opening stops interpolation at displayed position")
expect(list.CanvasPosition.Y==287 and refreshCount==beforeRefresh and created==beforeCreated,"opening drawer keeps cards and scroll")
local origin=windowUI.categoryBar.AbsolutePosition
UIS.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(origin.X+10,origin.Y+10)})
expect(windowUI.drawerOpen,"clicking inside category drawer keeps it open")
UIS.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseWheel,Position=Vector2.new(9999,9999)})
expect(windowUI.drawerOpen,"native wheel does not dismiss drawer")
UIS.InputBegan:Fire({UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(9999,9999)})
expect(not windowUI.drawerOpen and not windowUI.categoryBar.Visible and list.ScrollingEnabled,"outside touch closes and restores catalog input")
expect(list.CanvasPosition.Y==287,"outside dismissal preserves scroll")
windowUI.setCategoryDrawer(true); windowUI.layout()
expect(windowUI.drawerOpen,"periodic same-size layout does not close drawer")
panel.Size=UDim2.fromOffset(801,620); windowUI.layout()
expect(not windowUI.drawerOpen and list.ScrollingEnabled,"resizing closes drawer without disabled-input leak")
windowUI.setCategoryDrawer(true); panel.Size=UDim2.fromOffset(960,620); windowUI.layout()
expect(not windowUI.drawerOpen and windowUI.categoryBar.Visible and list.ScrollingEnabled,"wide breakpoint converts drawer to sidebar")
windowUI.setCategoryDrawer(true)
expect(not windowUI.drawerOpen,"wide sidebar cannot become an overlay")
panel.Size=UDim2.fromOffset(800,620); windowUI.layout(); windowUI.previewOpen=true; windowUI.setCategoryDrawer(true)
expect(not windowUI.drawerOpen and list.ScrollingEnabled,"preview modal forbids category drawer")
windowUI.previewOpen=false; panel.Visible=false; windowUI.setCategoryDrawer(true)
expect(not windowUI.drawerOpen,"hidden hub cannot open drawer")
panel.Visible=true

-- Exercise actual primary/category Activated callbacks, not reimplemented routing.
local count=0; for _ in pairs(windowUI.mainButtons) do count+=1 end
expect(count==4,"four primary destinations are present")
expect(windowUI.mainButtons.Cosmetics.Text=="Cosmetics","catalog navigation is in English")
expect(windowUI.mainButtons.Loadouts.Text=="Loadouts","saved looks have direct primary navigation")
expect(windowUI.mainButtons[performanceTab].Text=="Performance","performance has clear primary label")
expect(windowUI.mainButtons[settingsTab].Text=="Misc","settings have clear primary label")
windowUI.lastCategory="Shirts"; windowUI.filter="Favorites"; search.Text="old search"
windowUI.setCategoryDrawer(true)
windowUI.mainButtons.Loadouts.Activated:Fire()
expect(tab==settingsTab and settingsPage=="Loadouts" and windowUI.activeSection()=="Loadouts","Loadouts routes to existing saved-look page")
expect(not windowUI.drawerOpen and not windowUI.categoryBar.Visible and not windowUI.categoryToggle.Visible,"drawer/category controls are hidden on Loadouts")
expect(not search.Visible and not windowUI.searchScope.Visible and not windowUI.filterBar.Visible and not resetTab.Visible,"catalog-only controls do not leak into Loadouts")
expect(list.ScrollingEnabled and list.Size.X.Offset==776 and list.Position.Y.Offset==128,"saved looks keep full-width native scrolling")
expect(search.Text=="" and list.CanvasPosition.Y==0,"explicit navigation clears query and starts at top")
expect(windowUI.filter=="Favorites","existing filter key survives primary navigation")
windowUI.mainButtons[settingsTab].Activated:Fire()
expect(tab==settingsTab and settingsPage=="Home" and windowUI.activeSection()==settingsTab,"Misc always starts at Home, not prior Loadouts")
windowUI.mainButtons[performanceTab].Activated:Fire()
expect(tab==performanceTab and windowUI.activeSection()==performanceTab,"Performance routes to existing performance controls")
expect(not windowUI.categoryBar.Visible and not search.Visible,"performance hides cosmetic chrome")
windowUI.mainButtons.Cosmetics.Activated:Fire()
expect(tab=="Shirts" and windowUI.activeSection()=="Cosmetics","Cosmetics restores last category")
expect(search.Visible and windowUI.categoryToggle.Visible and resetTab.Visible,"returning to cosmetics restores controls")
windowUI.setCategoryDrawer(true); search.Text="query"; buttons.Blades.Activated:Fire()
expect(tab=="Blades" and windowUI.lastCategory=="Blades" and search.Text=="","category callback keeps underlying keys and clears query")
expect(not windowUI.drawerOpen and list.ScrollingEnabled and list.CanvasPosition.Y==0,"category selection closes drawer before scrolling")

-- Unavailable categories disappear with their headings, while selected items
-- and the always-available accessories category keep useful navigation paths.
for _,cat in ipairs(categories) do catalog[cat]={}; states[cat].selected=nil end
tab="Blades"; updateTabs()
expect(tab=="Accessories" and windowUI.lastCategory=="Accessories","missing active category falls back safely")
expect(buttons.Accessories.Visible and not buttons.Blades.Visible,"empty category visibility is consistent")
expect(not windowUI.categoryGroups[1].heading.Visible and not windowUI.categoryGroups[2].heading.Visible and windowUI.categoryGroups[3].heading.Visible,"empty groups have no orphan headings")
states.Blades.selected="Saved blade"; updateTabs()
expect(buttons.Blades.Visible and windowUI.categoryGroups[1].heading.Visible,"selected unavailable category remains reachable")
tab=settingsTab; settingsPage="Loadouts"; updateTabs()
expect(tab==settingsTab and settingsPage=="Loadouts","catalog availability never displaces saved-look page")

-- Settings cards wrap without rebuilding their callbacks or instances.
tab=settingsTab; settingsPage="Home"; panel.Size=UDim2.fromOffset(800,620)
windowUI.settingsHome()
expect(#windowUI.settingsGroups==3,"settings organize ordinary, visual and advanced groups")
local cards=0; for _,group in ipairs(windowUI.settingsGroups) do cards+=#group.cards end
expect(cards==8,"all original settings sections plus titan escape remain accessible")
local first=windowUI.settingsGroups[1].cards[1]
local second=windowUI.settingsGroups[1].cards[2]
expect(first.Position.Y.Offset==second.Position.Y.Offset and first.Position.X.Offset<second.Position.X.Offset,"default settings use a compact two-column layout")
beforeCreated=created; beforeRefresh=refreshCount; beforeJumps=scrollJumps
list.CanvasPosition=Vector2.new(0,120)
panel.Size=UDim2.fromOffset(560,460); windowUI.layout()
expect(first.Position.X.Offset==second.Position.X.Offset and first.Position.Y.Offset<second.Position.Y.Offset,"narrow settings wrap into readable single-column cards")
expect(first.Size.X.Offset==529,"narrow card consumes available list width")
expect(created==beforeCreated and refreshCount==beforeRefresh and scrollJumps==beforeJumps and list.CanvasPosition.Y==120,"settings resize retains instances, callbacks and scroll")
for _,group in ipairs(windowUI.settingsGroups) do
 for _,card in ipairs(group.cards) do
  expect(card.Position.X.Offset>=0 and card.Position.X.Offset+card.Size.X.Offset<=529,"wrapped settings card remains within width")
  expect(card.Position.Y.Offset>=22 and card.Position.Y.Offset+card.Size.Y.Offset<=group.frame.Size.Y.Offset,"settings group contains each card")
 end
end
windowUI.settingsGroups[2].cards[3].Activated:Fire()
expect(settingsPage=="Blade Auras" and tab==settingsTab,"settings card callback keeps original internal route")
expect(windowUI.activeSection()==settingsTab and list.CanvasPosition.Y==0,"nested settings retain primary selection and navigate from top")
windowUI.grabDrag={}; windowUI.layout()
expect(not list.ScrollingEnabled,"periodic layout cannot restart scrolling during a speed-slider drag")
windowUI.grabDrag=nil; windowUI.layout()
expect(list.ScrollingEnabled,"scroll is restored after the speed-slider drag ends")
print("Interface navigation and layout regression assertions passed:",checked)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text(encoding="utf-8")
    start = source.index("windowUI.categoryLabels=")
    metadata = source[start:source.index("function windowUI.viewport()", start)]
    start = source.index("function windowUI.activeSection()")
    active = source[start:source.index("local function updateStatus()", start)]
    start = source.index("function windowUI.layoutMetrics(")
    layout = source[start:source.index("-- Companion editor owns", start)]
    start = source.index("local tabs=table.clone(categories)")
    navigation = source[start:source.index('connect(search:GetPropertyChangedSignal("Text")', start)]
    path = Path(output_dir) / "test_interface.luau"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join((PREAMBLE, metadata, active, layout, navigation, CASES)), encoding="utf-8")
    return path


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    print(generate(args.source, args.output_dir))
