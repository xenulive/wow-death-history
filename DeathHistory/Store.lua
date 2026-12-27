-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

function A.writable()
	if not A.savedDB()then
		return false,"not-loaded"
	end
	if A.held then
		return false,A.held
	end
	return true
end

function A.add(rec)
	local ok,why=A.writable()
	if not ok then
		A.drop("store:"..why)
		return nil,why
	end
	local db=A.savedDB()
	if A.lost then
		db.nextId=math.max(db.nextId,A.lost.seq)
		A.lost=nil
	end
	db.nextId=db.nextId+1
	rec.id=db.nextId
	local deaths=db.deaths
	deaths[#deaths+1]=rec
	A.mark()
	A.redrawMap()
	A.dropKillerIndex()
	A.brokerRefresh()
	return rec
end

function A.removed(n)
	local db=A.savedDB()
	if n>0 then
		db.removed=(A.num(db.removed)or 0)+n
		db.sizeSeen=nil
	end
end

function A.find(id)
	local db=A.savedDB()
	if not db or type(id)~="number"then
		return nil
	end
	local deaths=db.deaths
	for i=#deaths,1,-1 do
		if type(deaths[i])=="table"and deaths[i].id==id then
			return deaths[i]
		end
	end
	return nil
end

function A.last()
	local db=A.db()
	if not db or type(db.deaths)~="table"then
		return nil
	end
	return db.deaths[#db.deaths]
end

function A.clearSimulated()
	local ok,why=A.writable()
	if not ok then
		return nil,why
	end
	local db=A.savedDB()
	local kept,removed={},0
	for _,rec in ipairs(db.deaths)do
		if type(rec)=="table"and rec.simulated==true then
			removed=removed+1
		else
			kept[#kept+1]=rec
		end
	end
	db.deaths=kept
	A.removed(removed)
	if db.open and A.find(db.open.id)==nil then
		db.open=nil
	end
	A.mark()
	A.trace("store",{op="clear",n=removed,held=#kept},"data")
	A.redrawMap()
	A.refreshJournal()
	A.dropKillerIndex()
	A.brokerRefresh()
	return removed
end

function A.reset()
	local ok,why=A.writable()
	if not ok then
		return nil,why
	end
	local pinned,pwhy=A.pinBackup()
	if not pinned and pwhy~="empty"then
		return nil,pwhy
	end
	local db=A.savedDB()
	local n=#db.deaths
	A.removed(n)
	db.deaths={}
	db.pruned=0
	db.open=nil
	if A.lost then
		db.nextId=math.max(db.nextId,A.lost.seq)
		A.lost=nil
	end
	A.charStore.lost,db.losses=nil,nil
	A.mark()
	A.trace("store",{op="reset",n=n,held=0},"data")
	A.redrawMap()
	A.refreshJournal()
	A.dropKillerIndex()
	A.brokerRefresh()
	return n
end

local PVE_KINDS={creature=true,pet=true,vehicle=true,object=true}

function A.classify(rec)
	local itype=rec.instanceType
	local kind=type(rec.killer)=="table"and rec.killer.kind or nil
	if itype=="pvp"then
		return"battleground"
	elseif itype=="arena"then
		return"arena"
	elseif kind=="environment"then
		return"environment"
	elseif itype=="party"or itype=="scenario"then
		return"dungeon"
	elseif itype=="raid"then
		return"raid"
	elseif kind=="player"then
		return"worldpvp"
	elseif PVE_KINDS[kind]then
		return"worldpve"
	end
	return"unknown"
end

A.TYPE_LABELS={
	battleground="Battleground",
	arena="Arena",
	environment="Environment",
	dungeon="Dungeon",
	raid="Raid",
	worldpvp="World PvP",
	worldpve="Open-world PvE",
	unknown="Unknown",
}

A.TYPE_SHORT={
	battleground="BG",
	arena="Arena",
	environment="Env",
	dungeon="Dungeon",
	raid="Raid",
	worldpvp="PvP",
	worldpve="PvE",
	unknown="Unknown",
}
