"""Exercise the current grid/card code and thumbnail scheduler with deterministic GUI mocks."""
from pathlib import Path

PREAMBLE = r'''
local now=0
local os={clock=function() return now end}
local function point(x,y) return {X=x,Y=y} end
local Vector2={new=point,zero=point(0,0)}
local UDim2={}
function UDim2.new(xs,xo,ys,yo) return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}} end
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
local Enum={SortOrder={LayoutOrder="LayoutOrder"},FillDirection={Horizontal="Horizontal"},TextXAlignment={Left="Left"},Font={GothamBold="GothamBold"}}
local Color3={fromRGB=function(r,g,b) return {r=r,g=g,b=b} end}
local made=0
local destroyed=0
local function signal() return {Connect=function(self,fn) self.callback=fn end} end
local function object(class,parent)
 made+=1
 local o={ClassName=class,Parent=parent,children={},Activated=signal(),Visible=true,AbsolutePosition=point(0,0),AbsoluteSize=point(0,0),signals={}}
 if parent then table.insert(parent.children,o) end
 function o:GetChildren() return self.children end
 function o:GetPropertyChangedSignal(name) self.signals[name]=self.signals[name] or signal(); return self.signals[name] end
 function o:Destroy() self.Parent=nil; self.destroyed=true; destroyed+=1 end
 return o
end
local Instance={new=object}
local function connect(s,fn) s:Connect(fn) end
local function frame(parent,pos,size,color) local o=object("Frame",parent); o.Position=pos; o.Size=size; return o end
local function text(parent,kind,value,pos,size,color,bg) local o=object(kind,parent); o.Text=value; o.Position=pos; o.Size=size; return o end
local function round() end
local C={bg="bg",panel="panel",tile="tile",accent="accent",edge="edge",text="text",muted="muted",remove="remove",equip="equip",button="button",outline=function() end}
local panel=object("Frame"); panel.Visible=true; panel.Size=UDim2.fromOffset(800,620)
local list=object("ScrollingFrame",panel)
list.AbsoluteSize=point(776,220); list.AbsoluteWindowSize=point(776,220); list.AbsoluteCanvasSize=point(776,1200); list.CanvasPosition=point(0,300)
local scale={Scale=1}
local windowUI={listContent=list,scroll={jump=function(y) list.CanvasPosition=Vector2.new(0,y) end}}
local performance={options={thumbnails=false,lightMenu=false}}
local settingsTab="Settings"; local performanceTab="Performance"; local tab="Accessories"
local settings={showValues=true,previewBeforeEquip=false}
local states={Accessories={message=""},Blades={message=""},Cloaks={message=""}}
local selected={}; local favorites={}; local actions={}; local refreshes=0; local saves=0; local statuses=0
local function sourceFor(cat,name) return name~="Missing" and {object={}} or nil end
local function selectedItem(cat,name) return selected[cat..":"..name]==true end
local function valueLabel(cat,name) return "1,250" end
local function openPreview(cat,name) table.insert(actions,{"preview",cat,name}) end
local function chooseItem(cat,name) table.insert(actions,{"choose",cat,name}) end
local function reset(cat) table.insert(actions,{"reset",cat}) end
local function refresh() refreshes+=1 end
local function saveConfig() saves+=1 end
local function updateStatus() statuses+=1 end
local catalogState={}
function catalogState.favorite(cat,name) return favorites[cat..":"..name]==true end
function catalogState.toggleFavorite(cat,name) favorites[cat..":"..name]=not favorites[cat..":"..name] end
function catalogState.inProgress(cat,name) return cat=="Blades" and name=="Kazeshini" end
local cosmeticFit={supported={Accessories=true,Cloaks=true},expanded={}}
function cosmeticFit.openAccessory(name) table.insert(actions,{"adjust",name}) end
function cosmeticFit.openColorEditor(cat,preview,name) table.insert(actions,{"color",cat,preview,name}) end
local search={Text=""}
local thumbnailQueue={}
local renders={}; local renderNames={}; local warnings=0; local renderDuration=0
local function warn() warnings+=1 end
local function renderThumbnail(item)
 table.insert(renders,item); renderNames[item.name]=(renderNames[item.name] or 0)+1
 item.model=object("Model",item.view); item.camera=object("Camera",item.view); item.view.CurrentCamera=item.camera
 now+=renderDuration
 if item.fail then error("mock thumbnail failed") end
 if item.empty then return false end
 item.placeholder.Visible=false
 return true
end
local count=0
local function check(ok,message) assert(ok,message); count+=1 end
local function near(a,b) return math.abs(a-b)<1e-6 end
local function button(row,label)
 local found=nil
 for _,o in ipairs(row:GetChildren()) do if o.ClassName=="TextButton" and o.Text==label then found=o end end
 return assert(found,"missing button: "..label)
end
local function click(row,label) button(row,label).Activated.callback() end
'''

