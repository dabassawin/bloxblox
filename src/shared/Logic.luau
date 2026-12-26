--!strict
-- Pure game math used on both sides. One set of tables drives UI and server rolls.
local C = require(script.Parent.Config)
local L = {}
export type Catch = {id:number, species:number, size:number, mutation:number, caughtAt:number}
export type Quest = {mission:number, progress:number, claimed:boolean}
export type Profile = {
	version:number, cash:number, level:number, xp:number, clock:number, claw:number, slots:number,
	drops:number, bestYears:number, creatures:{Catch}, display:{number}, index:{[string]:boolean},
	day:number, quests:{Quest}, firstPerfect:boolean, bonusPaid:boolean, lastSeen:number, language:string,
	audio:boolean, reduced:boolean, auto:boolean,
}

function L.format(x:number): string
	local suffixes = {"","K","M","B","T","Qa","Qi"}
	local digit = 1
	while math.abs(x) >= 999.995 and digit < #suffixes do x /= 1000 digit += 1 end
	local str = string.format(if math.abs(x) >= 100 then "%.0f" elseif math.abs(x) >= 10 then "%.1f" else "%.2f",x)
	return (str:gsub("(%..-)0+$","%1"):gsub("%.$","")) .. suffixes[digit]
end

function L.comma(x:number):string
	local s = string.format("%.0f",x)
	return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end

function L.power(level:number):number
	return C.StartPower+C.PowerStep*level
end
function L.xp(level:number):number return math.ceil(80*1.4^level) end
function L.era(power:number):number
	for i=#C.Eras,2,-1 do if power >= C.Eras[i].gate then return i end end
	return 1
end
function L.fraction(i:number, power:number):number
	local lo, hi = C.Eras[i].gate, if i<#C.Eras then C.Eras[i+1].gate else C.NextGate
	return math.clamp((power-lo)/(hi-lo),0,1)
end
function L.years(power:number):number
	local i = L.era(power)
	local a = C.Eras[i].years
	local b = if i<#C.Eras then C.Eras[i+1].years else C.NextYears
	return math.round(a*(b/a)^L.fraction(i,power))
end
function L.meter(t:number):number
	return 1-math.abs((math.max(0,t)/C.MeterPeriod % 1)*2-1)
end
function L.grade(t:number):number
	local v = L.meter(t)
	for i,g in C.Grades do if v>=g.at then return i end end
	return #C.Grades
end
function L.unlocked(level:number,destination:any):boolean
	return typeof(destination)=="number" and destination>=1 and destination<=L.era(L.power(level)) and destination%1==0
end
function L.tripPower(level:number,destination:number?):number
	local total=L.power(level)
	-- A return trip tops out just before the next gate. Normal drops use full power.
	if destination and L.unlocked(level,destination) and destination<L.era(total) then
		return C.Eras[destination+1].gate-1
	end
	return total
end
function L.depth(level:number, claw:number, drops:number, grade:number, destination:number?):(number,number,number,number)
	local maxPower = L.tripPower(level,destination)
	local era = L.era(maxPower)
	-- Unlocks are permanent. A late tap only affects excess power.
	local power = math.max(C.Eras[era].gate,maxPower*C.Grades[grade].power)
	local luck = C.Claws[claw].luck*(1+.5*L.fraction(era,power))*C.Grades[grade].luck
	if drops < 2 then luck *= C.StartLuck end
	return era, L.years(power), luck, power
end

function L.storm(now:number):(boolean,number)
	local s = now % C.StormPeriod
	return s < C.StormLength, math.ceil((if s<C.StormLength then C.StormLength else C.StormPeriod)-s)
end
function L.odds(luck:number):{number}
	local p:{number} = {}
	local left = 1
	for i=#C.Rarity,2,-1 do
		p[i] = left*math.min(.5,luck/C.Rarity[i].base)
		left -= p[i]
	end
	p[1] = left
	return p
