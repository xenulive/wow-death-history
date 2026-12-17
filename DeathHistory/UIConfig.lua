-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local BLIZZARD={
	panel={0,0,0,0},
	titleBar={0,0,0,0},

	text={0.902,0.910,0.925,1},
	label={1,0.820,0,1},
	dim={0.541,0.573,0.612,1},
	labelMuted={0.702,0.604,0.180,1},

	hairline={1,1,1,0.12},
	divider={1,1,1,0.07},
	selection={1,0.820,0,0.20},
	hover={1,1,1,0.10},

	panelDeep={0,0,0,0.25},
	field={0,0,0,0.45},
	accent={1,0.820,0,1},
	bright={0.953,0.961,0.969,1},
	dimmer={0.357,0.384,0.420,1},

	listGround={0,0,0,0.38},
	listEdge={1,0.820,0,0.22},

	figureBad={1,0.353,0.353,1},
	figureGood={0.373,0.812,0.502,1},
	figureTime={0.784,0.514,0.306,1},
	figureLevel={0.290,0.678,0.780,1},

	schoolPhysical={1,1,0,1},
	schoolHoly={1,0.902,0.502,1},
	schoolFire={1,0.502,0,1},
	schoolNature={0.302,1,0.302,1},
	schoolFrost={0.502,1,1,1},
	schoolShadow={0.502,0.502,1,1},
	schoolArcane={1,0.502,1,1},
	recapCardGround={0,0,0,0.38},
	recapCardEdge={1,1,1,0.12},
	recapKillWash={1,0.353,0.353,0.12},
	recapTipGround={0.071,0.082,0.102,1},
	recapTipEdge={1,1,1,0.16},
	cardPickGround={1,0.82,0,0.10},
	cardPickEdge={1,0.82,0,0.65},
	hitBar={0.902,0.910,0.925,0.55},

	chartBar={1,0.82,0,1},
	chartBarPast={1,0.82,0,0.45},
	chartQuiet={0.702,0.604,0.180,1},
	tileGround={1,1,1,0.06},
	track={1,1,1,0.1},
	rankBar={0.702,0.604,0.180,1},
	recordGround={0.090,0.102,0.122,0.86},
	recordStretch={0.373,0.812,0.502,1},
	recordKiller={1,0.353,0.353,1},
	recordZone={0.784,0.514,0.306,1},
	recordDay={0.435,0.659,0.863,1},
	recordDead={0.659,0.545,0.878,1},
	recordLevel={0.290,0.678,0.780,1},
	classBar={1,1,1,0.8},

	inset={0,0,0,0.25},
	insetEdge={1,0.820,0,0.22},
	cardTitle={1,0.820,0,1},
	faint={0.239,0.263,0.290,1},
	menuGround={0.071,0.082,0.102,1},

	meterFill={1,0.82,0,0.9},
	roomGround={1,0.82,0,0.12},
	cardGround={1,1,1,0.06},
	cardGroundChosen={1,1,1,0.14},
	cardDot={1,0.82,0,1},
	fault={0.9,0.3,0.25,1},
	faultGround={0.9,0.3,0.25,0.15},

	startTileGround={0,0,0,0.35},
	toastGround={0,0,0,0.7},
	minimapGround={0,0,0,0.6},
	mapKeyGround={0,0,0,0.6},
	markerRed={0.902,0.224,0.204,1},
	markerWhite={1,1,1,1},
	markerYellow={1,0.820,0.180,1},
	markerGreen={0.329,0.800,0.369,1},
	markerBlue={0.290,0.584,1,1},
	markerPurple={0.690,0.420,0.957,1},
	heatLow={1,0.890,0.250,1},
	heatMid={1,0.549,0.102,1},
	heatHigh={0.722,0.051,0.051,1},

	link="ffd100",
	linkText={1,0.820,0,1},
	tooltipGround={0.09,0.09,0.19,1},
	chat="00ff00",
}

