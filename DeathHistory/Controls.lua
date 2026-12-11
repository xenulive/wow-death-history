-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local CONTROL_HEIGHT=20
local PILL_PAD,PILL_MIN=20,48
local ENTRY_INSET_X,ENTRY_INSET_Y=6,2
local SEGMENT_HEIGHT,SEGMENT_TRACK_PAD,SEGMENT_GAP=16,2,2
local SEGMENT_PAD,SEGMENT_MIN=18,36
local TAB_HEIGHT=22
local RULE=2

local function isOff(button)
	if button.IsEnabled then
		local ok,enabled=pcall(button.IsEnabled,button)
		if ok then
			return not enabled
		end
	end
	return false
end

local function paintSurface(button,off)
	button.bg:SetColorTexture(A.color("panelDeep"))
	for i=1,#button.edges do
		button.edges[i]:SetColorTexture(A.color("hairline"))
	end

	button.wash:SetColorTexture(A.color("hover"))
	if off then
		button.wash:Hide()
	end

	if button.controlDown and not off then
		button.bg:SetColorTexture(A.color("field"))
	end
end

local function paintPill(button)
	local off=isOff(button)
	paintSurface(button,off)
	local tone=off and"dimmer"or(button.controlOver and"bright"or"text")
	A.style(button.controlLabel,"bodyMedium",tone)
end

local function paintTab(button)
	local chosen=button.tabSelected and true or false
	button.rule:SetColorTexture(A.color("accent"))
	button.rule:SetShown(chosen)
	button.wash:SetColorTexture(A.color("hover"))
	if chosen then
		button.wash:Hide()
	end
	local role=chosen and"bodyMedium"or"body"
	local tone=chosen and"label"or(button.controlOver and"text"or"dim")
	A.style(button.controlLabel,role,tone)
end

local function paintSegmentTrack(track)
	track.bg:SetColorTexture(A.color("panelDeep"))
end

local function paintSegment(button)
	local chosen=button.segmentChosen and true or false

	button.bg:SetColorTexture(A.color("selection"))
	button.bg:SetShown(chosen)

	button.rule:SetColorTexture(A.color("accent"))
	button.rule:SetShown(chosen)

	button.wash:SetColorTexture(A.color("hover"))
	if chosen then
		button.wash:Hide()
	end

	local tone=chosen and"bright"or(button.controlOver and"text"or"dim")
	A.style(button.controlLabel,"label",tone)
end

local function paintEntry(box)
	box.bg:SetColorTexture(A.color("field"))
	local edge=box.controlFocused and"accent"or"hairline"
	for i=1,#box.edges do
		box.edges[i]:SetColorTexture(A.color(edge))
	end
	A.style(box,"body","text")
end

local PAINTERS={
	pill=paintPill,segment=paintSegment,segmentTrack=paintSegmentTrack,entry=paintEntry,tab=paintTab,
}

local function paint(button)
	local painter=PAINTERS[button.controlKind]
	if not painter then
		return false
	end
	local ok,err=pcall(painter,button)
	if not ok and A.drop then
		A.drop("paint:controls",err)
	end
	return ok
end

local function attachLabel(button)
	local label=button:CreateFontString(nil,"OVERLAY")
	label:SetPoint("CENTER",button,"CENTER",0,0)
	label:SetJustifyH("CENTER")
	label:SetWordWrap(false)
	button:SetFontString(label)
	button.controlLabel=label
	return label
end

local function attachSurface(button,plain)
	button.bg=button:CreateTexture(nil,"BACKGROUND")
	button.bg:SetAllPoints(button)

	button.edges={}
	for i=1,4 do
		button.edges[i]=button:CreateTexture(nil,"BORDER")
	end
	local e=button.edges
	e[1]:SetPoint("TOPLEFT")
	e[1]:SetPoint("TOPRIGHT")
	e[1]:SetHeight(1)
	e[2]:SetPoint("BOTTOMLEFT")
	e[2]:SetPoint("BOTTOMRIGHT")
	e[2]:SetHeight(1)
	e[3]:SetPoint("TOPLEFT")
	e[3]:SetPoint("BOTTOMLEFT")
	e[3]:SetWidth(1)
	e[4]:SetPoint("TOPRIGHT")
	e[4]:SetPoint("BOTTOMRIGHT")
	e[4]:SetWidth(1)

	if plain then
		return
	end

	button.wash=button:CreateTexture(nil,"ARTWORK")
	button.wash:SetAllPoints(button)
	button.wash:Hide()
end

