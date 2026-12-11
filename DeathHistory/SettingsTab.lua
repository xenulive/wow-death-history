-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local page

local PAD,GAP,ROW,COLUMN_GAP=12,10,22,8

local HOST_W,HOST_H=616,456

local SLIDER_X,SLIDER_GAP=PAD+116,6

local SECONDS_MIN,SECONDS_MAX=3,30

local BAR_ROOM=16

local MENU_W,ROW_PILL_W=130,60

local PLAY_LINES={
	muted="the game's sound is off or a cutscene is playing, so nothing played",
	throttled="that sound just played. Try again in a moment",
	["no-call"]="the game did not take the sound, so nothing played",
	["no-id"]="this game has no such sound, so nothing played",
}

local RECORD_TIP="Record deaths on the character you are logged in on. Off stops recording on this "
	.."character alone, and the deaths already stored stay shown."

local RESET_TIP="Put the minimap button back at its default place and show it."

local RESET_WINDOW=5

local BAND_LINES={caution="past half the limit",loss="past four fifths: the file can be lost at the limit"}

local SLOTS={{slot="current",name="Latest"},{slot="pinned",name="Pinned"}}

local chosen="current"
local restoreRead
local resetArmedAt,roomArmedAt
local lastOutcome,lastFault

local painting=false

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
	if held==nil or held~=read.entry or held.at~=read.at then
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
		C_Timer.After(RESET_WINDOW,function()
			if lapse(armedAt)then
				A.repaintSettingsTab()
			end
		end)
	end
	return armedAt
end

local function outcome(line,fault)
	lastOutcome,lastFault=line,fault==true
	A.say(line)
	A.repaintSettingsTab()
end

local function changed(key,value)
	local ok,why=A.writable()
	if key=="minimapShown"then
		A.setMinimapShown(value)
	elseif key=="recorded"then
		if not A.setCharacterRecorded(value)and ok then
			outcome("the switch could not be stored: the game gave no character to store it for",true)
		end
	else
		A.changeSetting(key,value)
	end
	if not ok then
		outcome(A.refusedText(why),true)
	end
end

local function chosenIn(key,value)
	local ok,why=A.writable()
	if not ok then
		outcome(A.refusedText(why),true)
		return
	end
	if key=="chatWindow"then
		if not A.setChatWindowChoice(value)then
			outcome("that chat window could not be chosen",true)
		end
	else
		A.setClock(value)
	end
	A.repaintSettingsTab()
end

local function onPlay(kind)
	local played,reason=A.playCue(kind,nil,true)
	if not played then
		outcome(PLAY_LINES[reason]or PLAY_LINES["no-id"],true)
	end
end

local function onNewChat()
	if not A.makeChatTab()then
		outcome("no chat window could be opened: the game offers no timer to open it on",true)
	end
end

function A.settingsChooseSlot(slot)
	chosen=slot=="pinned"and"pinned"or"current"
	A.repaintSettingsTab()
end

local function onRead()
	restoreRead=nil
	if A.sandboxed()then
		outcome(A.sandboxRefusal("restore"),true)
		return
	end
	local line,readable,held=A.restorePreviewLine(chosen)
	if readable then
		restoreRead={slot=chosen,at=held.at,entry=held}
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
		A.repaintSettingsTab()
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
	A.repaintSettingsTab()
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
	A.repaintSettingsTab()
end

local function text(parent,role,justify)
	local held=A.text(parent,role or"body",nil,justify)
	held:SetWordWrap(false)
	return held
end

local function at(widget,host,x,y)
	widget:ClearAllPoints()
	widget:SetPoint("TOPLEFT",host,"TOPLEFT",x,-y)
end

local function heading(frame,label,y)
	local fs=text(frame,"heading")
	fs:SetText(label)
	at(fs,frame,PAD,y)
	return y+20
end

