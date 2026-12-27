-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

function A.ownGuid()
	return A.str((A.ask(UnitGUID,"player")))
end

function A.chatWindowCount()
	local constants=type(Constants)=="table"and Constants.ChatFrameConstants
	local count=type(constants)=="table"and constants.MaxChatWindows or NUM_CHAT_WINDOWS
	return type(count)=="number"and count or nil
end

function A.chatWindowReserved()
	local info=C_ChatInfo
	if type(info)=="table"and type(info.GetNumReservedChatWindows)=="function"then
		local ok,count=pcall(info.GetNumReservedChatWindows)
		if ok and type(count)=="number"and count>=2 and count==math.floor(count)then
			return count
		end
	end
	return 2
end

local function chatWindowTable()
	local store=A.db()
	local ui=store and type(store.ui)=="table"and store.ui or nil
	return ui and type(ui.chatWindows)=="table"and ui.chatWindows or nil
end

local function storedChatWindow()
	local held,guid=chatWindowTable(),A.ownGuid()
	return held and guid and held[guid]or nil
end

local function chatWindowInRange(index)
	local count=A.chatWindowCount()
	return type(index)=="number"and index==math.floor(index)and index>A.chatWindowReserved()
		and count~=nil and index<=count
end

local function chatWindowReservedSlot(index)
	return type(index)=="number"and index==math.floor(index)and index>=2
		and index<=A.chatWindowReserved()
end

function A.chatWindowState(index)
	if not chatWindowInRange(index)or type(GetChatWindowInfo)~="function"
		or type(FCF_IsChatWindowIndexActive)~="function"then
		return nil,false
	end
	local okName,name=pcall(GetChatWindowInfo,index)
	local okOpen,open=pcall(FCF_IsChatWindowIndexActive,index)
	return okName and type(name)=="string"and name or nil,okOpen and open and true or false
end

local sessionChatWindow

function A.holdChatWindow(index)
	if index~=nil and index~=1 then
		local _,open=A.chatWindowState(index)
		if not open then
			return false
		end
	end
	if index==nil then
		sessionChatWindow=nil
	else
		sessionChatWindow=index~=1 and index
	end
	A.sayRouteMoved()
	return true
end

function A.chatRoute()
	local held
	if sessionChatWindow~=nil then
		held=sessionChatWindow or nil
	else
		held=storedChatWindow()
	end
	if held==nil then
		return nil,"main",nil,nil,nil
	end
	if chatWindowReservedSlot(held)then
		return nil,"main","closed",held,nil
	end
	if not chatWindowInRange(held)then
		return nil,"main","none",held,nil
	end
	local name,open=A.chatWindowState(held)
	if not open then
		return nil,"main","closed",held,name
	end
	local okFrame,frame=false,nil
	if type(FCF_GetChatFrameByID)=="function"then
		okFrame,frame=pcall(FCF_GetChatFrameByID,held)
	end
	if not okFrame or type(frame)~="table"or type(frame.AddMessage)~="function"then
		return nil,"main","none",held,name
	end
	return frame,tostring(held),nil,held,name
end

function A.chatWindow()
	local held=storedChatWindow()
	return chatWindowInRange(held)and held or nil
end

function A.setChatWindow(index)
	local store=A.db()
	local guid=A.ownGuid()
	if not store or not A.writable()or guid==nil then
		return false
	end
	if index==1 then
		index=nil
	end
	if index~=nil and not chatWindowInRange(index)then
		return false
	end
	store.ui=type(store.ui)=="table"and store.ui or{}
	local held=store.ui.chatWindows
	if type(held)~="table"then
		held={}
	end
	held[guid]=index
	store.ui.chatWindows=next(held)~=nil and held or nil
	A.sayRouteMoved()
	A.notifySettingsPage("chatWindow")
	return true
end

function A.chatWindowChoice()
	local held=A.chatWindow()
	return held and tostring(held)or"main"
end

function A.setChatWindowChoice(value)
	if value=="main"then
		return A.setChatWindow(nil)
	end
	local index=tonumber(value)
	if index==nil then
		return false
	end
	return A.setChatWindow(index)
end

local function chatWindowLabel(index,name)
	return(name and name~="")and name or("Window %d"):format(index)
end

function A.chatWindowChoices()
	local choices={{value="main",label="Main chat"}}
	local count=A.chatWindowCount()or 0
	local held=A.chatWindow()
	for index=A.chatWindowReserved()+1,count do
		local name,open=A.chatWindowState(index)
		if open or index==held then
			choices[#choices+1]={value=tostring(index),label=chatWindowLabel(index,name)}
		end
	end
	return choices
end

local CHAT_TAB_NAME="DeathHistory"

local CHAT_TAB_FAULTS={
	full="no chat window could be opened: the game holds as many as it allows",
	refused="no chat window could be opened: the game's chat window call failed",
	stray="no chat window could be opened: the game answered a window this addon does not use",
}

function A.makeChatTab()
	if type(C_Timer)~="table"or type(C_Timer.After)~="function"then
		return false
	end
	C_Timer.After(0,A.timed("chat-tab",function()
		local count=A.chatWindowCount()or 0
		for index=A.chatWindowReserved()+1,count do
			local name,open=A.chatWindowState(index)
			if open and name==CHAT_TAB_NAME then
				A.setChatWindow(index)
				A.trace("chat-tab",{state="reused",chatWindow=tostring(index)},"data")
				A.say(("lines print in the %s chat window"):format(CHAT_TAB_NAME))
				return
			end
		end
		local ok,frame,index=false,nil,nil
		if type(FCF_OpenNewWindow)=="function"then
			ok,frame,index=pcall(FCF_OpenNewWindow,CHAT_TAB_NAME,true)
		end
		local state=(not ok and"refused")or(frame==nil and"full")
			or(not chatWindowInRange(index)and"stray")or nil
		if state~=nil then
			A.trace("chat-tab",{state=state},"data")
			A.say(CHAT_TAB_FAULTS[state])
			return
		end
		A.setChatWindow(index)
		A.trace("chat-tab",{state="made",chatWindow=tostring(index)},"data")
		A.say(("lines print in the new %s chat window"):format(CHAT_TAB_NAME))
	end))
	return true
end
