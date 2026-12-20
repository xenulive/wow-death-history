-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local LEFT,RIGHT,EDGE=13,10,3
local TYPE_Y,NAME_Y,PLACE_Y,NAME_ICON=10,6,29,19
local TILE_Y,TILE_H,TILE_GAP,TILE_INSET=48,56,6,7
local TILE_LABEL_Y,TILE_FIGURE_Y,TILE_NOTE_Y=6,21,40
local ONE_ROW,TWO_ROWS={119},{110,127}
local WORD_X,WORD_SHARE,WORD_GAP=44,0.62,4
local ICON,ICON_STEP,ICON_GAP=14,4,6
local WASH_SHARE,WASH_ALPHA=0.7,0.15
local RULE_ALPHA=0.55
local TILES=5

local function text(parent,role,justify)
	local fs=A.roleText(parent,role,"OVERLAY",justify)
	fs:SetWordWrap(false)
	return fs
end

local function width(fs)
	local w=fs:GetUnboundedStringWidth()
	return type(w)=="number"and math.ceil(w)or 0
end

function A.buildDeathCard(f)
	local card=CreateFrame("Frame",nil,f)
	A.sunkenBox(card,"recapCardGround","recapCardEdge")
	card.wash=card:CreateTexture(nil,"BORDER")
	card.wash:SetPoint("TOPLEFT",card,"TOPLEFT",EDGE,-1)
	card.wash:SetPoint("BOTTOMLEFT",card,"BOTTOMLEFT",EDGE,1)
	card.edge=card:CreateTexture(nil,"ARTWORK")
	card.edge:SetPoint("TOPLEFT",card,"TOPLEFT",0,0)
	card.edge:SetPoint("BOTTOMLEFT",card,"BOTTOMLEFT",0,0)
	card.edge:SetWidth(EDGE)
	card.icon=card:CreateTexture(nil,"ARTWORK")
	card.name=text(card,"headingLarge")
	card.kind=text(card,"label","RIGHT")
	card.place=text(card,"body")
	card.when=text(card,"body","RIGHT")
	card.tiles={}
	for i=1,TILES do
		local tile={
			ground=card:CreateTexture(nil,"BORDER"),rule=card:CreateTexture(nil,"ARTWORK"),
			label=text(card,"label"),figure=text(card,"numberFigure"),note=text(card,"note"),
		}
		A.paint(tile.ground,"tileGround")
		A.styleRole(tile.label,"label","labelMuted")
		tile.rule:SetHeight(1)
		tile.rule:SetAlpha(RULE_ALPHA)
		card.tiles[i]=tile
	end
	card.words={}
	for _,key in ipairs({"who","build","group","match"})do
		local word={label=text(card,"label"),value=text(card,"body")}
		A.styleRole(word.label,"label","labelMuted")
		word.label:SetText(key:upper())
		card.words[key]=word
	end
	card.crest=card:CreateTexture(nil,"ARTWORK")
	card.class=card:CreateTexture(nil,"ARTWORK")
	card.spec=card:CreateTexture(nil,"ARTWORK")
	card:Hide()
	return card
end

