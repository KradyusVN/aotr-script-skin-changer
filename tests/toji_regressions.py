"""Exercise the current Toji skin binding, tint protection and clothing builder."""
from pathlib import Path


EXTRA_PREAMBLE = r'''
local player={Character=nil}
local vectorMt={}
function vectorMt.__mul(a,b)
 if type(a)=="number" then return Vector3.new(a*b.X,a*b.Y,a*b.Z) end
 if type(b)=="number" then return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
 return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
function vectorMt.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function vectorMt.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function Vector3.new(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,__kind="Vector3"},vectorMt) end
local CFrame={}
local frameMt={}; frameMt.__index=frameMt
function CFrame.new(x,y,z)
 local position=type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)
 local result=setmetatable({Position=position},frameMt)
 result.Rotation=setmetatable({Position=Vector3.new()},frameMt)
 return result
end
function frameMt.__mul(a,b) return CFrame.new(a.Position+b.Position) end
function frameMt:ToObjectSpace(other) return CFrame.new(other.Position-self.Position) end
local originalObject=object
local clone
object=function(class,props,children)
 local o=originalObject(class,props,children)
 o.Name=o.Name or class
 if o:IsA("BasePart") then
  o.Color=o.Color or Color3.new(1,1,1); o.Transparency=o.Transparency or 0
  o.Size=o.Size or Vector3.new(1,1,1); o.CFrame=o.CFrame or CFrame.new()
  o.LocalTransparencyModifier=o.LocalTransparencyModifier or 0
  if class=="MeshPart" then o.TextureID=o.TextureID or "" end
 end
 function o:FindFirstChild(name,recursive)
  for _,child in ipairs(self:GetChildren()) do if child.Name==name then return child end end
  if recursive then for _,child in ipairs(self:GetDescendants()) do if child.Name==name then return child end end end
 end
 function o:Clone() return clone(self) end
 return o
end
clone=function(source)
 local props={}
 for _,key in ipairs({"Name","Color","Material","MaterialVariant","Reflectance","TextureID","TextureId","TextureContent","MeshType","VertexColor","Scale","Offset","Transparency","Color3","Size","CFrame","LocalTransparencyModifier","MeshId","ColorMap","NormalMap","MetalnessMap","RoughnessMap","AlphaMode"}) do
  props[key]=source[key]
 end
 local children={}; for _,child in ipairs(source:GetChildren()) do children[#children+1]=clone(child) end
 return object(source.ClassName,props,children)
end
local function add(parent,child) child.Parent=parent; parent.children[#parent.children+1]=child; return child end
local function group(root,name,children)
 return add(root,object("Model",{Name=name},children or {}))
end
local function template(name) return object("Model",{Name=name or "Toji Shirt"}) end
local function part(name,color,children,class)
 return object(class or "MeshPart",{Name=name,Color=color or Color3.new(1,1,1)},children)
end
local function same(a,b) return colorIs(a,b.R,b.G,b.B) end
local function skinSource(root,body,color,children,class)
 return add(group(root,body),part("ExposedArm",color,children,class))
end
local function character(left,right)
 local ch=object("Model",{Name="Character"})
 for _,body in ipairs({"LeftUpperArm","LeftLowerArm","LeftHand"}) do add(ch,part(body,left)) end
 for _,body in ipairs({"RightUpperArm","RightLowerArm","RightHand"}) do add(ch,part(body,right)) end
 return ch
end
local overlay=object("Folder",{Name="Preview"})
local states={Shirts={records={}},Outfits={records={}},Pants={records={}}}
local clothingCats={Shirts=true,Outfits=true,Pants=true}
local clothingScale=1
'''


