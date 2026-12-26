--!strict
local S=game:GetService("ReplicatedStorage").CTT
local C=require(S.Config)
local G=require(S.Shape)
local Set={}
local f,a,v=CFrame.new,CFrame.Angles,Vector3.new
local neon=Enum.Material.Neon
local pi=math.pi
local ink="191535"

-- A reusable shaft with luminous time markers. The camera really travels down it.
function Set.tunnel():Model
	local m=G.model(nil,"Spiral")
	local dark="11112f"
	G.ring(m,dark,15,1,174,20,f(0,64,0))
	G.disc(m,"30266c",32,1,f(0,-18,0))
	for i=0,13 do
		local pose=f(0,140-11*i,0)*a(0,i*.195,0)
		local color=({"38f5ff","8482ff","e559f8","ffb756"})[math.floor(i/3)%4+1]
		G.ring(m,color,13.7,.53,.27,16,pose,neon,.83)
		G.ring(m,"524781",14.2,.28,.26,16,pose*f(0,-1,0),nil,.97)
		for j=1,6 do
			local arm=pose*a(0,j*pi/3,0)
			G.box(m,if j%2==0 then "fff8ac" else color,v(.26,4,.23),arm*f(0,-5,13),neon)
			G.box(m,color,v(.25,.24,2.4),arm*f(0,0,11.9),neon)
		end
		G.box(m,"fff69c",v(1.07,1.07,1.07),pose*f(0,0,-8)*a(pi/4,pi/4,0),neon)
	end
	for i=0,5 do G.disc(m,if i%2==0 then "9fffff" else "626af5",26-4*i,.43,f(0,-14+i*.35,0),neon) end
	return m
end

function Set.shadow(rank:number):Model
	local m=G.model(nil,"Unknown")
	local c=C.Rarity[rank].color
	local body="121027"
	G.ball(m,c,v(2.44,2.36,2.32),f(0,0,-.17),neon)
	G.ball(m,body,v(2.24,2.14,2.29),f(0,0,.14))
	for _,s in {-1,1} do
		G.ball(m,c,v(.72,.93,.6),f(s*.83,.78,-.13)*a(0,0,-s*.53),neon)
		G.ball(m,body,v(.53,.81,.56),f(s*.82,.75,.01)*a(0,0,-s*.53))
		G.ball(m,c,v(.22,.42,.22),f(s*.4,.13,1.18),neon)
		G.ball(m,"fff7e4",v(.09,.13,.09),f(s*.4,.23,1.25),neon)
		G.ball(m,body,v(.59,.36,.72),f(s*.57,-.96,.48))
	end
	G.disc(m,ink,2.6,.07,f(0,-1.34,0))
	G.disc(m,c,2.32,.08,f(0,-1.31,0),neon)
	G.disc(m,body,1.92,.08,f(0,-1.25,0))
	return m
end

function Set.capsule(rank:number,top:boolean):Model
	local c=C.Rarity[rank].color
	local m=G.model(nil,if top then "Crown" else "Cradle")
	local sign=if top then 1 else -1
	local body=if top then "ff6b4a" else "fff4c6"
	G.disc(m,ink,2.61,.16,f(0,.08*sign,0))
	G.disc(m,c,2.65,.1,f(0,.17*sign,0),neon)
	G.disc(m,body,2.54,.59,f(0,.49*sign,0))
	G.disc(m,"ffc751",2.52,.11,f(0,.78*sign,0))
	G.ball(m,body,v(2.48,1.02,2.48),f(0,.78*sign,0))
	if top then
		G.face(m,ink,.97,.22,f(0,.12,1.27))
		G.face(m,"ffcf5d",.73,.26,f(0,.12,1.29))
		G.face(m,c,.49,.27,f(0,.12,1.32),neon)
		G.disc(m,"ffcf5d",.77,.14,f(0,1.27,0))
	end
	return m
end

