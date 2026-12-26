--!strict
-- Baked in Edit mode. All transforms are relative to a plot or the central well.
local S=game:GetService("ReplicatedStorage").CTT
local G=require(S.Shape)
local A=require(S.Layout)
local C=require(S.Config)
local Machines=require(S.Machines)
local World={}
local v,f,a=Vector3.new,CFrame.new,CFrame.Angles
local pi=math.pi
local y180=a(0,pi,0)
local glow=Enum.Material.Neon
local ink="28214d"
local plum="59438b"
local purple="7555b7"
local navy="343061"
local cream="fff2ca"
local white="fff9ed"
local gold="ffbc3b"
local ochre="c96821"
local lime="afff70"
local aqua="45f2e5"
local teal="139895"
local rose="ff5085"
local peach="ff8159"
local glass="7aebff"
local booth={"ff6d54","28d6bc","9872ff","ff579a","339bfc","ffc138"}
local deep={"c93859","188181","6345ae","c43074","335dca","e17c1b"}

local function star(m:Model,cf:CFrame,size:number,c:string)
	G.box(m,c,v(size*.66,size*.66,size*.27),cf*a(0,0,pi/4),glow)
	G.box(m,c,v(size*.26,size*1.4,size*.22),cf,glow)
	G.box(m,c,v(size*1.24,size*.23,size*.22),cf,glow)
end
local function dial(m:Model,cf:CFrame,d:number)
	G.face(m,ink,d,.64,cf)
	G.face(m,gold,d*.94,.65,cf*f(0,0,.12))
	G.face(m,ochre,d*.83,.18,cf*f(0,0,.47))
	G.face(m,cream,d*.79,.12,cf*f(0,0,.59))
	for j=1,12 do
		local pos=cf*a(0,0,j*pi/6)*f(0,d*.327,.674)
		G.box(m,if j%3==0 then rose else navy,v(.035*d,(if j%3==0 then .102 else .057)*d,.13),pos)
	end
	G.box(m,ink,v(.062*d,.275*d,.15),cf*a(0,0,pi*.28)*f(0,d*.1,.76))
	G.box(m,"df3455",v(.042*d,.35*d,.16),cf*a(0,0,-pi*.31)*f(0,d*.132,.84))
	G.face(m,ink,d*.14,.23,cf*f(0,0,.92))
	G.face(m,gold,d*.087,.24,cf*f(0,0,.97))
end
local function gear(m:Model,cf:CFrame,d:number,c:string)
	G.face(m,ochre,d,.58,cf)
	G.face(m,c,d,.49,cf*f(0,0,.13))
	for j=1,8 do
		G.box(m,c,v(d*.2,d*.22,.58),cf*a(0,0,j*pi/4)*f(0,d*.529,0))
	end
	G.face(m,navy,d*.68,.16,cf*f(0,0,.36))
	G.face(m,gold,d*.31,.19,cf*f(0,0,.48))
end

local function floorIsland(m:Model)
	-- Carved layers visible from the edge of the floating island.
	G.disc(m,ink,96,5.8,f(0,-4.7,0))
	G.disc(m,purple,100,.9,f(0,-3.31,0))
	G.disc(m,aqua,100.3,.32,f(0,-2.78,0),glow)
	G.disc(m,navy,100.8,1.44,f(0,-1.91,0))
	G.disc(m,gold,101,.39,f(0,-1.04,0))
	G.disc(m,"e4b184",100,.85,f(0,-.45,0),nil,true)
	G.disc(m,"fcdba4",98,.3,f(0,-.15,0))
	G.disc(m,"b4816c",76,.12,f(0,-.035,0))
	G.disc(m,"fff1c4",75,.16,f(0,-.04,0))
	G.disc(m,"eab87e",68,.14,f(0,-.016,0))
	G.disc(m,"fddda1",67,.16,f(0,-.01,0))
	G.disc(m,"d7a076",47,.13,f(0,.02,0))
	G.disc(m,cream,46,.17,f(0,.024,0))
	G.disc(m,"f2bd71",39,.16,f(0,.05,0))
	G.disc(m,navy,38,.17,f(0,.061,0))
	G.ring(m,"e8b16a",30,.25,.045,60,f(0,.078,0),nil,.94)
	for i=0,59 do
		local major=i%5==0
		local cf=a(0,i*pi/30,0)
		G.box(m,if major then ochre else "de9557",v(if major then .83 else .24,.075,if major then 2.3 else 1.19),cf*f(0,.099,31.71))
		if major then
			G.box(m,cream,v(1.2,.12,1.2),cf*f(0,.1,29.1)*a(0,pi/4,0))
			G.box(m,"bc6844",v(.72,.14,.72),cf*f(0,.11,29.1)*a(0,pi/4,0))
		end
	end
	for i=1,6 do
		local cf=a(0,(i-1)*pi/3,0)
		for j=1,3 do
			for _,s in {-1,1} do
				G.box(m,if j==1 then "e28a4f" else "fff3c9",v(2.07,.06,.57),cf*f(.85*s,.147,23.3+j*1.48)*a(0,-s*.52,0))
			end
		end
		local middle=cf*a(0,pi/6,0)
		G.box(m,ink,v(11.62,2.3,1.24),middle*f(0,.89,49.1),nil,true)
		G.box(m,gold,v(11.92,.38,1.49),middle*f(0,2.17,49.1))
		for _,s in {-1,1} do
			G.disc(m,navy,1.42,3.62,middle*f(s*5.2,1.65,49),nil,true)
			G.disc(m,gold,1.59,.61,middle*f(s*5.2,3.52,49))
			G.ball(m,"fff192",v(1.58,1.58,1.58),middle*f(s*5.2,4.5,49),glow)
		end
	end
