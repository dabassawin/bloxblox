--!strict
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local S=game:GetService("ReplicatedStorage"):WaitForChild("CTT")
local C=require(S.Config)
local L=require(S.Logic)
local A=require(S.Layout)
local B=require(script.Parent.Collection)
local R=require(script.Parent.Rounds)
local P=require(script.Parent.Profiles)

if not workspace:FindFirstChild("TimeHarbor") then require(script.Parent.Plaza).build() end
local remote=Instance.new("RemoteEvent")
remote.Name="Channel"

type User={
	player:Player,profile:L.Profile,session:any,seat:number,ready:boolean,offline:number,income:number,
	count:number,round:R.Round?,root:BasePart?,fixed:boolean,token:number,refill:number,gear:number,gearUntil:number,
	winding:boolean,turns:number,boost:number,lastMove:number,nextSave:number,saveWarning:boolean,heartbeat:number,
}
local users:{[Player]:User}={}
local seats:{[number]:Player}={}
local joining:{[Player]:boolean}={}
local waiting:{[Player]:boolean}={}
local pendingClose=0
local shuttingDown=false
local function now():number return workspace:GetServerTimeNow() end
local function send(u:User,kind:string,...:any)
	if users[u.player]==u and u.ready then remote:FireClient(u.player,kind,...) end
end
local function sync(u:User)
	u.income=L.income(u.profile)
	send(u,"state",u.profile,{seat=u.seat,offline=u.offline,localOnly=P.localOnly,income=u.income})
	if u.ready then u.offline=0 end
end
local function plot(u:User,viewer:Player?)
	local p=u.profile
	local pieces={}
	local map=L.lookup(p)
	for i,id in p.display do pieces[i]=map[id] end
	local payload={name=u.player.DisplayName,pieces=pieces,slots=p.slots,clock=p.clock,claw=p.claw,uid=u.player.UserId}
	if viewer then remote:FireClient(viewer,"plot",u.seat,payload) else remote:FireAllClients("plot",u.seat,payload) end
end
local function hello(u:User)
	if u.ready and u.round then return end
	u.ready=true
	sync(u)
	for _,v in users do plot(v,u.player) end
end
local function rootOf(player:Player):BasePart?
	local char=player.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function spawnAt(player:Player,char:Model,seat:number)
	local root=char:WaitForChild("HumanoidRootPart",12)
	if not root or player.Character~=char then return end
	char:PivotTo(A.start(seat))
	local u=users[player]
	if u and u.round then
		local part=root::BasePart
		u.root=part
		u.fixed=part.Anchored
		part.Anchored=true
	end
end

local function finish(u:User)
	if u.root and u.root.Parent then u.root.Anchored=u.fixed end
	u.root=nil
	local last=u.round
	u.round=nil
	send(u,"done",if last then last.id else 0)
end

local function close(u:User)
	local pl=u.player
	if users[pl]~=u then return end
	users[pl]=nil
	seats[u.seat]=nil
	remote:FireAllClients("plot",u.seat,false)
	pendingClose+=1
	if not P.save(u.session,true) then warn("CTT could not release a session cleanly") end
	pendingClose-=1
end

local function join(player:Player)
	if joining[player] or users[player] or shuttingDown then return end
	joining[player]=true
	local seat=0
	for i=1,C.Seats do if not seats[i] then seat=i break end end
	if seat==0 then
		joining[player]=nil
		player:Kick("All six museums are occupied. Please join another server.")
		return
	end
	seats[seat]=player
	player.CharacterAdded:Connect(function(char) spawnAt(player,char,seat) end)
	if player.Character then task.spawn(spawnAt,player,player.Character,seat) end
	local session=P.open(player.UserId)
	if not session or player.Parent~=Players or shuttingDown then
		if session then P.save(session,true) end
		seats[seat]=nil
		joining[player]=nil
		if not session and player.Parent==Players then player:Kick("Your museum could not load safely. Please rejoin.") end
		return
	end
	local p=session.data
	local u:User={player=player,seat=seat,session=session,profile=p,ready=false,offline=session.offline,income=L.income(p),
		count=0,round=nil,root=nil,fixed=false,token=12,refill=now(),gear=0,gearUntil=0,winding=false,turns=0,
		boost=0,lastMove=0,nextSave=now()+60,saveWarning=false,heartbeat=now()+1}
	users[player]=u
	joining[player]=nil
	plot(u)
	local function connected()
		if not users[player] then return end
		if waiting[player] then waiting[player]=nil hello(u) end
	end
	if player.Presence==Enum.PlayerPresence.Connected then connected() else
		local conn:RBXScriptConnection
		conn=player:GetPropertyChangedSignal("Presence"):Connect(function()
			if player.Presence==Enum.PlayerPresence.Connected then conn:Disconnect() connected() end
		end)
	end
