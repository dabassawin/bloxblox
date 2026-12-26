--!strict
-- A session lease protects each User_<id> from stale writes across servers.
-- In Studio, use an isolated in-memory store even if API access is on.
local DataStoreService=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local B=require(script.Parent.Collection)
local L=require(game.ReplicatedStorage.CTT.Logic)
type Profile=L.Profile
type Session = {key:string, token:string, uid:number, data:Profile, busy:boolean, closing:boolean, lost:boolean, expires:number, offline:number}
local P={}
P.localOnly=RunService:IsStudio() or game.GameId==0
local leaseTime=180
local store:GlobalDataStore?=nil
local sandbox:{[string]:any}={}
local function copy(t:any):any
	if type(t)~="table" then return t end
	local out:any={}
	for k,v in t do out[k]=copy(v) end
	return out
end

local function update(key:string,uid:number,fn:(any)->any):any
	if P.localOnly then
		local result=fn(copy(sandbox[key]))
		if result~=nil then sandbox[key]=copy(result) end
		return result
	end
	if not store then store=DataStoreService:GetDataStore("CTT_Museum_v1") end
	return (store::GlobalDataStore):UpdateAsync(key,function(old:any)
		local nextValue=fn(old)
		if not nextValue then return nil end
		return nextValue,{uid}
	end)
end

function P.open(uid:number):Session?
	local token=HttpService:GenerateGUID(false)
	local key="User_"..tostring(uid)
	local pending:any=nil
	local offline=0
	for attempt=1,5 do
		local ok,value=pcall(function()
			return update(key,uid,function(old)
				local now=os.time()
				if old and old.lock and old.lock~=token and old.expires>now then return nil end
				if old and old.lock==token then return old end
				local data:Profile
				if old==nil then data=B.new(now) else
					assert(type(old.data)=="table","No profile in existing save")
					data=old.data
				end
				offline=B.resume(data,now)
				return {lock=token,expires=now+leaseTime,data=data}
			end)
		end)
		if ok and value and value.lock==token then pending=value break end
		if not ok then warn("CTT profile load failed",attempt,value) end
		if attempt<5 then task.wait(attempt) end
	end
	if not pending then return nil end
	return {key=key,uid=uid,token=token,data=copy(pending.data),busy=false,closing=false,lost=false,expires=pending.expires,offline=offline}
end

function P.save(session:Session,release:boolean?):boolean
	if session.closing or session.lost then return false end
	if release then session.closing=true end
	while session.busy do task.wait(.05) end
	if session.lost or (session.closing and not release) then return false end
	session.busy=true
	local success=false
	local snapshot:Profile=copy(session.data)
	snapshot.lastSeen=os.time()
	for attempt=1,3 do
		local ok,value=pcall(function()
			return update(session.key,session.uid,function(old)
				if not old or old.lock~=session.token then return nil end
				return {lock=if release then nil else session.token,expires=if release then 0 else os.time()+leaseTime,data=snapshot}
			end)
		end)
		if ok then
			if value then
				success=true
				session.expires=value.expires
			else
				session.lost=true
			end
			break
		end
		warn("CTT profile save failed",attempt,value)
		if attempt<3 then task.wait(attempt) end
	end
	session.busy=false
	if not success and os.time()>=session.expires-15 then session.lost=true end
	return success
end
return P