local function at(region,card,x,y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT",card,"TOPLEFT",x,-y)
end

local function paintHead(card,d,w,opts)
	local right=RIGHT+(opts.buttonW or 0)
	card.kind:SetText(d.typeText:upper())
	A.paint(card.kind,A.typeEntry(d.kind),"text")
	card.kind:ClearAllPoints()
	card.kind:SetPoint("TOPRIGHT",card,"TOPRIGHT",-right,-TYPE_Y)
	local room=w-LEFT-right-width(card.kind)-8
	local x=LEFT
	if A.drawClassIcon(card.icon,d.killerClass)then
		card.icon:SetSize(NAME_ICON,NAME_ICON)
		at(card.icon,card,x,NAME_Y)
		x=x+NAME_ICON+ICON_GAP
	end
	A.styleRole(card.name,"headingLarge",d.named and"text"or"dim")
	if d.killerClass then
		card.name:SetTextColor(A.classTint(d.killerClass))
	end
	card.name:SetText(d.name)
	at(card.name,card,x,NAME_Y)
	card.name:SetWidth(math.max(1,room-(x-LEFT)))

	card.place:SetShown(not opts.editing)
	card.when:SetShown(not opts.editing)
	card.when:SetText(d.when)
	card.when:ClearAllPoints()
	card.when:SetPoint("TOPRIGHT",card,"TOPRIGHT",-RIGHT,-PLACE_Y)
	card.place:SetText(d.place)
	at(card.place,card,LEFT,PLACE_Y)
	card.place:SetWidth(math.max(1,w-LEFT-RIGHT-width(card.when)-8))
end

local function paintTiles(card,d,w)
	local shortened={}
	local n=#d.tiles
	local inner=w-LEFT-RIGHT
	local tileW=math.floor((inner-(n-1)*TILE_GAP)/n)
	for i,tile in ipairs(card.tiles)do
		local held=d.tiles[i]
		for _,part in pairs({tile.ground,tile.rule,tile.label,tile.figure,tile.note})do
			part:SetShown(held~=nil)
		end
		tile.key=held and held.key or nil
		if held then
			local x=LEFT+(i-1)*(tileW+TILE_GAP)
			tile.x,tile.w=x,tileW
			at(tile.ground,card,x,TILE_Y)
			tile.ground:SetSize(tileW,TILE_H)
			at(tile.rule,card,x,TILE_Y)
			tile.rule:SetWidth(tileW)
			A.paint(tile.rule,held.color)
			local room=tileW-TILE_INSET
			at(tile.label,card,x+TILE_INSET,TILE_Y+TILE_LABEL_Y)
			tile.label:SetText(held.label)
			if held.shortLabel and width(tile.label)>room then
				tile.label:SetText(held.shortLabel)
				shortened[#shortened+1]=held.key
			end
			tile.label:SetWidth(room)
			at(tile.figure,card,x+TILE_INSET,TILE_Y+TILE_FIGURE_Y)
			tile.figure:SetText(held.figure)
			A.styleRole(tile.figure,"numberFigure",held.color)
			if width(tile.figure)>room then
				A.styleRole(tile.figure,"number",held.color)
			end
			tile.figure:SetWidth(room)
			at(tile.note,card,x+TILE_INSET,TILE_Y+TILE_NOTE_Y)
			tile.note:SetText(held.note or"")
			if held.short and width(tile.note)>room then
				tile.note:SetText(held.short)
			end
			tile.note:SetWidth(room)
		end
	end
	return shortened
end

local function placeWord(card,key,value,x,y,w,lead)
	local word=card.words[key]
	word.label:SetShown(value~=nil)
	word.value:SetShown(value~=nil)
	word.value:SetText(value or"")
	if value==nil then
		return
	end
	at(word.label,card,x,y+1)
	at(word.value,card,x+WORD_X+lead,y)
	word.room=math.max(1,w-WORD_X-lead-WORD_GAP)
	word.value:SetWidth(word.room)
end

local function shareRow(inner,both)
	if not both then
		return inner,inner,0
	end
	local first=math.floor(inner*WORD_SHARE)
	return first,inner-first,first
end

local function paintWords(card,d,w)
	local inner=w-LEFT-RIGHT
	local rows=(d.group or d.match)and TWO_ROWS or ONE_ROW
	local who,build=d.who,d.build
	local art={}

	local x,lead=LEFT+WORD_X,0
	local crest=A.drawCrest(card.crest,who and who.faction or nil)
	local class=A.drawClassIcon(card.class,who and who.class or nil)
	for _,held in ipairs({{crest,card.crest,class and ICON_STEP or ICON_GAP},{class,card.class,ICON_GAP}})do
		if held[1]then
			held[2]:SetSize(ICON,ICON)
			at(held[2],card,x+lead,rows[1]-1)
			lead=lead+ICON+held[3]
			art[#art+1]=held[1]
		end
	end
	local words
	if who then
		local about={}
		if who.level then
			about[#about+1]=tostring(who.level)
		end
		if who.classWord and class~="class"then
			about[#about+1]=who.classWord
		end
		words=A.tinted(who.name or"Unnamed character",A.classTint(who.class))
			..(#about>0 and(" "..A.tinted("("..table.concat(about," ")..")",A.color("dim")))or"")
	end
	local firstW,secondW,secondX=shareRow(inner,who~=nil and build~=nil)
	placeWord(card,"who",words,LEFT,rows[1],firstW,lead)

	local spec=A.drawSpecIcon(card.spec,build and build.spec or nil)
	local buildWords
	if build then
		buildWords=build.unread and A.tinted(build.text,A.color("dim"))or build.text
		if not spec and build.specName then
			buildWords=buildWords.." "..A.tinted(build.specName,A.color("dim"))
		end
	end
	if spec then
		card.spec:SetSize(ICON,ICON)
		at(card.spec,card,LEFT+secondX+WORD_X,rows[1]-1)
		art[#art+1]=spec
	end
	placeWord(card,"build",buildWords,LEFT+secondX,rows[1],secondW,spec and ICON+ICON_GAP or 0)

	firstW,secondW,secondX=shareRow(inner,d.group~=nil and d.match~=nil)
	local group
	if d.group then
		local members={}
		for i,m in ipairs(d.group)do
			local icon=A.classIconEscape(m.class,ICON)
			members[i]=(icon~=""and(icon.." ")or"")..A.tinted(m.name,A.classTint(m.class))
		end
		group=table.concat(members,"  ")
	end
	placeWord(card,"group",group,LEFT,rows[2]or 0,firstW,0)
	placeWord(card,"match",d.match and A.tinted(d.match,A.color("linkText"))or nil,LEFT+secondX,rows[2]or 0,secondW,0)
	return art
end

local lastCard

function A.paintDeathCard(card,d,w,opts)
	local height=A.recapCardSize()
	card:SetSize(w,height)
	A.paint(card.edge,A.typeEntry(d.kind))
	card.wash:SetWidth(math.floor(w*WASH_SHARE))
	local washed=A.paintWash(card.wash,A.typeEntry(d.kind),WASH_ALPHA)
	paintHead(card,d,w,opts)
	local shortened=paintTiles(card,d,w)
	local art=paintWords(card,d,w)
	card:Show()
	local tiles,words={},{}
	for i,held in ipairs(d.tiles)do
		tiles[i]=held.key
	end
	for _,key in ipairs({"who","build","group","match"})do
		if card.words[key].value:IsShown()then
			words[#words+1]=key
		end
	end
	if washed then
		art[#art+1]="wash"
	end
	local tileKeys,wordKeys,artKeys=table.concat(tiles,","),table.concat(words,","),table.concat(art,",")
	local shortKeys=#shortened>0 and table.concat(shortened,",")or"none"
	local stamp=table.concat({tileKeys,shortKeys,wordKeys,artKeys},"/")
	if stamp~=lastCard then
		lastCard=stamp
		A.trace("deathCard",{tiles=tileKeys,short=shortKeys,words=wordKeys,
			art=artKeys~=""and artKeys or"none"},"data")
	end
end

function A.deathCardTile(card,key)
	for _,tile in ipairs(card.tiles)do
		if tile.key==key then
			return tile.x,-TILE_Y,tile.w,TILE_H
		end
	end
	return nil
end

function A.deathCardLine()
	return-(PLACE_Y-3),LEFT
end
