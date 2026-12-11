-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local ADDON_PATH="Interface\\AddOns\\DeathHistory\\"

local PALETTE={
	text={1,1,1},
	label={1,0.820,0},
	dim={0.5,0.5,0.5},
	labelMuted={0.702,0.604,0.180},

	hairline={1,1,1,0.12},
	divider={1,1,1,0.07},
	selection={1,0.820,0,0.20},
	hover={1,1,1,0.10},

	panelDeep={0,0,0,0.25},
	field={0,0,0,0.45},
	accent={1,0.820,0},
	bright={0.953,0.961,0.969},
	dimmer={0.357,0.384,0.420},

	listGround={0,0,0,0.38},
	listEdge={1,0.820,0,0.22},

	figureBad={1,0.353,0.353},
	figureGood={0.373,0.812,0.502},
	figureTime={0.784,0.514,0.306},
	figureLevel={0.290,0.678,0.780},

	typeWorldpve={0.878,0.361,0.341},
	typeWorldpvp={0.659,0.545,0.878},
	typeEnvironment={0.435,0.659,0.863},
	typeDungeon={0.784,0.514,0.306},
	typeRaid={0.290,0.678,0.780},
	typeBattleground={0.851,0.549,0.749},
	typeArena={0.851,0.549,0.749},
	typeUnknown={0.541,0.573,0.612},

	schoolPhysical={1,1,0},
	schoolHoly={1,0.902,0.502},
	schoolFire={1,0.502,0},
	schoolNature={0.302,1,0.302},
	schoolFrost={0.502,1,1},
	schoolShadow={0.502,0.502,1},
	schoolArcane={1,0.502,1},
	recapCardGround={0,0,0,0.38},
	recapCardEdge={1,1,1,0.12},
	recapKillWash={1,0.353,0.353,0.12},
	cardPickGround={1,0.82,0,0.10},
	cardPickEdge={1,0.82,0,0.65},
	hitBar={0.902,0.910,0.925,0.55},

	chartBar={1,0.82,0,1},
	chartBarPast={1,0.82,0,0.45},
	tileGround={1,1,1,0.06},
	track={1,1,1,0.1},
	rankBar={0.702,0.604,0.180},
	recordGround={0.090,0.102,0.122,0.86},
	recordStretch={0.373,0.812,0.502},
	recordKiller={1,0.353,0.353},
	recordZone={0.784,0.514,0.306},
	recordDay={0.435,0.659,0.863},
	recordDead={0.659,0.545,0.878},
	recordLevel={0.290,0.678,0.780},
	classBar={1,1,1,0.8},

	meterFill={1,0.82,0,0.9},
	roomGround={1,0.82,0,0.12},
	cardGround={1,1,1,0.06},
	cardGroundChosen={1,1,1,0.14},
	cardDot={1,0.82,0,1},
	fault={0.9,0.3,0.25},
	faultGround={0.9,0.3,0.25,0.15},

	startTileGround={0,0,0,0.35},
	toastGround={0,0,0,0.7},
	minimapGround={0,0,0,0.6},
	mapKeyGround={0,0,0,0.6},
	mapEdge={0,0,0,1},
	heatCell={1,0,0},

	link={1,0.820,0},
}

local TYPE_ENTRIES={
	worldpve="typeWorldpve",worldpvp="typeWorldpvp",environment="typeEnvironment",
	dungeon="typeDungeon",raid="typeRaid",battleground="typeBattleground",arena="typeArena",
	unknown="typeUnknown",
}

local SCHOOL_ENTRIES={
	[1]="schoolPhysical",[2]="schoolHoly",[4]="schoolFire",[8]="schoolNature",
	[16]="schoolFrost",[32]="schoolShadow",[64]="schoolArcane",
}

function A.palette()
	return PALETTE
end

function A.color(name)
	local c=PALETTE[name]or PALETTE.text
	return c[1],c[2],c[3],c[4]or 1
end

function A.typeColor(kind)
	return A.color(TYPE_ENTRIES[kind]or"typeUnknown")
end

function A.schoolColor(bit)
	return A.color(SCHOOL_ENTRIES[bit]or"text")
end

function A.schoolEntry(bit)
	return SCHOOL_ENTRIES[bit]
end

local function channelByte(value)
	return math.floor(value*255+0.5)
end

function A.colorHex(r,g,b,a)
	local function byte(value,fallback)
		return channelByte(type(value)=="number"and value or fallback)
	end
	return("%02x%02x%02x%02x"):format(byte(r,0),byte(g,0),byte(b,0),byte(a,1))
end

function A.channelEscape(r,g,b)
	return("|cff%02x%02x%02x"):format(channelByte(r or 1),channelByte(g or 1),channelByte(b or 1))
end