local FLAT_SURFACES={
	panel={0.090,0.102,0.122,1},
	titleBar={0.118,0.133,0.161,1},
	panelDeep={0.071,0.082,0.102,1},
	field={0.059,0.071,0.086,1},
	hairline={1,1,1,0.09},
	divider={1,1,1,0.05},
	selection={1,0.820,0,0.16},
	hover={1,1,1,0.055},
	label={0.788,0.635,0.153,1},
	labelMuted={0.541,0.573,0.612,1},
	cardTitle={0.788,0.635,0.153,1},
	inset={0.071,0.082,0.102,1},
	insetEdge={1,1,1,0.09},
	listGround={0.071,0.082,0.102,1},
	listEdge={1,1,1,0.09},
	recapCardGround={0.071,0.082,0.102,1},
	recapCardEdge={1,1,1,0.09},
	cardPickGround={1,0.82,0,0.08},
	tileGround={1,1,1,0.04},
	track={1,1,1,0.07},
	recordGround={0.071,0.082,0.102,1},
	cardGround={1,1,1,0.04},
	cardGroundChosen={1,1,1,0.10},
	roomGround={1,0.82,0,0.08},
	startTileGround={0.071,0.082,0.102,1},
	toastGround={0.090,0.102,0.122,0.94},
	minimapGround={0.090,0.102,0.122,0.9},
	mapKeyGround={0.090,0.102,0.122,0.9},
}

local FLAT={}
for name,value in pairs(BLIZZARD)do
	FLAT[name]=value
end
for name,value in pairs(FLAT_SURFACES)do
	FLAT[name]=value
end

local TYPE_SETS={
	standard={
		typeWorldpve={0.878,0.361,0.341,1},
		typeWorldpvp={0.659,0.545,0.878,1},
		typeEnvironment={0.435,0.659,0.863,1},
		typeDungeon={0.784,0.514,0.306,1},
		typeRaid={0.290,0.678,0.780,1},
		typeBattleground={0.851,0.549,0.749,1},
		typeArena={0.710,0.827,0.420,1},
		typeUnknown={0.541,0.573,0.612,1},
	},
	colorblind={
		typeWorldpve={0.835,0.369,0,1},
		typeWorldpvp={0.800,0.475,0.655,1},
		typeEnvironment={0.337,0.706,0.914,1},
		typeDungeon={0.902,0.624,0,1},
		typeRaid={0,0.447,0.698,1},
		typeBattleground={0,0.620,0.451,1},
		typeArena={0.941,0.894,0.259,1},
		typeUnknown={0.541,0.573,0.612,1},
	},
}
local DEFAULT_TYPES="standard"

local SIZES={
	fine={size=10,flags=""},
	small={size=11,flags=""},
	figure={size=16,flags=""},
	headline={size=26,flags=""},
	cardBody={size=13,flags=""},
	cardSmall={size=12,flags=""},
}

local ROLES={
	title={file="BarlowSemiCondensed-SemiBold.ttf",scale="section",fallback="GameFontHighlight",color="text",
		flags="",names=true},
	heading={file="BarlowSemiCondensed-SemiBold.ttf",scale="section",fallback="GameFontNormal",color="label",
		flags="",names=true},
	headingLarge={file="BarlowSemiCondensed-SemiBold.ttf",scale="large",fallback="GameFontNormalLarge",color="label",
		flags="",names=true},
	headingItalic={file="BarlowSemiCondensed-Italic.ttf",scale="large",fallback="GameFontNormalLarge",color="label",
		flags="",names=true},
	label={file="IBMPlexMono-SemiBold.ttf",scale="small",fallback="GameFontNormalSmall",color="label",
		flags="",names=true},
	cardHead={file="BarlowSemiCondensed-SemiBold.ttf",scale="body",fallback="GameFontHighlightSmall",color="cardTitle",
		flags="",names=true},
	cardText={file="BarlowSemiCondensed-Regular.ttf",scale="cardBody",fallback="GameFontHighlight",color="text",
		flags="",names=true},
	cardLabel={file="BarlowSemiCondensed-Regular.ttf",scale="cardSmall",fallback="GameFontHighlightSmall",color="text",
		flags="",names=true},
	body={file="BarlowSemiCondensed-Regular.ttf",scale="body",fallback="GameFontHighlightSmall",color="text",
		flags="",names=true},
	bodyText={file="BarlowSemiCondensed-Regular.ttf",scale="body",fallback="GameFontHighlightSmall",color="text",
		flags="",names=true},
	bodyItalic={file="BarlowSemiCondensed-Italic.ttf",scale="body",fallback="GameFontHighlightSmall",color="text",
		flags="",names=true},
	bodyMedium={file="BarlowSemiCondensed-Medium.ttf",scale="section",fallback="GameFontHighlight",color="text",
		flags="",names=true},
	note={file="BarlowSemiCondensed-Regular.ttf",scale="small",fallback="GameFontDisableSmall",color="dim",
		flags="",names=true},
	number={file="IBMPlexMono-SemiBold.ttf",scale="section",fallback="GameFontHighlight",color="text",
		flags="",names=true},
	numberFigure={file="IBMPlexMono-SemiBold.ttf",scale="figure",fallback="GameFontHighlightLarge",color="text",
		flags="",names=true},
	numberSmall={file="IBMPlexMono-Regular.ttf",scale="small",fallback="GameFontHighlightSmall",color="text",
		flags="",names=true},
	numberHuge={file="IBMPlexMono-SemiBold.ttf",scale="headline",fallback="GameFontNormalLarge",color="text",
		flags="",names=true},
	numberNote={file="IBMPlexMono-Regular.ttf",scale="fine",fallback="GameFontDisableSmall",color="dim",
		flags="",names=true},
	stripLabel={file="BarlowSemiCondensed-SemiBold.ttf",scale="body",fallback="GameFontNormalSmall",color="label",
		flags="",names=true},
	stripFigure={file="IBMPlexMono-SemiBold.ttf",scale="headline",fallback="GameFontNormalLarge",color="text",
		flags="",names=true},
	rowClock={file="IBMPlexMono-Regular.ttf",scale="fine",fallback="GameFontDisableSmall",color="dim",
		flags="",names=true},
}

