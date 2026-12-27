-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local USAGE={
	"/dh window journal <deaths||instances||stats||causes||charts||about||settings>  opens the journal on that tab with the newest death selected, causes and charts the Stats tab at that page",
	"/dh window journal instances boss  opens the Instances tab on its first card, narrowed to its first boss line",
	"/dh window look scale <70-150>||large <on||off>||toast <on||off>||clock <game||24||12>||theme <blizzard||flat>||dense <on||off>||types <standard||colorblind>||toastclick <open||dismiss>  sets the journal's scale, Large text, toast, clock, look, Dense rows, death type colors or the toast's right click in the sandbox's copy, refused outside the sandbox",
	"/dh window toast  shows the toast for the newest death",
	"/dh window toast click <left||right>  runs the toast's release script with that button and prints what it did",
	"/dh window tooltip  raises the sample tooltip for the newest death's killer at the screen's center",
	"/dh window recap  opens the journal on the newest death and raises its Recap line's tooltip",
	"/dh window map <points||heat||both> [dot||skull||grave||cross]  opens the world map on the map holding the most deaths, drawing that layer, points in that marker",
	"/dh window zonemap <points||heat||both> [dot||skull||grave||cross]  opens the Zone Map on the map holding the most deaths, drawing that layer, points in that marker, and leaves the Shift-M setting as it was",
	"/dh window addons  opens the game's AddOns list with its search box empty, scrolled to DeathHistory's row",
	"/dh window minimap tip  raises the minimap button's tooltip as the pointer over the button does",
	"/dh window minimap angle [<0-359>||back]  prints the button's saved place, or under the sandbox saves it at that angle as a drag does, or writes back the place the last angle replaced",
	"/dh window minimap menu [hidden]  right-clicks the minimap button as the pointer does, hidden for the click as a button collector hides it, and prints where the menu opened",
	"/dh window minimap group [separate||back||open||close||hover||ground]  prints the group button's state, or gives this addon its own button back while the group button stands in for it and logs what it replaced, or puts that choice back, or opens or closes the group button's menu, or prints the width each tooltip of the group button and its open menu is held to, or the group button's ground beside the look's",
	"/dh window escape  opens the journal, closes it through the call the Escape key runs, and prints whether it hid and whether the game menu opened",
	"/dh window grip <press||release||reach>  presses the open journal's resize corner with the pointer still, lets go of it, or prints where it can be pressed and whether anything covers it",
	"/dh window key <down||up||home||end||pageup||pagedown||enter>  presses that key on the open journal through its own key handler",
	"/dh window hover <row||off>  lights that list row as the pointer over it does, or lets it go",
	"/dh window link <last||search <text>>  clicks the newest death's link, or a search link, through the game's link click",
	"/dh window match  opens the journal on the newest saved battleground, arena or world PvP death and clicks its Match line where one draws",
	"/dh window chat <n||stored>  prints the addon's lines in chat window n for this session, storing nothing, or lets the stored choice route",
	"/dh window bindings  opens the game's key bindings page at DeathHistory's section",
	"/dh window menu <char||close>  opens the journal's Character menu as a click on it does, or closes it",
	"/dh window close  hides the journal with its Recap tooltip, the toast, the sample tooltip, the minimap button's tooltip, the group button's menu, an AddOns list window addons opened and a Zone Map window zonemap opened, puts a Zone Map the player had open back on the player's map, and the maps draw their settings' layers and marker again",
	"/dh window rect <surface>  where a view sits in screen pixels: journal, detail, recap, toast, tooltip, map, zonemap, settings, minimap, minimaptip, group or addons",
	"/dh window size <width> <height>  sizes the journal for this session, held to its smallest size and the screen, and stores nothing",
	"/dh window size stored  drops this session's size and puts the journal back at its stored size, storing nothing",
	"/dh window size default  removes the stored size and puts the journal back at its default size",
	"/dh window drag <x> <y>  moves the journal's middle that far right and up from the screen's for this session, and stores nothing",
}

local function usage(lead)
	A.say(lead)
	for _,line in ipairs(USAGE)do
		A.say(line)
	end
end

