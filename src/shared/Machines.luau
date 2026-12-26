--!strict
local C=require(script.Parent.Config)
local G=require(script.Parent.Shape)
local M={}
local f,a,v=CFrame.new,CFrame.Angles,Vector3.new
local n=Enum.Material.Neon
local ink,slate,metal,white,gold,light="212242","46436c","b3dbef","fff4cf","ffb83d","5af9ff"
local pi=math.pi
export type Claw = {model:Model, fingers:{Model}, hinges:{CFrame}}
function M.claw(tier:number):Claw
	local shell=C.Claws[tier].color
	local claw=G.model(nil,C.Claws[tier].name)
	local accent=if tier==7 then "fd76ff" elseif tier==5 then "ff536c" else light
	G.disc(claw,ink,.58,.65,f(0,1.28,0))
	G.disc(claw,gold,.78,.21,f(0,1.09,0))
	G.disc(claw,slate,.9,.23,f(0,.9,0))
	G.disc(claw,accent,.97,.09,f(0,.78,0),n)
	G.ball(claw,shell,v(2.55,1.43,2.55),f(0,.17,0))
	G.disc(claw,ink,2.59,.7,f(0,.03,0))
	G.disc(claw,shell,2.64,.48,f(0,.2,0))
	G.disc(claw,gold,2.72,.14,f(0,.44,0))
	G.disc(claw,shell,2.77,.29,f(0,-.28,0))
	G.disc(claw,ink,2.55,.18,f(0,-.5,0))
	G.disc(claw,accent,2.3,.1,f(0,-.63,0),n)
	G.disc(claw,slate,1.83,.28,f(0,-.72,0))
	G.disc(claw,light,1.32,.09,f(0,-.88,0),n)
	-- Recessed pilot display and twin luminous eyes.
	G.ball(claw,ink,v(1.55,.78,.52),f(0,.055,1.128))
	for _,s in {-1,1} do
		G.ball(claw,accent,v(.19,.38,.13),f(.292*s,.055,1.365),n)
		G.face(claw,gold,.17,.08,f(s*.97,.02,.89))
		G.box(claw,white,v(.35,.079,.08),f(s*.66,.65,.665)*a(-.3,s*.72,0))
		if tier==2 then
			G.wedge(claw,metal,v(.33,.88,.56),f(s*.94,.73,0)*a(0,0,-s*.34))
		elseif tier==3 then
			G.disc(claw,slate,.48,.96,f(s*.94,.72,0))
			G.disc(claw,shell,.54,.18,f(s*.94,1.14,0))
		elseif tier==4 then
			G.box(claw,shell,v(.42,1.03,.43),f(s*1.05,.78,0)*a(0,0,-s*.37))
			G.box(claw,metal,v(.43,.35,.45),f(s*1.3,1.4,0)*a(0,0,-s*.37))
		elseif tier>=5 then
			for j=0,tier-5 do
				G.wedge(claw,if j%2==0 then shell else accent,v(.22,.66+(.22*j),.5),f(s*(1+j*.23),.84+j*.16,0)*a(0,0,-s*(.55+j*.13)),if j==0 then nil else n)
			end
		end
	end
	if tier>=6 then G.ring(claw,accent,1.74,.088,.078,24,f(0,1.3,0),n,.84) end
	local fingers:{Model},hinges:{CFrame}={},{}
	for i,theta in {0,pi,pi/2} do
		local pivot=a(0,theta,0)*f(.86,-.59,0)
		local finger=G.model(claw,"Talon",pivot)
		local p=pivot.Position
		local mid=pivot:PointToWorldSpace(v(1.18,-1.07,0))
		local edge=pivot:PointToWorldSpace(v(.8,-2.16,0))
		local tip=pivot:PointToWorldSpace(v(.34,-2.55,0))
		G.bar(finger,ink,.47,.52,p,mid)
		G.bar(finger,shell,.494,.34,p,mid)
		G.bar(finger,ink,.48,.46,mid,edge)
		G.bar(finger,metal,.506,.31,mid,edge)
		G.bar(finger,ink,.41,.32,edge,tip)
		G.bar(finger,white,.43,.2,edge,tip)
		G.ball(finger,ink,v(.35,.32,.4),f(tip))
		for _,point in {pivot,pivot*f(1.18,-1.07,0)} do
			G.face(finger,ink,.64,.56,point)
			G.face(finger,gold,.43,.59,point)
			G.face(finger,slate,.22,.62,point)
		end
		table.insert(fingers,finger)
		table.insert(hinges,pivot)
	end
	return {model=claw,fingers=fingers,hinges=hinges}
