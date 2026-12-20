-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local DEBUG_LINES=20

local SAY_ROUTE_MAIN="main/nil"
local sayRouteTraced=SAY_ROUTE_MAIN

function A.sayRouteMoved()
	sayRouteTraced=nil
end

function A.say(text)
	local line=A.chatPrefix()..tostring(text)
	local frame,window,fell=A.chatRoute()
	if frame~=nil and not pcall(frame.AddMessage,frame,line)then
		frame,window,fell=nil,"main","none"
	end
	if frame==nil then
		print(line)
	end
	local route=window.."/"..tostring(fell)
	if route~=sayRouteTraced then
		sayRouteTraced=route
		A.trace("say",{chatWindow=window,fell=fell},"data")
	end
end

local REASONS={
	absent="the game does not offer it",
	threw="the game raised an error",
	secret="hidden by the game",
	none="the game gave nothing",
	stale="the recap was from an earlier fight",
	empty="the recap was empty",
}

local function reason(rec,key)
	local why=type(rec.why)=="table"and rec.why[key]or nil
	return REASONS[why]or"not recorded"
end

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

function A.span(s)
	s=math.floor(s)
	local days,hours,minutes=math.floor(s/86400),math.floor(s%86400/3600),math.floor(s%3600/60)
	local seconds=s%60
	if days>0 then
		return count(days,"day")..(hours>0 and(" "..count(hours,"hour"))or"")
	elseif hours>0 then
		return count(hours,"hour")..(minutes>0 and(" "..count(minutes,"minute"))or"")
	elseif minutes>0 then
		return count(minutes,"minute")..(seconds>0 and(" "..count(seconds,"second"))or"")
	end
	return count(s,"second")
end

function A.shortSpan(s)
	s=math.floor(s)
	local days,hours,minutes=math.floor(s/86400),math.floor(s%86400/3600),math.floor(s%3600/60)
	local seconds=s%60
	local function pair(a,x,b,y)
		return a..x..(b>0 and(" "..b..y)or"")
	end
	if days>0 then
		return pair(days,"d",hours,"h")
	elseif hours>0 then
		return pair(hours,"h",minutes,"m")
	elseif minutes>0 then
		return pair(minutes,"m",seconds,"s")
	end
	return s.."s"
end

local function stamp(at)
	return A.clockStamp(at)
end

local function classWord(token)
	return token:sub(1,1)..token:sub(2):lower()
end

local function ago(at)
	local now=type(time)=="function"and A.num(time())or nil
	if not now or type(at)~="number"then
		return nil
	end
	local s=math.max(0,now-at)
	if s<60 then
		return count(math.floor(s),"second").." ago"
	elseif s<3600 then
		return count(math.floor(s/60),"minute").." ago"
	elseif s<86400 then
		return count(math.floor(s/3600),"hour").." ago"
	end
	return count(math.floor(s/86400),"day").." ago"
end

A.ago=ago

local KINDS={
	player="a player",
	creature="a creature",
	pet="a pet",
	vehicle="a vehicle",
	object="an object",
	self="yourself",
	environment="the environment",
}

function A.capturedKillerName(rec)
	local k=rec.killer
	if type(k)~="table"then
		return nil
	end
	local name=k.name
	if not name and type(k.environment)=="string"then
		name=k.environment:lower()
	end
	name=name or KINDS[k.kind]or"something"
	if k.from=="target"then
		return"probably "..name
	end
	return name
end

function A.killerName(rec)
	local typed=A.typedKiller(rec)
	if typed then
		return typed.." (typed)"
	end
	return A.capturedKillerName(rec)
end

function A.killerLabel(rec,captured)
	if not captured and A.typedKiller(rec)then
		return A.killerName(rec)
	end
	local name=A.capturedKillerName(rec)
	local k=rec.killer
	if name and(not k.name or k.from=="target")then
		return(name:gsub("^%l",string.upper))
	end
	return name
end

function A.killerClass(rec,captured)
	local k=rec.killer
	if type(k)~="table"or k.kind~="player"or(not captured and A.typedKiller(rec))then
		return nil
	end
	return A.str(k.class)
end

function A.typeLabel(rec)
	return A.TYPE_LABELS[A.classify(rec)]
end