local RECT_SURFACES={
	journal=function()return A.journalFrame()end,
	detail=function()return A.journalDetailFrame()end,
	recap=function()return A.recapTipShown()end,
	toast=function()return A.toastFrame()end,
	tooltip=function()return A.tooltipSampleShown()end,
	map=function()return type(WorldMapFrame)=="table"and WorldMapFrame.ScrollContainer or nil end,
	zonemap=function()
		return type(BattlefieldMapFrame)=="table"and BattlefieldMapFrame.ScrollContainer or nil
	end,
	settings=function()return type(SettingsPanel)=="table"and SettingsPanel or nil end,
	minimap=function()return A.minimapButtonFrame()end,
	minimaptip=function()return A.minimapTipShown()end,
	group=function()return A.minimapGroupMenu()end,
	addons=function()return type(AddonList)=="table"and AddonList or nil end,
}
local RECT_ORDER={"journal","detail","recap","toast","tooltip","map","zonemap","settings","minimap","minimaptip","group","addons"}

local function frameFigure(frame,getter)
	local fn=frame[getter]
	if type(fn)~="function"then
		return nil
	end
	local ok,value=pcall(fn,frame)
	if not ok or(issecretvalue and issecretvalue(value))or type(value)~="number"then
		return nil
	end
	return value
end

function A.screenRect(frame)
	if frame==nil then
		return nil,"not shown"
	end
	local visible=frame.IsVisible or frame.IsShown
	local okShown,shown=pcall(visible,frame)
	if not okShown or shown~=true then
		return nil,"not shown"
	end
	local left,top=frameFigure(frame,"GetLeft"),frameFigure(frame,"GetTop")
	local width,height=frameFigure(frame,"GetWidth"),frameFigure(frame,"GetHeight")
	local scale=frameFigure(frame,"GetEffectiveScale")
	local physical,across=nil,nil
	if type(GetPhysicalScreenSize)=="function"then
		local ok,w,h=pcall(GetPhysicalScreenSize)
		physical=ok and type(h)=="number"and h>0 and h or nil
		across=ok and type(w)=="number"and w>0 and w or nil
	end
	if not(left and top and width and height and scale and physical)then
		return nil,"no position"
	end
	local unit=scale*physical/768
	local function edge(value)
		return math.floor(value*1000+0.5)/1000
	end
	local x0=math.floor(edge(left*unit))
	local y0=math.floor(edge(physical-top*unit))
	local x1=math.ceil(edge((left+width)*unit))
	local y1=math.ceil(edge(physical-(top-height)*unit))
	x0,y0=math.max(x0,0),math.max(y0,0)
	y1=math.min(y1,math.floor(physical))
	if across then
		x1=math.min(x1,math.floor(across))
	end
	return{left=x0,top=y0,width=x1-x0,height=y1-y0}
end

local function reportWindowRect(which)
	local surface=which and RECT_SURFACES[which]or nil
	if not surface then
		A.say(("/dh window rect takes %s%s"):format(table.concat(RECT_ORDER,", "),
			which and(", and %q is none of them"):format(which)or""))
		return
	end
	local rect,why=A.screenRect(surface())
	if not rect then
		if which=="minimap"and A.minimapState().grouped then
			why="in the group button"
		end
		A.say(("%s: %s"):format(which,why))
		return
	end
	A.say(("%s: %d,%d,%d,%d (left,top,width,height in screen pixels)"):format(which,rect.left,rect.top,
		rect.width,rect.height))
end

local LAYER_WORDS={points="points",heat="heatmap",both="points over the heatmap"}

local function mapArgs(arg)
	local layer,marker=(arg or""):match("^(%S*)%s*(.-)%s*$")
	marker=marker~=""and marker or nil
	if not LAYER_WORDS[layer]or(marker and(layer=="heat"or not A.isMapMarker(marker)))then
		return nil
	end
	return layer,marker
end

local function openMap(arg)
	local layer,marker=mapArgs(arg)
	if not layer then
		usage("/dh window map takes points, heat or both, and after points or both dot, skull, grave or cross")
		return
	end
	local mapID=A.busiestMap()
	if not mapID then
		A.say("window map: no death carries a position, so no map was opened")
		return
	end
	local map=C_Map
	local open=type(map)=="table"and map.OpenWorldMap or nil
	if type(open)~="function"then
		A.say("window map: the game offers no C_Map.OpenWorldMap, so no map was opened")
		return
	end
	A.holdMapLayer(layer,marker)
	local ok,err=pcall(open,mapID)
	if not ok then
		A.holdMapLayer(nil)
		A.say(("window map: the game refused to open map %d: %s"):format(mapID,A.errorText(err)))
		return
	end
	A.attachMap()
	A.redrawMap()
	A.say(("window map: map %d, %s%s"):format(mapID,LAYER_WORDS[layer],marker and(", "..marker)or""))
