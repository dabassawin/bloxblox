--!strict
-- Local-space collectible sculpts. +Z is the face, Y=0 the soles.
local G=require(script.Parent.Shape)
local C=require(script.Parent.Config)
local L=require(script.Parent.Logic)
local Species={}
local f,a,v=CFrame.new,CFrame.Angles,Vector3.new
local pi=math.pi
local neon=Enum.Material.Neon
local black,ink,cream,white="15152e","322750","fff2c5","fffdf4"
local amber,gold,lemon="e57c29","ffbc37","fff381"
local pink,rose,red,peach="ff95ae","fa477c","e93d49","ff884f"
local mint,cyan,teal="85ffbc","4dfbff","1cc4bd"
local violet,indigo,sky="a957f4","6447c1","4dbaff"
local both={-1,1}

local function craft(id:number):Model
	local era,pos=L.species(id)
	local m=G.model(nil,C.Species[era][pos])
	local function o(c:string,x:number,y:number,z:number,w:number,h:number,d:number,r:number?,u:number?,tilt:number?,light:boolean?):Part
		return G.ball(m,c,v(w,h,d),f(x,y,z)*a(u or 0,tilt or 0,r or 0),if light then neon else nil)
	end
	local function b(c:string,x:number,y:number,z:number,w:number,h:number,d:number,r:number?,u:number?,tilt:number?,light:boolean?):Part
		return G.box(m,c,v(w,h,d),f(x,y,z)*a(u or 0,tilt or 0,r or 0),if light then neon else nil)
	end
	local function gem(c:string,x:number,y:number,z:number,size:number)
		b(c,x,y,z,size,size,size*.68,pi/4,nil,nil,true)
	end
	local function eye(x:number,y:number,z:number,k:number)
		o(black,x,y,z,.39*k,.53*k,.25*k)
		o(white,x-.057*k,y+.101*k,z+.116*k,.136*k,.157*k,.064*k)
	end
	local function eyes(y:number,z:number,gap:number,scale:number,blush:boolean?)
		for _,s in both do
			eye(s*gap,y,z,scale)
			if blush then o(pink,s*(gap+.19*scale),y-.245*scale,z-.063*scale,.29*scale,.137*scale,.112*scale) end
		end
	end
	local function paws(c:string,w:number,h:number,gap:number,z:number)
		for _,s in both do o(c,gap*s,h*.5,z,w,h,w*1.21,0,0,.14*s) end
	end
	local function body(c:string,belly:string,feet:string,arms:boolean?)
		o(c,0,1.02,-.16,1.9,1.78,1.97)
		o(belly,0,.95,.49,1.39,1.46,.94)
		paws(feet,.71,.57,.62,.46)
		if arms then for _,s in both do o(c,.94*s,1.09,.35,.55,.93,.59,.42*s) end end
	end
	local function head(c:string,muzzle:string,kind:string?)
		o(c,0,2.03,.21,2.66,2.08,2.15)
		if kind=="cat" or kind=="dog" then
			for _,s in both do
				o(muzzle,.24*s,1.75,1.14,.73,.59,.45)
			end
			o(ink,0,1.91,1.399,.32,.225,.17)
			if kind=="dog" then o(rose,0,1.51,1.28,.29,.35,.18) end
		elseif kind=="beak" then
			o(muzzle,0,1.85,1.27,.49,.35,.45)
		elseif kind=="snout" then
			o(muzzle,0,1.78,1.12,1.14,.79,.72)
			for _,s in both do o(ink,.21*s,1.9,1.448,.109,.14,.104) end
		elseif kind=="smile" then
			o(ink,0,1.88,1.28,.28,.16,.084)
		end
		eyes(2.105,1.176,.583,1,true)
	end
	local function ears(c:string,lining:string,long:boolean?)
		for _,s in both do
			if long then
				o(c,.7*s,3.24,0,.7,1.9,.68,-.22*s)
				o(lining,.71*s,3.32,.237,.38,1.38,.26,-.22*s)
			else
				o(c,1.001*s,2.83,.07,.81,1.24,.75,-s*.55)
				o(lining,1.035*s,2.89,.344,.47,.79,.29,-s*.55)
			end
		end
	end
	local function pointy(c:string,lining:string)
		for _,s in both do
			b(c,.879*s,2.841,.11,.95,1.08,.76,-s*.56)
			b(lining,.903*s,2.891,.512,.61,.64,.1,-s*.56)
		end
	end
	local function crown(y:number,z:number)
		G.disc(m,gold,1.24,.38,f(0,y,z))
		G.disc(m,amber,1.32,.12,f(0,y-.13,z))
		for j=-1,1 do
			b(gold,j*.452,y+.27,z+.16,.281,if j==0 then .72 else .54,.39,-j*.23)
			o(lemon,j*.52,y+(if j==0 then .66 else .54),z+.16,.23,.23,.23)
		end
		gem(rose,0,y+.083,z+.612,.29)
	end
	local function wings(c:string,inside:string,bat:boolean?)
		for _,s in both do
			if bat then
				o(c,s*1.63,1.76,-.42,1.84,1.27,.48,s*.39)
				b(c,s*2.19,2.17,-.43,.51,.94,.38,-s*.58)
				o(inside,s*1.78,1.74,-.16,1.46,.85,.22,s*.38)
				for j=0,1 do b(c,s*(1.48+j*.55),1.76+j*.2,.01,.13,1.14,.13,s*.33) end
			else
				for j=0,2 do o(if j==1 then inside else c,s*(1.54-j*.08),2.26-j*.42,-.45,2.31-.24*j,.59,.55,(.67-j*.19)*s) end
			end
		end
	end
	local function collar(c:string,medal:string)
		G.disc(m,c,2,.29,f(0,1.31,.08))
		G.face(m,medal,.49,.19,f(0,1.18,1.009))
	end
	local function horn(s:number,c:string,x:number,y:number,z:number,k:number)
		o(c,s*x,y,z,k*.45,k*1.2,k*.49,-s*.43,-.23)
		o(c,s*(x+k*.192),y+.462*k,z-.12*k,.223*k,.75*k,.28*k,s*.06,-.38)
	end

	if id==1 then -- Joystick Crab
		for _,s in both do
			for j=0,2 do o("e73252",s*(1.7-.21*j),.49-.083*j,-.31+j*.43,.38,1.1,.42,-s*1.02) end
			o(red,1.68*s,1.29,0,.58,1.71,.56,-s*.85)
			o("ff6346",s*2.19,1.94,.01,1.21,1.06,1.11)
			o("ff6541",s*2.48,2.38,.12,.64,.91,.67,s*.27)
			o("ff8c51",s*1.87,2.29,.18,.52,.72,.59,-s*.33)
		end
		o("ff5745",0,1.24,0,3.18,2.06,2.18)
		o("ffe0a5",0,.84,.49,2.49,1.21,1.27)
		eyes(1.39,1.005,.626,1.18,true)
		o(ink,0,1.19,1.099,.3,.17,.12)
		G.disc(m,ink,.91,.29,f(0,2.244,0))
		G.disc(m,cyan,.75,.09,f(0,2.43,0),neon)
		b(ink,-.092,2.718,-.02,.21,.81,.22,.29)
		o(red,-.2,3.134,0,.82,.82,.82)
		o(white,-.34,3.257,.34,.223,.21,.127)
	elseif id==2 then -- Cassette Worm
		for j=1,4 do o(if j%2==1 then mint else teal,-.19+j*.46,.6,.44-j*.61,1.23,1.18,1.31) end
		o("62edaf",0,1.59,.31,2.48,2.16,2.02)
		o("d4ff96",0,1.07,.88,1.95,1.08,1.07)
		eyes(1.69,1.26,.54,1.06,true)
		o(ink,0,1.445,1.4,.27,.14,.07)
		b(ink,0,2.753,.18,1.94,.95,.61,-.085)
		b(pink,0,2.79,.486,1.59,.65,.12,-.085)
		for _,s in both do
			G.face(m,cream,.45,.11,f(s*.425,2.8-s*.045,.557))
			G.face(m,ink,.226,.16,f(s*.425,2.8-s*.045,.609))
			G.disc(m,indigo,.6,.32,f(1.18*s,1.6,.25)*a(0,0,pi/2))
		end
	elseif id==3 then -- Floppy Bat
		wings(indigo,"bf79ff",true)
		body(indigo,violet,"ef9bd3")
		pointy(indigo,pink)
		head("9260eb",ink,"smile")
		for _,s in both do b(white,s*.127,1.77,1.298,.104,.21,.09,-s*.18) end
		b(ink,0,1.08,1.005,.83,.73,.19)
		b(sky,0,1.208,1.112,.51,.29,.072)
		b(cream,0,.869,1.112,.57,.19,.07)
	elseif id==4 then -- Boombox Bulldog
		body("b16a49",cream,cream,true)
		for _,s in both do
			o("773f49",s*1.068,2.65,.09,.93,1.22,.81,-s*.93)
			b(ink,s*1.34,2.2,0,.57,1.34,.75,0,0,.22*s)
			G.face(m,gold,.755,.27,f(s*1.378,2.177,.39))
			G.face(m,black,.461,.25,f(s*1.378,2.177,.47))
		end
		head("e79b5c",cream,"dog")
		b(ink,0,.77,1.05,2.35,.99,.64)
		for _,s in both do
			G.face(m,gold,.741,.12,f(s*.695,.77,1.4))
			G.face(m,ink,.526,.17,f(s*.695,.77,1.443))
			G.face(m,teal,.264,.21,f(s*.695,.77,1.49))
		end
		for j=-1,1 do b(cyan,j*.16,.8,1.41,.095,if j==0 then .52 else .34,.1,nil,nil,nil,true) end
	elseif id==5 then -- Pixel Fox
		local fox="ff702e"
		for j=0,3 do b(if j==3 then cream else fox,.68+j*.39,.57+j*.44,-.89,.82,.81,.73) end
		body(fox,cream,ink,true)
		pointy(fox,"5c3047")
		head("ff8634",cream,"cat")
		for _,s in both do
			b(cream,s*1.014,1.73,.72,.57,.39,.37)
			b(cream,s*1.234,1.95,.66,.4,.34,.32)
			b(rose,s*.946,2.17,.93,.22,.21,.12)
		end
		collar(teal,cyan)
		gem(lemon,-1.59,2.88,.4,.31)
	elseif id==6 then -- Neon Gecko
		for j=0,3 do o(if j%2==0 then teal else mint,.75+.42*j,.54+.154*j,-.74,.98-.119*j,.92-.114*j,1) end
		body("00d0bd",mint,"27e4d2")
		o("33e5cb",0,2.03,.21,2.95,1.89,2.34)
		o("c0ff9a",0,1.71,.88,2.471,.91,1.21)
		for _,s in both do
			o("1adaae",.97*s,2.591,.46,1.12,1.2,1.16)
			o(lemon,.979*s,2.62,.816,.98,1.03,.71)
			eye(s*.982,2.66,1.141,1.41)
			o(mint,s*.985,1.066,.37,.66,.92,.65,s*.68)
			for j=0,2 do o(cyan,s*(1.023+.187*j),.748,.767,.257,.26,.25,nil,nil,nil,true) end
		end
		o(ink,0,1.91,1.438,.61,.104,.178)
		for j=0,2 do gem(cyan,(j-1)*.33,2.73-(j%2)*.23,1.04,.198) end
	elseif id==7 then -- Disco Peacock
		for j=-3,3 do
			local dir=j*.455
			local x,y=2.24*math.sin(dir),1.91+2.24*math.cos(dir)
			o(if j%2==0 then teal else indigo,x,y,-.79,1.25,2.15,.72,-dir)
			G.face(m,gold,.931,.14,f(x,y+.164,-.43))
			G.face(m,if j%2==0 then rose else cyan,.69,.16,f(x,y+.164,-.367),neon)
			gem(white,x,y+.164,-.25,.259)
		end
		body(indigo,sky,gold,true)
		head("5262e9",gold,"beak")
		for _,s in both do
			b(ink,.598*s,2.17,1.223,1.07,.61,.22,-s*.069)
			b("d544e8",.59*s,2.158,1.36,.931,.48,.09,-s*.069)
			b(white,.49*s,2.199,1.421,.146,.419,.076,-.52)
		end
		for j=-1,1 do o(cyan,j*.3,3.13,.25,.28,.81,.3,-j*.38) end
		collar(gold,rose)
	elseif id==8 then -- High Score Dragon
		wings(ink,rose,true)
		body("712ed5","ffc84b","b983fa",true)
		for _,s in both do
			horn(s,gold,1.003,2.99,0,1.08)
			for j=0,2 do b(if j==1 then rose else violet,s*(1.21+j*.169),2.164-j*.272,.089,.629,.368,.453,s*.41) end
		end
		head("923afe","fda1cc","snout")
		crown(3,.32)
		gem(cyan,0,1.146,1.073,.474)
		for _,s in both do o(lemon,.567*s,2.43,1.12,.67,.16,.23,s*.29) end
	elseif id==9 then -- Torch Moth
		for _,s in both do
			o("ff842a",1.26*s,2.13,-.25,1.49,2.55,.52,-s*.73)
			o(lemon,1.48*s,2.4,0,.88,1.46,.27,-s*.69)
			o("f55051",s*1.24,1.18,-.29,1.25,1.42,.67,s*.44)
			gem(gold,s*1.397,1.24,.1,.452)
			b(ink,.672*s,3.057,0,.13,1.07,.16,-.47*s)
			o("ff953c",.911*s,3.55,0,.51,.81,.49,.28*s)
			o(lemon,.911*s,3.51,.237,.29,.52,.17,0,nil,nil,true)
		end
		o(amber,0,1.17,0,1.33,2.24,1.56)
		G.disc(m,ink,1.44,.29,f(0,.93,0))
		o(cream,0,2.31,0,2.17,1.7,1.77)
		eyes(2.36,.778,.524,1.07,true)
		paws("92474a",.524,.37,.39,.15)
	elseif id==10 then -- Bucket Frog
		local green="78d455"
		body(green,"e8ff99",green)
		o(green,0,2.056,.12,3,1.62,2.39)
		o("deff94",0,1.777,.704,2.68,.924,1.33)
		for _,s in both do
			o(green,s*.931,2.617,.35,1.05,1,1.12)
			eye(s*.931,2.65,.88,1.193)
			o(green,s*1.021,.64,0,.77,1.18,1.13,-.44*s)
		end
		o(ink,0,2.01,1.313,.693,.111,.137)
		local hat=f(-.189,3.261,-.061)*a(0,0,.19)
		G.disc(m,"719eba",1.741,1.021,hat)
		G.disc(m,"b4deed",1.98,.183,hat*f(0,-.419,0))
		G.disc(m,"b4deed",1.77,.109,hat*f(0,.454,0))
		G.face(m,gold,.373,.194,hat*f(0,.038,.86))
	elseif id==11 then -- Shield Tortoise
		o("288863",0,1.38,-.46,3.01,2.39,2.615)
		G.face(m,amber,3.124,.28,f(0,1.53,0))
		G.face(m,gold,2.98,.33,f(0,1.53,.076))
		G.face(m,"4367bc",2.72,.35,f(0,1.53,.125))
		gem(lemon,0,2.54,.381,.461)
		for _,s in both do
			o("73c365",1.184*s,.47,.61,.68,.96,.81,-s*.462)
			G.face(m,cream,.316,.21,f(1.203*s,1.626,.303))
		end
		o("a9eb70",0,1.279,.993,2.14,1.833,1.91)
		o("edffb2",0,.961,1.478,1.81,.78,1.033)
		eyes(1.36,1.829,.492,.95,true)
		o(ink,0,1.242,1.967,.32,.108,.12)
		paws("7ec755",.71,.56,.57,1.17)
	elseif id==12 then -- Jester Goat
		body("e5cea0",white,"783953",true)
		for _,s in both do
			o(cream,1.343*s,2.298,.21,1.008,.549,.55,s*.33)
			horn(s,"ae7049",.84,2.97,0,.85)
		end
		head(cream,"ebb181","snout")
		collar(rose,gold)
		G.disc(m,indigo,2.16,.318,f(0,2.878,.163))
		for j=-1,1 do
			o(if j%2==0 then indigo else "ff3868",j*.572,3.295,.18,.712,1.358,.821,-j*.739)
			o(gold,j*.951,if j==0 then 3.938 else 3.668,.38,.376,.381,.38)
		end
		o(white,0,1.405,1.174,.451,.578,.39)
	elseif id==13 then -- Armored Boar
		local steel="6c85ae"
		body("884352","bc6442",ink,true)
		head("a65544","f38b78","snout")
		o(steel,0,2.682,.179,2.896,1.314,2.227)
		G.disc(m,ink,2.925,.255,f(0,2.508,.173))
		b(gold,0,2.908,.142,.372,.897,2.389)
		b(rose,0,3.498,-.13,.281,.561,1.489)
		for _,s in both do
			b(ink,.638*s,2.35,1.249,.704,.156,.165,s*.26)
			o(white,.792*s,1.742,1.256,.312,.972,.347,-s*.367,-.306)
			o(steel,s*1.15,1.028,.204,.918,.929,1.262)
			o(gold,s*1.183,1.066,.781,.316,.338,.298)
		end
	elseif id==14 then -- Stained Glass Owl
		body("454190",teal,amber)
		for _,s in both do
			for j=1,3 do b(({cyan,rose,"83d9fa"})[j],(1.477-j*.139)*s,2.163-j*.365,-.08,.661,.951,.612,.657*s) end
		end
		pointy(ink,"25d5bf")
		o(ink,0,2.129,.18,2.805,2.108,2.069)
		for _,s in both do
			G.face(m,gold,1.344,.39,f(.682*s,2.192,.923))
			G.face(m,if s<0 then teal else violet,1.133,.37,f(.681*s,2.192,1.04))
			eye(s*.68,2.157,1.235,1.395)
		end
		gem(lemon,0,1.809,1.288,.387)
		gem(rose,0,2.869,.936,.438)
		gem(gold,0,.863,.929,.459)
	elseif id==15 then -- Royal Griffin
		wings(white,gold)
		body("dc8831",lemon,gold,true)
		o(cream,0,2.059,.23,2.742,2.195,2.19)
		for _,s in both do
			o(white,1.129*s,2.64,-.03,.694,1.591,.666,-s*.541)
			o(gold,.74*s,2.197,1.051,.898,.983,.358)
			eye(s*.68,2.19,1.222,1.13)
			o(cream,s*.718,2.519,1.152,1.023,.29,.361,s*.35)
		end
		o(amber,0,1.858,1.391,.658,.396,.753)
		o(gold,0,2.018,1.442,.796,.421,.897)
		collar("e34247",gold)
		crown(3.193,.242)
	elseif id==16 then -- Crown Wyvern
		wings("172951",cyan,true)
		body("156ea0","43e4da",amber,true)
		head("18aaa8",mint,"snout")
		for _,s in both do
			horn(s,gold,.994,3.078,0,1.194)
			o(cyan,.826*s,2.482,1.04,1.016,.206,.217,s*.347)
			o(white,.419*s,1.553,1.328,.199,.5,.258)
			b(teal,1.183*s,2.006,.509,.713,.746,.41,pi/4)
		end
		crown(3.068,.383)
		collar("0a6489",gold)
		gem(rose,0,1.192,1.175,.28)
	elseif id==17 then -- Sand Scarab
		for _,s in both do
			for j=0,2 do o("714142",s*(1.206+.08*j),.55,-.62+j*.58,.32,1.33,.36,-s*1.06) end
			o("e89733",s*.58,1.466,-.46,1.81,2.699,2.91,-s*.401)
			o("ffcd62",s*.711,1.495,-.32,1.614,2.613,2.623,-s*.52)
		end
		o("436589",0,1.316,.809,2.31,1.92,1.88)
		eyes(1.39,1.655,.531,1.08,true)
		b(gold,0,2.335,.657,.4,1.038,.39)
		gem(cyan,0,2.551,1.068,.478)
		for _,s in both do
			o(amber,s*.546,2.628,.669,.399,1.216,.402,-s*.877)
			o(gold,s*.882,2.943,.64,.44,.44,.44)
		end
	elseif id==18 then -- Clay Cat
		local clay="c8773c"
		for j=1,4 do o(if j%2==0 then clay else cream,1.415,.417+j*.35,-.55,.513,.54,.519) end
		body(clay,"f9c77a",cream,true)
		pointy(clay,"ffaf9a")
		head("e79153",cream,"cat")
		collar(teal,gold)
		for i=-1,1 do o("975240",i*.323,2.781-.046*math.abs(i),.936,.171,.48,.123,-i*.19,.52) end
		for _,s in both do
			for j=0,1 do b(ink,s*1.092,1.829-j*.134,1.097,.487,.047,.053,s*(.117-.226*j)) end
		end
	elseif id==19 then -- Bandage Bunny
		body("faf0d5","f1d4a1",cream,true)
		ears(cream,pink,true)
		head("fff6de",white,"cat")
		for _,s in both do
			for k=0,2 do b("e7c893",s*(.727+.051*k),3.379+k*.202,.359,.639,.149,.095,-s*(.341-.083*k)) end
		end
		b("dac28b",0,2.645,1.032,2.26,.346,.224,-.145)
		b("ffefca",-.034,2.724,1.098,2.19,.162,.217,.172)
		b("d7c08c",0,1.043,.927,1.66,.241,.15,.192)
		gem(teal,.635,2.621,1.296,.306)
		b(white,0,1.533,1.349,.221,.329,.163)
	elseif id==20 then -- Oasis Camel
		o(amber,0,1.493,-.563,1.927,1.84,2.7)
		for j=0,1 do o("e69447",.164,2.002,-1.77+j*.899,1.6,1.57,1.487) end
		for _,s in both do
			for k=0,1 do
				o("fba756",.647*s,.862,.017-k*1.511,.553,1.528,.586)
				o("703c41",.647*s,.199,.08-k*1.511,.608,.399,.699)
			end
			o(amber,1.016*s,3.093,.467,.551,.81,.547,-.626*s)
		end
		o("ffb769",0,1.986,.533,1.21,2.001,1.22)
		o("f8af5f",0,2.661,.866,2.398,1.89,1.924)
		eyes(2.795,1.689,.591,.943,true)
		o("ffdfa1",0,2.389,1.679,1.478,.8,.841)
		for _,s in both do o("804242",.237*s,2.529,2.071,.109,.171,.085,s*.23) end
		G.disc(m,teal,2.128,.327,f(0,3.319,.77)*a(0,0,.072))
		o(cream,0,3.55,.791,1.996,.611,1.91)
		gem(gold,0,3.384,1.803,.331)
	elseif id==21 then -- Gilded Cobra
		G.disc(m,"cc762a",2.847,.49,f(0,.275,0))
		G.disc(m,gold,2.556,.477,f(0,.621,-.081))
		o("ffcf57",0,1.54,.428,1.248,2.481,1.421)
		for _,s in both do
			o("c97421",1.007*s,2.18,-.181,1.891,3.42,1.032,-.52*s)
			o(gold,.986*s,2.187,-.021,1.769,3.317,1.108,-.522*s)
			for k=0,2 do o(if k%2==0 then teal else ink,(1.167+k*.245)*s,1.747+.501*k,.451,.271,.911,.262,s*.986) end
		end
		o("ffe17d",0,2.843,.452,2.326,1.865,2.247)
		o(cream,0,2.479,1.066,1.945,.879,1.171)
		eyes(2.943,1.425,.579,1.04)
		b(rose,0,2.268,1.608,.126,.469,.149)
		G.disc(m,teal,1.62,.197,f(0,3.598,.357))
		gem(rose,0,3.595,1.187,.38)
	elseif id==22 then -- Sphinx Cub
		body(amber,cream,gold,true)
		for _,s in both do
			o("184887",s*1.089,2.056,-.063,1.102,2.772,1.371,.234*s)
			for k=0,3 do
				b(if k%2==0 then gold else "2a578d",s*(1.388-.041*k),1.106+.487*k,.532,.81,.513,.42,.05*s)
			end
		end
		head("ffbe43",cream,"cat")
		G.disc(m,"245191",2.673,.299,f(0,2.773,.124))
		G.disc(m,gold,2.745,.185,f(0,2.881,.124))
		o(amber,0,3.059,.16,2.512,.809,2.39)
		G.face(m,gold,.761,.366,f(0,3.182,1.138))
		gem(teal,0,3.183,1.391,.351)
		collar("1b679a",gold)
	elseif id==23 then -- Falcon Guardian
		wings("28b8c6",gold)
		body("206aac",cream,gold,true)
		o(cream,0,2.182,.112,2.52,2.181,2.31)
		for _,s in both do
			o("19466c",.654*s,2.218,1.018,.933,1.003,.441)
			o(lemon,.664*s,2.209,1.223,.694,.712,.267)
			eye(.68*s,2.231,1.321,.917)
			b(gold,.644*s,2.679,1.089,1.217,.219,.328,s*.289)
			o(teal,1.065*s,2.947,.071,.512,1.788,.53,-s*.682)
		end
		o(gold,0,1.873,1.347,.883,.594,.974)
		G.face(m,"f5ac27",1.063,.369,f(0,3.539,0))
		gem(rose,0,3.499,.238,.437)
		collar("12436e",gold)
	elseif id==24 then -- Sun Jackal
		local dark="282755"
		local blue="405482"
		body(dark,blue,gold,true)
		for _,s in both do
			o(dark,s*.857,3.284,0,.889,2.411,.671,-.291*s)
			o(gold,s*.949,3.548,.269,.451,1.633,.262,-.319*s)
			b(teal,1.219*s,2.103,.297,.582,1.534,.376,s*.117)
			for j=1,3 do b(gold,s*1.241,1.57+j*.364,.53,.564,.107,.131,s*.06) end
		end
		head(dark,blue,"cat")
		for _,s in both do
			o(lemon,.585*s,2.126,1.305,.217,.36,.085,nil,nil,nil,true)
			b(gold,s*.638,2.476,1.138,.668,.128,.21,s*.174)
		end
		G.face(m,gold,1.199,.39,f(0,3.674,.02))
		G.face(m,"ff7431",.923,.43,f(0,3.674,.12),neon)
		collar(gold,teal)
		gem(lemon,0,2.778,1.027,.368)
	elseif id==25 then -- Snow Lemming
		local cool="b8ddf0"
		for _,s in both do
			o(cool,.887*s,2.075,0,.849,.92,.754)
			o(pink,.914*s,2.126,.198,.611,.571,.427)
		end
		o(cool,0,1.268,0,2.712,2.319,2.459)
		o(white,0,1.059,.449,2.462,1.992,1.792)
		eyes(1.394,1.28,.539,1.012,true)
		o(ink,0,1.32,1.341,.24,.161,.103)
		for _,s in both do o(cool,.881*s,.748,.91,.53,.372,.582,.45*s) end
		paws(pink,.561,.39,.629,.509)
		G.disc(m,sky,1.637,.29,f(0,2.279,.01))
		o("a173ed",0,2.633,-.08,1.586,.902,1.339)
		o(white,.365,3.031,0,.611,.611,.611)
	elseif id==26 then -- Frost Hare
		body(white,"d1f8ff","86cbff",true)
		ears("d5f6ff","81d8ff",true)
		head(white,"ccf3ff","cat")
		collar(sky,lemon)
		b("4b85df",1.118,.943,.455,.523,1.211,.318,.468)
		for _,s in both do
			o(cream,1.276*s,2.111,.177,.66,.857,.747)
			gem(cyan,s*1.427,2.136,.582,.278)
		end
		gem(sky,0,2.735,1.076,.308)
	elseif id==27 then -- Woolly Calf
		local brown="99514c"
		body(brown,cream,"52324b",true)
		for _,s in both do
			o(cream,1.286*s,2.548,0,.473,1.287,.49,-s*.693)
			o(brown,1.231*s,1.993,.097,1.038,.613,.571,-s*.28)
		end
		head("bf7644","ffe1ae","snout")
		for k=-2,2 do o(if k%2==0 then brown else "a55636",k*.438,2.806-.083*math.abs(k),.749,.829,1.052,.824,.26*k) end
		collar(rose,gold)
		G.disc(m,gold,.519,.335,f(0,.932,1.052))
	elseif id==28 then -- Tusk Seal
		o("8bb5dc",0,1.017,-.742,2.279,1.936,3.478,-.06,.15)
		o("dbfbff",0,.883,.041,1.99,1.66,2.398)
		for _,s in both do
			o("659bc7",1.194*s,.594,.018,.749,1.713,.681,-s*.833)
			o("6c95b6",.446*s,1.401,-2.38,.716,1.391,.544,-s*.62,-.52)
		end
		head("accfec",white,"cat")
		for _,s in both do
			o(white,s*.421,1.408,1.273,.281,.947,.285,s*.168,-.33)
			for j=0,1 do b(ink,s*.94,1.77-j*.16,1.171,.632,.037,.059,j*.17*s) end
		end
		o(rose,0,3.547,.183,1.044,1.044,1.044)
		G.disc(m,cream,1.066,.192,f(0,3.547,.183)*a(0,0,.372))
	elseif id==29 then -- Cave Bear
		local fur="634056"
		body(fur,"c48453","a3603b",true)
		for _,s in both do
			o(fur,s*1.031,2.76,0,1.058,.971,.799)
			o("bf8053",s*1.031,2.803,.268,.62,.595,.423)
		end
		head("7c4a4e","e9aa77","cat")
		for j=-2,2 do o(cream,.471*j,1.211-.05*math.abs(j),.901-.11*math.abs(j),.609,.521,.414) end
		for _,s in both do b(ink,s*.633,2.398,1.158,.649,.109,.103,s*.229) end
		gem(cyan,0,1.078,1.14,.301)
	elseif id==30 then -- Sabertooth
		body("ee8638",cream,"ffdd92",true)
		for _,s in both do
			o(ink,s*.939,2.776,.053,.838,.886,.716)
			o(rose,s*.929,2.841,.298,.478,.481,.374)
		end
		head("ffb63b",white,"cat")
		for _,s in both do
			o(white,.411*s,1.278,1.328,.3,1.228,.353,s*.15,-.189)
			for k=1,2 do b("42233b",1.062*s,2.411-k*.275,.802,.584,.135,.251,s*(.442-.153*k),0,.542*s) end
			o(ink,s*.61,2.417,1.124,.747,.144,.184,s*.282)
		end
		for j=-1,1 do o(ink,.381*j,2.801,.873,.188,.591,.239,-j*.25,.25) end
		collar("3c467f",cyan)
	elseif id==31 then -- Crystal Mammoth
		local fur="588fd5"
		body(fur,"acfbff","93d7ff")
		for _,s in both do
			o("6263c9",1.27*s,2.038,.047,1.736,2.17,1.121,-s*.272)
			o("7fcff8",1.412*s,2.019,.337,1.109,1.667,.718,-s*.28)
			o(white,.836*s,1.534,1.289,.421,1.524,.461,s*-.592,-.279)
			gem(cyan,s*1.694,2.114,.766,.461)
		end
		o("7e9eec",0,2.195,.178,2.705,2.014,2.152)
		eyes(2.213,1.132,.647,1.02)
		for j=0,3 do o(if j%2==0 then "879df6" else "72c4ed",.031*j,1.99-j*.371,1.286+j*.169,.779-j*.046,.682,.706) end
		G.face(m,"4e428e",.3,.19,f(.103,.874,2.061))
		for j=-2,2 do
			local h=1.236-math.abs(j)*.212
			b(if j%2==0 then "89efff" else "7bbcff",.37*j,3.174-.137*math.abs(j),.326,.51,h,.527,-.299*j)
			gem(white,.46*j,3.744-.235*math.abs(j),.349,.33)
		end
	elseif id==32 then -- Aurora Elk
		local dark="355081"
		body(dark,"b8fbef","a0daff",true)
		for _,s in both do
			o(teal,s*1.185,2.639,0,1.333,.712,.573,s*.396)
			G.rod(m,cyan,.207,v(.657*s,2.778,-.271),v(1.41*s,3.739,-.181),neon)
			G.rod(m,mint,.193,v(1.41*s,3.739,-.181),v(1.59*s,4.659,-.181),neon)
			G.rod(m,mint,.201,v(1.315*s,3.568,-.181),v(2.281*s,4.034,-.149),neon)
			G.rod(m,cyan,.204,v(1.5*s,4.147,-.181),v(1.017*s,4.645,-.142),neon)
			for j=1,3 do o(({teal,indigo,violet})[j],s*(.477+j*.252),1.559,-.447,.717,1.784,.741,s*.677) end
		end
		head("5379ad","d4faff","cat")
		gem(mint,0,2.702,1.067,.347)
		collar(indigo,cyan)
		for _,s in both do o("b2fbff",.955*s,2.236,.947,.18,.18,.134) end
	elseif id==33 then -- Fern Hatchling
		o(cream,0,.949,-.053,2.171,1.916,2.025)
		G.disc(m,white,2.266,.219,f(0,1.158,-.05))
		for j=-2,2 do
			local k=j*.539
			b(white,math.sin(k),1.287,math.cos(k)-.05,.514,.477,.229,pi/4,nil,k)
		end
		head("9cdf52","e7ff97","snout")
		for _,s in both do o("46bd6a",.264*s,3.203,.093,.632,1.282,.432,-s*.768) end
		for j=-1,1 do o("92c463",j*.627,.714,.901-math.abs(j)*.181,.339,.403,.182) end
	elseif id==34 then -- Pebble Raptor
		local stone="8f92b7"
		o(stone,0,1.22,-.34,1.935,1.722,2.482)
		for j=1,3 do o(stone,.279*j,.928+j*.114,-1.065-.59*j,1.011-j*.205,1.046-j*.23,1.463) end
		for _,s in both do
			o(stone,.75*s,.796,-.071,.623,1.253,.827)
			o(cream,.752*s,.296,.178,.742,.516,1.123)
			o(stone,.72*s,1.311,.589,.321,.629,.456,-s*.237)
		end
		head("aab3d4","d6e3ea","snout")
		for j=1,3 do o("546396",.023,3.176-j*.118,.787-.58*j,.395,.709,.664,0,-.421) end
		for _,s in both do o("7784a6",1.103*s,2.209,.785,.23,.267,.148) end
	elseif id==35 then -- Dome Head
		body("4e90bc","a2e6ee","5292cf",true)
		head("5ec9df","baf4df","snout")
		o("e46c48",0,2.928,.091,2.431,1.727,2.227)
		o("ffb342",0,3.202,.068,2.11,1.324,1.963)
		for j=-3,3 do
			local theta=j*.495
			o(cream,math.sin(theta)*1.215,2.686,.12+1.056*math.cos(theta),.521,.525,.501)
		end
		for _,s in both do b("256398",s*.573,2.411,1.149,.684,.123,.157,s*.186) end
	elseif id==36 then -- Spike Tail
		o("3fac78",0,1.149,-.633,2.221,1.849,3.471)
		for _,s in both do
			for k=0,1 do
				o("238967",.818*s,.597,.019-k*1.426,.729,1.116,.921)
				o("b7f284",.808*s,.207,.142-k*1.426,.79,.406,1.019)
			end
		end
		for j=0,4 do
			local q=.63+math.sin(j*.765)*.54
			b(if j%2==0 then peach else gold,.437+j*.425,1.98-j*.173,-.91-j*.29,q*.63,q,q*.88,.63,.6)
		end
		for j=1,3 do o("49b571",.364+j*.549,.908,-1.764,.998,.822,.95) end
		for _,s in both do o(cream,2.116,1.145,-1.726+s*.392,.31,1.138,.413,-.66,s*.698) end
		o("5ac77a",-.209,1.758,.88,2.446,1.909,2.111)
		o("bdf490",-.195,1.427,1.577,1.749,.85,1.049)
		for _,s in both do
			eye(-.202+s*.507,1.856,1.844,1)
			o(ink,-.209+.224*s,1.519,2.076,.113,.118,.084)
		end
	elseif id==37 then -- Three-Horn
		body("dd5849","ffbe73",cream,true)
		G.face(m,"a03b55",3.641,.782,f(0,2.23,-.556))
		G.face(m,peach,3.297,.805,f(0,2.23,-.463))
		for j=-4,4 do
			local w=j*.461
			o(gold,math.sin(w)*1.739,2.238+math.cos(w)*1.746,-.522,.548,.717,.582,-w)
		end
		head("ff7a44","ffca91","snout")
		for _,s in both do
			o(cream,.73*s,2.895,1,.472,1.473,.537,-s*.235,.453)
			o(white,.78*s,3.333,1.193,.265,.83,.35,-s*.154,.454)
		end
		o(cream,0,2.19,1.407,.374,.824,.413,0,.458)
	elseif id==38 then -- Sky Wing
		local blue="247cc4"
		wings(blue,cyan,true)
		body(blue,"bceaf0",amber)
		o(blue,0,2.913,-.32,.889,2.728,1.006,.14,-.963)
		o("3bbcef",0,2.195,.152,2.436,1.829,2.106)
		eyes(2.223,1.089,.561,1.154)
		o(amber,0,1.836,1.347,1.378,.482,2.398,0,.107)
		o(gold,0,1.988,1.449,1.459,.43,2.411,0,.13)
		for _,s in both do
			b("97ffed",s*.639,2.579,1.047,.798,.132,.253,.248*s)
			o(mint,s*.449,2.079,1.71,.145,.102,.225)
		end
	elseif id==39 then -- Tyrant King
		local green="28975e"
		body(green,"99e66f","176856")
		for _,s in both do
			o(green,s*.97,.771,-.273,.946,1.514,1.336)
			o("75c45b",.872*s,1.24,.669,.433,.669,.498,s*.52)
			for j=-1,1,2 do o(cream,.833*s+.131*j,1.068,.881,.118,.282,.186,-s*.249) end
		end
		o("62ba46",0,2.374,.039,2.874,2.293,2.473)
		o("267d53",0,1.712,.989,2.186,.964,1.739)
		o("431942",0,1.939,1.124,2.308,.935,1.686)
		for j=-2,2 do o(cream,.396*j,1.998,1.926-.061*j*j,.223,.527,.221) end
		o("96de4a",0,2.329,1.259,2.32,.938,1.791)
		for _,s in both do
			o(ink,s*.389,2.459,2.066,.167,.167,.148)
			eye(s*.804,2.746,1.056,1.251)
			o("2d7437",s*.866,3.024,.95,.92,.303,.482,s*.351)
		end
		crown(3.568,-.008)
	elseif id==40 then -- Volcano Titan
		local stone="4f3c61"
		body(stone,"ff5344",black,true)
		for k=-1,1 do
			local x=.72*k
			local y=3.352-math.abs(k)*.512
			o(ink,x,y,-.769,1.385,2.346,1.364,-k*.244)
			G.disc(m,"ff5432",1.083,.256,f(x,y+.812,-.774),neon)
			o(gold,x,y+1.053,-.76,.69,.586,.692,nil,nil,nil,true)
			gem(peach,1.092*k,y+1.673,-.445,.227)
		end
		for _,s in both do
			horn(s,amber,1.353,2.895,-.013,1.418)
			for k=1,3 do
				b(ink,s*(1.433-.091*k),2.791-k*.418,-.017,.946,.863,.96,.71*s)
				gem(peach,s*(1.519-.129*k),2.791-k*.419,.464,.337)
			end
		end
		head(stone,"926074","snout")
		for _,s in both do
			b("ff5928",.696*s,2.437,1.14,.86,.193,.192,s*.342,0,nil,true)
			o(lemon,s*.598,2.149,1.288,.197,.258,.076,nil,nil,nil,true)
			o(cream,s*.508,1.551,1.247,.215,.578,.253,s*.108)
		end
		gem(lemon,0,2.743,1.027,.347)
		gem(peach,0,.834,1.044,.58)
	end
	return m
