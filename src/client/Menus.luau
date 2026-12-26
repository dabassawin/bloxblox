--!strict
-- Viewport inventory and progression panels. Every mutation goes through the server.
local S=game.ReplicatedStorage.CTT
local C=require(S.Config)
local L=require(S.Logic)
local T=require(S.Language)
local Species=require(S.Species)
local Machines=require(S.Machines)
local UI=require(script.Parent.UI)
local M={}
local u=UDim2.fromOffset
local mint={"9bffdf","3ed9b6"}
local gold={"fff189","ffaa3e"}
local soft={"ccc1ff","9380dc"}
local locked={"c0bbda","958fb6"}
local red={"ffb2a1","ff6583"}
local ink=UI.ink
local panel=UI.card
local function button(p:Instance,key:string,caption:string,x:number,y:number,w:number,h:number,palette:{string},cb:()->(),size:number?):TextButton
	return UI.btn(p,key,caption,x,y,w,h,palette[1],palette[2],cb,size or 20)
end
local function rule(x:any,y:number)
	UI.frame(x.body,"Line",0,y,x.bw,2,UI.line,1)
end
local function row(x:any,y:number,height:number,c:string?):Frame
	return UI.frame(x.body,"Row",1,y,x.bw-2,height,c or panel,16)
end
local function funds(x:any,kind:string,nextTier:number,cost:number,parent:Instance,bx:number,by:number,bw:number,caption:string?)
	local function update(buttonObj:TextButton)
		local ready=x.p.cash>=cost
		local palette=if ready then mint else gold
		local rim=buttonObj:FindFirstChild("Rim") :: Frame
		local cap=rim:FindFirstChild("Cap") :: Frame
		local fill=cap:FindFirstChildOfClass("UIGradient") :: UIGradient
		fill.Color=ColorSequence.new(UI.color(palette[1]),UI.color(palette[2]))
		rim.BackgroundColor3=UI.color(palette[2]):Lerp(UI.color(ink),.37)
	end
	local b=button(parent,"Buy"..kind,(caption or x.tr("buy")).."  $"..L.format(cost),bx,by,bw,58,gold,function()
		x.fire("buy",kind,nextTier)
	end,19)
	update(b)
	x.buttonsUpdate=update x.buyButton=b