end

local zoneWord

local function openZoneMap(arg)
	local layer,marker=mapArgs(arg)
	if not layer then
		usage("/dh window zonemap takes points, heat or both, and after points or both dot, skull, grave or cross")
		return
	end
	local mapID=A.busiestMap()
	if not mapID then
		A.say("window zonemap: no death carries a position, so no map was opened")
		return
	end
	local load=BattlefieldMap_LoadUI
	if type(load)~="function"then
		A.say("window zonemap: the game offers no BattlefieldMap_LoadUI, so no map was opened")
		return
	end
	local ok,loaded=pcall(load)
	local frame=BattlefieldMapFrame
	if not ok or not loaded or type(frame)~="table"then
		A.say(("window zonemap: the game did not load the Zone Map%s, so no map was opened"):format(
			ok and""or(": "..A.errorText(loaded))))
		return
	end
	local shownOk,shown=pcall(frame.IsShown,frame)
	if not shownOk then
		A.say(("window zonemap: the game refused to read the Zone Map: %s"):format(A.errorText(shown)))
		return
	end
	A.holdMapLayer(layer,marker)
	if not shown then
		local showOk,err=pcall(frame.Show,frame)
		if not showOk then
			A.holdMapLayer(nil)
			A.say(("window zonemap: the game refused to show the Zone Map: %s"):format(A.errorText(err)))
			return
		end
	end
	zoneWord=zoneWord or(shown and"moved"or"opened")
	local setOk,err=pcall(frame.SetMapID,frame,mapID)
	if not setOk then
		A.say(("window zonemap: the game refused to show map %d: %s"):format(mapID,A.errorText(err)))
		return
	end
	A.attachMap()
	A.redrawMap()
	A.say(("window zonemap: map %d, %s%s"):format(mapID,LAYER_WORDS[layer],marker and(", "..marker)or""))
end

local function closeZoneMap()
	local word=zoneWord
	zoneWord=nil
	local frame=BattlefieldMapFrame
	if not word or type(frame)~="table"then
		return
	end
	if word=="opened"then
		local ok,err=pcall(frame.Hide,frame)
		if not ok then
			A.say(("window close: the game refused to hide the Zone Map: %s"):format(A.errorText(err)))
		end
		return
	end
	local util=MapUtil
	local playerMap=type(util)=="table"and util.GetDisplayableMapForPlayer or nil
	if type(playerMap)~="function"then
		A.say("window close: the game offers no MapUtil.GetDisplayableMapForPlayer, so the Zone Map stays where it is")
		return
	end
	local ok,err=pcall(function()
		frame:SetMapID(playerMap())
	end)
	if not ok then
		A.say(("window close: the game refused to put the Zone Map back: %s"):format(A.errorText(err)))
	end
end

local openedAddons=false

local function scrollToDeathHistory(list)
	local box=list.ScrollBox
	if type(box)~="table"or type(box.ScrollToElementDataByPredicate)~="function"then
		return nil,"no AddonList.ScrollBox:ScrollToElementDataByPredicate"
	end
	local info=C_AddOns and C_AddOns.GetAddOnInfo
	if type(info)~="function"then
		return nil,"no C_AddOns.GetAddOnInfo"
	end
	local matched,count={},0
	local function isDeathHistory(node)
		local data=type(node)=="table"and type(node.GetData)=="function"and node:GetData()or nil
		local index=type(data)=="table"and data.addonIndex or nil
		if type(index)~="number"or info(index)~="DeathHistory"then
			return false
		end
		if not matched[node]then
			matched[node]=true
			count=count+1
		end
		return true
	end
	local ok,err=pcall(box.ScrollToElementDataByPredicate,box,isDeathHistory)
	if not ok then
		return nil,A.errorText(err)
	end
	if count==0 then
		return nil,"no DeathHistory row in the list"
	end
	return count
end

local function openAddons()
	local list=AddonList
	if type(list)~="table"or type(ShowUIPanel)~="function"then
		A.say("window addons: the game offers no AddonList or ShowUIPanel, so no list was opened")
		return
	end
	local search=list.SearchBox
	local cleared=type(search)=="table"and type(search.SetText)=="function"and pcall(search.SetText,search,"")
	local ok,err=pcall(ShowUIPanel,list)
	if not ok then
		A.say(("window addons: the game refused to open the AddOns list: %s"):format(A.errorText(err)))
		return
	end
	openedAddons=true
	local rows,why=scrollToDeathHistory(list)
	A.trace("addons",{source="window",inView=rows~=nil,n=rows or 0,reason=why},"data")
	A.say(("window addons: the AddOns list, %s, %s"):format(
		cleared and"search box emptied"or"no search box found to empty",
		rows and"DeathHistory in view"or("DeathHistory not brought into view: "..why)))