function A.summaryLine(rec,linked)
	local killer=A.killerName(rec)or"an unknown killer"
	local parts={linked and A.deathLink(rec.id,killer)or killer}
	if rec.encounter and rec.encounter.name then
		parts[#parts+1]=rec.encounter.name
	end
	parts[#parts+1]=rec.zone or"an unknown zone"
	parts[#parts+1]=ago(rec.at)
	return table.concat(parts,", ").." ("..A.typeLabel(rec)..")"
end

local HOW={
	corpse="ran back to the corpse",
	["spirit-healer"]="spirit healer",
	resurrected="resurrected by another player",
	self="came back on their own",
}

local function charOf(rec)
	local db=A.db()
	local chars=db and db.chars
	local char=type(chars)=="table"and rec.char and chars[rec.char]or nil
	return type(char)=="table"and char or nil
end

function A.detailLines(rec)
	local lines={}
	local function add(label,text)
		lines[#lines+1]={label=label,text=text}
	end

	local head=("Death #%d"):format(rec.id)
	local when=stamp(rec.at)
	if when then
		head=head..", "..when
	end
	add(nil,head..", "..A.typeLabel(rec)..(rec.simulated and", simulated"or""))

	local k=rec.killer
	if A.typedKiller(rec)then
		add("Killer",A.killerLabel(rec))
	elseif type(k)=="table"then
		local line=A.killerLabel(rec)
		if k.creatureID then
			line=line..", creature "..k.creatureID
		end
		if k.amount then
			line=line..", "..k.amount.." damage"
		end
		if k.spellId then
			line=line..", spell "..k.spellId
		end
		add("Killer",line)
	else
		add("Killer","missing, "..reason(rec,rec.why and rec.why.recap and"recap"or"killer"))
	end

	local where=rec.zone or("zone missing, "..reason(rec,"zone"))
	if rec.subzone then
		where=where..", "..rec.subzone
	end
	if rec.instance and rec.instance.name then
		where=where..", in "..rec.instance.name
	end
	if rec.encounter and rec.encounter.name then
		where=where..", fighting "..rec.encounter.name
	end
	if rec.x and rec.y then
		where=where..(", at %.2f, %.2f"):format(rec.x*100,rec.y*100)
	else
		where=where..", position missing, "..reason(rec,"x")
	end
	add("Where",where)

	local db=A.db()
	local char=charOf(rec)
	local class=char and A.str(char.class)and classWord(char.class)
	local who={A.charName(char)}
	if rec.level then
		who[#who+1]="Level "..rec.level..(class and(" "..class)or"")
	elseif class then
		who[#who+1]=class
	end
	if type(rec.talents)=="table"and#rec.talents>0 then
		who[#who+1]="talents "..table.concat(rec.talents,"/")
	end
	if rec.combat then
		who[#who+1]="in combat"
	end
	if#who>0 then
		add("Who",table.concat(who,", "))
	end

	local build=A.talentsLine(rec)
	if build then
		add("Build",build)
	end

	if type(rec.party)=="table"and#rec.party>0 then
		local members={}
		for i,m in ipairs(rec.party)do
			local about={}
			if m.class then
				about[#about+1]=classWord(m.class)
			end
			if m.level then
				about[#about+1]=tostring(m.level)
			end
			members[i]=(m.name or"someone")..(#about>0 and(" ("..table.concat(about," ")..")")or"")
		end
		add("Group",table.concat(members,", "))
	end

	if type(rec.gear)=="table"then
		local n=0
		for _ in pairs(rec.gear)do
			n=n+1
		end
		add("Gear",count(n,"item").." equipped"..(rec.durability
			and(", durability %d of %d"):format(rec.durability.current,rec.durability.max)or""))
	end

	local times={}
	if rec.session then
		times[#times+1]=A.span(rec.session).." into the session"
	end
	if rec.played then
		times[#times+1]=A.span(rec.played).." played"
	end
	if#times>0 then
		add("Time",table.concat(times,", "))
	end

	local after=rec.after
	if rec.simulated then
		add("After","simulated, no return to life")
	elseif type(after)=="table"and after.how then
		add("After",(HOW[after.how]or after.how)
			..(after.seconds and(", "..A.span(after.seconds).." dead")or""))
	elseif db and type(db.open)=="table"and db.open.id==rec.id then
		add("After","not back to life yet")
	else
		add("After","not recorded")
	end

	local recap=A.recapText(rec)
	if recap then
		add("Recap",recap)
	end
	return lines
end

local function grouped(n)
	local s=("%d"):format(math.floor(n))
	local out
	repeat
		s,out=s:sub(1,-4),s:sub(-3)..(out and(","..out)or"")
	until s==""
	return out
end
A.grouped=grouped

local function hitName(e)
	if e.event=="SWING_DAMAGE"then
		return"Melee"
	end
	if not e.spellId then
		return"Damage"
	end
	local getName=type(C_Spell)=="table"and C_Spell.GetSpellName or nil
	return A.str((A.ask(getName,e.spellId)))or("spell "..e.spellId)
end

local function recapHead(rec)
	local damage=rec.damage
	if type(damage)~="table"then
		return nil
	end
	local head="damage"
	if damage.total then
		head=(damage.partial and"at least "or"")..grouped(damage.total).." damage"
	end
	if damage.seconds and#rec.recap>1 then
		head=head..(" in %.1f s"):format(damage.seconds)
	end
	if rec.attackers then
		head=head.." from "..rec.attackers..(rec.attackers==1 and" enemy"or" enemies")
		if rec.attackersHidden then
			head=head..", "..rec.attackersHidden.." unseen"
		end
	elseif rec.attackersHidden then
		head=head.." from "..rec.attackersHidden.." unseen"
	end
	local near=rec.nearby
	if type(near)=="table"and near.creatures and near.players then
		head=head..", "..(near.creatures+near.players).." on nameplates"
	end
	return head
end

function A.recapText(rec)
	if type(rec.recap)~="table"or#rec.recap==0 then
		return nil
	end
	local hits={}
	for i,e in ipairs(rec.recap)do
		hits[i]=hitName(e)..(e.amount and(" "..e.amount)or"")
	end
	local list=table.concat(hits,", ")
	local head=recapHead(rec)
	if not head then
		return list
	end
	return head..": "..list
end

local function recapTotal(rec)
	local damage=type(rec.damage)=="table"and rec.damage or nil
	if damage and damage.total then
		return(damage.partial and"at least "or"")..grouped(damage.total)
	end
	return nil
end

local function recapSpan(rec,many)
	local damage=type(rec.damage)=="table"and rec.damage or nil
	local parts={}
	if damage and damage.seconds and(type(rec.recap)~="table"or#rec.recap>1)then
		parts[1]=("in %.1fs"):format(damage.seconds)
	end
	if rec.attackers and not(many and rec.attackers==1)then
		parts[#parts+1]=rec.attackers..(rec.attackers==1 and" enemy"or" enemies")
	end
	return#parts>0 and table.concat(parts,", ")or nil
end

function A.recapColumns(rec)
	if type(rec.recap)~="table"or#rec.recap==0 then
		return nil
	end
	local out={hits={},total=recapTotal(rec),span=recapSpan(rec),top=0}
	for i,e in ipairs(rec.recap)do
		local amount=type(e.amount)=="number"and e.amount or nil
		out.top=math.max(out.top,amount or 0)
		out.hits[i]={
			name=hitName(e),
			source=e.name or((KINDS[e.kind]or"something"):gsub("^%l",string.upper)),
			amount=amount,
			age=type(e.age)=="number"and e.age or nil,
			color=e.event~="SWING_DAMAGE"and A.schoolEntry(e.school)or nil,
			killing=i==1,
		}
	end
	return out
end

function A.recapTooltipRows(rec)
	local cols=A.recapColumns(rec)
	if not cols then
		return nil
	end
	local damage=type(rec.damage)=="table"and rec.damage or{}
	cols.of=cols.total and damage.maxHealth and("of "..grouped(damage.maxHealth).." max health")or nil
	cols.source=cols.hits[1].source
	for _,hit in ipairs(cols.hits)do
		if hit.source~=cols.source then
			cols.source=nil
			break
		end
	end
	local span=recapSpan(rec,true)
	local joint=span and(span:find("^in ")and" "or", ")or""
	cols.foot=count(damage.events or#cols.hits,"hit")..joint..(span or"")
	return cols
end

function A.killingBlow(rec)
	local k=type(rec.killer)=="table"and rec.killer or nil
	local amount=k and not A.typedKiller(rec)and A.num(k.amount)or nil
	if not amount then
		return nil
	end
	local hit=type(rec.recap)=="table"and rec.recap[1]
	return amount,hitName(hit or{spellId=k.spellId})
end

function A.killerHeading(rec,none)
	local typed=A.typedKiller(rec)
	if typed then
		return typed.." "..A.tinted("(typed)",A.color("dim")),true
	end
	local label=A.killerLabel(rec)
	if label and type(rec.killer)=="table"and rec.killer.from=="target"then
		return A.tinted("Probably",A.color("dim"))..label:sub(#"Probably"+1),true
	end
	return label or none,label~=nil
end

local HOW_SHORT={resurrected="resurrected"}

function A.deathCard(rec,recapDrawn)
	local function dim(text)
		return A.tinted(text,A.color("dim"))
	end
	local dot=dim(" \194\183 ")
	local out={kind=A.classify(rec),typeText=A.typeLabel(rec),killerClass=A.killerClass(rec),tiles={}}

	out.name,out.named=A.killerHeading(rec,"Killer not read")

	local place={rec.zone or dim("Zone not read")}
	local inst=type(rec.instance)=="table"and A.str(rec.instance.name)or nil
	for _,part in ipairs({rec.subzone or false,inst or false})do
		if part and part~=rec.zone and part~=place[#place]then
			place[#place+1]=part
		end
	end
	out.place=table.concat(place,", ")
	if rec.x and rec.y then
		out.place=out.place..dot..dim(("%.0f, %.0f"):format(rec.x*100,rec.y*100))
	end
	local when=A.shortTime(rec)
	out.when=(when and(when..dot)or"")..dim("#"..tostring(rec.id)..(rec.simulated and", simulated"or""))

	local function tile(held)
		out.tiles[#out.tiles+1]=held
	end
	local recap=type(rec.recap)=="table"and rec.recap[1]and rec.recap or nil
	local blow,blowName=A.killingBlow(rec)
	if blow then
		tile({key="blow",label="KILLING BLOW",shortLabel="BLOW",figure=grouped(blow),color="figureBad",
			note=blowName})
	else
		tile({key="blow",label="KILLING BLOW",shortLabel="BLOW",figure="none read",color="dim",
			note=reason(rec,type(rec.why)=="table"and rec.why.recap and"recap"or"killer")})
	end
	local after=type(rec.after)=="table"and rec.after or nil
	local db=A.db()
	if after and after.how then
		tile({key="dead",label="TIME DEAD",figure=after.seconds and A.shortSpan(after.seconds)or"-",
			color=after.seconds and"figureTime"or"dim",note=HOW[after.how]or after.how,short=HOW_SHORT[after.how]})
	else
		tile({key="dead",label="TIME DEAD",figure="-",color="dim",note=rec.simulated and"simulated"
			or db and type(db.open)=="table"and db.open.id==rec.id and"not back yet"or"not recorded"})
	end
	if rec.played or rec.session then
		local session=rec.session and A.shortSpan(rec.session)
		tile({key="played",label="PLAYED",figure=rec.played and A.shortSpan(rec.played)or"-",
			color=rec.played and"text"or"dim",note=session and(session.." this session"),
			short=session and(session.." session")})
	end
	local worn=type(rec.durability)=="table"and rec.durability or nil
	if worn and A.num(worn.current)and A.num(worn.max)and worn.max>0 then
		local items=0
		for _ in pairs(type(rec.gear)=="table"and rec.gear or{})do
			items=items+1
		end
		tile({key="durability",label="DURABILITY",figure=math.floor(worn.current/worn.max*100+0.5).."%",
			color="text",note=items>0 and count(items,"item")or nil})
	end
	local damage=type(rec.damage)=="table"and rec.damage or{}
	if not recapDrawn and(recap or damage.total)then
		local span=recapSpan(rec)
		tile({key="damage",label="DAMAGE TAKEN",shortLabel="DAMAGE",
			figure=damage.total and(grouped(damage.total)..(damage.partial and"+"or""))or"none read",
			color=damage.total and"figureBad"or"dim",
			note=count(damage.events or#(recap or{}),"hit")..(span and(" "..span)or"")})
	end

	local char=charOf(rec)
	local class=char and A.str(char.class)or nil
	if char or rec.level then
		out.who={name=A.charName(char),class=class,classWord=class and classWord(class),level=rec.level,
			faction=char and A.str(char.faction)or nil}
	end
	local build=type(rec.build)=="table"and rec.build or nil
	if build then
		local words=A.talentsString(rec)and(A.str(build.loadout)or A.UNNAMED_BUILD)
		out.build={text=words or A.talentsLine(rec),unread=not words,spec=words and A.num(build.spec)or nil,
			specName=words and A.str(build.specName)or nil}
	end
	if type(rec.party)=="table"and#rec.party>0 then
		out.group={}
		for i,m in ipairs(rec.party)do
			out.group[i]={name=m.name or"someone",class=A.str(m.class)}
		end
	end
	return out
end

local REFUSED={
	["not-loaded"]="saved data is not loaded",
	["newer-schema"]="the saved file was written by a newer version, so nothing new is saved",
	["no-codec"]="the game offers no way to encode a backup",
	smaller="the saved file held fewer deaths than the backup, so the backup was kept",
	lost="saved deaths went missing on this character, so the backup is kept until /dh restore or /dh reset",
	none="no backup on this character",
	unreadable="this character's backup could not be read",
	shape="this character's backup holds no deaths",
	newer="this character's backup was written by a newer version",
	["too-large"]="the deaths merged would pass the limit of what the game can load, so nothing was merged; /dh room makes room first",
}

local REFUSED_PINNED={
	none="no pinned copy on this character; a reset of saved deaths writes one",
	unreadable="this character's pinned copy could not be read",
	shape="this character's pinned copy holds no deaths",
	newer="this character's pinned copy was written by a newer version",
}

local SLOT_NAMES={current="this character's backup",pinned="this character's pinned copy"}

function A.backupRefusal(why)
	return REFUSED[why]or("the backup did not read back the same (%s), so the one before it was kept"):format(tostring(why))
end

local function backupLines()
	local held=A.backupHeld()
	if held then
		A.say(("backup: %s, %d bytes, saved %s"):format(count(held.count,"death"),A.num(held.bytes)or 0,
			stamp(held.at)or"at an unknown time"))
	elseif A.backupAvailable()then
		A.say("no backup on this character yet; one is written at each logout")
	else
		A.say(REFUSED["no-codec"])
	end
	local refused=A.charStore and A.charStore.backupRefused
	if type(refused)=="table"then
		A.say(("the last logout wrote no backup: %s"):format(A.backupRefusal(refused.why)))
	end
	local pinned=A.pinnedHeld()
	if pinned then
		A.say(("pinned copy: %s, saved %s"):format(count(pinned.count,"death"),stamp(pinned.at)or"at an unknown time"))
	end
end

local function restoreRefusal(slot,why)
	if why=="slot"then
		return("restore takes pinned or nothing after it, not %s"):format(slot)
	end
	return(slot=="pinned"and REFUSED_PINNED[why])or REFUSED[why]or tostring(why)
end

function A.restorePreviewLine(slot)
	local value,held=A.backupPreview(slot)
	if not value then
		return restoreRefusal(slot,held),false
	end
	local db=A.db()
	return("type /dh restore %sconfirm to merge the %s in %s, saved %s, into the %d saved now"):format(
		slot=="current"and""or(slot.." "),count(#value.deaths,"death"),SLOT_NAMES[slot],
		stamp(held.at)or"at an unknown time",db and type(db.deaths)=="table"and#db.deaths or 0),true,held
end

function A.restoreConfirmLine(slot)
	local back,moved=A.restore(slot)
	if not back then
		return restoreRefusal(slot,moved),false
	end
	return("%s came back from the %s, %d saved now%s"):format(count(back,"death"),
		slot=="pinned"and"pinned copy"or"backup",#A.savedDB().deaths,
		moved>0 and(", and "..count(moved,"later death").." took a new number")or""),true
end

local function restoreWord(rest)
	local slot,confirm=rest,false
	if rest=="confirm"then
		slot,confirm="",true
	elseif rest:sub(-8)==" confirm"then
		slot,confirm=rest:sub(1,-9),true
	end
	if slot==""then
		slot="current"
	end
	if not confirm then
		A.say((A.restorePreviewLine(slot)))
		return
	end
	A.say((A.restoreConfirmLine(slot)))
end

local TYPED_REFUSED={
	["no-death"]="no saved death has that number",
	sandbox="the sandbox is up, so nothing is typed. /dh debug sandbox off ends it",
	captured="the game named this death's killer, so it cannot be typed over",
	empty="that death has no typed killer to clear",
	["too-long"]=("that name is too long; a typed killer holds at most %d bytes, and an accented letter takes two or more"):format(A.TYPED_MAX),
}

function A.typedRefusal(why)
	return TYPED_REFUSED[why]or REFUSED[why]or tostring(why)
end

local function killerWord(msg)
	local id,name=strtrim(msg or""):match("^%S+%s+(%d+)%s*(.*)$")
	if not id then
		A.say("type /dh killer <number> <name> to type a death's killer, or /dh killer <number> to clear it")
		return
	end
	local rec,why=A.typeKiller(tonumber(id),name)
	if not rec then
		A.say(A.typedRefusal(why))
		return
	end
	local which=A.deathLink(rec.id,("death #%d"):format(rec.id))
	if A.typedKiller(rec)then
		A.say(("%s's killer reads %s"):format(which,A.killerName(rec)))
	else
		A.say(("%s's typed killer was cleared"):format(which))
	end
	A.refreshJournal(rec)
end

function A.resetRefusal(why)
	if REFUSED[why]then
		return REFUSED[why]..", so nothing was deleted"
	end
	return("the copy a reset keeps did not read back the same (%s), so nothing was deleted"):format(tostring(why))
end

function A.resetConfirmLine()
	local n,why=A.reset()
	if not n then
		return A.resetRefusal(why),nil
	end
	return count(n,"death").." deleted",n
end

function A.roomPreview()
	local size=A.storedSize()
	if not A.roomDue(size)then
		return nil,size
	end
	return(A.roomSelection(A.db())),size
end

local function roomLeftLine(size)
	return("there is room: the file is %s full, and making room is offered from %d%%"):format(
		(A.sizeShare(size)),math.floor(A.ROOM_SHARE*100+0.5))
end

local function roomLines()
	local n,size=A.roomPreview()
	if not n then
		return{roomLeftLine(size)}
	end
	return{("the file is %s full: the %s go to bring it under half"):format((A.sizeShare(size)),count(n,"oldest death")),
		"type /dh room confirm to remove them; a copy is kept, and /dh restore pinned brings it back"}
end

function A.roomConfirmLine()
	local function refuse(line,why)
		A.trace("store",{op="room-refused",reason=why},"data")
		return line,nil
	end
	if A.sandboxed()then
		return refuse(A.sandboxRefusal("room"),"sandbox")
	end
	local ok,why=A.writable()
	if not ok then
		return refuse(A.resetRefusal(why),why)
	end
	local db=A.savedDB()
	local size=A.storedSize(db)
	local n=A.roomDue(size)and A.roomSelection(db)or 0
	if n==0 then
		return refuse(roomLeftLine(size),"room")
	end
	local pinned,pwhy=A.pinBackup()
	if not pinned then
		return refuse(A.resetRefusal(pwhy),pwhy)
	end
	local kept={}
	for i=n+1,#db.deaths do
		kept[#kept+1]=db.deaths[i]
	end
	db.deaths=kept
	db.pruned=(A.num(db.pruned)or 0)+n
	A.removed(n)
	if db.open and A.find(db.open.id)==nil then
		db.open=nil
	end
	A.mark()
	A.trace("store",{op="room",n=n,held=#kept},"data")
	A.redrawMap()
	A.refreshJournal()
	A.dropKillerIndex()
	A.brokerRefresh()
	return("%s removed, oldest first; /dh restore pinned brings them back"):format(count(n,"death")),n
end

local function sizeWordLines()
	local n,size=A.roomPreview()
	local lines=A.sizeLines(size)
	if n then
		lines[#lines+1]=("the file is %s full: the %s go to bring it under half. /dh room shows them"):format(
			(A.sizeShare(size)),count(n,"oldest death"))
	end
	return lines
end

local CEILING_NO_SANDBOX="the ceiling is set inside the sandbox alone. /dh debug sandbox starts it"
local CEILING_USAGE="/dh debug ceiling takes a whole number from 1 to 262143, or clear"

local function ceilingWord(rest)
	if not A.sandboxed()then
		A.say(CEILING_NO_SANDBOX)
		return
	end
	if rest=="clear"then
		A.setSandboxCeiling(nil)
		A.say("ceiling: the sandbox measures against the game's limit again")
	elseif A.setSandboxCeiling(tonumber(rest:match("^%d+$")or""))then
		A.say(("ceiling: the sandbox measures against %s"):format(count(tonumber(rest),"value")))
	else
		A.say(CEILING_USAGE)
		return
	end
	A.trace("sandbox",{state="ceiling",ceiling=tonumber(rest)},"data")
	A.repaintSettingsTab()
end

function A.refusedText(why)
	return REFUSED[why]or tostring(why)
end

function A.sandboxRefusal(word)
	return("/dh %s writes the saved deaths, so the sandbox refuses it. /dh debug sandbox off ends the sandbox"):format(word)
end

local SANDBOX_REFUSES={killer=true,simulate=true,backup=true,restore=true,reset=true}

local NO_SANDBOX="the fixture writes into the sandbox alone. /dh debug sandbox starts it"

function A.sandboxWord()
	local box=A.startSandbox()
	if not box then
		A.say(REFUSED["not-loaded"])
		return nil,"not-loaded"
	end
	A.trace("sandbox",{state="started"},"data")
	A.say(("sandbox: this session reads a store of %d deaths, and the saved deaths are untouched. "
		.."/dh debug fixture fills it, and /dh debug sandbox off or /reload ends it"):format(#box.deaths))
	return box
end

function A.sandboxOffWord()
	local was=A.endSandbox("typed")
	A.say(was and"sandbox: ended, and every view reads the saved deaths again"
		or"sandbox: none was up, so the saved deaths were already shown")
	return was
end

function A.fixtureWord()
	local n,why=A.fillFixture()
	A.say(n and("fixture: the sandbox holds %s"):format(count(n,"generated death"))or NO_SANDBOX)
	return n,why
end

local HELP_ROWS={
	{word="",text="opens or closes the death journal"},
	{word="help",text="this list; commands is the same word, and help debug lists the maintenance words"},
	{word="last",text="the newest death, line by line"},
	{word="stats",text="every saved death folded into figures"},
	{word="killer",lead=true,args=" <number> [name]",
		text="types the killer of a death the game did not name; the number alone clears it"},
	{word="settings",lead=true,args=" [page]",text="opens the Settings tab on a page; options is the same word"},
	{word="settings find",sub=true,args=" <words>",text="opens the Settings tab on the settings the words find"},
	{word="settings addons",sub=true,text="opens the settings page under the game's AddOns options"},
	{word="simulate",text="saves a simulated death to try the views on"},
	{word="simulate clear",text="removes every simulated death"},
	{word="backup",text="what the backup copy the last logout kept holds"},
	{word="restore",lead=true,args=" [pinned]",
		text="merges the backup copy back; pinned merges the copy the last reset kept"},
	{word="size",text="how much of the file's room the stored deaths use"},
	{word="room",text="offers to remove the oldest deaths once the file is nine tenths full"},
	{word="room confirm",text="removes the deaths room offered, keeping a copy"},
	{word="reset",text="offers to delete every saved death"},
	{word="reset confirm",text="deletes every saved death, keeping a copy"},
	{word="drops",text="the failures caught this session"},
	{word="perf",lead=true,args=" [trace]",
		text="the frame time the game's addon profiler reads; trace times a debug log write"},
	{word="debug",debug=true,text="the debug log's newest entries"},
	{word="debug clear",debug=true,text="empties the debug log"},
	{word="debug forbidden",debug=true,text="tries an action the game forbids and logs the refusal"},
	{word="debug sandbox",debug=true,text="starts a session-only store every view reads"},
	{word="debug sandbox off",debug=true,text="ends the sandbox"},
	{word="debug fixture",debug=true,text="fills the sandbox with generated deaths"},
	{word="debug fixture clear",debug=true,text="removes the generated deaths from the sandbox"},
	{word="debug ceiling",debug=true,args=" <number>|clear",text="the constant limit the sandbox measures against"},
	{word="window",debug=true,lead=true,args=" <words>",text="opens a view and prints its rectangle in screen pixels"},
}

function A.commandRows()
	local out={}
	for i,row in ipairs(HELP_ROWS)do
		out[i]={word=row.word,args=row.args,text=row.text,debug=row.debug==true}
	end
	return out
end

local COMMAND_KEYS={[""]="journal"}
local COMMAND_LEADS={}
local COMMAND_WORDS={}
do
	local seen={}
	for _,row in ipairs(HELP_ROWS)do
		if row.word~=""and not row.sub then
			COMMAND_KEYS[row.word]=row.word
		end
		local first=row.word:match("^%S+")
		if row.lead then
			COMMAND_LEADS[first]=first
		end
		if first and not seen[first]then
			seen[first]=true
			COMMAND_WORDS[#COMMAND_WORDS+1]=first
		end
	end
	COMMAND_KEYS.help="help"
	COMMAND_KEYS["help debug"]="help"
	COMMAND_WORDS[#COMMAND_WORDS+1]="commands"
	COMMAND_WORDS[#COMMAND_WORDS+1]="options"
end

local function editDistance(one,two,bound)
	if one==two then
		return 0
	end
	if math.abs(#one-#two)>bound then
		return bound+1
	end
	local older,previous,current={},{},{}
	for j=0,#two do
		previous[j]=j
	end
	for i=1,#one do
		current[0]=i
		local best=current[0]
		for j=1,#two do
			local swap=one:sub(i,i)==two:sub(j,j)and 0 or 1
			local step=math.min(previous[j]+1,current[j-1]+1,previous[j-1]+swap)
			if i>1 and j>1 and one:sub(i,i)==two:sub(j-1,j-1)and one:sub(i-1,i-1)==two:sub(j,j)then
				step=math.min(step,older[j-2]+1)
			end
			current[j]=step
			if step<best then
				best=step
			end
		end
		if best>bound then
			return bound+1
		end
		older,previous,current=previous,current,older
	end
	return previous[#two]
end

function A.nearestCommand(word)
	if type(word)~="string"or word==""then
		return nil
	end
	local wanted=word:lower()
	for i=1,#COMMAND_WORDS do
		if#wanted>=2 and COMMAND_WORDS[i]:sub(1,#wanted)==wanted then
			return COMMAND_WORDS[i]
		end
	end
	local bound=#wanted>=5 and 2 or 1
	local best,at=nil,bound+1
	for i=1,#COMMAND_WORDS do
		local far=editDistance(wanted,COMMAND_WORDS[i],bound)
		if far<=bound and far<at then
			best,at=COMMAND_WORDS[i],far
		end
	end
	return best
end

local function reportUsage(debug)
	for _,row in ipairs(HELP_ROWS)do
		if(row.debug==true)==debug then
			A.say(("/dh%s%s: %s"):format(row.word~=""and(" "..row.word)or"",row.args or"",row.text))
		end
	end
	if not debug then
		A.say("/dh help debug lists the maintenance words; /deathhistory is the same as /dh")
	end
end

local function reportMiss(word)
	local near=A.nearestCommand(word:match("^%S+")or word)
	if near then
		A.say(("unknown command %q. Did you mean %q? Type /dh help for the list"):format(word,near))
		return
	end
	A.say(("unknown command %q. Type /dh help for the list"):format(word))
end

SLASH_DEATHHISTORY1="/deathhistory"
SLASH_DEATHHISTORY2="/dh"

SlashCmdList.DEATHHISTORY=function(msg)
	local word=strtrim(msg or""):lower():gsub("%s+"," ")
	if word=="options"or word:sub(1,8)=="options "then
		word="settings"..word:sub(8)
	elseif word=="commands"then
		word="help"
	end
	local db=A.db()
	A.trace("command",{op=COMMAND_KEYS[word]or(word:match("^debug ceiling ")and"debug ceiling")
		or COMMAND_LEADS[word:match("^%S+")or""]or"other"},"data")
	if word=="help"or word=="help debug"then
		reportUsage(word=="help debug")
	elseif word=="drops"then
		local caught=0
		for r,d in pairs(A.drops)do
			caught=caught+1
			A.say(("%s, %d times, first error: %s"):format(r,d.count,tostring(d.err)))
		end
		if caught==0 then
			A.say("no failures caught")
		end
	elseif word=="settings"or word:sub(1,9)=="settings "then
		A.panelWordTyped("settings")
		local arg=word:sub(10)
		local ok,why
		if arg=="addons"then
			ok,why=A.openSettings()
		elseif arg=="find"or arg:sub(1,5)=="find "then
			ok,why=A.settingsFind(arg:sub(6))
		else
			ok,why=A.openSettingsPage(arg~=""and arg or nil)
		end
		if not ok then
			A.say(why)
		end
	elseif word=="perf"or word:sub(1,5)=="perf "then
		local rest=word:sub(6)
		A.reportPerf(rest~=""and rest or nil)
	elseif not db then
		A.say(REFUSED["not-loaded"])
	elseif A.sandboxed()and SANDBOX_REFUSES[word:match("^%S+")]then
		A.say(A.sandboxRefusal(word:match("^%S+")))
	elseif word==""then
		A.toggleJournal()
	elseif word=="last"then
		local rec=A.last()
		if rec then
			A.say(count(#db.deaths,"death").." saved. Last: "..A.summaryLine(rec,true))
			for _,line in ipairs(A.detailLines(rec))do
				A.say(line.label and(line.label..": "..line.text)or line.text)
			end
			local ok,bests=pcall(A.bestsLine,rec)
			if not ok then
				A.drop("bests",bests)
			elseif bests then
				A.say(bests)
			end
		else
			A.say("no deaths saved")
		end
		if A.newer then
			A.say(REFUSED["newer-schema"])
		end
	elseif word=="stats"then
		local stats=A.stats(db.deaths)
		if stats.count>0 then
			A.say(count(stats.count,"death").." counted")
		end
		for _,line in ipairs(A.statsLines(stats))do
			local name=line.search and A.searchLink(line.search,line.text)or line.text
			local text=line.n and(name..", "..count(line.n,"death"))or name
			A.say(line.label and(line.label..": "..text)or text)
		end
	elseif word=="killer"or word:sub(1,7)=="killer "then
		killerWord(msg)
	elseif word=="simulate"then
		local rec,why=A.simulate()
		if rec then
			A.say(("simulated death #%d saved (%s)"):format(rec.id,A.typeLabel(rec)))
		else
			A.say(REFUSED[why]or tostring(why))
		end
	elseif word=="simulate clear"then
		local n,why=A.clearSimulated()
		if n then
			A.say(count(n,"simulated death").." removed")
		else
			A.say(REFUSED[why]or tostring(why))
		end
	elseif word=="backup"then
		backupLines()
	elseif word=="restore"or word:sub(1,8)=="restore "then
		restoreWord(word:sub(9))
	elseif word=="debug"then
		local lines=A.debugLines(DEBUG_LINES)
		if#lines==0 then
			A.say("the debug log is empty")
		end
		for _,line in ipairs(lines)do
			A.say(line)
		end
	elseif word=="debug forbidden"then
		A.controlWord()
	elseif word=="debug sandbox"then
		A.sandboxWord()
	elseif word=="debug sandbox off"then
		A.sandboxOffWord()
	elseif word=="debug fixture"then
		A.fixtureWord()
	elseif word=="debug fixture clear"then
		local n=A.clearFixture()
		A.say(n and("fixture: %s removed from the sandbox"):format(count(n,"generated death"))or NO_SANDBOX)
	elseif word=="window"or word:sub(1,7)=="window "then
		A.windowWord(word:sub(8))
	elseif word=="debug clear"then
		local n=A.debugClear()
		A.say(("debug log cleared, %d %s removed"):format(n,n==1 and"entry"or"entries"))
	elseif word=="reset"then
		A.say(("type /dh reset confirm to delete all %s; a copy is kept, and /dh restore pinned brings it back"):format(
			count(#db.deaths,"saved death")))
	elseif word=="reset confirm"then
		A.say((A.resetConfirmLine()))
	elseif word=="size"then
		for _,line in ipairs(sizeWordLines())do
			A.say(line)
		end
	elseif word=="room"then
		for _,line in ipairs(roomLines())do
			A.say(line)
		end
	elseif word=="room confirm"then
		A.say((A.roomConfirmLine()))
	elseif word=="debug ceiling"or word:sub(1,14)=="debug ceiling "then
		ceilingWord(word:sub(15))
	else
		reportMiss(word)
	end
end
