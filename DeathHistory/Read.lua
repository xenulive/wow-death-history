-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local function index(tbl,key)
	return tbl[key]
end

function A.field(tbl,key)
	if type(tbl)~="table"then
		return nil
	end
	local ok,v=pcall(index,tbl,key)
	if ok then
		return v
	end
	return nil
end

function A.guard()
	if type(canaccessvalue)=="function"then
		return"canaccessvalue"
	end
	if type(issecretvalue)=="function"then
		return"issecretvalue"
	end
	return"none"
end

function A.readable(value)
	if type(value)=="nil"then
		return true
	end
	local guard=A.guard()
	if guard=="canaccessvalue"then
		local ok,res=pcall(canaccessvalue,value)
		return ok and res==true
	end
	if guard=="issecretvalue"then
		local ok,res=pcall(issecretvalue,value)
		return ok and res==false
	end
	return true
end

function A.guarded(value)
	if A.readable(value)then
		return value
	end
	return nil,"secret"
end

local function settle(ok,res)
	if not ok then
		return nil,"threw"
	end
	if type(res)=="nil"then
		return nil,"none"
	end
	return A.guarded(res)
end

function A.ask(fn,...)
	if type(fn)~="function"then
		return nil,"absent"
	end
	local ok,res=pcall(fn,...)
	return settle(ok,res)
end

function A.askSecond(fn,...)
	if type(fn)~="function"then
		return nil,"absent"
	end
	local ok,_,res=pcall(fn,...)
	return settle(ok,res)
end

function A.put(rec,key,value,why)
	if type(value)~="nil"then
		rec[key]=value
	elseif why then
		rec.why=rec.why or{}
		rec.why[key]=why
	end
end

local function num(v)
	if type(v)=="number"and A.readable(v)and v==v then
		return v
	end
	return nil
end
A.num=num

local function str(v)
	if type(v)=="string"and A.readable(v)and v~=""then
		return v
	end
	return nil
end
A.str=str

local function round4(n)
	return math.floor(n*10000+0.5)/10000
end

function A.where(rec)
	local map=type(C_Map)=="table"and C_Map or nil
	local mapID,why=A.ask(map and map.GetBestMapForUnit,"player")
	mapID=num(mapID)
	A.put(rec,"mapID",mapID,why or(mapID==nil and"none"or nil))
	if mapID then
		local pos,pwhy=A.ask(map and map.GetPlayerMapPosition,mapID,"player")
		local x,y=num(A.field(pos,"x")),num(A.field(pos,"y"))
		if x and y then
			rec.x,rec.y=round4(x),round4(y)
		else
			pwhy=pwhy or(type(pos)=="table"and"secret"or"none")
			A.put(rec,"x",nil,pwhy)
			A.put(rec,"y",nil,pwhy)
		end
	end
	local zone,zwhy=A.ask(GetRealZoneText)
	A.put(rec,"zone",str(zone),zwhy or(str(zone)==nil and"none"or nil))
	local subzone=str((A.ask(GetSubZoneText)))
	A.put(rec,"subzone",subzone)

	if type(GetInstanceInfo)~="function"then
		A.put(rec,"instanceType",nil,"absent")
		return
	end
	local ok,name,instanceType,difficultyID,_,maxPlayers,_,_,instanceID=pcall(GetInstanceInfo)
	if not ok then
		A.put(rec,"instanceType",nil,"threw")
		return
	end
	local itype=str(instanceType)
	if itype then
		rec.instanceType=itype
	else
		A.put(rec,"instanceType",nil,A.readable(instanceType)and"none"or"secret")
	end
	if itype and itype~="none"then
		rec.instance={
			name=str(name),
			id=num(instanceID),
			difficulty=num(difficultyID),
			maxPlayers=num(maxPlayers),
		}
	end
end

local function rule(api,enum,name)
	local value=num(A.field(enum,name))
	if not value then
		return nil
	end
	local active=A.ask(api,value)
	if type(active)=="boolean"then
		return active
	end
	return nil
end

function A.ruleset()
	local api=type(C_GameRules)=="table"and C_GameRules.IsGameRuleActive or nil
	local enum=type(Enum)=="table"and Enum.GameRule or nil
	if type(api)~="function"or type(enum)~="table"then
		return nil,"absent"
	end
	local hardcore,pvp,rp=rule(api,enum,"HardcoreRuleset"),rule(api,enum,"PvPRuleset"),rule(api,enum,"RPRuleset")
	if hardcore then
		return"hardcore"
	end
	if pvp==nil or rp==nil then
		return nil,"none"
	end
	if pvp and rp then
		return"rppvp"
	end
	return pvp and"pvp"or rp and"rp"or"normal"
end

function A.surnameClient()
	return A.clientFlavor()=="forever"
end

