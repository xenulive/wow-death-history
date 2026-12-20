-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local BOUNDS={capture=200,data=100,error=50}

local CATEGORIES={"capture","data","error"}

local ALIASES={ui="data"}

local FIELD_MAX=80

local FIELDS={
	"id","simulated","guard",
	"from","kind","class",
	"missing",
	"how","seconds",
	"op","n","held","moved","bytes","removals",
	"len","edits",
	"source","link",
	"earlier","set",
	"via",
	"state","angle","x","y",
	"lines","frame",
	"page",
	"headline",
	"peakHours",
	"width","height","rows",
	"fontRole","created","gameFaces","ownFaces",
	"records","tiles","weeks","days","quiet","firstWeek","lastWeek","dropped","undated","chars","total",
	"segments","handed","withdrawn","credits","unread","desc",
	"recordCols",
	"byCharRows","byCharMore",
	"toast","toastSeconds","toastRightClick","mapPoints","mapHeatmap","mapMarker","mapMarkerColor","tooltip","loginLine","minimap","stored","latest",
	"pinned","slot",
	"restoreArmed","resetArmed",
	"bestsLine","unitMenu","chatWindow","soundBest","soundSaved","rememberTab","rememberFilters",
	"windowScale","largeText","clock","recorded",
	"find","pages","inert","content","room",
	"fell",
	"cue","played",
	"button","action",
	"shown",
	"scale","bodySize","rowHeight","fallen",
	"theme","types","dense","asked","regions","hint","phrases",
	"constants","ceiling","generated","band","ms","share","roomArmed",
	"build","named","hero","pvp",
	"encounter","window","over1","over5","over10","over50","over100","over500","over1000",
	"drainMean","drainMax","samples","peak","session",
	"calls","between","foldUs","foldBytes","newUs","newBytes",
	"events","attackers","hidden","plates",
	"words","short",
	"spec","forSpecID","byID","walk",
	"layout","cols","cut","kept",
	"cards","scrolled","narrowed","deaths","hits","hitRows","cutCols",
	"firstNames","bossFirsts","headCut","bossRows","charRows",
	"charW",
	"fn","refusedFn","combat","word","since",
	"opened",
	"inView",
	"art","textureRead","alpha","level","levelAbove","cursorSet","tinted","gripSeat","gripX","gripY",
	"tabLabel","tabAsked","tabFloor","tabWidth","need","typePalette",
	"titleSize","titleBoxTop","titleBoxBottom","barTop","barBottom","clearAbove","clearBelow","titleMeasured",
	"titleFit","longest","anchor","check",
	"reason",
	"err",
	"rep","lastAt",
}

local tracing=false

local calls={}

local function cut(text,max)
	if#text<=max then
		return text
	end
	local i=max
	while i>0 and text:byte(i+1)and text:byte(i+1)>=0x80 and text:byte(i+1)<0xC0 do
		i=i-1
	end
	return text:sub(1,i)
end

local function scalar(value)
	local kind=type(value)
	if kind=="boolean"then
		return value
	end
	if kind=="number"then
		if value~=value then
			return nil
		end
		return value
	end
	if kind=="string"then
		return cut(value,FIELD_MAX)
	end
	return nil
end

function A.errorText(err)
	local text=tostring(err)
	text=text:gsub("^Interface[\\/]+AddOns[\\/]+","")
	text=text:gsub("[Pp]layer%-%d+%-%x+","<guid>")
	return text
end

local function rings()
	local char=A.charStore
	if type(char)~="table"then
		return nil
	end
	local log=char.debug
	if type(log)~="table"then
		log={}
		char.debug=log
	end
	for _,cat in ipairs(CATEGORIES)do
		local ring=log[cat]
		if type(ring)~="table"then
			ring={}
			log[cat]=ring
		end
		if type(ring.current)~="table"then
			ring.current={}
		end
		if ring.previous~=nil and type(ring.previous)~="table"then
			ring.previous=nil
		end
	end
	return log
end