end

local function inRing(u:User):boolean
	if u.round then return false end
	local root=rootOf(u.player)
	if not root then return false end
	local delta=A.clock(u.seat):PointToObjectSpace(root.Position)
	return math.abs(delta.Y)<8 and delta.X^2+delta.Z^2<=C.WindRadius^2
end
local function tickProfile(u:User,t:number)
	local p=u.profile
	if B.resetDaily(p,os.time()) then sync(u) end
	p.cash+=u.income
	local was=u.winding
	u.winding=inRing(u)
	if u.winding then
		u.turns+=1
		B.wind(p,t<u.boost)
		if u.turns%C.GearInterval==0 then
			u.gear+=1
			u.gearUntil=t+3.7
			send(u,"gear",u.gear,u.gearUntil)
		end
	elseif was then
		u.gearUntil=0
	end
	send(u,"pulse",{cash=p.cash,xp=p.xp,level=p.level,winding=u.winding,boost=u.boost,quests=p.quests})
end
local function save(u:User):boolean
	local ok=P.save(u.session)
	if users[u.player]~=u then return false end
	if ok then
		u.nextSave=now()+60
		if u.saveWarning then send(u,"notice","saved") end
		u.saveWarning=false
	else
		u.nextSave=now()+6
		if not u.saveWarning then send(u,"notice","saveError") end
		u.saveWarning=true
		if u.session.lost then u.player:Kick("Lost connection to your museum. Please rejoin.") end
	end
	return ok
end
local function allowed(u:User):number
	return math.clamp(u.player:GetNetworkPing()*2+.15,.20,.65)
end
local function tap(u:User,r:R.Round,t:any,internal:boolean)
	local payload=R.tap(u.profile,r,t,now(),allowed(u),internal)
	if payload then send(u,"fall",payload) end
end
local function grab(u:User,r:R.Round,t:any,internal:boolean)
	local result=R.grab(u.profile,r,t,now(),allowed(u),internal)
	if not result then return end
	u.income=L.income(u.profile)
	send(u,"caught",result.chosen,result.hit)
	-- A leave while the save yields uses the same full profile for release.
	while users[u.player]==u and not save(u) do
		if u.session.lost then return end
		task.wait(5)
	end
	if users[u.player]~=u then return end
	R.reveal(r,result.fresh,now())
	result.ends=r.at
	result.displayed=table.find(u.profile.display,result.creature.id)~=nil
	send(u,"reveal",result)
	sync(u)
	if result.displayed then plot(u) end
	if result.oneIn>=10000 then
		remote:FireAllClients("rare",u.player.DisplayName,result.creature.species,result.oneIn)
	end
end
local function move(u:User,where:string,t:number)
	local char=u.player.Character
	if not char or not rootOf(u.player) or t-u.lastMove<.5 then return end
	local cf=A.start(u.seat)
	if where=="wind" then
		local plotCf=A.plot(u.seat)
		cf=A.clock(u.seat)*CFrame.new(0,3.5,-.35)
		cf=CFrame.lookAt(cf.Position,plotCf:PointToWorldSpace(Vector3.new(-13,3.5,-14)))
	elseif where=="home" then
		cf=A.plot(u.seat)*CFrame.new(0,3.5,-10)*CFrame.Angles(0,math.pi,0)
	elseif where~="well" then return end
	char:PivotTo(cf)
	u.lastMove=t
	send(u,"look",where)
end
local function integer(v:any):boolean
	return typeof(v)=="number" and v>=0 and v<1e12 and v%1==0
