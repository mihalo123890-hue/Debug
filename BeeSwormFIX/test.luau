-- Run with Lune 0.11.2 from this folder, with BeeSwormFIX.rbxl alongside or one level up.
local fs, rb, luau = require("@lune/fs"), require("@lune/roblox"), require("@lune/luau")
local file = fs.isFile("BeeSwormFIX.rbxl") and "BeeSwormFIX.rbxl" or "../BeeSwormFIX.rbxl"
-- Lune does not expose position aliases by default.
for _,class in {"Part","MeshPart","UnionOperation","WedgePart","Attachment"} do
	rb.implementProperty(class,"Position",function(p) return p.CFrame.Position end,
		function(p,v) p.CFrame=rb.CFrame.new(v)*p.CFrame.Rotation end)
end
rb.implementMethod("Model","GetScale",function() return 1.5 end)
local place = rb.deserializePlace(fs.readFile(file))
local w, s, rs = place.Workspace, place.ServerScriptService, place.ReplicatedStorage
local a, acc = rs.Assets, rs.Game.Equipment.Accessories
local client = place.StarterPlayer.StarterPlayerScripts
local src = s.BootstrapServer.Source
local env = {game=place, workspace=w, Workspace=w, task={defer=function() end}, warn=function(...) print(...) error("install") end}
for k,v in rb do env[k]=v end
local V,CF=rb.Vector3,rb.CFrame
local function run(source)
	source=source:gsub("d%.Position = d%.Position %* k","d.CFrame=CFrame.new(d.CFrame.Position*k)*d.CFrame.Rotation")
	source=source:gsub("([%w_]+)%.Position",function(v)
		if v=="CFrame" or v=="rel" then return v..".Position" end
		return v..".CFrame.Position"
	end)
	return luau.load(source,{environment=env,injectGlobals=true})()
