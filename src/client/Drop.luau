--!strict
-- The local theater lives above the plaza and is detached between drops.
-- Only the server knows the three collectible records.
local S=game.ReplicatedStorage.CTT
local C=require(S.Config)
local L=require(S.Logic)
local T=require(S.Language)
local G=require(S.Shape)
local Machines=require(S.Machines)
local Species=require(S.Species)
local UI=require(script.Parent.UI)
local Set=require(script.Parent.Set)
local GuiService=game:GetService("GuiService")
local D={}
local f,a,v=CFrame.new,CFrame.Angles,Vector3.new
local off=UDim2.fromOffset
local pi=math.pi
local stage=f(0,3200,0)
local shaft=f(0,3200,-130)
local clamp=math.clamp
local function smooth(t:number):number t=clamp(t,0,1) return t*t*(3-2*t) end
local function ease(t:number):number return 1-(1-clamp(t,0,1))^3 end
local function time():number return workspace:GetServerTimeNow() end
local function camera(pose:CFrame,fov:number)
	local cam=workspace.CurrentCamera
	if cam then
		cam.CameraType=Enum.CameraType.Scriptable
		cam.FieldOfView=fov
		cam.CFrame=pose
		cam.Focus=pose*f(0,0,-17)
	end
end

function D.prepare(x:any)
	local d:any={cache={},shadowCache={},last=0,run=0}
	x.d=d
	d.world=G.model(nil,"LocalTheater")
	d.cable=G.disc(d.world,"24203c",.28,23,CFrame.identity)
	d.tunnel=Set.tunnel()
	d.tunnel:PivotTo(shaft)
	d.glow={}
	for _,p in d.tunnel:GetChildren() do
		if p:IsA("BasePart") and p.Material==Enum.Material.Neon then
			table.insert(d.glow,{part=p,base=p.Color})
		end
	end
	d.overlay=UI.layer(x.root,"DropStage",10)
	d.overlay.Visible=false
end
local function buildSet(x:any)
	local d=x.d
	local id=d.fall.era
	if not d.cache[id] then
		if d.scene then d.scene:Destroy() table.clear(d.cache) end
		local scene=Set.scene(id)
		scene:PivotTo(stage)
		d.cache[id]=scene
	end
	d.scene=d.cache[id]
	d.ring=d.scene:FindFirstChild("CaptureRing")
	if id==#C.Eras and d.fall.years>=C.NextYears then
		d.seal=Set.seal()
		d.seal:PivotTo(stage)
		d.seal.Parent=d.scene
	end
	d.scenes={}
	for i,rank in d.fall.ranks do
		local key=rank*10+i
		local m=d.shadowCache[key]
		if not m then m=Set.shadow(rank) d.shadowCache[key]=m end
		d.scenes[i]=m
	end
end
local function setupClaw(x:any)
	local d=x.d
	if d.clawTier~=x.p.claw then
		if d.claw then d.claw.model:Destroy() end
		d.claw=Machines.claw(x.p.claw)
		d.claw.model.Parent=d.world
		d.clawTier=x.p.claw
	end
end
local function pose(x:any,cf:CFrame,close:number)
	local d=x.d
	Machines.pose(d.claw,cf,close)
	d.cable.CFrame=cf*f(0,12.85,0)*a(0,0,pi/2)
end
local function cleanup(x:any)
	local d=x.d
	d.tunnel.Parent=nil d.world.Parent=nil
	if d.scene then d.scene.Parent=nil end
	if d.scenes then for _,m in d.scenes do m.Parent=nil end end
	d.palette=nil d.ring=nil
	for _,key in {"pet","top","bottom","seal"} do if d[key] then d[key]:Destroy() d[key]=nil end end
	if d.old then
		local cam=workspace.CurrentCamera
		if cam then
			cam.FieldOfView=d.old.fov cam.CFrame=d.old.cf cam.Focus=d.old.focus cam.CameraType=d.old.mode
		end
		GuiService.TouchControlsEnabled=d.old.touch
	end
	d.overlay.Visible=false d.overlay:ClearAllChildren()
	d.old=nil d.destination=nil d.fall=nil d.result=nil d.labels=nil d.active=false
	x.phase="plaza"
