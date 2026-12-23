local c1=object("MeshPart",{Color=Color3.new(1,1,1),Transparency=0,TextureID="first"})
local c2=object("MeshPart",{Color=Color3.new(.7,.8,.9),Transparency=0,TextureID="second"})
states.Accessories.selected={"One","Two"}
states.Accessories.records={{visual=c1,fitName="One"},{visual=c2,fitName="Two"}}
check(cosmeticFit.setColor("Accessories","One","#FF0000"),"First accessory accepted independently")
check(colorIs(c1.Color,1,0,0) and colorIs(c2.Color,.7,.8,.9),"Only selected accessory records are recolored")
check(cosmeticFit.setColor("Accessories","Two","#0000FF"),"Second accessory has its own tint")
check(colorIs(c1.Color,1,0,0) and colorIs(c2.Color,0,0,.9),"Both equipped accessories keep separate tints")
check(cosmeticFit.setColor("Accessories","One",nil),"Original reset accepted")
check(colorIs(c1.Color,1,1,1) and colorIs(c2.Color,0,0,.9),"Reset affects only focused accessory")
check(not cosmeticFit.setColor("Accessories","Missing","#FF0000") and not cosmeticFit.setColor("Accessories","Two","banana"),"Invalid/missing targets rejected")
check(not cosmeticFit.colorSelected("Accessories",states.Accessories.selected),"Selection array cannot be mistaken for item name")
states.Cloaks.selected="Cape"
states.Cloaks.records={{visual=legacy,fitName="Cape"}}
local items=cosmeticFit.currentColors()
check(#items==3 and items[1].name=="One" and items[2].name=="Two" and items[3].cat=="Cloaks","All accessory choices exposed individually with other categories")
check(saved==3,"Only successful color commits trigger save")
print("PASS: "..checks.." texture-tint and accessory-isolation checks")