function A.nameChar(chars,guid)
	local c=type(chars[guid])=="table"and chars[guid]or{}
	c.name=str((A.ask(UnitName,"player")))or c.name
	if A.surnameClient()then
		c.surname=str((A.askSecond(UnitName,"player")))or c.surname
	end
	c.realm=nil
	c.class=str((A.askSecond(UnitClass,"player")))or c.class
	c.race=str((A.askSecond(UnitRace,"player")))or c.race
	local faction=str((A.ask(UnitFactionGroup,"player")))
	if faction=="Alliance"or faction=="Horde"then
		c.faction=faction
	end
	chars[guid]=c
	return c
end

function A.charName(c)
	local name=type(c)=="table"and str(c.name)or nil
	local surname=name and str(c.surname)
	return surname and(name.." "..surname)or name
end

function A.who(rec,chars)
	local guid,gwhy=A.ask(UnitGUID,"player")
	guid=str(guid)
	A.put(rec,"char",guid,gwhy or(guid==nil and"none"or nil))
	if guid and type(chars)=="table"then
		A.nameChar(chars,guid)
	end
	local level,lwhy=A.ask(UnitLevel,"player")
	A.put(rec,"level",num(level),lwhy)
	local xp,xwhy=A.ask(UnitXP,"player")
	A.put(rec,"xp",num(xp),xwhy)
	local xpMax,mwhy=A.ask(UnitXPMax,"player")
	A.put(rec,"xpMax",num(xpMax),mwhy)
	local rested,rwhy=A.ask(GetXPExhaustion)
	if rwhy=="none"then
		rested,rwhy=0,nil
	end
	A.put(rec,"rested",num(rested),rwhy)
	local guild,guwhy=A.ask(IsInGuild)
	A.put(rec,"guild",type(guild)=="boolean"and guild or nil,guwhy)
	A.put(rec,"ruleset",A.ruleset())
end

local function flag(rec,key,fn,...)
	local v,why=A.ask(fn,...)
	if type(v)=="boolean"then
		rec[key]=v
	else
		A.put(rec,key,nil,why or"none")
	end
end

function A.situation(rec,combatSince)
	flag(rec,"combat",UnitAffectingCombat,"player")
	if combatSince then
		rec.combatSeconds=math.floor(GetTime()-combatSince+0.5)
	end
	flag(rec,"mounted",IsMounted)
	flag(rec,"swimming",IsSwimming)
	flag(rec,"falling",IsFalling)
	flag(rec,"flying",IsFlying)
	flag(rec,"pvp",UnitIsPVP,"player")
	local group,why=A.ask(GetNumGroupMembers)
	A.put(rec,"group",num(group),why)
	local money,mwhy=A.ask(GetMoney)
	A.put(rec,"money",num(money),mwhy)
end

function A.durability()
	if type(GetInventoryItemDurability)~="function"then
		return nil,"absent"
	end
	local current,max,read=0,0,0
	for slot=1,19 do
		local ok,rc,rm=pcall(GetInventoryItemDurability,slot)
		local c,m=ok and num(rc)or nil,ok and num(rm)or nil
		if c and m then
			current,max,read=current+c,max+m,read+1
		end
	end
	if read==0 then
		return nil,"none"
	end
	return{current=current,max=max}
end

function A.equipped()
	if type(GetInventoryItemID)~="function"then
		return nil,"absent"
	end
	local out,read={},0
	for slot=1,19 do
		local ok,raw=pcall(GetInventoryItemID,"player",slot)
		local id=ok and num(raw)or nil
		if id then
			out[slot],read=id,read+1
		end
	end
	if read==0 then
		return nil,"none"
	end
	return out
end

local SICKNESS_SPELL=15007

function A.sickness()
	local api=type(C_UnitAuras)=="table"and C_UnitAuras.GetPlayerAuraBySpellID or nil
	if type(api)~="function"then
		return nil,"absent"
	end
	local ok,aura=pcall(api,SICKNESS_SPELL)
	if not ok then
		return nil,"threw"
	end
	if type(aura)=="nil"then
		return false
	end
	if A.readable(aura)then
		return true
	end
	return nil,"secret"
end

local KINDS={Player="player",Creature="creature",Pet="pet",Vehicle="vehicle",GameObject="object"}

function A.guidKind(guid)
	guid=str(guid)
	if not guid then
		return nil
	end
	local own=str((A.ask(UnitGUID,"player")))
	if own and own==guid then
		return"self"
	end
	local kind=KINDS[string.match(guid,"^(%a+)%-")or""]or"other"
	local creatureID
	if kind=="creature"or kind=="vehicle"then
		creatureID=tonumber(string.match(guid,"^%a+%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)"))
	end
	return kind,creatureID
end