end
local function flash(x:any,color:string)
	if x.p.reduced then return end
	local o=UI.layer(x.root,"Flash",21,color)
	o.BackgroundTransparency=.18
	UI.tween(o,.29,{BackgroundTransparency=1}).Completed:Once(function() o:Destroy() end)
end

function D.press(x:any)
	if x.menu then return end
	local d=x.d
	local t=time()
	if x.phase=="meter" and not d.sent and not d.auto and t>=d.start then
		d.sent=true d.frozen=t
		x.sound("tick")
		x.fire("tap",d.id,t)
	elseif x.phase=="grab" and not d.sent and not d.auto and t>=d.fall.at and t<=d.fall.at+C.GrabTime then
		d.sent=true d.frozen=t d.press=t
		x.sound("clamp")
		x.fire("grab",d.id,t)
	elseif x.phase=="reveal" and d.result and not d.result.fresh and t>d.revealStart+1.12 then
		x.fire("skip",d.id)
	end
end
local function chip(x:any)
	local d=x.d
	local info=d.fall
	local luck=if info then info.luck else select(3,L.depth(x.p.level,x.p.claw,x.p.drops,2,d.destination))
	local b=UI.btn(d.overlay,"Odds",x.tr("odds").."  ×"..L.format(luck),x.w-140,14,126,56,"eee0ff","b096ff",function() x.open("odds") end,18)
	b.ZIndex=12
end
local function meter(x:any)
	local d=x.d
	local w,h=x.w,x.h
	local bg=UI.layer(d.overlay,"Focus",1,UI.ink)
	bg.BackgroundTransparency=.38
	local height=clamp(h-170,158,412)
	local top=(h-height)*.5-4
	local cx=w*.5
	UI.text(bg,if d.auto then x.tr("auto") else x.tr("meter"),cx-195,top-65,390,57,40,UI.white,nil,nil,3)
	local tube=UI.frame(bg,"Meter",cx-40,top,80,height,UI.ink,17)
	UI.stroke(tube,"fff4c4",3)
	for j,r in C.Grades do
		local from=if j==1 then 1 else C.Grades[j-1].at
		local hd=(height-14)*(from-r.at)
		local y=7+(height-14)*(1-from)
		local g=UI.frame(tube,r.name,7,y,66,hd-2,r.color,math.min(hd*.18,7))
		UI.fade(g,"ffffff","d4d7f2",0)
		UI.text(tube,T.label(r,x.th),96,y+hd*.5-16,math.min(158,cx-64),32,if j==1 then 26 else 21,r.color,"left",nil,2)
	end
	d.marker=UI.frame(tube,"Needle",-14,height-12,108,11,"fffefa",7,6)
	UI.stroke(d.marker,UI.ink,3)
	d.needleHeight=height-14
	d.read=UI.text(tube,"",-151,height/2-29,128,54,41,"fffde1","right",nil,3)
	local caption=if x.p.drops<2 then x.tr("starter").." ×"..C.StartLuck else T.label(C.Claws[x.p.claw],x.th)
	UI.text(bg,caption,cx-165,top+height+18,330,38,24,UI.gold,nil,nil,2)
end
local function fall(x:any)
	local d=x.d
	local w,h=x.w,x.h
	local g=C.Grades[d.fall.grade]
	d.title=UI.text(d.overlay,T.label(g,x.th),w/2-175,math.max(if w<650 then 87 else 30,h*.12-20),350,56,43,g.color,nil,nil,3)
	d.counter=UI.text(d.overlay,"",w*.09,h*.74,w*.82,h*.117,55,UI.white,nil,nil,4)
	d.unit=UI.text(d.overlay,x.tr("years"),w*.2,h*.852,w*.6,h*.061,25,"ffdf6f",nil,nil,2)