end
function Species.build(id:number,mutation:number?):Model
	local m=craft(id)
	local variant=mutation or 1
	if variant>1 then
		local accent=C.Mutations[variant].color
		local index=0
		for _,q in m:GetChildren() do
			if not q:IsA("BasePart") then continue end
			if q.Color==G.color(black) or q.Color==G.color(white) or q.Color==G.color(ink) then continue end
			index+=1
			local _,_,value=q.Color:ToHSV()
			if variant==2 then
				q.Color=Color3.fromHSV(.075+.071*value,.95-.28*value,.6+.4*value)
				q.Material=Enum.Material.Metal
			elseif variant==3 then
				q.Color=G.color("684d48"):Lerp(G.color("ffedbe"),value^3)
				q.Material=Enum.Material.Sandstone
			elseif variant==4 then
				q.Color=G.color(if index%3==1 then "f63be7" elseif index%3==2 then "393568" else "39eeff")
			else
				q.Color=G.color(if index%3==0 then "69fff6" elseif index%3==1 then "ff65f3" else "754bff")
			end
		end
		for j=1,4 do
			G.box(m,accent,v(if variant==4 then .63 else .19,.19,.19),f(if j%2==0 then -1.67 else 1.69,j*.76-.1,.35)*a(0,.35,if variant==4 then 0 else pi*.25),neon)
		end
		if variant==5 then G.ring(m,accent,1.28,.08,.082,14,f(0,3.66,0)*a(.13,0,-.12),neon,.66) end
	end
	for _,q in m:GetChildren() do if q:IsA("BasePart") then q.CastShadow=false end end
	return m
end
return Species
