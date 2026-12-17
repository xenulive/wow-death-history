-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local CONTRACT=1

local PVP_TYPES={battleground=true,arena=true,worldpvp=true}

local KILLER_FIELDS={"kind","name","class","spellId","environment","from"}

local MATCH_FIELDS={"kind","id","format","label","openedEpoch","completedEpoch"}
local MATCH_KINDS={match=true,world=true}

local function str(v)
	return type(v)=="string"and v or nil
end

local function peer(fn)
	local api=rawget(_G,"WowPvpHistoryAPI")
	if type(api)~="table"or type(api.version)~="number"or api.version<CONTRACT then
		return nil
	end
	return type(api[fn])=="function"and api or nil
end

function A.pvpAsks(rec)
	return type(rec)=="table"and PVP_TYPES[A.classify(rec)]==true
end

function A.pvpMatch(rec)
	local state,reason,err,match
	if A.sandboxed()then
		state,reason="refused","sandbox"
	else
		local api=peer("MatchAt")
		if not api then
			state="absent"
		else
			local ok,got,why=pcall(api.MatchAt,rec.char,rec.at)
			if not ok then
				state,err="threw",got
			elseif type(got)~="table"then
				state,reason="none",str(why)
			elseif not MATCH_KINDS[got.kind]or got.id==nil then
				state,reason="refused","shape"
			else
				match={}
				for _,key in ipairs(MATCH_FIELDS)do
					match[key]=got[key]
				end
				state="linked"
			end
		end
	end
	A.trace("pvphistory",{id=rec.id,state=state,reason=reason,err=err},"data")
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
	local opened,reason,err=false,nil,nil
	local api=peer("OpenMatch")
	if not api then
		reason="absent"
	else
		local ok,got,why=pcall(api.OpenMatch,match.kind,match.id)
		if not ok then
			reason,err="threw",got
		elseif got==true then
			opened=true
		else
			reason=str(why)or"refused"
		end
	end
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
	if type(guid)~="string"or type(fromEpoch)~="number"or type(toEpoch)~="number"then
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
	local rec=A.find(id)
	if not rec then
		return false,"unknown"
	end
	if not A.openJournal(rec)then
		return false,"unbuilt"
	end
	return true
end
