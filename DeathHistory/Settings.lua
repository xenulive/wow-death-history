-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local session

local function refused(line)
	A.say(line)
	A.settingsOutcome(line,true)
	return false
end

function A.settingsStore(create)
	local db=A.db()
	local saved=db and type(db.settings)=="table"and db.settings or nil
	local ok,why=A.writable()
	if ok then
		if create and not saved then
			saved={}
			db.settings=saved
		end
		return saved
	end
	if create then
		session=session or{}
		refused(A.refusedText(why))
	end
	return session and setmetatable(session,{__index=saved})or saved
end

local function followed(row,after)
	local key=row.key or row.shared
	row.get=function()
		local settings=A.settingsStore()
		return settings and settings[key]
	end
	row.set=function(value)
		A.settingsStore(true)[key]=value
		after(key)
	end
	return row
end

local function mapRow(row)
	row.section="World map"
	return followed(row,function()A.redrawMap()end)
end

local function rememberRow(shared)
	return followed({shared=shared,default=true},function(key)A.journalRememberMoved(key)end)
end

local function kept(store)
	return function(value)
		local ok,why=A.writable()
		if not ok then
			return refused(A.refusedText(why))
		end
		return store(value)
	end
end

local PLAY_LINES={
	muted="the game's sound is off or a cutscene is playing, so nothing played",
	throttled="that sound just played. Try again in a moment",
	["no-call"]="the game did not take the sound, so nothing played",
	["no-id"]="this game has no such sound, so nothing played",
}

local function play(cue)
	return{text="Play",click=function()
		local played,reason=A.playCue(cue,nil,true)
		return played or refused(PLAY_LINES[reason]or PLAY_LINES["no-id"])
	end}
end

local function toastRightClicks()
	return{
		{value="open",label="Opens the journal"},
		{value="dismiss",label="Dismisses the toast"},
	}
end

