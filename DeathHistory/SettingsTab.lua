-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local RESET_WINDOW=5

local BAND_LINES={caution="past half the limit",loss="past four fifths: the file can be lost at the limit"}

local SLOTS={{slot="current",name="Latest"},{slot="pinned",name="Pinned"}}

local chosen="current"
local restoreRead
local resetArmedAt,roomArmedAt

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

local function stored()
	local db=A.db()
	return db and type(db.deaths)=="table"and#db.deaths or 0
end

local function slotEntry(slot)
	if slot=="pinned"then
		return A.pinnedHeld()
	end
	return A.backupHeld()
end

function A.settingsSlotText(slot)
	if not A.backupAvailable()then
		return"no backups on this client","",nil
	end
	local held=slotEntry(slot)
	if not held then
		return"none yet","",nil
	end
	return count(held.count,"death"),A.shortTime(held)or"at an unknown time",held.count
end

local function restoreArmedNow()
	local read=restoreRead
	if read==nil or read.slot~=chosen then
		return false
	end
	local held=slotEntry(chosen)
	if held==nil or held~=read.entry or held.at~=read.at or held.count~=read.count then
		restoreRead=nil
		return false
	end
	return true
end

local function armedNow(armedAt)
	return armedAt~=nil and GetTime()-armedAt<=RESET_WINDOW
end

local function resetArmedNow()
	return armedNow(resetArmedAt)
end

local function roomArmedNow()
	return armedNow(roomArmedAt)
end

local function armNow(lapse)
	local armedAt=GetTime()
	if type(C_Timer)=="table"and type(C_Timer.After)=="function"then
		C_Timer.After(RESET_WINDOW,A.timed("armed",function()
			if lapse(armedAt)then
				A.settingsPaint()
			end
		end))
	end
	return armedAt
end

local function outcome(line,fault)
	A.say(line)
	A.settingsOutcome(line,fault==true)
end

function A.settingsChooseSlot(slot)
	chosen=slot=="pinned"and"pinned"or"current"
	A.settingsPaint()
end

local function onRead()
	restoreRead=nil
	if A.sandboxed()then
		outcome(A.sandboxRefusal("restore"),true)
		return
	end
	local line,readable,held=A.restorePreviewLine(chosen)
	if readable then
		restoreRead={slot=chosen,at=held.at,count=held.count,entry=held}
	end
	outcome(line,not readable)
end

local function onRestore()
	if A.sandboxed()then
		restoreRead=nil
		outcome(A.sandboxRefusal("restore"),true)
		return
	end
	if not restoreArmedNow()then
		A.settingsPaint()
		return
	end
	restoreRead=nil
	local line,ok=A.restoreConfirmLine(chosen)
	outcome(line,not ok)
end

local function onReset()
	if A.sandboxed()then
		resetArmedAt=nil
		outcome(A.sandboxRefusal("reset"),true)
		return
	end
	local ok,why=A.writable()
	if not ok then
		resetArmedAt=nil
		outcome(A.resetRefusal(why),true)
		return
	end
	if stored()>0 and not A.backupAvailable()then
		resetArmedAt=nil
		outcome(A.resetRefusal("no-codec"),true)
		return
	end
	if resetArmedNow()then
		resetArmedAt=nil
		local line,n=A.resetConfirmLine()
		outcome(line,n==nil)
		return
	end
	resetArmedAt=armNow(function(armedAt)
		if resetArmedAt==armedAt then
			resetArmedAt=nil
			return true
		end
		return false
	end)
	A.settingsPaint()
end

local function onRoom()
	if A.sandboxed()then
		roomArmedAt=nil
		outcome(A.sandboxRefusal("room"),true)
		return
	end
	if roomArmedNow()then
		roomArmedAt=nil
		local line,n=A.roomConfirmLine()
		outcome(line,n==nil)
		return
	end
	roomArmedAt=armNow(function(armedAt)
		if roomArmedAt==armedAt then
			roomArmedAt=nil
			return true
		end
		return false
	end)
	A.settingsPaint()
end

local SLOT_H,SLOT_GAP=44,8

local FIGURE_Y,BAR_Y,BAND_Y,COUNT_Y,PRUNED_Y,STORED_FOOT=12,50,64,80,96,28

