-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local PIN="DeathHistoryMapPinTemplate"
local HEAT="DeathHistoryMapHeatTemplate"

local PIN_LEVEL="PIN_FRAME_LEVEL_AREA_POI"
local HEAT_LEVEL="PIN_FRAME_LEVEL_GARRISON_PLOT"

local provider
local toggles
local hooked=false

local function call(obj,method,...)
	local ok,a,b=pcall(obj[method],obj,...)
	if not ok then
		error(method..": "..tostring(a),0)
	end
	return a,b
end

local function create(...)
	local ok,f=pcall(CreateFrame,...)
	if not ok then
		error("CreateFrame: "..tostring(f),0)
	end
	return f
end

DeathHistoryMapPinMixin={}
local Pin=DeathHistoryMapPinMixin

function Pin:OnLoad()
	call(self,"SetScalingLimits",1,1,1)
	call(self,"UseFrameLevelType",PIN_LEVEL)
	local edge=call(self,"CreateTexture",nil,"BACKGROUND")
	call(edge,"SetAllPoints",self)
	call(edge,"SetColorTexture",A.color("mapEdge"))
	local fill=call(self,"CreateTexture",nil,"ARTWORK")
	call(fill,"SetPoint","TOPLEFT",self,"TOPLEFT",1,-1)
	call(fill,"SetPoint","BOTTOMRIGHT",self,"BOTTOMRIGHT",-1,1)
	self.fill=fill
end

function Pin:OnAcquired(drawn)
	self.rec=drawn.rec
	call(self.fill,"SetColorTexture",A.typeColor(A.classify(drawn.rec)))
	call(self,"SetPosition",drawn.x,drawn.y)
end

local function showCard(pin)
	local first,place,back=A.toastLines(pin.rec)
	call(GameTooltip,"SetOwner",pin,"ANCHOR_RIGHT")
	call(GameTooltip,"SetText",first)
	call(GameTooltip,"AddLine",place,1,1,1)
	call(GameTooltip,"AddLine",back,1,1,1)
	local when=A.shortTime(pin.rec)
	if when then
		call(GameTooltip,"AddLine",when,0.7,0.7,0.7)
	end
	call(GameTooltip,"Show")
end

function Pin:OnMouseEnter()
	local ok,err=pcall(showCard,self)
	if not ok then
		A.drop("card:map",err)
	end
end

function Pin:OnMouseLeave()
	local ok,err=pcall(call,GameTooltip,"Hide")
	if not ok then
		A.drop("card:map",err)
	end
end

function Pin:OnMouseClickAction(button)
	if button=="LeftButton"then
		A.openJournal(self.rec)
	end
end

local skipTraced=false

A.on("PLAYER_REGEN_ENABLED",function()
	skipTraced=false
end)

function Pin:CheckMouseButtonPassthrough(...)
	if type(InCombatLockdown)=="function"and InCombatLockdown()==true then
		if not skipTraced then
			skipTraced=true
			A.trace("map",{op="passthrough",state="skipped",reason="combat"},"data")
		end
		return
	end
	MapCanvasPinMixin.CheckMouseButtonPassthrough(self,...)
end

DeathHistoryMapHeatMixin={}
local Heat=DeathHistoryMapHeatMixin

function Heat:OnLoad()
	call(self,"SetIgnoreGlobalPinScale",true)
	call(self,"UseFrameLevelType",HEAT_LEVEL)
	call(self,"EnableMouse",false)
	self.cells={}
end

function Heat:CheckMouseButtonPassthrough()
end

function Heat:OnAcquired(cells)
	local canvas=call(self,"GetMap")
	canvas=call(canvas,"GetCanvas")
	local w,h=call(canvas,"GetSize")
	call(self,"SetSize",w,h)
	call(self,"SetPosition",0.5,0.5)
	local cw,ch=w/A.HEAT_CELLS,h/A.HEAT_CELLS
	for i,c in ipairs(cells)do
		local tex=self.cells[i]
		if not tex then
			tex=call(self,"CreateTexture",nil,"ARTWORK")
			self.cells[i]=tex
		end
		local r,g,b=A.color("heatCell")
		call(tex,"SetColorTexture",r,g,b,c.alpha)
		call(tex,"SetSize",cw,ch)
		call(tex,"ClearAllPoints")
		call(tex,"SetPoint","TOPLEFT",self,"TOPLEFT",c.col*cw,-c.row*ch)
		call(tex,"Show")
	end
	for i=#cells+1,#self.cells do
		call(self.cells[i],"Hide")
	end