CASES = r'''
local light=Color3.fromRGB(238,190,145)
local dark=Color3.fromRGB(91,57,42)
local alt=Color3.fromRGB(157,107,70)
player.Character=character(light,dark)
local source=template()
local left=skinSource(source,"LeftLowerArm")
local right=skinSource(source,"RightLowerArm")
local leftCopy=clone(left); leftCopy.Parent=overlay
local rightCopy=clone(right); rightCopy.Parent=overlay
check(cosmeticFit.bindSkin("Shirts",source,left,leftCopy),"a neutral Toji arm is identified as skin")
check(cosmeticFit.bindSkin("Shirts",source,right,rightCopy),"the other arm is identified independently")
check(same(leftCopy.Color,light) and same(rightCopy.Color,dark),"each arm takes its own native limb tone")
check(cosmeticFit.skinCopies[leftCopy].body=="LeftLowerArm" and cosmeticFit.skinCopies[rightCopy].body=="RightLowerArm","bindings keep the corresponding body group")
check(colorIs(left.Color,1,1,1) and colorIs(right.Color,1,1,1),"source template arm colors are never modified")
check(getmetatable(cosmeticFit.skinCopies).__mode=="k","skin ownership uses weak copy keys")

for _,name in ipairs({"Toji","Toji Shirt","Toji_Shirt","TOJI'S ATTIRE","Toji’s Attire","TojiShirt","Toji'sShirt","Toji'sAttire"}) do
 check(cosmeticFit.tojiTop("Shirts",template(name)),"accepted Toji top name: "..name)
end
check(cosmeticFit.tojiTop("Outfits",template("Toji's Attire")),"complete Toji attire applies the same arm correction")
check(not cosmeticFit.tojiTop("Pants",source) and not cosmeticFit.tojiTop("Accessories",source),"pants and accessories are excluded even with a Toji name")
check(not cosmeticFit.tojiTop("Outfits",template("Toji_Pants")),"a pants-only source is excluded from an outfit lookup")
check(not cosmeticFit.tojiTop("Shirts",template("NotToji Shirt")),"an unrelated name containing the letters Toji is not matched")
check(not cosmeticFit.tojiTop("Shirts",template("Other Shirt")) and not cosmeticFit.tojiTop("Shirts",nil),"other shirts and missing sources are excluded")
for _,body in ipairs({"LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand"}) do
 local skin=skinSource(source,body)
 check(cosmeticFit.skinBody("Shirts",source,skin)==body,"supported exposed limb: "..body)
end
for _,body in ipairs({"Head","UpperTorso","LowerTorso","LeftUpperLeg","RightLowerLeg","LeftFoot","RightFoot"}) do
 local white=skinSource(source,body)
 check(cosmeticFit.skinBody("Shirts",source,white)==nil,"white non-arm geometry remains clothing: "..body)
end
local sleeve=skinSource(source,"LeftUpperArm",Color3.fromRGB(12,12,12))
local paleColor=skinSource(source,"LeftUpperArm",Color3.fromRGB(240,190,210))
check(cosmeticFit.skinBody("Shirts",source,sleeve)==nil,"black sleeve geometry is not treated as skin")
check(cosmeticFit.skinBody("Shirts",source,paleColor)==nil,"colored arm decoration is not treated as neutral skin")
local invisible=skinSource(source,"LeftLowerArm"); invisible.Transparency=1
check(cosmeticFit.skinBody("Shirts",source,invisible)==nil,"invisible anchors are not tinted")
local ungrouped=add(source,part("WhiteDecoration"))
check(cosmeticFit.skinBody("Shirts",source,ungrouped)==nil,"white geometry without an arm group is not guessed as skin")
local gray=skinSource(source,"LeftLowerArm",Color3.fromRGB(163,163,163))
local grayCopy=clone(gray); grayCopy.Parent=overlay
cosmeticFit.bindSkin("Shirts",source,gray,grayCopy)
check(same(grayCopy.Color,light),"a neutral-gray skin template still matches the exact limb color")

-- Garment tint, Solid, and reset cannot overwrite an established skin binding.
for _,mode in ipairs({"Texture","Solid"}) do
 cosmeticFit.tintPart(leftCopy,"#1644FF",mode)
 check(same(leftCopy.Color,light),"skin ignores garment color in "..mode.." mode")
end
cosmeticFit.tintPart(leftCopy,nil,"Solid")
check(same(leftCopy.Color,light),"restoring garment appearance does not restore white template skin")
local sleeveCopy=clone(sleeve); sleeveCopy.Parent=overlay
check(not cosmeticFit.bindSkin("Shirts",source,sleeve,sleeveCopy),"the black sleeve has no skin binding")
cosmeticFit.tintPart(sleeveCopy,"#1644FF","Solid")
check(same(sleeveCopy.Color,Color3.fromRGB(22,68,255)),"Solid color still changes the actual garment")
cosmeticFit.tintPart(sleeveCopy,nil,"Solid")
check(same(sleeveCopy.Color,sleeve.Color),"the actual garment still restores its original black color")
local other=template("Plain White Shirt")
local otherArm=skinSource(other,"LeftLowerArm")
local otherCopy=clone(otherArm); otherCopy.Parent=overlay
check(not cosmeticFit.bindSkin("Shirts",other,otherArm,otherCopy),"other white shirts do not acquire skin bindings")
cosmeticFit.tintPart(otherCopy,"#E03020","Solid")
check(same(otherCopy.Color,Color3.fromRGB(224,48,32)),"ordinary white clothing keeps normal color controls")
local record={visual=leftCopy}
cosmeticFit.tintRecord(record,"#00FF00","Solid")
check(same(leftCopy.Color,light),"record-wide garment recoloring also protects skin")

-- Texture, PBR and overlay ownership must survive skin recoloring.
local appearance=object("SurfaceAppearance",{Name="Appearance",Color=Color3.new(1,1,1),ColorMap="skin-color",NormalMap="skin-normal",MetalnessMap="skin-metal",RoughnessMap="skin-rough"})
local decal=object("Decal",{Name="Detail",Color3=Color3.new(1,1,1),Transparency=.35,TextureID="detail"})
local texSource=skinSource(source,"RightUpperArm",nil,{appearance,decal})
texSource.TextureID="rbxassetid://skin"; texSource.TextureContent={SourceType="Uri",Uri="rbxassetid://skin"}
texSource.Material="Fabric"; texSource.MaterialVariant="OriginalVariant"; texSource.Reflectance=.12
local textured=clone(texSource); textured.Parent=overlay
local surface=textured:FindFirstChildOfClass("SurfaceAppearance")
local detail=textured:FindFirstChildOfClass("Decal")
cosmeticFit.bindSkin("Shirts",source,texSource,textured)
cosmeticFit.tintPart(textured,"#FFFFFF","Solid")
check(same(textured.Color,dark),"textured skin uses the matching limb RGB")
check(textured.TextureID==texSource.TextureID and textured.TextureContent==texSource.TextureContent,"skin retains mesh texture identifiers and modern content references")
check(surface.Parent==textured and surface.ColorMap=="skin-color" and surface.NormalMap=="skin-normal" and surface.MetalnessMap=="skin-metal" and surface.RoughnessMap=="skin-rough","skin PBR maps remain attached and unchanged in garment Solid mode")
check(same(surface.Color,dark),"the skin PBR color multiplier receives the limb tone")
check(textured.Material=="Fabric" and textured.MaterialVariant=="OriginalVariant" and near(textured.Reflectance,.12),"skin keeps its original material and reflectance")
check(detail.Parent==textured and detail.Transparency==.35 and detail.TextureID=="detail","skin overlays remain visible with their original texture")
check(colorIs(appearance.Color,1,1,1) and appearance.Parent==texSource and colorIs(texSource.Color,1,1,1),"PBR source and source colors stay untouched")
local blackSurface=object("SurfaceAppearance",{Color=Color3.new(0,0,0),ColorMap="black-detail"})
local blackDetailSource=skinSource(source,"RightUpperArm",nil,{blackSurface})
local blackDetail=clone(blackDetailSource); blackDetail.Parent=overlay
check(not cosmeticFit.bindSkin("Shirts",source,blackDetailSource,blackDetail),"a white carrier with a black PBR multiplier remains garment geometry")
check(colorIs(blackDetail:FindFirstChildOfClass("SurfaceAppearance").Color,0,0,0),"black PBR detail multipliers remain black")
local coloredSurface=object("SurfaceAppearance",{Color=Color3.new(.8,.2,.1),ColorMap="colored-cloth"})
local coloredCarrier=skinSource(source,"LeftUpperArm",nil,{coloredSurface})
check(cosmeticFit.skinBody("Shirts",source,coloredCarrier)==nil,"a white carrier with colored PBR tint is excluded")
local graySurface=object("SurfaceAppearance",{Color=Color3.fromRGB(163,163,163),ColorMap="skin-detail",NormalMap="detail-normal"})
local grayCarrier=skinSource(source,"LeftUpperArm",Color3.fromRGB(163,163,163),{graySurface})
local grayCarrierCopy=clone(grayCarrier); grayCarrierCopy.Parent=overlay
check(cosmeticFit.bindSkin("Shirts",source,grayCarrier,grayCarrierCopy),"neutral-gray PBR and carrier colors are identified as skin")
local grayCopySurface=grayCarrierCopy:FindFirstChildOfClass("SurfaceAppearance")
check(same(grayCarrierCopy.Color,light) and same(grayCopySurface.Color,light),"neutral PBR multipliers normalize to exact limb tone without darkening twice")
check(grayCopySurface.ColorMap=="skin-detail" and grayCopySurface.NormalMap=="detail-normal" and same(graySurface.Color,Color3.fromRGB(163,163,163)),"PBR normalization preserves maps and original template multipliers")

local fileMesh=object("SpecialMesh",{Name="Mesh",MeshType="FileMesh",TextureId="rbxassetid://skin-file",TextureContent={SourceType="Object",Object="EditableImage"},VertexColor=Vector3.new(1,1,1),Scale=Vector3.new(1,1,1),Offset=Vector3.new()})
local fileSource=skinSource(source,"LeftHand",nil,{fileMesh},"Part")
local fileCopy=clone(fileSource); fileCopy.Parent=overlay
local fileCopyMesh=fileCopy:FindFirstChildOfClass("SpecialMesh")
cosmeticFit.bindSkin("Shirts",source,fileSource,fileCopy)
check(vertexIs(fileCopyMesh.VertexColor,light.R,light.G,light.B),"textured FileMesh skin uses its vertex color path")
check(colorIs(fileCopy.Color,1,1,1),"FileMesh avoids multiplying limb color again through the carrier part")
cosmeticFit.tintPart(fileCopy,"#0000FF","Solid")
check(fileCopyMesh.TextureId==fileMesh.TextureId and fileCopyMesh.TextureContent==fileMesh.TextureContent,"garment Solid mode cannot strip a skin FileMesh texture")
check(vertexIs(fileMesh.VertexColor,1,1,1),"original FileMesh vertex color is untouched")
local darkVertex=object("SpecialMesh",{MeshType="FileMesh",TextureId="rbxassetid://black-cloth",VertexColor=Vector3.new(.1,.1,.1),Scale=Vector3.new(1,1,1),Offset=Vector3.new()})
local darkVertexSource=skinSource(source,"RightUpperArm",nil,{darkVertex},"Part")
check(cosmeticFit.skinBody("Shirts",source,darkVertexSource)==nil,"dark textured FileMesh carriers remain garment geometry")
local coloredVertex=object("SpecialMesh",{MeshType="FileMesh",TextureId="",TextureContent={SourceType="Object",Object="ClothEditableImage"},VertexColor=Vector3.new(.9,.4,.2),Scale=Vector3.new(1,1,1),Offset=Vector3.new()})
local coloredVertexSource=skinSource(source,"RightUpperArm",nil,{coloredVertex},"Part")
check(cosmeticFit.skinBody("Shirts",source,coloredVertexSource)==nil,"modern texture content also excludes a colored FileMesh carrier")
local neutralVertex=object("SpecialMesh",{MeshType="FileMesh",TextureId="",TextureContent={SourceType="Object",Object="SkinEditableImage"},VertexColor=Vector3.new(.65,.65,.65),Scale=Vector3.new(1,1,1),Offset=Vector3.new()})
local neutralVertexSource=skinSource(source,"RightHand",Color3.fromRGB(163,163,163),{neutralVertex},"Part")
local neutralVertexCopy=clone(neutralVertexSource); neutralVertexCopy.Parent=overlay
check(cosmeticFit.bindSkin("Shirts",source,neutralVertexSource,neutralVertexCopy),"neutral modern FileMesh color is accepted as skin")
local neutralMesh=neutralVertexCopy:FindFirstChildOfClass("SpecialMesh")
check(vertexIs(neutralMesh.VertexColor,dark.R,dark.G,dark.B) and colorIs(neutralVertexCopy.Color,1,1,1),"neutral FileMesh carrier normalizes to exact limb tone without double multiplication")
check(neutralMesh.TextureContent==neutralVertex.TextureContent and vertexIs(neutralVertex.VertexColor,.65,.65,.65),"FileMesh normalization preserves editable content and source vertex colors")
local untexturedVertex=object("SpecialMesh",{MeshType="FileMesh",TextureId="",TextureContent=Content.none,VertexColor=Vector3.new(0,0,0),Scale=Vector3.new(1,1,1),Offset=Vector3.new()})
local untexturedSource=skinSource(source,"RightHand",nil,{untexturedVertex},"Part")
local untexturedCopy=clone(untexturedSource); untexturedCopy.Parent=overlay
check(cosmeticFit.bindSkin("Shirts",source,untexturedSource,untexturedCopy) and same(untexturedCopy.Color,dark),"untextured FileMesh uses the limb-colored part and ignores unused vertex tint")

-- Matching limbs win; BodyColors is only a fallback for absent limb parts.
local colors=add(player.Character,object("BodyColors",{LeftArmColor3=alt,RightArmColor3=light}))
check(cosmeticFit.skinColor("LeftLowerArm")==light,"an actual limb is authoritative over a different BodyColors value")
player.Character:FindFirstChild("LeftLowerArm").Parent=nil
check(cosmeticFit.skinColor("LeftLowerArm")==alt,"missing left limb falls back to LeftArmColor3")
player.Character:FindFirstChild("RightLowerArm").Parent=nil
check(cosmeticFit.skinColor("RightLowerArm")==light,"missing right limb falls back to RightArmColor3")
check(cosmeticFit.skinColor("LeftFoot")==nil,"unsupported body groups do not use an arm fallback")
cosmeticFit.syncSkin()
check(same(leftCopy.Color,alt) and same(rightCopy.Color,light),"already-bound copies update from BodyColors fallback")
local savedCharacter=player.Character
player.Character=nil
check(cosmeticFit.skinColor("LeftHand")==nil,"a missing character is handled safely")
local late=clone(left); late.Parent=overlay
check(cosmeticFit.bindSkin("Shirts",source,left,late) and colorIs(late.Color,1,1,1),"binding may wait safely for a character")
cosmeticFit.tintPart(late,"#FF0000","Solid")
check(colorIs(late.Color,1,1,1),"waiting skin is not accidentally dyed with the shirt")
player.Character=object("Model",{Name="UnreadyCharacter"})
cosmeticFit.syncSkin()
check(colorIs(late.Color,1,1,1),"missing limb and BodyColors keep the template intact without throwing")
player.Character=character(dark,light)
cosmeticFit.syncSkin()
check(same(late.Color,dark) and same(leftCopy.Color,dark) and same(rightCopy.Color,light),"late character and respawn tones update existing live and preview copies")
player.Character:FindFirstChild("LeftHand").Color=alt
player.Character:FindFirstChild("LeftLowerArm").Color=alt
cosmeticFit.syncSkin()
check(same(leftCopy.Color,alt),"an in-place avatar tone change updates skin")
check(vertexIs(fileCopyMesh.VertexColor,alt.R,alt.G,alt.B),"FileMesh tone changes derive from its original neutral vertex color")
local sourceAfter=texSource.TextureID
textured:Destroy(); cosmeticFit.syncSkin()
check(cosmeticFit.skinCopies[textured]==nil,"destroyed copies are removed from periodic skin ownership")
check(texSource.TextureID==sourceAfter and appearance.Parent==texSource,"destroying a corrected copy does not touch source maps")

-- Run the actual bodyGroups, cleanClone and copyVisual path, not only helpers.
player.Character=character(light,dark)
add(player.Character,part("UpperTorso",Color3.new(.2,.3,.4)))
add(player.Character,part("LeftFoot",dark))
local outfit=template("Toji's Attire")
local arm=group(outfit,"LeftLowerArm")
local anchor=add(arm,part("LeftLowerArm")); anchor.Transparency=1
local bare=add(arm,part("Skin"))
local fabric=add(arm,part("BlackSleeve",Color3.new(.02,.02,.02)))
local torso=group(outfit,"UpperTorso")
local torsoAnchor=add(torso,part("UpperTorso")); torsoAnchor.Transparency=1
local torsoFabric=add(torso,part("Shirt",Color3.new(.02,.02,.02)))
local footGroup=group(outfit,"LeftFoot")
local footAnchor=add(footGroup,part("LeftFoot")); footAnchor.Transparency=1
add(footGroup,part("FootMesh"))
local made,covered=bodyGroups(outfit,player.Character,"Shirts")
check(made==3 and #states.Shirts.records==3 and covered.LeftLowerArm and covered.UpperTorso,"bodyGroups creates compatible Toji arm and shirt records")
local skinRecord,shirtRecord
for _,r in ipairs(states.Shirts.records) do
 if cosmeticFit.skinCopies[r.visual] then skinRecord=r else shirtRecord=shirtRecord or r end
end
check(skinRecord and skinRecord.target.Name=="LeftLowerArm" and same(skinRecord.visual.Color,light),"live bodyGroups path binds skin to the correct target before finish/tint")
check(shirtRecord and same(shirtRecord.visual.Color,Color3.new(.02,.02,.02)),"live bodyGroups preserves the black garment")
for _,r in ipairs(states.Shirts.records) do cosmeticFit.tintRecord(r,"#28A050","Solid") end
check(same(skinRecord.visual.Color,light) and same(shirtRecord.visual.Color,Color3.fromRGB(40,160,80)),"record-wide Solid recolors the garment while live skin stays natural")
check(colorIs(bare.Color,1,1,1) and colorIs(fabric.Color,.02,.02,.02),"live cloning never recolors the source clothing model")
made,covered=bodyGroups(outfit,player.Character,"Outfits")
check(made==3 and not covered.LeftFoot,"full Toji attire still preserves feet rather than cloning their white pieces")
check(cosmeticFit.keepFeet(outfit,"Outfits") and cosmeticFit.keepFeet(outfit,"Pants"),"existing Toji foot-preservation policy remains enabled")
local preserved=clone(bare); preserved.Parent=overlay
cosmeticFit.tintRecord({visual=preserved,preservedFoot=true},"#FF0000","Solid")
check(colorIs(preserved.Color,1,1,1),"preserved foot records retain their tint exemption")
print("Toji skin regression assertions passed:",checks)
'''


