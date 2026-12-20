-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local page

local PAD,LIST_GAP,FIND_H=8,12,20

local HOST_W,HOST_H=616,456

local BAR_ROOM=16

local HEADER_H,OUTCOME_H=26,18

local SECONDS_MIN,SECONDS_MAX=3,30

local PAGES={
	{value="general",label="General"},
	{value="appearance",label="Appearance"},
	{value="alerts",label="Alerts"},
	{value="killers",label="Killers"},
	{value="map",label="World map"},
	{value="recording",label="Recording"},
	{value="data",label="Data and backups"},
}

local PAGE_LABEL={}
for _,entry in ipairs(PAGES)do
	PAGE_LABEL[entry.value]=entry.label
end

local chosenPage="general"
local findText=""
local scrollTop=false

local PLAY_LINES={
	muted="the game's sound is off or a cutscene is playing, so nothing played",
	throttled="that sound just played. Try again in a moment",
	["no-call"]="the game did not take the sound, so nothing played",
	["no-id"]="this game has no such sound, so nothing played",
}

local RESET_WINDOW=5

local BAND_LINES={caution="past half the limit",loss="past four fifths: the file can be lost at the limit"}

local SLOTS={{slot="current",name="Latest"},{slot="pinned",name="Pinned"}}

local chosen="current"
local restoreRead
local resetArmedAt,roomArmedAt
local lastOutcome,lastFault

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

local GETTERS={
	minimapShown=function()return A.minimapShown()end,
	recorded=function()return A.characterRecorded()end,
	chatWindow=function()return A.chatWindowChoice()end,
	clock=function()return A.clockSetting()end,
	theme=function()return A.theme()end,
	typePalette=function()return A.typePalette()end,
	denseRows=function()return A.denseRows()end,
	windowScale=function()return A.windowScale()end,
	toastLocked=function()return A.toastLocked()end,
}

local function read(key)
	local getter=GETTERS[key]
	if getter then
		return getter()
	end
	return A.setting(key)
end

local function changed(key,value)
	local ok,why=A.writable()
	if key=="minimapShown"then
		A.setMinimapShown(value)
	elseif key=="toastLocked"then
		A.setToastLocked(value)
	elseif key=="denseRows"then
		A.chooseDenseRows(value,"settings")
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
	if key=="mapMarker"or key=="mapMarkerColor"or key=="toastRightClick"then
		changed(key,value)
		return
	end
	local ok,why=A.writable()
	if not ok then
		outcome(A.refusedText(why),true)
		return
	end
	if key=="chatWindow"then
		if not A.setChatWindowChoice(value)then
			outcome("that chat window could not be chosen",true)
		end
	elseif key=="theme"then
		A.chooseTheme(value,"settings")
	elseif key=="typePalette"then
		A.setTypePalette(value,"settings")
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

local RECORD_TIP="Record deaths on the character you are logged in on. Off stops recording on this "
	.."character alone, and the deaths already stored stay shown."
local RESET_TIP="Put the minimap button back at its default place and show it."

