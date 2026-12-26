-- Offline Studio check for the in-game collection guide.
-- Uses the same Logic module as Rounds and Menus. No player, inventory or settings changes.
local run=game:GetService("RunService")
assert(run:IsStudio() and not run:IsRunning(),"Run in Edit with CTT open")
local shared=game.ReplicatedStorage.CTT
local L=require(shared.Logic)
local C=require(shared.Config)
local rng=Random.new(44281)
local checks={}
local variants={1,3,7,10}
local n=250000
local seen={}
local function check(label,actual,expected,total)
	local basis=L.basisPoints(expected)
	local sum,points,worst=0,0,0
	for i,p in expected do
		local count=actual[i] or 0
		local deviation=math.abs(count-total*p)/math.sqrt(math.max(1,total*p*(1-p)))
		assert(deviation<5,("Mismatch in %s row %d"):format(label,i))
		assert(math.abs(basis[i]/10000-p)<.000100001,label)
		worst=math.max(worst,deviation)
		points+=basis[i]
		sum+=count
	end
	assert(sum==total and points==10000,"Invalid total for "..label)
	table.insert(checks,("%s %.2f"):format(label,worst))
end
for _,luck in variants do
	local rarities,sizes,regular,storm={},{},{},{}
	for i=1,n do
		local during=i%2==0
		local era=(i-1)%#C.Eras+1
		local pet=L.roll(era,luck,if during then 1 else C.StormLength+1,i,rng)
		local found,_,rank=L.species(pet.species)
		assert(found==era and pet.id==i)
		seen[pet.species]=true
		rarities[rank]=(rarities[rank] or 0)+1
		sizes[pet.size]=(sizes[pet.size] or 0)+1
		local mutations=if during then storm else regular
		mutations[pet.mutation]=(mutations[pet.mutation] or 0)+1
		if i%4000==0 then task.wait() end
	end
	check("Rarity x"..luck,rarities,L.odds(luck),n)
	check("Size",sizes,L.sizeOdds(),n)
	check("Classic",regular,L.mutationOdds(false),n/2)
	check("Storm",storm,L.mutationOdds(true),n/2)
end
for id=1,#C.Eras*8 do assert(seen[id],"Missing species "..id) end
local summary=string.format("PASS %d samples, %d species, %d complete percent tables. Max deviations in standard errors by table  %s",#variants*n,#C.Eras*8,#checks,table.concat(checks,", "))
print(summary)
return summary
