-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

A.SCHEMA=1

A.ICON_TEXTURE="Interface\\AddOns\\DeathHistory\\Media\\Icon.tga"

local function readField(field)
	local api=C_AddOns and C_AddOns.GetAddOnMetadata
	if type(api)~="function"then
		return nil
	end
	local ok,value=pcall(api,ADDON,field)
	if ok and type(value)=="string"and value~=""then
		return value
	end
	return nil
end

A.version=readField("Version")

A.TAGLINE="Every death, every killer, every corpse run, remembered."

local AUTHOR_CHARACTERS={
	{name="Xenu",dim="-Sentinels",class="WARLOCK"},
	{name="Xenu Live",dim=" Normal",class="WARLOCK"},
	{name="Xenu Dead",dim=" Normal",class="WARLOCK"},
}
local TITLE_CREDIT="by "..AUTHOR_CHARACTERS[1].name..AUTHOR_CHARACTERS[1].dim

function A.windowCredit()
	return TITLE_CREDIT
end

function A.authorCharacters()
	local out={}
	for i,held in ipairs(AUTHOR_CHARACTERS)do
		out[i]={name=held.name,dim=held.dim,class=held.class}
	end
	return out
end

A.license=readField("X-License")
A.website=readField("X-Website")

A.description=readField("Notes")

local HEX="0123456789abcdef"

function A.hex8(value)
	local out={}
	for i=8,1,-1 do
		local nibble=value%16
		out[i]=HEX:sub(nibble+1,nibble+1)
		value=(value-nibble)/16
	end
	return table.concat(out)
end

A.drops={}

local logged={}

local function logDrop(reason,err)
	if logged[reason]or not A.trace then
		return
	end
	if A.trace("drop",{reason=reason,err=err~=nil and A.errorText(err)or nil},"error")then
		logged[reason]=true
	end
end

function A.drop(reason,err)
	local d=A.drops[reason]or{count=0}
	d.count=d.count+1
	d.err=d.err or err
	A.drops[reason]=d
	logDrop(reason,d.err)
end

local handlers={}
local frame=CreateFrame("Frame")
A.frame=frame

frame:SetScript("OnEvent",function(_,event,...)
	local list=handlers[event]
	if not list then
		return
	end
	for i=1,#list do
		local ok,err=pcall(list[i],...)
		if not ok then
			A.drop("handler:"..event,err)
		end
	end
end)

function A.on(event,fn)
	local list=handlers[event]
	if list then
		list[#list+1]=fn
		return
	end
	local ok,err=pcall(frame.RegisterEvent,frame,event)
	if not ok then
		A.drop("register:"..event,err)
		return
	end
	handlers[event]={fn}
end

function A.db()
	return A.sandbox or A.store
end

function A.savedDB()
	return A.store
end

local function number(v)
	return type(v)=="number"and v or nil
end

function A.mark()
	local db,char=A.store,A.charStore
	if db and char then
		char.schema=A.SCHEMA
		char.seq=db.nextId
		char.count=#db.deaths
		char.gone=number(db.removed)or 0
	end
end

local function lossFound(db,char)
	local seen,saw,gone=number(char.seq),number(char.count),number(char.gone)
	if seen and seen>(number(db.nextId)or 0)then
		return"seq"
	end
	if saw and gone and type(db.deaths)=="table"and saw-#db.deaths>(number(db.removed)or 0)-gone then
		return"count"
	end
	return nil
end

A.on("ADDON_LOADED",function(loaded)
	if loaded~=ADDON then
		if loaded=="Blizzard_WorldMap"then
			A.attachMap()
		end
		if A.loggedIn then
			A.brokerRegister("addon-loaded")
		end
		return
	end
	local fresh=type(DeathHistoryDB)~="table"
	local db=fresh and{}or DeathHistoryDB
	local char=type(DeathHistoryCharDB)=="table"and DeathHistoryCharDB or{}
	DeathHistoryDB,DeathHistoryCharDB=db,char
	A.newer=number(db.schema)~=nil and db.schema>A.SCHEMA or nil
	if not A.newer then
		db.schema=A.SCHEMA
		db.logins=nil
		db.deaths=type(db.deaths)=="table"and db.deaths or{}
		db.chars=type(db.chars)=="table"and db.chars or{}
		db.nextId=number(db.nextId)or 0
		db.pruned=number(db.pruned)or 0
		if type(db.open)~="table"then
			db.open=nil
		end
	end
	A.store,A.charStore=db,char
	local chars=0
	if type(db.chars)=="table"then
		for _ in pairs(db.chars)do
			chars=chars+1
		end
	end
	A.trace("load",{state=fresh and"fresh"or A.newer and"newer"or"current",
		held=type(db.deaths)=="table"and#db.deaths or nil,chars=chars},"data")
	local mark=type(char.lost)=="table"and char.lost or nil
	local seen=number(char.seq)
	if mark then
		A.lost={seq=number(mark.seq)or seen or db.nextId,count=number(mark.count),
			why=mark.why=="count"and"count"or"seq"}
	else
		local why=lossFound(db,char)
		if why=="seq"or(why and not A.newer)then
			A.lost={seq=seen or number(db.nextId)or 0,count=number(char.count),why=why}
			if not A.newer then
				char.lost={seq=A.lost.seq,count=A.lost.count,why=why,
					at=type(time)=="function"and number(time())or nil}
				A.trace("store",{op="lost",reason=why,n=#db.deaths},"data")
			end
		elseif not A.newer then
			A.mark()
		end
	end
	for reason,d in pairs(A.drops)do
		logDrop(reason,d.err)
	end
end)

A.on("PLAYER_LOGIN",function()
	local ok,err=pcall(A.announceLogin)
	if not ok then
		A.drop("login",err)
	end
	A.tooltipLogin()
	A.attachMap()
	A.buildSettings()
	A.minimapLogin()
	A.loggedIn=true
	A.brokerRegister("login")
end)
