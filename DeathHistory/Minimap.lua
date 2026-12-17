-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local BUTTON_NAME="DeathHistoryMinimapButton"

local DEFAULT_ANGLE=260

local RADIUS_PADDING=5

local FALLBACK_MINIMAP_SIZE=140

local DRAG_HINT="Drag: move \194\183 Shift-drag: place anywhere"

local button

local wordTip={frame=nil,up=false}

local function uiState(create)
	local db=A.db()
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

local function storedAngle()
	local ui=uiState(false)
	local angle=ui and tonumber(ui.minimapAngle)
	if not finite(angle)then
		return DEFAULT_ANGLE
	end
	return angle%360
end

local function storedFree()
	local ui=uiState(false)
	local held=ui and ui.minimapFree
	if type(held)~="table"then
		return nil
	end
	local x,y=tonumber(held.x),tonumber(held.y)
	if not(finite(x)and finite(y))then
		return nil
	end
	return x,y
end

local function storedShown()
	local ui=uiState(false)
	if not ui then
		return true
	end
	return ui.minimapShown~=false
end

local function place()
	if not(button and Minimap)then
		return false
	end

	return(pcall(function()
		local x,y=storedFree()
		if x and UIParent then
			button:ClearAllPoints()
			button:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
			return
		end

		local width=Minimap:GetWidth()or FALLBACK_MINIMAP_SIZE
		local height=Minimap:GetHeight()or FALLBACK_MINIMAP_SIZE
		local radius=(math.min(width,height)*0.5)+RADIUS_PADDING
		local radians=math.rad(storedAngle())

		button:ClearAllPoints()
		button:SetPoint("CENTER",Minimap,"CENTER",
			math.cos(radians)*radius,math.sin(radians)*radius)
	end))
end

local function dragged()
	if not(button and Minimap and GetCursorPosition)then
		return
	end

	pcall(function()
		local scale=Minimap:GetEffectiveScale()or 1
		if scale==0 then
			return
		end
		local cursorX,cursorY=GetCursorPosition()
		local centerX,centerY=Minimap:GetCenter()
		if not(cursorX and cursorY and centerX and centerY)then
			return
		end

		local ui=uiState(true)
		if not ui then
			return
		end
		ui.minimapFree=nil
		ui.minimapAngle=math.deg(math.atan2((cursorY/scale)-centerY,
			(cursorX/scale)-centerX))%360
		place()
	end)
end

local function draggedFree()
	if not(button and Minimap and GetCursorPosition)then
		return
	end

	pcall(function()
		local scale=Minimap:GetEffectiveScale()or 1
		if scale==0 then
			return
		end
		local cursorX,cursorY=GetCursorPosition()
		if not(cursorX and cursorY)then
			return
		end

		local ui=uiState(true)
		if not ui then
			return
		end
		ui.minimapFree={x=cursorX/scale,y=cursorY/scale}
		place()
	end)
end

local function shiftHeld()
	if type(IsShiftKeyDown)~="function"then
		return false
	end
	local ok,held=pcall(IsShiftKeyDown)
	return ok and held==true
end

local function traceDrag(free)
	local x,y=storedFree()
	if free and x then
		A.trace("minimap/drag",{state="free",x=math.floor(x+0.5),y=math.floor(y+0.5)},"data")
		return
	end
	A.trace("minimap/drag",{state="circle",angle=math.floor(storedAngle()+0.5)%360},"data")
end

