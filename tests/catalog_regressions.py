"""Generate catalog refresh, matching and favorite-isolation regressions."""
from pathlib import Path

PREAMBLE = r'''
local now=0
local os={clock=function() return now end}
local mt={}; mt.__index=mt
function mt:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name then return child end end end
function mt:GetChildren() return self.children end
function mt:IsA(class) return self.ClassName==class end
function mt:IsDescendantOf(parent) local node=self.Parent while node do if node==parent then return true end node=node.Parent end return false end
local function object(name,class) return setmetatable({Name=name,ClassName=class or "Folder",children={}},mt) end
local function add(parent,child) child.Parent=parent; table.insert(parent.children,child); return child end
local RS=object("ReplicatedStorage")
'''

CASES = r'''
local count=0
local function check(ok,message) assert(ok,message); count+=1 end
check(next((catalog("Accessories")))==nil,"no Assets returns an empty catalog")
local assets=add(RS,object("Assets"))
local british=add(assets,object("Customisation"))
local american=add(assets,object("Customization"))
local first=add(british,object("Accessory")); local second=add(american,object("Accessory"))
local cape=add(first,object("Cape","Model")); local wings=add(second,object("Wings","Model"))
local entries=catalog("Accessories")
check(entries.Cape and entries.Wings,"both customization spellings contribute models")
check(catalog("Accessories")==entries,"lookup reuses its short-lived catalog snapshot")
local hat=add(second,object("Hat","Model"))
check(catalog("Accessories").Hat==nil,"cache avoids rescanning every lookup")
now=3
check(catalog("Accessories").Hat~=nil,"late assets appear after cache expiration")
hat.Parent=nil
check(sourceFor("Accessories","Hat")==nil,"removed objects cannot be used from cached entries")
local later=add(second,object("Later","Model")); catalogState.invalidate()
check(catalog("Accessories").Later~=nil,"manual refresh immediately invalidates snapshots")
local replacement=object("Assets"); replacement.Parent=RS; RS.children={replacement}
check(next((catalog("Accessories")))==nil,"root replacement invalidates cache before expiry")
catalogState.toggleFavorite("Accessories","Cape")
check(catalogState.favorite("Accessories","Cape"),"favorite added")
check(not catalogState.favorite("Cloaks","Cape"),"same name in another category stays independent")
catalogState.toggleFavorite("Accessories","Cape")
check(not catalogState.favorite("Accessories","Cape") and catalogState.favorites.Accessories==nil,"favorite removed cleanly")
check(catalogState.matches("Blades","Kazeshini","kazenishi"),"common blade spelling finds canonical name")
check(catalogState.matches("Blades","Kazeshini","kazanishi"),"alternate user spelling finds canonical name")
check(catalogState.inProgress("Blades","Kazeshini"),"canonical blade shows the in-progress warning")
check(catalogState.inProgress("Blades","KAZENISHI") and catalogState.inProgress("Blades","Kazanishi"),"warning accepts user spellings and case")
check(catalogState.inProgress("Blades","Kazeshini Gold"),"warning also covers named blade variants")
check(not catalogState.inProgress("Accessories","Kazeshini") and not catalogState.inProgress("Blades","Other sword"),"warning only marks the affected blade")
check(not catalogState.inProgress("Blades",nil),"an empty selection is not marked in progress")
check(catalogState.matches("Accessories","Angel's Wings","  wings ANGEL  "),"multiword search ignores order and case")
check(catalogState.matches("Accessories","Angel's Wings","angels"),"apostrophe optional")
check(not catalogState.matches("Accessories","Angel's Wings","wings devil"),"every search word must match")
check(catalogState.matches("Blades","Kazeshini","blades kaze"),"category participates in search")
check(catalogState.matches("Accessories","Wings","   "),"whitespace query matches all")
print("Catalog regression assertions passed:",count)
'''


def generate(source_path, output_dir):
    source=Path(source_path).read_text()
    start=source.index('local folders =')
    end=source.index('end local overlay =',start)+3
    path=Path(output_dir)/'test_catalog.luau'
    path.write_text(PREAMBLE+source[start:end]+CASES)
    return path