end

local function closeAddons()
	if not openedAddons then
		return
	end
	openedAddons=false
	if type(AddonList)=="table"and type(HideUIPanel)=="function"then
		local ok,err=pcall(HideUIPanel,AddonList)
		if not ok then
			A.say(("window close: the game refused to hide the AddOns list: %s"):format(A.errorText(err)))
		end
	end
end

local function sizeJournal(arg)
	local width,height
	local stored=arg=="stored"
	if arg~="default"and not stored then
		width,height=(arg or""):match("^(%d+)%s+(%d+)$")
		width,height=tonumber(width),tonumber(height)
		if not(width and height)then
			usage("window size takes a width and a height in whole units, stored or default")
			return
		end
	end
	local w,h,rows=A.sizeJournal(width,height,stored)
	if not w then
		A.say("window size: the journal could not be built or sized")
		return
	end
	A.say(("window size: the journal is %d by %d, %d rows"):format(w,h,rows))
end

local function dragJournal(arg)
	local x,y=(arg or""):match("^(%-?%d+)%s+(%-?%d+)$")
	if not x then
		usage("window drag takes two whole offsets from the middle of the screen, such as window drag 200 -40")
		return
	end
	if not A.placeJournal(tonumber(x),tonumber(y))then
		A.say("window drag: the journal could not be built or moved")
		return
	end
	A.say(("window drag: the journal is %s, %s from the middle of the screen, until a reload"):format(x,y))
end

local function setLook(arg)
	if not A.sandboxed()then
		A.say("window look: the sandbox is not up, so no setting was changed. /dh debug sandbox starts it")
		return
	end
	local key,value=(arg or""):match("^(%S+)%s+(%S+)$")
	if key=="scale"and tonumber(value)then
		A.keepLook()
		A.setWindowScale(tonumber(value))
		A.say(("window look: scale %d%%"):format(A.windowScale()))
	elseif key=="large"and(value=="on"or value=="off")then
		A.changeSetting("largeText",value=="on")
		A.say(("window look: large text %s"):format(value))
	elseif key=="toast"and(value=="on"or value=="off")then
		A.changeSetting("toast",value=="on")
		A.say(("window look: toast %s"):format(value))
	elseif key=="clock"and(value=="game"or value=="24"or value=="12")then
		A.setClock(value)
		A.say(("window look: clock %s"):format(A.clockSetting()))
	elseif key=="theme"and(value=="blizzard"or value=="flat")then
		A.keepLook()
		A.chooseTheme(value,"typed")
		A.say(("window look: theme %s"):format(A.theme()))
	elseif key=="dense"and(value=="on"or value=="off")then
		A.keepLook()
		A.chooseDenseRows(value=="on","typed")
		A.say(("window look: dense rows %s"):format(A.denseRows()and"on"or"off"))
	elseif key=="types"and(value=="standard"or value=="colorblind")then
		A.keepLook()
		A.setTypePalette(value,"typed")
		A.say(("window look: death type colors %s"):format(A.typePalette()))
	elseif key=="toastclick"and(value=="open"or value=="dismiss")then
		A.changeSetting("toastRightClick",value)
		A.say(("window look: toast right click %s"):format(A.setting("toastRightClick")))
	else
		usage("window look takes scale <70-150>, large <on|off>, toast <on|off>, clock <game|24|12>, "
			.."theme <blizzard|flat>, dense <on|off>, types <standard|colorblind> or toastclick <open|dismiss>")
	end
end

local KEYS={down="DOWN",up="UP",home="HOME",["end"]="END",pageup="PAGEUP",
	pagedown="PAGEDOWN",enter="ENTER"}

