-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local keys={held=nil,combat=false,enabled=false,propagating=nil,frame=nil,restoreQueued=false}

local HANDLED={
	UP="move",DOWN="move",HOME="move",END="move",
	PAGEUP="page",PAGEDOWN="page",
	ENTER="open",
}

function A.journalLineKey(line)
	if line.kind=="instance"then
		return"instance:"..tostring(line.inst)
	end
	return"boss:"..tostring(line.inst)..":"..tostring(line.key)
end

function A.journalLineHeld(line)
	return keys.held~=nil and A.journalLineKey(line)==keys.held
end

local function inCombat()
	return keys.combat or(type(InCombatLockdown)=="function"and InCombatLockdown()==true)
end

local function walkOf(api)
	local view=api.view
	if view.tab=="deaths"and not view.fresh then
		return view.entries,"deaths"
	elseif view.tab=="instances"then
		return view.lines,"instances"
	end
	return nil
end

local function placeOf(api,walk,tab)
	if tab=="deaths"then
		local rec=api.view.selected
		if type(rec)~="table"then
			return nil
		end
		for i=1,#walk do
			local e=walk[i]
			if e.rec==rec or(type(rec.id)=="number"and e.id==rec.id)then
				return i
			end
		end
		return nil
	end
	for i=1,#walk do
		if A.journalLineKey(walk[i])==keys.held then
			return i
		end
	end
	keys.held=nil
	return nil
end

local function propagate(frame,on)
	if inCombat()then
		return false
	end
	local ok=pcall(frame.SetPropagateKeyboardInput,frame,on)
	if ok then
		keys.propagating=on
	end
	return ok
end

local function queueRestore(frame)
	if keys.restoreQueued or type(C_Timer)~="table"or type(C_Timer.After)~="function"then
		return
	end
	keys.restoreQueued=true
	C_Timer.After(0,function()
		keys.restoreQueued=false
		propagate(frame,true)
	end)
end

local function sync(frame,active,reason)
	if inCombat()or frame==nil then
		return
	end
	if active~=keys.enabled and pcall(frame.EnableKeyboard,frame,active)then
		keys.enabled=active
		A.trace("keyboard",{state=active and"on"or"off",reason=active and"none"or reason},"data")
	end
	if active and keys.propagating~=true and not keys.restoreQueued then
		propagate(frame,true)
	end
end

local function move(api,walk,tab,key,at)
	local from,page=at or 0,api.rows()
	local target
	if key=="DOWN"then
		target=from+1
	elseif key=="UP"then
		target=at and at-1 or 1
	elseif key=="HOME"then
		target=1
	elseif key=="END"then
		target=#walk
	elseif key=="PAGEDOWN"then
		target=from+page
	else
		target=(at or 1)-page
	end
	target=math.max(1,math.min(#walk,target))
	if target==at then
		return
	end
	if tab=="deaths"then
		api.select(walk[target])
	else
		keys.held=A.journalLineKey(walk[target])
	end
	api.reveal(target)
end

local function press(frame,key)
	local api=A.journalKeysApi
	if inCombat()or type(api)~="table"then
		return
	end
	if api.view.editing~=nil or(type(GetCurrentKeyBoardFocus)=="function"and GetCurrentKeyBoardFocus()~=nil)then
		propagate(frame,true)
		return
	end
	local walk,tab=walkOf(api)
	walk=walk or{}
	local at=#walk>0 and placeOf(api,walk,tab)or nil
	local action=HANDLED[key]
	if#walk==0 or(action=="open"and(at==nil or(tab=="deaths"and not api.canTypeKiller())))then
		propagate(frame,true)
		return
	end
	propagate(frame,false)
	queueRestore(frame)
	if action~="open"then
		move(api,walk,tab,key,at)
	elseif tab=="deaths"then
		api.typeKiller()
	else
		api.openLine(walk[at])
	end
end

local function onKeyDown(frame,key)
	if HANDLED[key]==nil then
		if keys.propagating==false then
			propagate(frame,true)
		end
		return
	end
	local ok,err=pcall(press,frame,key)
	if not ok then
		A.drop("keys",err)
	end
end

function A.paintJournalKeys(frame)
	local api=A.journalKeysApi
	if type(api)~="table"or frame==nil then
		return
	end
	keys.frame=frame
	if not frame.keysWired then
		frame.keysWired=true
		frame:SetScript("OnKeyDown",onKeyDown)
	end
	local walk,tab=walkOf(api)
	if tab=="instances"then
		placeOf(api,walk,tab)
	end
	if walk==nil then
		sync(frame,false,"tab")
	elseif api.view.editing~=nil then
		sync(frame,false,"editing")
	else
		sync(frame,true)
	end
end

A.on("PLAYER_REGEN_DISABLED",function()
	local frame=keys.frame
	if frame==nil then
		keys.combat=true
		return
	end
	if keys.propagating~=true then
		propagate(frame,true)
	end
	local was=keys.enabled
	if was then
		pcall(frame.EnableKeyboard,frame,false)
	end
	keys.enabled=false
	keys.combat=true
	if was then
		A.trace("keyboard",{state="off",reason="combat"},"data")
	end
end)

A.on("PLAYER_REGEN_ENABLED",function()
	keys.combat=false
	local frame=keys.frame
	if frame~=nil and frame:IsShown()then
		A.paintJournalKeys(frame)
	end
end)
