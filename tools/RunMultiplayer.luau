-- Use the Command Bar in Edit on the separate .studio-test.rbxl file only.
local clients=2
local tests=game:GetService("StudioTestService")
assert(game:GetService("RunService"):IsStudio() and tests.EditModeActive, "Start from Studio Edit")
assert(game.GameId==0 and clients>=2 and clients<=6, "Use a local file and 2 to 6 test clients")
local editor=game:GetService("ScriptEditorService")
for _,s in {game.ServerScriptService.CTTServer.Main,game.StarterPlayer.StarterPlayerScripts.CTTClient.Main} do
	assert(editor:GetEditorSource(s):find("CTTStudioTest",1,true),"Build a separate .studio-test.rbxl file first")
end
task.defer(function()
	local ok,result=pcall(function() return tests:ExecuteMultiplayerTestAsync(clients,"CTT"..clients) end)
	print("[CTT local test] "..tostring(ok).."  "..tostring(result))
end)
return "Launching "..clients.." local clients"