end
local function tabs(x:any,keys:{string},y:number)
	local w=(x.bw-12*(#keys-1))/#keys
	for i,k in keys do
		local title=x.tr(k)
		if k=="show" then title..="  "..#x.p.display.."/"..x.p.slots end
		if k=="storage" then title..="  "..(#x.p.creatures-#x.p.display).."/"..C.Storage end
		button(x.body,"Tab_"..k,title,(i-1)*(w+12),y,w,56,if x.tab==k then gold else soft,function()
			x.open(x.menu,k)
		end,21)
	end
end
local function arrows(x:any,y:number,caption:string,index:number,n:number,cb:(number)->())
	local w=x.bw
	button(x.body,"Previous","‹",0,y,66,56,soft,function() cb((index-2)%n+1) end,31)
	UI.text(x.body,caption,76,y,w-152,49,26,UI.paper)
	button(x.body,"Next","›",w-66,y,66,56,soft,function() cb(index%n+1) end,31)
end
local function shop(x:any):number
	local p=x.p
	if x.tab~="claw" and x.tab~="clock" and x.tab~="slots" then x.tab="clock" end
	tabs(x,{"clock","claw","slots"},3)
	local w=x.bw
	local kind=x.tab
	if kind=="slots" then
		local status=row(x,78,144)
		UI.icon(status,"museum",19,30,77)
		UI.text(status,tostring(p.slots).."/"..tostring(C.StartPlinths+#C.PlinthCost).."  "..x.tr("slots"),113,10,w-130,54,32,UI.gold,"left")
		UI.text(status,x.tr("earned").."  +$"..L.format(x.income)..x.tr("sec"),113,64,w-129,36,21,UI.mint,"left")
		UI.text(status,x.tr("bonus").."  +"..tostring(L.sets(p.index)*10).."%",113,97,w-124,29,17,UI.pale,"left",UI.bold)
		for i,cost in C.PlinthCost do
			local tier=i+C.StartPlinths
			local r=row(x,237+(i-1)*80,71)
			UI.text(r,x.tr("slot").." "..tier,17,7,w-233,55,23,UI.paper,"left")
			if tier==p.slots+1 then funds(x,"slots",tier,cost,r,w-196,6,182)
			else UI.text(r,if tier<=p.slots then x.tr("owned") else "$"..L.format(cost),w-203,7,182,55,21,if tier<=p.slots then UI.mint else UI.pale,"right") end
		end
		return 724
	end
	local items:any=if kind=="clock" then C.Clocks else C.Claws
	local current=if kind=="clock" then p.clock else p.claw
	-- Show the next upgrade above the list so a player never needs to scroll to buy.
	local order={math.min(current+1,#items)}
	for j=1,#items do if j~=order[1] then table.insert(order,j) end end
	for i,tier in order do
		local item=items[tier]
		local first=i==1
		local h=if first then 143 else 98
		local y=if first then 77 else 233+(i-2)*109
		local r=row(x,y,h,if first then "493976" else panel)
		if first then UI.stroke(r,"9b7be8",2) end
		local dim=if first then 128 else 89
		local width=if w<570 then 86 else dim
		local model=if kind=="claw" then Machines.claw(tier).model else Machines.clock(tier)
		UI.preview(r,model,6,(h-dim)/2,width,dim)
		local px=width+18
		local bw=math.min(190,w*.32)
		local tw=w-bw-px-29
		local title=x.label(item)
		local detail=if kind=="claw" then "×"..L.format(item.luck).." "..x.tr("luck") else L.format(item.xp).." "..x.tr("perTurn")
		UI.text(r,x.tr("tier").." "..tier,px,h/2-42,tw,23,16,UI.pale,"left",UI.bold)
		UI.text(r,title,px,h/2-20,tw,37,if first then 29 else 24,item.color,"left")
		UI.text(r,detail,px,h/2+16,tw,29,18,UI.paper,"left",UI.bold)
		if tier==current+1 then
			funds(x,kind,tier,item.price,r,w-bw-14,h/2-27,bw)
		elseif tier<=current then
			UI.text(r,if tier==current then x.tr("active") else x.tr("owned"),w-bw-24,h/2-23,bw,45,21,if tier==current then UI.mint else UI.pale,"right")
		else
			UI.text(r,"$"..L.format(item.price),w-bw-24,h/2-21,bw,40,21,UI.pale,"right")
		end
	end
	return 240+(#items-1)*109
end

local function visit(x:any,where:string)
	x.open(nil) x.fire("move",where)
end
local function choose(x:any,id:number):number
	local p=x.p
	local map=L.lookup(p)
	local w=x.bw
	UI.text(x.body,x.tr("choose"),0,1,w,49,27,UI.paper)
	local wide=w>540
	local cols=if wide then 4 else 3
	local step=(w+10)/cols
	for i=1,p.slots do
		local left=(i-1)%cols*step
		local y=59+math.floor((i-1)/cols)*124
		local old=map[p.display[i]]
		local slot=math.min(i,#p.display+1)
		local b=UI.hit(x.body,"Plinth"..i,left,y,step-10,113,function()
			x.selected=nil x.swapping=false
			x.fire("place",id,slot)
		end)
		local r=UI.frame(b,"Tile",0,0,step-10,113,panel,13)
		local label=if old then T.name(old.species,x.th) else x.tr("empty")
		if old then UI.preview(r,Species.build(old.species,old.mutation),3,3,step-16,76) else UI.icon(r,"museum",step*.5-25,19,41) end
		UI.text(r,tostring(i).."  "..label,5,78,step-20,28,17,UI.paper)
	end
	local low=59+math.ceil(p.slots/cols)*124
	button(x.body,"Cancel",x.tr("cancel"),w/2-90,low,180,56,soft,function() x.swapping=false x.redraw() end)
	return low+64
end
local function details(x:any,c:L.Catch):number
	local p=x.p
	local w=x.bw
	local onShow=table.find(p.display,c.id)~=nil
	if x.swapping and not onShow then return choose(x,c.id) end
	local era,_,rank=L.species(c.species)
	local hue=C.Rarity[rank].color
	local r=row(x,3,239)
	local vw=math.floor(w*.41)
	UI.preview(r,Species.build(c.species,c.mutation),8,10,vw-8,213)
	local tw=w-vw-24
	local left=vw+3
	UI.text(r,x.label(C.Eras[era]),left,9,tw,31,19,UI.pale,"left")
	UI.text(r,T.name(c.species,x.th),left,43,tw,46,32,UI.paper,"left")
	UI.text(r,x.label(C.Rarity[rank]).."  •  "..x.tr("one")..L.comma(L.oneIn(c)),left,90,tw,32,20,hue,"left")
	UI.text(r,x.label(C.Sizes[c.size]).."  •  "..x.label(C.Mutations[c.mutation]),left,124,tw,32,20,UI.white,"left")
	UI.text(r,"+$"..L.format(L.earn(c))..x.tr("sec"),left,163,tw,58,36,UI.mint,"left")
	local bw=(w-14)/2
	if x.confirm then
		UI.text(x.body,x.tr("sellInfo"),0,265,w,37,19,UI.paper)
		button(x.body,"SellNow",x.tr("sellCheck").." $"..L.format(60*L.earn(c)),0,315,bw,62,red,function()
			x.confirm=false x.selected=nil x.fire("sell",c.id)
		end)
		button(x.body,"Cancel",x.tr("cancel"),bw+14,315,bw,62,soft,function() x.confirm=false x.redraw() end)
		return 400
	end
	if not onShow then
		button(x.body,"Display",x.tr("show"),0,270,bw,62,mint,function()
			if #p.display>=p.slots then x.swapping=true x.redraw() else x.selected=nil x.fire("place",c.id,#p.display+1) end
		end)
		button(x.body,"Sell",x.tr("sell").."  $"..L.format(60*L.earn(c)),bw+14,270,bw,62,gold,function() x.confirm=true x.redraw() end)
	else
		button(x.body,"Store",x.tr("take"),w*.19,270,w*.62,62,soft,function() x.selected=nil x.fire("place",c.id,0) end)
	end
	button(x.body,"Back","‹  "..x.tr("museum"),w*.24,352,w*.52,56,soft,function() x.selected=nil x.redraw() end)
	return 425
end
local function museum(x:any):number
	local p=x.p
	local w=x.bw
	local map=L.lookup(p)
	if x.selected and map[x.selected] then return details(x,map[x.selected]) end
	if x.tab~="storage" then x.tab="show" end
	local items:{L.Catch}={}
	local storage=x.tab=="storage"
	if storage then
		for i=#p.creatures,1,-1 do
			local c=p.creatures[i]
			if not table.find(p.display,c.id) then table.insert(items,c) end
		end
	else for _,id in p.display do table.insert(items,map[id]) end end
	local compact=x.compact and w>=540
	local cols=if w<550 or (compact and w<660) then 3 else 4
	local perPage=if compact then cols else 8
	local count=math.max(1,math.ceil(#items/perPage))
	x.page=math.clamp(x.page,1,count)
	local top=if compact then 97 else 179
	local leftEdge=0
	local income=x.tr("earned").."   +$"..L.format(x.income)..x.tr("sec").."     •     "..x.tr("bonus").."  +"..tostring(L.sets(p.index)*10).."%"
	if compact then
		-- Keep a full row of creatures on screen even on short landscape phones.
		local unit=(w-40)/100
		local a,b,c,d=unit*23,unit*25,unit*14,unit*20
		button(x.body,"Tab_show",x.tr("show").."  "..#p.display.."/"..p.slots,0,3,a,56,if storage then soft else gold,function() x.open("museum","show") end,18)
		button(x.body,"Tab_storage",x.tr("storage").."  "..(#p.creatures-#p.display).."/"..C.Storage,a+10,3,b,56,if storage then gold else soft,function() x.open("museum","storage") end,18)
		button(x.body,"Visit",x.tr("home"),a+b+20,3,c,56,soft,function() visit(x,"home") end,18)
		button(x.body,"Best",x.tr("best"),a+b+c+30,3,d,56,mint,function() x.fire("best") end,18)
		button(x.body,"More","+"..x.tr("slot"),a+b+c+d+40,3,w-a-b-c-d-40,56,gold,function() x.open("shop","slots") end,18)
		if count>1 then
			leftEdge=67
			income..="      •     "..x.page.."/"..count
		end
		UI.text(x.body,income,1,62,w-2,30,18,UI.mint)
	else
		tabs(x,{"show","storage"},3)
		local b=(w-22)/3
		button(x.body,"Visit",x.tr("home"),0,72,b,56,soft,function() visit(x,"home") end)
		button(x.body,"Best",x.tr("best"),b+11,72,b,56,mint,function() x.fire("best") end)
		button(x.body,"More","+"..x.tr("slot"),2*(b+11),72,b,56,gold,function() x.open("shop","slots") end)
		UI.text(x.body,income,1,138,w-2,31,19,UI.mint)
		if count>1 then
			arrows(x,top,tostring(x.page).."  /  "..count,x.page,count,function(j) x.page=j x.redraw() end)
			top+=64
		end
	end
	if #items==0 then
		if compact then
			UI.icon(x.body,"museum",w/2-29,top+3,58)
			UI.text(x.body,x.tr(if storage then "noStored" else "noDisplay"),13,top+69,w-26,41,20,UI.paper)
			return top+113
		end
		UI.icon(x.body,"museum",w/2-42,top+30,84)
		UI.text(x.body,x.tr(if storage then "noStored" else "noDisplay"),13,top+141,w-26,75,23,UI.paper)
		return top+229
	end
	local step=(w-2*leftEdge+12)/cols
	local h=if compact then math.clamp(x.bodyHeight-top-6,117,183) else math.clamp(step*1.03,147,176)
	if leftEdge>0 then
		local y=top+h*.5-32
		button(x.body,"Previous","‹",0,y,56,64,soft,function() x.page=(x.page-2)%count+1 x.redraw() end,31)
		button(x.body,"Next","›",w-56,y,56,64,soft,function() x.page=x.page%count+1 x.redraw() end,31)
	end
	local amount=math.min(perPage,#items-(x.page-1)*perPage)
	for i=1,amount do
		local c=items[i+(x.page-1)*perPage]
		local left=leftEdge+(i-1)%cols*step
		local y=top+math.floor((i-1)/cols)*(h+12)
		local btt=UI.hit(x.body,"Creature"..c.id,left+1,y,step-14,h,function()
			x.selected=c.id x.swapping=false x.redraw()
		end)
		local tile=UI.frame(btt,"Tile",0,0,step-14,h,panel,14)
		local hue=C.Rarity[L.rank(c.species)].color
		UI.stroke(tile,hue,1.9,.16)
		UI.preview(tile,Species.build(c.species,c.mutation),6,6,step-26,h-68)
		UI.text(tile,T.name(c.species,x.th),5,h-60,step-24,29,18,hue)
		UI.text(tile,"+$"..L.format(L.earn(c))..x.tr("sec"),5,h-31,step-24,25,19,UI.mint)
	end
	return if compact then top+h+5 else top+math.ceil(amount/cols)*(h+12)
end

local function panelLuck(x:any):(number,boolean)
	local storm=L.storm(workspace:GetServerTimeNow())
	if x.phase~="plaza" and x.d.fall then return x.d.fall.luck,x.d.fall.storm end
	local _,_,luck=L.depth(x.p.level,x.p.claw,x.p.drops,2,if x.phase=="meter" then x.d.destination else nil)
	return luck,storm
end
local function indexPanel(x:any):number
	local w=x.bw
	local era=C.Eras[x.era]
	arrows(x,0,x.label(era).."   •   "..L.comma(era.years).." "..x.tr("years"),x.era,#C.Eras,function(i)
		x.detail=nil x.era=i x.redraw()
	end)
	local count=0
	for i=1,8 do if x.p.index[tostring(8*(x.era-1)+i)] then count+=1 end end
	local unlocked=L.unlocked(x.p.level,x.era)
	local split=math.floor(w*.52)
	UI.text(x.body,x.tr("progress").."  "..count.."/8",3,65,split-8,29,22,if count==8 then UI.mint else UI.paper,"left")
	UI.text(x.body,x.tr("set"),3,94,split-8,29,18,if count==8 then UI.mint else UI.pale,"left")
	if unlocked then
		button(x.body,"DropHere",x.tr("dropHere"),split+4,67,w-split-4,56,mint,function()
			x.visitEra(x.era)
		end,21)
	else
		UI.text(x.body,x.tr("gate").."  "..era.gate,split+4,68,w-split-8,54,20,UI.gold,"right")
	end
	if x.detail then
		local id=x.detail
		local known=x.p.index[tostring(id)]
		local rank=L.rank(id)
		local r=row(x,138,247)
		local width=w*.41
		if known then UI.preview(r,Species.build(id,1),8,14,width-13,218)
		else UI.text(r,"?",8,10,width-13,213,98,UI.line) end
		local _,_,currentLuck=L.depth(x.p.level,x.p.claw,x.p.drops,2,x.era)
		local prob=L.odds(currentLuck)[rank]/(if rank<=2 then 2 else 1)
		local a=width+6
		local b=w-a-18
		UI.text(r,if known then T.name(id,x.th) else "???",a,18,b,43,29,UI.paper,"left")
		UI.text(r,x.label(C.Rarity[rank]),a,67,b,31,23,C.Rarity[rank].color,"left")
		UI.text(r,if unlocked then x.tr("chance").."  "..string.format("%.3f%%",100*prob) else x.tr("locked"),a,113,b,35,19,UI.pale,"left")
		UI.text(r,x.tr("base"),a,161,b,26,18,UI.pale,"left")
		UI.text(r,"+$"..L.format(era.base*C.Rarity[rank].income)..x.tr("sec"),a,186,b,38,29,UI.mint,"left")
		button(x.body,"Back","‹  "..x.tr("index"),w*.2,405,w*.6,57,soft,function() x.detail=nil x.redraw() end)
		return 480
	end
	local cols=if w<550 then 3 else 4
	local step=(w+12)/cols
	local h=math.clamp(step*1.1,143,184)
	for i=1,8 do
		local id=8*(x.era-1)+i
		local known=x.p.index[tostring(id)]
		local hue=C.Rarity[C.Ranks[i]].color
		local b=UI.hit(x.body,"Species"..id,1+(i-1)%cols*step,142+math.floor((i-1)/cols)*(h+13),step-14,h,function()
			x.detail=id x.redraw()
		end)
		local tile=UI.frame(b,"Tile",0,0,step-14,h,panel,15)
		UI.stroke(tile,hue,1.96,.13)
		local model=Species.build(id,1)
		if not known then
			for _,piece in model:GetChildren() do
				if piece:IsA("BasePart") then piece.Color=UI.color("17132e") piece.Material=Enum.Material.SmoothPlastic end
			end
		end
		UI.preview(tile,model,5,9,step-24,h-71)
		if not known then UI.text(tile,"?",5,11,step-24,h-74,32,"beb5fa") end
		UI.text(tile,if known then T.name(id,x.th) else "???",5,h-60,step-24,29,18,UI.paper)
		UI.text(tile,x.label(C.Rarity[C.Ranks[i]]),4,h-31,step-22,23,16,hue,nil,UI.bold)
	end
	return 148+math.ceil(8/cols)*(h+13)
end
local function percent(x:any,title:string,items:any,weights:{number},left:number,y:number,w:number):number
	local points=L.basisPoints(weights)
	UI.text(x.body,x.tr(title),left,y,w,35,22,UI.gold,"left")
	y+=41
	for i,p in points do
		local item=items[i]
		local bar=UI.frame(x.body,title..i,left,y,w,43,panel,9)
		UI.text(bar,x.label(item),8,2,w*.59-9,37,18,item.color or UI.white,"left")
		UI.text(bar,string.format("%.2f%%",p/100),w*.59,2,w*.41-8,37,17,UI.paper,"right",UI.bold)
		y+=49
	end
	return y
end
local function odds(x:any):number
	local w=x.bw
	local luck,storm=panelLuck(x)
	x.panelStorm=storm
	local starter=x.p.drops<2
	UI.text(x.body,x.tr("chance").."    •    "..x.tr(if starter then "starter" else "luck").."  ×"..L.format(luck),0,0,w,39,25,UI.mint)
	local items={{"rarity",C.Rarity,L.odds(luck)},{"size",C.Sizes,L.sizeOdds()},{"mutation",C.Mutations,L.mutationOdds(storm)}}
	local start=if x.phase=="plaza" or x.phase=="meter" then 76 else 47
	if start==76 then UI.text(x.body,x.tr("beforeDrop"),0,37,w,31,18,UI.pale) end
	local y=start
	if w>=647 then
		local colW=(w-24)/3
		for i,kind in items do
			local k:any=kind
			y=math.max(y,percent(x,k[1],k[2],k[3],(i-1)*(colW+12),start,colW))
		end
	else
		for _,kind in items do local k:any=kind y=percent(x,k[1],k[2],k[3],0,y,w)+10 end
	end
	rule(x,y+9)
	UI.text(x.body,x.tr("compare"),7,y+23,w-14,39,19,UI.pale)
	UI.text(x.body,x.tr("rescueInfo"),7,y+64,w-14,39,19,UI.paper)
	return y+117
end
local function quests(x:any):number
	local w=x.bw
	local p=x.p
	local reward=L.format(600*x.income)
	UI.text(x.body,x.tr("reward").."   •   $"..reward,0,1,w,39,22,UI.mint)
	x.resetTime=UI.text(x.body,"",0,41,w,32,18,UI.pale,nil,UI.bold)
	x.claimButtons={}
	for i,q in p.quests do
		local mission=C.Missions[q.mission]
		local r=row(x,83+(i-1)*107,98)
		local left=w-math.min(w*.32,183)-29
		UI.text(r,x.label(mission),15,6,left-24,43,23,UI.paper,"left")
		local bg=UI.frame(r,"Track",15,58,left-105,14,ink,7)
		local bar=UI.frame(bg,"Progress",0,0,0,14,UI.mint,7)
		local label=UI.text(r,"",left-82,43,75,41,18,UI.white,"right",UI.bold)
		local ready=q.progress>=mission.goal and not q.claimed and x.income>0
		local b=button(r,"Quest"..i,if q.claimed then x.tr("claimed") else x.tr("claim"),left+12,21,w-left-28,57,if ready then gold else locked,function()
			x.fire("claim",i)
		end)
		b.Interactable=not q.claimed
		b.Selectable=not q.claimed
		x.claimButtons[i]={bar=bar,label=label,goal=mission.goal,ready=ready,button=b}
	end
	local r=row(x,409,72)
	UI.text(r,x.tr("perfect"),16,5,w*.59,60,19,UI.paper,"left")
	UI.text(r,if p.bonusPaid then x.tr("claimed") else x.tr("tenMin"),w*.63,7,w*.37-18,56,19,UI.gold,"right")
	return 493
end
local function settings(x:any):number
	local w=x.bw
	for i,key in {"language","sound","reduced"} do
		local r=row(x,5+(i-1)*88,78)
		local enabled=if i==2 then x.p.audio else x.p.reduced
		local caption=if i==1 then (if x.th then "English" else "ไทย") else x.tr(if enabled then "on" else "off")
		UI.text(r,x.tr(key),15,4,w*.56,65,23,UI.paper,"left")
		button(r,"Switch"..key,caption,w*.61,10,w*.39-13,56,if i==1 then gold elseif enabled then mint else soft,function()
			if i==1 then x.fire("lang",if x.th then "en" else "th") else x.fire(if i==2 then "audio" else "reduced",not enabled) end
		end,22)
	end
	button(x.body,"MoreOdds",x.tr("odds"),0,276,w,56,soft,function() x.open("odds") end)
	UI.text(x.body,x.tr("controls"),5,346,w-10,33,18,UI.pale)
	UI.text(x.body,x.tr("drops").."   "..L.comma(x.p.drops).."      •      "..L.comma(x.p.bestYears).." "..x.tr("years"),7,392,w-14,42,21,UI.gold)
	return 448
end
function M.draw(x:any)
	local panels:{[string]:(any)->number}={shop=shop,index=indexPanel,quests=quests,odds=odds,settings=settings,museum=museum}
	local draw=panels[x.menu]
	if not draw then x.open(nil) return end
	local bg=UI.layer(x.modal,"Shade",1,ink) bg.BackgroundTransparency=.32
	local close=function() x.open(nil) end
	local click=UI.hit(bg,"Dismiss",0,0,x.w,x.h,close)
	click.Selectable=false
	local w=math.min(x.w-32,798)
	local h=math.min(x.h-(if x.compact then 32 else 77),644)
	local top=(x.h-h)*.5
	if top<62 and x.w-w<385 then top=62 h=math.min(h,x.h-top-14) end
	-- Keep taps on disabled controls and empty panel space away from Dismiss.
	local left=(x.w-w)*.5
	local surface=UI.hit(bg,"PanelSurface",left,top,w,h,nil,3)
	surface.Selectable=false
	local outer=UI.pad(x.modal,left,top,w,h,UI.deep,24)
	outer.ZIndex=2 outer.Active=true outer.Name="Panel"
	local header=UI.frame(outer,"Header",0,0,w,72,"ffffff",20)
	UI.fade(header,"53458b","332f63")
	UI.text(header,x.tr(x.menu),22,3,w*.49,60,34,UI.paper,"left",nil,2)
	x.cashRead=UI.text(header,"",w*.53,7,w*.47-95,50,24,UI.gold,"right")
	local b=button(header,"Close","",w-70,7,56,56,red,close)
	UI.icon(b,"close",12,10,32,"ffffff")
	local scroll=Instance.new("ScrollingFrame")
	scroll.Name="Body"
	scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0 scroll.ScrollBarThickness=6
	scroll.ScrollBarImageColor3=UI.color(UI.pale) scroll.ScrollingDirection=Enum.ScrollingDirection.Y
	scroll.Position=u(13,80) scroll.Size=u(w-24,h-94) scroll.CanvasSize=u(0,0) scroll.Parent=outer
	x.bw=w-53
	x.bodyHeight=h-108
	x.body=UI.frame(scroll,"Content",12,6,x.bw,0)
	x.buyButton=nil x.claimButtons=nil x.nextPanelUpdate=0
	local bottom=draw(x)
	x.body.Size=u(x.bw,bottom)
	scroll.CanvasSize=u(0,bottom+14)
	if x.restoreScroll then scroll.CanvasPosition=Vector2.new(0,x.restoreScroll) x.restoreScroll=nil end
	M.update(x,workspace:GetServerTimeNow())
end
function M.update(x:any,t:number)
	if t<(x.nextPanelUpdate or 0) then return end
	x.nextPanelUpdate=t+.25
	x.cashRead.Text="$"..L.format(x.p.cash)
	if x.buyButton then x.buttonsUpdate(x.buyButton) end
	if x.claimButtons then
		x.resetTime.Text=x.tr("reset").."   "..T.time(86400-t%86400)
		for i,b in x.claimButtons do
			local q=x.p.quests[i]
			local active=q.progress>=b.goal and not q.claimed and x.income>0
			if active~=b.ready then x.redraw() return end
			b.label.Text=tostring(q.progress).."/"..b.goal
			b.bar.Size=UDim2.fromScale(math.min(1,q.progress/b.goal),1)
		end
	end
	if x.menu=="odds" and x.phase=="plaza" and x.panelStorm~=L.storm(t) then x.redraw() end
end
return M
