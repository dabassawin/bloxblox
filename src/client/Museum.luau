--!strict
-- Only display records replicate to visitors. Each client animates nearby exhibits.
local S=game.ReplicatedStorage.CTT
local C=require(S.Config)
local A=require(S.Layout)
local L=require(S.Logic)
local G=require(S.Shape)
local T=require(S.Language)
local Machines=require(S.Machines)
local Species=require(S.Species)
local UI=require(script.Parent.UI)
local M={}
local f,a,v=CFrame.new,CFrame.Angles,Vector3.new
local function marker(m:Model,pose:CFrame,name:string,subtitle:string,c:string,width:number,distance:number):any
	local pivot=G.box(m,"ffffff",v(.1,.1,.1),pose)
	pivot.Name="Label" pivot.Transparency=1 pivot.CastShadow=false
	local bb=Instance.new("BillboardGui")
	bb.Name="ExhibitLabel"
	bb.Size=UDim2.fromOffset(width,46)
	bb.MaxDistance=distance bb.LightInfluence=0 bb.AlwaysOnTop=false
	bb.Enabled=false
	bb.Parent=pivot
	UI.text(bb,name,0,0,width,25,19,c,nil,nil,2)
	UI.text(bb,subtitle,0,23,width,23,17,UI.mint,nil,nil,2)
	return {gui=bb,part=pivot,w=width,distance=distance}
end
local function buildPlot(x:any,seat:number,data:any):any
	local m=G.model(nil,"Exhibit_"..seat)
	local plot=A.plot(seat)
	local name=if x.info and seat==x.info.seat then x.tr("museum").."  •  "..data.name else data.name
	local title=marker(m,plot*f(0,9.5,-9.8),name,"","ffe376",222,45)
	return {data=data,model=m,title=title,animals={},seat=seat,slots=C.StartPlinths,clock=0}
end
local function display(p:any,i:number,c:L.Catch):any
	local cf=A.plinth(p.seat,i)
	local current=G.model(nil,"Display_"..i)
	local animal=Species.build(c.species,c.mutation)
	local _,size=animal:GetBoundingBox()
	local k=math.min(3.92/size.X,4.13/size.Y,3.97/size.Z)*C.Sizes[c.size].scale^.56
	animal:ScaleTo(k)
	local center,bb=animal:GetBoundingBox()
	local offset=animal:GetPivot():PointToObjectSpace(center.Position)
	local h=if i>6 then 1.12 else .96
	local pad=cf*f(0,h+bb.Y*.5+.1,0)
	animal:PivotTo(pad*f(-offset))
	animal.Parent=current
	local rank=C.Rarity[L.rank(c.species)]
	G.disc(current,rank.color,3.48,.08,cf*f(0,h,0),Enum.Material.Neon)
	local tag=marker(current,cf*f(0,h+bb.Y+.93,0),T.name(c.species,p.th),"+$"..L.format(L.earn(c))..T.get("sec",p.th),rank.color,162,32)
	current.Parent=p.model
	return {holder=current,tag=tag,model=animal,cf=pad,offset=offset,id=c.id}
end
local function hideClock(x:any,seat:number,hide:boolean)
	if not x.world then return end
	local booth=x.world:FindFirstChild("Gallery"..seat)
	local clock=if booth then booth:FindFirstChild("BaseClock") else nil
	if clock then
		for _,p in clock:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier=if hide then 1 else 0 end end
	end
end
function M.plot(x:any,seat:number,data:any,refresh:boolean?)
	local old=x.plots[seat]
	if old and (not data or refresh or old.data.uid~=data.uid) then
		old.model:Destroy()
		x.plots[seat]=nil
		old=nil
	end
	if not data then hideClock(x,seat,false) return end
	local p=old or buildPlot(x,seat,data)
	p.th=x.th
	if p.clock~=data.clock then
		hideClock(x,seat,data.clock>1)
		if p.device then p.device:Destroy() p.device=nil end
		if data.clock>1 then
			local clock=Machines.clock(data.clock)
			clock:PivotTo(A.clock(seat)*a(0,math.pi-.29,0)*f(0,.92,-3.53))
			clock.Parent=p.model
			p.device=clock
		end
		p.clock=data.clock
	end
	for i=p.slots+1,data.slots do
		local cf=A.plinth(seat,i)
		G.disc(p.model,"ffcf45",4.09,.17,cf*f(0,.84,0))
		G.disc(p.model,"fff5cb",3.82,.11,cf*f(0,.99,0))
	end
	p.slots=data.slots
	-- Compare stable catch IDs so storage-only updates do no geometry work.
	for i=1,data.slots do
		local c=data.pieces[i]
		local current=p.animals[i]
		if current and (not c or c.id~=current.id) then
			current.holder:Destroy()
			p.animals[i]=nil
		end
		if c and not p.animals[i] then p.animals[i]=display(p,i,c) end
	end
	p.data=data
	if not old then p.model.Parent=workspace end
	x.plots[seat]=p
end
local function localizeSigns(x:any)
	for label,key in x.signs or {} do
		if label.Parent then label.Text=string.upper(x.tr(key)) end
	end
end
function M.refresh(x:any)
	localizeSigns(x)
	for seat,p in table.clone(x.plots) do M.plot(x,seat,p.data,true) end
