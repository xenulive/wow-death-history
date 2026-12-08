-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local DEFAULTS={
	toast=true,toastSeconds=8,mapPoints=true,mapHeatmap=false,tooltip=true,loginLine=true,
	bestsLine=true,unitMenu=true,soundBest=false,soundSaved=false,
	rememberTab=true,rememberFilters=true,windowScale=100,largeText=false,
}

local SECONDS_MIN,SECONDS_MAX=3,30

local function valid(key,v)
	if key=="toastSeconds"then
		return type(v)=="number"and v==math.floor(v)and v>=SECONDS_MIN and v<=SECONDS_MAX
	end
	if key=="windowScale"then
		return type(v)=="number"and v==v and v~=math.huge and v~=-math.huge
	end
	return type(v)=="boolean"
end

local session={}

function A.setting(key)
	if session[key]~=nil then
		return session[key]
	end
	local db=A.db()
	local settings=db and type(db.settings)=="table"and db.settings or nil
	local v=settings and settings[key]
	if v~=nil and valid(key,v)then
		return v
	end
	return DEFAULTS[key]
end

function A.setSetting(key,value)
	if not A.writable()then
		session[key]=value
		A.repaintSettingsTab()
		return false
	end
	local db=A.db()
	if type(db.settings)~="table"then
		db.settings={}
	end
	db.settings[key]=value
	session[key]=nil
	A.repaintSettingsTab()
	A.notifySettingsPage(key)
	return true
end

function A.notifySettingsPage(key)
	A.repaintSettingsTab()
	local notify=type(Settings)=="table"and Settings.NotifyUpdate or nil
	if type(notify)=="function"then
		local ok,err=pcall(notify,"DeathHistory_"..key)
		if not ok then
			A.drop("notify:settings",err)
		end
	end
end

function A.repaintSettingsTab()
	local repaint=A.paintSettingsPageShown
	if type(repaint)=="function"then
		local ok,err=pcall(repaint)
		if not ok then
			A.drop("repaint:settings",err)
		end
	end
end

function A.changeSetting(key,value)
	if key=="toastSeconds"then
		value=math.floor(value+0.5)
	elseif key=="windowScale"then
		value=A.scaleStep(value)or DEFAULTS.windowScale
	end
	local saved=A.setSetting(key,value)
	if key=="mapPoints"or key=="mapHeatmap"then
		A.redrawMap()
	elseif key=="windowScale"or key=="largeText"then
		A.journalRelayout(key)
	elseif key=="rememberTab"or key=="rememberFilters"then
		A.journalRememberMoved(key)
	end
	return saved
end

local category
local missing
local tried=false

local SLIDERS={
	toastSeconds={min=SECONDS_MIN,max=SECONDS_MAX,step=1,label=function(value)
		return tostring(math.floor(value+0.5))
	end},
	windowScale={min=70,max=150,step=5,label=function(value)
		return("%d%%"):format(A.scaleStep(value)or 100)
	end},
}

local ROWS={
	{key="toast",label="Show the toast on each return to life"},
	{key="toastSeconds",label="Seconds the toast stays",slider=true},
	{key="mapPoints",label="Points on the world map"},
	{key="mapHeatmap",label="Heatmap on the world map"},
	{key="tooltip",label="Show what killed you on the unit tooltip"},
	{key="unitMenu",label="Unit menu entry"},
	{key="loginLine",label="Print a line at each login"},
	{key="bestsLine",label="Chat line after a best or a milestone"},
	{
		key="chatWindow",
		label="Messages print in",
		default="main",
		dropdown=function()return A.chatWindowChoices()end,
		get=function()return A.chatWindowChoice()end,
		set=function(value)A.setChatWindowChoice(value)end,
	},
	{key="soundBest",label="Sound when a death sets a best or a milestone"},
	{key="soundSaved",label="Sound when a death is recorded"},
	{key="rememberTab",label="Remember the selected tab"},
	{key="rememberFilters",label="Remember the search and filters"},
	{key="windowScale",label="Window scale",slider=true},
	{key="largeText",label="Large text"},
	{
		key="clock",
		label="Clock",
		default="game",
		dropdown=function()return A.clockChoices()end,
		get=function()return A.clockSetting()end,
		set=function(value)A.setClock(value)end,
	},
	{
		key="recorded",
		label="Record on this character",
		default=true,
		get=function()return A.characterRecorded()end,
		set=function(value)A.setCharacterRecorded(value)end,
	},
	{
		key="minimapShown",
		label="Show the minimap button",
		default=true,
		get=function()return A.minimapShown()end,
		set=function(value)A.setMinimapShown(value)end,
	},
	{
		key="minimapReset",
		label="Minimap button position",
		button="Reset position",
		tooltip="Put the minimap button back at its default place and show it.",
		click=function()A.resetMinimap()end,
	},
}

