-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local BUTTON_NAME="DeathHistoryMinimapButton"

local DEFAULT_ANGLE=260

local RADIUS_PADDING=5

local FALLBACK_MINIMAP_SIZE=140

local HINT="Click: journal. Right click: settings. Drag: move"

local PREFIX="DeathHistory: "

local button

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
		ui.minimapAngle=math.deg(math.atan2((cursorY/scale)-centerY,
			(cursorX/scale)-centerX))%360
		place()
	end)
end

local function traceDrag()
	A.trace("minimap/drag",{angle=math.floor(storedAngle()+0.5)%360},"data")
end

local function showTooltip(owner)
	GameTooltip:SetOwner(owner,"ANCHOR_LEFT")
	local lines=A.tooltipLines()
	GameTooltip:SetText(lines[1],1,0.82,0,1)
	for i=2,#lines do
		GameTooltip:AddLine(lines[i],1,1,1)
	end
	GameTooltip:AddLine(HINT,0.7,0.7,0.7)
	GameTooltip:Show()
end

local function hideTooltip(owner)
	if GameTooltip:GetOwner()==owner then
		GameTooltip:Hide()
	end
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
	background:SetVertexColor(A.color("minimapGround"))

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
				print(PREFIX.."the journal could not be built. /deathhistory settings opens the game's settings page")
			end
			return
		end
		A.toggleJournal()
	end)

	made:SetScript("OnDragStart",function(self)
		self.dragging=true
		self:SetScript("OnUpdate",dragged)
	end)
	made:SetScript("OnDragStop",function(self)
		self.dragging=nil
		self:SetScript("OnUpdate",nil)
		traceDrag()
	end)
	made:SetScript("OnHide",function(self)
		self.dragging=nil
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
		ui.minimapShown=nil
	end
	A.repaintSettingsTab()
	A.notifySettingsPage("minimapShown")
	local shown=showPlaced()
	A.trace("minimap",{state=shown and"reset"or"unbuilt",reason="reset"},"data")
	return shown
end

function A.minimapShown()
	return storedShown()
end

function A.minimapButtonFrame()
	return button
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