end

local function well(m:Model)
	for j,row in {
		{36.7,.54,.34,ink},{35.8,.7,.66,purple},{35.9,.22,1.07,"482888"},{35.35,.69,1.45,navy},
		{35.7,.29,1.91,gold},{34.4,.59,2.24,ochre},{34.9,.25,2.62,gold},{33.6,.24,2.78,cream},
		{32.4,.24,2.91,ink},{30.3,.25,3.05,"6141ac"},{29.9,.22,3.19,aqua},{29.1,.21,3.33,ink}
	} do
		local r:any=row
		G.disc(m,r[4],r[1],r[2],f(0,r[3],0),if j==11 then glow else nil,j<=8)
	end
	local swirl=G.model(m,"TimeVortex")
	for j=0,10 do
		G.disc(swirl,({"4726a4","5633ca","4926b5","603bdb","472baf","6c38e5","673af3","4e26de","562eea","7863ff","baf5ff"})[j+1],27.7-2.47*j,.18,f(0,3.43+j*.028,0),if j>8 then glow else nil)
	end
	for i=1,58 do
		local r=2+10.6*i/58
		local cf=a(0,i*.34,0)*f(0,3.87,r)
		G.box(swirl,if i%3==0 then "fff5be" else "77eeff",v(.1+r*.088,.06,.19),cf,glow)
	end
	for i=0,35 do
		local cf=a(0,i*pi/18,0)
		G.box(m,if i%3==0 then "ffea60" else aqua,v(if i%3==0 then .81 else .56,.1,if i%3==0 then .93 else .54),cf*f(0,3.075,15.67),glow)
		G.box(m,ink,v(2.1,.67,.26),cf*f(0,1.47,17.61))
		G.box(m,if i%3==0 then "ffe465" else aqua,v(1.6,.32,.18),cf*f(0,1.47,17.79),glow)
	end
	-- Clear collision hoop. The center stays camera-transparent.
	for _,p in G.ring(m,ink,17.31,1.18,7.2,24,f(0,3.6,0)) do p.CanCollide=true p.CanQuery=true p.Transparency=1 p.Name="SafetyGlass" end
	local claw=Machines.claw(1)
	Machines.pose(claw,CFrame.identity,.12)
	claw.model.Name="GrandClaw"
	claw.model:ScaleTo(2.63)
	claw.model:PivotTo(f(0,13.07,0))
	claw.model.Parent=m
	G.disc(m,ink,.97,6,f(0,17.6,0))
	G.disc(m,gold,1.79,.56,f(0,18.63,0))
	G.disc(m,ink,6.65,1.17,f(0,19.6,0))
	G.disc(m,aqua,7.21,.21,f(0,20.14,0),glow)
	G.disc(m,plum,8.42,1,f(0,20.81,0))
	G.disc(m,gold,9.25,.47,f(0,21.39,0))
	G.disc(m,navy,8.6,5.12,f(0,24,0))
	G.disc(m,gold,9.54,.6,f(0,26.67,0))
	G.disc(m,ochre,8.5,.63,f(0,27.2,0))
	G.ball(m,"ff755d",v(8,4.8,8),f(0,27.36,0))
	G.disc(m,gold,2.16,.79,f(0,29.8,0))
	G.ball(m,"fff9a9",v(1.93,1.93,1.93),f(0,30.98,0),glow)
	for i=0,5 do
		local dir=a(0,i*pi/3,0)
		dial(m,dir*f(0,24,4.34),5.3)
		local arm=dir*a(0,pi/6,0)
		G.box(m,gold,v(.52,5.1,.52),arm*f(0,24,4.84))
		star(m,arm*f(0,24,5.17),.83,"fff2a2")
	end
	local orbit=G.model(m,"Orbit")
	G.ring(orbit,gold,10.7,.2,.22,48,f(0,22,0)*a(.12,0,-.18))
	for j=1,6 do
		local cf=f(0,22,0)*a(.12,0,-.18)*a(0,j*pi/3,0)*f(0,0,10.7)
		G.ball(orbit,if j%2==0 then aqua else "ffcf55",v(1.14,1.14,1.14),cf,glow)
	end
	for i=1,12 do
		local cf=a(0,i*pi/6,0)*f(0,6.2+(i%3)*2.87,11.63)*a(0,0,.07*i)
		if i%2==0 then
			star(m,cf,if i%4==0 then 1.02 else .73,"fff584")
		else
			gear(m,cf*a(.23,0,0),if i%3==0 then 2.35 else 1.67,gold)
		end
	end
