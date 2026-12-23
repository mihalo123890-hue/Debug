-- Studio integration check, run only on a new unpublished test copy.
if not game:GetService("RunService"):IsStudio() or game.GameId~=0 then return end
local pl=game.Players.LocalPlayer
repeat task.wait(.25) until pl:GetAttribute("BSSReady") and pl.Character and pl.Character:FindFirstChild("Scooper")
task.wait(1)
local ch=pl.Character
local root=ch.HumanoidRootPart
local function check(...) print("[Check]",...) end
root.ChildAdded:Connect(function(c) if c.Name=="AdminFly" then check("flight ON") end end)
root.ChildRemoved:Connect(function(c) if c.Name=="AdminFly" then check("flight OFF") end end)
local function pose()
	for _,d in ch:GetDescendants() do
		if d.Name=="RightShoulder" or d.Name=="Right Shoulder" or d.Name=="RightElbow" then check(d.Name,d.ClassName,d.Parent.Name) end
	end
	local hand=ch:FindFirstChild("RightHand") or ch["Right Arm"]
	check("hand",root.CFrame:PointToObjectSpace(hand.Position))
	for _,v in ch:GetChildren() do
		if v:GetAttribute("BeeSwormGear") then check(v.Name,v.Handle:FindFirstChild('AccessoryWeld') and v.Handle.AccessoryWeld.Part0.Name or 'no weld',root.CFrame:PointToObjectSpace(v.Handle.Position)) end
	end
end
pose()
local rem=game.ReplicatedStorage.BeeSwormRemotes
local act=rem.ActionRemote
act:FireServer("ClaimHive","Hive1")
task.wait(0.6)
act:FireServer("TeleportToHive")
task.wait(.6)
act:FireServer("UseItemOnCell","BasicEgg","C1,2")
act:FireServer("RunCommand",";pollen 125",true)
task.wait(1)
local h=workspace.Honeycombs.Hive1
local slot=h.Cells["C1,2"]
local ui=pl.PlayerGui.BeeSwormUI.ActivatePrompt
check("hive",pl:GetAttribute("HiveName"),"rim",slot.Cell.Transparency,"next",h.Cells["C1,1"].Cell.Transparency,"billboard",h.Platform.ClaimHiveCircle:FindFirstChild("BSSOwnerSign")~=nil,"prompt",ui.Visible,"pollen",pl.CoreStats.Pollen.Value)
pl.CoreStats.Pollen.Changed:Connect(function(v) check("pollen",v) end)
pl.CoreStats.Honey.Changed:Connect(function(v) check("honey",v) end)
for _,pair in {{"Mask","Demon Mask"},{"LeftGuard","Crimson Guard"},{"RightGuard","Cobalt Guard"},{"Belt","Coconut Belt"},{"Backpack","Coconut Canister"},{"Boots","Gummy Boots"},{"Collector","Honey Hammer"},{"Collector","Tide Popper"}} do
	check("Gear",pair[2],rem.BeeSwormAdmin:InvokeServer("GiveGear",{Target="me",Category=pair[1],Name=pair[2],Equip=true}))
end
task.wait(1)
pose()
check("speed",rem.BeeSwormAdmin:InvokeServer("SetWalkSpeed",{Target="me",Speed=48}))
task.wait(.5)
check("WalkSpeed",ch.Humanoid.WalkSpeed)
check("Ability",rem.BeeSwormAdmin:InvokeServer("SpawnTokens",{Target="me",Kind="Ability",Name="Blue Boost",Field="Sunflower Field",Count=1}))
check("Item",rem.BeeSwormAdmin:InvokeServer("GiveCollectable",{Target="me",Name="BlueExtract",Count=2}))
local cam=workspace.CurrentCamera
cam.CameraType=Enum.CameraType.Scriptable
cam.CFrame=CFrame.lookAt(root.Position+Vector3.new(9,5,-22),root.Position+Vector3.new(0,4,0))
check("press E")