function A.playerClass(guid)
	local raw,why=A.askSecond(GetPlayerInfoByGUID,guid)
	if raw==nil then
		return nil,why
	end
	local token=str(raw)
	if not token then
		return nil,"none"
	end
	if not string.match(token,"^%u+$")then
		return nil,"domain"
	end
	return token
end

local function readKillerClass(killer,guid)
	if killer.kind~="player"then
		return
	end
	local class,why=A.playerClass(guid)
	killer.class,killer.classRead=class,class and"read"or why
end

local RECAP_EVENTS=10
local RECAP_FRESH_SECONDS=5

local ENEMY_KINDS={player=true,creature=true,pet=true,vehicle=true}

local function round2(n)
	return math.floor(n*100+0.5)/100
end

local function recapEvent(e)
	local out={}
	local event=str(A.field(e,"event"))
	out.event=event
	local guid=A.field(e,"sourceGUID")
	local kind,creatureID=A.guidKind(guid)
	out.hidden=type(guid)~="nil"and not A.readable(guid)
	if event=="ENVIRONMENTAL_DAMAGE"then
		kind="environment"
		out.environment=str(A.field(e,"environmentalType"))
	end
	out.kind,out.creatureID=kind,creatureID
	out.name=str(A.field(e,"sourceName"))
	out.spellId=num(A.field(e,"spellId"))
	out.amount=num(A.field(e,"amount"))
	out.overkill=num(A.field(e,"overkill"))
	out.school=num(A.field(e,"school"))
	local stamp=num(A.field(e,"timestamp"))
	local now=type(time)=="function"and num(time())or nil
	if stamp and now then
		out.age=round2(now-stamp)
	end
	return out,kind and str(guid)or nil
end