local function pressKey(arg)
	local key=KEYS[arg or""]
	if not key then
		usage("window key takes down, up, home, end, pageup, pagedown or enter")
		return
	end
	local frame=A.journalFrame()
	local handler=frame and frame:IsShown()and frame:GetScript("OnKeyDown")or nil
	if not handler then
		A.say("window key: the journal is not open on a list. /dh window journal deaths opens it")
		return
	end
	handler(frame,key)
	local inst,boss,id=nil,nil,nil
	if A.journalTab()=="instances"then
		inst,boss,id=A.instancesPicked()
	end
	if inst then
		A.say(("window key: %s pressed, %s%s picked, death #%s selected"):format(key,inst,
			boss and(", "..boss)or"",tostring(id or"none")))
	else
		A.say(("window key: %s pressed, death #%s selected"):format(key,tostring(A.journalSelectedId()or"none")))
	end
end

local hovered

local function unhover()
	if hovered then
		hovered:UnlockHighlight()
		hovered=nil
	end
end

local function hoverRow(arg)
	unhover()
	if arg=="off"then
		A.say("window hover: off")
		return
	end
	local i=tonumber(arg or"")
	local row=i and A.journalRow(i)or nil
	if not row then
		usage("window hover takes a shown list row's number, or off")
		return
	end
	row:LockHighlight()
	hovered=row
	A.say(("window hover: row %d lit"):format(i))
end

local function clickLink(arg)
	local kind,text=(arg or""):match("^(%S+)%s*(.-)$")
	local ok,why
	if kind=="last"then
		local rec=A.last()
		if not rec then
			A.say("window link: no death to link")
			return
		end
		ok,why=A.clickLink("death",("%d"):format(rec.id))
	elseif kind=="search"and text~=""then
		ok,why=A.clickLink("search",text)
	else
		usage("window link takes last or search <text>")
		return
	end
	A.say(ok and("window link: %s clicked"):format(kind)or("window link: %s"):format(why))
end

local MINIMAP_ANGLE_REFUSED={
	sandbox="the sandbox is not up, so the saved place was not changed. /dh debug sandbox starts it",
	range="the angle is a number from 0 up to 360",
	refused="the store takes no write, so the place holds only on screen",
	none="the debug log holds no angle to write back",
}
local function minimapAngle(arg)
	if arg==""then
		A.say("window minimap: "..A.minimapAngleReadout())
		return
	end
	local ok,why
	if arg=="back"then
		ok,why=A.minimapAngleBack()
	else
		local degrees=tonumber(arg)
		if degrees==nil then
			usage("window minimap angle takes a number from 0 to 359, back, or nothing")
			return
		end
		ok,why=A.minimapSetAngle(degrees)
	end
	A.say("window minimap: "..(ok and A.minimapAngleReadout()or MINIMAP_ANGLE_REFUSED[why]or tostring(why)))
end

local MINIMAP_UNREACHED={
	["no-button"]="no button",
	grouped="the button is in the group button. /dh window minimap group separate gives this addon its own",
}

local MINIMAP_GROUP_REFUSED={
	["not-grouped"]="no group button stands, so there is no menu to open",
	["not-host"]="another addon draws the group button, so its menu opens there",
	["no-menu"]="the group button's menu could not be drawn on this client",
	["not-open"]="the group button's menu is not open",
	refused="the store takes no write, so the choice was not changed",
	none="the debug log holds no choice to put back",
	unread="the client answered no color for the group button",
}

local MINIMAP_GROUP_ABSENT={
	["not-grouped"]="no group button stands",
	["not-host"]="another addon draws the group button",
}

local function minimapGroup(arg)
	if arg==""then
		A.say("window minimap: group "..A.minimapGroupReadout())
	elseif arg=="separate"then
		local was,why=A.minimapSeparateSet()
		A.say("window minimap: "..(was=="grouped"and"separate buttons chosen, in place of one button"
			or was=="own"and"the button is this addon's own already, so nothing was changed"
			or MINIMAP_GROUP_REFUSED[why]))
	elseif arg=="back"then
		local was,why=A.minimapSeparateBack()
		A.say("window minimap: "..(was=="grouped"and"one button chosen again"
			or was=="own"and"nothing was changed, so nothing was put back"
			or MINIMAP_GROUP_REFUSED[why]))
	elseif arg=="open"then
		local state,why=A.openMinimapGroup()
		A.say("window minimap: "..(state=="opened"and"the group button's menu is open"or MINIMAP_GROUP_REFUSED[why]))
	elseif arg=="close"then
		local state,why=A.closeMinimapGroup()
		A.say("window minimap: "..(state=="closed"and"the group button's menu is closed"or MINIMAP_GROUP_REFUSED[why]))
	elseif arg=="hover"or arg=="ground"then
		local text,why
		if arg=="hover"then
			text,why=A.minimapGroupHover()
		else
			text,why=A.minimapGroupGround()
		end
		A.say("window minimap: "..(text and("group %s: %s"):format(arg,text)
			or MINIMAP_GROUP_ABSENT[why]or MINIMAP_GROUP_REFUSED[why]))
	else
		usage("window minimap group takes separate, back, open, close, hover, ground, or nothing")
	end