local function hover(control,text)
	control:HookScript("OnEnter",function(self)A.hoverLine(self,text)end)
	control:HookScript("OnLeave",function()A.hideTooltip()end)
end

local function lineAt(frame,role,y)
	local line=A.roleText(frame,role)
	line:SetWordWrap(false)
	line:SetPoint("TOPLEFT",frame,"TOPLEFT",A.metric("setCardPad"),-y)
	return line
end

local function buttonRow(frame,groundName,text,onClick)
	frame.ground=frame:CreateTexture(nil,"BACKGROUND")
	frame.ground:SetAllPoints(frame)
	A.paint(frame.ground,groundName)
	frame.button=A.pill(frame,text,onClick,150)
	frame.button:SetPoint("RIGHT",frame,"RIGHT",-A.metric("setCardPad"),0)
	frame.line=A.roleText(frame,"cardText")
	frame.line:SetWordWrap(false)
	frame.line:SetPoint("LEFT",frame,"LEFT",A.metric("setCardPad"),0)
	frame.line:SetPoint("RIGHT",frame.button,"LEFT",-A.metric("pillGap"),0)
end

local function setLive(control,live)
	if live then
		control:Enable()
	else
		control:Disable()
	end
end

local function rowHeight()
	return A.metric("cardRow")
end

local TOAST_TIP="Locked keeps the toast where it is, and unlocked lets a toast be dragged. Needs Toast on each return to life."
local PREVIEW_TIP="Draw a sample toast where the toast sits, to drag to another place, or put the sample away."
local TOAST_RESET_TIP="Put the toast back at the top center of the screen."

A.settingsCard("Alerts",{
	title="Toast position",
	height=rowHeight,
	build=function(frame)
		frame.label=A.roleText(frame,"cardText")
		frame.label:SetWordWrap(false)
		frame.label:SetPoint("LEFT",frame,"LEFT",A.metric("setCardPad"),0)
		frame.label:SetText("Lock the toast in place")
		frame.lock=A.toggle(frame)
		frame.lock:SetPoint("RIGHT",frame,"RIGHT",-A.metric("setCardPad"),0)
		frame.lock:SetScript("OnClick",function(self)
			local wanted=self:GetChecked()and true or false
			A.setToastLocked(wanted)
			if A.toastLocked()~=wanted then
				local _,why=A.writable()
				outcome(A.refusedText(why),true)
			end
		end)
		frame.preview=A.pill(frame,"Preview",function()
			if not A.toastPreview()then
				outcome("the toast could not be drawn. /dh drops says why",true)
			end
		end,A.metric("actionMin"))
		frame.preview:SetPoint("RIGHT",frame.lock.word,"LEFT",-A.metric("pillGap"),0)
		frame.reset=A.pill(frame,"Reset",function()
			if not A.resetToastPosition()then
				local _,why=A.writable()
				outcome(A.refusedText(why),true)
			end
		end,A.metric("actionMin"))
		frame.reset:SetPoint("RIGHT",frame.preview,"LEFT",-A.metric("pillGap"),0)
		hover(frame.lock,TOAST_TIP)
		hover(frame.preview,PREVIEW_TIP)
		hover(frame.reset,TOAST_RESET_TIP)
		frame:SetScript("OnHide",function()A.endToastPreview()end)
	end,
	paint=function(frame)
		local live=A.setting("toast")==true
		frame.lock:SetChecked(A.toastLocked())
		setLive(frame.lock,live)
		setLive(frame.preview,live)
		setLive(frame.reset,live)
		A.styleRole(frame.label,"cardText",live and"text"or"dimmer")
	end,
})

local drew={}
local measured

local function measure()
	local due,size=A.roomPreview()
	return{count=due,size=size}
end

