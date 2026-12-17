-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TOAST_POINT,TOAST_X,TOAST_Y="TOP",0,-190
local TOAST_EDGE=3

A.BACK={
	corpse="Back at your body",
	["spirit-healer"]="Back at the spirit healer",
	resurrected="Resurrected by another player",
	self="Back on your own",
}

local PREVIEW={
	killer={kind="creature",name="Sample killer"},
	zone="Durotar",subzone="Razor Hill",
	after={how="spirit-healer",seconds=95},
}

local toast
local previewUp=false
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
		first="Killed by "..(class and A.tone(colored,name,A.classTint(class))or name)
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
			second=second..", "..A.tone(colored,who,A.classTint(class))
		end
	end
	local after=type(rec.after)=="table"and rec.after or{}
	local back=A.BACK[after.how]or"Back to life"
	if after.seconds then
		back=back.." after "..A.tone(colored,A.span(after.seconds),A.color("figureTime"))
	end
	return first,second,back
end

local function uiState(create)
	local db=A.savedDB()
	if not db then
		return nil
	end
	if create then
		if not A.writable()then
			return nil
		end
		db.ui=type(db.ui)=="table"and db.ui or{}
	end
	return type(db.ui)=="table"and db.ui or nil
end

local function finite(value)
	return type(value)=="number"and value==value and value~=math.huge and value~=-math.huge
end

local POINTS={
	TOP=true,BOTTOM=true,LEFT=true,RIGHT=true,CENTER=true,
	TOPLEFT=true,TOPRIGHT=true,BOTTOMLEFT=true,BOTTOMRIGHT=true,
}

function A.toastPosition()
	local ui=uiState(false)
	local held=ui and ui.toastPoint
	if type(held)~="table"or not POINTS[held.point]then
		return nil
	end
	local x,y=tonumber(held.x),tonumber(held.y)
	if not(finite(x)and finite(y))then
		return nil
	end
	return{point=held.point,x=x,y=y}
end

local function placeToast(f)
	local stored=A.toastPosition()
	local point=stored and stored.point or TOAST_POINT
	pcall(f.ClearAllPoints,f)
	pcall(f.SetPoint,f,point,UIParent,point,stored and stored.x or TOAST_X,stored and stored.y or TOAST_Y)
end

function A.toastLocked()
	local ui=uiState(false)
	return not(ui and ui.toastUnlocked==true)
end

function A.setToastLocked(on)
	local ui=uiState(not on)
	if not ui then
		return on==true
	end
	ui.toastUnlocked=(not on)and true or nil
	if toast then
		pcall(toast.SetMovable,toast,previewUp or not on)
	end
	A.repaintSettingsTab()
	return true
end

function A.resetToastPosition()
	local ui=uiState(false)
	if ui and A.writable()then
		ui.toastPoint=nil
	elseif ui and ui.toastPoint~=nil then
		return false
	end
	if toast then
		placeToast(toast)
	end
	A.trace("toast",{state="reset"},"data")
	return true
end

local function storePlace(f)
	local ok,point,relativeTo,_,x,y=pcall(f.GetPoint,f,1)
	if not(ok and POINTS[point]and(relativeTo==nil or relativeTo==UIParent)and finite(x)and finite(y))then
		A.trace("toast",{state="moved",reason="unread"},"data")
		return
	end
	x,y=math.floor(x+0.5),math.floor(y+0.5)
	local ui=uiState(true)
	if ui then
		if point==TOAST_POINT and x==TOAST_X and y==TOAST_Y then
			ui.toastPoint=nil
		else
			ui.toastPoint={point=point,x=x,y=y}
		end
	end
	A.trace("toast",{state="moved",x=x,y=y},"data")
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

local function onMouseDown(f)
	f.moved=nil
end

local BUTTON_WORD={LeftButton="left",RightButton="right"}