CASES = r'''
local grid=windowUI.catalogGrid
local columns,width,height=grid.metrics(529,9)
check(columns==2 and near(width,261.5) and height==614,"minimum hub width fits two compact columns")
columns,width,height=grid.metrics(769,9)
check(columns==4 and near(width,187.75) and height==366,"default hub fits four columns")
columns,width,height=grid.metrics(1450,13)
check(columns==6 and near(width,236.6666666667) and height==366,"expanded hub fits six columns")
columns,width,height=grid.metrics(150,1)
check(columns==1 and width==150 and height==118,"narrow fallback never overflows horizontally")
columns,width,height=grid.metrics(769,0)
check(height==0,"empty group has no phantom row")
for _,size in ipairs({150,176,355,356,535,536,717,718,769,1086,1450,3000}) do
 local cols,cell=grid.metrics(size,100)
 check(near(cols*cell+(cols-1)*grid.gap,size),"column widths and gutters exactly fit "..size)
end
local first,last=grid.range(100,100,217,4,20,1,0)
check(first==1 and last==4,"first row range")
first,last=grid.range(100,224,341,4,20,1,0)
check(first==5 and last==8,"second row range")
first,last=grid.range(100,348,465,4,9,1,0)
check(first==9 and last==9,"last partial row clamps to item count")
first,last=grid.range(500,0,100,4,20,1,0)
check(first>last,"group below viewport is skipped")
first,last=grid.range(0,1000,1100,4,20,1,0)
check(first>last,"group above viewport is skipped")
first,last=grid.range(100,224,341,4,20,1,124)
check(first==1 and last==12,"prefetch includes one adjacent row on each side")
first,last=grid.range(100,162,220,4,20,.5,0)
check(first==5 and last==8,"visible range respects UIScale")
-- Compare the interval shortcut with independent rectangle intersection.
for _,factor in ipairs({.5,.75,1}) do
 for scroll=-100,1500,37 do
  local expectedFirst,expectedLast=nil,nil
  for index=1,37 do
   local y=100-scroll+math.floor((index-1)/4)*124*factor
   if y+118*factor>=50 and y<=360 then expectedFirst=expectedFirst or index; expectedLast=index end
  end
  first,last=grid.range(100-scroll,50,360,4,37,factor,0)
  check((not expectedFirst and first>last) or (first==expectedFirst and last==expectedLast),"indexed range agrees with card intersection")
 end
end

local group=grid.create("Accessories")
for index=1,10 do group.items[index]={} end
local beforeMade=made; local beforeRefresh=refreshes
grid.reflow()
check(group.columns==4 and group.layout.CellSize.Y.Offset==118 and group.frame.Size.Y.Offset==366,"reflow sets cell geometry and group height")
check(made==beforeMade and refreshes==beforeRefresh,"reflow neither rebuilds cards nor refreshes catalog")
check(list.CanvasPosition.Y==300,"reflow preserves current scroll offset")
scale.Scale=.5; list.AbsoluteSize=point(388,110); grid.reflow()
check(group.columns==4 and near(group.layout.CellSize.X.Offset,187.75),"scaled width uses logical GUI units")
scale.Scale=1; list.AbsoluteSize=point(536,220); grid.reflow()
check(group.columns==2 and group.frame.Size.Y.Offset==614,"resizing changes only columns and height")
list.AbsoluteCanvasSize=point(536,400); grid.clampScroll()
check(list.CanvasPosition.Y==180,"shrinking canvas clamps scroll to last usable offset")
list.AbsoluteCanvasSize=point(536,900); grid.clampScroll()
check(list.CanvasPosition.Y==180,"growing canvas leaves scroll untouched")

-- Use the production card builder and fire its actual callbacks.
table.clear(grid.groups); table.clear(thumbnailQueue)
group=grid.create("Accessories")
local longName="Original Long Cosmetic Name With Multiple Words"
catalogRow("Accessories",longName,group)
local item=group.items[1]; local row=item.row
check(row.Parent==group.frame and row.Size.Y.Offset==118 and row.LayoutOrder==1,"cards live inside the category grid")
check(item==thumbnailQueue[1],"card identity is shared with thumbnail index")
check(button(row,longName).TextWrapped and button(row,longName).TextScaled,"long card names retain wrapping and bounded sizing")
check(button(row,longName).children[1].MinTextSize==11 and button(row,longName).children[1].MaxTextSize==13,"name size remains readable within card bounds")
click(row,longName); click(row,"")
check(actions[#actions][1]=="preview" and actions[#actions][3]==longName,"name and thumbnail open the full preview")
click(row,"☆")
check(catalogState.favorite("Accessories",longName) and saves==1 and refreshes==beforeRefresh+1,"favorite action still persists and refreshes")
click(row,"Equip")
check(actions[#actions][1]=="choose" and actions[#actions][3]==longName,"equip action preserved")
settings.previewBeforeEquip=true; click(row,"Equip")
check(actions[#actions][1]=="preview","preview-before-equip preference preserved")
settings.previewBeforeEquip=false
selected["Accessories:Selected"]=true; catalogRow("Accessories","Selected",group)
row=group.items[2].row
check(row.Size.Y.Offset==118,"equipped card remains the same compact height")
click(row,"Edit"); check(actions[#actions][1]=="adjust" and actions[#actions][2]=="Selected","accessory adjustment action preserved")
click(row,"Color"); check(actions[#actions][1]=="color" and actions[#actions][2]=="Accessories" and actions[#actions][4]=="Selected","generic Color action targets the selected item")
click(row,"Remove"); check(actions[#actions][1]=="choose" and actions[#actions][3]=="Selected","multi-accessory removal preserves toggle behavior")
selected["Cloaks:Cape"]=true; catalogRow("Cloaks","Cape",group)
row=group.items[3].row; click(row,"Edit")
check(tab=="Cloaks" and cosmeticFit.expanded.Cloaks and search.Text=="" and list.CanvasPosition.Y==0,"non-accessory edit opens full-width category controls")
click(row,"Remove"); check(actions[#actions][1]=="reset" and actions[#actions][2]=="Cloaks","single-selection remove resets its category")
catalogRow("Blades","Kazeshini",group)
local warned=false
for _,o in ipairs(group.items[4].row.children) do if o.Text and string.find(o.Text,"In progress",1,true) then warned=true end end
check(warned,"Kazeshini card displays the in-progress warning")
catalogRow("Accessories","Missing",group)
local actionCount=#actions; click(group.items[5].row,"Missing")
check(#actions==actionCount and statuses==1 and states.Accessories.message=="Model unavailable in this place","unavailable card cannot equip a missing model")
check(group.items[5].unrenderable,"known missing assets never spend thumbnail budget")

local rowReads=0
local function setup(size,viewportHeight)
 now=0; renderDuration=0; table.clear(renders); table.clear(renderNames); warnings=0
 grid.groups={}; grid.resident={}; grid.wanted={}; grid.byCategory={Accessories={}}; grid.nextTick=0; grid.stamp=0
 tab="Accessories"; panel.Visible=true; performance.options.thumbnails=false; performance.options.lightMenu=false
 scale.Scale=1; list.AbsolutePosition=point(0,0); list.AbsoluteSize=point(776,viewportHeight or 220)
 local g={frame={Parent=true,AbsolutePosition=point(0,0)},columns=4,items={}}
 for index=1,size do
  local view=object("ViewportFrame",panel); local placeholder=object("TextLabel",view)
  local r=setmetatable({}, {__index=function(_,key) if key=="Parent" then rowReads+=1; return true end end})
  g.items[index]={cat="Accessories",name=tostring(index),row=r,view=view,placeholder=placeholder}
  grid.byCategory.Accessories[tostring(index)]=g.items[index]
 end
 grid.groups={g}; rowReads=0
 return g
end
local g=setup(2000)
updateThumbnails()
check(#renders==2 and #grid.resident==2,"normal tick renders at most two thumbnails")
check(tonumber(renders[1].name)<=8 and tonumber(renders[2].name)<=8,"visible cards are rendered before prefetch")
check(rowReads<40,"large catalog only visits visible and adjacent rows")
local reads=rowReads; local stamp=grid.stamp
for _=1,30 do updateThumbnails() end
check(#renders==2 and rowReads==reads and grid.stamp==stamp,"calls within throttle interval perform no catalog work")
now=.11; updateThumbnails()
check(#renders==4,"normal scheduler resumes after 100 ms")
for _=1,4 do now+=.11; updateThumbnails() end
check(#grid.resident==12,"initial viewport and one-row prefetch become resident gradually")
g.frame.AbsolutePosition=point(0,-124); now+=.11; updateThumbnails()
check(g.items[1].loaded and g.items[4].loaded,"nearby offscreen thumbnails remain cached")
g.frame.AbsolutePosition=point(0,0); now+=.11; updateThumbnails()
check(renderNames["1"]==1 and renderNames["4"]==1,"small back-and-forth scrolling reuses cached models")
for page=1,20 do
 g.frame.AbsolutePosition=point(0,-page*1240)
 for _=1,8 do now+=.11; updateThumbnails() end
 check(#grid.resident<=20 and #grid.resident<=grid.maxResident,"resident cache stays bounded during long scrolling")
end
check(not g.items[1].loaded and g.items[1].view.CurrentCamera==nil,"old cache eviction releases models and cameras")

g=setup(2000,10000)
for _=1,40 do now+=.11; updateThumbnails() end
check(#grid.wanted==64 and #grid.resident==64,"very large viewport respects hard 64-model limit")
local renderCount=#renders
for _=1,10 do now+=.11; updateThumbnails() end
check(#renders==renderCount,"capped viewport does not churn resident models")

g=setup(2000,10000); performance.options.lightMenu=true
updateThumbnails(); check(#renders==1,"light menu renders only one thumbnail per tick")
now=.10; updateThumbnails(); check(#renders==1,"light menu interval exceeds 100 ms")
now=.181; updateThumbnails(); check(#renders==2,"light menu resumes after 180 ms")
for _=1,40 do now+=.19; updateThumbnails() end
check(#grid.resident==32 and #grid.wanted==32,"light menu halves the hard cache limit")

g=setup(2000); renderDuration=.005
updateThumbnails(); check(#renders==1,"a costly first thumbnail stops the 4 ms work slice")

g=setup(30); g.items[1].fail=true
updateThumbnails()
check(g.items[1].retryAt==2 and not g.items[1].loaded and g.items[1].model==nil and g.items[1].camera==nil,"failed partial thumbnail is fully released and deferred")
check(g.items[1].placeholder.Visible and g.items[1].view.CurrentCamera==nil and warnings==1,"failed thumbnail restores placeholder and warns once")
now=.11; updateThumbnails()
check(renderNames["1"]==1,"failed thumbnail is not retried every frame")
now=2.01; updateThumbnails()
check(renderNames["1"]==2 and warnings==1,"persistent failure retries only after cooldown and warns once")
g.items[1].fail=false; now=4.02; updateThumbnails()
check(g.items[1].loaded and g.items[1].retryAt==nil,"transient failure recovers without rebuilding the catalog")
g=setup(30); g.items[1].empty=true
updateThumbnails(); now=.11; updateThumbnails()
check(g.items[1].retryAt==2 and renderNames["1"]==1 and g.items[1].model==nil,"empty thumbnail is cleaned and cooled down")
g.items[1].empty=false; now=2.01; updateThumbnails()
check(g.items[1].loaded and renderNames["1"]==2,"late-arriving model parts become visible after retry")

g=setup(30); updateThumbnails()
local unaffected=g.items[2].model; local beforeColorRefresh=refreshes
cosmeticFit.colorChanged("Accessories","1")
check(not g.items[1].loaded and g.items[1].model==nil and #grid.resident==1,"color or texture-mode changes invalidate the matching cached thumbnail")
check(g.items[2].model==unaffected and g.items[2].loaded,"color invalidation preserves other resident thumbnails")
check(refreshes==beforeColorRefresh and grid.nextTick==0,"color invalidation schedules repaint without rebuilding catalog")
updateThumbnails()
check(g.items[1].loaded and renderNames["1"]==2 and renderNames["2"]==1,"next tick repaints only the changed resident color")
g.items[20].retryAt=100; cosmeticFit.colorChanged("Accessories","20")
check(g.items[20].retryAt==nil,"color change clears a stale failed-preview cooldown")
cosmeticFit.colorChanged("Unknown","1")
check(g.items[2].model==unaffected,"unknown categories leave the cache untouched")
cosmeticFit.colorChanged("Accessories",nil)
check(#grid.resident==0 and not g.items[1].loaded and not g.items[2].loaded,"category-wide color reset clears only that category")

g=setup(30)
panel.Visible=false; updateThumbnails()
panel.Visible=true; tab=settingsTab; updateThumbnails()
tab=performanceTab; updateThumbnails()
tab="Accessories"; performance.options.thumbnails=true; updateThumbnails()
check(#renders==0 and grid.stamp==0 and rowReads==0,"hidden, settings, performance and disabled modes do no thumbnail work")
print("Grid and thumbnail regression assertions passed:",count)
'''


def generate(source_path, output_dir):
    source = Path(source_path).read_text()
    start = source.index('windowUI.catalogGrid={groups=')
    helpers_end = source.index('local function renderThumbnail(item)', start)
    cards_start = source.index('local function catalogRow(cat,name,group)', helpers_end)
    scheduler_start = source.index('local function updateThumbnails()', cards_start)
    scheduler_end = source.index('\nrefresh=function()', scheduler_start)
    path = Path(output_dir) / 'test_grid.luau'
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(PREAMBLE + source[start:helpers_end] + source[cards_start:scheduler_start]
                    + source[scheduler_start:scheduler_end] + CASES)
    return path


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    print(generate(args.source, args.output))