end
remote.OnServerEvent:Connect(function(player:Player,kind:any,a:any,b:any)
	if type(kind)~="string" or #kind>16 then return end
	local u=users[player]
	if not u or player.Presence~=Enum.PlayerPresence.Connected then
		if kind=="ready" then waiting[player]=true end
		return
	end
	local t=now()
	u.token=math.min(12,u.token+(t-u.refill)*6)
	u.refill=t
	if u.token<1 then return end
	u.token-=1
	if kind=="ready" then
		if not u.ready then hello(u) end
		return
	end
	if not u.ready then return end
	local p=u.profile
	local r=u.round
	if kind=="auto" and typeof(a)=="boolean" and p.drops>=C.AutoAfter then
		p.auto=a
		sync(u)
		return
	end
	if r then
		if a~=r.id then return end
		if kind=="tap" then tap(u,r,b,false)
		elseif kind=="grab" then grab(u,r,b,false)
		elseif kind=="skip" and r.phase=="reveal" and t>=r.skipAt then finish(u) end
		return
	end
	local changed=false
	local msg:string?=nil
	local amount:number?=nil
	if kind=="drop" then
		if a~=nil and not L.unlocked(p.level,a) then return end
		if B.full(p) then
			p.auto=false
			sync(u)
			send(u,"notice","full")
			return
		end
		if u.saveWarning then send(u,"notice","saveError") return end
		local root=rootOf(player)
		if not root then return end
		u.fixed=root.Anchored
		root.Anchored=true
		u.root=root
		u.winding=false u.gearUntil=0
		u.count+=1
		local round=R.begin(p,u.count,t,a)
		u.round=round
		send(u,"meter",round.id,round.start,round.auto,round.era)
		return
	elseif kind=="move" and typeof(a)=="string" then move(u,a,t) return
	elseif kind=="gear" and a==u.gear and t<u.gearUntil and inRing(u) then
		u.gearUntil=0
		u.boost=t+C.GearDuration+.03
		B.credit(p,5)
		send(u,"boost",u.boost)
		return
	elseif kind=="buy" and typeof(a)=="string" and integer(b) then
		msg=B.buy(p,a,b)
		changed=msg=="bought"
	elseif kind=="best" then
		B.best(p) changed=true msg="bestDone"
	elseif kind=="place" and integer(a) and integer(b) then
		msg=B.display(p,a,b)
		changed=msg=="placed"
	elseif kind=="sell" and integer(a) then
		amount=B.sell(p,a)
		msg=if amount and amount>0 then "sold" else "missing"
	elseif kind=="claim" and integer(a) then
		local quest=p.quests[a]
		if quest and quest.claimed then return end
		amount=B.claim(p,a)
		msg=if amount and amount>0 then "claimed" else "notReady"
	elseif kind=="lang" and (a=="en" or a=="th") then p.language=a
	elseif kind=="audio" and typeof(a)=="boolean" then p.audio=a
	elseif kind=="reduced" and typeof(a)=="boolean" then p.reduced=a
	else return end
	sync(u)
	if changed then plot(u) end
	if msg then send(u,"notice",msg,amount) end
end)

local elapsed=0
RunService.Heartbeat:Connect(function(dt)
	elapsed+=dt
	if elapsed<.04 then return end
	elapsed=0
	local t=now()
	for _,u in users do
		if t>=u.nextSave and not u.session.busy and not (u.round and u.round.phase=="saving") then
			u.nextSave=t+60
			task.spawn(save,u)
		end
		if not u.ready then u.heartbeat=t+1 continue end
		if t>=u.heartbeat then
			u.heartbeat=math.max(u.heartbeat+1,t-1)
			tickProfile(u,t)
		end
		local r=u.round
		if r and t>=R.deadline(r) then
			if r.phase=="meter" then tap(u,r,t,true)
			elseif r.phase=="fall" then task.spawn(grab,u,r,t,true)
			elseif r.phase=="reveal" then finish(u) end
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	waiting[player]=nil
	local u=users[player]
	if u then close(u) end
end)
Players.PlayerAdded:Connect(join)
remote.Parent=S
for _,player in Players:GetPlayers() do task.spawn(join,player) end
game:BindToClose(function()
	shuttingDown=true
	for _,u in table.clone(users) do task.spawn(close,u) end
	local endTime=os.clock()+26
	while (next(users) or next(joining) or pendingClose>0) and os.clock()<endTime do task.wait(.1) end
end)