local function onClick(f,button)
	if f.moved then
		return
	end
	local word=BUTTON_WORD[button]or"other"
	local action="open"
	if word=="right"and A.setting("toastRightClick")=="dismiss"then
		action="dismiss"
	end
	local rec=f.rec
	if action=="dismiss"then
		f:Hide()
	elseif rec then
		f:Hide()
		A.openJournal(rec)
	else
		action="none"
	end
	f.clickWord,f.clickAction=word,action
	A.trace("toast",{state="clicked",button=word,action=action},"data")
end

function A.toastClick(button)
	if not(toast and toast:IsShown())then
		return nil
	end
	toast.moved,toast.clickWord,toast.clickAction=nil,nil,nil
	toast:GetScript("OnMouseUp")(toast,button)
	return toast.clickWord,toast.clickAction
end

local function onDragStart(f)
	if not(previewUp or not A.toastLocked())then
		return
	end
	if pcall(f.StartMoving,f)then
		f.moved,f.dragging=true,true
	end
end

local function onDragStop(f)
	if not f.dragging then
		return
	end
	f.dragging=nil
	A.stopDrag(f)
	storePlace(f)
end

local function onHide(f)
	if f.dragging then
		f.dragging=nil
		A.stopDrag(f)
	end
	if previewUp then
		previewUp=false
		pcall(f.SetMovable,f,not A.toastLocked())
		A.repaintSettingsTab()
	end
end

local function build()
	local f=CreateFrame("Frame",nil,UIParent)
	f:Hide()
	f:SetSize(380,66)
	placeToast(f)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(not A.toastLocked())
	f:RegisterForDrag("LeftButton")
	local back=f:CreateTexture(nil,"BACKGROUND")
	back:SetAllPoints(f)
	A.paint(back,"toastGround")
	f.edge=f:CreateTexture(nil,"ARTWORK")
	f.edge:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
	f.edge:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",0,0)
	f.edge:SetWidth(TOAST_EDGE)
	f.lines={}
	for i=1,3 do
		local fs=A.roleText(f,i==1 and"heading"or"bodyMedium","OVERLAY")
		fs:SetPoint("TOPLEFT",f,"TOPLEFT",12,-8-(i-1)*17)
		fs:SetWidth(356)
		fs:SetWordWrap(false)
		f.lines[i]=fs
	end
	f:SetScript("OnMouseDown",onMouseDown)
	f:SetScript("OnMouseUp",onClick)
	f:SetScript("OnDragStart",onDragStart)
	f:SetScript("OnDragStop",onDragStop)
	f:SetScript("OnHide",onHide)
	return f
end

function A.toast(rec,forced,preview)
	if not forced and not A.setting("toast")then
		return false
	end
	if not toast then
		local ok,f=pcall(build)
		if not ok then
			A.drop("build:toast",f)
			return false
		end
		toast=f
	end
	if previewUp and not preview then
		previewUp=false
		pcall(toast.SetMovable,toast,not A.toastLocked())
		A.repaintSettingsTab()
	end
	if preview then
		previewUp=true
		pcall(toast.SetMovable,toast,true)
		rec=PREVIEW
	end
	placeToast(toast)
	local a,b,c=A.toastLines(rec,true)
	toast.lines[1]:SetText(a)
	toast.lines[2]:SetText(b)
	toast.lines[3]:SetText(c)
	A.paint(toast.edge,A.typeEntry(A.classify(rec)))
	toast.rec=(not preview)and rec or nil
	toast.moved=nil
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
	return true
end

function A.toastPreviewActive()
	return previewUp and toast~=nil and toast:IsShown()
end

function A.toastPreview()
	if A.toastPreviewActive()then
		toast:Hide()
		A.trace("toast",{state="preview-ended"},"data")
		return"ended"
	end
	if not A.toast(nil,true,true)then
		return false
	end
	A.trace("toast",{state="preview"},"data")
	return"shown"
end

function A.endToastPreview()
	if A.toastPreviewActive()then
		toast:Hide()
	end
end
