-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

local LINK_TYPE="addon"
local PREFIX=LINK_TYPE..":"..ADDON..":"

local DEATH_KIND="death"
local SEARCH_KIND="search"

local registered=false

local function carriable(text)
	return type(text)=="string"and text~=""and not text:find("[|\r\n]")
end

local function link(kind,payload,text)
	if not carriable(text)then
		return text
	end
	if not(registered and carriable(payload))then
		return text
	end

	return("|H%s%s:%s|h%s[%s]|r|h"):format(PREFIX,kind,payload,A.colorEscape("link"),text)
end

function A.deathLink(id,text)
	if type(id)~="number"or id~=math.floor(id)or id<0 then
		return text
	end
	return link(DEATH_KIND,("%d"):format(id),text)
end

function A.searchLink(search,text)
	return link(SEARCH_KIND,search,text)
end

function A.linksAvailable()
	return registered
end

function A.deathLinkLine(rec)
	if type(rec)~="table"or type(rec.id)~="number"or not registered then
		return nil
	end
	local text=("Open death #%d"):format(rec.id)
	local built=A.deathLink(rec.id,text)
	return built~=text and built or nil
end

local function shown(id)
	local db=A.db()
	local deaths=db and db.deaths
	if type(deaths)~="table"then
		return nil
	end
	for i=#deaths,1,-1 do
		if type(deaths[i])=="table"and deaths[i].id==id then
			return deaths[i]
		end
	end
	return nil
end

local function route(raw)
	if type(raw)~="string"or not A.readable(raw)or raw:sub(1,#PREFIX)~=PREFIX then
		return false
	end

	local kind,payload=raw:sub(#PREFIX+1):match("^(%a+):(.+)$")
	if not kind then
		return false
	end

	if kind==DEATH_KIND then
		local id=payload:match("^%d+$")and tonumber(payload)or nil
		A.trace("open",{source="link",link=DEATH_KIND,id=id},"data")
		if not id then
			return true
		end
		local rec=shown(id)
		if rec then
			A.openJournal(rec,"deaths")
		else
			A.say(("death #%d is no longer saved"):format(id))
		end
		return true
	end

	if kind==SEARCH_KIND then
		A.trace("open",{source="link",link=SEARCH_KIND,len=#payload},"data")
		A.openJournal(nil,"deaths",payload)
		return true
	end

	return false
end

local function register()
	local registry=EventRegistry
	if type(registry)~="table"or type(registry.RegisterCallback)~="function"then
		A.drop("register:SetItemRef","the client offers no EventRegistry")
		return false
	end

	local ok,err=pcall(registry.RegisterCallback,registry,"SetItemRef",function(_,raw)
		local routed,why=pcall(route,raw)
		if not routed then
			A.drop("link",why)
		end
	end)
	if not ok then
		A.drop("register:SetItemRef",err)
	end
	return ok
end

registered=register()==true

function A.clickLink(kind,payload)
	if not registered then
		return false,"links are not registered"
	end
	if(kind~=DEATH_KIND and kind~=SEARCH_KIND)or not carriable(payload)then
		return false,"no link carries that"
	end
	local registry=EventRegistry
	if type(registry.TriggerEvent)~="function"then
		return false,"the client offers no TriggerEvent"
	end
	local ok,err=pcall(registry.TriggerEvent,registry,"SetItemRef",PREFIX..kind..":"..payload)
	if not ok then
		return false,A.errorText(err)
	end
	return true
end
