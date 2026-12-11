-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local registered=false
local refusal="absent"

function A.tooltipAvailable()
	return registered,not registered and refusal or nil
end

local function tooltipGuid(tooltip)
	if type(tooltip)~="table"and type(tooltip)~="userdata"then
		return nil
	end

	local ok,data=pcall(function()
		return tooltip:GetPrimaryTooltipData()
	end)
	if not(ok and type(data)=="table")then
		return nil
	end

	local guid=data.guid
	if type(guid)~="string"then
		return nil
	end
	if not A.readable(guid)then
		return nil,"secret"
	end
	if guid==""then
		return nil
	end
	return guid
end

local function unitName(tooltip)
	if type(UnitName)~="function"or type(tooltip.GetUnit)~="function"then
		return nil
	end
	local ok,_,unit=pcall(tooltip.GetUnit,tooltip)
	if not ok or type(unit)~="string"then
		return nil
	end
	if not A.readable(unit)then
		return nil,"secret"
	end
	local named,name=pcall(UnitName,unit)
	if not named or type(name)~="string"then
		return nil
	end
	if not A.readable(name)then
		return nil,"secret"
	end
	if name==""then
		return nil
	end
	return name
end

local function hoverKey(tooltip,guid)
	local kind,creatureID=A.guidKind(guid)
	if kind=="self"then
		return nil,"self",kind
	end
	if(kind=="creature"or kind=="vehicle")and creatureID then
		return"creature:"..creatureID,nil,kind
	end
	local name,why=unitName(tooltip)
	if why then
		return nil,why,kind
	end
	return name and("name:"..name)or nil,nil,kind
end

function A.tooltipBlock(tooltip,entry)
	if type(entry)~="table"or(A.num(entry.count)or 0)<1 then
		return 0
	end

	tooltip:AddLine(" ")
	tooltip:AddDoubleLine("DeathHistory",("Killed you %s time%s"):format(A.tinted(entry.count,A.color("figureBad")),
		entry.count==1 and""or"s"),
		1,0.82,0,1,1,1)
	local n=1

	local rec=type(entry.newest)=="table"and entry.newest or{}
	local parts={}
	local when=A.shortTime(rec)
	if when then
		parts[#parts+1]=when
	end
	if type(rec.zone)=="string"then
		parts[#parts+1]=rec.zone
	end
	if#parts>0 then
		tooltip:AddLine("Last "..table.concat(parts,", "),0.8,0.8,0.8)
		n=n+1
	end
	return n
end

local function append(tooltip)
	local guid,guarded=tooltipGuid(tooltip)
	if guarded then
		A.trace("tooltip",{reason=guarded},"data")
		return
	end
	if not guid then
		return
	end

	local key,why,kind=hoverKey(tooltip,guid)
	if why then
		A.trace("tooltip",{reason=why},"data")
		return
	end
	if not key then
		return
	end
	local player=kind=="player"

	if A.sandboxed()then
		local box=A.killerIndex(A.db())
		if player or(box and box[key])then
			A.trace("tooltip",{reason="sandbox"},"data")
		end
		return
	end

	local index=A.killerIndex(A.savedDB())
	local entry=index and index[key]
	if not A.setting("tooltip")then
		if player or entry then
			A.trace("tooltip",{reason="off"},"data")
		end
		return
	end
	if not entry then
		if player then
			A.trace("tooltip",{reason="none",n=0},"data")
		end
		return
	end

	local n=A.tooltipBlock(tooltip,entry)
	A.trace("tooltip",{reason="appended",n=n},"data")
end

local sample={frame=nil,up=false}

local function sampleFrame()
	if sample.frame==nil and type(CreateFrame)=="function"then
		local ok,frame=pcall(CreateFrame,"GameTooltip","DeathHistorySampleTooltip",UIParent,
			"GameTooltipTemplate")
		if ok and type(frame)=="table"and type(frame.SetOwner)=="function"then
			sample.frame=frame
		elseif not ok then
			A.drop("build:tooltip",frame)
		end
	end
	return sample.frame
end

function A.tooltipSampleShown()
	return sample.up and sample.frame or nil
end

function A.tooltipSample()
	local rec=A.last()
	if not rec then
		return nil,"no-death"
	end
	local tooltip=sampleFrame()
	if tooltip==nil then
		return nil,"unbuilt"
	end
	tooltip:SetOwner(UIParent,"ANCHOR_NONE")
	if type(tooltip.ClearAllPoints)=="function"and type(tooltip.SetPoint)=="function"then
		tooltip:ClearAllPoints()
		tooltip:SetPoint("CENTER",UIParent,"CENTER",0,0)
	end
	tooltip:SetText(A.capturedKillerName(rec)or"Unknown",1,1,1,1,false)
	local key=A.killerKey(rec.killer)
	local index=key and A.killerIndex(A.db())
	local n=A.tooltipBlock(tooltip,index and index[key])
	tooltip:Show()
	sample.up=true
	A.trace("tooltip",{source="sample",reason=n>0 and"appended"or"none",n=n},"data")
	return n
end

function A.tooltipSampleHide()
	local was=sample.up
	sample.up=false
	if was and sample.frame~=nil then
		sample.frame:Hide()
	end
	return was
end

function A.tooltipLogin()
	A.trace("tooltip",{state=registered and"registered"or refusal,source="login"},"data")
end

local function register()
	local processor=TooltipDataProcessor
	if type(processor)~="table"or type(processor.AddTooltipPostCall)~="function"then
		return false,"absent"
	end

	local kind=type(Enum)=="table"and type(Enum.TooltipDataType)=="table"and Enum.TooltipDataType.Unit or nil
	if kind==nil then
		return false,"absent"
	end

	local ok,err=pcall(processor.AddTooltipPostCall,kind,function(tooltip)
		local appended,failure=pcall(append,tooltip)
		if not appended then
			A.drop("tooltip",failure)
		end
	end)
	if not ok then
		A.drop("register:tooltip",err)
		return false,"refused"
	end
	return true
end

local took,why=register()
registered,refusal=took==true,why or"absent"
