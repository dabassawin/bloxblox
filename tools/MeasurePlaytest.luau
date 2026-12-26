-- Paste once into Studio's Client Command Bar in Play, before the first drop.
-- Local and temporary. Press Stop to discard the readings and disconnect.
local Run=game:GetService("RunService")
assert(Run:IsStudio() and Run:IsRunning() and Run:IsClient(), "Choose Client during a Studio Play test")
local gui=game.Players.LocalPlayer.PlayerGui
local screen=gui:FindFirstChild("ClawThroughTime")
assert(screen and not screen.Canvas:FindFirstChild("Loading"), "Wait for the plaza to load")
local canvas=screen.Canvas
assert(not canvas.DropStage.Visible, "Start in the plaza")
assert(not screen:FindFirstChild("PlaytestMeasures"), "This play session already has an observer")
local Shared=game.ReplicatedStorage.CTT
local L=require(Shared.Logic)
local C=require(Shared.Config)
local report=Instance.new("Folder")
report.Name="PlaytestMeasures"
report.Parent=screen
local connections={}
local inputs={}
local function watch(event,callback)
	table.insert(connections,event:Connect(callback))
end
local function update(key,value)
	if type(value)=="number" then value=math.round(value*100)/100 end
	report:SetAttribute(key,value)
end
local start=os.clock()
local function milestone(key,t)
	if report:GetAttribute(key)~=nil then return end
	update(key,t-start)
	print(string.format("[CTT Playtest] %s  %.2fs since start",key,t-start))
end
local current,press,previousPower=nil,nil,nil
local rounds,hits,manual=0,0,0
local function markPress()
	if not current and not canvas.Panels.Visible then press=os.clock() end
end
local function observeButton(b)
	if (b.Name~="Drop" and b.Name~="Guide") or not b:IsA("TextButton") then return end
	if inputs[b.Name] then inputs[b.Name]:Disconnect() end
	inputs[b.Name]=b.Activated:Connect(markPress)
end
for _,b in canvas.PlazaHUD:GetChildren() do observeButton(b) end
watch(canvas.PlazaHUD.ChildAdded,observeButton)
watch(gui.MuseumControls.Claw.Pressed,markPress)
watch(Shared.Channel.OnClientEvent,function(kind,a,b,auto)
	local t=os.clock()
	if kind=="pulse" or kind=="state" then
		local power=L.power(a.level)
		if previousPower then
			for i=2,#C.Eras do
				local era=C.Eras[i]
				if previousPower<era.gate and power>=era.gate then
					milestone("Power"..era.gate,t)
				end
			end
		else
			update("StartingPower",power)
		end
		previousPower=power
		if a.winding then milestone("Winding",t) end
	elseif kind=="meter" then
		local timed=not auto and press and t-press<1
		current={id=a,start=if timed then press else t,source=if timed then "input" else "meter",
			auto=auto,frames=0,seconds=0,slow=0,longest=0}
		press=nil
		milestone("FirstMeter",t)
	elseif current then
		if kind=="fall" then
			current.era=a.era
			current.grade=a.grade
		elseif kind=="caught" then
			current.hit=b
		elseif kind=="reveal" then
			current.ready=true
		elseif kind=="done" and a==current.id then
			local q=current
			current=nil
			rounds+=1
			if not q.auto then
				manual+=1
				if q.hit then hits+=1 end
			end
			local fps=q.frames/math.max(.001,q.seconds)
			update("Completed",rounds)
			update("ManualHits",hits)
			update("ManualDrops",manual)
			update("LastMeanFPS",fps)
			update("LastLongestFrameMs",1000*q.longest)
			update("LastFramesOver33ms",q.slow)
			update("LastCycleSeconds",t-q.start)
			local mode=if q.auto then "auto" elseif q.hit then "hit" else "rescue"
			print(string.format("[CTT Playtest] #%d  %s  %s  %s  %.2fs cycle  %.1f FPS mean  %.1fms max frame  %d frames over 33.3ms",
				rounds,C.Eras[q.era].name,C.Grades[q.grade].name,mode,t-q.start,fps,1000*q.longest,q.slow))
		end
	end
end)
watch(Run.PreRender,function(dt)
	local q=current
	if not q then return end
	q.frames+=1
	q.seconds+=dt
	q.longest=math.max(q.longest,dt)
	if dt>1/30 then q.slow+=1 end
	if q.ready and not q.shown then
		local card=canvas.DropStage:FindFirstChild("Result")
		if card and card.Visible then
			q.shown=true
			local t=os.clock()
			if rounds==0 then
				update("FirstRevealSeconds",t-q.start)
				update("FirstRevealOrigin",q.source)
			end
			update("LastRevealSeconds",t-q.start)
			milestone("FirstResult",t)
			milestone("ResultEra"..q.era,t)
			print(string.format("[CTT Playtest] #%d  %s to visible result  %.2fs",rounds+1,q.source,t-q.start))
		end
	end
end)
report.Destroying:Once(function()
	for _,c in connections do c:Disconnect() end
	for _,c in inputs do c:Disconnect() end
end)
print("[CTT Playtest] Timer started. Start playing now.")
return "Watching this Studio client only"
