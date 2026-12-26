--!strict
-- Optional Studio Command Bar check. Use Edit mode with the local place open.
-- Creates only temporary unparented models and a test profile in memory.
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Run in Studio Edit mode")
local root=game:GetService("ReplicatedStorage"):FindFirstChild("CTT")
local server=game:GetService("ServerScriptService"):FindFirstChild("CTTServer")
local client=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("CTTClient")
assert(root and server and client,"Open CTT.rbxl first")
local function loadModule(parent:Instance,name:string):any
	local src=parent:FindFirstChild(name)
	assert(src and src:IsA("ModuleScript"),"Missing "..name)
	return require(src)
end
local C=loadModule(root,"Config")
local L=loadModule(root,"Logic")
local species=loadModule(root,"Species")
local machines=loadModule(root,"Machines")
local sets=loadModule(client,"Set")
local collection=loadModule(server,"Collection")
local rounds=loadModule(server,"Rounds")
for _,name in {"UI","Hud","Museum","Drop","Menus","Soundscape"} do loadModule(client,name) end
local harbor=workspace:FindFirstChild("TimeHarbor")
assert(harbor and harbor:GetAttribute("Builder")=="CTT","Time Harbor has not been built in Edit mode")
for i=1,C.Seats do assert(harbor:FindFirstChild("Gallery"..i)) end
local models=0
local function verify(model:Model)
	assert(model.Parent==nil and #model:GetChildren()>0,model.Name)
	local cf,bb=model:GetBoundingBox()
	assert(cf.X==cf.X and bb.X>0 and bb.Y>0 and bb.Z>0,model.Name)
	for _,p in model:GetDescendants() do
		if p:IsA("BasePart") then assert(p.Anchored and not p.CanCollide,p:GetFullName()) end
	end
	model:Destroy()
	models+=1
end
for id=1,#C.Eras*8 do
	for mutation=1,#C.Mutations do verify(species.build(id,mutation)) end
	if id%5==0 then task.wait() end
end
for tier=1,#C.Clocks do verify(machines.clock(tier)) end
for tier=1,#C.Claws do
	local claw=machines.claw(tier)
	machines.pose(claw,CFrame.identity,1)
	verify(claw.model)
end
for i=1,#C.Eras do
	local set=sets.scene(i)
	assert(set:FindFirstChild("CaptureRing"))
	verify(set)
end
verify(sets.seal())
verify(sets.tunnel())
for grade=1,#C.Rarity do
	verify(sets.shadow(grade))
	verify(sets.capsule(grade,true))
	verify(sets.capsule(grade,false))
end
local p=collection.new(os.time())
local startingCount=#p.creatures
if startingCount~=0 then
	assert(startingCount==40 and #p.display==12 and L.sets(p.index)==5,"Unexpected playtest profile")
end
for level=0,C.MaxLevel do
	p.level=level
	local active=L.era(L.power(level))
	for i=1,#C.Eras do
		assert(L.unlocked(level,i)==(i<=active))
		if i>active then continue end
		for grade=1,#C.Grades do
			local era,years,luck=L.depth(level,1,2,grade,i)
			assert(era==i and years>=C.Eras[i].years and years<=C.NextYears)
			local points=0
			for _,n in L.basisPoints(L.odds(luck)) do points+=n end
			assert(points==10000)
		end
	end
end
for i=1,#C.Eras do
	local round=rounds.begin(p,i,10,i)
	local fall=rounds.tap(p,round,10.7,10.8,.25,false)
	assert(fall and fall.grade==1 and fall.era==i)
	local clock=fall.at+1.5
	local result=rounds.grab(p,round,clock,clock+.1,.25,false)
	assert(result and result.hit and result.chosen==2)
	assert(L.species(result.creature.species)==i)
	assert(not rounds.grab(p,round,clock,clock+.1,.25,false))
end
assert(#p.creatures==startingCount+#C.Eras and L.income(p)>0)
print("Claw Through Time passed. Checked",models,"models, all era gates, five catches and duplicate input.")