end

local function tree(m:Model,cf:CFrame,size:number,style:number)
	local s=size
	local bark="984e4d"
	local c=({"54d999","ff92b1","93e858","61dad4"})[style]
	local dark=({"18ac83","e25a84","54b956","259cab"})[style]
	G.disc(m,bark,s*.22,s*1.6,cf*f(0,s*.77,0))
	G.ball(m,dark,v(1,1.04,.94)*s,cf*f(-.29*s,1.27*s,0))
	G.ball(m,c,v(.95,1.04,.94)*s,cf*f(.32*s,1.4*s,0))
	G.ball(m,c,v(1.12,1.29,1.07)*s,cf*f(0,s*1.87,0))
	for j=1,3 do
		local pos=cf*f(0,s*1.74,0)*a(0,1.95*j,0)*f(0,(j-2)*s*.29,.52*s)
		G.ball(m,if j==1 then "ffda54" else white,v(.15,.15,.15)*s,pos)
	end
end
local function windStation(m:Model,seat:number)
	local cf=A.clock(seat)*a(0,pi-.29,0)
	G.disc(m,ink,10.9,.31,cf*f(0,.18,0),nil,true)
	G.disc(m,teal,10.53,.13,cf*f(0,.36,0))
	G.disc(m,aqua,10.23,.12,cf*f(0,.45,0),glow)
	G.disc(m,navy,9.63,.11,cf*f(0,.54,0))
	G.ring(m,"70f5dc",4.21,.5,.09,24,cf*f(0,.61,0),glow,.3)
	G.disc(m,"445184",7.55,.06,cf*f(0,.62,0))
	local stand=cf*f(0,0,-3.53)
	G.disc(m,ink,4.82,.63,stand*f(0,.47,0),nil,true)
	G.disc(m,gold,4.61,.17,stand*f(0,.84,0))
	local device=Machines.clock(1)
	device.Name="BaseClock"
	device:PivotTo(stand*f(0,.92,0))
	device.Parent=m
	local head=stand*f(0,8.81,0)
	G.box(m,ink,v(7.72,1.83,.39),head)
	G.box(m,teal,v(7.77,1.52,.46),head)
	G.sign(m,"WIND",white,6.91,1.43,head*f(0,0,.25),ink)
	G.sign(m,"WIND",white,6.91,1.43,head*y180*f(0,0,.25),ink)
	for _,s in {-1,1} do
		G.ball(m,aqua,v(.42,.42,.42),head*f(s*3.46,0,.17),glow)
		G.disc(m,ink,.68,3,cf*f(4.68*s,1.36,-1.62))
		G.disc(m,gold,.77,.34,cf*f(4.68*s,2.93,-1.62))
		G.ball(m,aqua,v(.87,.87,.87),cf*f(4.68*s,3.36,-1.62),glow)
	end
