--!strict
local S=game.ReplicatedStorage.CTT
local C=require(S.Config)
local L=require(S.Logic)
local T=require(S.Language)
local UI=require(script.Parent.UI)
local H={}
local col=UI.color
local off=UDim2.fromOffset
local function mark(btn:TextButton,icon:string,size:number)
	UI.icon(btn,icon,btn.Size.X.Offset/2-size/2,5,size)
	local t=(btn:FindFirstChild("Rim") :: Frame):FindFirstChild("Title") :: TextLabel
	t.Position=off(3,btn.Size.Y.Offset-32)
	t.Size=off(btn.Size.X.Offset-6,24)
end
local function drawStats(x:any,y:number)
	local h=x.hudData
	local compact=x.compact
	local w=if compact then 167 else 196
	local height=if compact then 64 else 78
	local wallet=UI.pad(x.hud,17,y,w,height,"242048",18)
	wallet.Name="Wallet"
	UI.icon(wallet,"coin",7,height/2-21,42)
	h.cash=UI.text(wallet,"",54,4,w-60,height*.54,if compact then 26 else 31,UI.gold,"left")
	h.income=UI.text(wallet,"",54,height*.52,w-61,height*.39,19,UI.mint,"left",UI.bold)
	local watch=UI.pad(x.hud,17,y+height+11,w,height,"242048",18)
	watch.Name="Power"
	UI.icon(watch,"clock",8,if compact then 6 else 10,36)
	UI.text(watch,x.tr("power"),51,4,w-56,height*.34,18,UI.pale,"left",UI.bold)
	h.power=UI.text(watch,"",51,height*.31,w-58,height*.45,27,UI.white,"left")
	local bg=UI.frame(watch,"Gauge",11,height-16,w-22,9,UI.ink,7)
	h.xp=UI.frame(bg,"XP",0,0,0,9,UI.sky,7)
	UI.fade(h.xp,"a6faff","5fd7ff",0)
	local inspect=UI.hit(watch,"Wind",0,0,w,height,function() x.fire("move","wind") end,5)
	inspect.Selectable=true
end

function H.draw(x:any)
	local parent=x.hud
	parent:ClearAllChildren()
	local h:any={}
	x.hudData=h
	local p=x.p
	local w,height=x.w,x.h
	local compact=x.compact
	local small=w<755
	local cx=w*.5
	local top=if small and not compact then 83 else 19
	local plateWidth=if small then 265 else 318
	local goal=UI.pad(parent,cx-plateWidth/2,top,plateWidth,if compact then 52 else 60,"27204e",22)
	goal.Name="Goal"
	goal.BackgroundTransparency=.055
	local era=L.era(L.power(p.level))
	local target=C.Eras[era+1]
	local caption=if L.power(p.level)>=C.NextGate then x.tr("sealed") elseif target then x.tr("next").."  "..x.label(target).."   •   "..target.gate else x.tr("all")
	UI.icon(goal,"star",13,if compact then 12 else 16,28,UI.gold)
	UI.text(goal,caption,44,3,plateWidth-54,if compact then 45 else 52,if compact then 20 else 23,UI.paper)
	h.storm=UI.text(parent,"",cx-182,top+(if compact then 54 else 63),364,31,19,UI.white,nil,nil,2.1)
	drawStats(x,if small and not compact then 178 else 82)
	local size=if compact then 56 else 60
	local cfg=UI.btn(parent,"Settings","",w-size-15,15,size,size,"726ab7","463d8a",function() x.open("settings") end)
	UI.icon(cfg,"gear",(size-32)/2,(size-38)/2,32)
	local odds=UI.btn(parent,"Odds",x.tr("odds"),w-size-117,15,91,size,"edf2ff","b7b1ff",function() x.open("odds") end,19)
	if small then odds.Visible=false end
	local tabW=if compact then 83 else 96
	local tabH=if compact then 68 else 84
	local first=if compact then 82 else math.clamp(.205*height,100,182)
	local gap=if compact then 10 else 13
	for i,k in {"shop","museum","index","quests"} do
		local bright={"ffea7b","a5fbff","ffc0fc","cffe84"}
		local dim={"ff9d29","44cbff","b482fa","6be094"}
		local bx=w-tabW-19
		local by=first+(i-1)*(tabH+gap)
		if compact and height<520 then bx=w-17-tabW-((i-1)%2)*(tabW+10) by=first+math.floor((i-1)/2)*(tabH+gap) end
		local b=UI.btn(parent,k,x.tr(k),bx,by,tabW,tabH,bright[i],dim[i],function()
			x.open(k,if k=="shop" then (if p.clock==1 then "clock" else "claw") elseif k=="museum" then "show" else nil)
		end,if compact then 16 else 18)
		mark(b,k,if compact then 33 else 43)
		if k=="quests" then
			h.alert=UI.frame(b,"Ready",-4,-4,22,22,UI.red,14,6)
			UI.stroke(h.alert,UI.ink,2)
			UI.text(h.alert,"!",0,-1,22,22,18,UI.white)
		end
	end

	local dh=if compact then 70 else 88
	local dw=if small then 182 elseif compact then 206 else 248
	local offset=if compact then 16 else 30
	local by=height-dh-offset
	local side=if small then 77 elseif compact then 94 else 111
	h.drop=UI.btn(parent,"Drop",x.tr("drop"),cx-dw*.5,by,dw,dh,"fff479","ff9a30",x.action,if compact then 35 else 42)
	local title=h.drop.Rim.Title
	title.Position=off(dh*.78,0) title.Size=off(dw-dh*.94,dh-7)
	UI.icon(h.drop,"claw",dw*.057,dh*.14,dh*.61,"ffffff")
	local bottom=by+7
	local label=if x.winding then "well" else "wind"
	local warp=UI.btn(parent,"Travel",x.tr(label),cx-dw*.5-side-15,bottom,side,dh-7,"9bfff1","1ad7bd",function()
		x.fire("move",if x.winding then "well" else "wind")
	end,if compact then 16 else 20)
	mark(warp,if x.winding then "star" else "wind",if compact then 30 else 40)
	local ready=p.drops>=C.AutoAfter
	local auto=UI.btn(parent,"Auto",x.tr("auto"),cx+dw*.5+15,bottom,side,dh-7,if p.auto then "8dffbd" else "c5c4ff",if p.auto then "39dba0" else "8789ea",function()
		if not ready then x.toast(x.tr("unlockAuto").."   "..p.drops.."/"..C.AutoAfter) else x.fire("auto",not p.auto) end
	end,if compact then 16 else 20)
	if ready then
		UI.text(auto,string.upper(if p.auto then x.tr("on") else x.tr("off")),0,3,side,dh*.45,19,UI.ink)
		local tt=auto:FindFirstChild("Rim") :: Frame
		local tx=tt:FindFirstChild("Title") :: TextLabel
		tx.Position=off(3,dh-40) tx.Size=off(side-6,24)
	else mark(auto,"lock",if compact then 28 else 38) end
	local infoHeight=if compact then 56 else 57
	h.cta=UI.btn(parent,"Guide","",cx-166,by-infoHeight-13,332,infoHeight,"fffdf5","ffdb86",function()
		if p.drops==0 then x.action()
		elseif p.clock==1 and p.cash>=60 then x.fire("buy","clock",2)
		elseif era>=2 and p.drops<2 then x.action()
		elseif era>=2 and p.drops>=2 and p.claw==1 and p.cash>=C.Claws[2].price then x.open("shop","claw")
		elseif not x.winding then x.fire("move","wind")
		else x.open("shop","clock") end
	end,if compact then 19 else 22)
	h.ctaText=h.cta.Rim.Title
	h.prompt=UI.text(parent,"",cx-206,by-56,412,41,if compact then 20 else 25,UI.white,nil,nil,2.5)
	local underStats=not compact and w<666
	h.gear=UI.btn(parent,"GoldenGear",x.tr("gear"),if underStats then 17 else cx-113,if underStats then 362 else height*.37,226,74,"fffb8e","ff913e",function() x.fire("gear",x.gear) end,20)
	UI.icon(h.gear,"gear",9,12,44,"fff7c5")
	h.gear.Rim.Title.Position=off(57,3) h.gear.Rim.Title.Size=off(164,62)
	h.gear.Visible=false
	h.gear.ZIndex=10
	h.era=era
	h.last=0
	H.update(x,workspace:GetServerTimeNow())
