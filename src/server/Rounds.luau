--!strict
-- Authority for the three timing phases. Clients only report input times.
local S=game.ReplicatedStorage.CTT
local L=require(S.Logic)
local C=require(S.Config)
local B=require(script.Parent.Collection)
local R={}
local rng=Random.new()
export type Round={
	id:number, phase:string, start:number, auto:boolean, at:number, grade:number, years:number,
	luck:number, era:number, ranks:{number}, options:{L.Catch}, skipAt:number,
}
function R.begin(p:L.Profile,id:number,now:number,destination:number?):Round
	assert(destination==nil or L.unlocked(p.level,destination))
	return {id=id,phase="meter",start=now+.1,auto=p.auto and destination==nil,at=0,grade=0,years=0,luck=1,era=destination or L.era(L.power(p.level)),ranks={},options={},skipAt=0}
end
local function verified(t:any,now:number,allowed:number):boolean
	return typeof(t)=="number" and t==t and t>=now-math.clamp(allowed,.18,.7) and t<=now+.08
end

function R.tap(p:L.Profile,r:Round,t:any,now:number,allowed:number,internal:boolean):any
	if r.phase~="meter" or (not internal and (r.auto or not verified(t,now,allowed) or t<r.start-.1 or t>r.start+C.MeterLimit)) then return nil end
	r.grade=if internal then (if r.auto then 3 else 4) else L.grade(t-r.start)
	r.era,r.years,r.luck=L.depth(p.level,p.claw,p.drops,r.grade,r.era)
	r.phase="fall"
	r.at=now+C.Fall
	local epoch=os.time()
	for i=1,3 do
		local c=L.roll(r.era,r.luck,epoch,p.drops+1,rng)
		r.options[i]=c
		r.ranks[i]=L.rank(c.species)
	end
	return {id=r.id,at=r.at,grade=r.grade,years=r.years,era=r.era,luck=r.luck,storm=L.storm(epoch),ranks=r.ranks,auto=r.auto}
end

function R.grab(p:L.Profile,r:Round,t:any,now:number,allowed:number,internal:boolean):any
	if r.phase~="fall" or (not internal and (r.auto or not verified(t,now,allowed) or t<r.at-.035 or t>r.at+C.GrabTime+.05)) then return nil end
	local order=L.sortedIndices(r.ranks)
	local hit=if internal then nil else L.hit(math.clamp(t-r.at,0,C.GrabTime),r.ranks)
	local chosen=if r.auto then order[2] else hit or order[1]
	local c=r.options[chosen]
	local fresh,bonus=B.add(p,c,r.years,r.grade==1,hit~=nil)
	r.phase="saving"
	return {id=r.id,creature=c,chosen=chosen,hit=hit~=nil,fresh=fresh,bonus=bonus,auto=r.auto,oneIn=L.oneIn(c)}
end
function R.reveal(r:Round,fresh:boolean,now:number)
	r.phase="reveal"
	r.at=now+(if r.auto and not fresh then 2.8 else C.Reveal)
	r.skipAt=if fresh then r.at else now+1.1
end
function R.deadline(r:Round):number
	if r.phase=="meter" then return r.start+(if r.auto then .87 else C.MeterLimit+.35) end
	if r.phase=="fall" then
		if r.auto then return r.at+L.sortedIndices(r.ranks)[2]-.5 end
		return r.at+C.GrabTime+.4
	end
	if r.phase=="reveal" then return r.at end
	return math.huge
end
return R
