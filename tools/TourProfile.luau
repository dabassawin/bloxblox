-- This block is inserted only into Collection.new in the separate all-eras playtest.
-- It is unreachable outside Studio. There is no client request to construct it.
if game:GetService("RunService"):IsStudio() then
	p.level=C.MaxLevel
	p.clock=#C.Clocks
	p.claw=#C.Claws
	p.slots=C.StartPlinths+#C.PlinthCost
	p.bestYears=C.Eras[#C.Eras].years
	local demoVariants:{[number]:number}={[2]=2,[7]=4,[11]=3,[14]=2,[19]=3,[23]=2,[30]=4,[33]=3,[37]=2}
	for id=1,#C.Eras*8 do
		table.insert(p.creatures,{id=id,species=id,size=if id%10==0 then 3 elseif id%3==0 then 2 else 1,mutation=demoVariants[id] or 1,caughtAt=now})
		p.index[tostring(id)]=true
	end
	p.drops=#p.creatures
	p.display={8,14,23,31,37,40,5,7,16,24,30,39}
end
