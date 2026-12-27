-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local EOL=2
local COMMA=1
local NIL=3
local QUOTES=2
local OPEN=1
local CLOSE=2
local STRING_KEY=7
local NUMBER_KEY=5

local SAVED_VARIABLE="DeathHistoryDB"
local CHAR_VARIABLE="DeathHistoryCharDB"

local function fileBytes(name)
	return EOL+#name+#(" = {")+EOL+#("}")+EOL
end

local CONSTANT_CEILING=262143

A.SIZE_CEILING=CONSTANT_CEILING

A.SIZE_SAVED_VARIABLE=SAVED_VARIABLE
A.SIZE_CHAR_VARIABLE=CHAR_VARIABLE

local WARN_CONSTANTS=math.floor(CONSTANT_CEILING/2)
local ALARM_CONSTANTS=math.floor(CONSTANT_CEILING*0.8)

local DENSITY_FLOOR=20

local function scalarBytes(value)
	local kind=type(value)
	if kind=="string"then
		return#value+QUOTES
	elseif kind=="number"then
		return#tostring(value)
	elseif kind=="boolean"then
		return value and 4 or 5
	end
	return nil
end

local function constantSet()
	return{set={},n=0}
end

local function constant(constants,value)
	if not constants then
		return
	end
	local kind=type(value)
	if kind~="string"and kind~="number"then
		return
	end
	if constants.set[value]==nil then
		constants.set[value]=true
		constants.n=constants.n+1
	end
end

local function keyBytes(key)
	local kind=type(key)
	if kind=="string"then
		return#key+STRING_KEY
	elseif kind=="number"then
		return#tostring(key)+NUMBER_KEY
	end
	return nil
end

local EACH={}

local function tableBytes(subject,constants,tap)
	local bytes=0
	local count=#subject

	for i=1,count do
		local value=subject[i]
		if type(value)=="table"then
			bytes=bytes+OPEN+EOL+tableBytes(value,constants,tap and tap[EACH])+CLOSE+EOL
		elseif value==nil then
			bytes=bytes+NIL+COMMA+EOL
		else
			local width=scalarBytes(value)
			if width then
				bytes=bytes+width+COMMA+EOL
				constant(constants,value)
			end
		end
	end

	for key,value in pairs(subject)do
		local array=type(key)=="number"and key==math.floor(key)
			and key>=1 and key<=count
		if not array then
			local width=keyBytes(key)
			if width then
				if type(value)=="table"then
					local watch=tap and type(key)=="string"and tap[key]or nil
					local block=width+OPEN+EOL
						+tableBytes(value,constants,type(watch)=="table"and watch or nil)
						+CLOSE+EOL
					if type(watch)=="function"then
						watch(block)
					end
					bytes=bytes+block
					constant(constants,key)
				else
					local scalar=scalarBytes(value)
					if scalar then
						bytes=bytes+width+scalar+COMMA+EOL
						constant(constants,key)
						constant(constants,value)
					end
				end
			end
		end
	end

	return bytes
end

local function constantsOf(store)
	local constants=constantSet()
	constant(constants,SAVED_VARIABLE)
	tableBytes(store,constants)
	return constants.n
end

local function storeWith(store,deaths)
	local view={}
	for key,value in pairs(store)do
		view[key]=value
	end
	view.deaths=deaths
	return view
end

local sandboxCeiling=nil

function A.setSandboxCeiling(n)
	if not A.sandboxed()then
		return false
	end
	if n==nil then
		sandboxCeiling=nil
		return true
	end
	if type(n)~="number"or n<1 or n~=math.floor(n)or n>CONSTANT_CEILING then
		return false
	end
	sandboxCeiling={store=A.db(),n=n}
	return true
end

local function ceilingNow(store)
	local held=sandboxCeiling
	if held~=nil and A.sandboxed()and A.db()==held.store and store==held.store then
		return held.n
	end
	return A.SIZE_CEILING
end

local function generatedDeath(rec)
	return type(rec)=="table"and rec.fixture==true
end

