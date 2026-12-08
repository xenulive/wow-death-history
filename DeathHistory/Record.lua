-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local RECAP_DELAY=2
local REPEAT_SECONDS=2

local lastDeathClock,combatSince,encounter

local function now()
	if type(time)~="function"then
		return nil,"absent"
	end
	local t=time()
	if not A.readable(t)then
		return nil,"secret"
	end
	if type(t)~="number"then
		return nil,"none"
	end
	return t
end

local function sinceDeath(rec)
	local t,at=now(),A.num(rec.at)
	if t and at then
		return t-at
	end
	return nil
end

local function applyReading(rec,reading,why,maxHealth)
	if rec.damage~=nil then
		return
	end
	if not reading then
		A.put(rec,"damage",nil,why)
		return
	end
	reading.damage.maxHealth=maxHealth
	rec.recap,rec.damage=reading.recap,reading.damage
	rec.attackers,rec.attackersHidden=reading.attackers,reading.attackersHidden
	if rec.why then
		rec.why.damage=nil
	end
end

local function takeClassRead(killer)
	if not killer then
		return nil
	end
	local classRead=killer.classRead
	killer.classRead=nil
	return classRead
end

local function applyKiller(rec,killer,why,read)
	if killer then
		killer.read=read
		local classRead=takeClassRead(killer)
		rec.killer=killer
		if rec.why then
			rec.why.recap,rec.why.killer=nil,nil
		end
		return classRead
	end
	if rec.recap==nil then
		A.put(rec,"recap",nil,why)
	end
	local target=A.targetKiller()
	local classRead=takeClassRead(target)
	A.put(rec,"killer",target,target==nil and(rec.recap and why or"none")or nil)
	return classRead
end

local function capture(simulated)
	local ok,why=A.writable()
	if not ok then
		A.drop("store:"..why)
		return nil,why
	end
	local rec={simulated=simulated or nil,guard=A.guard()}
	A.put(rec,"at",now())
	A.who(rec,A.savedDB().chars)
	A.timeFields(rec)
	A.put(rec,"talents",A.talents())
	local build,reading=A.readTalents()
	rec.build=build
	A.where(rec)
	A.situation(rec,combatSince)
	A.put(rec,"party",A.party())
	A.put(rec,"durability",A.durability())
	A.put(rec,"gear",A.equipped())
	if encounter then
		rec.encounter={
			id=encounter.id,
			name=encounter.name,
			difficulty=encounter.difficulty,
			seconds=math.floor(GetTime()-encounter.startedAt+0.5),
		}
	end
	A.put(rec,"nearby",A.nearby())
	local maxHealth=A.num((A.ask(UnitHealthMax,"player")))
	local killer,kwhy,recapRead=A.readRecap()
	applyReading(rec,recapRead,kwhy,maxHealth)
	local classRead=applyKiller(rec,killer,kwhy,"death")
	local stored,swhy=A.add(rec)
	if stored then
		local k=type(stored.killer)=="table"and stored.killer or{}
		local near=stored.nearby
		A.trace("death",{id=stored.id,simulated=stored.simulated,guard=stored.guard,from=k.from,
			kind=k.kind,class=classRead,missing=A.missingText(stored),build=reading.state,named=reading.loadoutRead,
			hero=reading.heroRead,pvp=reading.pvpTalents,events=stored.damage and stored.damage.events,
			attackers=stored.attackers,hidden=stored.attackersHidden,
			plates=near and(near.creatures+near.players)or nil})
	end
	return stored,swhy,maxHealth
end

function A.simulate()
	return capture(true)
end

local function readLater(rec,maxHealth)
	if A.find(rec.id)~=rec then
		A.trace("later",{id=rec.id,reason="gone"})
		return
	end
	local killer,kwhy,recapRead=A.readRecap()
	if killer then
		local wrote=rec.damage==nil
		applyReading(rec,recapRead,nil,maxHealth)
		local classRead=applyKiller(rec,killer,nil,"later")
		A.trace("later",{id=rec.id,from=killer.from,kind=killer.kind,class=classRead,
			events=wrote and rec.damage.events or nil,attackers=wrote and rec.attackers or nil})
	else
		A.trace("later",{id=rec.id,reason=kwhy})
	end
end

function A.characterRecorded(guid)
	guid=guid or A.ownGuid()
	local db=A.savedDB()
	if guid==nil or not db or type(db.ui)~="table"or type(db.ui.mute)~="table"then
		return true
	end
	return db.ui.mute[guid]~=true
end

