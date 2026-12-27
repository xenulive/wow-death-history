-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local CODEC={
	"SerializeCBOR","DeserializeCBOR","CompressString","DecompressString","EncodeBase64","DecodeBase64",
}

local EXCLUDED={open=true,sizeSeen=true,losses=true}

local function codec()
	local util=C_EncodingUtil
	if type(util)~="table"then
		return nil
	end
	for _,name in ipairs(CODEC)do
		if type(util[name])~="function"then
			return nil
		end
	end
	return util
end

local function encode(util,value)
	local ok,serialized=pcall(util.SerializeCBOR,value)
	if not(ok and type(serialized)=="string")then
		return nil,"serialize"
	end
	local compressed
	ok,compressed=pcall(util.CompressString,serialized)
	if not(ok and type(compressed)=="string")then
		return nil,"compress"
	end
	local encoded
	ok,encoded=pcall(util.EncodeBase64,compressed)
	if not(ok and type(encoded)=="string"and encoded~="")then
		return nil,"base64"
	end
	return encoded
end

local function decode(util,blob)
	local ok,compressed=pcall(util.DecodeBase64,blob)
	if not(ok and type(compressed)=="string")then
		return nil,"base64"
	end
	local serialized
	ok,serialized=pcall(util.DecompressString,compressed)
	if not(ok and type(serialized)=="string")then
		return nil,"decompress"
	end
	local value
	ok,value=pcall(util.DeserializeCBOR,serialized)
	if not(ok and type(value)=="table")then
		return nil,"deserialize"
	end
	return value
end

local function validate(value)
	if type(value.deaths)~="table"or type(value.schema)~="number"or type(value.nextId)~="number"then
		return nil,"shape"
	end
	if value.schema>A.SCHEMA then
		return nil,"newer"
	end
	return value
end

local function now()
	return type(time)=="function"and A.num(time())or nil
end

local SLOTS={current="backup",pinned="backupPinned"}

local function heldAt(key)
	local char=A.charStore
	local held=char and char[key]
	if type(held)=="table"and type(held.blob)=="string"and type(held.count)=="number"then
		return held
	end
	return nil
end

function A.backupHeld()
	return heldAt(SLOTS.current)
end

function A.pinnedHeld()
	return heldAt(SLOTS.pinned)
end

function A.backupAvailable()
	return codec()~=nil
end

local function entryFor(util,db)
	local payload={}
	for key,value in pairs(db)do
		if not EXCLUDED[key]then
			payload[key]=value
		end
	end
	local blob,step=encode(util,payload)
	if not blob then
		return nil,step
	end
	local back
	back,step=decode(util,blob)
	if not back then
		return nil,step
	end
	back,step=validate(back)
	if not back then
		return nil,step
	end
	local count=#db.deaths
	if#back.deaths~=count or back.nextId~=db.nextId then
		return nil,"compare"
	end
	return{
		at=now(),
		schema=db.schema,
		count=count,
		nextId=db.nextId,
		removed=A.num(db.removed)or 0,
		bytes=#blob,
		blob=blob,
	}
end

local function write()
	local db,char=A.savedDB(),A.charStore
	if not(db and char)then
		return nil,"not-loaded"
	end
	if A.held then
		return nil,A.held
	end
	local util=codec()
	if not util then
		return nil,"no-codec"
	end
	local count,removed=#db.deaths,A.num(db.removed)or 0
	local held=A.backupHeld()
	local function refuse(why)
		char.backupRefused={at=now(),why=why,count=count}
		return nil,why
	end
	if type(char.lost)=="table"then
		return refuse("lost")
	end
	if held and not held.accepted then
		local since=math.max(0,removed-(A.num(held.removed)or 0))
		if count<held.count-since then
			return refuse("smaller")
		end
	end
	local entry,step=entryFor(util,db)
	if not entry then
		return refuse(step)
	end
	char.backup,char.backupRefused=entry,nil
	return entry
end