A.settingsCard("Data and backups",{
	title="Stored deaths",
	height=function(frame,width)
		frame.room=width
		return PRUNED_Y+STORED_FOOT
	end,
	build=function(frame)
		local pad=A.metric("setCardPad")
		frame.figure=lineAt(frame,"numberHuge",FIGURE_Y)
		frame.track=frame:CreateTexture(nil,"BORDER")
		A.paint(frame.track,"track")
		frame.track:SetPoint("TOPLEFT",frame,"TOPLEFT",pad,-BAR_Y)
		frame.track:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-pad,-BAR_Y)
		frame.track:SetHeight(8)
		frame.fill=frame:CreateTexture(nil,"ARTWORK")
		A.paint(frame.fill,"meterFill")
		frame.fill:SetPoint("TOPLEFT",frame.track,"TOPLEFT",0,0)
		frame.fill:SetHeight(8)
		frame.band=lineAt(frame,"body",BAND_Y)
		frame.count=lineAt(frame,"body",COUNT_Y)
		frame.pruned=lineAt(frame,"note",PRUNED_Y)
	end,
	paint=function(frame)
		measured=measure()
		local db,size,n=A.db(),measured.size,stored()
		local pruned=db and A.num(db.pruned)or 0
		local share,fraction=A.sizeShare(size)
		local band=A.sizeBand(size)
		frame.figure:SetText(size.unloaded and tostring(n)or share)
		A.paint(frame.figure,band=="loss"and"fault"or(band=="caution"and"label"or"text"),"text")
		local filled=math.floor(math.max(frame.room-A.metric("setCardPad")*2,0)*math.min(fraction,1)+0.5)
		frame.fill:SetWidth(math.max(filled,1))
		frame.fill:SetShown(filled>0)
		frame.band:SetText(BAND_LINES[band]or"")
		frame.count:SetText(size.unloaded and count(n,"death")
			or("%s, %s of the file's room"):format(count(n,"death"),share))
		frame.pruned:SetText(pruned>0 and("%d pruned, oldest first"):format(pruned)or"")
		drew.stored,drew.share=n,not size.unloaded and share or nil
	end,
})

local function buildSlot(parent,def)
	local card=CreateFrame("Button",nil,parent)
	card.slot=def.slot
	card:SetHeight(SLOT_H)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	card.edges=A.hairlineEdges(card)
	card.name=A.roleText(card,"label")
	card.name:SetText(def.name)
	card.name:SetPoint("TOPLEFT",card,"TOPLEFT",6,-4)
	card.dot=card:CreateTexture(nil,"ARTWORK")
	card.dot:SetSize(6,6)
	card.dot:SetPoint("TOPRIGHT",card,"TOPRIGHT",-6,-6)
	A.paint(card.dot,"cardDot")
	card.count=A.roleText(card,"body")
	card.count:SetWordWrap(false)
	card.count:SetPoint("TOPLEFT",card,"TOPLEFT",6,-17)
	card.written=A.roleText(card,"note")
	card.written:SetWordWrap(false)
	card.written:SetPoint("TOPLEFT",card,"TOPLEFT",6,-30)
	card:SetScript("OnClick",function(self)
		A.settingsChooseSlot(self.slot)
	end)
	return card
end

local function half(frame,region,left,y)
	local pad=A.metric("setCardPad")
	if left then
		region:SetPoint("TOPLEFT",frame,"TOPLEFT",pad,-y)
		region:SetPoint("TOPRIGHT",frame,"TOP",-SLOT_GAP/2,-y)
	else
		region:SetPoint("TOPLEFT",frame,"TOP",SLOT_GAP/2,-y)
		region:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-pad,-y)
	end
end

A.settingsCard("Data and backups",{
	title="Back up and restore",
	height=function()
		return A.metric("setCardPad")*2+SLOT_H+SLOT_GAP+A.metric("controlHeight")
	end,
	build=function(frame)
		local pad=A.metric("setCardPad")
		frame.slots={}
		for i,def in ipairs(SLOTS)do
			frame.slots[i]=buildSlot(frame,def)
			half(frame,frame.slots[i],i==1,pad)
		end
		frame.read=A.pill(frame,"Read copy",onRead,A.metric("actionMin"))
		half(frame,frame.read,true,pad+SLOT_H+SLOT_GAP)
		frame.restore=A.pill(frame,"Restore copy",onRestore,A.metric("actionMin"))
		half(frame,frame.restore,false,pad+SLOT_H+SLOT_GAP)
		frame:SetScript("OnHide",function()restoreRead=nil end)
	end,
	paint=function(frame)
		for _,card in ipairs(frame.slots)do
			local line,written,held=A.settingsSlotText(card.slot)
			local mine=card.slot==chosen
			card.count:SetText(line)
			card.written:SetText(written)
			A.paint(card.ground,mine and"cardGroundChosen"or"cardGround")
			for _,edge in ipairs(card.edges)do
				A.paint(edge,mine and"accent"or"insetEdge")
			end
			card.dot:SetShown(mine)
			drew[card.slot=="pinned"and"pinned"or"latest"]=held
		end
		drew.slot,drew.restoreArmed=chosen,restoreArmedNow()
		setLive(frame.restore,drew.restoreArmed)
	end,
})