local function cabinet(m:Model,base:CFrame,shell:string)
	G.box(m,"292055",v(3.35,5.86,2.5),base*f(0,2.93,0))
	for _,d in {-1,1} do
		G.box(m,shell,v(.19,6,2.77),base*f(d*1.71,3,0))
		G.box(m,shell,v(.11,3.09,.08),base*f(d*1.62,1.58,1.39),neon)
	end
	G.box(m,"0e1132",v(2.91,2.1,.23),base*f(0,4,1.28))
	G.box(m,"281854",v(2.48,1.76,.24),base*f(0,4,1.34))
	for _,s in {-1,1} do
		G.box(m,shell,v(.31,.36,.1),base*f(.53*s,4.2,1.47),neon)
		G.box(m,shell,v(.47,.14,.1),base*f(.9*s,3.62,1.47),neon)
	end
	G.box(m,shell,v(1.4,.38,.09),base*f(0,3.81,1.47),neon)
	G.box(m,shell,v(3.49,.46,1.27),base*f(0,2.78,1.63))
	G.disc(m,ink,.14,.68,base*f(-.89,3.19,1.85))
	G.ball(m,"ff455e",v(.48,.48,.48),base*f(-.89,3.55,1.85))
	G.disc(m,"ffda53",.42,.2,base*f(.8,3.07,1.8),neon)
	G.box(m,"f45190",v(3,.56,.23),base*f(0,5.51,1.39),neon)
end

-- Glowing sealed destination behind the last conveyor, only at the depth cap.
function Set.seal():Model
	local m=G.model(nil,"MoltenGate")
	local center=f(0,6.1,-9.7)
	local face=center*a(pi/2,0,0)
	G.face(m,"431e3b",10,.44,center)
	G.ring(m,"55294a",5.3,.73,.68,20,face)
	G.ring(m,"ff7f39",5.31,.23,.87,20,face,neon,.82)
	G.ring(m,"ffc852",4.92,.15,.79,28,face,neon)
	for _,s in {-1,1} do
		G.box(m,"7f394b",v(1.3,4.8,.9),center*f(s*4.93,-3.63,0))
		G.box(m,"ff6528",v(.37,4.2,.12),center*f(s*4.93,-3.63,.49),neon)
	end
	G.ring(m,"ffe174",1.18,.36,.32,16,face*f(0,.5,-1.43))
	G.box(m,"ffac3d",v(3.58,2.33,.53),center*f(0,.31,.7))
	G.face(m,ink,.64,.11,center*f(0,.55,1.01))
	G.box(m,ink,v(.27,.61,.12),center*f(0,.18,1.01))
	return m
end

