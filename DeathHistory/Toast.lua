-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TOAST_OFFSET=190
local TOAST_EDGE=3

A.BACK={
	corpse="Back at your body",
	["spirit-healer"]="Back at the spirit healer",
	resurrected="Resurrected by another player",
	self="Back on your own",
}

local toast
local token=0

local SUFFIX={"st","nd","rd"}

function A.ordinal(n)
	local tens=n%100
	if tens>=11 and tens<=13 then
		return n.."th"
	end
	return n..(SUFFIX[n%10]or"th")
end

function A.killerKey(k)
	if type(k)~="table"then
		return nil
	end
	if(k.kind=="creature"or k.kind=="vehicle")and k.creatureID then
		return"creature:"..k.creatureID
	end
	if type(k.name)=="string"then
		return"name:"..k.name
	end
	if k.kind=="environment"and type(k.environment)=="string"then
		return"environment:"..k.environment
	end
	return nil
end

local indexes={}

function A.killerIndex(db)
	if type(db)~="table"or type(db.deaths)~="table"then
		return nil
	end
	local index=indexes[db]
	if index then
		return index
	end
	index={}
	for _,rec in ipairs(db.deaths)do
		local key=type(rec)=="table"and A.killerKey(rec.killer)or nil
		if key then
			local entry=index[key]
			if not entry then
				entry={count=0}
				index[key]=entry
			end
			entry.count=entry.count+1
			entry.newestId,entry.newest=rec.id,rec
		end
	end
	indexes[db]=index
	return index
end

function A.dropKillerIndex()
	indexes={}
end

local function killerCount(rec)
	local key=A.killerKey(rec.killer)
	local index=key and A.killerIndex(A.db())
	if not index then
		return nil
	end
	return index[key]and index[key].count or 0
end

function A.toastLines(rec,colored)
	local first="Killed by something"
	local name=A.killerName(rec)
	if name then
		local class=A.killerClass(rec)
		first="Killed by "..(class and A.tone(colored,name,A.classColor(class))or name)
		local n=not A.typedKiller(rec)and killerCount(rec)or nil
		if n and n>1 then
			first=first..", the "..A.tone(colored,A.ordinal(n),A.color("figureBad")).." time"
		end
	end
	local place=(rec.zone or"an unknown zone")..(rec.subzone and(", "..rec.subzone)or"")
	local second=place.." ("..A.typeLabel(rec)..")"
	local db=A.db()
	local c=db and type(db.chars)=="table"and rec.char and db.chars[rec.char]or nil
	if type(c)=="table"then
		local who,class=A.charName(c),type(c.class)=="string"and c.class or nil
		if who then
			second=second..", "..A.tone(colored,who,A.classColor(class))
		end
	end
	local after=type(rec.after)=="table"and rec.after or{}
	local back=A.BACK[after.how]or"Back to life"
	if after.seconds then
		back=back.." after "..A.tone(colored,A.span(after.seconds),A.color("figureTime"))
	end
	return first,second,back
end

function A.dropToast()
	if toast then
		token=token+1
		toast.rec=nil
		toast:Hide()
	end
end

function A.toastFrame()
	return toast
end

local function onClick(f)
	f:Hide()
	A.openJournal(f.rec)
end

local function build()
	local f=CreateFrame("Frame",nil,UIParent)
	f:Hide()
	f:SetSize(380,66)
	f:SetPoint("TOP",UIParent,"TOP",0,-TOAST_OFFSET)
	f:SetFrameStrata("HIGH")
	f:EnableMouse(true)
	local back=f:CreateTexture(nil,"BACKGROUND")
	back:SetAllPoints(f)
	back:SetColorTexture(A.color("toastGround"))
	f.edge=f:CreateTexture(nil,"ARTWORK")
	f.edge:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
	f.edge:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",0,0)
	f.edge:SetWidth(TOAST_EDGE)
	f.lines={}
	for i=1,3 do
		local fs=A.text(f,i==1 and"heading"or"bodyMedium","OVERLAY")
		fs:SetPoint("TOPLEFT",f,"TOPLEFT",12,-8-(i-1)*17)
		fs:SetWidth(356)
		fs:SetWordWrap(false)
		f.lines[i]=fs
	end
	f:SetScript("OnMouseUp",onClick)
	return f
end

function A.toast(rec,forced)
	if not forced and not A.setting("toast")then
		return
	end
	if not toast then
		local ok,f=pcall(build)
		if not ok then
			A.drop("build:toast",f)
			return
		end
		toast=f
	end
	local a,b,c=A.toastLines(rec,true)
	toast.lines[1]:SetText(a)
	toast.lines[2]:SetText(b)
	toast.lines[3]:SetText(c)
	toast.edge:SetColorTexture(A.typeColor(A.classify(rec)))
	toast.rec=rec
	token=token+1
	local mine=token
	toast:Show()
	if type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(A.setting("toastSeconds"),function()
			if token==mine then
				toast:Hide()
			end
		end)
	end
end