end
local function grab(x:any)
	local d=x.d
	local w,h=x.w,x.h
	local narrow=w<625
	local ky=if narrow then 82 elseif x.compact then 8 else 20
	local bw=math.min(352,if narrow then w-32 else w-300)
	local plate=UI.pad(d.overlay,(w-bw)/2,ky,bw,if x.compact then 58 else 76,"201941",19)
	plate.BackgroundTransparency=.08
	UI.text(plate,T.label(C.Eras[d.fall.era],x.th),5,0,bw-10,if x.compact then 31 else 43,if x.compact then 25 else 33,UI.gold)
	UI.text(plate,L.comma(d.fall.years).." "..x.tr("years"),5,if x.compact then 28 else 39,bw-10,if x.compact then 26 else 31,19,UI.paper,nil,UI.bold)
	local barW=math.min(w*.54,490)
	local y=h- (if x.compact then 49 else 72)
	local bar=UI.frame(d.overlay,"Timer",w*.5-barW*.5,y,barW,13,UI.ink,9)
	UI.stroke(bar,UI.ink,2)
	d.bar=UI.frame(bar,"Remaining",2,2,barW-4,9,UI.mint,8)
	d.hint=UI.text(d.overlay,if d.auto then x.tr("auto") else x.tr("grab"),w*.035,y+15,w*.93,if x.compact then 31 else 46,if x.compact then 22 else 28,UI.white,nil,nil,2.3)
	d.labels={}
	for i,rank in d.fall.ranks do
		local r=C.Rarity[rank]
		local width=if x.compact then 102 else math.clamp(w*.25,96,124)
		local name=UI.frame(d.overlay,"Rank"..i,0,0,width,if x.compact then 33 else 42,UI.ink,12,4)
		UI.stroke(name,r.color,2)
		UI.text(name,T.label(r,x.th),3,0,width-6,if x.compact then 24 else 30,if x.compact then 17 else 20,r.color)
		for j=1,rank do
			local p=UI.frame(name,"Pip",width*.5-3+(j-(rank+1)/2)*11,if x.compact then 23 else 30,6,6,r.color,1)
			p.Rotation=45
		end
		d.labels[i]=name
	end
end
local function reveal(x:any)
	local d=x.d
	local r=d.result
	local c=r.creature
	local rank=C.Rarity[L.rank(c.species)]
	local w,h=x.w,x.h
	local narrow=w<594
	local y=if narrow then 81 elseif x.compact then 10 else 33
	d.rays=UI.frame(d.overlay,"Burst",0,0,0,0,nil,nil,1)
	UI.center(d.rays,w*.5,h*.46)
	for i=1,18 do
		local pivot=UI.frame(d.rays,"Ray",0,0,0,0)
		pivot.Rotation=i*20
		local ray=UI.frame(pivot,"Beam",-h*.028,-h*.43,h*.056,h*.32,rank.color,14)
		ray.BackgroundTransparency=.64
		local g=Instance.new("UIGradient") g.Rotation=90
		g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.76,.42),NumberSequenceKeypoint.new(1,1)})
		g.Parent=ray
	end
	d.rays.Visible=false
	d.copy=UI.layer(d.overlay,"Result",5)
	d.copy.Visible=false
	local name=T.name(c.species,x.th)
	local sub=T.label(rank,x.th).."   •   "..x.tr("one")..L.comma(r.oneIn)
	if r.fresh then sub=x.tr("new").."    "..sub end
	UI.text(d.copy,sub,if narrow then 10 else w*.15,y,if narrow then w-20 else w*.7,h*.074,27,rank.color,nil,nil,2.5)
	UI.text(d.copy,name,w*.07,y+h*.062,w*.86,h*.119,56,UI.white,nil,nil,3.5)
	d.flavor=UI.text(d.copy,"",w*.08,h*(if narrow then .695 else .73),w*.84,h*.08,29,"fff0a2",nil,nil,2)
	local capHeight=math.min(69,h*(if narrow then .09 else .14))
	local cap=UI.pad(d.copy,w*.5-133,h*(if narrow then .786 else .83),266,capHeight,UI.ink,24)
	UI.text(cap,"+$"..L.format(L.earn(c))..x.tr("sec"),4,0,258,capHeight,38,UI.mint)
	if not r.fresh then
		UI.btn(d.copy,"Skip",x.tr("skip").."  ›",w-134,h-78,116,57,"fffadb","ffce6b",function() D.press(x) end,21)
	end
	d.lift=UI.text(d.overlay,if r.auto then x.tr("auto") elseif r.hit then x.tr("lift") else x.tr("rescue"),w*.14,h*.115,w*.72,58,41,UI.gold,nil,nil,3)