local CARDS={
	{page="general",title="MINIMAP AND LOGIN",rows={
		{kind="switch",key="minimapShown",label="Minimap button",
			tip="Show the minimap button.",
			find="minimap icon show hide"},
		{kind="action",key="minimapPosition",label="Minimap position",
			tip="Where the minimap button sits: its angle on the minimap's edge, or free after a Shift-drag. "
				..RESET_TIP,
			find="minimap icon place move",
			figure=function()return A.minimapPositionText()end,
			button={text="Reset",tip=RESET_TIP,click=function()A.resetMinimap()end}},
		{kind="switch",key="loginLine",label="Print a line at each login",
			tip="Print a line at each login, naming the version or what the login found."},
		{kind="menu",key="chatWindow",label="Messages print in",
			tip="The chat window DeathHistory's lines print in.",find="chat window",
			choices=function()return A.chatWindowChoices()end,
			button={text="New chat window",tip="Open a chat window named DeathHistory.",click=onNewChat}},
	}},
	{page="general",title="WINDOWS",rows={
		{kind="switch",key="rememberTab",label="Remember the selected tab",
			tip="Remember the selected tab, so the journal opens on it."},
		{kind="switch",key="rememberFilters",label="Remember the search and filters",
			tip="Remember the search and filters, so the journal opens on them."},
		{kind="action",key="windowReset",label="Window position and size",
			tip="Put the journal back at the center of the screen at its default size.",
			find="journal move size center",
			button={text="Reset",click=function()A.resetJournalGeometry()end}},
	}},
	{page="appearance",title="APPEARANCE",rows={
		{kind="stepper",key="windowScale",label="Scale",find="window scale size",
			tip="The journal's scale, in steps of 5%.",suffix="%",
			range=function()return A.windowScaleRange()end},
		{kind="switch",key="largeText",label="Large text",
			tip="Draw the journal's words and figures one size larger."},
		{kind="menu",key="clock",label="Clock",
			tip="Which clock the journal's times use.",find="time 12 24 hour",
			choices=function()return A.clockChoices()end},
		{kind="menu",key="theme",label="Look",find="theme dark flat blizzard",
			tip="The journal's look: the game's frame art, or a flat dark panel.",
			choices=function()return A.themeChoices()end},
		{kind="switch",key="denseRows",label="Dense rows",find="dense compact rows",
			tip="Draw the Deaths and Instances rows two thirds as tall, so more of them fit."},
		{kind="menu",key="typePalette",label="Death type colors",find="color colorblind palette type",
			tip="The colors each death type draws in: the standard set, or one told apart under color blindness.",
			choices=function()return A.typePaletteChoices()end},
	}},
	{page="alerts",title="AFTER A DEATH",rows={
		{kind="switch",key="toast",find="toast show popup return"},
		{kind="stepper",key="toastSeconds",label="Seconds it stays",parent="toast",suffix="",
			tip="How many seconds the toast stays, from 3 to 30.",
			range=function()return SECONDS_MIN,SECONDS_MAX,1 end},
		{kind="menu",key="toastRightClick",label="Right-click on the toast",parent="toast",
			tip="What a right click on the toast does: open the journal on that death, or put the toast away.",
			find="right click dismiss close hide open",
			choices=function()return A.toastRightClickChoices()end},
		{kind="switch",key="toastLocked",label="Lock the toast in place",find="move drag",
			tip="Lock the toast where it is. Off lets a toast be dragged; Preview draws a sample to drag.",
			button={text="Preview",tip="Draw a sample toast where the toast sits, to drag while unlocked.",
				click=function()A.toastPreview()end}},
		{kind="action",key="toastPosition",label="Toast position",find="move drag place",
			tip="Put the toast back at the top center of the screen.",
			button={text="Reset",click=function()A.resetToastPosition()end}},
		{kind="switch",key="bestsLine",find="line after"},
	}},
	{page="alerts",title="SOUNDS",rows={
		{kind="switch",key="soundBest",sound="newBest",find="sound play death sets"},
		{kind="switch",key="soundSaved",label="A death is recorded",sound="saved",
			find="sound play"},
	}},
	{page="killers",title="WHERE KILLERS SHOW",rows={
		{kind="switch",key="tooltip",find="lines"},
		{kind="switch",key="unitMenu",label="Right-click menu entry",
			tip="Add a unit menu entry that opens the journal's deaths to the unit."},
	}},
	{page="map",title="WORLD MAP",rows={
		{kind="switch",key="mapPoints",label="Points",find="world map",
			tip="Points on the world map, one for each saved death with a position."},
		{kind="switch",key="mapHeatmap",label="Heatmap",find="world map",
			tip="Heatmap on the world map, a glow where deaths gather, deepest red at the busiest place."},
		{kind="menu",key="mapMarker",label="Marker",find="world map icon skull gravestone cross dot",
			tip="The marker each death draws on the world map.",
			choices=function()return A.MAP_MARKERS end},
		{kind="menu",key="mapMarkerColor",label="Marker color",find="world map tint",
			tip="The color each marker draws in: its death type's, or one color for all.",
			choices=function()return A.MAP_MARKER_COLORS end},
	}},
	{page="recording",title="WHAT IS RECORDED",rows={
		{kind="switch",key="recorded",label="Record on this character",tip=RECORD_TIP},
	}},
}

for _,card in ipairs(CARDS)do
	for _,row in ipairs(card.rows)do
		local label,tip=A.settingText(row.key)
		if label then
			row.label,row.tip=label,tip
		end
	end
end

local function showTip(owner,spec)
	if not GameTooltip or not spec.tip then
		return
	end
	pcall(function()
		local r,g,b=A.color("text")
		GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
		A.styleTooltip(GameTooltip)
		GameTooltip:SetText(spec.tip,r,g,b,1,true)
		GameTooltip:Show()
	end)
end

local function hideTip()
	A.hideTooltip()
end

local function hoverTip(control,spec)
	pcall(control.HookScript,control,"OnEnter",function(self)
		showTip(self,spec)
	end)
	pcall(control.HookScript,control,"OnLeave",hideTip)
end