end
local function section(source,f,t)
	local i=assert(source:find(f,1,true),f)
	local j=assert(source:find(t,i+#f,true),t)
	return source:sub(i,j-1)
end
local n=0
for _,v in {s.BootstrapServer,s.BSSCore,s.BSSAdmin,s.BSSGear,s.BeeSwormExt,s.BeeSwormAdminServer,
	client.BSSClient,client.BSSAdminUI,client.BSSInterface,client.BeeSwormHudClient,client.BeeSwormClient,rs.Shared.Utils.GearAttachmentManager} do
	luau.compile(v.Source)
	n+=1
end
print("Compiled",n,"modified scripts. Instances",#place:GetDescendants())
local gear=run(s.BSSGear.Source)
gear.init({}, {CHARACTER_SCALE=1.5})
local cats=run(section(src,'local BACKPACKS =','local BEE_ABILITIES =')..'return GEAR_CATEGORY_META')
local total=0
local function template(cat,name)
	if cat=="Collector" then return a.CollectorModels:FindFirstChild(name) end
	if cat=="Backpack" then return a.BackpackModels:FindFirstChild(name) or acc:FindFirstChild(name) end
	if cat=="Parachute" then return a.ParachuteModels:FindFirstChild(name) end
	return acc:FindFirstChild(name)
end
for cat,meta in cats do
	for name in meta.Table do
		total+=1
		local t=assert(template(cat,name),name)
		if cat=="Collector" then assert(t:GetAttribute("BSSMount")=="Grip", name) end
	end
end
print("Catalog",total,"items, all tools mounted")
local reference=run(section(s.BSSGear.Source,'local DUMMIES =','-- ======================================================================')..'return referenceFrame')
local checked=0
for _,spec in gear.SPECS do
	local dst=template(spec.Cat,spec.Target)
	for _,side in spec.Cat=="Boots" and {"Left","Right"} or {""} do
		local frame = reference(spec,side)
		if not frame then continue end
		local item=side=="" and dst or dst[spec.Target.." "..side]
		local model=w.DebugTEST1[spec.Src]
		if side~="" then model=model[side.." Gummy Boot"] end
		for _,part in model:GetDescendants() do
			if not part:IsA("BasePart") then continue end
			local cf=frame:ToObjectSpace(part.CFrame)
			local match=false
			for _,b in item:GetDescendants() do
				if b:IsA("BasePart") and (b.CFrame.Position - cf.Position*1.5).Magnitude<0.003
					and (b.Size-part.Size*1.5).Magnitude<0.003 and b.CFrame.LookVector:Dot(cf.LookVector)>0.999
					and b.CFrame.UpVector:Dot(cf.UpVector)>0.999 then match=true break end
			end
			assert(match,part:GetFullName())
			checked+=1
		end
	end
end
print("Dummy geometry",checked,"parts")
local function noop() end
local player={Name="Owner",DisplayName="Owner",UserId=123, Character=rb.Instance.new("Model")}
local root=rb.Instance.new("Part")
root.Name="HumanoidRootPart"
root.Parent=player.Character
local prof={HiveCells={},BSSReady=true}
local stats={Pollen=0,Honey=0,Capacity=200}
env.profiles={[player]=prof}
env.StateRemote={FireClient=noop}
env.getCoreStat=function(_,k) return stats[k] end
env.setCoreStat=function(_,k,v) stats[k]=v end
env.getFieldAtPosition=noop
env.notifyPlayer=noop
env.syncPlayerState=noop
env.computePlayerPollenMults=function() return 1,1,1,1,1 end
env.HoneycombsFolder=w.Honeycombs
env.activeBees={}
env.hiveOwners={}
env.Core={}
local style,sign=run(section(s.BSSCore.Source,"local function circleOf","function Core.claimHive")
	..section(s.BSSCore.Source,"function Core.styleHook","local USE =").."return Core.styleHook,setSign")
local toggle,step=run(section(src,"local function hiveCircle","local function styleHiveCellVisual")
	..section(src,"local function countBees","local function getActiveBuffStacks")
	..section(src,"local function handleToggleMakeHoney","local function handleUnequipGear")
	.."local function tick(dt) local now=os.clock()\n"..section(src,"-- 4. Update player buffs","-- ==================== ACTIONS")
	.."return handleToggleMakeHoney,tick")
local body=rb.Instance.new("Part")
body.Parent=player.Character
for i=1,6 do
	local hive=w["HiveTEST"..i]
	hive.Parent=w.Honeycombs
	hive.Name="Hive"..i
	local circle=hive.Platform.Circle
	circle.Name="ClaimHiveCircle"
	assert(#hive.Cells:GetChildren()==40)
	local highest=-math.huge
	for _,cell in hive.Cells:GetChildren() do
		local rim=cell.Cell
		highest=math.max(highest,rim.CFrame.Position.Y+rim.Size.Y/2)
		assert(rim.Transparency==1)
		assert(style(cell,{BeeType="Basic"})==false and rim.Transparency==0)
		assert(style(cell,nil) and rim.Transparency==1)
	end
	sign(hive,"Owner")
	local bb=circle.BSSOwnerSign
	assert(math.abs(circle.CFrame.Position.Y+bb.StudsOffsetWorldSpace.Y-highest-2)<0.01)
	sign(hive,nil)
	assert(not circle:FindFirstChild("BSSOwnerSign"))
	local pos=circle.CFrame.Position+V.new(0,4,0)
	root.CFrame=CF.new(pos)
	prof.HiveName=hive.Name
	prof.HiveCells={}
	prof.IsConverting=false
	stats.Pollen=125
	stats.Honey=1
	env.hiveOwners[hive.Name]=player
	toggle(player)
	assert(not prof.IsConverting)
	prof.HiveCells["C1,2"]={Level=1}
	env.hiveOwners[hive.Name]={}
	toggle(player)
	assert(not prof.IsConverting)
	env.hiveOwners[hive.Name]=player
	local home=hive.Cells["C1,2"].Backplate.CFrame.Position
	env.activeBees[player]={{Body=body,ChildParts={},CurPos=home,HomePos=home,Phase=0,CurYaw=0,CurPitch=0,CurRoll=0,
		BeeData={Level=1}, Info={ConvertTime=3,ConvertAmount=75,Movespeed=18}}}
	toggle(player)
	assert(prof.IsConverting)
	toggle(player)
	assert(not prof.IsConverting)
	toggle(player)
	root.CFrame=CF.new(pos+V.new(40,0,0))
	step(.05)
	assert(not prof.IsConverting and stats.Pollen==125)
	toggle(player)
	assert(not prof.IsConverting)
	root.CFrame=CF.new(pos)
	toggle(player)
	for j=1,400 do step(.05) end
	assert(not prof.IsConverting and stats.Honey==126 and stats.Pollen==0)
end
print("All 240 rims, 6 signs, ownership, distance, stop and 6 complete conversions passed")
local extSrc=s.BeeSwormExt.Source
env.ReplicatedStorage=rs
env.Ext={}
env.ctx={ABILITY_DEFS=run(section(src,"local ABILITY_DEFS =","local ITEMS_META =").."return ABILITY_DEFS")}
local list,tokenSource=run(section(extSrc,"local function getAssets","-- 1. Подгонка")
	..section(extSrc,"local ABILITY_FOLDER_ALIASES","local iconCache")
	..section(extSrc,"function Ext.listTokenNames","-- Собранные предметы")
	..section(extSrc,"local aliases =","pcall(Ext.applyGearOverrides)")
	.."return Ext.listTokenNames,findTokenSource")
local items,abilities=list("Item"),list("Ability")
assert(#items==140)
for _,name in items do assert(tokenSource("Item",name):IsA("BasePart"),name) end
for _,name in abilities do assert(env.ctx.ABILITY_DEFS[name],name) end
print("Tokens",#items,"items and",#abilities,"abilities")
local target={Name="Second",DisplayName="Tester"}
local tp={BSSReady=true}
env.ctx.profiles={[player]=prof,[target]=tp}
env.ctx.GearCategories=cats
env.Players={GetPlayers=function() return {player,target} end}
env.Ext.isAdmin=function(p) return p==player end
env.Ext.refresh=noop
env.Combat={defaultHammer=function() return {} end}
local admin=s.BeeSwormAdminServer.Source
local invoke=run("local RF={}\n"..section(admin,"local function findTarget","\nend\n\nreturn Admin").."\nreturn RF.OnServerInvoke")
assert(not invoke(target,"Gear"))
local ok, catalog=invoke(player,"Gear")
assert(ok)
local count=0
for cat,names in catalog do
	local meta=cats[cat]
	tp[meta.OwnedKey]={}
	for _,name in names do
		local data={Target="Second",Name=name,Category=cat,Equip=true}
		assert(not invoke(target,"GiveGear",data))
		assert(invoke(player,"GiveGear",data))
		assert(tp[meta.OwnedKey][name] and tp[meta.EquippedKey]==name)
		count+=1
	end
end
assert(count==total)
assert(not invoke(player,"GiveGear",{Target="Second",Category="Mask",Name="Fake"}))
assert(invoke(player,"SetWalkSpeed",{Target="Second",Speed="44.5"}) and tp.AdminSpeedOverride==44.5)
assert(invoke(player,"SetWalkSpeed",{Target="Second",Speed=""}) and tp.AdminSpeedOverride==nil)
assert(invoke(player,"SetWalkSpeed",{Target="me",Speed="100"}) and prof.AdminSpeedOverride==100)
print("Admin grants, permission checks, walking speed and reset passed")
local manager=run(rs.Shared.Utils.GearAttachmentManager.Source)
local cloneGear=run(section(src,"local function cloneGear","local function equipSingleSlot").."return cloneGear")
for _,rig in {"R6","R15"} do
	local avatar=w.TestDummyHonneyHammer:Clone()
	if rig=="R15" then
		for _,old in {"Torso","Right Arm","Left Arm","Right Leg","Left Leg"} do avatar[old]:Destroy() end
		for _,name in {"UpperTorso","LowerTorso","RightHand","RightFoot","LeftFoot"} do
			local b=rb.Instance.new("Part")
			b.Name=name
			b.Size=V.new(1.5,1.5,1.5)
			b.CFrame=CF.identity
			b.Parent=avatar
		end
	end
	for cat,meta in cats do
		for name in meta.Table do
			local tpl=template(cat,name)
			for _,piece in tpl:IsA("Folder") and tpl:GetChildren() or {tpl} do
				if not piece:GetAttribute("BSSMount") then continue end
				local item=cloneGear(piece)
				item:SetAttribute("BeeSwormGear",cat)
				assert(manager.Attach(avatar,item), name)
				local weld=item.Handle.AccessoryWeld
				assert(weld.Part0.Parent==avatar and weld.Part1==item.Handle,name)
				if cat=="Collector" then
					assert(weld.Part0.Name==(rig=="R6" and "Right Arm" or "RightHand"))
				end
				item:Destroy()
			end
		end
	end
	print(rig,"mount welds passed")
end