end
function D.resize(x:any)
	local d=x.d
	d.overlay:ClearAllChildren()
	if x.phase=="plaza" then return end
	local hit=UI.hit(d.overlay,"Touch",0,0,x.w,x.h,nil,2)
	hit.Selectable=false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then D.press(x) end
	end)
	if x.phase=="meter" then meter(x) chip(x)
	elseif x.phase=="fall" then fall(x) chip(x)
	elseif x.phase=="grab" or x.phase=="lift" then grab(x) chip(x)
	elseif x.phase=="reveal" then reveal(x) end
	if d.auto and x.p.auto then
		local cancelY=if x.compact then 67 else 89
		if x.w<650 then
			cancelY=if x.phase=="reveal" then x.h-78 elseif x.phase=="meter" then x.h*.28 else math.max(x.h*.12+52,174)
		end
		local button=UI.btn(d.overlay,"CancelAuto",x.tr("auto").." ×",15,cancelY,125,56,"fff2d5","ffc779",function() x.fire("auto",false) end,17)
		button.ZIndex=15
	end
end

function D.message(x:any,key:string,first:any,b:any,c:any,destination:number?)
	local d=x.d
	local t=time()
	if key=="meter" then
		x.open(nil)
		d.active=true d.destination=destination d.auto=c d.id=first d.start=b d.sent=false d.frozen=nil d.press=nil d.lock=nil d.chosen=nil
		local cam=workspace.CurrentCamera :: Camera
		d.old={cf=cam.CFrame,focus=cam.Focus,mode=cam.CameraType,fov=cam.FieldOfView,touch=GuiService.TouchControlsEnabled}
		GuiService.TouchControlsEnabled=false
		x.phase="meter"
		d.overlay.Visible=true
		setupClaw(x)
		x.sound("select")
	elseif key=="fall" and first.id==d.id then
		x.open(nil)
		d.fall=first d.sent=false d.frozen=nil
		for _,q in d.glow do q.part.Color=if first.storm then q.base:Lerp(Color3.fromRGB(208,45,255),.71) else q.base end
		x.phase="fall"
		d.world.Parent=workspace
		d.tunnel.Parent=d.world
		buildSet(x)
		x.sound("drop")
		flash(x,"ffd88a")
	elseif key=="caught" then
		d.chosen=first
		d.press=d.press or t
		d.sent=true
		d.frozen=d.frozen or t
		x.phase="lift"
	elseif key=="reveal" and first.id==d.id then
		x.open(nil)
		d.result=first d.revealStart=t d.burst=false d.shine=false
		d.tunnel.Parent=nil
		d.scene.Parent=d.world
		d.bagged=false
		for _,m in d.scenes do m.Parent=d.world end
		local pet=Species.build(first.creature.species,first.creature.mutation)
		local cf,bb=pet:GetBoundingBox()
		d.pet=pet
		if not x.p.reduced then
			d.palette={}
			for _,part in pet:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(d.palette,{part=part,color=part.Color,material=part.Material})
					part.Color=G.color("18132f")
					part.Material=Enum.Material.SmoothPlastic
				end
			end
		end
		d.center=pet:GetPivot():ToObjectSpace(cf)
		d.petScale=math.min(4.0/bb.Y,5.6/bb.X,4.5/bb.Z)
		d.finalScale=C.Sizes[first.creature.size].scale
		d.top=Set.capsule(L.rank(first.creature.species),true)
		d.bottom=Set.capsule(L.rank(first.creature.species),false)
		d.chosen=first.chosen
		x.phase="reveal" x.sound("clamp")
	elseif key=="done" then
		cleanup(x)
		return
	else return end
	D.resize(x)