function A.takeBackup()
	local entry,why=write()
	if entry then
		A.trace("backup",{op="written",n=entry.count,bytes=entry.bytes},"data")
	else
		local db=A.savedDB()
		A.trace("backup",{op="refused",reason=why,n=db and type(db.deaths)=="table"and#db.deaths or nil},"data")
	end
	return entry,why
end

function A.logoutPlayed()
	local wrote,how=A.notePlayed(A.playedNow())
	A.trace("played",{op="logout",state=wrote and how or nil,reason=not wrote and how or nil},"data")
end

function A.logoutBackup()
	local entry,why=A.takeBackup()
	if not entry then
		A.drop("backup:"..tostring(why))
	end
end

function A.pinBackup()
	local db,char=A.savedDB(),A.charStore
	if not(db and char)then
		return nil,"not-loaded"
	end
	if A.held then
		return nil,A.held
	end
	if#db.deaths==0 then
		return nil,"empty"
	end
	local util=codec()
	if not util then
		return nil,"no-codec"
	end
	local entry,step=entryFor(util,db)
	if not entry then
		A.trace("backup",{op="pin-refused",reason=step,n=#db.deaths},"data")
		return nil,step
	end
	char.backupPinned=entry
	A.trace("backup",{op="pinned",n=entry.count,bytes=entry.bytes},"data")
	return entry
end

function A.backupPreview(slot)
	local key=SLOTS[slot or"current"]
	if not key then
		return nil,"slot"
	end
	local held=heldAt(key)
	if not held then
		return nil,"none"
	end
	local util=codec()
	if not util then
		return nil,"no-codec"
	end
	local value=decode(util,held.blob)
	if not value then
		return nil,"unreadable"
	end
	local checked,why=validate(value)
	if not checked then
		return nil,why
	end
	return checked,held
end

local function same(a,b)
	return a.id==b.id and a.at==b.at and a.char==b.char
end

local function deathKey(rec)
	if type(rec.at)=="number"and type(rec.char)=="string"then
		return("%d|%s"):format(rec.at,rec.char)
	end
	return nil
end

local function keyCounts(deaths)
	local counts={}
	for _,rec in ipairs(deaths)do
		local key=type(rec)=="table"and deathKey(rec)
		if key then
			counts[key]=(counts[key]or 0)+1
		end
	end
	return counts
end

local function fill(rec,twin,undo)
	for key,v in pairs(twin)do
		local held=rec[key]
		if held==nil then
			rec[key]=v
			undo[#undo+1]={rec,key}
		elseif key~="manual"and type(held)=="table"and type(v)=="table"and held[1]==nil and v[1]==nil then
			for k,x in pairs(v)do
				if held[k]==nil then
					held[k]=x
					undo[#undo+1]={held,k}
				end
			end
		end
	end
end

local function removalFigures(db,copy,missing)
	local livePruned,copyPruned=A.num(db.pruned)or 0,A.num(copy.pruned)or 0
	local liveRemoved,copyRemoved=A.num(db.removed)or 0,A.num(copy.removed)or 0
	if missing<=liveRemoved-copyRemoved then
		return math.max(livePruned,copyPruned),math.max(liveRemoved,copyRemoved),"larger"
	end
	return livePruned+copyPruned,liveRemoved+copyRemoved,"sum"
end

function A.restore(slot)
	local ok,why=A.writable()
	if not ok then
		return nil,why
	end
	local value,held=A.backupPreview(slot)
	if not value then
		return nil,held
	end
	local db=A.savedDB()
	local merged,byId,byKey,at,top={},{},{},{},0
	for _,rec in ipairs(value.deaths)do
		if type(rec)=="table"and type(rec.id)=="number"and not byId[rec.id]then
			merged[#merged+1]=rec
			byId[rec.id],at[rec]=rec,#merged
			local key=deathKey(rec)
			if key and not byKey[key]then
				byKey[key]=rec
			end
			top=math.max(top,rec.id)
		end
	end
	local fromCopy=#merged
	local openRec=type(db.open)=="table"and A.find(db.open.id)or nil
	local moved,live,retag,undo={},{},{},{}
	local copyKeys,liveKeys=keyCounts(value.deaths),keyCounts(db.deaths)
	for _,rec in ipairs(db.deaths)do
		if type(rec)=="table"and type(rec.id)=="number"then
			local key,twin=deathKey(rec),byId[rec.id]
			if key and(liveKeys[key]>1 or(copyKeys[key]or 0)>1)then
				key=nil
			end
			local found
			if key then
				found=byKey[key]
			elseif twin and same(twin,rec)then
				found=twin
			end
			if found then
				fromCopy=fromCopy-1
				fill(rec,found,undo)
				merged[at[found]]=rec
				if rec.id~=found.id then
					retag[#retag+1]={rec=rec,id=found.id}
				end
			elseif twin then
				moved[#moved+1]=rec
			else
				live[#live+1]=rec
				top=math.max(top,rec.id)
			end
		end
	end
	for _,rec in ipairs(live)do
		merged[#merged+1]=rec
	end
	local ids={}
	for _,r in ipairs(retag)do
		ids[#ids+1]={r.rec,r.rec.id}
		r.rec.id=r.id
	end
	table.sort(merged,function(a,b)return a.id<b.id end)
	local nextId=math.max(db.nextId,value.nextId,top,A.lost and A.lost.seq or 0)
	for _,rec in ipairs(moved)do
		ids[#ids+1]={rec,rec.id}
		nextId=nextId+1
		rec.id=nextId
		merged[#merged+1]=rec
	end
	local pruned,removed,removals=removalFigures(db,value,fromCopy)
	local view={}
	for key,v in pairs(db)do
		view[key]=v
	end
	for key,v in pairs(value)do
		if view[key]==nil and not EXCLUDED[key]then
			view[key]=v
		end
	end
	local filled={}
	local groupChoice
	for _,key in ipairs({"chars","settings","ui"})do
		local copy=value[key]
		if type(copy)=="table"and type(db[key])=="table"then
			local union={}
			for k,v in pairs(db[key])do
				union[k]=v
			end
			for k,v in pairs(copy)do
				if union[k]==nil then
					union[k]=v
					if key=="ui"and k=="minimapGroup"then
						groupChoice=v
					else
						filled[#filled+1]={key,k,v}
					end
				end
			end
			view[key]=union
		end
	end
	view.deaths,view.nextId,view.pruned=merged,nextId,pruned
	view.removed=removed>0 and removed or nil
	local size=A.storedSize(view)
	if size.constants>=size.ceiling then
		for i=#undo,1,-1 do
			undo[i][1][undo[i][2]]=nil
		end
		for i=#ids,1,-1 do
			ids[i][1].id=ids[i][2]
		end
		A.trace("store",{op="restore-refused",reason="too-large",n=#merged,constants=size.constants,
			ceiling=size.ceiling},"data")
		return nil,"too-large"
	end
	for key,v in pairs(value)do
		if db[key]==nil and not EXCLUDED[key]then
			db[key]=v
		end
	end
	for _,f in ipairs(filled)do
		db[f[1]][f[2]]=f[3]
	end
	if type(groupChoice)=="table"then
		if groupChoice.separate==true then
			A.changeSetting("minimapGroup",false)
		end
		if groupChoice.angle~=nil or groupChoice.free~=nil then
			A.setMinimapGroupPlace(groupChoice.angle,groupChoice.free)
		end
	end
	db.deaths,db.nextId,db.pruned=merged,nextId,pruned
	db.removed=removed>0 and removed or nil
	if db.open and openRec then
		db.open.id=openRec.id
	end
	if db.open and(openRec==nil or A.find(db.open.id)~=openRec)then
		db.open=nil
	end
	A.lost,A.charStore.lost=nil,nil
	for _,loss in ipairs(type(db.losses)=="table"and db.losses or{})do
		if type(loss)=="table"then
			loss.restored=math.max(A.num(loss.restored)or 0,value.nextId)
		end
	end
	A.noteSize(size)
	A.mark()
	A.trace("store",{op="restore",n=fromCopy,moved=#moved,held=#merged,removals=removals},"data")
	A.redrawMap()
	A.refreshJournal()
	A.dropKillerIndex()
	A.brokerRefresh()
	return fromCopy,#moved
end