local function edges(frame,colorName)
	local out={}
	for i=1,4 do
		out[i]=frame:CreateTexture(nil,"BORDER")
		A.paint(out[i],colorName)
	end
	out[1]:SetPoint("TOPLEFT")
	out[1]:SetPoint("TOPRIGHT")
	out[1]:SetHeight(1)
	out[2]:SetPoint("BOTTOMLEFT")
	out[2]:SetPoint("BOTTOMRIGHT")
	out[2]:SetHeight(1)
	out[3]:SetPoint("TOPLEFT")
	out[3]:SetPoint("BOTTOMLEFT")
	out[3]:SetWidth(1)
	out[4]:SetPoint("TOPRIGHT")
	out[4]:SetPoint("BOTTOMRIGHT")
	out[4]:SetWidth(1)
	return out
end

local function buildCard(f,title,groundName,edgeName,titleColor)
	local card=CreateFrame("Frame",nil,f.pane)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	A.paint(card.ground,groundName or"inset")
	card.edges=edges(card,edgeName or"insetEdge")
	card.heading=A.roleText(card,"cardHead")
	card.heading:SetWordWrap(false)
	card.heading:SetPoint("LEFT",card,"TOPLEFT",A.metric("setCardPad"),-A.metric("cardHead")/2)
	card.heading:SetText(title)
	if titleColor then
		A.paint(card.heading,titleColor,"text")
	end
	card.headRule=card:CreateTexture(nil,"BORDER")
	card.headRule:SetPoint("TOPLEFT",card,"TOPLEFT",0,-A.metric("cardHead"))
	card.headRule:SetPoint("TOPRIGHT",card,"TOPRIGHT",0,-A.metric("cardHead"))
	card.headRule:SetHeight(1)
	A.paint(card.headRule,"hairline")
	card.rows={}
	return card
end

local function atRight(row,control,beside)
	control:ClearAllPoints()
	if beside then
		control:SetPoint("RIGHT",beside,"LEFT",-A.metric("pillGap"),0)
	else
		control:SetPoint("RIGHT",row,"RIGHT",-A.metric("setCardPad"),0)
	end
end