end

local function clickMatch()
	if A.sandboxed()then
		A.say("window match: the sandbox is up, so the journal asks PvPHistory nothing. /dh debug sandbox off ends the sandbox")
		return
	end
	local db=A.db()
	local deaths=db and type(db.deaths)=="table"and db.deaths or{}
	local rec
	for i=#deaths,1,-1 do
		if A.pvpAsks(deaths[i])then
			rec=deaths[i]
			break
		end
	end
	if not rec then
		A.say("window match: no battleground, arena or world PvP death to open")
		return
	end
	if not A.openJournal(rec)then
		A.say("window match: the journal could not be built")
		return
	end
	local hit=A.journalMatchHit()
	if hit then
		hit:Click()
		A.say(("window match: death #%d's Match line clicked"):format(rec.id))
	else
		A.say(("window match: death #%d draws no Match line"):format(rec.id))
	end
end

local function holdChat(arg)
	if arg=="stored"then
		A.holdChatWindow(nil)
		A.say("window chat: the stored choice routes again")
		return
	end
	local index=tonumber(arg or"")
	if not index then
		usage("window chat takes a chat window's number, or stored")
		return
	end
	if A.holdChatWindow(index)then
		A.say(("window chat: lines print in chat window %d for this session"):format(index))
	else
		A.say(("window chat: chat window %d is not open, so nothing is held"):format(index))
	end
end

local JOURNAL_KIND="journal"

local UNPRESSED={
	hidden="the journal is hidden, so nothing was pressed. /dh window journal opens it",
	["menu-open"]="the game menu is open already, so Escape was not pressed",
	["no-call"]="the game offers no ToggleGameMenu, so Escape was not pressed",
	["no-grip"]="the journal has no resize corner on this client",
	pressed="the corner is already pressed. /dh window grip release lets go of it",
	["not-pressed"]="the corner is not pressed. /dh window grip press presses it",
	["no-rect"]="the game answered no place for the corner",
}

local function pressEscape()
	if not A.openJournal()then
		A.say("window escape: the journal could not be built")
		return
	end
	local ok,why=A.pressEscape(JOURNAL_KIND,A.timed("escape",function(read)
		A.trace("window-escape",{windowShown=read.windowShown,gameMenuShown=read.gameMenuShown},"ui")
		A.say(("window escape: the journal is %s, the game menu %s"):format(read.windowShown and"still shown"or"hidden",
			not read.gameMenuShown and"did not open"
				or read.gameMenuHidden and"opened and was hidden again"or"opened and could not be hidden"))
	end))
	if not ok then
		A.say("window escape: "..UNPRESSED[why])
	end
end

local function sizeText(width,height)
	return width and height and("%.2f by %.2f"):format(width,height)or"unread"
end

local GRIP={}

function GRIP.press()
	local ok,why=A.gripPress(JOURNAL_KIND,A.timed("grip",function(read)
		A.trace("grip-typed",{state="pressed",width=read.width,height=read.height,nextWidth=read.nextWidth,
			nextHeight=read.nextHeight,refused=read.refused},"ui")
		A.say(("window grip press: %s before, %s on the next frame, %s, resizes from %s to %s"):format(
			sizeText(read.width,read.height),sizeText(read.nextWidth,read.nextHeight),
			read.refused and"refused by the client"or"not refused",
			sizeText(read.minWidth,read.minHeight),sizeText(read.maxWidth,read.maxHeight)))
	end))
	if not ok then
		A.say("window grip press: "..UNPRESSED[why])
	end
end

function GRIP.release()
	local held,why=A.gripRelease(JOURNAL_KIND)
	if not held then
		A.say("window grip release: "..UNPRESSED[why])
		return
	end
	A.trace("grip-typed",{state="released",width=held.width,height=held.height},"ui")
	A.say(("window grip release: %s after it"):format(sizeText(held.width,held.height)))
end

