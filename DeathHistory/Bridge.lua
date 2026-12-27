-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local CONTRACT=1

local PVP_TYPES={battleground=true,arena=true,worldpvp=true}

local KILLER_FIELDS={"kind","name","class","spellId","environment","from"}

local MATCH_AT={
	peer="WowPvpHistoryAPI",version=CONTRACT,call="MatchAt",
	fields={"kind","id","format","label","openedEpoch","completedEpoch"},
}
local OPEN_MATCH={peer="WowPvpHistoryAPI",version=CONTRACT,call="OpenMatch"}
local MATCH_KINDS={match=true,world=true}

local function str(v)
	return type(v)=="string"and v or nil
end

local lastAsked=nil

function A.pvpAsks(rec)
	return type(rec)=="table"and PVP_TYPES[A.classify(rec)]==true
end

function A.pvpMatch(rec)
	local state,match,reason,err="refused",nil,"sandbox",nil
	if not A.sandboxed()then
		state,match,reason=A.lookUp(MATCH_AT,rec.char,rec.at)
		if state=="threw"then
			reason,err=nil,reason
		elseif match and MATCH_KINDS[match.kind]and match.id~=nil then
			state="linked"
		elseif match then
			state,match,reason="refused",nil,"shape"
		end
	end
	local asked=table.concat({tostring(rec.id),state,tostring(reason),tostring(err)}," ")
	if asked~=lastAsked then
		lastAsked=asked
		A.trace("pvphistory",{id=rec.id,state=state,reason=reason,err=err},"data")
	end
	return match,state
end

function A.pvpMatchText(match)
	local format,label=str(match.format),str(match.label)
	if format and label then
		return format.." on "..label
	end
	return format or label or match.kind
end

function A.openPvpMatch(rec,match)
	local state,_,reason=A.lookUp(OPEN_MATCH,match.kind,match.id)
	local opened,err=state=="answered",nil
	if state=="threw"then
		err=reason
	end
	if state=="threw"or state=="absent"then
		reason=state
	end
	lastAsked=nil
	A.trace("pvphistory",{id=rec.id,opened=opened,reason=reason,err=err},"data")
	return opened
end

local function copyDeath(rec)
	local out={id=rec.id,at=rec.at,instanceType=str(rec.instanceType),zone=str(rec.zone)}
	if type(rec.killer)=="table"then
		local killer={}
		for _,key in ipairs(KILLER_FIELDS)do
			killer[key]=rec.killer[key]
		end
		out.killer=killer
	end
	return out
end

DeathHistoryAPI={
	version=CONTRACT,
}

function DeathHistoryAPI.DeathsBetween(guid,fromEpoch,toEpoch)
	if A.sandboxed()then
		return nil,"sandbox"
	end
	if type(guid)~="string"or type(fromEpoch)~="number"or type(toEpoch)~="number"
		or not A.readable(guid)or not A.readable(fromEpoch)or not A.readable(toEpoch)then
		return nil,"args"
	end
	local db=A.savedDB()
	if type(db)~="table"or type(db.deaths)~="table"then
		return nil,"store"
	end
	local out={}
	for _,rec in ipairs(db.deaths)do
		if type(rec)=="table"and rec.char==guid and rec.simulated~=true and type(rec.at)=="number"
			and rec.at>=fromEpoch and rec.at<=toEpoch then
			out[#out+1]=copyDeath(rec)
		end
	end
	table.sort(out,function(a,b)
		if a.at~=b.at then
			return a.at<b.at
		end
		return(a.id or 0)<(b.id or 0)
	end)
	return out
end

function DeathHistoryAPI.OpenDeath(id)
	if A.sandboxed()then
		return false,"sandbox"
	end
	if not A.readable(id)then
		return false,"args"
	end
	local rec=A.find(id)
	if not rec then
		return false,"unknown"
	end
	if not A.openJournal(rec)then
		return false,"unbuilt"
	end
	return true
end