local function settings(name,...)
	local fn=Settings[name]
	local ok,a,b=pcall(fn,...)
	if not ok then
		error(name..": "..tostring(a),0)
	end
	return a,b
end

local function call(obj,method,...)
	local ok,a,b=pcall(obj[method],obj,...)
	if not ok then
		error(method..": "..tostring(a),0)
	end
	return a,b
end

local function addButton(layout,row)
	if type(CreateSettingsButtonInitializer)~="function"or type(layout)~="table"
		or type(layout.AddInitializer)~="function"then
		A.drop("absent:button")
		return
	end
	local initializer=CreateSettingsButtonInitializer(row.label,row.button,function()
		row.click()
	end,row.tooltip,true)
	call(layout,"AddInitializer",initializer)
end

local function dropdownOptions(row)
	return function()
		local container=Settings.CreateControlTextContainer()
		for _,choice in ipairs(row.dropdown())do
			container:Add(choice.value,choice.label)
		end
		return container:GetData()
	end
end

local function register(cat,layout,row)
	if row.button then
		addButton(layout,row)
		return
	end
	if row.dropdown and(type(Settings.CreateDropdown)~="function"
		or type(Settings.CreateControlTextContainer)~="function")then
		A.drop("absent:dropdown")
		return
	end
	local key=row.key
	local get=row.get or function()
		return A.setting(key)
	end
	local set=row.set or function(value)
		A.changeSetting(key,value)
	end
	local default=DEFAULTS[key]
	if default==nil then
		default=row.default
	end
	local setting=settings("RegisterProxySetting",cat,"DeathHistory_"..key,type(default),row.label,default,get,set)
	if row.slider then
		local range=SLIDERS[key]
		local options=settings("CreateSliderOptions",range.min,range.max,range.step)
		local labels=type(MinimalSliderWithSteppersMixin)=="table"and MinimalSliderWithSteppersMixin.Label
		if type(labels)=="table"and labels.Right~=nil then
			call(options,"SetLabelFormatter",labels.Right,range.label)
		end
		settings("CreateSlider",cat,setting,options)
	elseif row.dropdown then
		settings("CreateDropdown",cat,setting,dropdownOptions(row))
	else
		settings("CreateCheckbox",cat,setting)
	end
end

local function build()
	local cat,layout=settings("RegisterVerticalLayoutCategory","DeathHistory")
	for _,row in ipairs(ROWS)do
		register(cat,layout,row)
	end
	settings("RegisterAddOnCategory",cat)
	category=cat
end

function A.buildSettings()
	if tried then
		return
	end
	tried=true
	if type(Settings)~="table"or type(Settings.RegisterProxySetting)~="function"then
		missing="absent:settings"
		A.drop(missing)
		return
	end
	local ok,err=pcall(build)
	if not ok then
		missing="build:settings"
		A.drop(missing,err)
	end
end

function A.openSettings()
	if type(InCombatLockdown)=="function"and InCombatLockdown()then
		return false,"the settings page does not open during combat"
	end
	if category then
		local ok,err=pcall(function()
			settings("OpenToCategory",(call(category,"GetID")))
		end)
		if ok then
			return true
		end
		A.drop("open:settings",err)
		return false,"the settings page could not be opened: "..tostring(err)
	end
	if missing=="absent:settings"then
		return false,"the game offers no AddOns settings page here"
	elseif missing=="build:settings"then
		return false,"the settings page could not be built: "..tostring(A.drops[missing].err)
	end
	return false,"the settings page is built at login"
end
