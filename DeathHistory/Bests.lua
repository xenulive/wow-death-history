-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local BESTS={
	{key="stretch",text=function(s)return A.span(s).." played without dying"end},
	{key="corpse",text=function(s)return"fastest corpse run "..A.span(s)end},
}

local NEW_BEST_FLOOR=5

local MILESTONE_COUNTS={[10]=true,[25]=true,[50]=true}

local TOP_KILLER_FLOOR=3

local function beats(key,value,held)
	if held==nil then
		return true
	end
	if key=="corpse"then
		return value<held
	end
	return value>held
end

local function roundCount(count)
	return MILESTONE_COUNTS[count]==true or(count>=100 and count%100==0)
end

local function byTime(a,b)
	if a.at~=b.at then
		return a.at<b.at
	end
	return a.id<b.id
end

local function corpseRun(rec)
	local after=rec.after
	if type(after)~="table"or after.how~="corpse"then
		return nil
	end
	return A.num(after.seconds)
end

local function stretches(records)
	local chain={}
	for _,rec in ipairs(records)do
		local at=A.num(rec.at)
		if at then
			chain[#chain+1]={rec=rec,at=at,id=A.num(rec.id)or 0,played=A.num(rec.played)}
		end
	end
	table.sort(chain,byTime)
	local out={}
	for i=2,#chain do
		local a,b=chain[i-1].played,chain[i].played
		if a and b and b>=a then
			out[chain[i].rec]=b-a
		end
	end
	return out
end

local function countKiller(killers,rec)
	local key=A.killerKey(rec.killer)
	if not key then
		return
	end
	local id=A.num(rec.id)or 0
	local g=killers[key]
	if not g then
		killers[key]={key=key,count=1,id=id,rec=rec}
		return
	end
	g.count=g.count+1
	if id>g.id then
		g.id,g.rec,g.name=id,rec,nil
	end
end

local function named(g)
	g.name=g.name or A.killerLabel(g.rec,true)
	return g
end

local function topKiller(killers)
	local top
	for _,g in pairs(killers)do
		if top==nil or g.count>top.count
			or(g.count==top.count and A.rankedBefore(named(g),named(top)))then
			top=g
		end
	end
	return top and named(top)or nil
end

function A.topKillers(records,rec)
	local killers={}
	for _,other in ipairs(records)do
		countKiller(killers,other)
	end
	local top=topKiller(killers)
	local before=top and{key=top.key,name=top.name,count=top.count}or nil
	countKiller(killers,rec)
	return before,topKiller(killers)
end

function A.newBests(rec,db)
	local char=type(rec)=="table"and rec.simulated~=true and A.str(rec.char)or nil
	db=db or A.db()
	if not char or not(db and type(db.deaths)=="table")then
		return{},{},0,"unranked"
	end
	local id=A.num(rec.id)or 0
	local earlier={}
	for _,other in ipairs(db.deaths)do
		if type(other)=="table"and other.simulated~=true and A.str(other.char)==char
			and(A.num(other.id)or 0)<id then
			earlier[#earlier+1]=other
		end
	end
	local with={rec}
	for i,other in ipairs(earlier)do
		with[i+1]=other
	end

	local set={}
	if#earlier>=NEW_BEST_FLOOR then
		local gaps=stretches(with)
		local mine={stretch=gaps[rec],corpse=corpseRun(rec)}
		local held={}
		for _,other in ipairs(earlier)do
			local figures={stretch=gaps[other],corpse=corpseRun(other)}
			for _,best in ipairs(BESTS)do
				local value=figures[best.key]
				if value~=nil and beats(best.key,value,held[best.key])then
					held[best.key]=value
				end
			end
		end
		for _,best in ipairs(BESTS)do
			local value=mine[best.key]
			if value~=nil and held[best.key]~=nil and beats(best.key,value,held[best.key])then
				set[#set+1]={key=best.key,text=best.text(value)}
			end
		end
	end

	local milestones={}
	local count=#earlier+1
	if roundCount(count)then
		milestones[#milestones+1]={key="count:"..count,
			text=("your %s death on this character"):format(A.ordinal(count))}
	end
	local key=A.killerKey(rec.killer)
	if key then
		local before,after=A.topKillers(earlier,rec)
		if after and after.key==key and(before==nil or before.key~=key)and after.count>=TOP_KILLER_FLOOR then
			milestones[#milestones+1]={key="topKiller",text=tostring(after.name).." is now your top killer"}
		end
	end

	local state="none"
	if#set>0 or#milestones>0 then
		state="set"
	elseif#earlier<NEW_BEST_FLOOR then
		state="early"
	end
	return set,milestones,#earlier,state
end

local function clause(opening,list)
	if#list==0 then
		return nil
	end
	local parts={}
	for i,item in ipairs(list)do
		parts[i]=item.text
	end
	return opening..table.concat(parts,", ")
end

function A.bestsLine(rec,db)
	local set,milestones,earlier,state=A.newBests(rec,db)
	local bestLine,milestoneLine=clause("new best: ",set),clause("milestone: ",milestones)
	local keys={}
	for _,list in ipairs({set,milestones})do
		for _,item in ipairs(list)do
			keys[#keys+1]=item.key
		end
	end
	local line=bestLine and milestoneLine and(bestLine.."; "..milestoneLine)or bestLine or milestoneLine
	if line then
		local link=A.deathLinkLine(rec)
		if link then
			line=line.." "..link
		end
	end
	return line,earlier,state,#keys>0 and table.concat(keys,",")or nil
end

function A.announceBests(rec)
	local line,earlier,state,keys=A.bestsLine(rec,A.savedDB())
	local shown=nil
	if line then
		shown=A.setting("bestsLine")==true
	end
	A.trace("bests",{id=rec.id,state=state,earlier=earlier,set=keys,shown=shown})
	if shown then
		A.say(line)
	end
	if line then
		A.playCue("newBest")
	end
end