end
function M.pose(claw:Claw,cf:CFrame,closed:number)
	claw.model:PivotTo(cf)
	for i,part in claw.fingers do part:PivotTo(cf*claw.hinges[i]*a(0,0,-.38*closed)) end
end

function M.clock(tier:number):Model
	local color=C.Clocks[tier].color
	local m=G.model(nil,C.Clocks[tier].name)
	G.disc(m,ink,4,.42,f(0,.21,0))
	G.disc(m,color,3.7,.33,f(0,.56,0))
	G.box(m,slate,v(2.18,2.7,1.25),f(0,1.8,0))
	G.face(m,ink,4.1,1.15,f(0,3.2,0))
	G.face(m,color,4,1.25,f(0,3.2,.075))
	G.face(m,gold,3.7,.19,f(0,3.2,.71))
	G.face(m,ink,3.41,.19,f(0,3.2,.82))
	G.face(m,white,3.14,.11,f(0,3.2,.93))
	for j=1,12 do
		G.box(m,if j%3==0 then ink else slate,v(.12,if j%3==0 then .37 else .19,.09),f(0,3.2,1)*a(0,0,j*pi/6)*f(0,1.29,0))
	end
	G.box(m,ink,v(.19,.94,.09),f(0,3.2,1.06)*a(0,0,.92)*f(0,.41,0))
	G.box(m,"ed5867",v(.12,1.34,.11),f(0,3.2,1.12)*a(0,0,-.51)*f(0,.52,0))
	G.face(m,gold,.42,.22,f(0,3.2,1.14))
	G.face(m,ink,.21,.23,f(0,3.2,1.17))
	G.disc(m,ink,.51,.62,f(0,5.39,0))
	G.disc(m,color,1,.29,f(0,5.7,0))
	for _,s in {-1,1} do
		G.disc(m,metal,.36,.66,f(s*1.22,.9,0))
		if tier<3 then
			G.face(m,color,1.05,.29,f(s*.39,6.12,0))
			G.face(m,ink,.53,.31,f(s*.39,6.12,0))
		elseif tier==3 or tier==5 then
			G.box(m,color,v(2.88,.56,2.3),f(1.12*s,5.62,0)*a(0,0,-s*.46))
			G.box(m,gold,v(.4,3.4,1.4),f(2*s,2.62,0))
			if tier==5 then G.wedge(m,slate,v(.86,2,1),f(s*1.84,5.8,0)*a(0,s*pi/2,0)) end
		elseif tier==4 or tier==6 then
			G.disc(m,slate,.88,3.95,f(s*2,2.9,0))
			G.disc(m,color,1,2.9,f(s*2,3,0),if tier==4 then n else nil)
			G.disc(m,gold,1.12,.33,f(s*2,5,0))
			G.ball(m,if tier==4 then light else white,v(.54,.54,.54),f(s*2.1,5.63,0))
		else
			for k=1,3 do
				G.box(m,if k==2 then gold else color,v(2,.55,.46),f(s*(2.9-k*.25),5.21-k*.66,0)*a(0,0,s*.42))
			end
			G.box(m,color,v(.82,.82,.7),f(0,6.2,0)*a(0,0,pi/4),n)
		end
	end
	return m
end
return M