function Set.scene(i:number):Model
	local era=C.Eras[i]
	local m=G.model(nil,era.name)
	local accent=era.color
	local bg=({"302259","555990","ffc664","4188ab","235b70"})[i]
	local base=({"211943","374775","bd663c","5085a5","337264"})[i]
	local back=({"171537","6276af","e7984e","24517e","247276"})[i]
	local rng=Random.new(48+i)
	G.box(m,back,v(150,80,1),f(0,15,-30))
	G.box(m,base,v(140,1,100),f(0,-.6,0))
	for j=1,46 do
		local s=rng:NextNumber(.09,.37)
		G.box(m,if j%2==0 then accent else "fff5bc",v(s,s,.06),f(rng:NextNumber(-37,37),rng:NextNumber(3,21),-28)*a(0,0,pi/4),neon)
	end
	G.face(m,"ffecc0",10,.6,f(0,10,-27),neon)
	G.face(m,if i==1 then "e665c3" else accent,9.35,.66,f(0,10,-26.96))
	if i==1 then
		for j=1,5 do G.box(m,back,v(10,.15*j,.2),f(0,9-j*.87,-26.45)) end
		for j=-8,8 do G.box(m,"914daa",v(.058,.04,38),f(j*3,-.068,-8),neon) end
		for j=-8,2 do G.box(m,"b249bd",v(58,.04,.061),f(0,-.068,j*3),neon) end
		for _,s in {-1,1} do
			for j=0,3 do
				cabinet(m,f(s*(7.4+j*3.96),0,-8.1+j*1.28)*a(0,-s*.36,0),({"2ed9ef","fc62c4","af6dff","ffb340"})[j+1])
			end
			for k=1,9 do
				local h=rng:NextNumber(4,13)
				local x=s*(3.92+2.31*k)
				G.box(m,bg,v(2.38,h,3),f(x,h/2,-18))
				G.box(m,if k%2==0 then "ff65b5" else accent,v(1.85,.15,.15),f(x,h-.4,-16.4),neon)
				for q=1,3 do G.box(m,"6b52aa",v(.22,1.31,.18),f(x-.85+q*.38,h-1.8,-16.43)) end
			end
		end
	elseif i==2 then
		G.box(m,"594f78",v(49,5,2),f(0,2,-15))
		for j=-10,10 do G.box(m,"918ab1",v(1.23,1.54,2.18),f(j*2.26,4.87,-15)) end
		for _,s in {-1,1} do
			for j=1,3 do
				local p=f(s*(j*6.9+1),0,-15+j*1.6)
				G.disc(m,"7771a5",5,9.8,p*f(0,4.88,0))
				G.disc(m,"bdb5da",5.7,1,p*f(0,9.9,0))
				for k=1,7 do G.disc(m,"5c39ad",5.9-k*.74,.53,p*f(0,10.1+k*.53,0)) end
				G.box(m,"fbba47",v(.13,2.9,.13),p*f(0,14.8,0))
				G.box(m,"fc5775",v(2.15,1.1,.13),p*f(1.07,15.6,0))
				G.box(m,"ffbf60",v(.88,2.4,.22),p*f(0,6.87,2.48),neon)
			end
			G.box(m,"db3b69",v(2,4,.1),f(s*5.4,3,-7.2))
			G.box(m,"ffb438",v(1.03,1.03,.16),f(s*5.4,3,-7.1)*a(0,0,pi/4))
		end
	elseif i==3 then
		for _,s in {-1,1} do
			for j=1,12 do
				local d=(13-j)*1.34
				G.box(m,if j>10 then "ffe87d" else (if j%2==0 then "d88646" else "f1964c"),v(d,1,d),f(s*11,j-.5,-18))
			end
			for j=1,4 do
				local p=f(s*(3.1+j*4.23),0,-11+j*1.7)
				G.disc(m,"ffc770",2.15,8.8,p*f(0,4.4,0))
				for _,h in {1,1.5,7.7,8.25} do G.disc(m,if h%1==0 then "1ca699" else "ffe272",2.37,.36,p*f(0,h,0)) end
				G.box(m,"b55c3c",v(2.95,.61,2.95),p*f(0,8.79,0))
			end
		end
	elseif i==4 then
		for j=1,12 do
			G.box(m,if j%2==0 then "55eadd" else "879dff",v(15,.4,.5),f((j%6-2.5)*8,13+math.cos(j*.9)*2,-20+(j%2))*a(0,0,.19*math.sin(j)),neon).Transparency=.46
		end
		for _,s in {-1,1} do
			for j=1,14 do
				local h=rng:NextNumber(4,13)
				local p=f(s*(4+j*1.61),0,rng:NextNumber(-17,-7))*a(0,.69,s*.17)
				G.box(m,if j%2==0 then "60b7dc" else "72d7de",v(3,h,3),p*f(0,h/2,0))
				G.wedge(m,"d2f5fa",v(3,2.7,3),p*f(0,h+1.35,0))
				G.ball(m,"def6ff",v(5,2.9,4.1),p)
			end
		end
	else
		for j=1,9 do
			G.disc(m,if j==9 then "ff6c37" else "653957",24-j*1.87,1.3,f(-1,j*1.2,-20),if j==9 then neon else nil)
		end
		for j=1,6 do G.ball(m,"f4b7a3",v(2+j,1+j,2+j),f(j*1.4,10+j*1.58,-20)) end
		for _,s in {-1,1} do
			for j=1,5 do
				local h=rng:NextNumber(5,10)
				local p=f(s*(3.84+j*3.15),0,-5-j*1.9)*a(0,j*.76,.14*s)
				G.disc(m,"884836",.98,h,p*f(0,h*.5,0))
				for k=1,6 do G.ball(m,if k%2==0 then "9dde47" else "2ec882",v(1.83,.67,5.48),p*f(0,h,0)*a(0,k*pi/3,0)*a(.26,0,0)*f(0,0,1.86)) end
				G.ball(m,"54bc63",v(5,3.1,5.3),p)
			end
		end
	end
	-- Raised velvet conveyor, with an illuminated capture socket in the middle.
	G.box(m,ink,v(58,.48,5.7),f(0,.17,0))
	G.box(m,bg,v(58,.12,5.34),f(0,.45,0))
	for _,z in {-1,1} do G.box(m,accent,v(58,.14,.12),f(0,.22,z*2.85),neon) end
	for k=-14,14 do
		G.box(m,base,v(.09,.03,5.11),f(k*2,.522,0))
	end
	G.disc(m,ink,4.4,.17,f(0,.59,0))
	G.disc(m,"ffde4c",4.1,.16,f(0,.68,0),neon).Name="CaptureRing"
	G.disc(m,"382a54",3.66,.15,f(0,.75,0))
	for _,s in {-1,1} do
		for j=1,2 do
			for z=-1,1,2 do
				G.box(m,"ffe789",v(.21,.07,.84),f(s*(1.7+j*.85),.57,z*.27)*a(0,-s*z*.7,0),neon)
			end
		end
	end
	return m
end
return Set
