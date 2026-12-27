-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

A.PANEL_WORDS={map=true,zonemap=true,addons=true,bindings=true,close=true,settings=true}

local lastWord,lastAt

local controlPending,controlToken,controlRefused=false,0,nil

local CONTROL_FN="ClearTarget"

local CONTROL_WAIT=2

local function clock()
	if type(GetTime)~="function"then
		return nil
	end
	local ok,t=pcall(GetTime)
	return ok and type(t)=="number"and t or nil
end

local function inCombat()
	if type(InCombatLockdown)~="function"then
		return nil
	end
	local ok,res=pcall(InCombatLockdown)
	if not ok then
		return nil
	end
	return res==true
end

function A.panelWordTyped(word)
	if A.PANEL_WORDS[word]then
		lastWord,lastAt=word,clock()
	end
end

local function field(value)
	if not A.readable(value)or type(value)~="string"then
		return nil
	end
	return value
end

local function onBlock(op,addon,fn)
	addon,fn=field(addon),field(fn)
	if not addon or not fn then
		A.drop("blocked:unread")
		return
	end
	if addon~=ADDON then
		return
	end
	if op=="forbidden"and controlPending and not controlRefused then
		controlRefused=fn
	end
	local now=clock()
	local since=lastWord and lastAt and now and math.floor(now-lastAt)or nil
	A.trace("blocked",{op=op,fn=fn,combat=inCombat(),word=lastWord,since=since},"error")
end

A.on("ADDON_ACTION_BLOCKED",function(addon,fn)
	onBlock("blocked",addon,fn)
end)

A.on("ADDON_ACTION_FORBIDDEN",function(addon,fn)
	onBlock("forbidden",addon,fn)
end)

function A.controlWord()
	if inCombat()~=false then
		A.say("debug forbidden: refused in combat, or where the game cannot say whether combat holds")
		return
	end
	local call=ClearTarget
	if type(call)~="function"then
		A.say(("debug forbidden: the game offers no %s, so nothing was called"):format(CONTROL_FN))
		A.trace("control",{fn=CONTROL_FN,state="absent"},"data")
		return
	end
	if type(C_Timer)~="table"or type(C_Timer.After)~="function"then
		A.say("debug forbidden: the game offers no timer to read the refusal with, so nothing was called")
		return
	end
	controlToken=controlToken+1
	controlPending,controlRefused=true,nil
	local ok,err=pcall(call)
	A.trace("control",{fn=CONTROL_FN,state="called",err=not ok and A.errorText(err)or nil},"data")
	A.say(("debug forbidden: %s called from addon code; the game's popup names DeathHistory where it refused, and Ignore closes it"):format(CONTROL_FN))
	local mine=controlToken
	C_Timer.After(CONTROL_WAIT,A.timed("control",function()
		if controlToken~=mine then
			return
		end
		local named=controlRefused
		controlPending,controlRefused=false,nil
		if named then
			A.trace("control",{fn=CONTROL_FN,refusedFn=named,state="refused"},"data")
			A.say(("debug forbidden: refused, and the debug log names %s"):format(named))
		else
			A.trace("control",{fn=CONTROL_FN,state="unrefused"},"data")
			A.say(("debug forbidden: unrefused, no refusal of %s arrived, so a missing blocked entry this session reads nothing"):format(CONTROL_FN))
		end
	end))
end
