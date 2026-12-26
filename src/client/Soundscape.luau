--!strict
-- Local, non-musical cues from the Roblox client. No third-party asset IDs.
local SoundService=game:GetService("SoundService")
local mix={}
local cues:{[string]:{any}}={
	select={"volume_slider.ogg",1.26,.33}, tick={"volume_slider.ogg",1.84,.26},
	clamp={"action_jump_land.mp3",1.9,.46}, drop={"action_falling.ogg",1.9,.25},
	reveal={"action_jump.mp3",1.58,.52}, upgrade={"volume_slider.ogg",1.6,.49},
	special={"action_get_up.mp3",1.42,.42}, click={"volume_slider.ogg",.88,.28},
}
function mix.start(x:any)
	local output=Instance.new("AudioDeviceOutput") output.Name="CTTOutput" output.Parent=SoundService
	local players:{[string]:AudioPlayer}={}
	for key,c in cues do
		local player=Instance.new("AudioPlayer")
		player.Name=key player.Asset="rbxasset://sounds/"..c[1]
		player.PlaybackSpeed=c[2] player.Volume=c[3] player.Parent=output
		local wire=Instance.new("Wire") wire.SourceInstance=player wire.TargetInstance=output wire.Parent=player
		players[key]=player
	end
	x.sound=function(key:string)
		local p=players[key]
		if not p or not x.p or not x.p.audio then return end
		p.TimePosition=0 p:Play()
		if key=="drop" then task.delay(2.7,function() p:Stop() end) end
	end
end
return mix
