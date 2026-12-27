-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local SEED=20261127

local START=1795000000
local SPAN=6*86400

local function sequence(seed)
	local state=seed%2147483647
	if state<=0 then
		state=1
	end
	return function(bound)
		state=(state*16807)%2147483647
		if bound==nil then
			return state
		end
		return(state%bound)+1
	end
end

local NAMES={
	"Thalwyn","Morvenna","Kaelith","Brannoc","Sylvarra","Dorrick",
	"Ysolde","Garrumm","Liriel","Torvald","Nessaly","Hrothgar",
	"Velinde","Quillan","Zarabeth","Orrin","Feylin","Brugan",
	"Calista","Rekhan","Imrael","Wendolyn","Skarn","Peregrin",
	"Ярослав","민준","晓峰",
}

local CHARS={
	{guid="Player-4001-00000E01",class="WARLOCK",race="Human",faction="Alliance",surname="Thornwick",level=22,author=true},
	{guid="Player-4001-00000E02",class="MAGE",race="Dwarf",faction="Alliance",surname="Ashgrove",level=31},
	{guid="Player-4001-00000E03",class="PRIEST",race="NightElf",faction="Alliance",surname="Duskmere",level=38},
}

local ZONES={
	{mapID={forever=1431,retail=47},zone="Duskwood",subzones={"Raven Hill","Twilight Grove","Darkshire"}},
	{mapID={forever=1437,retail=56},zone="Wetlands",subzones={"Menethil Harbor","Dun Modr","Sundown Marsh"}},
}

local CREATURES={
	{name="Gloomfang Prowler",id=90101,zone=1,spell=6603},
	{name="Ashen Harrier",id=90102,zone=1,spell=9532},
	{name="Mirefen Lurker",id=90103,zone=2,spell=6603},
	{name="Bogsnout Brute",id=90104,zone=2,spell=8599},
}

local DUNGEONS={
	{name="Hollowdeep Mines",id=9001,maxPlayers=5,bosses={
		{id=9101,name="Grimtooth Overseer"},{id=9102,name="Rustjaw"}}},
	{name="Thornspire Keep",id=9002,maxPlayers=5,bosses={
		{id=9103,name="Lady Veyra"},{id=9104,name="Warden Hask"}}},
}
local RAID={name="Emberforge Depths",id=9003,maxPlayers=40,boss={id=9105,name="Cindermaw"}}
local BATTLEGROUND={name="Glimmerfield Gulch",id=9004,maxPlayers=10}
local ARENA={name="Ruinmoor Pit",id=9005,maxPlayers=4}

local ENVIRONMENT={"Falling","Drowning","Fatigue","Lava"}

local PLAN={
	"pve","pve","env","pvp","pve",{"dun",1,1},{"dun",1,1},{"dun",1,2},"pve","unknown",
	"pve","pvp",{"dun",1,0},{"dun",1,2},"env","pve","bg","pve","target","pvp",
	{"dun",2,1},{"dun",2,1},{"dun",2,2},"pve","raid","raid","env","pve","arena","pve",
	"pvp","raid","typed","pve","bg","env","pve","arena","pvp","pve",
}

local HOW={"corpse","spirit-healer","resurrected","self"}

local BUILDS={
	{spec=265,specName="Affliction",builds={
		{string="BkEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALocA",loadout="Leveling"},
		{string="BkEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALocB",loadout="Dungeon Drain"}}},
	{spec=64,specName="Frost",builds={
		{string="BgEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMagA",loadout="Frost AoE"},
		{string="BgEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAMagB",loadout="Raid Night"}}},
	{spec=257,specName="Holy",builds={
		{string="BoEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPriA",loadout="Healing"},
		{string="BoEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPriB",loadout="Solo Shadow"}}},
}

local CLASS_IDS={WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,DEATHKNIGHT=6,SHAMAN=7,
	MAGE=8,WARLOCK=9,MONK=10,DRUID=11,DEMONHUNTER=12,EVOKER=13}

local function clientSpec(classToken)
	local ok,id,name=pcall(A.classSpec,CLASS_IDS[classToken],1)
	if ok and A.readable(id)and type(id)=="number"and id~=0 and A.readable(name)and type(name)=="string"and name~=""then
		return id,name
	end
	return nil
end

local function buildFor(i,ci,spec)
	if i%10==5 then
		return nil
	elseif i%10==7 then
		return{reason="secret"}
	end
	local held=BUILDS[ci]
	local b=held.builds[i%3==0 and 2 or 1]
	return{string=b.string,loadout=i%4~=1 and b.loadout or nil,spec=spec.id,
		specName=spec.name,pvp={}}
end

local SPELL_SCHOOL={[6603]=1,[9532]=8,[8599]=1,[133]=4,[19428]=4}

local function round2(n)
	return math.floor(n*100+0.5)/100
end

local function hit(source,spellId,amount,age)
	local swing=spellId==6603
	return{event=swing and"SWING_DAMAGE"or"SPELL_DAMAGE",kind=source.kind,name=source.name,
		creatureID=source.creatureID,spellId=not swing and spellId or nil,school=SPELL_SCHOOL[spellId],
		amount=amount,age=age}
