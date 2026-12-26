--!strict
-- Positive local Z faces the outer edge of a plot; negative Z faces the well.
local A={}
function A.plot(seat:number):CFrame
	return CFrame.Angles(0,math.rad((seat-1)*60),0)*CFrame.new(0,0,60)
end
function A.start(seat:number):CFrame return A.plot(seat)*CFrame.new(0,3.6,-26) end
function A.clock(seat:number):CFrame return A.plot(seat)*CFrame.new(-12,0,-18) end
function A.plinth(seat:number,i:number):CFrame
	local k=(i-1)%6
	local row=math.floor((i-1)/6)
	local x=(k-2.5)*5.2+(if k<3 then -1.6 else 1.6)
	return A.plot(seat)*CFrame.new(x,.3+row*1.15,1+row*7)*CFrame.Angles(0,math.pi,0)
end
return A
