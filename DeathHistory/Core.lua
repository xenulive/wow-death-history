-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

A.SCHEMA=1

A.MIGRATIONS={}

local LOSSES_MAX=8

A.ICON_TEXTURE="Interface\\AddOns\\DeathHistory\\Media\\Icon.tga"

A.MARKER_TEXTURES={
	dot="Interface\\AddOns\\DeathHistory\\Media\\MarkerDot.tga",
	skull="Interface\\AddOns\\DeathHistory\\Media\\MarkerSkull.tga",
	grave="Interface\\AddOns\\DeathHistory\\Media\\MarkerGrave.tga",
	cross="Interface\\AddOns\\DeathHistory\\Media\\MarkerCross.tga",
}
A.HEAT_BLOB_TEXTURE="Interface\\AddOns\\DeathHistory\\Media\\HeatBlob.tga"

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

local telling,told=false,false

local function tellDrop(reason)
	if not telling or told then
		return
	end
	told=true
	if not reason:find("^command:")then
		pcall(A.say,"something failed and was caught: /dh drops lists it")
	end
end

function A.drop(reason,err)
	local d=A.drops[reason]or{count=0}
	d.count=d.count+1
	d.err=d.err or err
	A.drops[reason]=d
	logDrop(reason,d.err)
	tellDrop(reason)
end

local function settled(where,ok,...)
	if not ok then
		A.drop(where,(...))
	end
	return ok,...
end

function A.contained(where,fn,...)
	return settled(where,pcall(fn,...))
end

function A.timed(name,fn)
	return function(...)
		A.contained("timer:"..name,fn,...)
	end
end

function A.clientBuild()
	if type(GetBuildInfo)~="function"then
		return nil,"absent"
	end
	local ok,client,build,_,interface=pcall(GetBuildInfo)
	if not ok then
		return nil,"threw"
	end
	return{client=client,build=build,interface=interface}
end

function A.buildText()
	local held,why=A.clientBuild()
	return("%s %s on %s"):format(ADDON,A.version or"with no version read",
		held and("client %s, build %s, interface %s"):format(tostring(held.client),tostring(held.build),tostring(held.interface))
			or"a client whose build was not read: "..why)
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

function A.deepCopy(value)
	if type(value)~="table"then
		return value
	end
	local copy={}
	for key,inner in pairs(value)do
		copy[key]=A.deepCopy(inner)
	end
	return copy
end

function A.savedDB()
	return A.store
end

local function number(v)
	return type(v)=="number"and v or nil
end

local function now()
	local ok,seconds=pcall(time)
	return ok and number(seconds)or nil
end

local function openStore(stored)
	if type(stored)~="table"then
		return{},"fresh"
	end
	local layout=number(stored.schema)or 1
	if layout==A.SCHEMA then
		return stored,"current"
	elseif layout>A.SCHEMA then
		return stored,"newer"
	end
	local db=A.deepCopy(stored)
	while layout<A.SCHEMA do
		if not A.contained("migrate:"..layout,A.MIGRATIONS[layout],db)then
			return A.deepCopy(stored),"failed"
		end
		layout=layout+1
		db.schema=layout
	end
	return db,"migrated"
end

local HELD={newer="newer-schema",failed="migrate-failed"}

function A.mark()
	local db,char=A.store,A.charStore
	if db and char then
		char.schema=A.SCHEMA
		char.seq=db.nextId
		char.count=#db.deaths
		char.gone=number(db.removed)or 0
		char.at=now()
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
	if seen and type(db.losses)=="table"then
		for _,loss in ipairs(db.losses)do
			if type(loss)=="table"and(number(loss.at)or 0)>(number(char.at)or 0)and(number(loss.restored)or 0)<seen then
				return"other"
			end
		end
	end
	return nil
end

local LOSS_WHY={count="count",other="other"}

function A.lossHeld()
	local char=A.charStore
	local mark=type(char)=="table"and type(char.lost)=="table"and char.lost or nil
	if not mark then
		return A.lost
	end
	return{seq=number(mark.seq)or number(char.seq)or 0,count=number(mark.count),why=LOSS_WHY[mark.why]or"seq"}
end

