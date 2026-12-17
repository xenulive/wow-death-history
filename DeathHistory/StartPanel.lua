-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local AREA_TOP=60
local AREA_FOOTER=26
local AREA_SIDE=8
local TILE_WIDTH=136
local TILE_HEIGHT=46
local TILE_GAP=8
local TILE_PAD=8
local LINE_GAP=6
local GROUP_GAP=18
local HEADING_HEIGHT=18
local TEXT_HEIGHT=14
local BUTTON_WIDTH=180
local BUTTON_HEIGHT=24
local LEVEL_OVER=10
local COLUMNS=4

A.SAMPLE_TERM="Generated deaths, for this session only. /reload ends it."

local function buildTile(parent)
	local tile=CreateFrame("Frame",nil,parent)
	tile.ground=tile:CreateTexture(nil,"BACKGROUND")
	tile.ground:SetAllPoints(tile)
	A.paint(tile.ground,"startTileGround")
	tile.label=A.roleText(tile,"label","OVERLAY")
	tile.label:SetPoint("TOPLEFT",tile,"TOPLEFT",TILE_PAD,-TILE_PAD)
	tile.figure=A.roleText(tile,"numberFigure","OVERLAY")
	tile.figure:SetPoint("TOPLEFT",tile.label,"BOTTOMLEFT",0,-LINE_GAP)
	tile.figure:SetText("0")
	tile.unit=A.roleText(tile,"note","OVERLAY")
	tile.unit:SetPoint("BOTTOMLEFT",tile.figure,"BOTTOMRIGHT",LINE_GAP,0)
	tile.unit:SetText("deaths")
	return tile
end

local function pressSample(panel)
	local ok,box,why=pcall(A.sandboxWord)
	local n
	if not ok then
		A.drop("start:sample",box)
	elseif box then
		ok,n,why=pcall(A.fixtureWord)
		if not ok then
			A.drop("start:sample",n)
			n=nil
		end
	end
	local outcome=(ok and n)and"filled"or why or"failed"
	A.trace("startPanel",{state=panel.drawn and"shown"or"hidden",reason=outcome},"data")
end

local function buildPanel(frame)
	local panel=CreateFrame("Frame",nil,frame)
	panel:SetFrameLevel(frame:GetFrameLevel()+LEVEL_OVER)
	panel.heading=A.roleText(panel,"headingLarge","OVERLAY")
	panel.heading:SetText("No deaths yet.")
	panel.next=A.roleText(panel,"bodyMedium","OVERLAY")
	panel.next:SetText("Your next death appears here.")
	panel.tiles={}
	panel.button=A.pill(panel,"Show sample deaths",function()
		pressSample(panel)
	end,BUTTON_WIDTH)
	panel.button:SetHeight(BUTTON_HEIGHT)
	panel.term=A.roleText(panel,"note","OVERLAY")
	panel.term:SetText(A.SAMPLE_TERM)
	panel:Hide()
	frame.startPanel=panel
	return panel
end

local function paintTile(tile,key)
	tile.label:SetText(A.TYPE_LABELS[key]:upper())
	A.paint(tile.label,A.typeEntry(key),"text")
end

local function tileWidth(panel,count)
	local need=TILE_WIDTH
	for i=1,count do
		need=math.max(need,math.ceil(panel.tiles[i].label:GetStringWidth()or 0)+TILE_PAD*2)
	end
	return need
end

function A.startColumns(wanted,width,room)
	local columns=wanted
	while columns>1 and columns*width+(columns-1)*TILE_GAP>room do
		columns=columns-1
	end
	return columns
end

local function layOut(frame,panel,count)
	local room=(frame:GetWidth()or 0)-AREA_SIDE*2
	local tall=(frame:GetHeight()or 0)-AREA_TOP-AREA_FOOTER-A.footBand()
	local width=tileWidth(panel,count)
	local columns=A.startColumns(COLUMNS,width,room)
	local rows=math.ceil(count/columns)
	local gridH=rows*TILE_HEIGHT+(rows-1)*TILE_GAP
	local gridW=columns*width+(columns-1)*TILE_GAP

	local top=HEADING_HEIGHT+LINE_GAP+TEXT_HEIGHT+GROUP_GAP
	local body=top+gridH+GROUP_GAP+BUTTON_HEIGHT
	local term=LINE_GAP+TEXT_HEIGHT
	local keepTerm=tall<=0 or body+term<=tall
	local total=body+(keepTerm and term or 0)
	local offset=AREA_TOP+math.max(0,math.floor((tall-total)/2))

	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT",frame,"TOPLEFT",AREA_SIDE,-offset)
	panel:SetSize(room,total)

	panel.heading:ClearAllPoints()
	panel.heading:SetPoint("TOP",panel,"TOP",0,0)
	panel.next:ClearAllPoints()
	panel.next:SetPoint("TOP",panel.heading,"BOTTOM",0,-LINE_GAP)

	local left=math.floor((room-gridW)/2)
	for i=1,count do
		local tile=panel.tiles[i]
		local column,row=(i-1)%columns,math.floor((i-1)/columns)
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT",panel,"TOPLEFT",left+column*(width+TILE_GAP),-(top+row*(TILE_HEIGHT+TILE_GAP)))
		tile:SetSize(width,TILE_HEIGHT)
		tile:Show()
	end
	for i=count+1,#panel.tiles do
		panel.tiles[i]:Hide()
	end

	panel.button:ClearAllPoints()
	panel.button:SetPoint("TOP",panel,"TOP",0,-(top+gridH+GROUP_GAP))
	panel.term:ClearAllPoints()
	panel.term:SetPoint("TOP",panel.button,"BOTTOM",0,-LINE_GAP)
	if keepTerm then
		panel.term:Show()
	else
		panel.term:Hide()
	end
	panel.columns=columns
end

function A.paintStartPanel(frame,due,types)
	local panel=frame.startPanel
	if not due then
		if panel then
			panel:Hide()
			if panel.drawn then
				panel.drawn=false
				A.trace("startPanel",{state="hidden",n=#panel.tiles},"data")
			end
		end
		return false
	end
	panel=panel or buildPanel(frame)
	for i,key in ipairs(types)do
		panel.tiles[i]=panel.tiles[i]or buildTile(panel)
		paintTile(panel.tiles[i],key)
	end
	layOut(frame,panel,#types)
	panel:Show()
	if not panel.drawn then
		panel.drawn=true
		A.trace("startPanel",{state="shown",n=#types},"data")
	end
	return true
end
