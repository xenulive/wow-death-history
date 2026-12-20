-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local REASON_SECRET="secret"
local REASON_NO_CONFIG="no-config"
local REASON_ERROR="error"

local UNNAMED="No loadout name"
A.UNNAMED_BUILD=UNNAMED

local function index(tbl,key)
	return tbl[key]
end

local function ask(fn,...)
	if type(fn)~="function"then
		return"absent"
	end
	local ok,value=pcall(fn,...)
	if not ok then
		return"threw"
	end
	if type(value)=="nil"then
		return"absent"
	end
	if not A.readable(value)then
		return"secret"
	end
	return"read",value
end

local function activeSpecID()
	local info=C_SpecializationInfo
	if type(info)~="table"then
		return nil
	end
	local got,specIndex=ask(info.GetSpecialization)
	if got~="read"or type(specIndex)~="number"or type(info.GetSpecializationInfo)~="function"then
		return nil
	end
	local ok,specID,specName=pcall(info.GetSpecializationInfo,specIndex)
	if not ok or not A.readable(specID)or type(specID)~="number"then
		return nil
	end
	local named=A.readable(specName)and type(specName)=="string"and specName~=""
	return specID,named and specName or nil
end

local function pvpTalentIDs()
	local info=C_SpecializationInfo
	local got,ids=ask(type(info)=="table"and info.GetAllSelectedPvpTalentIDs or nil)
	if got~="read"or type(ids)~="table"then
		return{}
	end
	if canaccesstable then
		local queried,accessible=pcall(canaccesstable,ids)
		if not(queried and accessible==true)then
			return{}
		end
	end
	local sized,n=pcall(function()return#ids end)
	if not sized or type(n)~="number"then
		return{}
	end
	local out={}
	for i=1,n do
		local indexed,id=pcall(index,ids,i)
		if indexed and A.readable(id)and type(id)=="number"then
			out[#out+1]=id
		end
	end
	return out
end

local function notRead(reason)
	return{reason=reason},{state=reason}
end

function A.readTalents()
	local talents,traits=C_ClassTalents,C_Traits
	if type(talents)~="table"or type(traits)~="table"then
		return notRead(REASON_NO_CONFIG)
	end
	local got,configID=ask(talents.GetActiveConfigID)
	if got=="threw"then
		return notRead(REASON_ERROR)
	end
	if got=="secret"then
		return notRead(REASON_SECRET)
	end
	if got~="read"or type(configID)~="number"then
		return notRead(REASON_NO_CONFIG)
	end

	local gotString,text=ask(traits.GenerateImportString,configID)
	if gotString=="threw"then
		return notRead(REASON_ERROR)
	end
	if gotString=="secret"then
		return notRead(REASON_SECRET)
	end
	if gotString~="read"or type(text)~="string"or text==""then
		return notRead(REASON_NO_CONFIG)
	end

	local block={string=text}

	local specID,specName=activeSpecID()
	block.spec,block.specName=specID,specName
	if specID~=nil then
		local gotSaved,savedID=ask(talents.GetLastSelectedSavedConfigID,specID)
		if gotSaved=="read"and type(savedID)=="number"then
			local gotInfo,info=ask(traits.GetConfigInfo,savedID)
			if gotInfo=="read"and type(info)=="table"then
				local gotName,name=ask(index,info,"name")
				if gotName=="read"and type(name)=="string"and name~=""then
					block.loadout=name
				end
			end
		end
	end

	local gotHero,hero=ask(talents.GetActiveHeroTalentSpec)
	if gotHero=="read"and type(hero)=="number"then
		block.hero=hero
		local gotTree,tree=ask(traits.GetSubTreeInfo,configID,hero)
		if gotTree=="read"and type(tree)=="table"then
			local gotName,name=ask(index,tree,"name")
			if gotName=="read"and type(name)=="string"and name~=""then
				block.heroName=name
			end
		end
	end

	block.pvp=pvpTalentIDs()

	return block,{state="read",pvpTalents=#block.pvp,loadoutRead=block.loadout~=nil,
		heroRead=block.hero~=nil}
end

local function readBlock(record)
	local block=type(record)=="table"and record.build or nil
	if type(block)=="table"and type(block.string)=="string"and block.string~=""then
		return block
	end
	return nil
end

local function ownSpec(record)
	local block=readBlock(record)
	local db=A.db()
	local chars=db and type(db.chars)=="table"and db.chars or nil
	local char=chars and type(record.char)=="string"and chars[record.char]or nil
	local classToken=type(char)=="table"and A.str(char.class)or nil
	if not block then
		return nil,classToken,nil
	end
	return A.num(block.spec),classToken,A.str(block.specName)
end

function A.talentsLabel(record)
	local block=readBlock(record)
	if not block then
		return nil,nil
	end
	local unnamed=type(block.loadout)~="string"
	local parts={unnamed and UNNAMED or block.loadout}
	if type(block.heroName)=="string"then
		parts[#parts+1]=block.heroName
	end
	return table.concat(parts,", "),unnamed
end

function A.pvpTalentInfo(id)
	if type(GetPvpTalentInfoByID)~="function"or type(id)~="number"then
		return nil,nil
	end
	local ok,_,name,icon=pcall(GetPvpTalentInfoByID,id)
	if not ok then
		return nil,nil
	end
	local named=A.readable(name)and type(name)=="string"
	local drawn=A.readable(icon)and(type(icon)=="number"or type(icon)=="string")
	return named and name or nil,drawn and icon or nil
end

function A.talentsLine(record)
	local block=type(record)=="table"and record.build or nil
	if type(block)~="table"then
		return nil
	end
	if not readBlock(record)then
		return("not read (%s)"):format(tostring(block.reason or"unknown"))
	end
	local line=A.talentsLabel(record)
	local names={}
	for _,id in ipairs(type(block.pvp)=="table"and block.pvp or{})do
		local name=A.pvpTalentInfo(id)
		names[#names+1]=name or("talent "..tostring(id))
	end
	if#names>0 then
		line=line.."; PvP talents "..table.concat(names,", ")
	end
	return line
end

function A.talentsString(record)
	local block=readBlock(record)
	return block and block.string or nil
end

function A.buildDigest(text)
	if type(text)~="string"then
		return nil
	end
	local hash=5381
	for i=1,#text do
		hash=(hash*33+text:byte(i))%4294967296
	end
	return A.hex8(hash)
end

local function byDeaths(a,b)
	if a.deaths~=b.deaths then
		return a.deaths>b.deaths
	end
	if a.newestID~=b.newestID then
		return a.newestID>b.newestID
	end
	return a.key<b.key
end

function A.buildTally(records)
	local rows,order={},{}
	local considered,before,unread=0,0,0
	local specs,specCount={},0
	for _,record in ipairs(records or{})do
		if type(record)=="table"and record.simulated~=true then
			considered=considered+1
			local block=record.build
			if type(block)~="table"then
				before=before+1
			elseif not readBlock(record)then
				unread=unread+1
			else
				local spec,classToken,specName=ownSpec(record)
				local specKey=(spec and tostring(spec)or"").."/"..tostring(classToken or"")
				local key=specKey.."/"..A.buildDigest(block.string)
				local row=rows[key]
				if not row then
					row={key=key,spec=spec,classToken=classToken,deaths=0}
					rows[key]=row
					order[#order+1]=row
					if not specs[specKey]then
						specs[specKey]=true
						specCount=specCount+1
					end
				end
				row.deaths=row.deaths+1
				local stamp=A.num(record.at)or 0
				local id=A.num(record.id)or 0
				local loadout=type(block.loadout)=="string"and block.loadout~=""and block.loadout or nil
				if loadout and(row.named==nil or stamp>row.named or(stamp==row.named and id>row.namedID))then
					row.named,row.namedID,row.loadout=stamp,id,loadout
				end
				if row.newest==nil or stamp>row.newest or(stamp==row.newest and id>row.newestID)then
					row.newest,row.newestID=stamp,id
					row.heroName=type(block.heroName)=="string"and block.heroName or nil
					row.specName=specName or row.specName
				end
			end
		end
	end
	table.sort(order,byDeaths)
	return order,considered,before,unread,specCount
end

local function classWord(token)
	return token:sub(1,1)..token:sub(2):lower()
end

function A.buildRowNames(order,mixed)
	local names,numbers,plain={},{},{}
	local seen,numbered={},0
	for i=1,#order do
		local row=order[i]
		local loadout=row.loadout or UNNAMED
		local class=row.classToken and classWord(row.classToken)or nil
		local specText=row.specName and(class and class~=row.specName and(row.specName.." "..class)
			or row.specName)or nil
		local same=table.concat({loadout,row.heroName or"",mixed and specText or""},"\n")
		seen[same]=(seen[same]or 0)+1
		local number=seen[same]>1 and seen[same]or nil
		if number then
			loadout=("%s %d"):format(loadout,number)
			numbered=numbered+1
		end
		local name=loadout
		if row.heroName then
			name=("%s, %s"):format(name,row.heroName)
		end
		plain[i]=name
		if mixed and specText then
			name=("%s (%s)"):format(name,specText)
		end
		names[i],numbers[i]=name,number
	end
	return names,numbers,numbered,plain
end

function A.buildsNote(before,unread)
	local notes={}
	if(before or 0)>0 then
		notes[#notes+1]=("%d %s from before builds were saved"):format(before,
			before==1 and"death"or"deaths")
	end
	if(unread or 0)>0 then
		notes[#notes+1]=("%d %s whose build did not read"):format(unread,unread==1 and"death"or"deaths")
	end
	return#notes>0 and table.concat(notes,", ")or nil
end
