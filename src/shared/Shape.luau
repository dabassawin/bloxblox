--!strict
-- Small, script-free, anchored pieces for the set, collectibles and previews.
local G={}
type Paint = Color3 | string
local cf,ang,v=CFrame.new,CFrame.Angles,Vector3.new
local colors:{[string]:Color3}={}
function G.color(c:Paint):Color3
	if type(c)=="string" then
		if not colors[c] then colors[c]=Color3.fromHex(c) end
		return colors[c]
	end
	return c
end
function G.model(parent:Instance?,name:string,pivot:CFrame?):Model
	local m=Instance.new("Model")
	m.Name=name
	m.WorldPivot=pivot or CFrame.identity
	m.Parent=parent
	return m
end
function G.part(m:Instance,name:string,c:Paint,size:Vector3,pose:CFrame,shape:Enum.PartType?,mat:Enum.Material?,solid:boolean?):Part
	local p=Instance.new("Part")
	p.Name=name
	p.Anchored=true
	p.CastShadow=mat~=Enum.Material.Neon
	p.CanCollide=solid==true
	p.CanTouch=false
	p.CanQuery=solid==true
	p.Material=mat or Enum.Material.SmoothPlastic
	p.Color=G.color(c)
	p.Size=size
	p.CFrame=pose
	p.TopSurface=Enum.SurfaceType.Smooth
	p.BottomSurface=Enum.SurfaceType.Smooth
	p.Shape=shape or Enum.PartType.Block
	p.Parent=m
	return p
end
function G.box(m:Instance,c:Paint,size:Vector3,pose:CFrame,mat:Enum.Material?,solid:boolean?):Part
	return G.part(m,"Panel",c,size,pose,nil,mat,solid)
end
function G.ball(m:Instance,c:Paint,size:Vector3,pose:CFrame,mat:Enum.Material?):Part
	if size.X==size.Y and size.Y==size.Z then
		return G.part(m,"Orb",c,size,pose,Enum.PartType.Ball,mat)
	end
	local piece=G.part(m,"Oval",c,size,pose,nil,mat)
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType=Enum.MeshType.Sphere
	mesh.Parent=piece
	return piece
end
function G.wedge(m:Instance,c:Paint,size:Vector3,pose:CFrame,mat:Enum.Material?,solid:boolean?):Part
	return G.part(m,"Fin",c,size,pose,Enum.PartType.Wedge,mat,solid)
end
-- A horizontal disc, height on Y, diameters X and Z.
function G.disc(m:Instance,c:Paint,d:number,h:number,pose:CFrame,mat:Enum.Material?,solid:boolean?,z:number?):Part
	return G.part(m,"Disc",c,v(h,d,z or d),pose*ang(0,0,math.pi/2),Enum.PartType.Cylinder,mat,solid)
end
function G.face(m:Instance,c:Paint,d:number,h:number,pose:CFrame,mat:Enum.Material?):Part
	return G.disc(m,c,d,h,pose*ang(math.pi/2,0,0),mat)
end
function G.bar(m:Instance,c:Paint,width:number,depth:number,a:Vector3,b:Vector3,mat:Enum.Material?):Part
	local off=b-a
	local up=if math.abs(off.Unit.Y)>.99 then Vector3.xAxis else Vector3.yAxis
	return G.box(m,c,v(width,depth,off.Magnitude),CFrame.lookAt((a+b)*.5,b,up),mat)
end
function G.rod(m:Instance,c:Paint,d:number,a:Vector3,b:Vector3,mat:Enum.Material?):Part
	local off=b-a
	local up=if math.abs(off.Unit.Y)>.99 then Vector3.xAxis else Vector3.yAxis
	return G.disc(m,c,d,off.Magnitude,CFrame.lookAt((a+b)*.5,b,up)*ang(math.pi/2,0,0),mat)
end
function G.ring(m:Instance,c:Paint,r:number,width:number,height:number,n:number,pose:CFrame,mat:Enum.Material?,fill:number?):{Part}
	local t={}
	for i=1,n do
		local a=i*math.pi*2/n
		local f=pose*ang(0,a,0)*cf(0,0,r)
		local p=G.box(m,c,v(2*(r+width/2)*math.tan(math.pi/n)*(fill or 1.004),height,width),f,mat)
		p.Name="Arc"
		table.insert(t,p)
	end
	return t
end

-- Text faces +Z in local space. Use pose * Y(pi) for signs facing -Z.
function G.sign(m:Instance,str:string,color:Paint,w:number,h:number,pose:CFrame,outline:Paint?,font:Enum.Font?):TextLabel
	local p=G.box(m,color,v(w,h,.035),pose)
	p.Name="Sign"
	p.Transparency=1 p.CastShadow=false
	local gui=Instance.new("SurfaceGui")
	gui.Name="Ink"
	gui.Face=Enum.NormalId.Back
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize=Vector2.new(math.min(1500,math.ceil(120*w/h)),120)
	gui.LightInfluence=0
	gui.Brightness=1.15
	gui.MaxDistance=200
	gui.Parent=p
	local label=Instance.new("TextLabel")
	label.BackgroundTransparency=1
	label.Size=UDim2.fromScale(1,1)
	label.Font=font or Enum.Font.FredokaOne
	label.TextScaled=true
	label.TextColor3=G.color(color)
	label.Text=str
	label.Parent=gui
	if outline then
		local stroke=Instance.new("UIStroke") stroke.Thickness=5 stroke.Color=G.color(outline) stroke.Parent=label
	end
	return label
end
return G