def generate(source_path, output_dir):
    path = Path(source_path)
    source = path.read_text(encoding="utf-8")
    preamble = (path.parent / "tests" / "test_tint_preamble.luau").read_text(encoding="utf-8")
    color_start = source.index("cosmeticFit.colors={}")
    colors = source[color_start:source.index("function cosmeticFit.sanitize", color_start)]
    feet_start = source.index("function cosmeticFit.keepFeet(")
    feet = source[feet_start:source.index("function session.finite", feet_start)]
    parts_start = source.index("local function getPart(root,name)")
    parts = source[parts_start:source.index("-- Blade templates", parts_start)]
    body_start = source.index("local bodyNames =")
    body = source[body_start:source.index("local function normalized(name)", body_start)]
    assert "cosmeticFit.bindSkin(cat,source,p,r.visual)" in body, "Live clothing must bind skin before generic tint"
    for begin, end, call in [
        ("function cosmeticFit.colorPreview(", "function cosmeticFit.updateColorFields", "cosmeticFit.bindSkin(cat,src,p,copy)"),
        ("local function openPreview(", "local thumbnailQueue=", "cosmeticFit.bindSkin(cat,src,p,copy)"),
        ("local function renderThumbnail(", "local function catalogRow(", "cosmeticFit.bindSkin(item.cat,src,p,copy)"),
    ]:
        block = source[source.index(begin):source.index(end, source.index(begin))]
        assert call in block and block.index(call) < block.index("cosmeticFit.tintPart(copy,"), f"Missing pre-tint skin binding in {begin}"
    assert "if elapsed>=1 then elapsed=0 cosmeticFit.syncSkin()" in source, "Avatar tone updates must reuse periodic maintenance"
    output = Path(output_dir) / "test_toji.luau"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(preamble + EXTRA_PREAMBLE + colors + feet + parts + body + CASES, encoding="utf-8")
    return output


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()
    print(generate(args.source, args.output_dir))
