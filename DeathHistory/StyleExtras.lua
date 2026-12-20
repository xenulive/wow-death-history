-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TYPE_ENTRIES={
	worldpve="typeWorldpve",worldpvp="typeWorldpvp",environment="typeEnvironment",
	dungeon="typeDungeon",raid="typeRaid",battleground="typeBattleground",arena="typeArena",
	unknown="typeUnknown",
}

local SCHOOL_ENTRIES={
	[1]="schoolPhysical",[2]="schoolHoly",[4]="schoolFire",[8]="schoolNature",
	[16]="schoolFrost",[32]="schoolShadow",[64]="schoolArcane",
}

function A.typePaletteChoices()
	return{
		{value="standard",label="Standard"},
		{value="colorblind",label="Colorblind"},
	}
end

function A.themePalette(theme,types)
	local held=A.withTheme(theme,A.palette)
	local out={}
	for name,value in pairs(held)do
		out[name]=value
	end
	local set=A.typeSet(A.isTypePalette(types)and types or A.defaultTypePalette())
	for name,value in pairs(set)do
		out[name]=value
	end
	return out
end

function A.rgb(name)
	local r,g,b=A.color(name)
	return r,g,b
end

function A.typeEntry(kind)
	return TYPE_ENTRIES[kind]or"typeUnknown"
end

function A.typeColor(kind)
	return A.color(A.typeEntry(kind))
end

function A.schoolEntry(bit)
	return SCHOOL_ENTRIES[bit]
end

function A.classTint(token)
	local colors=type(RAID_CLASS_COLORS)=="table"and RAID_CLASS_COLORS or nil
	local c=colors and token and colors[token]or nil
	if type(c)=="table"and type(c.r)=="number"and type(c.g)=="number"and type(c.b)=="number"then
		return c.r,c.g,c.b
	end
	return A.rgb("text")
end

function A.tinted(text,r,g,b)
	return A.channelEscape(r,g,b)..tostring(text).."|r"
end