local function buildRow(card,spec)
	local row=CreateFrame("Frame",nil,card)
	row.card,row.spec,row.key=card,spec,spec.key
	row.rowHeight=A.metric("cardRow")
	row:SetHeight(row.rowHeight)
	row.sub=spec.parent~=nil
	row.indent=A.metric("setCardPad")+(row.sub and A.metric("cardIndent")or 0)
	row.controls,row.figures={},{}

	row.label=A.roleText(row,row.sub and"cardLabel"or"cardText")
	row.label:SetWordWrap(false)
	row.label:SetPoint("LEFT",row,"LEFT",row.indent,0)
	row.label:SetText(spec.label)
	row.find=((spec.label or"").." "..(spec.find or"").." "..(spec.button and spec.button.text or"")):lower()

	if row.sub then
		row.childRule=row:CreateTexture(nil,"ARTWORK")
		row.childRule:SetWidth(2)
		row.childRule:SetPoint("TOPLEFT",row,"TOPLEFT",A.metric("setCardPad"),0)
		row.childRule:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",A.metric("setCardPad"),0)
		A.paint(row.childRule,"hairline")
	end
	row.rule=row:CreateTexture(nil,"BORDER")
	row.rule:SetPoint("BOTTOMLEFT",row,"BOTTOMLEFT",0,0)
	row.rule:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0)
	row.rule:SetHeight(1)
	A.paint(row.rule,"divider")

	row:EnableMouse(true)
	row:SetScript("OnEnter",function(self)
		showTip(self,spec)
	end)
	row:SetScript("OnLeave",hideTip)
	card.rows[#card.rows+1]=row
	return row
end

local function rowButton(row,def,beside)
	local button=A.pill(row,def.text,def.click,A.metric("actionMin"))
	atRight(row,button,beside)
	hoverTip(button,{tip=def.tip or row.spec.tip})
	row.controls[#row.controls+1]=button
	return button
end

local function buildSwitch(f,card,spec)
	local row=buildRow(card,spec)
	local toggle=A.toggle(row)
	atRight(row,toggle)
	toggle.spec,toggle.row=spec,row
	row.toggle=toggle
	row.controls[#row.controls+1]=toggle
	toggle:SetScript("OnClick",function(self)
		local wanted=self:GetChecked()and true or false
		changed(spec.key,wanted)
		if read(spec.key)~=wanted then
			A.repaintSettingsTab()
		end
	end)
	hoverTip(toggle,spec)
	local before=toggle.word
	if spec.sound then
		spec.tip=A.soundLabel(spec.sound)
		row.play=rowButton(row,{text="Play",tip="Play this sound now, whatever its switch says.",
			click=function()onPlay(spec.sound)end},before)
		before=row.play
	end
	if spec.button then
		row.button=rowButton(row,spec.button,before)
	end
	f.switches[#f.switches+1]=row
	return row
end

local function buildStepper(f,card,spec)
	local row=buildRow(card,spec)
	local function step(by)
		if row.inert then
			return
		end
		local min,max,size=spec.range()
		local want=(read(spec.key)or 0)+by*size
		if want<min or want>max then
			return
		end
		changed(spec.key,want)
	end
	row.plus=A.pill(row,"+",function()step(1)end,A.metric("stepMin"))
	atRight(row,row.plus)
	row.figure=A.roleText(row,"numberSmall",nil,"CENTER")
	row.figure:SetWidth(A.metric("stepFigure"))
	row.figure:SetWordWrap(false)
	atRight(row,row.figure,row.plus)
	row.minus=A.pill(row,"-",function()step(-1)end,A.metric("stepMin"))
	atRight(row,row.minus,row.figure)
	row.controls[#row.controls+1]=row.minus
	row.controls[#row.controls+1]=row.plus
	row.figures[#row.figures+1]=row.figure
	hoverTip(row.minus,spec)
	hoverTip(row.plus,spec)
	f.steppers[#f.steppers+1]=row
	return row
end

local function buildMenu(f,card,spec)
	local row=buildRow(card,spec)
	row.menu=A.dropdown(row,spec.choices(),function(value)
		chosenIn(spec.key,value)
	end)
	atRight(row,row.menu)
	row.controls[#row.controls+1]=row.menu
	hoverTip(row.menu,spec)
	if spec.button then
		row.button=rowButton(row,spec.button,row.menu)
	end
	f.menus[#f.menus+1]=row
	return row
end

local function buildAction(f,card,spec)
	local row=buildRow(card,spec)
	row.button=rowButton(row,spec.button)
	if spec.figure then
		row.figure=A.roleText(row,"numberSmall",nil,"RIGHT")
		row.figure:SetWordWrap(false)
		atRight(row,row.figure,row.button)
		row.figures[#row.figures+1]=row.figure
	end
	f.actions[#f.actions+1]=row
	return row
end

local BUILDERS={
	switch=function(f,card,spec)
		f.byKey[spec.key]=buildSwitch(f,card,spec)
	end,
	stepper=function(f,card,spec)
		f.byKey[spec.key]=buildStepper(f,card,spec)
	end,
	menu=function(f,card,spec)
		f.byKey[spec.key]=buildMenu(f,card,spec)
	end,
	action=function(f,card,spec)
		f.byKey[spec.key]=buildAction(f,card,spec)
	end,
}

local function figureWidth(row)
	local min,max=row.spec.range()
	local suffix=row.spec.suffix or""
	return math.max(A.metric("stepFigure"),A.measureText(row.figure,("%d%s"):format(min,suffix)),
		A.measureText(row.figure,("%d%s"):format(max,suffix)))
end

local function paintStepper(row)
	local min,max=row.spec.range()
	local at=read(row.spec.key)or min
	A.styleRole(row.figure,"numberSmall",row.inert and"dimmer"or"text")
	row.figure:SetWidth(figureWidth(row))
	row.figure:SetText(("%d%s"):format(at,row.spec.suffix or""))
	if not row.inert then
		pcall(at<=min and row.minus.Disable or row.minus.Enable,row.minus)
		pcall(at>=max and row.plus.Disable or row.plus.Enable,row.plus)
	end
end

local function setInert(row,inert)
	row.inert=inert
	if inert then
		for _,control in ipairs(row.controls)do
			pcall(control.Disable,control)
		end
	else
		for _,control in ipairs(row.controls)do
			pcall(control.Enable,control)
		end
	end
	for _,region in ipairs(row.figures)do
		A.styleRole(region,"numberSmall",inert and"dimmer"or"text")
	end
	local live=row.sub and"dim"or"text"
	A.styleRole(row.label,row.sub and"cardLabel"or"cardText",inert and"dimmer"or live)
end

local function layoutCard(card,query)
	local y=A.metric("cardHead")
	local keep,parents={},{}
	for _,row in ipairs(card.rows)do
		if query==""or(" "..row.find):find(" "..query,1,true)~=nil then
			keep[row]=true
			if row.spec.parent then
				parents[row.spec.parent]=true
			end
		end
	end
	for _,row in ipairs(card.rows)do
		if parents[row.key]then
			keep[row]=true
		end
	end
	local kept,inert=0,0
	for _,row in ipairs(card.rows)do
		if keep[row]then
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT",card,"TOPLEFT",0,-y)
			row:SetPoint("TOPRIGHT",card,"TOPRIGHT",0,-y)
			row:Show()
			y=y+row.rowHeight
			kept=kept+1
			if row.inert then
				inert=inert+1
			end
		else
			row:Hide()
		end
	end
	if kept==0 then
		card:Hide()
		return 0,0,0
	end
	card:SetHeight(y)
	card:Show()
	return y,kept,inert
end

local function place(card,pane,y)
	card:ClearAllPoints()
	card:SetPoint("TOPLEFT",pane,"TOPLEFT",0,-y)
	card:SetPoint("TOPRIGHT",pane,"TOPRIGHT",0,-y)
end

local FIGURE_Y,BAR_Y,BAND_Y,COUNT_Y,PRUNED_Y,CARD_FOOT=12,50,64,80,96,28
local SLOT_H=44

local function metrics(f,listW)
	local hostW,hostH=A.num(f.host.pageW)or HOST_W,A.num(f.host.pageH)or HOST_H
	local x0=listW+LIST_GAP
	local rightW=hostW-x0-PAD
	local top=PAD+HEADER_H+OUTCOME_H
	return x0,rightW,top,hostH-top-PAD
end

local function layoutRows(f)
	local y,rowsKept,inertKept=0,0,0
	local pagesKept={}
	for _,card in ipairs(f.cards)do
		local show=findText~=""or card.page==chosenPage
		local height,rows,inert=0,0,0
		if show then
			height,rows,inert=layoutCard(card,findText)
		else
			card:Hide()
		end
		if height>0 then
			if rowsKept>0 then
				y=y+A.metric("setCardGap")
			end
			place(card,f.pane,y)
			y=y+height
			rowsKept=rowsKept+rows
			inertKept=inertKept+inert
			pagesKept[card.page]=true
		end
	end
	return y,rowsKept,inertKept,pagesKept
end

local function layoutData(f,viewport,roomShown)
	local y=0
	local order={f.storedCard,f.backupCard}
	if roomShown then
		order[#order+1]=f.roomCard
	end
	if not roomShown then
		f.roomCard:Hide()
	end
	for _,card in ipairs(order)do
		if y>0 then
			y=y+A.metric("setCardGap")
		end
		place(card,f.pane,y)
		card:Show()
		y=y+card.fullHeight
	end
	y=y+A.metric("setCardGap")
	local foot=math.max(y,viewport-f.eraseCard.fullHeight)
	place(f.eraseCard,f.pane,foot)
	f.eraseCard:Show()
	f.eraseTop,f.roomBottom=foot,roomShown and(y-A.metric("setCardGap"))or nil
	return foot+f.eraseCard.fullHeight
end

local function placeFrame(f)
	local listW=A.sizeSectionList(f.list)
	local x0,rightW,top,viewport=metrics(f,listW)
	f.find:ClearAllPoints()
	f.find:SetPoint("TOPLEFT",f,"TOPLEFT",PAD,-PAD)
	f.find:SetSize(listW-PAD*2,FIND_H)
	f.header:ClearAllPoints()
	f.header:SetPoint("TOPLEFT",f,"TOPLEFT",x0,-PAD)
	f.outcomeDot:ClearAllPoints()
	f.outcomeDot:SetPoint("TOPLEFT",f,"TOPLEFT",x0,-(PAD+HEADER_H+5))
	f.outcome:ClearAllPoints()
	f.outcome:SetPoint("TOPLEFT",f,"TOPLEFT",x0+10,-(PAD+HEADER_H))
	f.outcome:SetWidth(rightW-10)
	f.scroll:ClearAllPoints()
	f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",x0,-top)
	f.scroll:SetSize(rightW-BAR_ROOM,viewport)
	f.pane:SetWidth(rightW-BAR_ROOM)
	return viewport
end

local function buildSlotCard(parent,def)
	local card=CreateFrame("Button",nil,parent)
	card.slot=def.slot
	card:SetHeight(SLOT_H)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	card.edges=edges(card,"insetEdge")
	card.name=A.roleText(card,"label")
	card.name:SetText(def.name)
	card.name:SetPoint("TOPLEFT",card,"TOPLEFT",6,-4)
	card.dot=card:CreateTexture(nil,"ARTWORK")
	card.dot:SetSize(6,6)
	card.dot:SetPoint("TOPRIGHT",card,"TOPRIGHT",-6,-6)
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

local function buildData(f)
	local head=A.metric("cardHead")
	local pad=A.metric("setCardPad")

	local sc=buildCard(f,"STORED DEATHS")
	sc.fullHeight=head+PRUNED_Y+CARD_FOOT
	sc:SetHeight(sc.fullHeight)
	f.storedFigure=A.roleText(sc,"numberHuge")
	f.storedFigure:SetWordWrap(false)
	f.storedFigure:SetPoint("TOPLEFT",sc,"TOPLEFT",pad,-(head+FIGURE_Y))
	f.track=sc:CreateTexture(nil,"BORDER")
	A.paint(f.track,"track")
	f.track:SetPoint("TOPLEFT",sc,"TOPLEFT",pad,-(head+BAR_Y))
	f.track:SetPoint("TOPRIGHT",sc,"TOPRIGHT",-pad,-(head+BAR_Y))
	f.track:SetHeight(8)
	f.fill=sc:CreateTexture(nil,"ARTWORK")
	A.paint(f.fill,"meterFill")
	f.fill:SetPoint("TOPLEFT",f.track,"TOPLEFT",0,0)
	f.fill:SetHeight(8)
	f.band=A.roleText(sc,"body")
	f.band:SetWordWrap(false)
	f.band:SetPoint("TOPLEFT",sc,"TOPLEFT",pad,-(head+BAND_Y))
	f.storedCount=A.roleText(sc,"body")
	f.storedCount:SetWordWrap(false)
	f.storedCount:SetPoint("TOPLEFT",sc,"TOPLEFT",pad,-(head+COUNT_Y))
	f.pruned=A.roleText(sc,"note")
	f.pruned:SetWordWrap(false)
	f.pruned:SetPoint("TOPLEFT",sc,"TOPLEFT",pad,-(head+PRUNED_Y))
	f.storedCard=sc

	local bc=buildCard(f,"BACK UP AND RESTORE")
	bc.fullHeight=head+pad+SLOT_H+8+A.metric("controlHeight")+pad
	bc:SetHeight(bc.fullHeight)
	f.slots={}
	for i,def in ipairs(SLOTS)do
		local card=buildSlotCard(bc,def)
		if i==1 then
			card:SetPoint("TOPLEFT",bc,"TOPLEFT",pad,-(head+pad))
			card:SetPoint("TOPRIGHT",bc,"TOP",-4,-(head+pad))
		else
			card:SetPoint("TOPLEFT",bc,"TOP",4,-(head+pad))
			card:SetPoint("TOPRIGHT",bc,"TOPRIGHT",-pad,-(head+pad))
		end
		f.slots[i]=card
	end
	f.read=A.pill(bc,"Read copy",onRead,A.metric("actionMin"))
	f.read:SetPoint("TOPLEFT",bc,"TOPLEFT",pad,-(head+pad+SLOT_H+8))
	f.read:SetPoint("TOPRIGHT",bc,"TOP",-4,-(head+pad+SLOT_H+8))
	f.restore=A.pill(bc,"Restore copy",onRestore,A.metric("actionMin"))
	f.restore:SetPoint("TOPLEFT",bc,"TOP",4,-(head+pad+SLOT_H+8))
	f.restore:SetPoint("TOPRIGHT",bc,"TOPRIGHT",-pad,-(head+pad+SLOT_H+8))
	f.backupCard=bc

	local rc=buildCard(f,"MAKE ROOM","roomGround")
	rc.fullHeight=head+A.metric("cardRow")
	rc:SetHeight(rc.fullHeight)
	f.roomLine=A.roleText(rc,"cardText")
	f.roomLine:SetWordWrap(false)
	f.roomLine:SetPoint("LEFT",rc,"TOPLEFT",pad,-(head+A.metric("cardRow")/2))
	f.room=A.pill(rc,"Make room",onRoom,150)
	f.room:SetPoint("RIGHT",rc,"TOPRIGHT",-pad,-(head+A.metric("cardRow")/2))
	f.roomCard=rc

	local ec=buildCard(f,"ERASE EVERYTHING STORED","faultGround","fault","fault")
	ec.fullHeight=head+A.metric("cardRow")
	ec:SetHeight(ec.fullHeight)
	f.resetLine=A.roleText(ec,"cardText")
	f.resetLine:SetWordWrap(false)
	f.resetLine:SetPoint("LEFT",ec,"TOPLEFT",pad,-(head+A.metric("cardRow")/2))
	f.reset=A.pill(ec,"Reset",onReset,150)
	f.reset:SetPoint("RIGHT",ec,"TOPRIGHT",-pad,-(head+A.metric("cardRow")/2))
	f.eraseCard=ec
end

local function choosePage(value)
	if PAGE_LABEL[value]==nil then
		return
	end
	if value~="data"or chosenPage~="data"then
		restoreRead,resetArmedAt,roomArmedAt=nil,nil,nil
	end
	chosenPage=value
	findText=""
	scrollTop=true
	if page then
		page.find:SetText("")
	end
	A.repaintSettingsTab()
end

local function buildPage(host)
	local f=CreateFrame("Frame",nil,host)
	f:SetAllPoints(host)
	f.host=host
	f.switches,f.steppers,f.menus,f.actions,f.cards,f.byKey={},{},{},{},{},{}
	local function endPreview()
		A.endToastPreview()
	end
	pcall(host.HookScript,host,"OnHide",endPreview)
	f:SetScript("OnHide",endPreview)

	f.list=A.sectionList(f,PAGES,function(value)
		choosePage(value)
	end)
	f.list.choices=PAGES
	A.sizeSectionList(f.list)

	f.find=A.entry(f)
	f.find:SetScript("OnTextChanged",function(self)
		local held=(self:GetText()or""):lower():gsub("^%s+",""):gsub("%s+$","")
		if held~=findText then
			findText=held
			scrollTop=true
			A.repaintSettingsTab()
		end
	end)
	A.entryPlaceholder(f.find,"find a setting")

	f.header=A.roleText(f,"headingLarge")
	f.outcomeDot=f:CreateTexture(nil,"ARTWORK")
	f.outcomeDot:SetSize(6,6)
	A.paint(f.outcomeDot,"fault")
	f.outcome=A.roleText(f,"body")
	f.outcome:SetWordWrap(false)

	f.scroll=CreateFrame("ScrollFrame",nil,f,"ScrollFrameTemplate")
	if type(f.scroll.ScrollBar)=="table"and type(f.scroll.ScrollBar.SetHideIfUnscrollable)=="function"then
		pcall(f.scroll.ScrollBar.SetHideIfUnscrollable,f.scroll.ScrollBar,true)
	end
	f.pane=CreateFrame("Frame",nil,f.scroll)
	f.scroll:SetScrollChild(f.pane)

	for _,def in ipairs(CARDS)do
		local card=buildCard(f,def.title)
		card.page=def.page
		for _,spec in ipairs(def.rows)do
			BUILDERS[spec.kind](f,card,spec)
		end
		f.cards[#f.cards+1]=card
	end
	buildData(f)
	return f
end

local function layoutList(f,pagesKept)
	local row=A.metric("optionsRow")
	local y=0
	for _,child in ipairs(f.list.children)do
		if findText==""or pagesKept[child.segmentValue]then
			child:ClearAllPoints()
			child:SetPoint("TOPLEFT",f.list,"TOPLEFT",0,-y)
			child:SetPoint("TOPRIGHT",f.list,"TOPRIGHT",0,-y)
			child:Show()
			y=y+row
		else
			child:Hide()
		end
	end
	f.list:ClearAllPoints()
	f.list:SetPoint("TOPLEFT",f,"TOPLEFT",0,-(PAD+FIND_H+6))
	f.list:SetHeight(math.max(y,row))
	A.setSegmentChosen(f.list,findText==""and chosenPage or nil)
end

local function paintData(f,values)
	local db=A.db()
	local n=stored()
	local pruned=db and A.num(db.pruned)or 0
	local roomCount,size=A.roomPreview()
	local share,fraction=A.sizeShare(size)
	local band=A.sizeBand(size)
	f.storedFigure:SetText(size.unloaded and tostring(n)or share)
	A.paint(f.storedFigure,band=="loss"and"fault"or(band=="caution"and"label"or"text"),"text")
	local barWidth=(A.num(f.pane:GetWidth())or 0)-A.metric("setCardPad")*2
	local filled=math.floor(math.max(barWidth,0)*math.min(fraction,1)+0.5)
	if filled>0 then
		f.fill:SetWidth(filled)
		f.fill:Show()
	else
		f.fill:Hide()
	end
	f.band:SetText(BAND_LINES[band]or"")
	f.storedCount:SetText(size.unloaded and count(n,"death")or("%s, %s of the file's room"):format(count(n,"death"),share))
	f.pruned:SetText(pruned>0 and("%d pruned, oldest first"):format(pruned)or"")

	local roomShown=roomCount~=nil and roomCount>0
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
		A.paint(card.ground,mine and"cardGroundChosen"or"cardGround")
		for i=1,#card.edges do
			A.paint(card.edges[i],mine and"accent"or"insetEdge")
		end
		A.paint(card.dot,"cardDot")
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
	return roomShown
end

local function paint(f)
	local viewport=placeFrame(f)
	local values={
		toast=A.setting("toast"),
		toastSeconds=A.setting("toastSeconds"),
		toastRightClick=A.setting("toastRightClick"),
		mapPoints=A.setting("mapPoints"),
		mapHeatmap=A.setting("mapHeatmap"),
		mapMarker=A.setting("mapMarker"),
		mapMarkerColor=A.setting("mapMarkerColor"),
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
		theme=A.theme(),
		types=A.typePalette(),
		dense=A.denseRows(),
	}
	for _,row in ipairs(f.switches)do
		row.toggle:SetChecked(read(row.key)==true)
	end
	for _,row in ipairs(f.steppers)do
		setInert(row,row.spec.parent~=nil and read(row.spec.parent)~=true)
		paintStepper(row)
	end
	for _,row in ipairs(f.menus)do
		A.setDropdownChoices(row.menu,row.spec.choices(),read(row.key))
		setInert(row,row.spec.parent~=nil and read(row.spec.parent)~=true)
	end
	for _,row in ipairs(f.actions)do
		if row.figure then
			A.styleRole(row.figure,"numberSmall","text")
			row.figure:SetText(row.spec.figure()or"")
		end
	end

	f.outcome:SetText(lastOutcome or"")
	if lastOutcome and lastFault then
		f.outcomeDot:Show()
	else
		f.outcomeDot:Hide()
	end

	local roomShown=paintData(f,values)
	local dataPage=findText==""and chosenPage=="data"
	local content,rowsKept,inertKept,pagesKept
	if dataPage then
		rowsKept,inertKept,pagesKept=0,0,{}
		for _,card in ipairs(f.cards)do
			card:Hide()
		end
		pagesKept.data=true
		content=layoutData(f,viewport,roomShown)
	else
		for _,card in ipairs({f.storedCard,f.backupCard,f.roomCard,f.eraseCard})do
			card:Hide()
		end
		content,rowsKept,inertKept,pagesKept=layoutRows(f)
	end
	layoutList(f,pagesKept)
	f.header:SetText(findText==""and PAGE_LABEL[chosenPage]or"Find")

	f.pane:SetHeight(math.max(content,viewport))
	pcall(f.scroll.UpdateScrollChildRect,f.scroll)
	if scrollTop then
		scrollTop=false
		pcall(f.scroll.SetVerticalScroll,f.scroll,0)
	end

	values.page=findText==""and chosenPage or"find"
	values.find=#findText
	local kept=0
	for _ in pairs(pagesKept)do
		kept=kept+1
	end
	values.pages=kept
	values.rows=dataPage and 0 or rowsKept
	values.inert=inertKept
	values.content=content
	values.room=viewport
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
		page=values.page,
		find=values.find,
		pages=values.pages,
		rows=values.rows,
		inert=values.inert,
		content=values.content,
		room=values.room,
		toast=values.toast,
		toastSeconds=values.toastSeconds,
		toastRightClick=values.toastRightClick,
		mapPoints=values.mapPoints,
		mapHeatmap=values.mapHeatmap,
		mapMarker=values.mapMarker,
		mapMarkerColor=values.mapMarkerColor,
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
		theme=values.theme,
		types=values.types,
		dense=values.dense,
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

function A.settingsPageWords()
	local words={}
	for i,entry in ipairs(PAGES)do
		words[i]=entry.value
	end
	return words
end

function A.openSettingsPage(word)
	if word~=nil and PAGE_LABEL[word]==nil then
		return false,("%q is no settings page; the pages are %s"):format(word,table.concat(A.settingsPageWords(),", "))
	end
	if word~=nil then
		if word~=chosenPage then
			restoreRead,resetArmedAt,roomArmedAt=nil,nil,nil
		end
		chosenPage,findText,scrollTop=word,"",true
		if page then
			page.find:SetText("")
		end
	end
	local opened=A.openJournal(nil,"settings")
	if opened then
		A.repaintSettingsTab()
	end
	return opened and true or false,opened and nil or"the journal could not be built"
end

function A.settingsFind(text)
	findText=(text or""):lower():gsub("^%s+",""):gsub("%s+$","")
	scrollTop=true
	if page then
		page.find:SetText(findText)
	end
	local opened=A.openJournal(nil,"settings")
	if opened then
		A.repaintSettingsTab()
	end
	return opened and true or false,opened and nil or"the journal could not be built"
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