local function noteLoss(db,lost)
	local losses=type(db.losses)=="table"and db.losses or{}
	losses[#losses+1]={at=now(),seq=lost.seq,count=lost.count}
	while#losses>LOSSES_MAX do
		table.remove(losses,1)
	end
	db.losses=losses
end

function A.acceptLoss()
	local ok,why=A.writable()
	if not ok then
		return nil,why
	end
	local lost,db=A.lossHeld(),A.store
	if not lost then
		return false
	end
	db.nextId=math.max(db.nextId,lost.seq)
	A.lost,A.charStore.lost=nil,nil
	local held=A.backupHeld()
	if held then
		held.accepted=true
	end
	A.mark()
	A.trace("store",{op="accepted",n=#db.deaths},"data")
	return true
end

A.on("ADDON_LOADED",function(loaded)
	if loaded~=ADDON then
		if loaded=="Blizzard_WorldMap"or loaded=="Blizzard_BattlefieldMap"then
			A.attachMap()
		end
		if A.loggedIn then
			A.brokerRegister("addon-loaded")
		end
		return
	end
	local db,state=openStore(DeathHistoryDB)
	local char=type(DeathHistoryCharDB)=="table"and DeathHistoryCharDB or{}
	DeathHistoryCharDB=char
	A.held=HELD[state]
	if not A.held then
		DeathHistoryDB=db
		db.schema=A.SCHEMA
		db.logins=nil
		db.deaths=type(db.deaths)=="table"and db.deaths or{}
		db.chars=type(db.chars)=="table"and db.chars or{}
		db.nextId=number(db.nextId)or 0
		db.pruned=number(db.pruned)or 0
		if type(db.open)~="table"then
			db.open=nil
		end
		db.ui=type(db.ui)=="table"and db.ui or{}
	end
	local scaleMove=not A.held and A.moveWindowScale(db)or nil
	A.store,A.charStore=db,char
	A.syncLargeText()
	local chars=0
	if type(db.chars)=="table"then
		for _ in pairs(db.chars)do
			chars=chars+1
		end
	end
	local built,unbuilt=A.clientBuild()
	built=built or{}
	A.trace("load",{state=state,held=type(db.deaths)=="table"and#db.deaths or nil,chars=chars,
		scale=scaleMove,version=A.version,client=built.client,gameBuild=built.build,
		interface=built.interface,reason=unbuilt},"data")
	A.lost=A.lossHeld()
	if not A.lost then
		local why=lossFound(db,char)
		if why=="seq"or(why and not A.held)then
			A.lost={seq=number(char.seq)or number(db.nextId)or 0,count=number(char.count),why=why}
			if not A.held then
				char.lost={seq=A.lost.seq,count=A.lost.count,why=why,at=now()}
				if why~="other"then
					noteLoss(db,A.lost)
				end
				A.trace("store",{op="lost",reason=why,n=#db.deaths},"data")
			end
		elseif not A.held then
			A.mark()
		end
	end
	for reason,d in pairs(A.drops)do
		logDrop(reason,d.err)
	end
end)

A.LOGIN_STEPS={
	{name="lines",run=function()A.announceLogin()end},
	{name="tell",run=function()
		telling=true
		if A.drops["login:lines"]then
			tellDrop("login:lines")
		end
	end},
	{name="tooltip",run=function()A.tooltipLogin()end},
	{name="map",run=function()A.attachMap()end},
	{name="settings",run=function()A.buildSettings()end},
	{name="minimap",run=function()A.minimapLogin()end},
	{name="dock",run=function()
		A.loggedIn=true
		A.brokerRegister("login")
	end},
}

A.LOGOUT_STEPS={
	{name="played",run=function()A.logoutPlayed()end},
	{name="backup",run=function()A.logoutBackup()end},
	{name="size",run=function()A.sizeLogout()end},
}

local function runSteps(event,steps)
	for _,step in ipairs(steps)do
		A.contained(event..":"..tostring(step.name),step.run)
	end
end

A.on("PLAYER_LOGIN",function()
	telling,told=false,false
	runSteps("login",A.LOGIN_STEPS)
end)

A.on("PLAYER_LOGOUT",function()
	telling=false
	runSteps("logout",A.LOGOUT_STEPS)
end)