local function damageOf(list,guids,held)
	local damage,total,read={events=held},0,0
	local seen,attackers,hidden={},0,0
	for i,e in ipairs(list)do
		if e.amount then
			total,read=total+e.amount,read+1
		else
			damage.partial=true
		end
		if e.hidden then
			hidden=hidden+1
		elseif ENEMY_KINDS[e.kind]and guids[i]and not seen[guids[i]]then
			seen[guids[i]],attackers=true,attackers+1
		end
	end
	if read>0 then
		damage.total=total
	end
	local newest,oldest=list[1].age,list[#list].age
	if newest and oldest then
		damage.seconds=round2(oldest-newest)
	end
	return damage,attackers>0 and attackers or nil,hidden>0 and hidden or nil
end

function A.readRecap()
	local dr=type(C_DeathRecap)=="table"and C_DeathRecap or nil
	if not dr or type(dr.GetRecapEvents)~="function"then
		return nil,"absent"
	end
	local ok,events=pcall(dr.GetRecapEvents)
	if not ok then
		return nil,"threw"
	end
	if type(events)~="table"or not A.readable(events)then
		return nil,type(events)=="nil"and"empty"or"secret"
	end
	local lok,n=pcall(function()return#events end)
	if not lok or type(n)~="number"then
		return nil,"secret"
	end
	if n==0 then
		return nil,"empty"
	end
	local list,guids={},{}
	for i=1,math.min(n,RECAP_EVENTS)do
		list[i],guids[i]=recapEvent(A.field(events,i))
	end
	local first=list[1]
	if first.age==nil or math.abs(first.age)>RECAP_FRESH_SECONDS then
		return nil,"stale"
	end
	local recap={}
	for i,e in ipairs(list)do
		recap[i]={event=e.event,kind=e.kind,name=e.name,creatureID=e.creatureID,amount=e.amount,
			overkill=e.overkill,school=e.school,spellId=e.spellId,age=e.age}
	end
	local reading={recap=recap}
	reading.damage,reading.attackers,reading.attackersHidden=damageOf(list,guids,n)
	if first.kind==nil then
		return nil,first.hidden and"secret"or"none",reading
	end
	local killer={
		from="recap",
		kind=first.kind,
		name=first.name,
		creatureID=first.creatureID,
		spellId=first.spellId,
		amount=first.amount,
		overkill=first.overkill,
		environment=first.environment,
	}
	readKillerClass(killer,guids[1])
	return killer,nil,reading
end

function A.targetKiller()
	local exists=A.ask(UnitExists,"target")
	if exists~=true then
		return nil
	end
	local guid=A.ask(UnitGUID,"target")
	local kind,creatureID=A.guidKind(guid)
	if kind==nil or kind=="self"then
		return nil
	end
	local enemy=A.ask(UnitIsEnemy,"player","target")
	local attackable=A.ask(UnitCanAttack,"player","target")
	if enemy~=true and attackable~=true then
		return nil
	end
	local killer={
		from="target",
		kind=kind,
		name=str((A.ask(UnitName,"target"))),
		creatureID=creatureID,
		level=num((A.ask(UnitLevel,"target"))),
		classification=str((A.ask(UnitClassification,"target"))),
	}
	readKillerClass(killer,guid)
	return killer
end

local function plateToken(plate)
	local token=A.field(plate,"namePlateUnitToken")
	if type(token)=="string"then
		return token
	end
	local unitFrame=A.field(plate,"UnitFrame")
	token=A.field(unitFrame,"unit")
	if type(token)=="string"then
		return token
	end
	return nil
end

function A.nearby()
	local np=type(C_NamePlate)=="table"and C_NamePlate.GetNamePlates or nil
	if type(np)~="function"then
		return nil,"absent"
	end
	local ok,plates=pcall(np)
	if not ok then
		return nil,"threw"
	end
	if type(plates)~="table"or not A.readable(plates)then
		return nil,"secret"
	end
	local lok,n=pcall(function()return#plates end)
	if not lok or type(n)~="number"then
		return nil,"secret"
	end
	local out={creatures=0,players=0,unreadable=0}
	for i=1,n do
		local token=plateToken((A.field(plates,i)))
		if not token or not A.readable(token)then
			out.unreadable=out.unreadable+1
		else
			local isPlayer=A.ask(UnitIsPlayer,token)
			local isEnemy=A.ask(UnitIsEnemy,"player",token)
			if type(isPlayer)~="boolean"or type(isEnemy)~="boolean"then
				out.unreadable=out.unreadable+1
			elseif isEnemy then
				if isPlayer then
					out.players=out.players+1
				else
					out.creatures=out.creatures+1
				end
			end
		end
	end
	return out
end

local function byOrder(a,b)
	return a.order<b.order
end

local function talentConfig()
	local si=type(C_SpecializationInfo)=="table"and C_SpecializationInfo or nil
	if si then
		local group=num((A.ask(si.GetActiveSpecGroup)))
		local id=group and num((A.ask(si.GetCombatConfigIDForSpecGroup,group)))or nil
		if id then
			return id
		end
	end
	local ct=type(C_ClassTalents)=="table"and C_ClassTalents or nil
	return ct and num((A.ask(ct.GetActiveConfigID)))or nil
end

local MAX_TREES=8

function A.talents()
	local traits=type(C_Traits)=="table"and C_Traits or nil
	if not traits or type(traits.GetConfigInfo)~="function"or type(traits.GetGroupDisplayInfoByTreeID)~="function"
		or type(traits.GetGroupCurrencyInfo)~="function"then
		return nil,"absent"
	end
	local configID=talentConfig()
	if not configID then
		return nil,"none"
	end
	local ok,config=pcall(traits.GetConfigInfo,configID)
	if not ok then
		return nil,"threw"
	end
	local treeID=num(A.field(A.field(config,"treeIDs"),1))
	if not treeID then
		return nil,"none"
	end
	local gok,groups=pcall(traits.GetGroupDisplayInfoByTreeID,treeID)
	if not gok then
		return nil,"threw"
	end
	local trees={}
	for i=1,MAX_TREES do
		local g=A.field(groups,i)
		if type(g)~="table"then
			break
		end
		local id=num(A.field(g,"groupID"))
		if id then
			trees[#trees+1]={id=id,order=num(A.field(g,"orderIndex"))or i}
		end
	end
	if#trees==0 then
		return nil,"none"
	end
	table.sort(trees,byOrder)
	local ids,slot={},{}
	for i,tree in ipairs(trees)do
		ids[i],slot[tree.id]=tree.id,i
	end
	local sok,spent=pcall(traits.GetGroupCurrencyInfo,configID,ids)
	if not sok then
		return nil,"threw"
	end
	local out={}
	for i=1,MAX_TREES do
		local info=A.field(spent,i)
		if type(info)~="table"then
			break
		end
		local id=num(A.field(info,"traitNodeGroupID"))
		local points=num(A.field(A.field(A.field(info,"currencyInfos"),1),"spent"))
		if id and slot[id]and points then
			out[slot[id]]=points
		end
	end
	for i=1,#trees do
		if out[i]==nil then
			return nil,"none"
		end
	end
	return out
end

function A.party()
	local inGroup,why=A.ask(IsInGroup)
	if inGroup==false then
		return nil
	elseif inGroup~=true then
		return nil,why or"none"
	end
	local out={}
	for i=1,4 do
		local unit="party"..i
		if A.ask(UnitExists,unit)==true then
			local name
			if type(UnitName)=="function"then
				local ok,n=pcall(UnitName,unit)
				name=ok and str(n)or nil
			end
			out[#out+1]={
				name=name,
				class=str((A.askSecond(UnitClass,unit))),
				level=num((A.ask(UnitLevel,unit))),
			}
		end
	end
	if#out==0 then
		return nil,"none"
	end
	return out
end
