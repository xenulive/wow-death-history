-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TOAST_POINT,TOAST_X,TOAST_Y="TOP",0,-190
local TOAST_W,TOAST_H,TOAST_EDGE,WASH_SHARE,WASH_ALPHA=380,82,3,0.75,0.2
local LEFT,RIGHT,LINE_Y,GAP=13,9,{6,21,45,62},8
local NAME_ICON,NAME_ICON_ROOM=19,25

A.BACK={
	corpse="Back at your body",
	["spirit-healer"]="Back at the spirit healer",
	resurrected="Resurrected by another player",
	self="Back on your own",
}

local PREVIEW={
	killer={kind="creature",name="Sample killer",amount=350},
	zone="Durotar",subzone="Razor Hill",
	recap={{event="SWING_DAMAGE",amount=350}},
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
local stamp=0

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
	stamp=stamp+1
end

function A.deathsStamp()
	return stamp
end

local function killerCount(rec)
	local key=A.killerKey(rec.killer)
	local index=key and A.killerIndex(A.db())
	if not index then
		return nil
	end
	return index[key]and index[key].count or 0
end

local function charOf(rec)
	local db=A.db()
	local c=db and type(db.chars)=="table"and rec.char and db.chars[rec.char]or nil
	return type(c)=="table"and c or nil
end

local function repeats(rec)
	local n=not A.typedKiller(rec)and killerCount(rec)or nil
	return n and n>1 and n or nil
end

function A.toastLines(rec)
	local first="Killed by something"
	local name=A.killerName(rec)
	if name then
		local n=repeats(rec)
		first="Killed by "..name..(n and(", the "..A.ordinal(n).." time")or"")
	end
	local place=(rec.zone or"an unknown zone")..(rec.subzone and(", "..rec.subzone)or"")
	local second=place.." ("..A.typeLabel(rec)..")"
	local who=A.charName(charOf(rec))
	if who then
		second=second..", "..who
	end
	local after=type(rec.after)=="table"and rec.after or{}
	local back=A.BACK[after.how]or"Back to life"
	if after.seconds then
		back=back.." after "..A.span(after.seconds)
	end
	return first,second,back
end

function A.toastCard(rec)
	local out={kind=A.classify(rec),typeText=A.typeLabel(rec),class=A.killerClass(rec)}
	out.name,out.named=A.killerHeading(rec,"Something")
	out.environment=not A.typedKiller(rec)and type(rec.killer)=="table"and rec.killer.kind=="environment"
	local n=repeats(rec)
	out.count=n and("the "..A.tinted(A.ordinal(n),A.color("figureBad")).." time")or nil
	out.place=rec.zone and(rec.zone..(rec.subzone and rec.subzone~=rec.zone and(", "..rec.subzone)or""))or rec.subzone
	local c=charOf(rec)
	out.who,out.whoClass=A.charName(c),c and A.str(c.class)or nil
	local after=type(rec.after)=="table"and rec.after or{}
	if A.BACK[after.how]then
		out.back=A.BACK[after.how]
			..(after.seconds and(" after "..A.tinted(A.shortSpan(after.seconds),A.color("figureTime")))or"")
	end
	local amount,hit=A.killingBlow(rec)
	out.blow=amount and(A.tinted(A.grouped(amount),A.color("figureBad")).." "..hit)or nil
	return out
end

local function paintLine(f,i,left,right,lead,tail)
	local line=f.lines[i]
	line.left:SetText(left or"")
	line.right:SetText(right or"")
	local inner=TOAST_W-LEFT-RIGHT
	local w=line.right:GetUnboundedStringWidth()
	w=right and type(w)=="number"and math.min(math.ceil(w)+1,math.floor(inner/2))or 0
	line.right:SetWidth(math.max(w,1))
	line.left:ClearAllPoints()
	line.left:SetPoint("TOPLEFT",f,"TOPLEFT",LEFT+(lead or 0),-LINE_Y[i])
	line.left:SetWidth(inner-(lead or 0)-(w>0 and w+(tail or 0)+GAP or 0))
end

local function paintToast(f,rec)
	local d=A.toastCard(rec)
	local entry=A.typeEntry(d.kind)
	A.paint(f.edge,entry)
	A.paintWash(f.wash,entry,WASH_ALPHA)
	A.paint(f.lines[1].right,entry,"text")
	paintLine(f,1,"KILLED BY",d.typeText:upper())
	local name=f.lines[2].left
	A.styleRole(name,d.environment and"headingItalic"or"headingLarge",d.environment and"typeEnvironment"or d.named and"text"or"dim")
	if d.class then
		name:SetTextColor(A.classTint(d.class))
	end
	paintLine(f,2,d.name,d.count,A.drawClassIcon(f.icon,d.class)and NAME_ICON_ROOM or 0)
	local who=f.lines[3].right
	who:SetTextColor(A.classTint(d.whoClass))
	paintLine(f,3,d.place,d.who,0,A.nameIcon(f,who,"class",d.who and d.whoClass))
	paintLine(f,4,d.back,d.blow)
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
	A.settingsPaint()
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
		A.settingsPaint()
	end
end

local function build()
	local f=CreateFrame("Frame",nil,UIParent)
	f:Hide()
	f:SetSize(TOAST_W,TOAST_H)
	placeToast(f)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(not A.toastLocked())
	f:RegisterForDrag("LeftButton")
	local back=f:CreateTexture(nil,"BACKGROUND")
	back:SetAllPoints(f)
	A.paint(back,"toastGround")
	for _,side in ipairs(A.hairlineEdges(f))do
		A.paint(side,"hairline")
	end
	f.wash=f:CreateTexture(nil,"BORDER")
	f.wash:SetPoint("TOPLEFT",f,"TOPLEFT",TOAST_EDGE,-1)
	f.wash:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",TOAST_EDGE,1)
	f.wash:SetWidth(math.floor(TOAST_W*WASH_SHARE))
	f.edge=f:CreateTexture(nil,"ARTWORK")
	f.edge:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
	f.edge:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",0,0)
	f.edge:SetWidth(TOAST_EDGE)
	f.lines={}
	for i,role in ipairs({"label","headingLarge","body","body"})do
		local right=i==1 and"label"or"body"
		local line={left=A.roleText(f,role,"OVERLAY"),right=A.roleText(f,right,"OVERLAY","RIGHT")}
		line.left:SetWordWrap(false)
		line.right:SetWordWrap(false)
		line.right:SetPoint("TOPRIGHT",f,"TOPRIGHT",-RIGHT,-LINE_Y[i]-(i==2 and 5 or 0))
		f.lines[i]=line
	end
	A.styleRole(f.lines[1].left,"label","labelMuted")
	f.icon=f:CreateTexture(nil,"ARTWORK")
	f.icon:SetSize(NAME_ICON,NAME_ICON)
	f.icon:SetPoint("TOPLEFT",f,"TOPLEFT",LEFT,-LINE_Y[2])
	f.icon:Hide()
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
		A.settingsPaint()
	end
	if preview then
		previewUp=true
		pcall(toast.SetMovable,toast,true)
		rec=PREVIEW
	end
	placeToast(toast)
	paintToast(toast,rec)
	toast.rec=(not preview)and rec or nil
	toast.moved=nil
	token=token+1
	local mine=token
	toast:Show()
	if type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(A.setting("toastSeconds"),A.timed("toast",function()
			if token==mine then
				toast:Hide()
			end
		end))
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
