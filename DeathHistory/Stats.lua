-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TOP=5
local NONE="none recorded"

local KINDS={
	creature="Creatures",player="Players",pet="Pets",vehicle="Vehicles",object="Objects",
	self="Yourself",environment="The environment",other="Something else",
}

local GROUPED={
	{key="solo",text="Solo"},{key="party",text="In a party"},{key="raid",text="In a raid"},
}

local MOVEMENT={
	{key="mounted",text="Mounted"},{key="swimming",text="Swimming"},
	{key="falling",text="Falling"},{key="flying",text="Flying"},
}
local MOVEMENT_ROWS={
	{key="foot",text="On foot"},MOVEMENT[1],MOVEMENT[2],MOVEMENT[3],MOVEMENT[4],
}

local ATTACKERS={
	{key="one",text="1 enemy"},{key="two",text="2 enemies"},{key="more",text="3 or more"},
}

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

function A.rankedBefore(a,b)
	if a.count~=b.count then
		return a.count>b.count
	end
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.key<b.key
end

local function tally()
	return{byKey={},list={}}
end

local function add(t,key,name,id)
	local g=t.byKey[key]
	if not g then
		g={key=key,count=0,id=id,name=name}
		t.byKey[key]=g
		t.list[#t.list+1]=g
	end
	g.count=g.count+1
	if id>g.id then
		g.id,g.name=id,name
	end
end

local function cut(t)
	table.sort(t.list,A.rankedBefore)
	local rows={}
	for i=1,math.min(TOP,#t.list)do
		rows[i]=t.list[i]
	end
	return{rows=rows,more=#t.list-#rows,all=t.list}
end

local function hourOf(at)
	if type(at)~="number"or type(date)~="function"then
		return nil
	end
	local ok,text=pcall(date,"%H",at)
	local h=ok and type(text)=="string"and tonumber(text)or nil
	if h and h>=0 and h<=23 and h==math.floor(h)then
		return h
	end
	return nil
end

local function byTime(a,b)
	if a.at~=b.at then
		return a.at<b.at
	end
	return a.id<b.id
end

local function longer(a,b)
	if a.seconds~=b.seconds then
		return a.seconds>b.seconds
	end
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.guid<b.guid
end

local function faster(a,b)
	if a.seconds~=b.seconds then
		return a.seconds<b.seconds
	end
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.guid<b.guid
end

local function durabilityLost(rec)
	local before,after=rec.durability,type(rec.after)=="table"and rec.after.durability or nil
	if type(before)~="table"or type(after)~="table"then
		return nil
	end
	local current,max,back=A.num(before.current),A.num(before.max),A.num(after.current)
	if current and max and back and max>0 then
		return(current-back)/max
	end
	return nil
end

function A.stats(records)
	local n,levels,zones,killers,back,kinds=0,tally(),tally(),tally(),tally(),tally()
	local hours,deadSeconds,deadCount,lost,lostCount,undated={},0,0,0,0,0
	local sick,sickRead=0,0
	local grouped,groupRead={solo=0,party=0,raid=0},false
	local movement,movementRead={foot=0,mounted=0,swimming=0,falling=0,flying=0},false
	local movementDeaths=0
	local attackers={one=0,two=0,more=0,before=0}
	local chains,charDeaths={},{}
	local todayStart,todayStop=A.todayWindow()
	local today=0
	for _,rec in ipairs(records)do
		if type(rec)=="table"and rec.simulated~=true then
			n=n+1
			local at=A.num(rec.at)
			if todayStart and at and at>=todayStart and at<todayStop then
				today=today+1
			end
			local id=A.num(rec.id)or 0
			local level=A.num(rec.level)
			if level then
				add(levels,level,level,id)
			end
			local zone=A.str(rec.zone)
			if zone then
				add(zones,zone,zone,id)
			end
			local killer=A.killerKey(rec.killer)
			if killer then
				add(killers,killer,A.killerLabel(rec,true),id)
			end
			local kind=type(rec.killer)=="table"and A.str(rec.killer.kind)
			if kind and KINDS[kind]then
				add(kinds,kind,KINDS[kind],id)
			end
			local h=hourOf(at)
			if h then
				hours[h]=(hours[h]or 0)+1
			else
				undated=undated+1
			end
			local after=type(rec.after)=="table"and rec.after or nil
			local seconds=after and A.num(after.seconds)
			if seconds then
				deadSeconds,deadCount=deadSeconds+seconds,deadCount+1
			end
			local how=after and A.str(after.how)
			if how and A.BACK[how]then
				add(back,how,A.BACK[how],id)
			end
			if after and after.sickness==true then
				sick,sickRead=sick+1,sickRead+1
			elseif after and after.sickness==false then
				sickRead=sickRead+1
			end
			local size=A.num(rec.group)
			if size and size>=0 then
				groupRead=true
				local key=size<=1 and"solo"or size<=5 and"party"or"raid"
				grouped[key]=grouped[key]+1
			end
			local anyTrue,anyMissing,anyRead=false,false,false
			for _,state in ipairs(MOVEMENT)do
				local v=rec[state.key]
				if v==true then
					movement[state.key]=movement[state.key]+1
					anyTrue,anyRead=true,true
				elseif v==false then
					anyRead=true
				else
					anyMissing=true
				end
			end
			if anyRead then
				movementRead=true
				movementDeaths=movementDeaths+1
				if not anyTrue and not anyMissing then
					movement.foot=movement.foot+1
				end
			end
			local foes=A.num(rec.attackers)
			if foes and foes>=1 then
				local key=foes==1 and"one"or foes==2 and"two"or"more"
				attackers[key]=attackers[key]+1
			elseif rec.damage==nil and not(type(rec.why)=="table"and rec.why.damage)then
				attackers.before=attackers.before+1
			end
			local fraction=durabilityLost(rec)
			if fraction then
				lost,lostCount=lost+fraction,lostCount+1
			end
			local char=A.str(rec.char)
			if char then
				charDeaths[char]=(charDeaths[char]or 0)+1
			end
			if char and at then
				chains[char]=chains[char]or{}
				local chain=chains[char]
				chain[#chain+1]={at=at,id=id,played=A.num(rec.played)}
			end
		end
	end

	local charCount=0
	for _ in pairs(charDeaths)do
		charCount=charCount+1
	end
	local s={count=n,chars=charCount,levels=cut(levels),zones=cut(zones),killers=cut(killers),
		kinds=cut(kinds),today=todayStart and today or nil}
	s.hours,s.undated={},undated
	for h=0,23 do
		s.hours[h]=hours[h]or 0
		if hours[h]and(s.hour==nil or hours[h]>s.hour.count)then
			s.hour={hour=h,count=hours[h]}
		end
	end
	if deadCount>0 then
		s.dead={seconds=deadSeconds,count=deadCount}
	end
	if lostCount>0 then
		s.durability={percent=math.floor(lost/lostCount*100+0.5),count=lostCount}
	end
	if#back.list>0 or sickRead>0 then
		s.back={rows=cut(back).rows,sick=sick,read=sickRead}
	end
	if groupRead then
		s.grouped=grouped
	end
	if movementRead then
		s.movement,s.movementDeaths=movement,movementDeaths
	end
	s.attackers=attackers

	local db=A.db()
	local names=db and type(db.chars)=="table"and db.chars or{}
	local best
	for guid,chain in pairs(chains)do
		table.sort(chain,byTime)
		local c=names[guid]
		local name=A.charName(c)or"Unnamed character"
		for i=2,#chain do
			local a,b=chain[i-1].played,chain[i].played
			if a and b and b>=a then
				local stretch={seconds=b-a,name=name,guid=guid}
				if best==nil or longer(stretch,best)then
					best=stretch
				end
			end
		end
	end
	s.stretch=best
	local ownGuid=A.str((A.ask(UnitGUID,"player")))
	local own=chains[ownGuid or""]
	local now=A.playedNow()
	local newest=own and own[#own]
	if newest and newest.played and now and now>=newest.played then
		s.since=now-newest.played
	end

	local paces={}
	for guid,total in pairs(charDeaths)do
		local chain=chains[guid]or{}
		local c=type(names[guid])=="table"and names[guid]or{}
		local latest=A.num(c.playedLast)
		local last=chain[#chain]
		if last and last.played and(latest==nil or last.played>latest)then
			latest=last.played
		end
		if guid==ownGuid and now and(latest==nil or now>latest)then
			latest=now
		end
		local first
		for i,d in ipairs(chain)do
			if d.played then
				first=i
				break
			end
		end
		local base=A.num(c.playedFirst)
		local start,inside
		if first and base and base<=chain[first].played then
			start,inside=base,total
		elseif first then
			start,inside=chain[first].played,#chain-first
		end
		if start and latest and inside>0 and latest>start then
			paces[#paces+1]={guid=guid,name=A.charName(c)or"Unnamed character",
				seconds=(latest-start)/inside}
		end
	end
	if#paces>0 then
		table.sort(paces,faster)
		local rows={}
		for i=1,math.min(TOP,#paces)do
			rows[i]=paces[i]
		end
		s.pace={rows=rows,more=#paces-#rows,all=paces}
	end

	local order,_,before,unread,specCount=A.buildTally(records)
	local buildNames,_,_,plainNames=A.buildRowNames(order,specCount>1)
	local buildAll,buildRows={},{}
	for i=1,#order do
		buildAll[i]={name=buildNames[i],plain=plainNames[i],spec=order[i].spec,count=order[i].deaths}
		if i<=TOP then
			buildRows[i]=buildAll[i]
		end
	end
	s.builds={rows=buildRows,more=#order-#buildRows,all=buildAll,before=before,unread=unread}
	return s
end

local function topOf(room,label)
	local n=type(room)=="table"and room[label]or nil
	return type(n)=="number"and n>=0 and n or TOP
end

local function firstRows(list,top)
	local all=list.all or list.rows
	local rows={}
	for i=1,math.min(top,#all)do
		rows[i]=all[i]
	end
	return rows,#all-#rows
end

local function listLines(lines,label,list,top,searchable)
	local rows,more=firstRows(list,top)
	if#rows==0 and more==0 then
		lines[#lines+1]={label=label,text=NONE}
		return
	end
	for _,g in ipairs(rows)do
		local name=tostring(g.name)
		lines[#lines+1]={label=label,text=name,n=g.count,search=searchable and name or nil,newest=g.id}
	end
	if more>0 then
		lines[#lines+1]={label=label,text=("and %d more"):format(more)}
	end
end

local function fixedLines(lines,label,counts,rows,of)
	local first=#lines
	for _,row in ipairs(counts and rows or{})do
		if counts[row.key]>0 then
			lines[#lines+1]={label=label,text=row.text,n=counts[row.key],of=of}
		end
	end
	if#lines==first then
		lines[#lines+1]={label=label,text=NONE}
	end
end

function A.statsLines(s,room)
	if s.count==0 then
		return{{text="No deaths to count"}}
	end
	local lines={}
	local function line(label,text)
		lines[#lines+1]={label=label,text=text}
	end
	local function rankedLines(label,list,searchable)
		listLines(lines,label,list,topOf(room,label),searchable)
	end
	rankedLines("Most deaths at level",s.levels)
	rankedLines("Deadliest zones",s.zones,true)
	rankedLines("Top killers",s.killers,true)
	local hour=s.hour
	line("Deadliest hour",hour and("%s to %s, %s"):format(A.clockHour(hour.hour),A.clockHour((hour.hour+1)%24),count(hour.count,"death"))or NONE)
	line("Time dead",s.dead and(A.span(s.dead.seconds)..", over "..count(s.dead.count,"death"))or NONE)
	line("Durability lost coming back",s.durability
		and("%d%% a death, over %s"):format(s.durability.percent,count(s.durability.count,"death"))or NONE)
	local BACK="How you came back"
	local back=s.back
	if back then
		for _,g in ipairs(back.rows)do
			lines[#lines+1]={label=BACK,text=g.name,n=g.count}
		end
		if back.read>0 then
			line(BACK,("Resurrection sickness %s, over %s"):format(count(back.sick,"time"),count(back.read,"return")))
		end
	else
		line(BACK,NONE)
	end
	local LONGEST="Longest without dying"
	if s.stretch then
		line(LONGEST,A.span(s.stretch.seconds).." played, "..s.stretch.name)
	end
	if s.since then
		line(LONGEST,"Since your last death: "..A.span(s.since).." played")
	end
	if not s.stretch and not s.since then
		line(LONGEST,NONE)
	end
	rankedLines("By killer kind",s.kinds)
	fixedLines(lines,"Solo or grouped",s.grouped,GROUPED)
	fixedLines(lines,"Movement state",s.movement,MOVEMENT_ROWS,s.movementDeaths)
	local PACE="Time played per death"
	if s.pace then
		local rows,more=firstRows(s.pace,topOf(room,PACE))
		for _,p in ipairs(rows)do
			lines[#lines+1]={label=PACE,text=p.name..": one every "..A.span(p.seconds),char=p.guid,lead=p.name}
		end
		if more>0 then
			line(PACE,("and %d more"):format(more))
		end
	else
		line(PACE,NONE)
	end
	local FOES="By attackers"
	local foes=s.attackers
	local first=#lines
	for _,row in ipairs(ATTACKERS)do
		if foes[row.key]>0 then
			lines[#lines+1]={label=FOES,text=row.text,n=foes[row.key]}
		end
	end
	if foes.before>0 then
		line(FOES,count(foes.before,"death").." from before attackers were saved")
	end
	if#lines==first then
		line(FOES,"None yet")
	end
	local BUILD="By build"
	local builds=s.builds
	local buildRows,buildMore=firstRows(builds,topOf(room,BUILD))
	for _,g in ipairs(buildRows)do
		lines[#lines+1]={label=BUILD,text=g.name,n=g.count,plain=g.plain,spec=g.spec}
	end
	if buildMore>0 then
		line(BUILD,("and %d more"):format(buildMore))
	end
	local beforeNote,unreadNote=A.buildsNote(builds.before,0),A.buildsNote(0,builds.unread)
	if beforeNote then
		line(BUILD,beforeNote)
	end
	if unreadNote then
		line(BUILD,unreadNote)
	end
	if#buildRows==0 and buildMore==0 and not beforeNote and not unreadNote then
		line(BUILD,"None yet")
	end
	return lines
end