local function walkStoredSize(store)
	local ceiling=ceilingNow(store)
	if type(store)~="table"then
		return{unloaded=true,total=0,deaths=0,generated=0,real=0,
			recapBytes=0,recapShare=0,charsBytes=0,charsShare=0,
			constants=0,ceiling=ceiling,headroom=ceiling,
			density=nil,headroomDeaths=nil}
	end

	local constants=constantSet()
	constant(constants,SAVED_VARIABLE)

	local recapBytes,charsBytes=0,0
	local tap={
		deaths={
			[EACH]={
				recap=function(block)
					recapBytes=recapBytes+block
				end,
			},
		},
		chars=function(block)
			charsBytes=charsBytes+block
		end,
	}
	local total=tableBytes(store,constants,tap)+fileBytes(SAVED_VARIABLE)

	local list=type(store.deaths)=="table"and store.deaths or{}
	local generated=0
	for i=1,#list do
		if generatedDeath(list[i])then
			generated=generated+1
		end
	end

	local deaths=#list
	local real=deaths-generated
	local realConstants=constants.n
	if generated>0 then
		local kept={}
		for i=1,#list do
			if not generatedDeath(list[i])then
				kept[#kept+1]=list[i]
			end
		end
		realConstants=constantsOf(storeWith(store,kept))
	end
	local density,headroomDeaths
	local headroom=math.max(ceiling-constants.n,0)
	if real>=DENSITY_FLOOR and realConstants>0 then
		density=realConstants/real
		headroomDeaths=math.floor(math.max(ceiling-realConstants,0)/density)
	end

	return{
		total=total,
		deaths=deaths,
		generated=generated,
		real=real,
		recapBytes=recapBytes,
		recapShare=total>0 and recapBytes/total or 0,
		charsBytes=charsBytes,
		charsShare=total>0 and charsBytes/total or 0,
		constants=constants.n,
		ceiling=ceiling,
		headroom=headroom,
		density=density,
		headroomDeaths=headroomDeaths,
	}
end

function A.storedSize(store)
	local subject=store
	if subject==nil then
		subject=A.db()
	end
	local size,ms
	if type(debugprofilestop)=="function"then
		local started=debugprofilestop()
		size=walkStoredSize(subject)
		ms=A.unitFigure(debugprofilestop()-started)
	else
		size=walkStoredSize(subject)
	end
	A.trace("size",{constants=size.constants,ceiling=size.ceiling,bytes=size.total,held=size.deaths,
		generated=size.generated,band=A.sizeBand(size),ms=ms},"data")
	if subject==A.savedDB()then
		A.noteSize(size)
	end
	return size,ms
end

A.SIZE_STEP=10

function A.noteSize(size)
	if not size.unloaded and A.writable()then
		A.savedDB().sizeSeen={constants=size.constants,stored=size.deaths,room=size.headroomDeaths,
			at=A.num((A.ask(time)))}
	end
end

local function seenSize()
	local db=A.savedDB()
	if type(db)~="table"then
		return nil,0
	end
	local seen,stored=db.sizeSeen,type(db.deaths)=="table"and#db.deaths or 0
	if type(seen)=="table"and type(seen.constants)=="number"and seen.constants==seen.constants
		and type(seen.stored)=="number"then
		return seen,stored
	end
	return nil,stored
end

function A.sizeLogout()
	if not A.writable()then
		return
	end
	local seen,stored=seenSize()
	local more=seen and stored-seen.stored
	if not more or more<0 or more>=A.SIZE_STEP then
		local size,ms=A.storedSize(A.savedDB())
		A.trace("size-kept",{constants=size.constants,held=stored,ms=ms},"data")
	end
end

function A.sizeAsSeen()
	local seen,stored=seenSize()
	local size
	if seen and seen.stored<=stored then
		size={constants=seen.constants,ceiling=A.SIZE_CEILING,deaths=stored,
			headroom=math.max(A.SIZE_CEILING-seen.constants,0),headroomDeaths=A.num(seen.room)}
	end
	A.trace("size-login",{state=size and"read"or seen and"stale"or"unread",band=A.sizeBand(size),
		constants=seen and seen.constants,held=stored},"data")
	return size
end

function A.charFileSize()
	local char,ceiling=A.charStore,A.SIZE_CEILING
	local size
	if type(char)~="table"then
		size={unloaded=true,constants=0,ceiling=ceiling,headroom=ceiling,total=0}
	else
		local constants=constantSet()
		constant(constants,CHAR_VARIABLE)
		local total=tableBytes(char,constants)+fileBytes(CHAR_VARIABLE)
		size={constants=constants.n,ceiling=ceiling,headroom=math.max(ceiling-constants.n,0),total=total}
	end
	A.trace("size",{source="character",constants=size.constants,ceiling=ceiling,bytes=size.total,
		band=A.sizeBand(size)},"data")
	return size
end

A.ROOM_SHARE=0.9

function A.roomDue(size)
	return type(size)=="table"and not size.unloaded and type(size.constants)=="number"
		and type(size.ceiling)=="number"and size.ceiling>0
		and size.constants>=size.ceiling*A.ROOM_SHARE
end

function A.roomSelection(store)
	if type(store)~="table"then
		return 0,0
	end
	local list=type(store.deaths)=="table"and store.deaths or{}
	local target=math.floor(ceilingNow(store)/2)
	local function without(cut)
		local kept={}
		for i=cut+1,#list do
			kept[#kept+1]=list[i]
		end
		return constantsOf(storeWith(store,kept))
	end
	local whole=without(0)
	if whole<target then
		return 0,whole
	end
	local all=without(#list)
	if all>=target then
		return#list,all
	end
	local lo,hi,under=0,#list,all
	while hi-lo>1 do
		local mid=math.floor((lo+hi)/2)
		local left=without(mid)
		if left<target then
			hi,under=mid,left
		else
			lo=mid
		end
	end
	return hi,under
end

local function percentPoints(share)
	return math.floor(share*100+0.5)
end

local function bytesText(bytes)
	if bytes<1024 then
		return("%d bytes"):format(bytes)
	end

	local kb=("%.1f"):format(bytes/1024)
	local scaled=kb.." KB"
	if tonumber(kb)>=1024 then
		scaled=("%.1f MB"):format(bytes/(1024*1024))
	end
	return("%s (%d bytes)"):format(scaled,bytes)
end

local function headroomText(size)
	if size.headroomDeaths then
		return("room for about %d more %s, at this history's %.0f values per death")
			:format(size.headroomDeaths,size.headroomDeaths==1 and"death"or"deaths",
				size.density)
	end
	return("room for %d more distinct values. Too few deaths stored to say what that is in "
		.."deaths"):format(size.headroom)
end

function A.sizeLines(size)
	if size.unloaded then
		return{"nothing is saved: the saved file did not load"}
	end
	local lines={}

	lines[#lines+1]=headroomText(size)
	local stored=("  %d stored %s"):format(size.deaths,size.deaths==1 and"death"or"deaths")
	if(size.generated or 0)>0 then
		stored=stored..(". %d of those %s generated, and /dh debug fixture clear removes them")
			:format(size.generated,size.generated==1 and"is"or"are")
	end
	lines[#lines+1]=stored
	lines[#lines+1]=("  %d of %d distinct values used. Past that the client cannot load the "
		.."file and the history is lost"):format(size.constants,size.ceiling)

	lines[#lines+1]=("  %s total"):format(bytesText(size.total))
	lines[#lines+1]=("  recaps %s, %.0f%% of the total bytes")
		:format(bytesText(size.recapBytes),size.recapShare*100)
	lines[#lines+1]=("  characters %s, %.0f%% of the total bytes")
		:format(bytesText(size.charsBytes),size.charsShare*100)

	return lines
end

function A.sizeBand(size)
	if type(size)~="table"or size.unloaded then
		return nil
	end
	local used=tonumber(size.constants)or 0
	local ceiling=tonumber(size.ceiling)
	local alarm,warn=ALARM_CONSTANTS,WARN_CONSTANTS
	if ceiling~=nil and ceiling~=CONSTANT_CEILING then
		alarm,warn=math.floor(ceiling*0.8),math.floor(ceiling/2)
	end
	if used>=alarm then
		return"loss"
	elseif used>=warn then
		return"caution"
	end
	return"ok"
end

function A.sizeShare(size)
	local used=type(size)=="table"and tonumber(size.constants)or 0
	local ceiling=type(size)=="table"and tonumber(size.ceiling)or 0
	if ceiling<=0 or used<=0 then
		return"0%",0
	end
	local share=used/ceiling
	local percent=percentPoints(share)
	if percent<1 then
		return"<1%",share
	end
	return("%d%%"):format(percent),share
end

function A.sizeNoticeLine(size)
	local band=A.sizeBand(size)
	if band==nil or band=="ok"then
		return nil
	end

	local left=size.headroomDeaths
		and("about %d more %s"):format(size.headroomDeaths,
			size.headroomDeaths==1 and"death"or"deaths")
		or("%d constants"):format(size.headroom)

	if band=="loss"then
		return("stored deaths are %d constants of %d. Past the limit the client cannot load them "
			.."and the history is lost. Room for %s. /dh size")
			:format(size.constants,size.ceiling,left)
	end

	return("stored deaths are past half the %d constant limit. Room for %s. /dh size")
		:format(size.ceiling,left)
end

function A.charSizeLine(size)
	if size.unloaded then
		return"this character's file: not loaded, so not measured"
	end
	return("this character's file, with its backup and debug log: %d of %d distinct values used, %s")
		:format(size.constants,size.ceiling,bytesText(size.total))
end

function A.charSizeNoticeLine(size)
	local band=A.sizeBand(size)
	if band=="loss"then
		return("this character's saved file holds %d constants of %d. Past the limit the client cannot load "
			.."it, and its backup and debug log are lost. Room for %d constants. /dh size")
			:format(size.constants,size.ceiling,size.headroom)
	elseif band=="caution"then
		return("this character's saved file is past half the %d constant limit. Room for %d constants. /dh size")
			:format(size.ceiling,size.headroom)
	end
	return nil
end