function A.setCharacterRecorded(enabled,guid)
	guid=guid or A.ownGuid()
	local db=A.savedDB()
	if not db or not A.writable()or guid==nil then
		return false
	end
	if type(db.ui)~="table"then
		db.ui={}
	end
	if enabled==false then
		if type(db.ui.mute)~="table"then
			db.ui.mute={}
		end
		db.ui.mute[guid]=true
	elseif type(db.ui.mute)=="table"then
		db.ui.mute[guid]=nil
		if next(db.ui.mute)==nil then
			db.ui.mute=nil
		end
	end
	A.notifySettingsPage("recorded")
	return true
end

A.on("PLAYER_DEAD",function()
	A.endSandbox("death")
	local clock=GetTime()
	if lastDeathClock and clock-lastDeathClock<REPEAT_SECONDS then
		A.trace("repeat",{seconds=math.floor((clock-lastDeathClock)*10+0.5)/10},"capture")
		return
	end
	lastDeathClock=clock
	if not A.characterRecorded()then
		A.trace("capture",{reason="muted"},"capture")
		return
	end
	local rec,_,maxHealth=capture(false)
	if not rec then
		return
	end
	A.savedDB().open={id=rec.id}
	A.playCue("saved",rec.id)
	local killer=rec.killer
	if(killer==nil or killer.from~="recap")and type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(RECAP_DELAY,function()
			readLater(rec,maxHealth)
		end)
	end
end)

local function openRecord()
	if not A.writable()then
		return nil,"read-only"
	end
	local db=A.savedDB()
	local open=db.open
	if type(open)~="table"then
		return nil,"none"
	end
	local rec=A.find(open.id)
	if not rec then
		db.open=nil
		return nil,"gone"
	end
	local owner=A.str(rec.char)
	if owner then
		local guid=A.str((A.ask(UnitGUID,"player")))
		if guid~=owner then
			local why=guid and"other-char"or"no-guid"
			A.trace("open",{id=rec.id,reason=why},"data")
			return nil,why
		end
	end
	return rec,open
end

local function finish(rec,how)
	local after=type(rec.after)=="table"and rec.after or{}
	after.how=how
	after.seconds=sinceDeath(rec)
	A.put(after,"sickness",A.sickness())
	A.put(after,"durability",A.durability())
	local money,why=A.ask(GetMoney)
	A.put(after,"money",A.num(money),why)
	rec.after=after
	A.savedDB().open=nil
	A.trace("alive",{id=rec.id,how=how,seconds=after.seconds})
	A.dropKillerIndex()
	A.brokerRefresh()
	local ok,err=pcall(A.announceBests,rec)
	if not ok then
		A.drop("bests",err)
	end
	A.toast(rec)
end

local function aliveOpen(via)
	local rec,open=openRecord()
	if rec then
		return rec,open
	end
	if open~="other-char"and open~="no-guid"then
		A.trace("alive",{reason=open,via=via},"capture")
	end
end

A.on("PLAYER_ALIVE",function()
	local rec,open=aliveOpen("PLAYER_ALIVE")
	if not rec then
		return
	end
	local ghost=A.ask(UnitIsGhost,"player")
	if ghost==true then
		rec.after=type(rec.after)=="table"and rec.after or{}
		rec.after.released=sinceDeath(rec)
	elseif ghost==false then
		finish(rec,open.offered and"resurrected"or"self")
	end
end)

A.on("PLAYER_UNGHOST",function()
	local rec,open=aliveOpen("PLAYER_UNGHOST")
	if not rec then
		return
	end
	local how="corpse"
	if open.offered then
		how="resurrected"
	elseif open.healer or A.sickness()==true then
		how="spirit-healer"
	end
	finish(rec,how)
end)

local function flagOpen(op,flag)
	local rec,open=openRecord()
	if rec then
		open[flag]=true
	end
	A.trace("alive",{op=op,id=rec and rec.id or nil,state=rec and"set"or"none"},"capture")
end

A.on("RESURRECT_REQUEST",function()
	flagOpen("offered","offered")
end)

A.on("CONFIRM_XP_LOSS",function()
	flagOpen("healer","healer")
end)

A.on("PLAYER_REGEN_DISABLED",function()
	combatSince=GetTime()
end)

A.on("PLAYER_REGEN_ENABLED",function()
	combatSince=nil
end)

A.on("ENCOUNTER_START",function(encounterID,name,difficultyID)
	encounter={
		id=A.num(encounterID),
		name=A.str(name),
		difficulty=A.num(difficultyID),
		startedAt=GetTime(),
	}
	A.perfOpen(encounter)
	A.trace("encounter",{op="start",encounter=encounter.id},"capture")
end)

A.on("ENCOUNTER_END",function(encounterID)
	local ended=encounter or{id=A.num(encounterID)}
	encounter=nil
	A.perfStored(ended)
end)