function GRIP.reach()
	local read,why=A.gripReach(JOURNAL_KIND)
	if not read then
		A.say("window grip reach: "..UNPRESSED[why])
		return
	end
	A.trace("grip-typed",{state=read.inside and read.whole and not read.covered and"reached"or"short",
		level=read.level,inside=read.inside,covered=read.covered},"ui")
	local ok,_,physical=pcall(GetPhysicalScreenSize)
	local pixel=ok and type(physical)=="number"and physical/768 or 1
	A.say(("window grip reach: %.1f by %.1f pixels at %.1f, %.1f, %s, %s the journal, %s, level %d, insets %s"):format(
		read.width*pixel,read.height*pixel,read.left*pixel,read.bottom*pixel,
		read.whole and"full size"or"under size",read.inside and"inside"or"not inside",
		read.covered and"something draws over it"or"nothing draws over it",read.level,table.concat(read.insets," ")))
end

local function gripWord(arg)
	local run=GRIP[arg or""]
	if run then
		run()
	else
		usage("window grip takes press, release or reach")
	end
end

local function closeCharMenu()
	local menu=A.journalCharMenu()
	if menu and menu.panel:IsShown()then
		menu.closeDropdown()
	end
end

local function openCharMenu(arg)
	if arg~="char"and arg~="close"then
		usage("window menu takes char or close")
		return
	end
	local menu=A.journalCharMenu()
	if not(menu and menu:IsShown())then
		A.say("window menu: the Character menu is not shown. /dh window journal deaths opens it")
		return
	end
	if arg=="close"then
		closeCharMenu()
		A.say("window menu: closed")
		return
	end
	menu.openDropdown()
	A.say("window menu: the Character menu is open")
end

local function bindingsSection()
	local list=SettingsPanel:GetSettingsList()
	local data
	local frame=list.ScrollBox:ForEachFrame(function(each,elementData)
		local held=type(elementData)=="table"and elementData.data
		if type(held)=="table"and held.name==BINDING_HEADER_DEATHHISTORY then
			data=held
			return each
		end
	end)
	return frame,data
end

local function expandBindings()
	if type(SettingsPanel)~="table"or type(SettingsPanel.GetSettingsList)~="function"then
		return"the section not found: the page offers no settings list","no-list"
	end
	local found,frame,data=pcall(bindingsSection)
	if not found then
		return"the section not found: "..A.errorText(frame),"threw"
	end
	if type(frame)~="table"then
		return"the section not found","missing"
	end
	if data.expanded then
		return"already open","open"
	end
	local button=frame.Button
	if type(button)~="table"or type(button.Click)~="function"then
		return"not expanded: the section has no header button","no-button"
	end
	local clicked,err=pcall(button.Click,button)
	if not clicked then
		return"not expanded: "..A.errorText(err),"refused"
	end
	if data.expanded then
		return"expanded","expanded"
	end
	return"not expanded: the click left it collapsed","collapsed"
end

local function openBindings()
	local settings=Settings
	if type(settings)~="table"or type(settings.OpenToCategory)~="function"
		or settings.KEYBINDINGS_CATEGORY_ID==nil then
		A.say("window bindings: the game offers no key bindings page to open here")
		return
	end
	local ok,err=pcall(settings.OpenToCategory,settings.KEYBINDINGS_CATEGORY_ID,BINDING_HEADER_DEATHHISTORY)
	if not ok then
		A.say(("window bindings: the game refused to open the key bindings page: %s"):format(A.errorText(err)))
		return
	end
	if type(C_Timer)~="table"or type(C_Timer.After)~="function"then
		A.say("window bindings: the key bindings page, at DeathHistory's section, which no timer could open")
		return
	end
	C_Timer.After(0,A.timed("bindings",function()
		local line,state=expandBindings()
		A.say("window bindings: the key bindings page, at DeathHistory's section, "..line)
		A.trace("bindings",{source="window",state=state},"data")
	end))
end

