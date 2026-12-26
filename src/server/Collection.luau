--!strict
-- Profile operations never yield. All public actions resolve against owned IDs.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("CTT")
local C=require(Shared.Config)
local L=require(Shared.Logic)
type Profile=L.Profile
type Catch=L.Catch
local B={}

function B.resetDaily(p:Profile,now:number):boolean
	local day=math.floor(now/86400)
	if p.day==day then return false end
	p.day=day
	p.quests={}
	for i=0,2 do
		table.insert(p.quests,{mission=(day+2*i)%#C.Missions+1,progress=0,claimed=false})
	end
	return true
end
function B.new(now:number):Profile
	local p:Profile={
		version=C.Version,cash=0,level=0,xp=0,clock=1,claw=1,slots=C.StartPlinths,
		drops=0,bestYears=0,creatures={},display={},index={},day=-1,quests={},
		firstPerfect=false,bonusPaid=false,lastSeen=now,language="",audio=true,reduced=false,auto=false,
	}
	B.resetDaily(p,now)
	return p
end
function B.resume(p:Profile, now:number):number
	assert(p.version==C.Version and type(p.creatures)=="table" and type(p.display)=="table","Invalid or newer profile")
	B.resetDaily(p,now)
	local offline=L.income(p)*.5*math.clamp(now-p.lastSeen,0,C.OfflineCap)
	p.cash+=offline
	p.lastSeen=now
	return offline
end
function B.credit(p:Profile,mission:number)
	for _,q in p.quests do
		if q.mission==mission then q.progress=math.min(q.progress+1,C.Missions[mission].goal) end
	end
end
function B.claim(p:Profile,index:number):number
	local q=p.quests[index]
	if not q or q.claimed or q.progress<C.Missions[q.mission].goal then return 0 end
	local amount=L.income(p)*600
	if amount<=0 then return 0 end
	q.claimed=true
	p.cash+=amount
	return amount
end
function B.wind(p:Profile,boost:boolean)
	if p.level<C.MaxLevel then
		p.xp+=C.Clocks[p.clock].xp*(if boost then 2 else 1)
		while p.level<C.MaxLevel and p.xp>=L.xp(p.level) do
			p.xp-=L.xp(p.level)
			p.level+=1
		end
		if p.level==C.MaxLevel then p.xp=0 end
	end
	B.credit(p,3)
end
function B.buy(p:Profile,kind:string,tier:number):string
	local cost:number
	if kind=="clock" and tier==p.clock+1 and C.Clocks[tier] then
		cost=C.Clocks[tier].price
	elseif kind=="claw" and tier==p.claw+1 and C.Claws[tier] then
		cost=C.Claws[tier].price
	elseif kind=="slots" and tier==p.slots+1 and C.PlinthCost[tier-C.StartPlinths] then
		cost=C.PlinthCost[tier-C.StartPlinths]
	else return "inOrder" end
	if p.cash<cost then return "moreCash" end
	p.cash-=cost
	if kind=="clock" then p.clock=tier elseif kind=="claw" then p.claw=tier else p.slots=tier end
	return "bought"
end
function B.best(p:Profile)
	local ordered=table.clone(p.creatures)
	table.sort(ordered,function(a:Catch,b:Catch)
		local va,vb=L.earn(a),L.earn(b)
		return va>vb or va==vb and a.id<b.id
	end)
	p.display={}
	for i=1,math.min(p.slots,#ordered) do p.display[i]=ordered[i].id end
end
function B.display(p:Profile,id:number,slot:number):string
	if not L.lookup(p)[id] then return "missing" end
	local at=table.find(p.display,id)
	if slot==0 then
		if not at then return "missing" end
		if #p.creatures-#p.display>=C.Storage then return "full" end
		table.remove(p.display,at)
	elseif slot>=1 and slot<=p.slots and slot<=#p.display+1 then
		if at then
			if not p.display[slot] then return "missing" end
			p.display[at]=p.display[slot]
		end
		p.display[slot]=id
	else return "missing" end
	return "placed"
end
function B.sell(p:Profile,id:number):number
	if table.find(p.display,id) then return 0 end
	for i,c in p.creatures do
		if c.id==id then
			local amount=L.earn(c)*60
			table.remove(p.creatures,i)
			p.cash+=amount
			return amount
		end
	end
	return 0
end
function B.full(p:Profile):boolean
	return #p.creatures-#p.display>=C.Storage and #p.display>=p.slots
end
function B.add(p:Profile,c:Catch,years:number,perfect:boolean,hit:boolean):(boolean,number)
	assert(not B.full(p) and c.id==p.drops+1)
	p.drops+=1
	p.bestYears=math.max(p.bestYears,years)
	local key=tostring(c.species)
	local fresh=not p.index[key]
	p.index[key]=true
	table.insert(p.creatures,c)
	if #p.display<p.slots then table.insert(p.display,c.id) end
	B.credit(p,4)
	if hit then B.credit(p,6) end
	if L.rank(c.species)>=4 then B.credit(p,2) end
	if perfect then p.firstPerfect=true B.credit(p,1) end
	local bonus=0
	if p.firstPerfect and not p.bonusPaid and p.drops>=2 and p.level>=6 then
		bonus=L.income(p)*600
		if bonus>0 then p.bonusPaid=true p.cash+=bonus end
	end
	return fresh,bonus
end
return B
