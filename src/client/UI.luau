--!strict
-- Fixed drawing units inside a responsive canvas. Icons are drawn locally.
local TweenService=game:GetService("TweenService")
local S=game:GetService("ReplicatedStorage"):WaitForChild("CTT")
local G=require(S.Shape)
local UI={}
UI.ink="1a193b"
UI.deep="25204c"
UI.card="393367"
UI.line="7362a7"
UI.pale="c6cef9"
UI.paper="fff7e6"
UI.gold="ffdb50"
UI.mint="58f2ce"
UI.red="ff6788"
UI.sky="67dfff"
UI.white="ffffff"
UI.font=Enum.Font.FredokaOne
UI.bold=Enum.Font.GothamBold
UI.color=G.color
UI.thai=false
local col=G.color
local u,s=UDim2.fromOffset,UDim2.fromScale
type Paint=string | Color3
function UI.round(o:GuiObject,r:number)
	local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r) c.Parent=o
end
function UI.stroke(o:GuiObject,c:Paint,px:number,alpha:number?):UIStroke
	local st=Instance.new("UIStroke")
	st.Color=col(c) st.Thickness=px st.Transparency=alpha or 0
	if o:IsA("TextButton") then st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border end
	st.Parent=o return st
end
function UI.fade(o:GuiObject,c1:Paint,c2:Paint,rot:number?):UIGradient
	local g=Instance.new("UIGradient")
	g.Color=ColorSequence.new(col(c1),col(c2))
	g.Rotation=rot or 90 g.Parent=o return g
end
function UI.frame(p:Instance,name:string,x:number,y:number,w:number,h:number,c:Paint?,r:number?,z:number?):Frame
	local o=Instance.new("Frame") o.Name=name o.BorderSizePixel=0
	o.Position=u(x,y) o.Size=u(w,h)
	if c then o.BackgroundColor3=col(c) else o.BackgroundTransparency=1 end
	if r then UI.round(o,r) end
	o.ZIndex=z or 1 o.Parent=p
	return o
end
function UI.layer(p:Instance,name:string,z:number,c:Paint?):Frame
	local o=UI.frame(p,name,0,0,0,0,c,nil,z)
	o.Size=s(1,1) return o
end
function UI.text(p:Instance,str:string,x:number,y:number,w:number,h:number,size:number,c:Paint?,align:string?,font:Enum.Font?,outline:number?):TextLabel
	local t=Instance.new("TextLabel")
	t.Name="Caption" t.AutoLocalize=false t.BackgroundTransparency=1 t.Position=u(x,y) t.Size=u(w,h)
	t.Text=str t.TextColor3=col(c or UI.white)
	t.Font=if UI.thai then UI.bold else font or UI.font
	t.TextXAlignment=if align=="left" then Enum.TextXAlignment.Left elseif align=="right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	t.TextSize=size t.TextScaled=true t.ZIndex=3
	t.TextTruncate=Enum.TextTruncate.None
	local limit=Instance.new("UITextSizeConstraint")
	limit.MaxTextSize=size limit.MinTextSize=8 limit.Parent=t
	if outline then UI.stroke(t,UI.ink,outline) end
	t.Parent=p return t
end
function UI.center(o:GuiObject,x:number,y:number)
	o.AnchorPoint=Vector2.new(.5,.5) o.Position=u(x,y)
end
function UI.tween(o:Instance,t:number,props:{[string]:any},style:Enum.EasingStyle?):Tween
	local tw=TweenService:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
	tw:Play() return tw
end
function UI.hit(p:Instance,name:string,x:number,y:number,w:number,h:number,cb:(()->())?,z:number?):TextButton
	local b=Instance.new("TextButton")
	b.Name=name b.Text="" b.BackgroundTransparency=1 b.Position=u(x,y) b.Size=u(w,h)
	b.AutoButtonColor=false b.BorderSizePixel=0 b.ZIndex=z or 2 b.Parent=p
	if cb then b.Activated:Connect(cb) end
	return b
end
function UI.pad(p:Instance,x:number,y:number,w:number,h:number,c:Paint?,r:number?):Frame
	local o=UI.frame(p,"Plate",x,y,w,h,c or UI.deep,r or 16)
	UI.stroke(o,UI.ink,3)
	local f=UI.frame(o,"Edge",2,2,w-4,h-4,nil,(r or 16)-2)
	UI.stroke(f,UI.white,1.3,.83)
	return o
end
function UI.btn(p:Instance,name:string,str:string,x:number,y:number,w:number,h:number,c1:Paint,c2:Paint,cb:()->(),size:number?,txtColor:Paint?):TextButton
	local b=UI.hit(p,name,x,y,w,h,cb)
	UI.center(b,x+w/2,y+h/2)
	local rim=UI.frame(b,"Rim",0,0,w,h,col(c2):Lerp(col(UI.ink),.36),math.min(17,h*.34))
	UI.stroke(rim,UI.ink,3)
	local f=UI.frame(rim,"Cap",0,0,w,h-5,"ffffff",math.min(17,h*.34))
	UI.fade(f,c1,c2)
	local trim=UI.frame(f,"Lip",2,2,w-4,h-10,nil,math.min(15,h*.31))
	UI.stroke(trim,"ffffff",1.5,.51)
	local t=UI.text(rim,str,5,1,w-10,h-8,size or 22,txtColor or UI.ink)
	t.Name="Title"
	local scale=Instance.new("UIScale") scale.Name="Press" scale.Parent=b
	b.MouseEnter:Connect(function() UI.tween(scale,.13,{Scale=1.04}) end)
	b.MouseLeave:Connect(function() UI.tween(scale,.15,{Scale=1}) end)
	b.MouseButton1Down:Connect(function() UI.tween(scale,.05,{Scale=.94}) end)
	b.MouseButton1Up:Connect(function() UI.tween(scale,.1,{Scale=1}) end)
	return b