local LARGE_ROLES={
	body=true,bodyText=true,bodyItalic=true,bodyMedium=true,label=true,note=true,number=true,
	numberSmall=true,cardText=true,cardLabel=true,rowClock=false,
}

local METRICS={
	rowListRow=32,cardRow=28,cardHead=30,setCardPad=12,setCardGap=8,cardIndent=16,
	toggleWidth=32,toggleHeight=18,toggleKnob=14,
	pillGap=4,actionMin=80,stepMin=26,stepFigure=44,
	optionsRow=24,sectionIndent=10,tabUnderline=2,controlHeight=20,
	entryInsetX=6,entryInsetY=2,
	dropdownWidth=150,dropdownWidthMax=320,dropdownRow=18,dropdownRows=8,dropdownPad=3,
	dropdownCaret=6,
	titleActionGap=4,
	tooltipMeasure=480,
	gripInset=2,
}

local DENSE_ROWS={rowListRow="body"}

local DENSE_FACTOR=2/3
local DENSE_PAD=4

local function denseMetric(name)
	local role=DENSE_ROWS[name]
	if role==nil then
		return nil
	end
	local value=METRICS[name]
	if A.denseRows()then
		value=math.max(math.floor(value*DENSE_FACTOR+0.5),A.fontSize(role)+DENSE_PAD)
	end
	return value
end

function A.typePalette()
	local db=type(A.savedDB)=="function"and A.savedDB()or nil
	local stored=type(db)=="table"and type(db.ui)=="table"and db.ui.typePalette or nil
	if type(stored)=="string"and TYPE_SETS[stored]then
		return stored
	end
	return DEFAULT_TYPES
end

function A.isTypePalette(name)
	return type(name)=="string"and TYPE_SETS[name]~=nil
end

function A.typeSet(name)
	return TYPE_SETS[name]
end

function A.defaultTypePalette()
	return DEFAULT_TYPES
end

function A.roleColor(role)
	local spec=ROLES[role]
	return spec and spec.color or nil
end

function A.isRole(role)
	return ROLES[role]~=nil
end

function A.roles()
	local out={}
	for role in pairs(ROLES)do
		out[#out+1]=role
	end
	table.sort(out)
	return out
end

A.UI_CONFIG={
	folder="DeathHistory",
	name="DeathHistory",
	ui=function()
		local db=type(A.savedDB)=="function"and A.savedDB()or nil
		return type(db)=="table"and type(db.ui)=="table"and db.ui or nil
	end,
	palette={flat=FLAT,blizzard=BLIZZARD},
	overlay=function()
		local key=A.typePalette()
		return key,TYPE_SETS[key]
	end,
	overlayName="typePalette",
	sizes=SIZES,
	roles=ROLES,
	largeRoles=LARGE_ROLES,
	metrics=METRICS,
	metric=denseMetric,
	repaint=function()
		if type(A.repaintOwn)=="function"then
			A.repaintOwn()
		end
	end,
	author={
		credit="Xenu",
		forever={name="Xenu Live",note="Normal",faction="Alliance",class="WARLOCK"},
		retail={name="Xenu",note="Sentinels",faction="Alliance",class="WARLOCK"},
	},
}
