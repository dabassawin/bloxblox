--!strict
-- Run in Edit mode when rebuilding the lighting from source.
local l=game:GetService("Lighting")
local rgb=Color3.fromRGB
l.Ambient=rgb(141,132,170)
l.OutdoorAmbient=rgb(164,166,196)
l.EnvironmentDiffuseScale=.38
l.EnvironmentSpecularScale=.46
l.Brightness=2.25
l.GlobalShadows=true
l.ShadowSoftness=.35
l.ExposureCompensation=.08
l.ClockTime=14
local at=l:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
at.Parent=l
at.Color=rgb(197,216,253)
at.Decay=rgb(177,161,243)
at.Density=.245 at.Glare=.04 at.Haze=1.32 at.Offset=.14
local bloom=l:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Intensity=.34 bloom.Size=22 bloom.Threshold=1.47 bloom.Parent=l
local sun=l:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
sun.Intensity=.018 sun.Parent=l
local dof=l:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then dof.Enabled=false end
local cc=l:FindFirstChild("CTTColor") or Instance.new("ColorCorrectionEffect")
cc.Name="CTTColor" cc.Saturation=.12 cc.Contrast=.035 cc.Parent=l
game:GetService("ChangeHistoryService"):SetWaypoint("CTT bright arcade lighting") return "Lighting set"