local function checkRow(frame,key,label,y)
	local box=CreateFrame("CheckButton",nil,frame,"UICheckButtonTemplate")
	box:SetSize(22,22)
	at(box,frame,PAD,y)
	box.label=text(frame,"body")
	box.label:SetText(label)
	at(box.label,frame,PAD+28,y+5)
	box.settingKey=key
	box:SetScript("OnClick",function(self)
		changed(self.settingKey,self:GetChecked()and true or false)
	end)
	return box,y+ROW
end

local function tip(owner,line)
	owner:SetScript("OnEnter",function(self)
		GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
		GameTooltip:SetText(line,1,1,1,1,true)
		GameTooltip:Show()
	end)
	owner:SetScript("OnLeave",function()
		GameTooltip:Hide()
	end)
end

local function sliderRow(frame,key,label,low,high,step,y)
	local name=text(frame,"body")
	name:SetText(label)
	at(name,frame,PAD+6,y+4)
	local slider=CreateFrame("Slider",nil,frame,"OptionsSliderTemplate")
	slider:SetSize(130,16)
	at(slider,frame,SLIDER_X,y+3)
	slider:SetMinMaxValues(low,high)
	slider:SetValueStep(step)
	slider:SetObeyStepOnDrag(true)
	for _,part in ipairs({slider.Low,slider.High,slider.Text})do
		if part then
			part:SetText("")
		end
	end
	slider:SetScript("OnValueChanged",function(_,value)
		if not painting then
			changed(key,value)
		end
	end)
	slider.valueText=text(frame,"numberSmall","RIGHT")
	slider.valueText:SetWidth(36)
	slider.rowY=y
	return slider,y+ROW+4
end

local function menuRow(frame,key,label,choices,current,y)
	local name=text(frame,"body")
	name:SetText(label)
	at(name,frame,PAD+6,y+5)
	local menu=CreateFrame("DropdownButton",nil,frame,"WowStyle1DropdownTemplate")
	menu:SetWidth(MENU_W)
	at(menu,frame,SLIDER_X,y)
	local function isChosen(value)
		return current()==value
	end
	local function pick(value)
		chosenIn(key,value)
	end
	menu:SetupMenu(function(_,root)
		for _,choice in ipairs(choices())do
			root:CreateRadio(choice.label,isChosen,pick,choice.value)
		end
	end)
	return menu,y+ROW+6
end

local function rowPill(frame,label,y,onClick)
	local pill=A.pill(frame,label,onClick,ROW_PILL_W)
	pill.rowY=y
	return pill
end

local function buildSlotCard(frame,def,x,y,w)
	local card=CreateFrame("Button",nil,frame)
	card.slot=def.slot
	card:SetSize(w,44)
	at(card,frame,x,y)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	card.name=text(card,"label")
	card.name:SetText(def.name)
	card.name:SetPoint("TOPLEFT",card,"TOPLEFT",6,-4)
	card.dot=card:CreateTexture(nil,"ARTWORK")
	card.dot:SetSize(6,6)
	card.dot:SetPoint("TOPRIGHT",card,"TOPRIGHT",-6,-6)
	card.count=text(card,"body")
	card.count:SetWidth(w-12)
	card.count:SetPoint("TOPLEFT",card,"TOPLEFT",6,-17)
	card.written=text(card,"note")
	card.written:SetWidth(w-12)
	card.written:SetPoint("TOPLEFT",card,"TOPLEFT",6,-30)
	card:SetScript("OnClick",function(self)
		A.settingsChooseSlot(self.slot)
	end)
	return card
end

local function button(frame,label,w,onClick)
	return A.pill(frame,label,onClick,w)
end

local DATA_STORED_Y=PAD+36
local DATA_BACKUPS_Y=DATA_STORED_Y+92

local function columns(host)
	local dataX=math.floor((A.num(host.pageW)or HOST_W)/2)
	local inner=(A.num(host.pageW)or HOST_W)-dataX-PAD
	return dataX-COLUMN_GAP,dataX,inner,math.floor((inner-GAP)/2)
end