end
local function kiosk(m:Model,seat:number)
	local cf=A.plot(seat)*f(12,.1,-17.26)*a(0,pi+.27,0)
	G.disc(m,ink,9.4,.3,cf*f(0,.1,0),nil,true)
	G.disc(m,"ff7779",9,.23,cf*f(0,.25,0))
	G.box(m,ink,v(6.8,2.45,3.51),cf*f(0,1.43,0),nil,true)
	G.box(m,peach,v(6.51,2.21,3.55),cf*f(0,1.43,0))
	G.box(m,cream,v(7.62,.58,4.05),cf*f(0,2.85,0))
	G.box(m,ink,v(7.82,.22,4.25),cf*f(0,3.21,0))
	for _,s in {-1,1} do
		G.disc(m,gold,.36,5.1,cf*f(s*3.06,5.02,-.98))
		G.box(m,white,v(.48,1.9,.23),cf*f(s*2.74,1.44,1.73))
		star(m,cf*f(s*1.48,1.52,1.86),.62,"ffe881")
	end
	for k=0,6 do
		local x=(k-3)*1.22
		local c=if k%2==0 then rose else cream
		G.box(m,c,v(1.221,.49,4.7),cf*f(x,7.19,.12)*a(.24,0,0))
		G.ball(m,c,v(1.23,1.42,.72),cf*f(x,6.31,2.28))
	end
	G.box(m,ink,v(6.19,1.92,.57),cf*f(0,8.24,-.62))
	G.box(m,gold,v(6,1.72,.65),cf*f(0,8.24,-.62))
	G.sign(m,"SHOP",white,5.56,1.63,cf*f(0,8.24,-.24),ink)
	-- Ticket robot
	G.ball(m,ink,v(2.47,2.02,1.98),cf*f(0,4.49,0))
	G.disc(m,"ffc340",2.35,.65,cf*f(0,5.09,0))
	G.disc(m,ink,2.72,.18,cf*f(0,4.98,0))
	G.disc(m,rose,1.05,.27,cf*f(0,5.53,0))
	for _,s in {-1,1} do
		G.ball(m,aqua,v(.26,.51,.19),cf*f(.44*s,4.39,.924),glow)
		G.ball(m,gold,v(.82,.71,.89),cf*f(1.1*s,3.61,.78))
	end
