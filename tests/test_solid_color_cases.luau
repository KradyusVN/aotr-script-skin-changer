-- Additional regression cases exercise the extracted production functions.
-- They verify state/property behavior; they do not simulate Roblox rendering.
local previousChecks=checks
local flat=object("MeshPart",{Color=Color3.new(0,0,0),Transparency=.35,TextureID="dark-albedo",Material="Wood",MaterialVariant="Paint",Reflectance=.8,MeshId="geometry"})
cosmeticFit.tintPart(flat,"#36C084","Texture")
check(colorIs(flat.Color,0,0,0),"Texture mode preserves dark source tint semantics")
cosmeticFit.tintPart(flat,"#36C084","Solid")
check(colorIs(flat.Color,54/255,192/255,132/255),"Solid mode uses chosen RGB even over black source color")
check(flat.TextureID=="" and flat.Material=="SmoothPlastic" and flat.MaterialVariant=="" and flat.Reflectance==0,"Solid mode removes original diffuse and material appearance")
check(flat.Transparency==.35 and flat.MeshId=="geometry","Solid mode preserves source alpha and geometry")
local originalFlat=cosmeticFit.colorOriginals[flat]
cosmeticFit.tintPart(flat,"#E13377","Solid")
check(colorIs(flat.Color,225/255,51/255,119/255) and cosmeticFit.colorOriginals[flat]==originalFlat,"Solid edits are nonaccumulative and reuse one snapshot")
cosmeticFit.tintPart(flat,"#E13377","Texture")
check(colorIs(flat.Color,0,0,0) and flat.TextureID=="dark-albedo" and flat.Material=="Wood" and flat.MaterialVariant=="Paint" and flat.Reflectance==.8,"Returning to texture mode restores all original material channels")
cosmeticFit.tintPart(flat,nil,"Solid")
check(colorIs(flat.Color,0,0,0) and flat.Transparency==.35 and flat.TextureID=="dark-albedo","Original reset wins over a stale Solid mode argument")

-- Modern TextureContent can hold an EditableImage with no usable legacy ID.
-- The proxy models the engine's coupled ID/content properties explicitly.
local function contentTexture(obj,key,content)
 local currentContent=content; local currentId=""
 obj[key]=nil; obj.TextureContent=nil
 setmetatable(obj,{
  __index=function(_,property)
   if property==key then return currentId elseif property=="TextureContent" then return currentContent end
  end,
  __newindex=function(target,property,value)
   if property==key then currentId=value; currentContent=value=="" and Content.none or {SourceType="Uri",Uri=value}
   elseif property=="TextureContent" then currentContent=value; currentId=value.Uri or ""
   else rawset(target,property,value) end
  end
 })
 return obj
end
local imageContent={SourceType="Object",Object={Name="EditableImage"}}
local dynamicMesh=contentTexture(object("MeshPart",{Color=Color3.new(.2,.3,.4),Transparency=0}),"TextureID",imageContent)
cosmeticFit.tintPart(dynamicMesh,"#FFFFFF","Solid")
check(dynamicMesh.TextureContent==Content.none and dynamicMesh.TextureID=="","Solid clears modern MeshPart texture content")
cosmeticFit.tintPart(dynamicMesh,nil)
check(dynamicMesh.TextureContent==imageContent,"Original restores the exact EditableImage content even without a legacy TextureID")
local dynamicSpecial=contentTexture(object("SpecialMesh",{MeshType="FileMesh",VertexColor=Vector3.new(.4,.5,.6),MeshId="dynamic-shape"}),"TextureId",imageContent)
local dynamicPart=object("Part",{Color=Color3.new(.6,.7,.8),Transparency=0},{dynamicSpecial})
cosmeticFit.tintPart(dynamicPart,"#FF0000","Solid")
check(dynamicSpecial.TextureContent==Content.none and colorIs(dynamicPart.Color,1,0,0),"Solid also clears SpecialMesh EditableImage content")
cosmeticFit.tintPart(dynamicPart,"#00FF00","Texture")
check(dynamicSpecial.TextureContent==imageContent and vertexIs(dynamicSpecial.VertexColor,0,.5,0) and colorIs(dynamicPart.Color,.6,.7,.8),"SpecialMesh restores content-based textures and their proper vertex tint")
cosmeticFit.tintPart(dynamicPart,nil)
check(dynamicSpecial.TextureContent==imageContent and vertexIs(dynamicSpecial.VertexColor,.4,.5,.6),"SpecialMesh modern content and vertex color restore exactly")

