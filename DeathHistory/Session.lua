-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local QUIET_SECONDS=5
local CHAT_FRAMES=10

local played
local asked,quieted

local function unquiet()
	if not quieted then
		return
	end
	for _,f in ipairs(quieted)do
		pcall(f.RegisterEvent,f,"TIME_PLAYED_MSG")
	end
	quieted=nil
end

local function ask()
	if asked or type(RequestTimePlayed)~="function"then
		return
	end
	asked=true
	local after=type(C_Timer)=="table"and C_Timer.After or nil
	if type(after)=="function"then
		quieted={}
		for i=1,A.num(NUM_CHAT_WINDOWS)or CHAT_FRAMES do
			local f=_G["ChatFrame"..i]
			if type(f)=="table"and type(f.IsEventRegistered)=="function"then
				local ok,registered=pcall(f.IsEventRegistered,f,"TIME_PLAYED_MSG")
				if ok and registered==true and pcall(f.UnregisterEvent,f,"TIME_PLAYED_MSG")then
					quieted[#quieted+1]=f
				end
			end
		end
		local tok,terr=pcall(after,QUIET_SECONDS,A.timed("played",unquiet))
		if not tok then
			A.drop("timer:played",terr)
			unquiet()
		end
	end
	local ok,err=pcall(RequestTimePlayed)
	if not ok then
		A.drop("request:played",err)
		unquiet()
	end
end

A.on("PLAYER_ENTERING_WORLD",function(isInitialLogin)
	local char=A.charStore
	local login,kept=isInitialLogin==true,nil
	if login and char and type(time)=="function"then
		kept=A.num(time())
		char.loginAt=kept
	end
	A.trace("played",{op="enter",state=login and"login"or"reload",
		reason=login and kept==nil and"no-time"or nil},"data")
	ask()
end)

function A.notePlayed(total)
	total=A.num(total)
	local ok,why=A.writable()
	if not ok then
		return false,why
	end
	local db=A.savedDB()
	if not total then
		return false,"none"
	end
	local guid=A.str((A.ask(UnitGUID,"player")))
	if not guid then
		return false,"no-guid"
	end
	if type(db.chars)~="table"then
		db.chars={}
	end
	local c=A.nameChar(db.chars,guid)
	local first=A.num(c.playedFirst)==nil
	if first then
		c.playedFirst=total
	end
	c.playedLast=total
	return true,first and"first"or"kept"
end

A.on("TIME_PLAYED_MSG",function(total,level)
	total,level=A.num(total),A.num(level)
	if total and level then
		local clock=GetTime()
		played={total=total,level=level,clock=clock,levelClock=clock}
	end
	local wrote,how=A.notePlayed(total)
	A.trace("played",{op="answer",state=wrote and how or nil,reason=not wrote and how or nil},"data")
	if quieted and not pcall(C_Timer.After,0,A.timed("played",unquiet))then
		unquiet()
	end
end)

A.on("PLAYER_LEVEL_UP",function()
	if played then
		played.level,played.levelClock=0,GetTime()
	end
	A.trace("played",{op="level",state=played and"reset"or"none"},"data")
end)

function A.playedNow()
	if played then
		return math.floor(played.total+GetTime()-played.clock+0.5)
	end
	return nil
end

function A.timeFields(rec)
	local loginAt=A.charStore and A.num(A.charStore.loginAt)
	if rec.at and loginAt then
		rec.session=rec.at-loginAt
	else
		A.put(rec,"session",nil,"none")
	end
	if played then
		rec.played=A.playedNow()
		rec.playedLevel=math.floor(played.level+GetTime()-played.levelClock+0.5)
	else
		local why=type(RequestTimePlayed)=="function"and"none"or"absent"
		A.put(rec,"played",nil,why)
		A.put(rec,"playedLevel",nil,why)
	end
end