end

local function recapFor(i,rec,kind)
	local name=type(kind)=="table"and kind[1]or kind
	local pvpish=name=="pvp"or name=="bg"or name=="arena"
	rec.nearby={creatures=pvpish and i%3 or 1+i%7,players=pvpish and 1+i%2 or 0,
		unreadable=i%13==0 and 1 or 0}
	local k=rec.killer
	if type(k)~="table"or k.from~="recap"then
		rec.why=rec.why or{}
		rec.why.damage="empty"
		return
	end
	local maxHealth=400+rec.level*20
	if k.kind=="environment"then
		rec.recap={{event="ENVIRONMENTAL_DAMAGE",kind="environment",amount=k.amount,age=0}}
		rec.damage={total=k.amount,seconds=0,events=1,maxHealth=maxHealth}
		return
	end
	local sources={k}
	if i%3==0 then
		sources[2]=pvpish and{kind="player",name=NAMES[4+i%20]}
			or{kind="creature",name=CREATURES[1+i%#CREATURES].name,creatureID=CREATURES[1+i%#CREATURES].id}
	end
	if i%7==0 then
		sources[#sources+1]={kind="player",name=NAMES[5+i%20]}
	end
	local step=0.3+(i%5)*0.1
	local recap,total,partial={},0,nil
	for n=1,10 do
		local source=sources[1+(n-1)%#sources]
		local amount=n==1 and k.amount or 40+(i*7+n*13)%150
		local spell=n==1 and k.spellId or(source.kind=="player"and 133 or 6603)
		local e=hit(source,spell,amount,round2((n-1)*step))
		if i%9==0 and n==4 then
			e.kind,e.name,e.creatureID=nil,nil,nil
		end
		if i%11==0 and n==1 then
			e.amount,partial=nil,true
		end
		total=total+(e.amount or 0)
		recap[n]=e
	end
	rec.recap=recap
	rec.damage={total=total,seconds=recap[10].age,events=i%6==0 and 12 or 10,maxHealth=maxHealth,
		partial=partial}
	rec.attackers=#sources
	rec.attackersHidden=i%9==0 and 1 or nil
end

local KILLER_CLASSES={"ROGUE","MAGE","HUNTER","WARLOCK","PALADIN","DRUID","SHAMAN","WARRIOR","PRIEST"}

local function playerKiller(roll)
	local n=3+roll(#NAMES-3)
	return{from="recap",read="death",kind="player",name=NAMES[n],
		class=KILLER_CLASSES[1+n%#KILLER_CLASSES],spellId=133,amount=400+roll(900),overkill=roll(200)}
end

local function creatureKiller(roll,c)
	return{from="recap",read="death",kind="creature",name=c.name,creatureID=c.id,
		spellId=c.spell,amount=150+roll(450),overkill=roll(120)}
end

local function place(roll,rec,zoneIndex)
	local z=ZONES[zoneIndex]
	rec.mapID,rec.zone,rec.subzone=z.mapID[A.clientFlavor()],z.zone,z.subzones[roll(#z.subzones)]
	rec.x=(1000+roll(8000))/10000
	rec.y=(1000+roll(8000))/10000
	rec.instanceType="none"
end

local function inside(rec,itype,inst,boss,seconds)
	rec.zone,rec.instanceType=inst.name,itype
	rec.instance={name=inst.name,id=inst.id,difficulty=1,maxPlayers=inst.maxPlayers}
	if boss then
		rec.encounter={id=boss.id,name=boss.name,difficulty=1,seconds=seconds}
	end
	rec.why={x="none"}
end

local function fill(roll,rec,kind)
	local name=type(kind)=="table"and kind[1]or kind
	if name=="pve"or name=="target"then
		local c=CREATURES[roll(#CREATURES)]
		rec.killer=creatureKiller(roll,c)
		place(roll,rec,c.zone)
		if name=="target"then
			rec.killer={from="target",kind="creature",name=c.name,creatureID=c.id,
				level=rec.level+1,classification="elite"}
			rec.why={recap="empty"}
		end
	elseif name=="pvp"then
		rec.killer=playerKiller(roll)
		place(roll,rec,roll(#ZONES))
		rec.pvp=true
	elseif name=="env"then
		rec.killer={from="recap",read="death",kind="environment",environment=ENVIRONMENT[roll(#ENVIRONMENT)],
			amount=300+roll(700)}
		place(roll,rec,2)
	elseif name=="dun"then
		local inst=DUNGEONS[kind[2]]
		inside(rec,"party",inst,inst.bosses[kind[3]],20+roll(160))
		local c=CREATURES[roll(#CREATURES)]
		rec.killer={from="recap",read="death",kind="creature",creatureID=91000+kind[3],
			name=kind[3]>0 and inst.bosses[kind[3]].name or(inst.name.." Sentry"),
			spellId=c.spell,amount=500+roll(900),overkill=roll(300)}
		rec.group=5
	elseif name=="raid"then
		inside(rec,"raid",RAID,RAID.boss,60+roll(240))
		rec.killer={from="recap",read="death",kind="creature",creatureID=91105,
			name=RAID.boss.name,spellId=19428,amount=2000+roll(3000),overkill=roll(900)}
		rec.group=40
	elseif name=="bg"then
		inside(rec,"pvp",BATTLEGROUND)
		rec.killer=playerKiller(roll)
		rec.group=10
	elseif name=="arena"then
		inside(rec,"arena",ARENA)
		rec.killer=playerKiller(roll)
		rec.group=2
	else
		rec.why={recap="empty",killer="none"}
		place(roll,rec,1)
		if name=="typed"then
			rec.manual={killer="Shade of the Mire",edits=1,firstAt=rec.at+600,lastAt=rec.at+600}
		end
	end
end

local function authorChar()
	local held=A.authorCharacter()
	if not held then
		return nil
	end
	return held.name:match("^(%S+)"),held.name:match("^%S+%s+(.+)$"),held.class
end

local function planDeaths()
	local roll=sequence(SEED)
	local deaths,chars={},{}
	local level,played,specs={},{},{}
	local authorName,authorSurname,authorClass=authorChar()
	local surnames=A.surnameClient()
	for i,c in ipairs(CHARS)do
		level[i],played[i]=c.level,3600*(20+i*15)
		local own=c.author and authorName~=nil
		local surname=c.surname
		if own then
			surname=authorSurname
		end
		if not surnames then
			surname=nil
		end
		chars[c.guid]={name=own and authorName or NAMES[i],class=own and authorClass or c.class,race=c.race,
			faction=c.faction,surname=surname,playedFirst=played[i]}
		local specID,specName=clientSpec(chars[c.guid].class)
		specs[i]={id=specID or BUILDS[i].spec,name=specName or BUILDS[i].specName}
	end
	for i,kind in ipairs(PLAN)do
		local ci=roll(#CHARS)
		local c=CHARS[ci]
		if roll(3)==1 then
			level[ci]=level[ci]+1
		end
		played[ci]=played[ci]+1200+roll(7200)
		local rec={
			id=i,fixture=true,guard="canaccessvalue",
			at=START+math.floor((i-1)*SPAN/#PLAN)+roll(3600),
			char=c.guid,level=level[ci],played=played[ci],session=300+roll(7000),
			combat=true,group=0,
			durability={current=600+roll(380),max=1000},
		}
		fill(roll,rec,kind)
		recapFor(i,rec,kind)
		rec.build=buildFor(i,ci,specs[ci])
		if rec.group==0 and i%5==0 then
			rec.group=2+(i/5)%4
		end
		local env=rec.killer and rec.killer.environment
		rec.falling,rec.swimming=env=="Falling",env=="Drowning"
		rec.mounted,rec.flying=kind=="pve"and i%4==0,false
		local how=HOW[roll(#HOW)]
		rec.after={how=how,seconds=15+roll(285),sickness=how=="spirit-healer",
			durability={current=math.floor(rec.durability.current*0.9),max=1000}}
		deaths[i]=rec
	end
	for i,c in ipairs(CHARS)do
		chars[c.guid].playedLast=played[i]+3600
	end
	return deaths,chars
end

local function moveBack(block,key,seconds)
	if block[key]then
		block[key]=block[key]-seconds
	end
end

function A.fixtureDeaths(n)
	local base,chars=planDeaths()
	n=n or#base
	if n<=#base then
		return base,chars
	end
	local gain,runs={},math.floor((n-1)/#base)
	for guid,c in pairs(chars)do
		gain[guid]=c.playedLast-c.playedFirst
		c.playedLast=c.playedLast+runs*gain[guid]
	end
	local deaths={}
	for id=1,n do
		local back=n-id
		local run=math.floor(back/#base)
		local rec=A.deepCopy(base[#base-back%#base])
		rec.id=id
		rec.played=rec.played+(runs-run)*gain[rec.char]
		moveBack(rec,"at",run*SPAN)
		if rec.manual then
			moveBack(rec.manual,"firstAt",run*SPAN)
			moveBack(rec.manual,"lastAt",run*SPAN)
		end
		deaths[id]=rec
	end
	return deaths,chars
end

A.FIXTURE_MIN,A.FIXTURE_MAX=#PLAN,5000

function A.fillFixture(n)
	local box=A.sandbox
	if not box then
		return nil,"no-sandbox"
	end
	box.deaths,box.chars=A.fixtureDeaths(n)
	box.nextId=#box.deaths
	A.trace("sandbox",{state="fixture",n=#box.deaths},"data")
	A.storeReplaced()
	return#box.deaths
end

function A.clearFixture()
	local box=A.sandbox
	if not box then
		return nil,"no-sandbox"
	end
	local n=#box.deaths
	box.deaths,box.chars={},{}
	A.trace("sandbox",{state="fixture-clear",n=n},"data")
	A.storeReplaced()
	return n
end
