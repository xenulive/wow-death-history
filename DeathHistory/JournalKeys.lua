-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local keys={combat=false,enabled=false,propagating=nil,frame=nil,restoreQueued=false,hintForm=nil,
	hintPhrases=nil}

local HANDLED={
	UP="move",DOWN="move",HOME="move",END="move",
	PAGEUP="page",PAGEDOWN="page",
	ENTER="open",
}

local HINTS={
	deaths={
		arrows={"\226\134\145 \226\134\147 move","Home End first last","PgUp PgDn page","Enter type killer",
			"Esc close"},
		words={"Up Down move","Home End first last","PgUp PgDn page","Enter type killer","Esc close"},
	},
	instances={
		arrows={"\226\134\145 \226\134\147 move","PgUp PgDn card","Enter open in Deaths","Esc close"},
		words={"Up Down move","PgUp PgDn card","Enter open in Deaths","Esc close"},
	},
}
local SEPARATOR={arrows=" \194\183 ",words=", "}
local HINT_ROLE="rowClock"
local HINT_GAP,HINT_SIDE,HINT_RISE=12,14,10

function A.keyHintText(tab,phrases)
	local hint=HINTS[tab]
	if hint==nil then
		return nil
	end
	local form=A.fontShipped(HINT_ROLE)and"arrows"or"words"
	local list=hint[form]
	return table.concat(list,SEPARATOR[form],1,math.min(phrases or#list,#list)),form,#list
end

local function drawnWidth(fs)
	if type(fs)~="table"or not fs:IsShown()then
		return 0
	end
	return fs:GetStringWidth()or 0
end

local function fullWidth(fs)
	local measure=fs.GetUnboundedStringWidth or fs.GetStringWidth
	local ok,w=pcall(measure,fs)
	return ok and type(w)=="number"and w or 0
end

local function paintHint(frame,walk,tab)
	local hint=frame.keyHint
	if hint==nil then
		hint=A.roleText(frame,HINT_ROLE,"OVERLAY","RIGHT")
		hint:SetWordWrap(false)
		frame.keyHint=hint
	end
	local text,form,phrases=A.keyHintText(tab)
	if text==nil or walk==nil or#walk==0 then
		keys.hintForm,keys.hintPhrases=nil,nil
		hint:Hide()
		return
	end
	A.styleRole(hint,HINT_ROLE)
	local left=tab=="deaths"and drawnWidth(frame.sortLine)or 0
	local right=drawnWidth(frame.footer)
	local room=frame:GetWidth()-2*HINT_SIDE-left-right-(left>0 and HINT_GAP or 0)-HINT_GAP
	local kept=phrases
	hint:SetText(text)
	while kept>0 and fullWidth(hint)>room do
		kept=kept-1
		hint:SetText((A.keyHintText(tab,kept)))
	end
	keys.hintPhrases=kept
	if kept==0 then
		keys.hintForm=nil
		hint:SetText("")
		hint:Hide()
		return
	end
	keys.hintForm=form
	hint:ClearAllPoints()
	hint:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-(HINT_SIDE+right+HINT_GAP),HINT_RISE+A.footBand())
	hint:SetWidth(math.max(room,1))
	hint:Show()
end

local function inCombat()
	return keys.combat or(type(InCombatLockdown)=="function"and InCombatLockdown()==true)
end

local function walkOf(api)
	local view=api.view
	if view.tab=="deaths"and not view.fresh then
		return view.entries,"deaths"
	elseif view.tab=="instances"then
		return A.instancesScope(),"instances"
	end
	return nil
end

local function placeOf(api,walk,tab)
	local rec=tab=="deaths"and api.view.selected or api.view.instSel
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
	C_Timer.After(0,A.timed("keys",function()
		keys.restoreQueued=false
		propagate(frame,true)
	end))
end

local function sync(frame,active,reason)
	if inCombat()or frame==nil then
		return
	end
	if active~=keys.enabled and pcall(frame.EnableKeyboard,frame,active)then
		keys.enabled=active
		A.trace("keyboard",{state=active and"on"or"off",reason=active and"none"or reason,
			hint=keys.hintForm,phrases=keys.hintPhrases},"data")
	end
	if active and keys.propagating~=true and not keys.restoreQueued then
		propagate(frame,true)
	end
end

local function move(api,walk,tab,key,at)
	if tab=="instances"and(key=="PAGEUP"or key=="PAGEDOWN")then
		A.instancesCard(key=="PAGEUP"and-1 or 1)
		return
	end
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
		api.reveal(target)
	else
		A.instancesSelect(walk[target])
	end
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
		A.instancesOpen()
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
	paintHint(frame,walk,tab)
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
