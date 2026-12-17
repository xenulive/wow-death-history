-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local OBJECT_NAME="DeathHistory"

local LIBRARY="LibDataBroker-1.1"

local object=nil

local midnightAt=nil

local function now()
	return type(time)=="function"and A.num(time())or nil
end

local function toMidnight(at)
	if type(date)~="function"then
		return nil
	end
	local ok,t=pcall(date,"*t",at)
	if not(ok and type(t)=="table"and A.num(t.hour)and A.num(t.min)and A.num(t.sec))then
		return nil
	end
	return 86400-(t.hour*3600+t.min*60+t.sec)
end

function A.todayWindow()
	local at=now()
	local left=at and toMidnight(at)
	if not left then
		return nil
	end
	local stop=at+left
	return stop-86400,stop
end

local function today()
	local db=A.db()
	local start,stop=A.todayWindow()
	if not(db and type(db.deaths)=="table"and start)then
		return nil
	end
	local n,killer=0,nil
	local deaths=db.deaths
	for i=#deaths,1,-1 do
		local rec=deaths[i]
		if type(rec)=="table"and type(rec.at)=="number"and rec.at>=start and rec.at<stop then
			n=n+1
			killer=killer or A.killerName(rec)
		end
	end
	return n,killer
end

function A.brokerText()
	local n,killer=today()
	return("%d today"):format(n or 0)..(killer and(", last: "..killer)or"")
end

local function armMidnight()
	local at=now()
	local delay=at and toMidnight(at)
	if not delay or type(C_Timer)~="table"or type(C_Timer.After)~="function"then
		return
	end
	local due=at+delay
	if midnightAt==due then
		return
	end
	midnightAt=due
	C_Timer.After(delay,function()
		if midnightAt~=due then
			return
		end
		midnightAt=nil
		A.brokerRefresh()
	end)
end

local function refresh()
	if object==nil then
		return
	end
	armMidnight()
	object.text=A.brokerText()
end

function A.brokerRefresh()
	local ok,err=pcall(refresh)
	if not ok then
		A.drop("broker:refresh",err)
	end
end

local HINT="Click: journal \194\183 Right click: settings"

local function pair(left,right,leftColor,rightColor)
	return{left=left,right=right,leftColor=leftColor,rightColor=rightColor}
end

local function tone(name)
	local r,g,b=A.color(name)
	return{r,g,b}
end

local function deathCount(n)
	return("%d death%s"):format(n,n==1 and""or"s")
end

function A.minimapLines()
	local accent,dim,text=tone("accent"),tone("dim"),tone("text")
	local hint=pair(HINT,nil,dim)
	local n=today()
	local rec=A.last()
	if type(rec)~="table"then
		return{pair("DeathHistory","0 today",accent,text),pair("No deaths saved yet",nil,text),
			pair(" "),hint},{state="empty"}
	end

	local db=A.db()
	local total=0
	for _,held in ipairs(db.deaths)do
		if type(held)=="table"then
			total=total+1
		end
	end
	local lines={pair("DeathHistory",n and("%d today"):format(n)or nil,accent,text)}
	if n then
		lines[#lines+1]=pair("Today",deathCount(n),text,n>0 and tone("figureBad")or text)
	end
	lines[#lines+1]=pair("Total",deathCount(total),text,text)

	local after=type(rec.after)=="table"and rec.after or nil
	local open=type(db.open)=="table"and db.open.id==rec.id
	local at=now()
	if at and type(rec.at)=="number"and not open and rec.simulated~=true then
		local back=rec.at+(after and type(after.seconds)=="number"and after.seconds or 0)
		lines[#lines+1]=pair("Alive for",A.shortSpan(math.max(0,at-back)),text,tone("figureGood"))
	end

	lines[#lines+1]=pair(" ")
	lines[#lines+1]=pair("Last death",A.ago(rec.at),accent,dim)
	local killerColor=text
	local class=A.killerClass(rec)
	if class then
		local r,g,b=A.classTint(class)
		killerColor={r,g,b}
	end
	local tr,tg,tb=A.typeColor(A.classify(rec))
	lines[#lines+1]=pair(A.killerName(rec)or"an unknown killer",A.typeLabel(rec),killerColor,{tr,tg,tb})
	local dead,deadColor=nil,nil
	if after and type(after.seconds)=="number"then
		dead,deadColor=A.shortSpan(after.seconds).." dead",tone("figureTime")
	elseif open then
		dead,deadColor="not back yet",dim
	end
	lines[#lines+1]=pair(type(rec.zone)=="string"and rec.zone or"an unknown zone",dead,text,deadColor)

	lines[#lines+1]=pair(" ")
	lines[#lines+1]=hint
	return lines,{total=total}
end

function A.drawTooltipLines(tooltip,lines)
	local drawn=0
	for _,held in ipairs(lines or{})do
		local l=held.leftColor or{1,1,1}
		if held.right~=nil then
			local r=held.rightColor or l
			tooltip:AddDoubleLine(held.left,held.right,l[1],l[2],l[3],r[1],r[2],r[3])
		else
			tooltip:AddLine(held.left,l[1],l[2],l[3])
		end
		drawn=drawn+1
	end
	return drawn
end

local function drawTooltip(tooltip)
	if type(tooltip)~="table"or type(tooltip.AddLine)~="function"then
		return
	end
	A.styleTooltip(tooltip)
	A.drawTooltipLines(tooltip,(A.minimapLines()))
end

local function library()
	local stub=LibStub
	if type(stub)~="table"or type(stub.GetLibrary)~="function"then
		return nil,"no-libstub"
	end
	local ok,lib=pcall(stub.GetLibrary,stub,LIBRARY,true)
	if not(ok and type(lib)=="table"and type(lib.NewDataObject)=="function")then
		return nil,"no-library"
	end
	return lib
end

function A.brokerRegister(via)
	if object~=nil then
		return true
	end
	local lib,why=library()
	if lib then
		local ok,made=pcall(lib.NewDataObject,lib,OBJECT_NAME,{
			type="data source",
			label="DeathHistory",
			text="0 today",
			icon=A.ICON_TEXTURE,
			OnClick=function()
				local clicked,err=pcall(A.toggleJournal)
				if not clicked then
					A.drop("broker:click",err)
				end
			end,
			OnTooltipShow=function(tooltip)
				local drawn,err=pcall(drawTooltip,tooltip)
				if not drawn then
					A.drop("broker:tooltip",err)
				end
			end,
		})
		if not ok then
			why="threw"
			A.drop("broker:register",made)
		elseif type(made)=="table"then
			object=made
			A.brokerRefresh()
		else
			why="name-taken"
		end
	end
	if object or via=="login"then
		A.trace("broker",{op=object and"registered"or"absent",reason=not object and why or nil,via=via},"data")
	end
	return object~=nil
end
