-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local gameClock=nil

local CLOCK_WORDS={game=true,["24"]=true,["12"]=true}

function A.readGameClock()
	local read=type(C_CVar)=="table"and C_CVar.GetCVar or nil
	local value=A.ask(read,"timeMgrUseMilitaryTime")
	if value=="1"then
		gameClock="24"
	elseif value=="0"then
		gameClock="12"
	else
		gameClock=nil
	end
	return gameClock
end

function A.gameClock()
	return gameClock
end

function A.clockSetting()
	local store=A.db()
	local stored=store and type(store.ui)=="table"and store.ui.clock or nil
	if type(stored)=="string"and CLOCK_WORDS[stored]then
		return stored
	end
	return"game"
end

function A.clockDrawn()
	local setting=A.clockSetting()
	if setting~="game"then
		return setting
	end
	return gameClock or"24"
end

function A.clockChoices()
	return{
		{value="game",label="As the game's"},
		{value="24",label="24-hour"},
		{value="12",label="12-hour"},
	}
end

function A.setClock(value)
	value=value~=nil and tostring(value)or nil
	if value==nil or not CLOCK_WORDS[value]then
		return false
	end
	local store=A.db()
	if not store or not A.writable()then
		return false
	end
	local moved=A.clockSetting()~=value
	if moved then
		if type(store.ui)~="table"then
			store.ui={}
		end
		store.ui.clock=value~="game"and value or nil
		A.journalRedraw()
		A.notifySettingsPage("clock")
	end
	A.trace("clock",{clock=A.clockSetting(),state=moved and"moved"or"drawn"},"data")
	return moved
end

local function written(at,form24,form12)
	if type(at)~="number"or type(date)~="function"then
		return nil
	end
	local twelve=A.clockDrawn()=="12"
	local ok,text=pcall(date,twelve and form12 or form24,at)
	if not ok or type(text)~="string"then
		return nil
	end
	if twelve then
		text=(text:gsub("(%D)0(%d:)","%1%2"))
	end
	return text
end

function A.clockShort(at)
	return written(at,"%b %d, %H:%M","%b %d, %I:%M %p")
end

function A.clockDay(at)
	return written(at,"%b %d","%b %d")
end

function A.clockStamp(at)
	return written(at,"%Y-%m-%d %H:%M","%Y-%m-%d %I:%M %p")
end

function A.clockHour(h)
	if A.clockDrawn()=="12"then
		local twelve=h%12
		return("%d %s"):format(twelve==0 and 12 or twelve,h<12 and"AM"or"PM")
	end
	return("%02d:00"):format(h)
end

local function readTraced(source)
	local read=A.readGameClock()
	A.trace("clock",{source=source,clock=read,reason=read==nil and"none"or nil,state="game"},"data")
end

A.on("PLAYER_LOGIN",function()
	readTraced("login")
end)

A.on("CVAR_UPDATE",function(name)
	if name=="timeMgrUseMilitaryTime"then
		readTraced("cvar")
		A.journalRedraw()
	end
end)
