-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local wordTip={frame=nil,up=false}

local function uiTable()
	return A.UI_CONFIG.ui()
end

local function finite(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local function openTab(tab)
	if not A.openJournal(nil,tab)then
		A.say("the journal could not be built. /deathhistory drops says why")
	end
end

local MENU_ENTRIES={
	{kind="title",text=A.displayName()},
	{kind="button",text="Death journal",run=function()A.toggleJournal()end},
	{kind="button",text="Instances",run=function()openTab("instances")end},
	{kind="button",text="Stats",run=function()openTab("stats")end},
	{kind="divider"},
	{kind="button",text="Settings",run=function()openTab("settings")end},
	{kind="divider"},
	{kind="button",text="Reset button position",run=function()A.runSetting("minimapReset")end},
	{
		kind="button",
		text="Hide this button",
		run=function()
			if not A.changeSetting("minimapShown",false)then
				A.say("the button could not be hidden: "..A.refusedText(select(2,A.writable())))
				return
			end
			A.say("minimap button hidden. /dh settings opens the switch that shows it again")
		end,
	},
}

function A.minimapMenuEntries()
	return MENU_ENTRIES
end

function A.minimapMenuFallback()
	openTab("settings")
end

function A.minimapAngleReadout()
	local ui=uiTable()
	local angle=ui and ui.minimapAngle
	local held=ui and ui.minimapFree
	local free=type(held)=="table"and("%s,%s"):format(tostring(held.x),tostring(held.y))or"absent"
	return("angle=%s free=%s"):format(angle~=nil and tostring(angle)or"absent",free)
end

function A.minimapSetAngle(degrees)
	if not A.sandboxed()then
		return false,"sandbox"
	end
	if not(finite(degrees)and degrees>=0 and degrees<360)then
		return false,"range"
	end
	local ui=uiTable()
	if not ui then
		return false,"refused"
	end
	local held,was=ui.minimapFree,ui.minimapAngle
	ui.minimapFree=nil
	ui.minimapAngle=degrees%360
	if type(held)=="table"then
		A.trace("minimap/angle",{state="set",angle=degrees,was="free",x=held.x,y=held.y},"data")
	else
		A.trace("minimap/angle",{state="set",angle=degrees,was=was==nil and"absent"or was},"data")
	end
	A.applyMinimapState()
	return true
end

function A.minimapAngleBack()
	if not A.sandboxed()then
		return false,"sandbox"
	end
	local entries=A.debugEntries()
	local set
	for i=#entries,1,-1 do
		local e=entries[i]
		if e.ev=="minimap/angle"and e.state=="set"then
			set=e
			break
		end
	end
	if not set then
		return false,"none"
	end
	local ui=uiTable()
	if not ui then
		return false,"refused"
	end
	local x,y=tonumber(set.x),tonumber(set.y)
	if set.was=="free"and finite(x)and finite(y)then
		ui.minimapFree={x=x,y=y}
	else
		ui.minimapFree=nil
		local angle=tonumber(set.was)
		ui.minimapAngle=finite(angle)and angle or nil
	end
	A.trace("minimap/angle",{state="back",was=set.was},"data")
	A.applyMinimapState()
	return true
end

local function unreached()
	return A.minimapState().grouped and"grouped"or"no-button"
end

function A.minimapGroupReadout()
	local held=A.minimapGroupState()
	local place="no place of its own"
	if held.free then
		place="free of the minimap"
	elseif held.angle then
		place="at "..A.minimapAngleText(held.angle)
	end
	return("%s, %d %s, %s chosen, the menu %s, %s"):format(
		held.grouped and("grouped under "..tostring(held.host))or"not grouped",
		held.members,held.members==1 and"member"or"members",
		held.separate and"separate buttons"or"one button",
		held.open and"open"or"closed",place)
end

local function groupFrame()
	local held=A.minimapGroupState()
	if not held.grouped then
		return nil,"not-grouped"
	end
	local frame=held.host=="DeathHistory"and rawget(_G,"DeathHistoryMinimapGroupButton")or nil
	if type(frame)~="table"then
		return nil,"not-host"
	end
	return frame
end

local function tooltipWidth(getter)
	local ok,text=pcall(function()
		local width=GameTooltip[getter](GameTooltip)
		return finite(width)and("%.0f"):format(width)or"unread"
	end)
	return ok and text or"unread"
end

local function hoverWidth(frame)
	local ok,text=pcall(function()
		frame:GetScript("OnEnter")(frame)
		if not(GameTooltip:IsShown()and GameTooltip:GetOwner()==frame)then
			return"no tooltip"
		end
		return("%s asked, %s drawn"):format(tooltipWidth("GetMinimumWidth"),tooltipWidth("GetWidth"))
	end)
	pcall(function()frame:GetScript("OnLeave")(frame)end)
	return ok and text or"unread"
end

function A.minimapGroupHover()
	local group,why=groupFrame()
	if not group then
		return nil,why
	end
	local menu=A.minimapGroupMenu()
	if not(menu and menu:IsShown())then
		return nil,"not-open"
	end
	local parts={"group button "..hoverWidth(group)}
	for _,row in ipairs(menu.rows)do
		if row:IsShown()then
			parts[#parts+1]=("%s %s"):format(tostring(row.label:GetText()),hoverWidth(row))
		end
	end
	return table.concat(parts,"; ")
end

function A.minimapGroupGround()
	local group,why=groupFrame()
	if not group then
		return nil,why
	end
	local ok,text=pcall(function()
		local r,g,b,a=group.ground:GetVertexColor()
		local wantR,wantG,wantB,wantA=A.color("minimapGround")
		return("%.2f,%.2f,%.2f,%.2f drawn, %.2f,%.2f,%.2f,%.2f in the %s look"):format(
			r,g,b,a,wantR,wantG,wantB,wantA,A.theme())
	end)
	if not ok then
		return nil,"unread"
	end
	return text
end

function A.minimapSeparateSet()
	if not A.minimapState().grouped then
		A.trace("minimap/separate",{state="set",was="own"},"data")
		return"own"
	end
	if not A.changeSetting("minimapGroup",false)then
		return nil,"refused"
	end
	A.trace("minimap/separate",{state="set",was="grouped"},"data")
	return"grouped"
end

function A.minimapSeparateBack()
	local entries=A.debugEntries()
	local set
	for i=#entries,1,-1 do
		local e=entries[i]
		if e.ev=="minimap/separate"and e.state=="set"then
			set=e
			break
		end
	end
	if not set then
		return nil,"none"
	end
	if set.was=="grouped"and not A.changeSetting("minimapGroup",true)then
		return nil,"refused"
	end
	A.trace("minimap/separate",{state="back",was=set.was},"data")
	return set.was
end

function A.minimapMenuClick(hidden)
	local button=A.minimapState().built and A.minimapButton()or nil
	if not(button and button:IsVisible())then
		return nil,unreached()
	end
	if hidden then
		pcall(button.Hide,button)
	end
	local ok,err=pcall(button:GetScript("OnClick"),button,"RightButton")
	if hidden then
		pcall(button.Show,button)
	end
	if not ok then
		return nil,"threw",err
	end
	local entries=A.debugEntries()
	for i=#entries,1,-1 do
		if entries[i].ev=="minimap/menu"then
			return entries[i]
		end
	end
	return nil,"no-entry"
end

function A.minimapButtonFrame()
	return A.minimapState().built and A.minimapButton()or nil
end

local function wordTipFrame()
	if wordTip.frame==nil and type(CreateFrame)=="function"then
		local ok,frame=pcall(CreateFrame,"GameTooltip","DeathHistoryMinimapTooltip",UIParent,
			"GameTooltipTemplate")
		if ok and type(frame)=="table"and type(frame.SetOwner)=="function"then
			wordTip.frame=frame
		elseif not ok then
			A.drop("build:minimaptip",frame)
		end
	end
	return wordTip.frame
end

local function drawWordTip(button,tip)
	tip:SetOwner(button,"ANCHOR_LEFT")
	A.styleTooltip(tip)
	tip:ClearLines()
	local lines,state=A.minimapLines()
	local drawn=A.drawTooltipLines(tip,lines)
	tip:Show()
	A.trace("minimap/tooltip",{state=state,lines=drawn,frame="own"},"data")
	return drawn
end

function A.minimapTipRaise()
	local button=A.minimapState().built and A.minimapButton()or nil
	if not(button and button:IsVisible())then
		return nil,unreached()
	end
	local tip=wordTipFrame()
	if tip==nil then
		return nil,"no-button"
	end
	local ok,drawn=pcall(drawWordTip,button,tip)
	if not ok then
		A.drop("minimap:tooltip",drawn)
		return nil,"no-button"
	end
	wordTip.up=tip:IsShown()==true
	if not wordTip.up then
		return nil,"no-button"
	end
	return drawn
end

function A.minimapTipShown()
	local tip=wordTip.frame
	if wordTip.up and tip~=nil and tip:IsShown()then
		return tip
	end
	return nil
end

function A.minimapTipHide()
	if wordTip.up and wordTip.frame~=nil then
		pcall(wordTip.frame.Hide,wordTip.frame)
	end
	wordTip.up=false
	local button=A.minimapState().built and A.minimapButton()or nil
	if button and GameTooltip then
		pcall(A.hideOwnedTooltip,button)
	end
end

function A.minimapLogin()
	local ok,placed=pcall(A.applyMinimapState)
	if not ok then
		A.drop("minimap:login",placed)
		return
	end
	if not placed then
		A.trace("minimap",{state="unbuilt",reason="login"},"data")
	end
end
