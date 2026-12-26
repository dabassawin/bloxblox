local src=game.ServerScriptService.CTTServer.Plaza:Clone()
src.Name="Rebuild" src.Parent=game.ServerScriptService.CTTServer
local ok,out=pcall(function() return require(src).build() end)
src:Destroy() if not ok then error(out) end
local camera=workspace.CurrentCamera
camera.CFrame=CFrame.lookAt(Vector3.new(23,22,47),Vector3.new(0,9,0))
camera.Focus=CFrame.new(0,9,0)
game:GetService("ChangeHistoryService"):SetWaypoint("Build Time Harbor")
local parts=0 for _,o in out:GetDescendants() do if o:IsA("BasePart") then parts+=1 end end return {parts=parts,all=#out:GetDescendants()}