local function placeColumns(f)
	local leftW,dataX,inner,cardW=columns(f.host)
	local scrollW=leftW-BAR_ROOM
	f.scroll:SetSize(scrollW,A.num(f.host.pageH)or HOST_H)
	f.left:SetSize(scrollW,f.leftHeight)
	pcall(f.scroll.UpdateScrollChildRect,f.scroll)
	local left=f.left
	for _,box in ipairs(f.checks)do
		local pillX=box.pill and scrollW-PAD-(A.num(box.pill:GetWidth())or ROW_PILL_W)
		box.label:SetWidth((pillX and pillX-4 or scrollW-PAD)-PAD-28)
		if pillX then
			at(box.pill,left,pillX,box.pill.rowY)
		end
	end
	local valueX=scrollW-PAD-36
	for _,slider in ipairs(f.sliders)do
		slider:SetWidth(valueX-SLIDER_GAP-SLIDER_X)
		at(slider.valueText,left,valueX,slider.rowY+4)
	end
	at(f.newChat,left,PAD+6,f.newChat.rowY)

	at(f.outcomeDot,f,dataX,PAD+4)
	f.outcome:SetWidth(inner-10)
	at(f.outcome,f,dataX+10,PAD)
	local dy=DATA_STORED_Y
	at(f.storedHeading,f,dataX,dy)
	at(f.storedCount,f,dataX,dy+20)
	at(f.storedCap,f,dataX+60,dy+24)
	f.track:SetSize(inner,8)
	at(f.track,f,dataX,dy+42)
	at(f.fill,f,dataX,dy+42)
	at(f.band,f,dataX,dy+54)
	at(f.pruned,f,dataX,dy+66)
	f.barWidth=inner

	at(f.backupsHeading,f,dataX,DATA_BACKUPS_Y)
	for i,card in ipairs(f.slots)do
		card:SetWidth(cardW)
		card.count:SetWidth(cardW-12)
		card.written:SetWidth(cardW-12)
		at(card,f,dataX+(i-1)*(cardW+GAP),DATA_BACKUPS_Y+20)
	end
	A.fitControl(f.read,cardW)
	at(f.read,f,dataX,DATA_BACKUPS_Y+70)
	A.fitControl(f.restore,cardW)
	at(f.restore,f,dataX+cardW+GAP,DATA_BACKUPS_Y+70)

	local ry=DATA_BACKUPS_Y+102
	f.roomBox:SetSize(inner,56)
	at(f.roomBox,f,dataX,ry)
	at(f.roomHeading,f,dataX+8,ry+6)
	f.roomLine:SetWidth(inner-16)
	at(f.roomLine,f,dataX+8,ry+20)
	f.room:ClearAllPoints()
	f.room:SetPoint("BOTTOMRIGHT",f,"TOPLEFT",dataX+inner-8,-(ry+52))

	local by=(A.num(f.host.pageH)or HOST_H)-PAD-56
	f.resetBox:SetSize(inner,56)
	at(f.resetBox,f,dataX,by)
	at(f.resetHeading,f,dataX+8,by+6)
	f.resetLine:SetWidth(inner-16)
	at(f.resetLine,f,dataX+8,by+20)
	f.reset:ClearAllPoints()
	f.reset:SetPoint("BOTTOMRIGHT",f,"TOPLEFT",dataX+inner-8,-(by+52))
end