end
local function museum(m:Model,seat:number)
	local cf=A.plot(seat)
	local c=booth[seat]
	local dark=deep[seat]
	local function p(x:number,y:number,z:number):CFrame return cf*f(x,y,z) end
	-- A three-tier base and an open gallery with a raised rear row.
	G.box(m,ink,v(41,5.3,28),p(0,-3,1))
	G.box(m,plum,v(42,1.25,29.5),p(0,-2.2,.8))
	G.box(m,c,v(42.32,.48,29.7),p(0,-1.45,.8))
	G.box(m,navy,v(42.14,.84,29.6),p(0,-.85,.8))
	G.box(m,gold,v(42.22,.26,29.7),p(0,-.33,.8))
	G.box(m,cream,v(42,.5,29.5),p(0,.04,.8),nil,true)
	G.box(m,"edbf8a",v(35,.15,23),p(0,.25,.9))
	G.box(m,"fff6d9",v(34,.13,22),p(0,.29,.9))
	G.box(m,navy,v(36.3,1.2,8.3),p(0,.82,8.52),nil,true)
	G.box(m,gold,v(36.36,.28,8.5),p(0,1.16,8.52))
	G.box(m,cream,v(36.5,.19,8.45),p(0,1.36,8.52))
	G.box(m,dark,v(6,.07,18.7),p(0,.365,-5.05))
	G.box(m,c,v(5.55,.06,18.7),p(0,.39,-5.05))
	G.box(m,cream,v(6,.66,1.52),p(0,.63,3.72),nil,true)
	G.box(m,c,v(5.52,.12,1.54),p(0,1.03,3.72))
	G.box(m,c,v(5.52,.12,7.87),p(0,1.51,8.42))
	G.box(m,ink,v(38.2,12.79,1.15),p(0,6.62,13.44),nil,true)
	G.box(m,plum,v(37,10.22,.74),p(0,6.69,12.74))
	G.box(m,navy,v(36.4,9.74,.8),p(0,6.69,12.66))
	for _,s in {-1,1} do
		G.box(m,ink,v(.75,4.36,25.85),p(s*20.53,2,1.56),nil,true)
		G.box(m,c,v(.96,.48,26.11),p(s*20.53,4.21,1.56))
		for k=0,1 do
			local z=12.25-18.41*k
			local at=p(18*s,0,z)
			G.disc(m,ink,3,2.5,at*f(0,1.36,0),nil,true)
			G.disc(m,gold,3.15,.44,at*f(0,2.63,0))
			G.disc(m,cream,2.04,9.5,at*f(0,7.22,0),nil,true)
			G.disc(m,c,2.16,.83,at*f(0,3.21,0))
			G.disc(m,gold,2.35,.39,at*f(0,10.77,0))
			G.disc(m,navy,2.69,.89,at*f(0,11.34,0))
		end
		for k=1,3 do
			local q=p(s*(k*4.31+2.44),7.44,12.1)
			G.box(m,ink,v(3.3,6.47,.31),q)
			G.box(m,dark,v(2.85,6.23,.36),q)
			G.box(m,c,v(2.55,5.88,.39),q)
			G.box(m,cream,v(1.47,1.47,.45),q*a(0,0,pi/4))
			G.box(m,gold,v(.91,.91,.48),q*a(0,0,pi/4))
		end
		-- Front planters
		local q=p(s*17.93,0,-10.3)
		G.disc(m,navy,4.5,1.75,q*f(0,1,0),nil,true)
		G.disc(m,gold,4.65,.32,q*f(0,1.83,0))
		tree(m,q*f(0,1.96,0),3.15,(seat+1)%4+1)
	end
	gear(m,p(0,6.97,11.98)*y180,4.88,gold)
	G.box(m,ink,v(40.23,.95,23.61),p(0,12.11,3.25))
	G.box(m,gold,v(40.81,.45,24.22),p(0,12.76,3.25))
	G.box(m,dark,v(40.5,.82,23.94),p(0,13.32,3.25))
	G.box(m,c,v(39.72,1.29,23.15),p(0,14.12,3.25),nil,true)
	G.box(m,dark,v(36.7,.82,20.31),p(0,15.14,3.25))
	G.box(m,c,v(35.6,.73,19.62),p(0,15.81,3.25))
	for j=-6,6 do
		local col=if j%2==0 then c else cream
		G.box(m,col,v(3.07,1.17,2.1),p(3.07*j,12.97,-8.67)*a(-.39,0,0))
		G.ball(m,col,v(3.1,1.24,.82),p(3.07*j,12.22,-9.48))
	end
	-- Roof cooling vents and the gallery skylight
	G.disc(m,ink,12.36,.56,p(0,16.39,3.4))
	G.disc(m,gold,11.6,.37,p(0,16.8,3.4))
	G.ball(m,"7feaff",v(10.97,5.64,10.97),p(0,16.67,3.4))
	G.disc(m,ink,2.29,.51,p(0,19.54,3.4))
	G.ball(m,"fff494",v(1.66,1.66,1.66),p(0,20.4,3.4),glow)
	for _,s in {-1,1} do
		G.box(m,dark,v(5,.21,9),p(s*11,16.24,3.4))
		for j=-2,2 do G.box(m,c,v(4.8,.41,.83),p(s*11,16.54,3.4+j*1.63)*a(.3,0,0)) end
	end
	local sign=p(0,14.62,-9.73)*y180
	G.box(m,ink,v(23.84,4.86,.73),sign)
	G.box(m,gold,v(23.35,4.45,.81),sign)
	G.box(m,navy,v(22.79,3.97,.87),sign)
	G.sign(m,"MUSEUM",white,15.5,3.66,sign*f(0,0,.51),ink)
	for _,s in {-1,1} do
		G.face(m,dark,2.86,.48,sign*f(s*9.45,0,.37))
		G.sign(m,string.format("%02d",seat),white,2.29,2.16,sign*f(s*9.45,0,.66))
	end
	for i=1,12 do
		local pt=A.plinth(seat,i)
		G.disc(m,navy,4.23,.46,pt*f(0,.26,0))
		G.disc(m,if i<=6 then gold else plum,4.05,.21,pt*f(0,.55,0))
		G.disc(m,if i<=6 then cream else navy,3.81,.24,pt*f(0,.76,0))
	end
end

local function islands(m:Model)
	local random=Random.new(7522)
	for i=1,18 do
		local cf=a(0,(i-.5)*pi/9,0)*f(0,random:NextNumber(-21,23),random:NextNumber(115,183))
		local rad=random:NextNumber(7,18)
		G.disc(m,"655794",rad*2,rad*.37,cf)
		G.disc(m,"4d427b",rad*1.45,rad*.55,cf*f(0,-rad*.38,0))
		G.disc(m,"8395d6",rad*.8,rad*.53,cf*f(0,-rad*.65,0))
		G.disc(m,"51bc9a",rad*2.06,rad*.19,cf*f(0,rad*.24,0))
		G.disc(m,"94e579",rad*2,rad*.08,cf*f(0,rad*.37,0))
		for j=-1,1 do tree(m,cf*f(j*rad*.51,rad*.38,if j==0 then 2 else -2),if j==0 then rad*.67 else rad*.43,((i+j)%4)+1) end
		if i%3==1 then
			local p=cf*f(-.9*rad,1.52*rad,0)*y180*a(.16,.36,.32)
			gear(m,p,rad*.72,gold)
		end
	end