end
function L.mutationOdds(storm:boolean):{number}
	local p:{number} = {}
	local special = if storm then C.Mutations[5].chance else 0
	for i=1,4 do p[i]=C.Mutations[i].chance*(1-special) end
	if storm then p[5]=special end
	return p
end
function L.sizeOdds():{number}
	local p:{number} = {}
	for i,r in C.Sizes do p[i] = r.chance end
	return p
end
-- Largest remainders prevent a misleading 99.99 / 100.01 total.
function L.basisPoints(weights:{number}):{number}
	local n:{number}, tail:{number} = {}, {}
	local extra = 10000
	for i,p in weights do n[i]=math.floor(p*10000) tail[i]=p*10000-n[i] extra-=n[i] end
	for _=1,extra do
		local best=1
		for k=2,#tail do if tail[k]>tail[best] then best=k end end
		n[best]+=1
		tail[best]=-1
	end
	return n
end

function L.species(id:number):(number,number,number)
	local pos=(id-1)%8+1
	return math.ceil(id/8), pos, C.Ranks[pos]
end
function L.rank(id:number):number return C.Ranks[(id-1)%8+1] end
function L.earn(c:Catch):number
	local era,_,r = L.species(c.species)
	return C.Eras[era].base*C.Rarity[r].income*C.Sizes[c.size].income*C.Mutations[c.mutation].income
end
function L.sets(index:{[string]:boolean}):number
	local n=0
	for era=1,#C.Eras do
		local all=true
		for j=1,8 do if not index[tostring((era-1)*8+j)] then all=false break end end
		if all then n+=1 end
	end
	return n
end
function L.lookup(p:Profile):{[number]:Catch}
	local map:{[number]:Catch}={}
	for _,c in p.creatures do map[c.id]=c end
	return map
end
function L.income(p:Profile):number
	local map=L.lookup(p)
	local total=0
	for _,id in p.display do if map[id] then total+=L.earn(map[id]) end end
	return total*(1+.1*L.sets(p.index))
end
local baseOdds=L.odds(1)
function L.oneIn(c:Catch):number
	local storm = L.storm(c.caughtAt)
	local prob = baseOdds[L.rank(c.species)]*C.Sizes[c.size].chance*(L.mutationOdds(storm)[c.mutation] or C.Mutations[c.mutation].chance)
	return math.round(1/prob)
end
local function pick(weights:{number},rng:Random):number
	local n=rng:NextNumber()
	for i,v in weights do
		n-=v
		if n<0 then return i end
	end
	return #weights
end
local sizes=L.sizeOdds()
function L.roll(era:number, luck:number, now:number, id:number, rng:Random):Catch
	local r=pick(L.odds(luck),rng)
	local pos=if r<3 then 2*(r-1)+rng:NextInteger(1,2) else r+2
	local active=L.storm(now)
	return {species=(era-1)*8+pos,size=pick(sizes,rng),mutation=pick(L.mutationOdds(active),rng),caughtAt=now,id=id}
end

-- Each figure crosses center exactly twice, in a known order. The travel
-- distance through the target is constant and rarer figures cross it faster.
function L.offset(t:number,i:number):number
	return (t-(i-.5)+1.5)%3-1.5
end
function L.track(t:number,i:number,rank:number):number
	local d = L.offset(t,i)
	local a = math.abs(d)
	local edge = C.Rarity[rank].window*.5
	if a<=edge then return d*.3/edge end
	return math.sign(d)*(.3+(a-edge)*1.2/(1.5-edge))
end
function L.hit(t:number,ranks:{number}):number?
	if t<0 or t>C.GrabTime then return nil end
	for i,rank in ranks do
		if math.abs(L.offset(t,i))<=C.Rarity[rank].window*.5+.035 then return i end
	end
	return nil
end
function L.sortedIndices(ranks:{number}):{number}
	local a = {1,2,3}
	table.sort(a,function(i,j) return ranks[i]<ranks[j] or ranks[i]==ranks[j] and i<j end)
	return a
end
return L