end

local function inherit(own)
	for key,fn in pairs(CreateFromMixins(MapCanvasPinMixin))do
		if own[key]==nil then
			own[key]=fn
		end
	end
end

local function syncToggles()
	if toggles then
		call(toggles.points,"SetChecked",A.setting("mapPoints"))
		call(toggles.heat,"SetChecked",A.setting("mapHeatmap"))
	end
end

local function draw(p)
	local map=p:GetMap()
	if not map then
		return
	end
	call(map,"RemoveAllPinsByTemplate",PIN)
	call(map,"RemoveAllPinsByTemplate",HEAT)
	syncToggles()
	local points,heat=A.mapLayers()
	if not points and not heat then
		return
	end
	local drawn=A.mapDeaths((call(map,"GetMapID")))
	if heat then
		if#drawn>0 then
			call(map,"AcquirePin",HEAT,A.heatCells(drawn))
		end
		return
	end
	for _,d in ipairs(drawn)do
		call(map,"AcquirePin",PIN,d)
	end
end

local function refresh(p)
	local ok,err=pcall(draw,p)
	if not ok then
		A.drop("draw:map",err)
	end
end

local function removeAll(p)
	local map=p:GetMap()
	if map then
		local ok,err=pcall(function()
			call(map,"RemoveAllPinsByTemplate",PIN)
			call(map,"RemoveAllPinsByTemplate",HEAT)
		end)
		if not ok then
			A.drop("draw:map",err)
		end
	end
end

local function onToggle(box)
	A.setSetting(box.key,box:GetChecked()and true or false)
	A.redrawMap()
end

local function checkbox(f,key,label,top)
	local box=create("CheckButton",nil,f,"UICheckButtonTemplate")
	call(box,"SetSize",22,22)
	call(box,"SetPoint","TOPLEFT",f,"TOPLEFT",4,top)
	box.key=key
	call(box,"SetScript","OnClick",onToggle)
	local text=call(f,"CreateFontString",nil,"OVERLAY")
	call(text,"SetFontObject",A.font("body"))
	call(text,"SetTextColor",A.color("text"))
	call(text,"SetPoint","LEFT",box,"RIGHT",2,0)
	call(text,"SetText",label)
	return box
end

local function buildToggles(map)
	local area=map.ScrollContainer
	local f=create("Frame",nil,area)
	call(f,"Hide")
	call(f,"SetSize",96,52)
	call(f,"SetPoint","TOPRIGHT",area,"TOPRIGHT",-8,-8)
	call(f,"SetFrameStrata","DIALOG")
	local back=call(f,"CreateTexture",nil,"BACKGROUND")
	call(back,"SetAllPoints",f)
	call(back,"SetColorTexture",A.color("mapKeyGround"))
	f.points=checkbox(f,"mapPoints","Points",-4)
	f.heat=checkbox(f,"mapHeatmap","Heatmap",-26)
	return f
end

local function build(map)
	inherit(Pin)
	inherit(Heat)
	local p=CreateFromMixins(MapCanvasDataProviderMixin)
	p.RefreshAllData=refresh
	p.RemoveAllData=removeAll
	toggles=toggles or buildToggles(map)
	call(map,"AddDataProvider",p)
	provider=p
	syncToggles()
	call(toggles,"Show")
end

function A.attachMap()
	local map=WorldMapFrame
	if type(map)~="table"then
		return
	end
	if not hooked then
		local ok,err=pcall(call,map,"HookScript","OnShow",function()
			if not provider then
				A.attachMap()
			end
		end)
		hooked=ok
		if not ok then
			A.drop("hook:map",err)
		end
	end
	if provider then
		return
	end
	local ok,err=pcall(build,map)
	if not ok then
		A.drop("build:map",err)
		return
	end
	A.redrawMap()
end

function A.redrawMap()
	local map=provider and provider:GetMap()
	if not map then
		return
	end
	local ok,shown=pcall(call,map,"IsShown")
	if not ok then
		A.drop("draw:map",shown)
	elseif shown then
		refresh(provider)
	end
end
