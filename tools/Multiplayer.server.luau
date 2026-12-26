-- Temporary test copy only. Appended to Main.server by tools/place.mjs.
if RunService:IsStudio() and P.localOnly then
	local tests=game:GetService("StudioTestService")
	local args=tests:GetTestArgs()
	local n=if type(args)=="string" then tonumber(string.match(args,"^CTT(%d+)$")) else nil
	if n and n>=2 and n<=C.Seats then
		local count=n
		local channel=Instance.new("RemoteEvent")
		channel.Name="CTTStudioTest"
		channel:SetAttribute("Count",count)
		channel:SetAttribute("Phase","join")
		local status:{[number]:string}={}
		local stopped=false
		local started=os.clock()
		local function finishTest(message:string)
			if stopped then return end
			stopped=true
			local result=string.format("%s | %.1fs",message,os.clock()-started)
			print("[CTT Multiplayer] "..result)
			tests:EndTest(result)
		end
		task.delay(95,function()
			local info={}
			for i=1,count do table.insert(info,status[i] or "waiting") end
			finishTest("FAIL timeout "..tostring(channel:GetAttribute("Phase")).." "..table.concat(info,", "))
		end)
		channel.OnServerEvent:Connect(function(player,step,detail)
			local u=users[player]
			if step=="fail" then
				finishTest("FAIL client "..tostring(if u then u.seat else "?").." "..tostring(detail))
				return
			end
			if u and (step=="ready" or step=="done" or step=="shown" or step=="swapped" or step=="cleared") then status[u.seat]=step end
		end)
		channel.Parent=S
		local function waitAll(step:string,limit:number)
			while not stopped do
				local total=0
				for i=1,limit do if status[i]==step then total+=1 end end
				if total==limit then return end
				task.wait(.08)
			end
			error("Test ended")
		end
		local function run()
			waitAll("ready",count)
			assert(#Players:GetPlayers()==count,"player count")
			for seat=1,count do
				local u=users[seats[seat]]
				assert(u and u.seat==seat and u.ready and u.profile.drops==0,"fresh seat "..seat)
			end
			channel:SetAttribute("Phase","drop")
			waitAll("done",count)
			local owners:{[string]:boolean}={}
			for seat=1,count do
				local u=users[seats[seat]]
				assert(u and not u.round and u.income>0,"income "..seat)
				local p=u.profile
				assert(p.drops==1 and #p.creatures==1 and #p.display==1 and p.display[1]==p.creatures[1].id,"catch "..seat)
				assert(not owners[u.session.key],"two players share one session")
				owners[u.session.key]=true
			end
			-- Fill the remaining slots on these temporary Studio profiles only.
			-- Clients have no remote for these fixtures in either game file.
			local slots=C.StartPlinths+#C.PlinthCost
			for seat=1,count do
				local u=users[seats[seat]]
				local p=u.profile
				p.slots=slots
				p.clock=#C.Clocks
				for i=2,slots do
					local species=((seat-1)*slots+i-1)%(8*#C.Eras)+1
					B.add(p,{id=i,species=species,size=1+i%#C.Sizes,mutation=1+i%#C.Mutations,caughtAt=os.time()},10,false,false)
				end
				sync(u)
				plot(u)
				task.wait()
			end
			channel:SetAttribute("Phase","display")
			waitAll("shown",count)
			for seat=1,count do
				local u=users[seats[seat]]
				local p=u.profile
				assert(B.display(p,p.display[1],slots)=="placed","swap failed "..seat)
				sync(u)
				plot(u)
			end
			channel:SetAttribute("Phase","swap")
			waitAll("swapped",count)
			channel:SetAttribute("Phase","leave")
			waitAll("cleared",count-1)
			assert(not seats[count] and #Players:GetPlayers()==count-1,"seat release")
			for seat=1,count-1 do
				local u=users[seats[seat]]
				assert(u and u.seat==seat and u.profile.drops==slots and u.profile.cash>0,"remaining seat "..seat)
			end
			finishTest(string.format("PASS %d clients | %d independent profiles | %d first exhibits | %d full slots per client and %d swap checks | seat %d left and was cleared",count,count,count*count,slots*count,count*count,count))
		end
		task.defer(function()
			local ok,err=pcall(run)
			if not ok then finishTest("FAIL server "..tostring(err)) end
		end)
	end
end
