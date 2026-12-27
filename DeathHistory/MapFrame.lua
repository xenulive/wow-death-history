-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local PIN="DeathHistoryMapPinTemplate"
local HEAT="DeathHistoryMapHeatTemplate"

local PIN_LEVEL="PIN_FRAME_LEVEL_AREA_POI"

local SURFACES={
	{
		name="map",
		frame=function()return WorldMapFrame end,
		heatLevel="PIN_FRAME_LEVEL_GARRISON_PLOT",
		toggles=true,
	},
	{
		name="zonemap",
		frame=function()return BattlefieldMapFrame end,
		heatLevel="PIN_FRAME_LEVEL_PLUNDERSTORM_CIRCLE",
		zone=true,
	},
}

local byMap={}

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
	local marker=call(self,"CreateTexture",nil,"ARTWORK")
	call(marker,"SetAllPoints",self)
	self.marker=marker
end

function Pin:OnAcquired(drawn)
	self.rec=drawn.rec
	call(self.marker,"SetTexture",A.mapMarker())
	call(self.marker,"SetVertexColor",A.mapMarkerColor(drawn.rec))
	call(self,"SetPosition",drawn.x,drawn.y)
end

local function showCard(pin)
	local first,place,back=A.toastLines(pin.rec)
	call(GameTooltip,"SetOwner",pin,"ANCHOR_RIGHT")
	A.styleTooltip(GameTooltip)
	call(GameTooltip,"SetText",first)
	call(GameTooltip,"AddLine",place,A.rgb("text"))
	call(GameTooltip,"AddLine",back,A.rgb("text"))
	local when=A.shortTime(pin.rec)
	if when then
		call(GameTooltip,"AddLine",when,A.rgb("dim"))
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
	local ok,err=pcall(A.hideOwnedTooltip,self)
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
	local surface=byMap[call(self,"GetMap")]or SURFACES[1]
	call(self,"UseFrameLevelType",surface.heatLevel)
	call(self,"EnableMouse",false)
	call(self,"SetClipsChildren",true)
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
			call(tex,"SetTexture",A.HEAT_BLOB_TEXTURE)
			call(tex,"SetBlendMode","BLEND")
			self.cells[i]=tex
		end
		call(tex,"SetVertexColor",c.r,c.g,c.b)
		call(tex,"SetAlpha",c.alpha)
		call(tex,"SetSize",cw*3,ch*3)
		call(tex,"ClearAllPoints")
		call(tex,"SetPoint","CENTER",self,"TOPLEFT",(c.col+0.5)*cw,-(c.row+0.5)*ch)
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

local inherited=false

local function syncToggles(surface)
	local f=surface.togglesFrame
	if f then
		call(f.points,"SetChecked",A.setting("mapPoints"))
		call(f.heat,"SetChecked",A.setting("mapHeatmap"))
	end
end

local function traceZone(surface,state,mapID,n)
	local last=surface.last
	if last and last.state==state and last.mapID==mapID and last.n==n then
		return
	end
	surface.last={state=state,mapID=mapID,n=n}
	A.trace("map",{op="zonemap",state=state,mapID=mapID,n=n},"data")
end

local function draw(surface,map)
	call(map,"RemoveAllPinsByTemplate",PIN)
	call(map,"RemoveAllPinsByTemplate",HEAT)
	syncToggles(surface)
	local mapID=call(map,"GetMapID")
	local points,heat=A.mapLayers(surface.zone)
	if not points and not heat then
		if surface.zone then
			traceZone(surface,"off",mapID,nil)
		end
		return
	end
	local drawn=A.mapDeaths(mapID)
	if heat and#drawn>0 then
		call(map,"AcquirePin",HEAT,A.heatCells(drawn))
	end
	if points then
		for _,d in ipairs(drawn)do
			call(map,"AcquirePin",PIN,d)
		end
	end
	if surface.zone then
		traceZone(surface,#drawn>0 and"drawn"or"none",mapID,#drawn)
	end
end

local function newProvider(surface)
	local p=CreateFromMixins(MapCanvasDataProviderMixin)
	function p.RefreshAllData(self)
		local map=self:GetMap()
		if not map then
			return
		end
		local ok,err=pcall(draw,surface,map)
		if not ok then
			A.drop("draw:"..surface.name,err)
		end
	end
	function p.RemoveAllData(self)
		local map=self:GetMap()
		if not map then
			return
		end
		local ok,err=pcall(function()
			call(map,"RemoveAllPinsByTemplate",PIN)
			call(map,"RemoveAllPinsByTemplate",HEAT)
		end)
		if not ok then
			A.drop("draw:"..surface.name,err)
		end
	end
	return p
end

local function onToggle(box)
	A.changeSetting(box.key,box:GetChecked()and true or false)
end

local function checkbox(f,key,label,top)
	local box=create("CheckButton",nil,f,"UICheckButtonTemplate")
	call(box,"SetSize",22,22)
	call(box,"SetPoint","TOPLEFT",f,"TOPLEFT",4,top)
	box.key=key
	call(box,"SetScript","OnClick",onToggle)
	local text=call(f,"CreateFontString",nil,"OVERLAY")
	call(text,"SetFontObject",A.font("body"))
	call(text,"SetTextColor",A.rgb("text"))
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

local function build(surface,map)
	if not inherited then
		inherit(Pin)
		inherit(Heat)
		inherited=true
	end
	local p=newProvider(surface)
	if surface.toggles then
		surface.togglesFrame=surface.togglesFrame or buildToggles(map)
	end
	byMap[map]=surface
	call(map,"AddDataProvider",p)
	surface.provider=p
	syncToggles(surface)
	if surface.togglesFrame then
		call(surface.togglesFrame,"Show")
	end
end

local function attach(surface)
	local map=surface.frame()
	if type(map)~="table"then
		return false
	end
	if not surface.hooked then
		local ok,err=pcall(call,map,"HookScript","OnShow",function()
			if not surface.provider then
				A.attachMap()
			end
		end)
		surface.hooked=ok
		if not ok then
			A.drop("hook:"..surface.name,err)
		end
	end
	if surface.provider then
		return false
	end
	local ok,err=pcall(build,surface,map)
	if not ok then
		A.drop("build:"..surface.name,err)
		return false
	end
	return true
end

function A.attachMap()
	local attached=false
	for _,surface in ipairs(SURFACES)do
		attached=attach(surface)or attached
	end
	if attached then
		A.redrawMap()
	end
end

function A.redrawMap()
	for _,surface in ipairs(SURFACES)do
		local p=surface.provider
		local map=p and p:GetMap()
		if map then
			local ok,shown=pcall(call,map,"IsShown")
			if not ok then
				A.drop("draw:"..surface.name,shown)
			elseif shown then
				p:RefreshAllData()
			end
		end
	end
end
