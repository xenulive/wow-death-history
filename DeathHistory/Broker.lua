-- DeathHistory 0.39.2-rc.3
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

function A.brokerText()
	local db,at=A.db(),now()
	local left=at and toMidnight(at)
	if not(db and type(db.deaths)=="table"and left)then
		return"0 today"
	end
	local stop=at+left
	local start=stop-86400
	local n,killer=0,nil
	local deaths=db.deaths
	for i=#deaths,1,-1 do
		local rec=deaths[i]
		if type(rec)=="table"and type(rec.at)=="number"and rec.at>=start and rec.at<stop then
			n=n+1
			killer=killer or A.killerName(rec)
		end
	end
	return("%d today"):format(n)..(killer and(", last: "..killer)or"")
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

local SHOWN={Killer=true,Where=true,After=true}

function A.tooltipLines()
	local rec=A.last()
	if not rec then
		return{"no deaths saved"}
	end
	local lines={A.summaryLine(rec)}
	for _,line in ipairs(A.detailLines(rec))do
		if SHOWN[line.label]then
			lines[#lines+1]=line.label..": "..line.text
		end
	end
	return lines
end

local function drawTooltip(tooltip)
	for _,line in ipairs(A.tooltipLines())do
		tooltip:AddLine(line)
	end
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