local function attachStates(button)
	button:SetScript("OnEnter",function(self)
		self.controlOver=true
		if not isOff(self)then
			self.wash:Show()
		end
		paint(self)
	end)
	button:SetScript("OnLeave",function(self)
		self.controlOver=false
		self.wash:Hide()
		paint(self)
	end)
	button:SetScript("OnMouseDown",function(self)
		self.controlDown=true
		paint(self)
	end)
	button:SetScript("OnMouseUp",function(self)
		self.controlDown=false
		paint(self)
	end)
	button:SetScript("OnEnable",paint)
	button:SetScript("OnDisable",paint)
end

local function textWidth(button)
	if not button.GetTextWidth then
		return 0
	end
	local ok,width=pcall(button.GetTextWidth,button)
	if ok and type(width)=="number"and width>=0 then
		return width
	end
	return 0
end

function A.fitControl(button,minWidth,padding)
	local floor=minWidth or PILL_MIN
	button:SetWidth(math.max(floor,textWidth(button)+(padding or PILL_PAD)))
	return button:GetWidth()or floor
end

function A.pill(parent,text,onClick,minWidth)
	local button=CreateFrame("Button",nil,parent)
	button.controlKind="pill"
	button:SetHeight(CONTROL_HEIGHT)

	attachSurface(button)
	attachLabel(button)
	attachStates(button)
	if text then
		button:SetText(text)
	end
	if onClick then
		button:SetScript("OnClick",onClick)
	end
	paint(button)
	A.fitControl(button,minWidth)
	return button
end

function A.setPillText(button,text)
	if type(button)~="table"or button.controlKind~="pill"then
		return false
	end
	button:SetText(text)
	A.fitControl(button)
	return true
end

function A.entry(parent)
	local box=CreateFrame("EditBox",nil,parent)
	box.controlKind="entry"
	box:SetAutoFocus(false)
	box:SetTextInsets(ENTRY_INSET_X,ENTRY_INSET_X,ENTRY_INSET_Y,ENTRY_INSET_Y)
	attachSurface(box,true)

	box:SetScript("OnEditFocusGained",function(self)
		self.controlFocused=true
		paint(self)
	end)
	box:SetScript("OnEditFocusLost",function(self)
		self.controlFocused=false
		paint(self)
	end)

	paint(box)
	return box
end

function A.tab(parent,text,onClick,minWidth,pad)
	local button=CreateFrame("Button",nil,parent)
	button.controlKind="tab"
	button:SetHeight(TAB_HEIGHT)

	button.wash=button:CreateTexture(nil,"BACKGROUND")
	button.wash:SetPoint("TOPLEFT")
	button.wash:SetPoint("TOPRIGHT")
	button.wash:SetPoint("BOTTOM",button,"BOTTOM",0,RULE)
	button.wash:Hide()

	button.rule=button:CreateTexture(nil,"ARTWORK")
	button.rule:SetPoint("BOTTOMLEFT")
	button.rule:SetPoint("BOTTOMRIGHT")
	button.rule:SetHeight(RULE)
	button.rule:Hide()

	local label=attachLabel(button)
	label:ClearAllPoints()
	label:SetPoint("CENTER",button,"CENTER",0,RULE)

	attachStates(button)
	if text then
		button:SetText(text)
	end
	if onClick then
		button:SetScript("OnClick",onClick)
	end
	button.tabMin,button.tabPad=minWidth or 0,pad
	paint(button)
	A.fitControl(button,button.tabMin,pad)
	return button
end

function A.setTab(button,text,chosen)
	if type(button)~="table"or button.controlKind~="tab"then
		return false
	end
	button.tabSelected=chosen and true or false
	button:SetText(text)
	paint(button)
	A.fitControl(button,button.tabMin,button.tabPad)
	button:SetWidth(button:GetWidth()+(button.tabLead or 0)+(button.tabTrail or 0))
	return true
end

function A.tabRoom(button,lead,trail,pad)
	if type(button)~="table"or button.controlKind~="tab"then
		return false
	end
	button.tabLead,button.tabTrail=lead or 0,trail or 0
	button.tabPad=pad or button.tabPad
	local label=button.controlLabel
	label:ClearAllPoints()
	label:SetPoint("CENTER",button,"CENTER",(button.tabLead-button.tabTrail)/2,RULE)
	A.fitControl(button,button.tabMin,button.tabPad)
	button:SetWidth(button:GetWidth()+button.tabLead+button.tabTrail)
	return true
end

function A.tabLead(button,room)
	return A.tabRoom(button,room,type(button)=="table"and button.tabTrail or 0)
end