end
local function showGrab(x:any,t:number)
	local d=x.d
	d.tunnel.Parent=nil
	d.scene.Parent=d.world
	for _,m in d.scenes do m.Parent=d.world end
	x.phase="grab"
	x.sound("tick")
	D.resize(x)
	flash(x,"ffffff")
end
local function filmCamera(x:any,move:number,focus:number)
	local cam=workspace.CurrentCamera :: Camera
	local ratio=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
	local z=math.max(17.8,20.6/ratio)
	local y=6.5
	local from=v(move,y,z)
	local to=v(0,4.65+focus,0)
	camera(stage*CFrame.lookAt(from,to),38)
end
local function fallFrame(x:any,t:number)
	local d=x.d
	local progress=clamp(1-(d.fall.at-t)/C.Fall,0,1)
	if t>=d.fall.at then showGrab(x,t) return end
	local soft=x.p.reduced
	local y=123-(if soft then 23 else 116)*smooth(progress)
	local cf=shaft*f(0,y,0)
	local turn=if soft then 0 else .34*math.sin(progress*pi*2)
	local eye=cf*a(0,turn,0)*f(0,4+3*math.sin(progress*pi),10.5)
	camera(CFrame.lookAt(eye.Position,cf.Position-v(0,1.14,0)),47)
	pose(x,cf*a(.08,turn*1.3,if soft then 0 else math.sin(t*4)*.084),.44)
	local count=math.min(d.fall.years,math.max(1,math.round((d.fall.years+1)^math.min(1,progress*1.18)-1)))
	d.counter.Text=L.comma(count)
	d.unit.Text=x.tr(if count==1 then "year" else "years")
	if progress>.26 then
		local i=L.era(math.clamp(L.tripPower(x.p.level,d.destination)*math.min(1,progress*1.13),10,C.NextGate))
		d.title.Text=T.label(C.Eras[i],x.th)
		d.title.TextColor3=G.color(C.Eras[i].color)
	end
end
local function grabFrame(x:any,t:number)
	local d=x.d
	filmCamera(x,0,0)
	local cam=workspace.CurrentCamera :: Camera
	local elapsed=clamp((d.frozen or t)-d.fall.at,0,C.GrabTime)
	local hit=L.hit(elapsed,d.fall.ranks)
	if d.ring then d.ring.Color=G.color(if hit and not d.sent then UI.mint else "ffde4c") end
	local k=if d.press then smooth((t-d.press)/.28) else 0
	local height=7.36-2.74*k
	pose(x,stage*f(0,height,0),k*.89)
	local spacing=clamp(3.7*cam.ViewportSize.X/cam.ViewportSize.Y,4.15,7)
	for i,m in d.scenes do
		local track=L.track(elapsed,i,d.fall.ranks[i])
		local xpos=track*spacing
		if d.chosen==i then xpos*=1-k elseif d.chosen then xpos+=math.sign(xpos)*k*1.9 end
		local hover=if x.p.reduced then 0 else .09*math.sin(4*t+i)
		local pos=stage*f(xpos,2.22+hover,0)
		m:PivotTo(pos*a(0,-.1*xpos,0))
		if x.phase=="reveal" then continue end
		local point=cam:WorldToScreenPoint(pos:PointToWorldSpace(v(0,1.78,0)))
		local badge=d.labels[i]
		local xy=(Vector2.new(point.X,point.Y)-x.root.AbsolutePosition)/x.scale
		local margin=badge.Size.X.Offset*.5+3
		UI.center(badge,math.clamp(xy.X,margin,math.max(margin,x.w-margin)),xy.Y)
		badge.BackgroundColor3=G.color(if hit==i then "25465c" else UI.ink)
		badge.Visible=math.abs(track)<1.4 and xy.X>margin*.73 and xy.X<x.w-margin*.73 and not d.sent
	end
	if x.phase=="reveal" then return end
	local remaining=1-elapsed/C.GrabTime
	d.bar.Size=UDim2.new(remaining,-4*remaining,0,9)
	d.bar.BackgroundColor3=G.color(if remaining<.26 then UI.red else UI.mint)
	if d.sent then
		d.hint.Text=x.tr("hold")
	elseif not d.auto then
		d.hint.Text=if hit then x.tr("pass") else x.tr("grab")
		d.hint.TextColor3=G.color(if hit then UI.gold else UI.white)
	end
