-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local RECAP_DELAY=2
local REPEAT_SECONDS=2

local lastDeathClock,combatSince,encounter

local unsaved=false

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

local function part(rec,field,fn,...)
	local ok,a,b,c=pcall(fn,...)
	if ok then
		return a,b,c
	end
	A.put(rec,field,nil,"threw")
	A.drop("capture:"..field,a)
	return nil,"threw"
end

local function encounterNow()
	if not encounter then
		return nil
	end
	return{
		id=encounter.id,
		name=encounter.name,
		difficulty=encounter.difficulty,
		seconds=math.floor(GetTime()-encounter.startedAt+0.5),
	}
end

local function maxHealthNow()
	return A.num((A.ask(UnitHealthMax,"player")))
end

local function traceDeath(stored,reading,classRead)
	local k=type(stored.killer)=="table"and stored.killer or{}
	local near=stored.nearby
	A.trace("death",{id=stored.id,simulated=stored.simulated,guard=stored.guard,from=k.from,
		kind=k.kind,class=classRead,missing=A.missingText(stored),build=reading.state,named=reading.loadoutRead,
		hero=reading.heroRead,pvp=reading.pvpTalents,events=stored.damage and stored.damage.events,
		attackers=stored.attackers,hidden=stored.attackersHidden,
		plates=near and(near.creatures+near.players)or nil})
end

local function capture(simulated,clock)
	local ok,why=A.writable()
	if not ok then
		A.drop("store:"..why)
		return nil,why
	end
	local rec={simulated=simulated or nil}
	rec.guard=part(rec,"guard",A.guard)
	A.put(rec,"at",part(rec,"at",now))
	part(rec,"who",A.who,rec,A.savedDB().chars)
	part(rec,"time",A.timeFields,rec)
	A.put(rec,"talents",part(rec,"talents",A.talents))
	local build,buildReading=part(rec,"build",A.readTalents)
	local buildRead=type(build)=="table"
	rec.build=buildRead and build or{reason="error"}
	local reading=buildRead and buildReading or{state="error"}
	part(rec,"where",A.where,rec)
	part(rec,"situation",A.situation,rec,combatSince)
	A.put(rec,"party",part(rec,"party",A.party))
	A.put(rec,"durability",part(rec,"durability",A.durability))
	A.put(rec,"gear",part(rec,"gear",A.equipped))
	rec.encounter=part(rec,"encounter",encounterNow)
	A.put(rec,"nearby",part(rec,"nearby",A.nearby))
	local maxHealth=part(rec,"maxHealth",maxHealthNow)
	local killer,kwhy,recapRead=part(rec,"recap",A.readRecap)
	part(rec,"damage",applyReading,rec,recapRead,kwhy,maxHealth)
	local classRead=part(rec,"killer",applyKiller,rec,killer,kwhy,"death")
	local ran,stored,swhy=pcall(A.add,rec)
	if not ran then
		A.drop("capture:store",stored)
		stored,swhy=A.find(rec.id)==rec and rec or nil,"threw"
	end
	if not stored then
		return nil,swhy
	end
	if not simulated then
		A.savedDB().open={id=stored.id}
		lastDeathClock,unsaved=clock,false
	end
	local traced,err=pcall(traceDeath,stored,reading,classRead)
	if not traced then
		A.drop("capture:trace",err)
	end
	return stored,nil,maxHealth
end

function A.simulate()
	return capture(true)
end

local function tellUnsaved()
	if unsaved then
		return
	end
	unsaved=true
	local function tell()
		if unsaved then
			unsaved=false
			A.say("this death was not saved: /dh drops says why")
		end
	end
	if type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(REPEAT_SECONDS,A.timed("unsaved",tell))
	else
		tell()
	end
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
		A.dropKillerIndex()
		A.brokerRefresh()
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
	local ended,eerr=pcall(A.endSandbox,"death")
	if not ended then
		A.drop("capture:sandbox",eerr)
	end
	local clock=A.num((A.ask(GetTime)))
	if clock and lastDeathClock and clock-lastDeathClock<REPEAT_SECONDS then
		A.trace("repeat",{seconds=math.floor((clock-lastDeathClock)*10+0.5)/10},"capture")
		return
	end
	local asked,recorded=pcall(A.characterRecorded)
	if not asked then
		A.drop("capture:recorded",recorded)
	elseif not recorded then
		lastDeathClock=clock
		A.trace("capture",{reason="muted"},"capture")
		return
	end
	local ran,rec,_,maxHealth=pcall(capture,false,clock)
	if not ran then
		A.drop("handler:PLAYER_DEAD",rec)
		rec=nil
	end
	if not rec then
		tellUnsaved()
		return
	end
	local killer=rec.killer
	if(killer==nil or killer.from~="recap")and type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(RECAP_DELAY,function()
			local read,err=pcall(readLater,rec,maxHealth)
			if not read then
				A.drop("capture:later",err)
			end
		end)
	end
	A.playCue("saved",rec.id)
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