local surface=object("SurfaceAppearance",{Color=Color3.new(.2,.4,.6),ColorMap="dark-map",NormalMap="normal",RoughnessMap="rough",MetalnessMap="metal",AlphaMode="Transparency"})
local pbrFlat=object("MeshPart",{Color=Color3.new(.1,.2,.3),Transparency=.2,TextureID="fallback",Material="Fabric",MaterialVariant="Weave"},{surface})
cosmeticFit.tintPart(pbrFlat,"#44AAEE","Solid")
local pbrSnapshot=cosmeticFit.colorOriginals[pbrFlat]
check(surface.Parent==nil and not surface.destroyed and #pbrFlat:GetChildren()==0,"Solid mode detaches rather than destroys cloned SurfaceAppearance")
check(surface.ColorMap=="dark-map" and surface.NormalMap=="normal" and surface.RoughnessMap=="rough" and surface.MetalnessMap=="metal" and surface.AlphaMode=="Transparency","PBR maps are held unchanged for restoration")
for _,hex in ipairs({"#FF0000","#00FF00","#0000FF"}) do cosmeticFit.tintPart(pbrFlat,hex,"Solid") end
check(cosmeticFit.colorOriginals[pbrFlat]==pbrSnapshot and #pbrFlat.Destroying.listeners==1 and #pbrSnapshot.surfaces==1,"Repeated edits do not accumulate surface copies or cleanup listeners")
cosmeticFit.tintPart(pbrFlat,"#00FF00","Texture")
check(surface.Parent==pbrFlat and pbrFlat:FindFirstChildOfClass("SurfaceAppearance")==surface,"Switching mode restores the same PBR object")
check(colorIs(surface.Color,0,.4,0) and colorIs(pbrFlat.Color,0,.2,0) and pbrFlat.TextureID=="fallback" and pbrFlat.MaterialVariant=="Weave","Restored PBR tint is based on its original channels")
cosmeticFit.tintPart(pbrFlat,"#FFFFFF","Solid")
cosmeticFit.tintPart(pbrFlat,nil)
check(surface.Parent==pbrFlat and colorIs(surface.Color,.2,.4,.6) and colorIs(pbrFlat.Color,.1,.2,.3) and pbrFlat.Material=="Fabric","Original restores color, PBR attachment and material exactly")

cosmeticFit.tintPart(legacy,"#22CC88","Solid")
check(special.TextureId=="" and vertexIs(special.VertexColor,1,1,1) and colorIs(legacy.Color,34/255,204/255,136/255),"SpecialMesh solid color bypasses its texture and vertex tint")
check(special.MeshId=="authored-mesh" and special.MeshType=="FileMesh","Solid mode retains SpecialMesh geometry")
cosmeticFit.tintPart(legacy,"#FF0000","Texture")
check(special.TextureId=="special-texture" and vertexIs(special.VertexColor,.9,0,0) and colorIs(legacy.Color,.2,.3,.4),"SpecialMesh texture mode is restored without a double tint")
cosmeticFit.tintPart(legacy,nil)
check(vertexIs(special.VertexColor,.9,.8,.7) and special.TextureId=="special-texture","SpecialMesh Original is exact after repeated mode changes")

cosmeticFit.tintPart(detailed,"#55BBEE","Solid")
check(decal.Transparency==1 and texture.Transparency==1 and colorIs(detailed.Color,85/255,187/255,238/255),"Decals and tiled textures cannot conceal chosen solid color")
check(decal.Texture=="detail" and texture.Texture=="tiling" and texture.StudsPerTileU==3 and texture.StudsPerTileV==4,"Hidden overlay image IDs and UV tiling remain intact")
cosmeticFit.tintPart(detailed,"#00FF00","Texture")
check(decal.Transparency==.2 and texture.Transparency==.1 and colorIs(decal.Color3,0,.7,0),"Texture mode restores overlay visibility and original-based tint")
cosmeticFit.tintPart(detailed,nil)
check(colorIs(decal.Color3,.8,.7,.6) and colorIs(texture.Color3,.5,.4,.3),"Overlay Original remains exact after flat coloring")

for _,class in ipairs({"ParticleEmitter","Beam","Trail"}) do
 local sequence=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.new(0,0,0)),ColorSequenceKeypoint.new(.35,Color3.new(.2,.3,.4)),ColorSequenceKeypoint.new(1,Color3.new(.7,.8,.9))})
 local effect=object(class,{Color=sequence,Texture="effect-shape",Enabled=true,Lifetime=.7})
 cosmeticFit.tintEffect(effect,"#4499EE","Solid")
 check(#effect.Color.Keypoints==3 and colorIs(effect.Color.Keypoints[1].Value,68/255,153/255,238/255) and colorIs(effect.Color.Keypoints[3].Value,68/255,153/255,238/255),class.." uses the exact solid RGB at every keypoint")
 check(effect.Color.Keypoints[2].Time==.35 and effect.Texture=="effect-shape" and effect.Enabled and effect.Lifetime==.7,class.." retains its shape texture, keypoint timing and behavior")
 cosmeticFit.tintEffect(effect,"#00FF00","Texture")
 check(colorIs(effect.Color.Keypoints[1].Value,0,0,0) and colorIs(effect.Color.Keypoints[2].Value,0,.3,0),class.." returns to original-based gradient tint")
 cosmeticFit.tintEffect(effect,nil,"Solid")
 check(effect.Color==sequence,class.." Original restores the identical gradient")
end

local detached=object("SurfaceAppearance",{Color=Color3.new(1,1,1)})
local doomed=object("MeshPart",{Color=Color3.new(1,1,1),TextureID="preview-map",Transparency=0},{detached})
local preview=object("Model",{},{doomed})
cosmeticFit.tintPart(doomed,"#112233","Solid")
local cleanup=cosmeticFit.colorOriginals[doomed].cleanup
preview:Destroy()
check(doomed.destroyed and detached.destroyed and not cleanup.Connected,"Destroying a preview or record subtree cleans its detached PBR object and listener")
check(#cosmeticFit.colorOriginals[doomed].surfaces==0,"Destroyed part snapshot releases detached surface references")
preview:Destroy()
check(detached.destroyed,"Repeated destruction is harmless")
local attached=object("SurfaceAppearance",{Color=Color3.new(1,1,1)})
local restoredCopy=object("MeshPart",{Color=Color3.new(1,1,1),TextureID="copy-map",Transparency=0},{attached})
cosmeticFit.tintPart(restoredCopy,"#112233","Solid")
cosmeticFit.tintPart(restoredCopy,nil)
restoredCopy:Destroy()
check(attached.destroyed,"A restored PBR child is also cleaned with its copy")

local one=object("MeshPart",{Color=Color3.new(.2,.3,.4),Transparency=.15,TextureID="one-map",Material="Metal"})
local two=object("MeshPart",{Color=Color3.new(.7,.8,.9),Transparency=0,TextureID="two-map",Material="Fabric"})
states.Accessories.selected={"First","Second"}; states.Accessories.records={{visual=one,fitName="First"},{visual=two,fitName="Second"}}
local invalidated={}
cosmeticFit.colorChanged=function(cat,name) invalidated[#invalidated+1]=cat..":"..name end
cosmeticFit.setColor("Accessories","First","#FF0000"); cosmeticFit.setColor("Accessories","Second","#0000FF")
check(cosmeticFit.setColorMode("Accessories","First","Solid"),"Solid mode can be selected independently per accessory")
check(colorIs(one.Color,1,0,0) and one.TextureID=="" and colorIs(two.Color,0,0,.9) and two.TextureID=="two-map","First accessory mode does not affect the second accessory")
check(cosmeticFit.getColorMode("Accessories","First")=="Solid" and cosmeticFit.getColorMode("Accessories","Second")=="Texture","Modes are independent and legacy default is Texture")
check(not cosmeticFit.setColorMode("Accessories","Missing","Solid") and not cosmeticFit.setColorMode("Accessories","First","unknown") and not cosmeticFit.setColorMode("Blades","Sword","Solid"),"Invalid, unequipped and unsupported mode targets are rejected")
cosmeticFit.setColor("Accessories","First",nil)
check(cosmeticFit.getColorMode("Accessories","First")=="Texture" and one.TextureID=="one-map" and one.Material=="Metal" and colorIs(one.Color,.2,.3,.4) and one.Transparency==.15,"Original resets both the per-item mode and appearance")
check(colorIs(two.Color,0,0,.9) and cosmeticFit.getColor("Accessories","Second")=="#0000FF","Original reset leaves the other accessory intact")
check(#invalidated==4 and invalidated[1]=="Accessories:First" and invalidated[2]=="Accessories:Second" and invalidated[3]=="Accessories:First" and invalidated[4]=="Accessories:First","Color, mode and Original invalidate only the changed item's cached thumbnail")
cosmeticFit.setColorMode("Accessories","First","Texture")
check(#invalidated==4,"Selecting an unchanged mode avoids redundant thumbnail invalidation")
cosmeticFit.colorChanged=nil
cosmeticFit.tintRecord({visual=one,preservedFoot=true},"#FFFFFF","Solid")
check(one.TextureID=="one-map" and colorIs(one.Color,.2,.3,.4),"Preserved feet remain protected in Solid mode")
cosmeticFit.tintRecord({visual=two,keepUnadjusted=true},"#FFFFFF","Solid")
check(two.TextureID=="two-map" and colorIs(two.Color,0,0,.9),"Keep-unadjusted records remain protected in Solid mode")

cosmeticFit.colorModes={}
cosmeticFit.loadColorModes({Accessories={First="Solid",Second="Texture",Invalid="bad",[4]="Solid",[""]="Solid"},Cloaks={Cape="Solid"},ODM={Gear="Solid"},Canisters={Gas="Solid"},Blades={Sword="Solid"}})
check(cosmeticFit.getColorMode("Accessories","First")=="Solid" and cosmeticFit.getColorMode("Accessories","Second")=="Texture","Config restores valid per-item color modes")
check(cosmeticFit.colorModes.Accessories.Invalid==nil and cosmeticFit.colorModes.Accessories[4]==nil and cosmeticFit.colorModes.Accessories[""]==nil and cosmeticFit.colorModes.Blades==nil,"Malformed modes/names and unsupported categories are discarded")
check(cosmeticFit.getColorMode("Cloaks","Cape")=="Solid" and cosmeticFit.getColorMode("ODM","Gear")=="Solid" and cosmeticFit.getColorMode("Canisters","Gas")=="Solid","All eligible new categories retain color mode")
local legacyLook=session.cleanLook({clothingColors={Accessories={First="#112233"}}})
check(legacyLook.clothingColors.Accessories.First=="#112233" and next(legacyLook.colorModes.Accessories)==nil,"Legacy clothingColors HEX schema remains compatible")
cosmeticFit.colors={Accessories={First="#112233",Second="#334455"}}; cosmeticFit.colorModes={Accessories={First="Solid",Second="Texture"}}
local look=session.captureLook()
cosmeticFit.colorModes.Accessories.First="Texture"; cosmeticFit.colors.Accessories.First="#FFFFFF"
check(look.colorModes.Accessories.First=="Solid" and look.clothingColors.Accessories.First=="#112233","Loadout capture copies color modes and colors without aliases")
session.applyLook(look)
look.colorModes.Accessories.First="Texture"; look.clothingColors.Accessories.First="#FFFFFF"
check(cosmeticFit.getColorMode("Accessories","First")=="Solid" and cosmeticFit.getColor("Accessories","First")=="#112233","Loadout restore retains the saved mode and does not alias the profile")
local payload=session.configPayload()
check(payload.version==6.0 and payload.colorModes.Accessories.First=="Solid" and payload.clothingColors.Accessories.First=="#112233","Config payload persists colorModes separately from existing HEX values")
session.applyLook(legacyLook)
check(cosmeticFit.getColorMode("Accessories","First")=="Texture" and cosmeticFit.getColor("Accessories","First")=="#112233","Loading an older loadout resets stale Solid modes to the compatible Texture default")
check(session.cleanLook({colorModes={Accessories={Bad="other",Good="Solid"},Blades={Sword="Solid"}}}).colorModes.Accessories.Bad==nil,"Loadout sanitization rejects unsupported color-mode values")
print("PASS: "..(checks-previousChecks).." solid-color, restoration, cleanup and mode-persistence checks ("..checks.." total color checks)")