function A.segment(parent,choices,onPick)
	local track=CreateFrame("Frame",nil,parent)
	track.controlKind="segmentTrack"
	track:SetHeight(SEGMENT_HEIGHT+SEGMENT_TRACK_PAD*2)

	track.bg=track:CreateTexture(nil,"BACKGROUND")
	track.bg:SetAllPoints(track)
	paint(track)

	track.children={}
	local x=SEGMENT_TRACK_PAD
	for i=1,#choices do
		local choice=choices[i]

		local chip=CreateFrame("Button",nil,track)
		chip.controlKind="segment"
		chip.segmentIndex=i
		chip.segmentValue=choice.value
		chip:SetHeight(SEGMENT_HEIGHT)

		chip.bg=chip:CreateTexture(nil,"BACKGROUND")
		chip.bg:SetAllPoints(chip)
		chip.bg:Hide()

		chip.wash=chip:CreateTexture(nil,"ARTWORK")
		chip.wash:SetAllPoints(chip)
		chip.wash:Hide()

		chip.rule=chip:CreateTexture(nil,"OVERLAY")
		chip.rule:SetPoint("BOTTOMLEFT",chip,"BOTTOMLEFT",0,0)
		chip.rule:SetPoint("BOTTOMRIGHT",chip,"BOTTOMRIGHT",0,0)
		chip.rule:SetHeight(RULE)
		chip.rule:Hide()

		attachLabel(chip)
		attachStates(chip)
		chip:SetText(choice.label)

		if onPick then
			chip:SetScript("OnClick",function(self)
				onPick(self.segmentValue,self.segmentIndex)
			end)
		end

		paint(chip)
		A.fitControl(chip,SEGMENT_MIN,SEGMENT_PAD)

		chip:SetPoint("TOPLEFT",track,"TOPLEFT",x,-SEGMENT_TRACK_PAD)
		x=x+(chip:GetWidth()or SEGMENT_MIN)+SEGMENT_GAP

		track.children[i]=chip
	end

	track:SetWidth(math.max(x-SEGMENT_GAP+SEGMENT_TRACK_PAD,SEGMENT_TRACK_PAD*2))
	return track
end

function A.setSegmentChosen(track,value)
	if type(track)~="table"or track.controlKind~="segmentTrack"or type(track.children)~="table"then
		return false
	end
	local found=false
	for i=1,#track.children do
		local chip=track.children[i]
		chip.segmentChosen=chip.segmentValue==value
		found=found or chip.segmentChosen
		paint(chip)
	end
	return found
end

local GRIP_SIZE,GRIP_INSET,GRIP_IDLE_ALPHA=16,2,0.7

local GRIP_ART={
	up="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up",
	hover="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight",
	down="Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down",
}

local function gripState(grip)
	if grip.gripDown then
		return"down"
	end
	return grip.gripHot and"hover"or"up"
end

local function paintGrip(grip)
	local state=gripState(grip)
	grip.art:SetTexture(GRIP_ART[state])
	grip.art:SetAlpha(state=="up"and GRIP_IDLE_ALPHA or 1)
	grip.gripDrawn=state
end
PAINTERS.grip=paintGrip

function A.grip(parent,onStop,onPress)
	local grip=CreateFrame("Frame",nil,parent)
	grip.controlKind="grip"
	grip.window=parent
	grip:SetSize(GRIP_SIZE,GRIP_SIZE)
	grip:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-GRIP_INSET,GRIP_INSET)
	grip:EnableMouse(true)

	grip.art=grip:CreateTexture(nil,"ARTWORK")
	grip.art:SetAllPoints(grip)

	grip:SetScript("OnEnter",function(self)
		self.gripHot=true
		self.gripCursor=type(SetCursor)=="function"and pcall(SetCursor,"UI_RESIZE_CURSOR")or false
		paint(self)
	end)
	grip:SetScript("OnLeave",function(self)
		self.gripHot=false
		self.gripCursor=type(ResetCursor)=="function"and pcall(ResetCursor)or false
		paint(self)
	end)

	grip:SetScript("OnMouseDown",function(self)
		self.gripDown=true
		paint(self)
		if onPress then
			pcall(onPress)
		end
		local alwaysStartFromMouse=true
		pcall(parent.StartSizing,parent,"BOTTOMRIGHT",alwaysStartFromMouse)
	end)
	grip:SetScript("OnMouseUp",function(self)
		A.stopDrag(parent)
		local read,over=pcall(self.IsMouseOver,self)
		if read and type(over)=="boolean"then
			self.gripHot=over
		end
		self.gripDown=false
		paint(self)
		if onStop then
			pcall(onStop)
		end
	end)

	grip:SetScript("OnHide",function(self)
		self.gripDown=false
		self.gripHot=false
		paint(self)
	end)

	paint(grip)
	return grip
end

function A.segmentChosen(track)
	for _,chip in ipairs(type(track)=="table"and track.children or{})do
		if chip.segmentChosen then
			return chip.segmentValue
		end
	end
	return nil
end