end
local function clouds(m:Model)
	local rng=Random.new(100)
	for i=1,34 do
		local high=i%2==0
		local radius=if high then 210 else rng:NextNumber(78,143)
		local cf=a(0,i*pi/17,0)*f(0,if high then rng:NextNumber(12,63) else rng:NextNumber(-52,-27),radius)
		local size=if high then rng:NextNumber(12,28) else rng:NextNumber(17,27)
		for j=-2,2 do
			local k=(1-math.abs(j)*.19)*size
			local cloud=G.ball(m,if high then "fff1ed" else "eee1ff",v(k*1.62,k,k*1.17),cf*f(j*size*.66,k*.36,rng:NextNumber(-4,4)))
			cloud.CastShadow=false
		end
	end
	for i=1,11 do
		local p=a(0,i*pi/5.5,0)*f(0,rng:NextNumber(28,77),rng:NextNumber(88,174))*y180
		local hue=booth[i%6+1]
		G.ball(m,hue,v(9.4,11,9.4),p)
		G.disc(m,cream,9.5,1.1,p)
		G.disc(m,deep[i%6+1],3.66,1.48,p*f(0,-5.1,0))
		for _,s in {-1,1} do G.box(m,gold,v(.26,3,.25),p*f(1.16*s,-6.57,0)) end
		G.box(m,ink,v(2.84,1.8,2.7),p*f(0,-8.45,0))
		G.box(m,gold,v(3.15,.45,3.1),p*f(0,-7.62,0))
	end
end
local function garden(m:Model)
	for i=0,5 do
		local cf=a(0,(i+.5)*pi/3,0)*f(0,0,39)
		G.disc(m,ink,10.67,1.43,cf*f(0,.61,0),nil,true)
		G.disc(m,gold,10.95,.32,cf*f(0,1.36,0))
		G.disc(m,"46b47a",10.19,.44,cf*f(0,1.68,0))
		tree(m,cf*f(0,1.94,0),4.85,if i%2==0 then 1 else 2)
		for k=0,7 do
			local c=cf*a(0,k*pi/4,0)*f(0,2.01,3.62)
			G.ball(m,if k%2==0 then "36c479" else "a9ee69",v(3.7,2.5,3),c)
			G.ball(m,if k%2==0 then rose else "fff7ad",v(.73,.73,.73),c*f(0,1.16,.32))
		end
	end
end

function World.build():Model
	local old=workspace:FindFirstChild("TimeHarbor")
	assert(not old or old:GetAttribute("Builder")=="CTT","TimeHarbor already exists")
	local keep=game.ServerStorage:FindFirstChild("CTTOriginals") or Instance.new("Folder")
	keep.Name="CTTOriginals" keep.Parent=game.ServerStorage
	for _,key in {"Baseplate","SpawnLocation"} do
		local obj=workspace:FindFirstChild(key)
		if obj and obj:IsA("BasePart") then obj.Parent=keep end
	end
	local world=G.model(workspace,"TimeHarbor_building")
	world:SetAttribute("Builder","CTT")
	local function chunk(name:string,builder:(Model)->())
		local m=G.model(nil,name)
		builder(m)
		m.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
		m.Parent=world
		task.wait()
	end
	chunk("ClockFace",floorIsland)
	chunk("Well",well)
	for i=1,C.Seats do
		chunk("Gallery"..i,function(m) museum(m,i) windStation(m,i) kiosk(m,i) end)
	end
	chunk("Gardens",garden)
	chunk("SkyIslands",islands)
	chunk("Clouds",clouds)
	local spawn=Instance.new("SpawnLocation")
	spawn.Name="Landing"
	spawn.Size=v(5,.22,4)
	spawn.CFrame=f(0,.13,34)
	spawn.Anchored=true spawn.CanCollide=false spawn.Neutral=true spawn.Duration=0 spawn.Transparency=1
	spawn.Parent=world
	if old then old:Destroy() end
	world.Name="TimeHarbor"
	return world
end
return World