A.settingsCard("Data and backups",{
	title="Make room",
	height=rowHeight,
	build=function(frame)
		buttonRow(frame,"roomGround","Make room",onRoom)
		frame:SetScript("OnHide",function()roomArmedAt=nil end)
	end,
	paint=function(frame)
		local n=(measured or measure()).count or 0
		measured=nil
		local due=n>0
		drew.roomArmed=due and roomArmedNow()
		if not drew.roomArmed then
			roomArmedAt=nil
		end
		frame.line:SetText(due and("%s go; a pinned copy is kept"):format(count(n,"oldest death"))
			or"Offered once the file is nine tenths full")
		frame.button:SetText(drew.roomArmed and("Click again to remove %d"):format(n)or"Make room")
		setLive(frame.button,due)
	end,
})

A.settingsCard("Data and backups",{
	title="Erase everything stored",
	height=rowHeight,
	build=function(frame)
		buttonRow(frame,"faultGround","Reset",onReset)
		for _,edge in ipairs(A.hairlineEdges(frame))do
			A.paint(edge,"fault")
		end
		frame:SetScript("OnHide",function()resetArmedAt=nil end)
	end,
	paint=function(frame)
		local n=stored()
		drew.resetArmed=resetArmedNow()
		if not drew.resetArmed then
			resetArmedAt=nil
		end
		frame.button:SetText(drew.resetArmed and("Click again to delete %d"):format(n)or"Reset")
		frame.line:SetText((n>0 and not A.backupAvailable()and"%s; this client cannot keep a copy, so reset is refused"
			or"%s; a pinned copy is kept"):format(count(n,"death")))
		A.trace("settings-data",{stored=drew.stored,share=drew.share,latest=drew.latest,pinned=drew.pinned,
			slot=drew.slot,restoreArmed=drew.restoreArmed,roomArmed=drew.roomArmed,resetArmed=drew.resetArmed},
			"data")
		drew={}
	end,
})

local body

function A.paintSettingsPage(host)
	body=A.settingsBody(host)
	if not body then
		return false
	end
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT",host,"TOPLEFT",0,0)
	body:SetSize(A.pageSize(host))
	A.settingsPaint()
	return true
end

function A.leaveSettingsPage()
	A.settingsOutcome(nil)
	A.settingsScrollTo("top")
end

function A.settingsScrollTo(where)
	if not body then
		return nil
	end
	local scroll=body.scroll
	pcall(scroll.UpdateScrollChildRect,scroll)
	local ok,range=pcall(scroll.GetVerticalScrollRange,scroll)
	range=ok and A.num(range)or 0
	local offset=where=="foot"and range or 0
	pcall(scroll.SetVerticalScroll,scroll,offset)
	return offset,range
end

local PAGE_WORDS={["World map"]="map"}

local function sectionOf(word)
	for _,section in ipairs(A.settingSections())do
		local name=section:lower()
		if word==name or word==name:match("^%S+")or word==PAGE_WORDS[section]then
			return section
		end
	end
	return nil
end

local function pageWords()
	local words={}
	for i,section in ipairs(A.settingSections())do
		words[i]=PAGE_WORDS[section]or section:lower():match("^%S+")
	end
	return table.concat(words,", ")
end

local function openOn(pick)
	if not A.openJournal(nil,"settings")then
		return false,"the journal could not be built"
	end
	pick()
	return true
end

function A.openSettingsPage(word)
	local section=word~=nil and sectionOf(word)or nil
	if word~=nil and not section then
		return false,("%q is no settings page; the pages are %s"):format(word,pageWords())
	end
	return openOn(function()
		if section then
			A.settingsShow(section)
		end
	end)
end

function A.openSettingsFind(text)
	return openOn(function()A.settingsFind(text)end)
end