function A.windowWord(rest)
	local word,arg=rest:match("^(%S*)%s*(.-)$")
	arg=arg~=""and arg or nil
	A.panelWordTyped(word)
	if word=="journal"and arg and(arg=="settings"or arg:sub(1,9)=="settings ")then
		local pageWord=arg:sub(10)
		local ok,why=A.openSettingsPage(pageWord~=""and pageWord or nil)
		if ok then
			local offset,range=A.settingsScrollTo("top")
			A.say(("window journal: settings page %s, scrolled %d of %d"):format(
				pageWord~=""and pageWord or"held",offset or 0,range or 0))
		else
			usage("window journal: "..why)
		end
	elseif word=="journal"and arg=="instances boss"then
		local inst,boss
		if A.openJournal(nil,"instances")then
			inst,boss=A.instancesNarrowFirst()
		end
		if boss then
			A.say(("window journal: instances narrowed to %s, %s"):format(inst,boss))
		else
			A.say("window journal: no instance to narrow, or the journal could not be built")
		end
	elseif word=="look"then
		setLook(arg)
	elseif word=="journal"then
		if not A.openJournal(nil,arg)then
			usage(arg and("window journal: %q is no tab, or the journal could not be built"):format(arg)
				or"window journal takes deaths, instances, stats, causes, charts, about or settings")
		end
	elseif word=="toast"and arg~=nil and arg:match("^click")then
		local which=arg:match("^click%s+(%S+)$")
		local button=(which=="left"and"LeftButton")or(which=="right"and"RightButton")or nil
		if not button then
			usage("window toast click takes left or right")
		else
			local clicked,action=A.toastClick(button)
			if clicked then
				A.say(("window toast click: %s %s"):format(clicked,action))
			else
				A.say("window toast click: no toast shown")
			end
		end
	elseif word=="toast"then
		local rec=A.last()
		if rec then
			A.toast(rec,true)
		else
			A.say("window toast: no death to show")
		end
	elseif word=="tooltip"then
		local n,why=A.tooltipSample()
		if not n then
			A.say(why=="no-death"and"window tooltip: no death to show"
				or"window tooltip: the game made no tooltip, so no sample was raised")
		end
	elseif word=="recap"then
		local ok,why=A.raiseRecapTip()
		if not ok then
			A.say(why=="no-recap"and"window recap: the newest death draws no Recap line, or there is no death"
				or why=="no-lines"and"window recap: the newest death's recap holds no hits to draw"
				or why=="unbuilt"and"window recap: the tooltip could not be built"
				or"window recap: the journal could not be built")
		end
	elseif word=="map"then
		openMap(arg)
	elseif word=="zonemap"then
		openZoneMap(arg)
	elseif word=="addons"then
		openAddons()
	elseif word=="minimap"and arg=="tip"then
		local n,why=A.minimapTipRaise()
		A.say("window minimap: "..(n and("tip shown, %d lines"):format(n)or MINIMAP_UNREACHED[why]))
	elseif word=="minimap"and arg and(arg=="angle"or arg:sub(1,6)=="angle ")then
		minimapAngle(arg:sub(7))
	elseif word=="minimap"and(arg=="menu"or arg=="menu hidden")then
		local entry,why=A.minimapMenuClick(arg=="menu hidden")
		if entry and entry.state=="opened"then
			A.say(("window minimap: menu opened on the %s"):format(tostring(entry.anchor)))
		elseif entry then
			A.say(("window minimap: no menu opened (%s), so the Settings tab opened"):format(tostring(entry.reason)))
		else
			A.say("window minimap: "..(MINIMAP_UNREACHED[why]or("the click wrote no menu entry (%s)"):format(why)))
		end
	elseif word=="minimap"and arg and(arg=="group"or arg:sub(1,6)=="group ")then
		minimapGroup(arg:sub(7))
	elseif word=="minimap"then
		usage("window minimap takes tip, angle, menu or group")
	elseif word=="escape"then
		pressEscape()
	elseif word=="grip"then
		gripWord(arg)
	elseif word=="key"then
		pressKey(arg)
	elseif word=="hover"then
		hoverRow(arg)
	elseif word=="link"then
		clickLink(arg)
	elseif word=="match"then
		clickMatch()
	elseif word=="chat"then
		holdChat(arg)
	elseif word=="bindings"then
		openBindings()
	elseif word=="menu"then
		openCharMenu(arg)
	elseif word=="close"then
		unhover()
		closeCharMenu()
		A.closeJournal()
		A.dropToast()
		A.tooltipSampleHide()
		A.minimapTipHide()
		A.closeMinimapGroup()
		closeAddons()
		closeZoneMap()
		A.holdMapLayer(nil)
		A.redrawMap()
	elseif word=="rect"then
		reportWindowRect(arg)
	elseif word=="size"then
		sizeJournal(arg)
	elseif word=="drag"then
		dragJournal(arg)
	else
		usage(word==""and"/dh window takes journal, look, recap, toast, tooltip, map, addons, minimap, escape, grip, key, hover, link, match, chat, bindings, menu, close, rect, size or drag"
			or("unknown window word %q"):format(word))
	end
end