function A.untinted(text)
	return(tostring(text):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
end

local painted=setmetatable({},{__mode="k"})
local paintMethod=setmetatable({},{__mode="k"})

local function applyPaint(region,name,method)
	local r,g,b,a=A.color(name)
	if method=="text"then
		region:SetTextColor(r,g,b,a)
	elseif method=="vertex"then
		region:SetVertexColor(r,g,b,a)
	else
		region:SetColorTexture(r,g,b,a)
	end
end

function A.paint(region,name,method)
	if type(region)~="table"then
		return false
	end
	if type(name)~="string"then
		name="text"
	end
	painted[region]=name
	paintMethod[region]=method
	applyPaint(region,name,method)
	return true
end

local function repaintRegions()
	local count,raised=0,0
	for region,name in pairs(painted)do
		local ok=pcall(applyPaint,region,name,paintMethod[region])
		if ok then
			count=count+1
		else
			raised=raised+1
		end
	end
	return count,raised
end

function A.sunkenBox(frame,ground,edge)
	frame.ground=frame:CreateTexture(nil,"BACKGROUND")
	frame.ground:SetAllPoints(frame)
	A.paint(frame.ground,ground)
	frame.edges=A.hairlineEdges(frame)
	for _,side in ipairs(frame.edges)do
		A.paint(side,edge)
	end
end

local washRefused=false

function A.paintWash(texture,name,alpha)
	if not washRefused then
		local ok,err=pcall(function()
			local r,g,b=A.color(name)
			texture:SetColorTexture(1,1,1,1)
			texture:SetGradient("HORIZONTAL",CreateColor(r,g,b,alpha),CreateColor(r,g,b,0))
		end)
		if ok then
			texture:Show()
			return true
		end
		washRefused=true
		A.drop("paint:wash",err)
	end
	texture:Hide()
	return false
end

local ICON_TRIM=0.08

local function atlasKnown(atlas)
	if type(atlas)~="string"or atlas==""or type(C_Texture)~="table"or type(C_Texture.GetAtlasInfo)~="function"then
		return false
	end
	local ok,info=pcall(C_Texture.GetAtlasInfo,atlas)
	return ok and type(info)=="table"
end

function A.classIconAtlas(classToken)
	local lookup=rawget(_G,"GetClassAtlas")
	if type(classToken)~="string"or classToken==""or type(lookup)~="function"then
		return nil
	end
	local ok,atlas=pcall(lookup,classToken)
	return ok and atlasKnown(atlas)and atlas or nil
end

local specIcons,specLogged={},{}

local SPEC_LOOKUPS={
	{name="GetSpecializationInfoForSpecID",field="forSpecID"},
	{name="GetSpecializationInfoByID",field="byID"},
}

local function iconOutcome(icon)
	if type(icon)=="nil"then
		return"none"
	end
	if not A.readable(icon)then
		return"secret"
	end
	if type(icon)=="number"and icon~=0 or type(icon)=="string"and icon~=""then
		return"read",icon
	end
	return"none"
end

function A.classSpec(classID,index)
	return C_SpecializationInfo.GetSpecializationInfo(index,false,false,nil,nil,nil,classID)
end

local walked,walkMiss

local function walkSpecs()
	walked,walkMiss={},"none"
	local info=C_SpecializationInfo
	if type(info)~="table"or type(info.GetAllClassIDs)~="function"
		or type(info.GetNumSpecializationsForClassID)~="function"or type(info.GetSpecializationInfo)~="function"then
		walkMiss="absent"
		return
	end
	local ok=pcall(function()
		for _,classID in ipairs(info.GetAllClassIDs())do
			for index=1,info.GetNumSpecializationsForClassID(classID)do
				local id,_,_,icon=A.classSpec(classID,index)
				if A.readable(id)and type(id)=="number"and id~=0 then
					local outcome,read=iconOutcome(icon)
					walked[id]={outcome=outcome,icon=read}
				end
			end
		end
	end)
	if not ok then
		walkMiss="threw"
	end
end

function A.specIcon(specID)
	if type(specID)~="number"then
		return nil
	end
	if specIcons[specID]then
		return specIcons[specID]
	end
	local asked,found={},nil
	for _,held in ipairs(SPEC_LOOKUPS)do
		local lookup=rawget(_G,held.name)
		local outcome="absent"
		if type(lookup)=="function"then
			local ok,_,_,_,icon=pcall(lookup,specID)
			outcome="threw"
			if ok then
				outcome,found=iconOutcome(icon)
			end
		end
		asked[held.field]=outcome
		if found then
			break
		end
	end
	if not found then
		if not walked then
			walkSpecs()
		end
		local held=walked[specID]
		asked.walk=held and held.outcome or walkMiss
		found=held and held.icon or nil
	end
	specIcons[specID]=found
	if not specLogged[specID]then
		specLogged[specID]=true
		A.trace("specIcon",{spec=specID,forSpecID=asked.forSpecID,byID=asked.byID,walk=asked.walk},"data")
	end
	return found
end

function A.drawClassIcon(texture,classToken)
	if type(classToken)~="string"or classToken==""then
		texture:Hide()
		return nil
	end
	local atlas=A.classIconAtlas(classToken)
	if atlas then
		texture:SetAtlas(atlas,false)
	else
		texture:SetTexCoord(0,1,0,1)
		texture:SetColorTexture(A.classTint(classToken))
	end
	texture:Show()
	return atlas and"class"or"square"
end

function A.drawSpecIcon(texture,specID)
	local icon=A.specIcon(specID)
	if not icon then
		texture:Hide()
		return nil
	end
	texture:SetTexture(icon)
	texture:SetTexCoord(ICON_TRIM,1-ICON_TRIM,ICON_TRIM,1-ICON_TRIM)
	texture:Show()
	return"spec"
end

function A.drawCrest(texture,faction)
	local atlas=faction and A.factionAtlas(faction)or nil
	if not atlasKnown(atlas)then
		texture:Hide()
		return nil
	end
	texture:SetAtlas(atlas,false)
	texture:Show()
	return"crest"
end

local NAME_ICON,NAME_ICON_GAP=14,5

function A.nameIconRoom()
	return NAME_ICON+NAME_ICON_GAP
end

function A.nameIcon(parent,name,kind,value)
	if not name.icon then
		if not kind or not value then
			return 0
		end
		name.icon=parent:CreateTexture(nil,"ARTWORK")
		name.icon:SetSize(NAME_ICON,NAME_ICON)
		name.icon:SetPoint("RIGHT",name,"LEFT",-NAME_ICON_GAP,0)
	end
	local drawn
	if kind=="spec"then
		drawn=A.drawSpecIcon(name.icon,value)
	else
		drawn=A.drawClassIcon(name.icon,kind and value or nil)
	end
	return drawn and NAME_ICON+NAME_ICON_GAP or 0
end

function A.classIconEscape(classToken,size)
	if type(classToken)~="string"or classToken==""then
		return""
	end
	local atlas=A.classIconAtlas(classToken)
	if atlas then
		return A.atlasEscape(atlas,size)
	end
	local r,g,b=A.classTint(classToken)
	return("|TInterface\\Buttons\\WHITE8X8:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(size,size,
		math.floor(r*255),math.floor(g*255),math.floor(b*255))
end

local styled=setmetatable({},{__mode="k"})

function A.styleRole(fontString,role,colorName)
	if not A.style(fontString,role)then
		return false
	end
	if styled[fontString]~=nil then
		styled[fontString]=role
	end
	local name=colorName or A.roleColor(role)
	if name and fontString.SetTextColor then
		A.paint(fontString,name,"text")
	end
	return true
end

function A.roleText(parent,role,layer,justify)
	local fs=parent:CreateFontString(nil,layer or"ARTWORK")
	styled[fs]=role
	A.styleRole(fs,role)
	fs:SetJustifyH(justify or"LEFT")
	return fs
end

function A.syncLargeText()
	local want=type(A.setting)=="function"and A.setting("largeText")==true
	if A.largeText()==want then
		return false
	end
	return A.tryLargeText(want)
end

function A.applyLargeText()
	A.syncLargeText()
	local raised={}
	for _,role in ipairs(A.largeTextRoles())do
		raised[role]=true
	end
	for fs,role in pairs(styled)do
		if raised[role]and fs.SetFontObject then
			local read,r,g,b,a=false,nil,nil,nil,nil
			if fs.GetTextColor then
				read,r,g,b,a=pcall(fs.GetTextColor,fs)
			end
			pcall(fs.SetFontObject,fs,A.font(role))
			if read and type(r)=="number"and fs.SetTextColor then
				pcall(fs.SetTextColor,fs,r,g,b,a)
			end
		end
	end
	local fallen={}
	for role in pairs(raised)do
		if A.isRole(role)and not A.fontShipped(role)then
			fallen[#fallen+1]=role
		end
	end
	table.sort(fallen)
	return fallen
end

local labelMeasure

function A.labelWidth(text,role)
	if not labelMeasure then
		labelMeasure=UIParent:CreateFontString(nil,"ARTWORK")
	end
	A.style(labelMeasure,role or"cardText","text")
	return A.measureText(labelMeasure,tostring(text or""))
end

function A.measureText(measure,text)
	if type(measure)=="table"and type(measure.GetStringWidth)=="function"then
		measure:SetText(text)
		local ok,w=pcall(measure.GetStringWidth,measure)
		if ok and type(w)=="number"then
			return w
		end
	end
	return#text*6
end

function A.sizeSectionList(list)
	local widest=0
	for i=1,#list.choices do
		widest=math.max(widest,A.labelWidth(list.choices[i].label,"label"))
	end
	local width=math.ceil(widest)+A.metric("sectionIndent")*2
	list:SetWidth(width)
	return width
end

local PANEL_TAB_IDLE={"Left","Middle","Right"}
local PANEL_TAB_ACTIVE={"LeftActive","MiddleActive","RightActive"}
local PANEL_TAB_HOVER={"LeftHighlight","MiddleHighlight","RightHighlight"}

local tabbed={}

local function showArt(tab,keys,shown)
	for i=1,#keys do
		local region=rawget(tab,keys[i])
		if type(region)=="table"and region.SetShown then
			region:SetShown(shown)
		end
	end
end

local function paintPanelTab(frame,index,tab,flat)
	local chosen=frame.selectedTab==index
	if flat or tab.wasFlat then
		showArt(tab,PANEL_TAB_IDLE,not flat and not chosen)
		showArt(tab,PANEL_TAB_ACTIVE,not flat and chosen)
		showArt(tab,PANEL_TAB_HOVER,not flat)
		tab.wasFlat=flat
	end
	if not tab.flatBg then
		tab.flatBg=tab:CreateTexture(nil,"BACKGROUND")
		tab.flatBg:SetAllPoints(tab)
		tab.flatEdges=A.hairlineEdges(tab)
	end
	tab.flatBg:SetShown(flat)
	for i=1,#tab.flatEdges do
		tab.flatEdges[i]:SetShown(flat)
	end
	if flat then
		local r,g,b,a=A.color(chosen and"panel"or"panelDeep")
		tab.flatBg:SetColorTexture(r,g,b,a or 1)
		r,g,b,a=A.color("hairline")
		for i=1,#tab.flatEdges do
			tab.flatEdges[i]:SetColorTexture(r,g,b,a or 1)
		end
	end
end

function A.applyPanelTabs()
	local done=0
	local flat=A.theme()=="flat"
	for index=1,#tabbed do
		local frame=tabbed[index]
		local ok,err=pcall(function()
			local tabs=rawget(frame,"Tabs")
			if type(tabs)=="table"then
				for i=1,#tabs do
					paintPanelTab(frame,i,tabs[i],flat)
				end
			end
		end)
		if ok then
			done=done+1
		elseif A.drop then
			A.drop("chrome",err)
		end
	end
	return done==#tabbed
end

function A.registerWindow(frame)
	if type(frame)~="table"then
		return false
	end
	A.registerChrome(frame)
	for i=1,#tabbed do
		if tabbed[i]==frame then
			A.applyPanelTabs()
			return false
		end
	end
	tabbed[#tabbed+1]=frame
	A.applyPanelTabs()
	return true
end

local REDRAWS={
	{"tabs","applyPanelTabs"},
	{"journal","journalRedraw"},
	{"settings","repaintSettingsTab"},
	{"map","redrawMap"},
	{"broker","brokerRefresh"},
}

local lastRegions=0

function A.repaintOwn()
	local count=repaintRegions()
	lastRegions=count
	for _,step in ipairs(REDRAWS)do
		local run=A[step[2]]
		if type(run)=="function"then
			local ok,err=pcall(run)
			if not ok and A.drop then
				A.drop("repaint."..step[1],err)
			end
		end
	end
end

function A.repaintPalette()
	A.repaintTheme()
	return lastRegions
end

local function tracePalette(asked,moved)
	if A.trace then
		A.trace("palette",{theme=A.theme(),types=A.typePalette(),dense=A.denseRows(),
			asked=asked or"call",state=moved and"moved"or"drawn",regions=moved and lastRegions or nil},
			"data")
	end
end

local function canStore(asked)
	local db=A.savedDB and A.savedDB()
	if not db or not(A.writable and A.writable())then
		tracePalette(asked,false)
		return false
	end
	if type(db.ui)~="table"then
		db.ui={}
	end
	return true
end

function A.notifyThemeSetting()
	A.notifySettingsPage("theme")
end

function A.notifyDenseRowsSetting()
	if A.journalRelayout then
		A.journalRelayout("denseRows")
	end
	A.notifySettingsPage("denseRows")
end

function A.chooseTheme(name,asked)
	if type(name)~="string"or(name~="blizzard"and name~="flat")or not canStore(asked)then
		return false
	end
	local moved=A.setTheme(name)==true
	tracePalette(asked,moved)
	return moved
end

function A.chooseDenseRows(on,asked)
	if not canStore(asked)then
		return false
	end
	local moved=A.setDenseRows(on==true,asked)==true
	tracePalette(asked,moved)
	return moved
end

function A.setTypePalette(name,asked)
	if not A.isTypePalette(name)or not canStore(asked)then
		return false
	end
	if A.typePalette()==name then
		tracePalette(asked,false)
		return false
	end
	local ui=A.UI_CONFIG.ui()
	if not ui then
		tracePalette(asked,false)
		return false
	end
	ui.typePalette=name~=A.defaultTypePalette()and name or nil
	A.repaintTheme(function()
		A.notifySettingsPage("typePalette")
	end)
	tracePalette(asked,true)
	return true
end

local lookBefore=nil

function A.keepLook()
	if lookBefore~=nil or not(A.sandboxed and A.sandboxed())then
		return false
	end
	local db=A.savedDB and A.savedDB()
	local ui=type(db)=="table"and type(db.ui)=="table"and db.ui or nil
	lookBefore={hadUi=ui~=nil,theme=ui and ui.theme,denseRows=ui and ui.denseRows,
		typePalette=ui and ui.typePalette}
	if A.trace then
		A.trace("look",{op="kept",theme=lookBefore.theme or"blizzard",dense=lookBefore.denseRows==true,
			types=lookBefore.typePalette or A.defaultTypePalette()},"data")
	end
	return true
end

function A.restoreLook()
	local held=lookBefore
	if held==nil then
		return false
	end
	lookBefore=nil
	local db=A.savedDB and A.savedDB()
	if type(db)~="table"then
		return false
	end
	if type(db.ui)~="table"then
		db.ui={}
	end
	local denseMoved=(db.ui.denseRows==true)~=(held.denseRows==true)
	db.ui.theme,db.ui.denseRows,db.ui.typePalette=held.theme,held.denseRows,held.typePalette
	if not held.hadUi and next(db.ui)==nil then
		db.ui=nil
	end
	if denseMoved and A.journalRelayout then
		pcall(A.journalRelayout,"denseRows")
	end
	if A.trace then
		A.trace("look",{op="restored",theme=held.theme or"blizzard",dense=held.denseRows==true,
			types=held.typePalette or A.defaultTypePalette()},"data")
	end
	return true
end

function A.noteError(err,where)
	if A.drop then
		A.drop(tostring(where or"ui"),err)
	end
end