local function showTooltip(owner,tip)
	tip=tip or GameTooltip
	tip:SetOwner(owner,"ANCHOR_LEFT")
	A.styleTooltip(tip)
	local lines,meta=A.minimapLines()
	local drawn
	if type(tip.ClearLines)=="function"then
		tip:ClearLines()
		drawn=A.drawTooltipLines(tip,lines)
	else
		local first=lines[1]
		local r,g,b=unpack(first.leftColor or{1,1,1})
		tip:SetText(first.left,r,g,b,1)
		local rest={}
		for i=2,#lines do
			rest[#rest+1]=lines[i]
		end
		drawn=1+A.drawTooltipLines(tip,rest)
	end
	tip:AddLine(DRAG_HINT,A.rgb("dim"))
	drawn=drawn+1
	tip:Show()
	local frame=tip==GameTooltip and"game"or"own"
	if meta.state=="empty"then
		A.trace("minimap/tooltip",{state="empty",frame=frame},"data")
	else
		A.trace("minimap/tooltip",{lines=drawn,total=meta.total,frame=frame},"data")
	end
	return drawn
end

local function wordTipFrame()
	if wordTip.frame==nil and type(CreateFrame)=="function"then
		local ok,frame=pcall(CreateFrame,"GameTooltip","DeathHistoryMinimapTooltip",UIParent,
			"GameTooltipTemplate")
		if ok and type(frame)=="table"and type(frame.SetOwner)=="function"then
			wordTip.frame=frame
		elseif not ok then
			A.drop("build:minimaptip",frame)
		end
	end
	return wordTip.frame
end

local function hideTooltip(owner)
	A.hideOwnedTooltip(owner)
end

local function buildButton()
	local made=CreateFrame("Button",BUTTON_NAME,Minimap)
	made:SetSize(31,31)
	made:SetFrameStrata("MEDIUM")
	made:SetFrameLevel((Minimap:GetFrameLevel()or 1)+8)
	made:RegisterForClicks("LeftButtonUp","RightButtonUp")
	made:RegisterForDrag("LeftButton")
	made:SetClampedToScreen(true)

	local background=made:CreateTexture(nil,"BACKGROUND")
	background:SetSize(20,20)
	background:SetPoint("CENTER")
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	A.paint(background,"minimapGround","vertex")

	local icon=made:CreateTexture(nil,"ARTWORK")
	icon:SetSize(19,19)
	icon:SetPoint("CENTER")
	icon:SetTexture(A.ICON_TEXTURE)
	made.icon=icon

	local border=made:CreateTexture(nil,"OVERLAY")
	border:SetSize(52,52)
	border:SetPoint("TOPLEFT")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	made:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	made:SetScript("OnClick",function(_,mouseButton)
		if mouseButton=="RightButton"then
			if not A.openJournal(nil,"settings")then
				print(A.chatPrefix().."the journal could not be built. /deathhistory settings opens the game's settings page")
			end
			return
		end
		A.toggleJournal()
	end)

	made:SetScript("OnDragStart",function(self)
		self.dragging=true
		self.dragFree=shiftHeld()or nil
		self:SetScript("OnUpdate",self.dragFree and draggedFree or dragged)
	end)
	made:SetScript("OnDragStop",function(self)
		local free=self.dragFree
		self.dragging=nil
		self.dragFree=nil
		self:SetScript("OnUpdate",nil)
		traceDrag(free)
	end)
	made:SetScript("OnHide",function(self)
		self.dragging=nil
		self.dragFree=nil
		self:SetScript("OnUpdate",nil)
	end)

	made:SetScript("OnEnter",function(self)
		if not GameTooltip then
			return
		end
		local ok,err=pcall(showTooltip,self)
		if not ok then
			A.drop("minimap:tooltip",err)
		end
	end)
	made:SetScript("OnLeave",function(self)
		if not GameTooltip then
			return
		end
		local ok,err=pcall(hideTooltip,self)
		if not ok then
			A.drop("minimap:tooltip",err)
		end
	end)

	return made
end

local function buttonOrNil()
	if button then
		return button
	end
	if not Minimap then
		return nil
	end
	local ok,made=pcall(buildButton)
	if not ok or not made then
		return nil
	end
	button=made
	place()
	return button
end

local function showPlaced()
	if not buttonOrNil()then
		return false
	end
	place()
	return(pcall(button.Show,button))
end

function A.setMinimapShown(shown)
	local ui=A.writable()and uiState(not shown)
	if ui then
		if shown then
			ui.minimapShown=nil
		else
			ui.minimapShown=false
		end
	end

	A.repaintSettingsTab()
	if not shown then
		if button then
			pcall(button.Hide,button)
		end
		return true
	end

	return showPlaced()
end

function A.resetMinimap()
	local ui=A.writable()and uiState(false)
	if ui then
		ui.minimapAngle=nil
		ui.minimapFree=nil
		ui.minimapShown=nil
	end
	A.repaintSettingsTab()
	A.notifySettingsPage("minimapShown")
	local shown=showPlaced()
	A.trace("minimap",{state=shown and"reset"or"unbuilt",reason="reset"},"data")
	return shown
end

function A.minimapPositionText()
	if storedFree()then
		return"free"
	end
	return("%d\194\176"):format(math.floor(storedAngle()+0.5)%360)
end

function A.minimapShown()
	return storedShown()
end

function A.minimapButtonFrame()
	return button
end

function A.minimapTipRaise()
	if not(button and button:IsVisible())then
		return nil
	end
	local tip=wordTipFrame()
	if tip==nil then
		return nil
	end
	local ok,drawn=pcall(showTooltip,button,tip)
	if not ok then
		A.drop("minimap:tooltip",drawn)
		return nil
	end
	wordTip.up=tip:IsShown()==true
	return wordTip.up and drawn or nil
end

function A.minimapTipShown()
	local tip=wordTip.frame
	if wordTip.up and tip~=nil and tip:IsShown()then
		return tip
	end
	return nil
end

function A.minimapTipHide()
	if wordTip.up and wordTip.frame~=nil then
		pcall(wordTip.frame.Hide,wordTip.frame)
	end
	wordTip.up=false
	if button and GameTooltip then
		pcall(hideTooltip,button)
	end
end

function A.applyMinimapState()
	if not storedShown()then
		if button then
			return(pcall(button.Hide,button))
		end
		return true
	end

	return showPlaced()
end

function A.minimapLogin()
	local ok,placed=pcall(A.applyMinimapState)
	if not ok then
		A.drop("minimap:login",placed)
	elseif not placed then
		A.trace("minimap",{state="unbuilt",reason="login"},"data")
	end
end