local function buildPage(host)
	local f=CreateFrame("Frame",nil,host)
	f:SetAllPoints(host)
	f.host=host
	f.checks,f.sliders={},{}

	f.scroll=CreateFrame("ScrollFrame",nil,f,"ScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
	if type(f.scroll.ScrollBar)=="table"and type(f.scroll.ScrollBar.SetHideIfUnscrollable)=="function"then
		pcall(f.scroll.ScrollBar.SetHideIfUnscrollable,f.scroll.ScrollBar,true)
	end
	local left=CreateFrame("Frame",nil,f.scroll)
	f.left=left
	f.scroll:SetScrollChild(left)

	local function check(key,label,y)
		local box,under=checkRow(left,key,label,y)
		f.checks[#f.checks+1]=box
		return box,under
	end

	local y=PAD
	y=heading(left,"Recording",y)
	f.recorded,y=check("recorded","Record on this character",y)
	tip(f.recorded,RECORD_TIP)
	y=y+GAP

	y=heading(left,"Chat",y)
	f.loginLine,y=check("loginLine","Print a line at each login",y)
	f.bestsLine,y=check("bestsLine","Chat line after a best or a milestone",y)
	f.chatMenu,y=menuRow(left,"chatWindow","Messages print in",A.chatWindowChoices,A.chatWindowChoice,y)
	f.newChat=A.pill(left,"New chat window",onNewChat,120)
	f.newChat.rowY=y
	y=y+ROW+4+GAP

	y=heading(left,"Sounds",y)
	f.sounds={}
	for _,kind in ipairs(A.soundKinds())do
		local box
		box,y=check(A.soundSetting(kind),A.soundLabel(kind),y)
		box.pill=rowPill(left,"Play",y-ROW,function()
			onPlay(kind)
		end)
		f.sounds[kind]=box
	end
	y=y+GAP

	y=heading(left,"Unit",y)
	f.tooltip,y=check("tooltip","Show what killed you on the unit tooltip",y)
	f.unitMenu,y=check("unitMenu","Unit menu entry",y)
	y=y+GAP

	y=heading(left,"Toast",y)
	f.toast,y=check("toast","Show the toast on each return to life",y)
	f.seconds,y=sliderRow(left,"toastSeconds","Seconds it stays",SECONDS_MIN,SECONDS_MAX,1,y)
	f.sliders[#f.sliders+1]=f.seconds
	y=y+GAP

	y=heading(left,"Journal",y)
	f.rememberTab,y=check("rememberTab","Remember the selected tab",y)
	f.rememberFilters,y=check("rememberFilters","Remember the search and filters",y)
	local low,high,step=A.windowScaleRange()
	f.scale,y=sliderRow(left,"windowScale","Window scale",low,high,step,y)
	f.sliders[#f.sliders+1]=f.scale
	f.largeText,y=check("largeText","Large text",y)
	f.clockMenu,y=menuRow(left,"clock","Clock",A.clockChoices,A.clockSetting,y)
	y=y+GAP

	y=heading(left,"World map",y)
	f.mapPoints,y=check("mapPoints","Points",y)
	f.mapHeatmap,y=check("mapHeatmap","Heatmap",y)
	y=y+GAP

	y=heading(left,"Minimap",y)
	f.minimap,y=check("minimapShown","Show the minimap button",y)
	f.minimap.pill=rowPill(left,"Reset position",y-ROW,function()
		A.resetMinimap()
	end)
	tip(f.minimap.pill,RESET_TIP)
	f.leftHeight=y+PAD

	f.outcomeDot=f:CreateTexture(nil,"ARTWORK")
	f.outcomeDot:SetSize(6,6)
	f.outcomeDot:SetColorTexture(A.color("fault"))
	f.outcome=text(f,"body")
	f.outcome:SetWordWrap(true)

	f.storedHeading=text(f,"heading")
	f.storedHeading:SetText("Stored deaths")
	f.storedCount=text(f,"numberLarge")
	f.storedCap=text(f,"body")
	f.track=f:CreateTexture(nil,"BORDER")
	f.track:SetColorTexture(A.color("track"))
	f.fill=f:CreateTexture(nil,"ARTWORK")
	f.fill:SetColorTexture(A.color("meterFill"))
	f.band=text(f,"body")
	f.pruned=text(f,"note")

	f.backupsHeading=text(f,"heading")
	f.backupsHeading:SetText("Backups on this character")
	local _,dataX,_,cardW=columns(host)
	f.slots={}
	for i,def in ipairs(SLOTS)do
		f.slots[i]=buildSlotCard(f,def,dataX+(i-1)*(cardW+GAP),DATA_BACKUPS_Y+20,cardW)
	end
	f.read=button(f,"Read copy",cardW,onRead)
	f.restore=button(f,"Restore copy",cardW,onRestore)

	f.roomBox=f:CreateTexture(nil,"BACKGROUND")
	f.roomBox:SetColorTexture(A.color("roomGround"))
	f.roomHeading=text(f,"label")
	f.roomHeading:SetText("Make room")
	f.roomLine=text(f,"body")
	f.roomLine:SetWordWrap(true)
	f.room=button(f,"Make room",150,onRoom)

	f.resetBox=f:CreateTexture(nil,"BACKGROUND")
	f.resetBox:SetColorTexture(A.color("faultGround"))
	f.resetHeading=text(f,"label")
	f.resetHeading:SetText("Delete every saved death")
	f.resetHeading:SetTextColor(A.color("fault"))
	f.resetLine=text(f,"body")
	f.resetLine:SetWordWrap(true)
	f.reset=button(f,"Reset",150,onReset)
	placeColumns(f)
	return f
end

local function paint(f)
	placeColumns(f)
	local values={
		toast=A.setting("toast"),
		toastSeconds=A.setting("toastSeconds"),
		mapPoints=A.setting("mapPoints"),
		mapHeatmap=A.setting("mapHeatmap"),
		tooltip=A.setting("tooltip"),
		loginLine=A.setting("loginLine"),
		minimap=A.minimapShown(),
		bestsLine=A.setting("bestsLine"),
		unitMenu=A.setting("unitMenu"),
		chatWindow=A.chatWindowChoice(),
		soundBest=A.setting("soundBest"),
		soundSaved=A.setting("soundSaved"),
		rememberTab=A.setting("rememberTab"),
		rememberFilters=A.setting("rememberFilters"),
		windowScale=A.windowScale(),
		largeText=A.setting("largeText"),
		clock=A.clockSetting(),
		recorded=A.characterRecorded(),
	}
	local boxes={
		toast=f.toast,mapPoints=f.mapPoints,mapHeatmap=f.mapHeatmap,tooltip=f.tooltip,
		loginLine=f.loginLine,minimap=f.minimap,bestsLine=f.bestsLine,unitMenu=f.unitMenu,
		soundBest=f.sounds.newBest,soundSaved=f.sounds.saved,rememberTab=f.rememberTab,
		rememberFilters=f.rememberFilters,largeText=f.largeText,recorded=f.recorded,
	}
	painting=true
	local ok,err=pcall(function()
		for key,box in pairs(boxes)do
			box:SetChecked(values[key]==true)
		end
		f.seconds:SetValue(values.toastSeconds)
		f.scale:SetValue(values.windowScale)
		f.chatMenu:GenerateMenu()
		f.clockMenu:GenerateMenu()
	end)
	painting=false
	if not ok then
		error(err,0)
	end
	f.seconds.valueText:SetText(tostring(values.toastSeconds))
	f.scale.valueText:SetText(("%d%%"):format(values.windowScale))

	f.outcome:SetText(lastOutcome or"")
	if lastOutcome and lastFault then
		f.outcomeDot:Show()
	else
		f.outcomeDot:Hide()
	end

	local db=A.db()
	local n=stored()
	local pruned=db and A.num(db.pruned)or 0
	local roomCount,size=A.roomPreview()
	local share,fraction=A.sizeShare(size)
	f.storedCount:SetText(tostring(n))
	f.storedCap:SetText(size.unloaded and(n==1 and"death"or"deaths")
		or("%s   %s of the file's room"):format(n==1 and"death"or"deaths",share))
	local filled=math.floor(f.barWidth*math.min(fraction,1)+0.5)
	if filled>0 then
		f.fill:SetSize(filled,8)
		f.fill:Show()
	else
		f.fill:Hide()
	end
	f.band:SetText(BAND_LINES[A.sizeBand(size)]or"")
	f.pruned:SetText(pruned>0 and("%d pruned, oldest first"):format(pruned)or"")

	local roomShown=roomCount~=nil and roomCount>0
	for _,part in ipairs({f.roomBox,f.roomHeading,f.roomLine,f.room})do
		if roomShown then
			part:Show()
		else
			part:Hide()
		end
	end
	local roomArmed=roomShown and roomArmedNow()
	if not roomArmed then
		roomArmedAt=nil
	end
	if roomShown then
		f.roomLine:SetText(("%s go; a pinned copy is kept"):format(count(roomCount,"oldest death")))
		f.room:SetText(roomArmed and("Click again to remove %d"):format(roomCount)or"Make room")
	end
	values.share=not size.unloaded and share or nil
	values.roomArmed=roomArmed

	values.stored=n
	for _,card in ipairs(f.slots)do
		local line,written,held=A.settingsSlotText(card.slot)
		card.count:SetText(line)
		card.written:SetText(written)
		local mine=card.slot==chosen
		card.ground:SetColorTexture(A.color(mine and"cardGroundChosen"or"cardGround"))
		card.dot:SetColorTexture(A.color("cardDot"))
		if mine then
			card.dot:Show()
		else
			card.dot:Hide()
		end
		values[card.slot=="pinned"and"pinned"or"latest"]=held
	end
	values.slot=chosen

	local restoreLive=restoreArmedNow()
	if restoreLive then
		f.restore:Enable()
	else
		f.restore:Disable()
	end
	values.restoreArmed=restoreLive

	local armed=resetArmedNow()
	if not armed then
		resetArmedAt=nil
	end
	f.reset:SetText(armed and("Click again to delete %d"):format(n)or"Reset")
	if n>0 and not A.backupAvailable()then
		f.resetLine:SetText(("%s; this client cannot keep a copy, so reset is refused"):format(count(n,"death")))
	else
		f.resetLine:SetText(("%s; a pinned copy is kept"):format(count(n,"death")))
	end
	values.resetArmed=armed
	return values
end

function A.paintSettingsPage(host)
	if not page then
		local ok,built=pcall(buildPage,host)
		if not ok then
			A.drop("build:settings-tab",built)
			return false
		end
		page=built
	end
	local ok,values=pcall(paint,page)
	if not ok then
		A.drop("paint:settings-tab",values)
		A.trace("settings",{state="failed"},"data")
		return false
	end
	A.trace("settings",{
		state="painted",
		toast=values.toast,
		toastSeconds=values.toastSeconds,
		mapPoints=values.mapPoints,
		mapHeatmap=values.mapHeatmap,
		tooltip=values.tooltip,
		loginLine=values.loginLine,
		minimap=values.minimap,
		bestsLine=values.bestsLine,
		unitMenu=values.unitMenu,
		chatWindow=values.chatWindow,
		soundBest=values.soundBest,
		soundSaved=values.soundSaved,
		rememberTab=values.rememberTab,
		rememberFilters=values.rememberFilters,
		windowScale=values.windowScale,
		largeText=values.largeText,
		clock=values.clock,
		recorded=values.recorded,
		stored=values.stored,
		latest=values.latest,
		pinned=values.pinned,
		slot=values.slot,
		restoreArmed=values.restoreArmed,
		resetArmed=values.resetArmed,
		share=values.share,
		roomArmed=values.roomArmed,
	},"data")
	return true
end

function A.paintSettingsPageShown()
	if page and A.journalTab()=="settings"then
		A.paintSettingsPage(page.host)
	end
end

function A.settingsScrollTo(where)
	if not page then
		return nil
	end
	local scroll=page.scroll
	pcall(scroll.UpdateScrollChildRect,scroll)
	local ok,range=pcall(scroll.GetVerticalScrollRange,scroll)
	range=ok and A.num(range)or 0
	local offset=where=="foot"and range or 0
	pcall(scroll.SetVerticalScroll,scroll,offset)
	return offset,range
end

function A.leaveSettingsPage()
	restoreRead,resetArmedAt,roomArmedAt=nil,nil,nil
	lastOutcome,lastFault=nil,nil
	if page then
		pcall(page.scroll.SetVerticalScroll,page.scroll,0)
	end
end