end
local function prompt(x:any,cf:CFrame,name:string,key:string)
	local part=G.box(x.waypoints,"ffffff",v(.2,.2,.2),cf)
	part.Name=name part.Transparency=1 part.CastShadow=false
	local prompt=Instance.new("ProximityPrompt")
	prompt.RequiresLineOfSight=false
	prompt.MaxActivationDistance=8.5
	prompt.ActionText=x.tr(key)
	prompt.ObjectText=""
	prompt.KeyboardKeyCode=Enum.KeyCode.F
	prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
	prompt.Parent=part
	prompt.Triggered:Connect(function()
		if x.menu or x.phase~="plaza" then return end
		x.open(key,if key=="shop" then "clock" else "show")
	end)
	table.insert(x.prompts,{prompt=prompt,key=key})
end
function M.attach(x:any)
	x.prompts={}
	x.waypoints=G.model(workspace,"MuseumPrompts")
	for i=1,C.Seats do
		prompt(x,A.plot(i)*f(12,4,-20),"Shop","shop")
	end
	prompt(x,A.plot(x.info.seat)*f(0,3,-4),"MyMuseum","museum")
	task.spawn(function()
		local world=workspace:WaitForChild("TimeHarbor",30)
		if not world then return end
		x.world=world
		x.signs={}
		local translations={SHOP="shop",MUSEUM="museum",WIND="wind"}
		for i=1,C.Seats do
			local gallery=world:WaitForChild("Gallery"..i,12)
			if gallery then
				for _,item in gallery:GetDescendants() do
					if item:IsA("TextLabel") and translations[item.Text] then x.signs[item]=translations[item.Text] end
				end
			end
		end
		localizeSigns(x)
		for seat,data in x.plots do hideClock(x,seat,data.data.clock>1) end
		local well=world:WaitForChild("Well",30)
		if well then
			x.well=well
			x.vortex={}
			for _,p in well.TimeVortex:GetChildren() do
				if p:IsA("BasePart") and p.Name=="Disc" then table.insert(x.vortex,{p=p,base=p.Color}) end
			end
		end
	end)
end
function M.prompts(x:any)
	for _,obj in x.prompts or {} do obj.prompt.Enabled=x.phase=="plaza" and not x.menu obj.prompt.ActionText=x.tr(obj.key) end
end
-- Billboard offsets use device pixels, while the HUD uses scaled drawing units.
-- Check only nearby galleries. Keep the most central unobstructed names.
local function updateLabels(x:any,cam:Camera,t:number)
	if t<(x.nextLabels or 0) then return end
	x.nextLabels=t+.1
	local s=x.scale
	local w,h=cam.ViewportSize.X,cam.ViewportSize.Y
	local top=(if x.compact then 108 elseif x.w<755 then 181 else 116)*s
	local bottom=h-(if x.compact then 99 else 133)*s
	local hudLeft=if x.compact then 192 else 222
	local hudRight=if x.compact and x.h<520 then 201 else 126
	local narrow=x.w<630
	local options={}
	local function consider(tag:any)
		if not tag then return end
		local pos=tag.part.CFrame.Position
		if x.menu or (cam.CFrame.Position-pos).Magnitude>tag.distance then tag.gui.Enabled=false return end
		local pt,on=cam:WorldToViewportPoint(pos)
		local width=tag.w*.5+4
		local safe=on and pt.Y>top+23 and pt.Y<bottom-23 and pt.X>width and pt.X<w-width
		if safe and pt.Y<(if narrow then 370 else 245)*s and pt.X-width<hudLeft*s then safe=false end
		if safe and pt.Y<(if x.compact and x.h<520 then 245 else 535)*s and pt.X+width>w-hudRight*s then safe=false end
		if not safe then tag.gui.Enabled=false return end
		table.insert(options,{tag=tag,x=pt.X,y=pt.Y,half=width,score=math.abs(pt.X-w/2)+.34*math.abs(pt.Y-h*.45)})
	end
	for _,p in x.plots do
		consider(p.title)
		for _,o in p.animals do consider(o.tag) end
	end
	table.sort(options,function(l:any,r:any) return l.score<r.score end)
	local shown={}
	for _,e in options do
		local fits=true
		for _,other in shown do
			if math.abs(other.x-e.x)<e.half+other.half and math.abs(other.y-e.y)<52 then fits=false break end
		end
		e.tag.gui.Enabled=fits
		if fits then table.insert(shown,e) end
	end
end
function M.update(x:any,t:number)
	if t<(x.nextAnimate or 0) then return end
	x.nextAnimate=t+1/30
	local cam=workspace.CurrentCamera
	if not cam then return end
	updateLabels(x,cam,t)
	local well=x.well
	if well then
		local active=L.storm(t)
		if active~=x.activeStorm then
			x.activeStorm=active
			for _,q in x.vortex do
				q.p.Color=if active then q.base:Lerp(Color3.fromRGB(240,33,255),.65) else q.base
			end
		end
		if not x.p.reduced then
			well.TimeVortex:PivotTo(a(0,(t*.47)%(2*math.pi),0))
			well.Orbit:PivotTo(a(0,(-t*.38)%(2*math.pi),0))
			well.GrandClaw:PivotTo(f(0,13.07+math.sin(t*1.38)*.42,0)*a(0,(t*.26)%(2*math.pi),.034*math.sin(t*2)))
		end
	end
	if x.p.reduced then return end
	local camera=cam.CFrame.Position
	for _,plot in x.plots do
		if (camera-A.plot(plot.seat).Position).Magnitude<52 then
			for j,o in plot.animals do
				local k=t*1.81+j
				o.model:PivotTo(o.cf*f(0,.1*math.sin(k),0)*a(0,.21*math.sin(k*.67),.037*math.sin(k))*f(-o.offset))
			end
		end
	end
end
return M
