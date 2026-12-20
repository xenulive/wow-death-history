-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

BINDING_HEADER_DEATHHISTORY="DeathHistory"
BINDING_NAME_DEATHHISTORY_TOGGLE="Open or close the journal"
BINDING_NAME_DEATHHISTORY_LAST="Open the last death"

function DeathHistory_Toggle()
	A.toggleJournal()
end

function DeathHistory_OpenLast()
	A.openJournal(A.last(),"deaths")
end

local TAGS={
	"MENU_UNIT_PLAYER",
	"MENU_UNIT_ENEMY_PLAYER",
	"MENU_UNIT_FRIEND",
	"MENU_UNIT_TARGET",
	"MENU_UNIT_FOCUS",
	"MENU_UNIT_PARTY",
	"MENU_UNIT_RAID",
	"MENU_UNIT_RAID_PLAYER",
}

local registered=0

function A.menuTagsRegistered()
	return registered,#TAGS
end

local function field(value)
	if type(value)~="string"then
		return nil
	end
	if not A.readable(value)then
		return nil,"secret"
	end
	if value==""then
		return nil
	end
	return value
end

local function keyFor(guid,name)
	local kind,creatureID=A.guidKind(guid)
	if kind=="self"then
		return nil,"self"
	end
	if(kind=="creature"or kind=="vehicle")and creatureID then
		return"creature:"..creatureID
	end
	return name and("name:"..name)or nil
end

local function unitName(unit)
	if type(UnitName)~="function"then
		return nil
	end
	local ok,name=pcall(UnitName,unit)
	if not ok then
		return nil
	end
	return field(name)
end

local function resolve(contextData)
	if type(contextData)~="table"then
		return nil,"none"
	end
	local unit,unitWhy=field(contextData.unit)
	local carried,carriedWhy=field(contextData.name)
	local refused=unitWhy or carriedWhy
	local name
	if unit then
		local nameWhy
		name,nameWhy=unitName(unit)
		refused=refused or nameWhy
	end
	name=name or carried

	local location=contextData.playerLocation
	local line
	if type(location)=="table"then
		local guid,why=field(location.guid)
		refused=refused or why
		if guid then
			local key,own=keyFor(guid,name)
			if own then
				return nil,own
			end
			if key then
				return key,"location"
			end
		end
		line=location.chatLineID
	end

	if unit then
		local guid,why=A.ask(UnitGUID,unit)
		refused=refused or(why=="secret"and why or nil)
		local key,own=keyFor(type(guid)=="string"and guid or nil,name)
		if own then
			return nil,own
		end
		if key then
			return key,"unit"
		end
	end

	if type(line)~="nil"and A.readable(line)then
		local guid,why=A.ask(C_ChatInfo and C_ChatInfo.GetChatLineSenderGUID,line)
		refused=refused or(why=="secret"and why or nil)
		local key,own=keyFor(type(guid)=="string"and guid or nil,carried)
		if own then
			return nil,own
		end
		if key then
			return key,"chatline"
		end
	end

	return nil,refused or"none"
end

local function searchName(entry)
	local killer=type(entry.newest)=="table"and entry.newest.killer
	return type(killer)=="table"and type(killer.name)=="string"and killer.name or nil
end

local function build(root,name,count)
	if type(root.CreateDivider)=="function"then
		root:CreateDivider()
	end
	if type(root.CreateTitle)=="function"then
		root:CreateTitle("DeathHistory")
	end
	root:CreateButton(("Deaths to %s (%d)"):format(name,count),function()
		A.openJournal(nil,"deaths",name)
	end)
end

local function modify(tag,root,contextData)
	if type(root)~="table"or type(root.CreateButton)~="function"then
		return
	end
	if not A.setting("unitMenu")then
		A.trace("menu",{source=tag,reason="off",n=0},"data")
		return
	end
	if A.sandboxed()then
		A.trace("menu",{source=tag,reason="sandbox",n=0},"data")
		return
	end
	local key,path=resolve(contextData)
	local index=key and A.killerIndex(A.savedDB())
	local entry=index and index[key]
	local count=entry and A.num(entry.count)or 0
	local name=entry and searchName(entry)
	if count<1 or not name then
		A.trace("menu",{source=tag,reason=path,n=0},"data")
		return
	end
	build(root,name,count)
	A.trace("menu",{source=tag,reason=path,n=count},"data")
end

local function register()
	local menu=Menu
	if type(menu)~="table"or type(menu.ModifyMenu)~="function"then
		return 0
	end
	local took=0
	for i=1,#TAGS do
		local tag=TAGS[i]
		local ok=pcall(menu.ModifyMenu,tag,function(_,root,contextData)
			local built,err=pcall(modify,tag,root,contextData)
			if not built then
				A.drop("menu",err)
			end
		end)
		if ok then
			took=took+1
		end
	end
	return took
end

registered=register()