end
local function revealFrame(x:any,t:number)
	local d=x.d
	local r=d.result
	local u=t-d.revealStart
	local reduced=x.p.reduced
	if u<.32 and not reduced then
		grabFrame(x,t)
		return
	end
	if not d.bagged then
		d.bagged=true
		for _,m in d.scenes do m.Parent=nil end
		d.top.Parent=d.world d.bottom.Parent=d.world
	end
	filmCamera(x,0,.32*smooth(u))
	local rise=smooth((u-.32)/.51)
	local drop=smooth((u-.81)/.46)
	local y=2.31+4*rise-3.8*drop
	local pull=ease((u-1.34)/.47)
	local angle=if reduced then 0 else math.sin(31*u)*.12*drop*(1-pull)
	local shell=stage*f(0,y,0)*a(0,0,angle)
	pose(x,stage*f(0,4.66+rise*12+12*smooth((u-1.21)/.48),0),1-smooth((u-.57)/.26))
	-- A tall viewport can still see offstage parts. Remove the shell and retract
	-- the claw completely once the capsule has opened.
	if u<1.81 then
		d.top:PivotTo(shell*f(0,13*pull,0)*a(pull,0,.83*pull))
		d.bottom:PivotTo(shell*f(0,-4*pull,0))
	elseif d.top.Parent then
		d.top.Parent=nil d.bottom.Parent=nil
	end
	d.lift.Visible=u<1.29 or (d.palette~=nil and u>=1.34 and u<1.76)
	if u<1.34 then return end
	if d.palette then
		local tier=C.Rarity[L.rank(r.creature.species)]
		if u<1.76 then
			d.lift.Text=T.label(tier,x.th)
			d.lift.TextColor3=G.color(tier.color)
		else
			for _,entry in d.palette do
				entry.part.Color=entry.color
				entry.part.Material=entry.material
			end
			d.palette=nil
		end
	end
	if not d.burst then
		d.burst=true d.pet.Parent=d.world
		x.sound("reveal")
		flash(x,C.Rarity[L.rank(r.creature.species)].color)
	end
	d.rays.Visible=not reduced
	d.rays.Rotation=(u-1.34)*5
	d.copy.Visible=u>1.76
	local grow=ease((u-1.34)/.58)
	local size=smooth((u-2.01)/.4)
	local scale=d.petScale*(1+(d.finalScale-1)*size)*math.max(.03,grow)
	if u<2.55 or not d.shine then d.pet:ScaleTo(scale) end
	if u>2.47 and not d.shine then
		d.shine=true
		if r.creature.mutation>1 then flash(x,C.Mutations[r.creature.mutation].color) x.sound("special") end
	end
	local spin=if reduced then 0 else (1-grow)*pi*1.95+.35*math.sin(u*1.63)
	local bob=if reduced then 0 else .13*math.sin(u*3)
	d.pet:PivotTo(stage*f(0,4.98+bob,1.4)*a(.04,spin,0)*f(-d.center.Position*scale))
	local tags=if u>=2 then T.label(C.Sizes[r.creature.size],x.th) else ""
	if u>=2.47 then tags..="  •  "..T.label(C.Mutations[r.creature.mutation],x.th) end
	d.flavor.Text=tags
end
function D.update(x:any,t:number)
	local d=x.d
	if x.phase=="meter" then
		local delta=(d.frozen or t)-d.start
		local value=L.meter(delta)
		d.marker.Position=off(-14,1.5+(1-value)*d.needleHeight)
		d.read.Text=tostring(math.floor(value*100)).."%"
		d.read.TextColor3=G.color(C.Grades[L.grade(delta)].color)
	elseif x.phase=="fall" then
		fallFrame(x,t)
		if x.phase=="grab" then grabFrame(x,t) end
	elseif x.phase=="grab" or x.phase=="lift" then grabFrame(x,t)
	elseif x.phase=="reveal" then revealFrame(x,t) end
end
return D