A.settingRows({
	{shared="minimapShown"},
	{shared="minimapReset"},
	{shared="minimapGroup"},
	{shared="loginLine",default=true,
		tooltip="Print one line in chat each time a character logs in, naming the version or what the login found."},
	{shared="chatWindow",default="main",choices=function()return A.chatWindowChoices()end,
		tooltip="The chat window DeathHistory's lines print in on this character.",
		get=function()return A.chatWindowChoice()end,
		set=kept(function(value)return A.setChatWindowChoice(value)or refused("that chat window could not be chosen")end),
		beside={text="New chat window",click=function()
			if not A.makeChatTab()then
				return refused("no chat window could be opened: the game offers no timer to open it on")
			end
			A.settingsOutcome("opening a chat window named DeathHistory")
		end}},
	rememberRow("rememberTab"),
	rememberRow("rememberFilters"),
	{shared="windowReset",tooltip="Put the journal back in the middle of the screen at the size it first had."},

	{shared="theme"},
	{shared="windowScale"},
	followed({key="largeText",section="Appearance",kind="check",label="Large text",default=false,
		tooltip="Draw words and figures one size larger."},function(key)A.journalRelayout(key)end),
	{shared="denseRows",tooltip="Draw the Deaths and Instances rows two thirds as tall, so more of them fit."},
	{shared="clock",default="game",choices=function()return A.clockChoices()end,
		tooltip="Which clock the addon's times are written in: the game's own choice, 24-hour or 12-hour.",
		get=function()return A.clockSetting()end,
		set=kept(function(value)
			A.setClock(value)
			return A.clockSetting()==value
		end)},
	{key="typePalette",section="Appearance",kind="list",label="Death type colors",default="standard",
		tooltip="The colors each death type draws in: the standard set, or one told apart under color blindness.",
		choices=function()return A.typePaletteChoices()end,
		get=function()return A.typePalette()end,
		set=kept(function(value)
			A.setTypePalette(value,"settings")
			return A.typePalette()==value
		end)},

	{key="toast",section="Alerts",kind="check",label="Toast on each return to life",default=true,
		tooltip="Show a toast, a popup naming the killer, on each return to life. The Toast position card on the journal's "
			.."Settings tab locks, previews and moves it."},
	{key="toastSeconds",section="Alerts",kind="number",label="Toast time",needs="toast",default=8,
		min=3,max=30,step=1,unit="sec",
		tooltip="How many seconds the toast stays. Needs Toast on each return to life."},
	{key="toastRightClick",section="Alerts",kind="list",label="Right-click on the toast",needs="toast",
		default="open",choices=toastRightClicks,
		tooltip="What a right click on the toast does: open the journal on that death, or put the toast away. "
			.."Needs Toast on each return to life."},
	{key="bestsLine",section="Alerts",kind="check",label="Bests and milestones in chat",default=true,
		tooltip="Print a line in chat after a death that set a best or a milestone."},
	{key="soundBest",section="Alerts",kind="check",label="Sound on a best or milestone",default=false,
		tooltip="Play a sound when a death sets a best or a milestone.",beside=play("newBest")},
	{key="soundSaved",section="Alerts",kind="check",label="Sound when a death is recorded",default=false,
		tooltip="Play a sound when a death is saved, on the return to life.",beside=play("saved")},

	{key="tooltip",section="Killers",kind="check",label="Killer count on unit tooltips",default=true,
		tooltip="Add lines to a unit's tooltip saying how many times it killed you, and when it last did."},
	{key="unitMenu",section="Killers",kind="check",label="Right-click menu entry",default=true,
		tooltip="Add a unit menu entry that opens the journal on the deaths to that unit."},

	mapRow({key="mapPoints",kind="check",label="Points on the world map",default=true,
		tooltip="Draw a marker on the world map for each saved death with a position."}),
	mapRow({key="mapHeatmap",kind="check",label="Heatmap on the world map",default=false,
		tooltip="Draw a glow on the world map where deaths gather, deepest red at the busiest place."}),
	mapRow({key="mapMarker",kind="list",label="Map marker",default="dot",
		choices=function()return A.MAP_MARKERS end,
		tooltip="The icon each death draws on the world map: a dot, a skull, a gravestone or a cross. "
			.."Drawn while Points on the world map is on."}),
	mapRow({key="mapMarkerColor",kind="list",label="Map marker color",default="type",
		choices=function()return A.MAP_MARKER_COLORS end,
		tooltip="The color each marker draws in: its death type's, or one color for all. "
			.."Drawn while Points on the world map is on."}),
	mapRow({key="mapZone",kind="check",label="Deaths on the Zone Map",default=true,
		tooltip="Draw the same points and heatmap on the Zone Map."}),

	{shared="recorded",default=true,
		tooltip="Record deaths on the character you are logged in on. Off stops recording on this character alone, and "
			.."the deaths already stored stay shown.",
		get=function()return A.characterRecorded()end,
		set=kept(function(value)
			return A.setCharacterRecorded(value)
				or refused("the switch could not be stored: the game gave no character to store it for")
		end)},
})

local NO_PAGE={
	waiting="the settings page is built at login",
	absent="the game offers no AddOns settings page here",
	failed="the settings page could not be built. /dh drops says why",
}

function A.settingsWhere()
	return NO_PAGE[A.settingsPageState()]or"the AddOns page: Escape, then Options, AddOns and DeathHistory."
end

local function valueText(value)
	if type(value)=="boolean"then
		return value and"on"or"off"
	end
	return tostring(value)
end

function A.settingsReadLines()
	local lines={}
	if A.settingsPageState()~="built"then
		lines[1]=A.settingsWhere()
	end
	for _,held in ipairs(A.settingsPageRows())do
		if held.control=="button"then
			lines[#lines+1]=("%s: %s, button, %s"):format(held.section,held.label,A.settingShown(held.key))
		else
			lines[#lines+1]=("%s: %s, %s, reads %s, stored %s"):format(held.section,held.label,held.control,
				held.read and valueText(held.value)or"unread",valueText(A.setting(held.key)))
		end
	end
	local state=A.journalTab()=="settings"and A.settingsState()or nil
	if state then
		lines[#lines+1]=("tab: %s, %d of %d %s drawn"):format(state.page or("find "..state.find),#state.rows,
			state.listed,state.listed==1 and"row"or"rows")
		for _,held in ipairs(state.rows)do
			lines[#lines+1]=("tab: %s, %s, shows %s%s"):format(held.label,held.control,held.value or"nothing",
				held.inert and", inert"or"")
		end
	end
	return lines
end