function A.colorEscape(name)
	local r,g,b=A.color(name)
	return A.channelEscape(r,g,b)
end

function A.tinted(text,r,g,b)
	return A.channelEscape(r,g,b)..tostring(text).."|r"
end

function A.tone(colored,text,r,g,b)
	if colored then
		return A.tinted(text,r,g,b)
	end
	return text
end

function A.untinted(text)
	return(tostring(text):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
end

function A.classColor(token)
	local colors=type(RAID_CLASS_COLORS)=="table"and RAID_CLASS_COLORS or nil
	local c=colors and token and colors[token]or nil
	if type(c)=="table"and type(c.r)=="number"and type(c.g)=="number"and type(c.b)=="number"then
		return c.r,c.g,c.b
	end
	local r,g,b=A.color("text")
	return r,g,b
end

local SIZES={
	micro=10,
	small=11,
	body=12,
	section=13,
	figure=16,
	large=19,
}

local ROLES={
	title={file="BarlowSemiCondensed-SemiBold.ttf",scale="section",fallback="GameFontHighlight",color="text"},
	heading={file="BarlowSemiCondensed-SemiBold.ttf",scale="section",fallback="GameFontNormal",color="label"},
	headingLarge={file="BarlowSemiCondensed-SemiBold.ttf",scale="large",fallback="GameFontNormalLarge",color="label"},
	headingItalic={file="BarlowSemiCondensed-Italic.ttf",scale="large",fallback="GameFontNormalLarge",color="label"},
	label={file="BarlowSemiCondensed-SemiBold.ttf",scale="small",fallback="GameFontNormalSmall",color="label"},
	body={file="BarlowSemiCondensed-Regular.ttf",scale="body",fallback="GameFontHighlightSmall",color="text"},
	bodyItalic={file="BarlowSemiCondensed-Italic.ttf",scale="body",fallback="GameFontHighlightSmall",color="text"},
	bodyMedium={file="BarlowSemiCondensed-Medium.ttf",scale="section",fallback="GameFontHighlight",color="text"},
	note={file="BarlowSemiCondensed-Regular.ttf",scale="small",fallback="GameFontDisableSmall",color="dim"},
	number={file="IBMPlexMono-SemiBold.ttf",scale="section",fallback="GameFontHighlight",color="text"},
	numberLarge={file="IBMPlexMono-SemiBold.ttf",scale="figure",fallback="GameFontHighlightLarge",color="text"},
	numberSmall={file="IBMPlexMono-Regular.ttf",scale="small",fallback="GameFontHighlightSmall",color="text"},
	numberNote={file="IBMPlexMono-Regular.ttf",scale="micro",fallback="GameFontDisableSmall",color="dim"},
}

local DEFAULT_FALLBACK="GameFontHighlightSmall"

local SCRIPT_GATE={
	ruRU={"BarlowSemiCondensed"},
	koKR={"BarlowSemiCondensed","IBMPlexMono"},
	zhCN={"BarlowSemiCondensed","IBMPlexMono"},
	zhTW={"BarlowSemiCondensed","IBMPlexMono"},
}

local FAMILIES={"BarlowSemiCondensed","IBMPlexMono"}

local NAME_ALPHABETS={"roman","russian","korean","simplifiedchinese","traditionalchinese"}

local ALPHABET_SOURCE="GameFontNormal"

local fonts={}
local shipped=nil

local LARGE_ROLES={
	body=true,bodyItalic=true,bodyMedium=true,label=true,note=true,number=true,numberSmall=true,
}

local LARGE_STEP=1

local styled=setmetatable({},{__mode="k"})

function A.largeText()
	return type(A.setting)=="function"and A.setting("largeText")==true
end

function A.fontRaised(role)
	return LARGE_ROLES[role]==true and A.largeText()
end

local function sizeSuffix(role)
	return A.fontRaised(role)and"_large"or""
end

local familyBuilds={}

local locale=nil

local function clientLocale()
	if locale==nil then
		locale=false
		if type(GetLocale)=="function"then
			local ok,value=pcall(GetLocale)
			if ok and type(value)=="string"and value~=""then
				locale=value
			end
		end
	end
	return locale or nil
end

local function gatedFace(spec)
	local here=clientLocale()
	local families=here and SCRIPT_GATE[here]or nil
	if type(families)~="table"then
		return false
	end
	for i=1,#families do
		if spec.file:find(families[i],1,true)==1 then
			return true
		end
	end
	return false
end

local function build(role,spec)
	if type(CreateFont)~="function"then
		return _G[spec.fallback]
	end

	local object=CreateFont("DeathHistoryFont_"..role..sizeSuffix(role))
	if type(object)~="table"then
		return _G[spec.fallback]
	end

	local ok=pcall(function()
		object:SetFont(ADDON_PATH.."fonts\\"..spec.file,A.fontSize(role),"")
	end)

	local path=ok and object.GetFont and object:GetFont()or nil
	if type(path)~="string"or path==""then
		shipped=false
		return _G[spec.fallback]
	end

	if shipped==nil then
		shipped=true
	end
	return object
end

local function alphabetFile(alphabet)
	local source=_G[ALPHABET_SOURCE]
	if type(source)~="table"or type(source.GetFontObjectForAlphabet)~="function"then
		return nil
	end
	local ok,object=pcall(source.GetFontObjectForAlphabet,source,alphabet)
	if not ok or type(object)~="table"or type(object.GetFont)~="function"then
		return nil
	end
	local read,file=pcall(object.GetFont,object)
	if read and type(file)=="string"and file~=""then
		return file
	end
	return nil
end

local function family(role,spec,face)
	local held={game={},own={}}
	familyBuilds[role]=held
	local create=_G.CreateFontFamily
	local object=face
	if type(create)~="function"then
		held.reason="no-api"
	else
		local own=ADDON_PATH.."fonts\\"..spec.file
		local members={}
		for i=1,#NAME_ALPHABETS do
			local alphabet=NAME_ALPHABETS[i]
			local file=alphabet~="roman"and alphabetFile(alphabet)or nil
			if file then
				held.game[#held.game+1]=alphabet
			else
				file=own
				if alphabet~="roman"then
					held.own[#held.own+1]=alphabet
				end
			end
			members[i]={alphabet=alphabet,file=file,height=A.fontSize(role),flags=""}
		end
		local ok,built=pcall(create,"DeathHistoryFamily_"..role..sizeSuffix(role),members)
		local path=nil
		if ok and type(built)=="table"and type(built.GetFont)=="function"then
			local read,file=pcall(built.GetFont,built)
			path=read and file or nil
		end
		if not ok then
			held.reason="threw"
		elseif type(path)~="string"or path==""then
			held.reason="unread"
		else
			held.reason="built"
			object=built
		end
	end
	if A.trace then
		A.trace("fontFamily",{
			fontRole=role,
			state=held.reason,
			gameFaces=#held.game>0 and table.concat(held.game,",")or nil,
			ownFaces=#held.own>0 and table.concat(held.own,",")or nil,
		},"data")
	end
	return object
end

function A.font(role)
	local spec=ROLES[role]
	if not spec then
		return _G[DEFAULT_FALLBACK]
	end
	local key=role..sizeSuffix(role)
	if fonts[key]==nil then
		if gatedFace(spec)then
			fonts[key]=_G[spec.fallback]
		else
			local face=build(role,spec)
			if face and face~=_G[spec.fallback]then
				face=family(role,spec,face)
			end
			fonts[key]=face or _G[spec.fallback]
		end
	end
	return fonts[key]
end

function A.applyLargeText()
	for fs,role in pairs(styled)do
		if LARGE_ROLES[role]and fs.SetFontObject then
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
	for role in pairs(LARGE_ROLES)do
		if not A.fontShipped(role)then
			fallen[#fallen+1]=role
		end
	end
	table.sort(fallen)
	return fallen
end

function A.fontFamily(role)
	local held=familyBuilds[role]
	if held==nil then
		return nil
	end
	local game,own={},{}
	for i=1,#held.game do
		game[i]=held.game[i]
	end
	for i=1,#held.own do
		own[i]=held.own[i]
	end
	return{reason=held.reason,game=game,own=own}
end

function A.fontSize(role)
	local spec=ROLES[role]
	local size=SIZES[spec and spec.scale or"body"]or SIZES.body
	if A.fontRaised(role)then
		size=size+LARGE_STEP
	end
	return size
end

function A.fontShipped(role)
	local spec=ROLES[role]
	return spec~=nil and A.font(role)~=_G[spec.fallback]
end

function A.fontsLoaded()
	return shipped
end

function A.fontsGated()
	local here=clientLocale()
	local families=here and SCRIPT_GATE[here]or nil
	if type(families)~="table"then
		return nil
	end
	return here,#families>=#FAMILIES
end

function A.style(fontString,role,colorName)
	if type(fontString)~="table"then
		return false
	end
	local object=A.font(role)
	if object and fontString.SetFontObject then
		pcall(fontString.SetFontObject,fontString,object)
	end
	if styled[fontString]~=nil then
		styled[fontString]=role
	end
	local spec=ROLES[role]
	local name=colorName or(spec and spec.color)
	if name and fontString.SetTextColor then
		fontString:SetTextColor(A.color(name))
	end
	return true
end

function A.text(parent,role,layer,justify)
	local fs=parent:CreateFontString(nil,layer or"ARTWORK")
	styled[fs]=role
	A.style(fs,role)
	fs:SetJustifyH(justify or"LEFT")
	return fs
end