end

function H.update(x:any,t:number)
	local p=x.p
	local h=x.hudData
	if not h or t<h.last+.09 then return end
	h.last=t
	h.cash.Text="$"..L.format(p.cash)
	h.income.Text="+$"..L.format(x.income)..x.tr("sec")
	h.power.Text=L.comma(L.power(p.level))
	h.xp.Size=UDim2.fromScale(if p.level>=C.MaxLevel then 1 else math.clamp(p.xp/L.xp(p.level),0,1),1)
	local active,left=L.storm(t)
	h.storm.Text=x.tr(if active then "storm" else "stormIn").."   "..T.time(left)
	h.storm.TextColor3=col(if active then "ffbbfc" else UI.white)
	h.alert.Visible=false
	for _,q in p.quests do if not q.claimed and q.progress>=C.Missions[q.mission].goal then h.alert.Visible=true break end end
	local hint=""
	if p.drops==0 then hint=x.tr("first")
	elseif p.clock==1 and p.cash>=60 then hint=x.tr("upClock").."  •  $60"
	elseif h.era>=2 and p.drops<2 then hint=x.tr("castle")
	elseif h.era>=2 and p.drops>=2 and p.claw==1 and p.cash>=C.Claws[2].price then hint=x.tr("newClaw").."  •  $"..C.Claws[2].price
	elseif not x.winding and h.era==1 then hint=x.tr("train") end
	h.cta.Visible=hint~=""
	h.ctaText.Text=hint
	h.prompt.Visible=hint=="" and x.winding
	if h.prompt.Visible then
		local tag=if p.level>=C.MaxLevel then x.tr("max") elseif x.boost>t then x.tr("boost") else x.tr("winding")
		local xp=C.Clocks[p.clock].xp*(if x.boost>t then 2 else 1)
		h.prompt.Text=if p.level>=C.MaxLevel then tag else tag.."   +"..L.format(xp).." XP"..x.tr("sec").."   •   "..L.format(p.xp).."/"..L.format(L.xp(p.level))
	end
	h.gear.Visible=x.gearUntil>t and x.winding
	if h.gear.Visible and not p.reduced then h.gear.gear.Rotation=(t*92)%360 end
	if not p.reduced and p.drops==0 then h.drop.Press.Scale=1+math.sin(t*4.2)*.032 end
end
return H