end

function UI.icon(p:Instance,id:string,x:number,y:number,d:number,light:Paint?):Frame
	local g=UI.frame(p,id,x,y,d,d,nil,nil,4)
	local k=d/40
	local ink=UI.ink
	local cream=light or UI.paper
	local function sh(cx:number,cy:number,w:number,h:number,c:Paint,r:number?,rot:number?,outline:number?):Frame
		local o=UI.frame(g,"Mark",(cx-w*.5)*k,(cy-h*.5)*k,w*k,h*k,c,(r or 0)*k)
		o.Rotation=rot or 0
		if outline then UI.stroke(o,ink,math.max(1,outline*k)) end
		return o
	end
	if id=="coin" then
		sh(20,21,34,34,"d66926",18,0,2.6)
		sh(20,18,33,32,"ffdc47",17,0,1.6)
		sh(20,18,25,25,"ff982b",15)
		sh(20,18,20,20,"ffc932",12)
		UI.text(g,"$",7*k,2*k,26*k,31*k,math.ceil(25*k),"fff9ab",nil,UI.font)
	elseif id=="clock" or id=="wind" then
		sh(20,5,14,6,"ffc466",3,0,2)
		sh(20,22,33,33,"ffb237",17,0,2.6)
		sh(20,22,25,25,"fff6c5",13,0,1.5)
		sh(20,17,3.6,13,ink,2)
		sh(24,24,11,3.6,ink,2,29)
		sh(20,22,6,6,"fc5757",3)
	elseif id=="shop" then
		sh(20,23,30,26,cream,4,0,2)
		sh(20,28,10,14,ink,2)
		sh(20,11,35,12,"ff565e",4,0,2)
		for i=0,4 do sh(6+i*7,13,7,14,if i%2==0 then "ff606e" else cream,3) end
	elseif id=="index" then
		sh(20,24,34,26,ink,4,0,1)
		for _,s1 in {-1,1} do
			sh(20+8.9*s1,20,17,26,cream,3,-8*s1,2)
			sh(20+9*s1,16,10,2.6,"ffa734",1,-8*s1)
			sh(20+9*s1,22,9,2,ink,1,-8*s1)
		end
	elseif id=="quests" then
		sh(20,21,28,33,"ff963b",5,0,2)
		sh(20,22,22,25,cream,3)
		sh(20,6,14,7,"9f9dff",3,0,2)
		sh(15,24,11,5,"179970",3,46)
		sh(23,21,19,5,"179970",3,-51)
	elseif id=="museum" then
		sh(20,15,21,21,cream,2,45,2)
		sh(20,18,31,8,ink,1)
		for i=-1,1 do sh(20+i*11,24,6,17,cream,1,0,1) end
		sh(20,34,35,5,cream,2,0,2)
		sh(20,12,6,6,"ffa348",4)
	elseif id=="gear" then
		for i=0,3 do sh(20,20,8,39,cream,2,i*45) end
		sh(20,20,30,30,cream,16)
		sh(20,20,13,13,ink,7)
	elseif id=="star" then
		sh(20,20,21,21,cream,3,45)
		sh(20,20,7,39,cream,5)
		sh(20,20,36,7,cream,5)
	elseif id=="claw" then
		sh(20,4,5,8,ink,2)
		sh(20,11,23,14,cream,7,0,2.5)
		sh(20,13,14,6,ink,4)
		for _,k1 in {-1,1} do
			sh(20+k1*12,22,6,14,ink,3,-43*k1)
			sh(20+k1*12,31,6,14,ink,3,38*k1)
			sh(20+k1*3,13,2.6,3,"55ffff",1)
		end
	elseif id=="close" then
		sh(20,20,34,7,cream,4,45) sh(20,20,34,7,cream,4,-45)
	elseif id=="lock" then
		sh(20,14,21,21,cream,12) sh(20,14,12,13,ink,6)
		sh(20,25,29,22,cream,5) sh(20,25,5,10,ink,3)
	end
	return g
end
function UI.preview(parent:Instance,m:Model,x:number,y:number,w:number,h:number,angle:number?):ViewportFrame
	local viewport=Instance.new("ViewportFrame")
	viewport.Name="Portrait" viewport.Size=u(w,h) viewport.Position=u(x,y)
	viewport.BackgroundTransparency=1 viewport.Ambient=Color3.fromRGB(195,195,217)
	viewport.LightColor=Color3.fromRGB(255,239,210) viewport.LightDirection=Vector3.new(-.5,-.7,-1)
	viewport.ZIndex=2 viewport.Parent=parent
	local cam=Instance.new("Camera") cam.FieldOfView=29 cam.Parent=viewport viewport.CurrentCamera=cam
	m.Parent=viewport
	local cf,sz=m:GetBoundingBox()
	local distance=math.max(sz.Y,sz.X*h/w)*2.23+sz.Z*.2
	local dir=CFrame.fromEulerAnglesYXZ(-.16,angle or -.24,0).ZVector
	cam.CFrame=CFrame.lookAt(cf.Position+dir*distance,cf.Position)
	return viewport
end
return UI
