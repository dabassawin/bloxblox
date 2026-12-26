-- Temporary test copy only. Exercise the real input handlers with local timers.
if RunService:IsStudio() then
	task.defer(function()
		local channel=S:WaitForChild("CTTStudioTest",15) :: RemoteEvent?
		if not channel then return end
		local test=channel :: RemoteEvent
		local function untilTrue(label:string,timeout:number,predicate:()->boolean)
			local limit=os.clock()+timeout
			while not predicate() do
				assert(os.clock()<limit,"timed out at "..label)
				task.wait()
			end
		end
		local function run()
			untilTrue("loaded",25,function() return x.p~=nil and player.Character~=nil and player.Character:FindFirstChild("HumanoidRootPart")~=nil end)
			assert(x.p.drops==0 and x.phase=="plaza","fresh profile")
			local seat=x.info.seat
			local count=test:GetAttribute("Count") :: number
			assert(seat>=1 and seat<=count,"unexpected seat")
			test:FireServer("ready")
			untilTrue("join",45,function() return test:GetAttribute("Phase")=="drop" end)
			x.action()
			untilTrue("meter",6,function() return x.phase=="meter" and now()>=x.d.start+.6 end)
			x.action()
			local delay=if seat==count then 1 else 1.5
			untilTrue("shadows",11,function() return x.phase=="grab" and now()>=x.d.fall.at+delay end)
			x.action()
			untilTrue("reveal",10,function() return x.phase=="reveal" and x.d.copy.Visible end)
			if seat==count then
				assert(not x.d.result.hit,"miss did not trigger a rescue")
			else
				assert(x.d.result.hit and x.d.result.chosen==2,"centered grab missed")
			end
			assert(x.d.result.displayed and x.d.result.creature.id==1,"incorrect reveal")
			untilTrue("plaza",9,function() return x.phase=="plaza" and x.p.cash>0 end)
			assert(not x.d.overlay.Visible and not workspace:FindFirstChild("LocalTheater"),"stage not detached")
			untilTrue("all displays",12,function()
				for i=1,count do
					local exhibit=workspace:FindFirstChild("Exhibit_"..i)
					if not exhibit or not exhibit:FindFirstChild("Display_1") or not x.plots[i] then return false end
				end
				return true
			end)
			for i=1,count do
				local p=x.plots[i]
				assert(p.animals[1] and not p.animals[2] and p.data.pieces[1].id==1,"wrong display "..i)
				assert((p.data.uid==player.UserId)==(i==seat),"wrong owner "..i)
			end
			test:FireServer("done")
			local slots=C.StartPlinths+#C.PlinthCost
			local stable={}
			untilTrue("full galleries",20,function()
				if test:GetAttribute("Phase")~="display" then return false end
				for seatNumber=1,count do
					local gallery=x.plots[seatNumber]
					if not gallery or not gallery.device then return false end
					for i=1,slots do
						local pet=gallery.animals[i]
						if not pet or pet.id~=i or not pet.model:IsDescendantOf(workspace) then return false end
					end
					stable[seatNumber]=gallery.animals[2].holder
				end
				return true
			end)
			test:FireServer("shown")
			untilTrue("swapped displays",17,function()
				if test:GetAttribute("Phase")~="swap" then return false end
				for i=1,count do
					local gallery=x.plots[i]
					if gallery.animals[1].id~=slots or gallery.animals[slots].id~=1 then return false end
					assert(gallery.animals[2].holder==stable[i],"untouched display replaced")
				end
				return true
			end)
			test:FireServer("swapped")
			untilTrue("all ready to leave",15,function() return test:GetAttribute("Phase")=="leave" end)
			if seat==count then
				local tests=game:GetService("StudioTestService")
				assert(tests:CanLeaveTest(),"cannot disconnect test client")
				tests:LeaveTest()
			else
				untilTrue("departure",15,function()
					return not x.plots[count] and not workspace:FindFirstChild("Exhibit_"..count) and #Players:GetPlayers()==count-1
				end)
				for i=1,count-1 do assert(x.plots[i] and x.plots[i].animals[1],"lost another exhibit") end
				test:FireServer("cleared")
			end
		end
		local ok,err=pcall(run)
		if not ok then test:FireServer("fail",tostring(err)) end
	end)
end