local function same(last,entry)
	if last.ev~=entry.ev then
		return false
	end
	for _,key in ipairs(FIELDS)do
		if key~="rep"and key~="lastAt"and last[key]~=entry[key]then
			return false
		end
	end
	return true
end

local function now()
	if type(time)~="function"then
		return nil
	end
	local ok,t=pcall(time)
	return ok and type(A.num)=="function"and A.num(t)or nil
end

local function write(ev,fields,cat)
	local log=rings()
	if not log then
		return false
	end
	local entry={cat=cat,ev=tostring(ev),at=now()}
	if type(fields)=="table"then
		for _,key in ipairs(FIELDS)do
			if key~="rep"and key~="lastAt"then
				entry[key]=scalar(fields[key])
			end
		end
	end
	local ring=log[cat]
	local list=ring.current
	local last=list[#list]
	if type(last)=="table"and same(last,entry)then
		last.rep=(type(last.rep)=="number"and last.rep or 1)+1
		last.lastAt=entry.at
		return true
	end
	log.seq=(type(log.seq)=="number"and log.seq or 0)+1
	entry.seq=log.seq
	list[#list+1]=entry
	if#list>=BOUNDS[cat]then
		ring.previous=list
		ring.current={}
	end
	return true
end

function A.trace(ev,fields,cat)
	if tracing then
		return false
	end
	cat=ALIASES[cat]or cat
	cat=BOUNDS[cat]and cat or"capture"
	tracing=true
	calls[cat]=(calls[cat]or 0)+1
	local ok,res=pcall(write,ev,fields,cat)
	if not ok then
		pcall(A.drop,"debug:write",res)
		res=false
	end
	tracing=false
	return res==true
end

function A.debugCalls(cat)
	return calls[cat or"capture"]or 0
end

function A.debugEnabled()
	return type(A.charStore)=="table"
end

function A.debugIsolated(fn)
	local char=A.charStore
	local held,keptCalls=char.debug,calls
	local aside={}
	char.debug=aside
	calls={}
	local ok,a,b=pcall(fn)
	char.debug,calls=held,keptCalls
	if not ok then
		error(a,0)
	end
	return aside,a,b
end

function A.debugEntries()
	local char=A.charStore
	local log=type(char)=="table"and char.debug or nil
	local out={}
	if type(log)~="table"then
		return out
	end
	for _,cat in ipairs(CATEGORIES)do
		local ring=log[cat]
		if type(ring)=="table"then
			for _,list in ipairs({ring.previous or false,ring.current or false})do
				if type(list)=="table"then
					for _,e in ipairs(list)do
						if type(e)=="table"and type(e.seq)=="number"then
							out[#out+1]=e
						end
					end
				end
			end
		end
	end
	table.sort(out,function(a,b)return a.seq<b.seq end)
	return out
end

function A.debugLine(e)
	local parts={("#%d %s %s"):format(e.seq,tostring(e.cat),tostring(e.ev))}
	for _,key in ipairs(FIELDS)do
		local v=e[key]
		if v~=nil then
			parts[#parts+1]=key.."="..tostring(v)
		end
	end
	return table.concat(parts," ")
end

function A.debugLines(limit)
	local entries=A.debugEntries()
	local lines={}
	for i=math.max(1,#entries-limit+1),#entries do
		lines[#lines+1]=A.debugLine(entries[i])
	end
	return lines
end

function A.debugClear()
	local n=#A.debugEntries()
	local log=rings()
	if log then
		for _,cat in ipairs(CATEGORIES)do
			log[cat].current,log[cat].previous={},nil
		end
	end
	return n
end

function A.missingText(rec)
	local why=rec.why
	if type(why)~="table"then
		return nil
	end
	local keys={}
	for k,v in pairs(why)do
		if type(k)=="string"and type(v)=="string"then
			keys[#keys+1]=k
		end
	end
	if#keys==0 then
		return nil
	end
	table.sort(keys)
	for i,k in ipairs(keys)do
		keys[i]=k.."="..why[k]
	end
	return table.concat(keys,",")
end
