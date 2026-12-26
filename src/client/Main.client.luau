--!strict
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local gui=player:WaitForChild("PlayerGui")
local S=game:GetService("ReplicatedStorage"):WaitForChild("CTT")
local remote=S:WaitForChild("Channel") :: RemoteEvent
local C=require(S:WaitForChild("Config"))
local L=require(S:WaitForChild("Logic"))
local T=require(S:WaitForChild("Language"))
local A=require(S:WaitForChild("Layout"))
local UI=require(script.Parent:WaitForChild("UI"))
local D=require(script.Parent:WaitForChild("Drop"))
local H=require(script.Parent:WaitForChild("Hud"))
local M=require(script.Parent:WaitForChild("Menus"))
local Museum=require(script.Parent:WaitForChild("Museum"))
local Audio=require(script.Parent:WaitForChild("Soundscape"))
local function now() return workspace:GetServerTimeNow() end
local screen=Instance.new("ScreenGui")
screen.Name="ClawThroughTime"
screen.ResetOnSpawn=false
screen.DisplayOrder=12
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
screen.ClipToDeviceSafeArea=true
screen.Parent=gui
local root=UI.frame(screen,"Canvas",0,0,0,0)
local scaler=Instance.new("UIScale") scaler.Parent=root
local x:any={screen=screen,root=root,phase="plaza",winding=false,boost=0,gear=0,gearUntil=0,autoAt=0,th=false,
	menu=nil,plots={},tab="clock",page=1,era=1,scale=1,requestAt=0,p=nil}
x.hud=UI.layer(root,"PlazaHUD",2)
x.modal=UI.layer(root,"Panels",30)
x.notices=UI.layer(root,"Notices",44)
local locale=string.sub(player.LocaleId:lower(),1,2)
x.th=locale=="th"
UI.thai=x.th
x.tr=function(k:string):string return T.get(k,x.th) end
x.label=function(row:any):string return T.label(row,x.th) end
x.fire=function(k:string,...:any) remote:FireServer(k,...) end
local function size()
	local s=screen.AbsoluteSize
	x.scale=math.clamp(math.min(s.X/1010,s.Y/705),.8,1.45)
	x.w=math.round(s.X/x.scale)
	x.h=math.round(s.Y/x.scale)
	x.compact=x.h<586
	scaler.Scale=x.scale
	root.Size=UDim2.fromOffset(x.w,x.h)
end
size()
local loading=UI.layer(root,"Loading",60,UI.deep)
UI.fade(loading,"ffffff","a195d0")
UI.text(loading,"CLAW THROUGH TIME",0,0,x.w,x.h,58,UI.gold,nil,nil,4)
UI.text(loading,x.tr("loading"),0,67,x.w,x.h,23,UI.white)
x.toast=function(str:string,color:string?)
	x.notices:ClearAllChildren()
	local width=math.min(596,x.w-35)
	local top=if x.compact then 63 else 99
	local frame=UI.pad(x.notices,(x.w-width)/2,top,width,50,UI.ink,15)
	frame.BackgroundTransparency=.07
	UI.text(frame,str,11,2,width-22,44,22,color or UI.paper)
	frame.Position=UDim2.fromOffset((x.w-width)/2,top-25)
	UI.tween(frame,.2,{Position=UDim2.fromOffset((x.w-width)/2,top)},Enum.EasingStyle.Back)
	task.delay(2.7,function() if frame.Parent then frame:Destroy() end end)
end
x.redraw=function()
	if not x.p then return end
	H.draw(x)
	x.hud.Visible=x.phase=="plaza"
	Museum.prompts(x)
	x.modal:ClearAllChildren()
	x.modal.Visible=x.menu~=nil
	if x.menu then M.draw(x) end
end
x.open=function(name:string?,tab:string?)
	if x.phase~="plaza" and name~=nil and name~="odds" then return end
	x.menu=name
	if tab then x.tab=tab end
	x.selected=nil x.confirm=nil x.detail=nil x.swapping=false x.page=1
	if name=="index" then x.era=L.era(L.power(x.p.level)) end
	if name then x.sound("click") end
	x.redraw()
end
local function requestDrop(destination:number?)
	local t=now()
	if t<x.requestAt then return end
	x.requestAt=t+.85
	x.fire("drop",destination)
end
x.visitEra=function(era:number)
	if x.phase~="plaza" or not L.unlocked(x.p.level,era) then return end
	x.open(nil)
	requestDrop(era)
end
x.action=function()
	if not x.p or x.menu then return end
	if x.phase~="plaza" then D.press(x) return end
	requestDrop(nil)
end

local function look(where:string)
	local cam=workspace.CurrentCamera
	if not cam or not x.info then return end
	local plot=A.plot(x.info.seat)
	local cf=plot*CFrame.new(0,8.5,-12.5)
	local pos=plot:PointToWorldSpace(Vector3.new(0,6,-59))
	if where=="home" then
		cf=plot*CFrame.new(0,9,-22)
		pos=plot:PointToWorldSpace(Vector3.new(0,4,2))
	elseif where=="wind" then
		cf=plot*CFrame.new(-3,7.7,-24)
		pos=plot:PointToWorldSpace(Vector3.new(-10,3,-16))
	end
	cam.CFrame=CFrame.lookAt(cf.Position,pos)
