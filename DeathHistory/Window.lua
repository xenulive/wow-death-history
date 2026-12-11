-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local USAGE={
	"/dh window journal <deaths||instances||stats||causes||charts||about||settings>  opens the journal on that tab with the newest death selected, causes and charts the Stats tab at that page",
	"/dh window journal settings foot  opens the Settings tab with its settings column scrolled to its foot",
	"/dh window journal instances boss  opens the Instances tab on its first card, narrowed to its first boss line",
	"/dh window look scale <70-150>||large <on||off>||clock <game||24||12>  sets the journal's scale, Large text or clock in the sandbox's copy, refused outside the sandbox",
	"/dh window toast  shows the toast for the newest death",
	"/dh window tooltip  raises the sample tooltip for the newest death's killer at the screen's center",
	"/dh window recap  opens the journal on the newest death and raises its Recap line's tooltip",
	"/dh window map <points||heat>  opens the world map on the map holding the most deaths, drawing that layer",
	"/dh window addons  opens the game's AddOns list with its search box empty",
	"/dh window key <down||up||home||end||pageup||pagedown||enter>  presses that key on the open journal through its own key handler",
	"/dh window hover <row||off>  lights that list row as the pointer over it does, or lets it go",
	"/dh window link <last||search <text>>  clicks the newest death's link, or a search link, through the game's link click",
	"/dh window chat <n||stored>  prints the addon's lines in chat window n for this session, storing nothing, or lets the stored choice route",
	"/dh window bindings  opens the game's key bindings page at DeathHistory's section",
	"/dh window menu <char||close>  opens the journal's Character menu as a click on it does, or closes it",
	"/dh window close  hides the journal with its Recap tooltip, the toast, the sample tooltip and an AddOns list window addons opened, and the map draws its settings' layers again",
	"/dh window rect <surface>  where a view sits in screen pixels: journal, detail, recap, toast, tooltip, map, settings, minimap or addons",
	"/dh window size <width> <height>  sizes the journal for this session, held to its smallest size and the screen, and stores nothing",
	"/dh window size default  removes the stored size and puts the journal back at its default size",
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
	map=function()return type(WorldMapFrame)=="table"and WorldMapFrame or nil end,
	settings=function()return type(SettingsPanel)=="table"and SettingsPanel or nil end,
	minimap=function()return A.minimapButtonFrame()end,
	addons=function()return type(AddonList)=="table"and AddonList or nil end,
}
local RECT_ORDER={"journal","detail","recap","toast","tooltip","map","settings","minimap","addons"}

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
		A.say(("%s: %s"):format(which,why))
		return
	end
	A.say(("%s: %d,%d,%d,%d (left,top,width,height in screen pixels)"):format(which,rect.left,rect.top,
		rect.width,rect.height))
end

local function openMap(layer)
	if layer~="points"and layer~="heat"then
		usage("/dh window map takes points or heat")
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
	A.holdMapLayer(layer)
	local ok,err=pcall(open,mapID)
	if not ok then
		A.holdMapLayer(nil)
		A.say(("window map: the game refused to open map %d: %s"):format(mapID,A.errorText(err)))
		return
	end
	A.attachMap()
	A.redrawMap()
	A.say(("window map: map %d, %s"):format(mapID,layer=="heat"and"heatmap"or"points"))
end

local openedAddons=false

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
	A.say(cleared and"window addons: the AddOns list, search box emptied"
		or"window addons: the AddOns list, no search box found to empty")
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
	if arg~="default"then
		width,height=(arg or""):match("^(%d+)%s+(%d+)$")
		width,height=tonumber(width),tonumber(height)
		if not(width and height)then
			usage("window size takes a width and a height in whole units, or default")
			return
		end
	end
	local w,h,rows=A.sizeJournal(width,height)
	if not w then
		A.say("window size: the journal could not be built or sized")
		return
	end
	A.say(("window size: the journal is %d by %d, %d rows"):format(w,h,rows))
end

local function setLook(arg)
	if not A.sandboxed()then
		A.say("window look: the sandbox is not up, so no setting was changed. /dh debug sandbox starts it")
		return
	end
	local key,value=(arg or""):match("^(%S+)%s+(%S+)$")
	if key=="scale"and tonumber(value)then
		A.changeSetting("windowScale",tonumber(value))
		A.say(("window look: scale %d%%"):format(A.windowScale()))
	elseif key=="large"and(value=="on"or value=="off")then
		A.changeSetting("largeText",value=="on")
		A.say(("window look: large text %s"):format(value))
	elseif key=="clock"and(value=="game"or value=="24"or value=="12")then
		A.setClock(value)
		A.say(("window look: clock %s"):format(A.clockSetting()))
	else
		usage("window look takes scale <70-150>, large <on|off> or clock <game|24|12>")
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

local function closeCharMenu()
	local menu=A.journalCharMenu()
	if menu and menu:IsMenuOpen()then
		menu:CloseMenu()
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
	menu:OpenMenu()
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
	C_Timer.After(0,function()
		local line,state=expandBindings()
		A.say("window bindings: the key bindings page, at DeathHistory's section, "..line)
		A.trace("bindings",{source="window",state=state},"data")
	end)
end

function A.windowWord(rest)
	local word,arg=rest:match("^(%S*)%s*(.-)$")
	arg=arg~=""and arg or nil
	A.panelWordTyped(word)
	if word=="journal"and arg=="settings foot"then
		if A.openJournal(nil,"settings")then
			local offset,range=A.settingsScrollTo("foot")
			A.say(("window journal: settings scrolled %d of %d"):format(offset or 0,range or 0))
		else
			usage("window journal: the journal could not be built")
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
	elseif word=="addons"then
		openAddons()
	elseif word=="key"then
		pressKey(arg)
	elseif word=="hover"then
		hoverRow(arg)
	elseif word=="link"then
		clickLink(arg)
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
		closeAddons()
		A.holdMapLayer(nil)
		A.redrawMap()
	elseif word=="rect"then
		reportWindowRect(arg)
	elseif word=="size"then
		sizeJournal(arg)
	else
		usage(word==""and"/dh window takes journal, recap, toast, tooltip, map, addons, key, hover, link, chat, bindings, menu, close, rect or size"
			or("unknown window word %q"):format(word))
	end
end