end

D.prepare(x)
Audio.start(x)
local input=Instance.new("InputContext")
input.Name="MuseumControls"
input.Parent=gui
local function bind(name:string,keys:{Enum.KeyCode},fn:()->())
	local act=Instance.new("InputAction") act.Name=name act.Type=Enum.InputActionType.Bool act.Parent=input
	for _,k in keys do local b=Instance.new("InputBinding") b.Name=k.Name b.KeyCode=k b.Parent=act end
	act.Pressed:Connect(fn)
end
bind("Claw",{Enum.KeyCode.E,Enum.KeyCode.ButtonR2},x.action)
bind("Museum",{Enum.KeyCode.M},function() if x.p and x.phase=="plaza" then x.open(if x.menu then nil else "museum") end end)
bind("Close",{Enum.KeyCode.ButtonB,Enum.KeyCode.Backspace},function() if x.menu then x.open(nil) end end)
local function state(p:any,info:any)
	local first=x.p==nil
	local oldLanguage=x.th
	local oldPlot=x.info and x.info.seat
	x.p=p x.info=info x.income=info.income
	x.th=p.language=="th" or p.language=="" and locale=="th"
	UI.thai=x.th
	if first then
		loading:Destroy()
		Museum.attach(x)
		x.autoAt=now()+3
		x.era=L.era(L.power(p.level))
		look("well")
		if info.offline>0 then x.toast(x.tr("offline").."   +$"..L.format(info.offline),UI.mint) end
	end
	if x.th~=oldLanguage or not oldPlot then Museum.refresh(x) end
	x.redraw()
	if x.phase~="plaza" and x.phase~="reveal" then D.resize(x) end
end
local function message(kind:string,a:any,b:any,c:any,destination:any)
	if kind=="state" then state(a,b)
	elseif kind=="plot" then Museum.plot(x,a,b)
	elseif not x.p then return
	elseif kind=="pulse" then
		local p=x.p
		local oldEra=L.era(L.power(p.level))
		local oldLevel=p.level
		p.cash=a.cash p.level=a.level p.xp=a.xp p.quests=a.quests
		if not a.winding then x.gearUntil=0 end
		local changed=x.winding~=a.winding
		x.winding=a.winding x.boost=a.boost
		if oldLevel~=p.level and (x.menu=="odds" or x.menu=="index" and (x.detail or L.era(L.power(p.level))~=oldEra)) then x.redraw() end
		local current=L.era(L.power(p.level))
		if current~=oldEra then
			x.toast(x.label(C.Eras[current]).."  "..x.tr("open"),UI.gold)
			x.sound("upgrade")
		elseif p.level>oldLevel then x.sound("tick") end
		if (oldLevel~=p.level or changed) and x.phase=="plaza" then H.draw(x) end
	elseif kind=="notice" then
		x.toast(x.tr(a)..(if b and b>0 then "  +$"..L.format(b) else ""),if a=="bought" then UI.mint else UI.paper)
		if a=="bought" or a=="claimed" then x.sound("upgrade") end
		if a=="full" then x.open("museum","storage") end
	elseif kind=="gear" then
		x.gear=a x.gearUntil=b
		if x.phase=="plaza" then H.draw(x) end
	elseif kind=="boost" then x.gearUntil=0 x.boost=a x.sound("upgrade") H.draw(x)
	elseif kind=="look" then look(a)
	elseif kind=="rare" then
		if x.phase=="plaza" then x.toast(a.." "..x.tr("found").." "..T.name(b,x.th).."  •  "..x.tr("one")..L.comma(c),UI.gold) end
	else
		local res=x.d.result
		D.message(x,kind,a,b,c,destination)
		x.hud.Visible=x.phase=="plaza"
		Museum.prompts(x)
		if kind=="meter" then x.notices:ClearAllChildren() x.winding=false x.gearUntil=0 end
		if kind=="done" then
			x.autoAt=now()+1.5
			x.redraw()
			if res and res.bonus>0 then
				x.toast(x.tr("perfect").."  +$"..L.format(res.bonus),UI.gold)
			elseif res and not res.displayed and not res.auto then
				x.toast(x.tr("toStorage"),UI.mint)
			end
		end
	end
end
remote.OnClientEvent:Connect(message)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	size()
	if x.p then x.redraw() D.resize(x) end
end)
RunService:BindToRenderStep("CTTTheater",Enum.RenderPriority.Camera.Value+1,function()
	if not x.p then return end
	local t=now()
	if x.phase=="plaza" then
		H.update(x,t)
		Museum.update(x,t)
		if x.p.auto and not x.menu and t>=x.autoAt then x.autoAt=t+2 x.action() end
	else D.update(x,t) end
	if x.menu then M.update(x,t) end
end)
x.fire("ready")
task.spawn(function()
	while not x.p do task.wait(3) if not x.p then x.fire("ready") end end
end)
