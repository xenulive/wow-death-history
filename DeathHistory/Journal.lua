-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local NAME="DeathHistoryJournal"
local KIND="journal"
local MIN_ROWS=10

local ROW_PAD=4

local function rowHeight()
	return math.max(A.metric("rowListRow"),A.fontSize("body")+ROW_PAD)
end
local HEADER_HEIGHT=18
local LABEL_PAD=4
local RANK_NAME_W,RANK_BAR_X,RANK_BAR_W,RANK_BAR_H,RANK_BAR_TOP=136,156,58,6,5
local RANK_NAME_X=16
local RANK_BAR_GAP=RANK_BAR_X-RANK_NAME_X-RANK_NAME_W
local STAT_COLUMN_W,STAT_COUNT_X,STAT_LINE_W=300,220,264
local STRIP_TOP,STRIP_PAD,FILTER_TOP=-26,12,-52
local SWATCH_SIDE,SWATCH_GAP=7,5
local SWATCH_ROOM=SWATCH_SIDE+SWATCH_GAP
local COUNT_GAP=5
local STRIP_FITS={
	{pad=STRIP_PAD,count="numberSmall",swatch=true},
	{pad=4,count="numberSmall",swatch=true},
	{pad=4,count="numberNote",swatch=true},
	{pad=4,count="numberNote",swatch=true,short=true},
	{pad=4,count="numberNote",swatch=false,short=true},
}
local STRIP_GAP=10
local LIST_TOP,ROWS_TOP=-80,-98
local LIST_GAP=10
local FOOT_BAND=30
local DETAIL_RISE=174+FOOT_BAND
local LIST_X,LIST_RIGHT=14,18
local PANE={min=760,right=16,gap=12,drop=3,least=418}
local ALL="all"
local TYPED="journal:typed"
local DEATHS,INSTANCES,STATS,ABOUT,SETTINGS="deaths","instances","stats","about","settings"
local LEFT_TABS={
	{key=DEATHS,label="Deaths"},
	{key=INSTANCES,label="Instances"},
	{key=STATS,label="Stats"},
}
local RIGHT_TABS={
	{key=SETTINGS,label="Settings"},
	{key=ABOUT,label="About"},
}
local TAB_INDEX={[DEATHS]=1,[INSTANCES]=2,[STATS]=3,[ABOUT]=4,[SETTINGS]=5}
local PAGES={
	[ABOUT]={paint="paintAboutPage",leave="leaveAboutPage"},
	[SETTINGS]={paint="paintSettingsPage",leave="leaveSettingsPage"},
}
local TAB_INSET,TAB_GAP,TAB_OVERLAP=12,3,2
local FOOT_Y,FOOT_SIDE,FOOT_RULE_GAP=14,14,4

function A.footBand()
	return FOOT_BAND
end

function A.footRuleY()
	return FOOT_Y+A.fontSize("note")+FOOT_RULE_GAP
end
local SLOT_H=15
local HOUR_SLOTS=8
local HOUR_HEAD,HOUR_LINE,HOUR_GAP=18,14,2
local HOUR_AXIS={0,6,12,18}
local BAND_HEIGHT,BAND_DROP=60,68
local BAND_LABEL_Y,BAND_FIGURE_Y,BAND_NOTE_Y=-2,-17,-46
local BAND={
	{key="deaths",label="DEATHS",color="text"},
	{key="dead",label="TIME DEAD",color="figureTime"},
	{key="stretch",label="LONGEST ALIVE",color="figureGood"},
	{key="hour",label="DEADLIEST HOUR",color="text"},
	{key="durability",label="DURABILITY LOST",color="figureBad"},
}
BAND.top,BAND.rowsTop=LIST_TOP-BAND_DROP,ROWS_TOP-BAND_DROP
BAND.deaths={
	{key="deaths",label="DEATHS",color="text",share=0.75},
	{key="today",label="TODAY",color="figureBad"},
	{key="stretch",label="LONGEST ALIVE",color="figureGood"},
	{key="dead",label="TIME DEAD",color="figureTime"},
	{key="killer",label="TOP KILLER",color="text",share=1.25},
}
local OVERVIEW,CAUSES,CHARTS="overview","causes","charts"
local STATS_PAGES={
	{key=OVERVIEW,label="Overview"},
	{key=CAUSES,label="Causes"},
	{key=CHARTS,label="Charts"},
}
local CHARTS_CUT=112+FOOT_BAND
local FIGURE_PLACE={
	["Most deaths at level"]={page=OVERVIEW,column=1},
	["Deadliest zones"]={page=OVERVIEW,column=1},
	["Top killers"]={page=OVERVIEW,column=2},
	["Deadliest hour"]={page=OVERVIEW,band=true},
	["Time dead"]={page=OVERVIEW,band=true},
	["Durability lost coming back"]={page=OVERVIEW,band=true},
	["How you came back"]={page=OVERVIEW,column=2},
	["Longest without dying"]={page=OVERVIEW,band=true},
	["By killer kind"]={page=CAUSES,column=1},
	["Solo or grouped"]={page=CAUSES,column=1},
	["Movement state"]={page=CAUSES,column=2},
	["Time played per death"]={page=CAUSES,column=2},
	["By attackers"]={page=CAUSES,column=2},
	["By build"]={page=CAUSES,column=1},
}
local RANKED={
	["Most deaths at level"]=true,["Deadliest zones"]=true,["Top killers"]=true,
	["By killer kind"]=true,["Time played per death"]=true,["By build"]=true,
}
local EVERY_ROW={}
for label in pairs(RANKED)do
	EVERY_ROW[label]=math.huge
end
local NO_LABEL_PLACE={page=OVERVIEW,column=1}
local TRASH=""
local NO_ROWS={}

local COLUMNS={
	{key="when",label="When",width=100,figure=true,word="when",up="oldest first",down="newest first"},
	{key="char",label="Character",width=90,word="character",up="A to Z",down="Z to A"},
	{key="level",label="Lvl",width=32,figure=true,word="level",up="low to high",down="high to low"},
	{key="type",label="Type",width=110,word="type",up="A to Z",down="Z to A"},
	{key="killer",label="Killer",width=140,word="killer",up="A to Z",down="Z to A",grows="odd"},
	{key="zone",label="Zone",width=128,word="zone",up="A to Z",down="Z to A",grows="even"},
}
local WHEN_SAMPLE={
	["12"]={year=2026,month=12,day=30,hour=0,min=59},
	["24"]={year=2026,month=12,day=30,hour=23,min=59},
}
local LIST_BASE=0
for _,col in ipairs(COLUMNS)do
	LIST_BASE=LIST_BASE+col.width
end

local TYPE_ORDER={"worldpve","worldpvp","environment","dungeon","raid","battleground","arena","unknown"}

local view={
	tab=DEATHS,type=ALL,char=ALL,search="",sort="when",descending=true,offset=0,
	all={},entries={},stats={},statRecords={},statsPage=OVERVIEW,rows=MIN_ROWS,
}

local journal
local layout

local function placeFootRule(f)
	if not f.footRule then
		return
	end
	local y=A.footRuleY()
	f.footRule:ClearAllPoints()
	f.footRule:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",FOOT_SIDE,y)
	f.footRule:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-FOOT_SIDE,y)
end

function A.shortTime(rec)
	return A.clockShort(rec.at)
end

local function groupKey(t)
	if type(t)~="table"then
		return nil
	end
	local id,name=A.num(t.id),A.str(t.name)
	if id then
		return"id:"..id,name,id
	elseif name then
		return"name:"..name,name,nil
	end
	return nil
end

local function placeIn(entry,rec)
	local kind=A.classify(rec)
	if kind~="dungeon"and kind~="raid"then
		return
	end
	local inst,instName=groupKey(rec.instance)
	if not inst then
		return
	end
	entry.inst,entry.instName=inst,instName
	local boss,bossName,bossId=groupKey(rec.encounter)
	entry.boss,entry.bossName,entry.bossId=boss or TRASH,bossName,bossId
end

local function entryFor(rec,pos,chars)
	local when=A.shortTime(rec)
	local c=type(chars)=="table"and rec.char and chars[rec.char]or nil
	local name=A.charName(c)
	local typeText=A.typeLabel(rec)
	local killer=A.killerLabel(rec)
	local instName=type(rec.instance)=="table"and A.str(rec.instance.name)or nil
	local bossName=type(rec.encounter)=="table"and A.str(rec.encounter.name)or nil
	local killerDraw=A.typedKiller(rec)and"typed"
		or type(rec.killer)=="table"and rec.killer.kind=="environment"and"environment"or nil
	local entry={
		rec=rec,
		id=type(rec.id)=="number"and rec.id or 0,
		pos=pos,
		class=type(c)=="table"and type(c.class)=="string"and c.class or nil,
		first=type(c)=="table"and A.str(c.name)or nil,
		kind=A.classify(rec),
		killerDraw=killerDraw,
		killerClass=A.killerClass(rec),
		text={
			when=when,
			char=name,
			level=rec.level and tostring(rec.level)or nil,
			type=typeText,
			killer=killer,
			zone=rec.zone,
		},
		keys={
			when=A.num(rec.at),
			char=name and name:lower(),
			level=A.num(rec.level),
			type=typeText:lower(),
			killer=killer and killer:lower(),
			zone=type(rec.zone)=="string"and rec.zone:lower()or nil,
		},
		haystack=((killer or"").."\n"..(name or"").."\n"..(rec.zone or"").."\n"..(rec.subzone or"").."\n"
			..(instName or"").."\n"..(bossName or"")):lower(),
	}
	placeIn(entry,rec)
	return entry
end

local sortKey="when"

local function ascending(a,b)
	local x,y=a.keys[sortKey],b.keys[sortKey]
	if x~=y then
		if x==nil then
			return true
		elseif y==nil then
			return false
		end
		return x<y
	end
	if a.id~=b.id then
		return a.id<b.id
	end
	return a.pos<b.pos
end

local function descending(a,b)
	return ascending(b,a)
end

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

function A.journalSortLine(key,down)
	for _,col in ipairs(COLUMNS)do
		if col.key==key then
			return("sorted by %s, %s"):format(col.word,down and col.down or col.up)
		end
	end
	return nil
end

local function paintHeaders()
	local shown=view.tab==DEATHS and not view.fresh
	for i,col in ipairs(COLUMNS)do
		local header=journal.headers[i]
		header.label:SetText(col.label:upper())
		A.styleRole(header.label,"label",view.sort==col.key and"label"or"labelMuted")
		if shown then
			header:Show()
		else
			header:Hide()
		end
	end
	journal.sortLine:SetText(A.journalSortLine(view.sort,view.descending)or"")
	if shown then
		journal.sortLine:Show()
	else
		journal.sortLine:Hide()
	end
end

local function paintListBox()
	local box=journal.listBox
	if view.tab==DEATHS and not view.fresh then
		box:Show()
	else
		box:Hide()
	end
end

local function layTypeTabs(counts,total,fit)
	local x,gap=0,math.max(0,STRIP_GAP-fit.pad)
	for _,tab in ipairs(journal.typeTabs)do
		local key=tab.typeKey
		local n=key==ALL and total or counts[key]or 0
		local chosen=view.type==key
		if key==ALL or n>0 or chosen then
			A.styleRole(tab.count,fit.count,chosen and"label"or"dim")
			tab.count:SetText(tostring(n))
			if key~=ALL then
				A.paint(tab.count,A.typeEntry(key),"text")
				tab.swatch:SetShown(fit.swatch)
			end
			local lead=(key~=ALL and fit.swatch)and SWATCH_ROOM or 0
			A.tabRoom(tab,lead,COUNT_GAP+math.ceil(tab.count:GetStringWidth()or 0),fit.pad)
			tab.shortLabel=key~=ALL and fit.short and A.TYPE_SHORT[key]~=A.TYPE_LABELS[key]or nil
			A.setTab(tab,key==ALL and"All"or(fit.short and A.TYPE_SHORT or A.TYPE_LABELS)[key],chosen)
			x=x>0 and x+gap or x
			tab:ClearAllPoints()
			tab:SetPoint("TOPLEFT",journal.typeStrip,"TOPLEFT",x,0)
			x=x+tab:GetWidth()
			tab:Show()
		else
			tab:Hide()
		end
	end
	return x
end

local function paintTypeStrip(counts,total)
	local room=journal.typeStrip:GetWidth()or 0
	for step,fit in ipairs(STRIP_FITS)do
		if layTypeTabs(counts,total,fit)<=room or step==#STRIP_FITS then
			journal.typeStrip.fit=step
			return
		end
	end
end

local function paintNarrow()
	local n=view.narrow
	if n and view.tab==DEATHS then
		journal.narrow:SetText("Showing "..n.label)
		journal.narrow:Show()
		journal.clear:Show()
	else
		journal.narrow:SetText("")
		journal.narrow:Hide()
		journal.clear:Hide()
	end
end

local function startCell(row,c,kind,value)
	local cell=row.cells[c]
	local room=A.nameIcon(row,cell,kind,value)
	cell:ClearAllPoints()
	cell:SetPoint("LEFT",row,"LEFT",row.cellX[c]+room,0)
	cell:SetWidth(row.cellW[c]-room)
end

local function paintEntry(row,entry)
	for c,col in ipairs(COLUMNS)do
		local cell=row.cells[c]
		cell:SetText(entry.text[col.key]or"")
		if col.key=="char"then
			cell:SetTextColor(A.classTint(entry.class))
			startCell(row,c,"class",entry.class)
			cell:SetText(journal.charDrawn[entry.text.char]or entry.text.char or"")
		elseif col.key=="type"then
			A.paint(cell,A.typeEntry(entry.kind),"text")
		elseif col.key=="killer"then
			local draw=entry.killerDraw
			A.styleRole(cell,draw and"bodyItalic"or"body",
				draw=="environment"and"typeEnvironment"or draw=="typed"and"dim"or"text")
			if entry.killerClass then
				cell:SetTextColor(A.classTint(entry.killerClass))
			end
			startCell(row,c,"class",entry.killerClass)
		end
	end
	if entry.rec==view.selected then
		row.mark:Show()
	else
		row.mark:Hide()
	end
end

local function paintRows()
	local list=view.tab==DEATHS and not view.fresh and view.entries or NO_ROWS
	for i,row in ipairs(journal.rows)do
		local item=i<=view.rows and list[view.offset+i]or nil
		row.entry=item
		if item then
			paintEntry(row,item)
			row:Show()
		else
			row:Hide()
		end
	end
end

local function shown(fs,show)
	if show then
		fs:Show()
	else
		fs:Hide()
	end
end

local lastRecapBlock

local function traceRecap(form,cols,drawn,cut,kept)
	local short=form=="card"and drawn+cut~=kept
	local stamp=table.concat({form,drawn or"-",cut or"-",kept,cols or"-"},"/")
	if stamp~=lastRecapBlock or short then
		lastRecapBlock=stamp
		A.trace("recapBlock",{layout=form,cols=cols,rows=drawn,cut=cut,kept=kept,
			reason=short and"mismatch"or nil},"data")
	end
end

local function paintDetail()
	local pane=view.tab==DEATHS and not view.fresh
	local rec=pane and view.selected or nil
	shown(journal.detailArea,pane)
	local editing=rec~=nil and view.editing==rec
	local typable=rec~=nil and not A.held and not A.sandboxed()and A.killerTypable(rec)
	shown(journal.typeKiller,typable)
	shown(journal.killerBox,editing)
	shown(journal.killerHint,editing)
	local hover,hit,card=journal.recapHover,journal.matchHit,journal.deathCard
	local cols=rec and A.recapColumns(rec)or nil
	local drawsRecap=cols~=nil and journal.cardFits
	local top=journal.detailTop-PANE.drop
	local _,colW=A.recapCardSize()
	local recapW=0
	if drawsRecap and cols then
		local two=#cols.hits>A.recapCardRoom()and journal.paneW-2*colW-PANE.gap>=PANE.least
		recapW=two and 2*colW or colW
		local drawn,cut=A.paintRecapCard(journal.recapCard,journal,cols,two,PANE.right,top)
		traceRecap("card",two and 2 or 1,drawn,cut,#cols.hits)
	else
		journal.recapCard:Hide()
		if cols then
			traceRecap("tile",nil,nil,nil,#cols.hits)
		end
	end
	local match=nil
	if rec then
		local held=A.deathCard(rec,drawsRecap)
		match=A.pvpAsks(rec)and A.pvpMatch(rec)or nil
		held.match=match and A.pvpMatchText(match)or nil
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT",journal,"TOPLEFT",LIST_X,top)
		A.paintDeathCard(card,held,recapW>0 and journal.paneW-recapW-PANE.gap or journal.paneW+2,
			{buttonW=typable and journal.typeKiller:GetWidth()+10 or nil,editing=editing})
	else
		card:Hide()
	end
	shown(hover,cols~=nil)
	hover.rec=cols and rec or nil
	if cols then
		hover:ClearAllPoints()
		if drawsRecap then
			hover:SetPoint("TOPLEFT",journal.recapCard,"TOPLEFT",0,0)
			hover:SetSize(recapW,(A.recapCardSize()))
		else
			local x,y,w,h=A.deathCardTile(card,"damage")
			hover:SetPoint("TOPLEFT",card,"TOPLEFT",x,y)
			hover:SetSize(w,h)
		end
	end
	A.recapTip.refresh(hover)
	shown(hit,match~=nil)
	hit.rec,hit.match=match and rec or nil,match
	if match then
		local words=card.words.match.value
		local w=words:GetUnboundedStringWidth()
		hit:ClearAllPoints()
		hit:SetPoint("TOPLEFT",words,"TOPLEFT",0,2)
		hit:SetSize(math.min(type(w)=="number"and w or 0,card.words.match.room)+4,15)
	end
	if type(A.paintJournalKeys)=="function"then
		local ok,err=pcall(A.paintJournalKeys,journal)
		if not ok then
			A.drop("paint:keys",err)
		end
	end
end

local function nextSlot(column)
	column.used=column.used+1
	return column.used<=(column.count or 0)and column.slots[column.used]or nil
end

local function shareRows(figures,slots)
	local room=slots
	for i,fig in ipairs(figures)do
		room=room-1-(i>1 and 1 or 0)-fig.fixed
		fig.given=0
		if not fig.cut then
			for _,need in ipairs(fig.takes)do
				room=room-need
			end
			fig.given=#fig.takes
		elseif#fig.takes>0 then
			room=room-1
		end
	end
	local moved=true
	while moved do
		moved=false
		for _,fig in ipairs(figures)do
			local need=fig.cut and fig.takes[fig.given+1]
			if need then
				local back=fig.given+1==#fig.takes and 1 or 0
				if need-back<=room then
					room,fig.given,moved=room-need+back,fig.given+1,true
				end
			end
		end
	end
end

local function putHeading(column,text,capitals)
	local slot=nextSlot(column)
	if slot then
		slot.head:SetText(capitals and text:upper()or text)
	end
end

local function classOf(guid)
	local db=A.db()
	local c=db and type(db.chars)=="table"and guid and db.chars[guid]or nil
	if type(c)=="table"and type(c.class)=="string"then
		return c.class
	end
	return nil
end

local function rowIcon(line,byId)
	local newest=line.label=="Top killers"and line.newest and byId[line.newest]
	local class=newest and A.killerClass(newest,true)or line.char and classOf(line.char)
	if class then
		return"class",class,line.text
	elseif line.spec and A.specIcon(line.spec)then
		return"spec",line.spec,line.plain
	end
	return nil,nil,line.text
end

local function statsById()
	local byId={}
	for _,rec in ipairs(view.statRecords)do
		if type(rec.id)=="number"then
			byId[rec.id]=rec
		end
	end
	return byId
end

local function rowWidth(measure,line,byId)
	local kind,_,words=rowIcon(line,byId)
	measure:SetText(words)
	return math.ceil(measure:GetStringWidth()or 0)+2+(kind and A.nameIconRoom()or 0)
end

local function putRow(column,line,scale,byId,nameW,own)
	local slot=nextSlot(column)
	if not slot then
		return
	end
	local half=math.floor((column.width or STAT_COLUMN_W)/2)
	nameW=math.min(nameW or RANK_NAME_W,half)
	local wraps=line.n~=nil and(own or 0)>nameW
	slot.text:SetWordWrap(wraps)
	local kind,value,text=rowIcon(line,byId)
	local room=A.nameIcon(column.page or journal,slot.text,kind,value)
	if slot.x then
		slot.text:ClearAllPoints()
		slot.text:SetPoint("TOPLEFT",column.page,"TOPLEFT",slot.x+RANK_NAME_X+room,slot.y)
	end
	if line.lead and line.char and text:sub(1,#line.lead)==line.lead then
		text=A.tinted(line.lead,A.classTint(classOf(line.char)))..text:sub(#line.lead+1)
	end
	slot.text:SetText(text)
	local newest=line.label=="Top killers"and line.newest and byId[line.newest]
	local killerClass=newest and A.killerClass(newest,true)
	if killerClass then
		slot.text:SetTextColor(A.classTint(killerClass))
	else
		A.paint(slot.text,line.label=="Most deaths at level"and line.n and"figureLevel"or"text","text")
	end
	slot.text:SetWidth((line.n and nameW or STAT_LINE_W+column.extra)-room)
	slot.count:SetText(line.n and tostring(line.n)or"")
	if newest then
		A.paint(slot.bar,A.typeEntry(A.classify(newest)))
	else
		A.paint(slot.bar,"rankBar")
	end
	if line.n and scale and scale>0 then
		local widest=RANK_BAR_W+column.extra-(nameW-RANK_NAME_W)
		if column.page and slot.x then
			slot.bar:ClearAllPoints()
			slot.bar:SetPoint("TOPLEFT",column.page,"TOPLEFT",slot.x+RANK_NAME_X+nameW+RANK_BAR_GAP,
				slot.y-RANK_BAR_TOP)
		end
		slot.bar:SetWidth(math.max(math.floor(widest*math.min(line.n,scale)/scale+0.5),1))
		slot.bar:Show()
	end
	if wraps then
		local held=nextSlot(column)
		if held then
			held.held=true
		end
	end
end

local function bandFigure(s,key)
	if key=="deaths"then
		return s.count>0 and tostring(s.count)or nil,count(s.chars or 0,"character")
	elseif key=="dead"then
		return s.dead and A.shortSpan(s.dead.seconds),s.dead and"over "..count(s.dead.count,"death")
	elseif key=="stretch"then
		local stretch=s.stretch
		return stretch and A.shortSpan(stretch.seconds),
			stretch and A.tinted(stretch.name,A.classTint(classOf(stretch.guid)))
	elseif key=="hour"then
		return s.hour and A.clockHour(s.hour.hour),s.hour and count(s.hour.count,"death")
	elseif key=="today"then
		return s.count>0 and s.today and tostring(s.today)or nil,s.today and"since midnight"
	elseif key=="killer"then
		local top=s.killers and s.killers.rows[1]
		return top and top.name,top and count(top.count,"death")
	end
	local lost=s.durability
	return lost and(lost.percent.."%"),lost and"over "..count(lost.count,"death")
end

local lastDashes

local function paintBand(band,s)
	local dashes={}
	for i,def in ipairs(band.defs)do
		local cell=band.cells[i]
		local figure,note=bandFigure(s,def.key)
		cell.label:SetText(def.label)
		cell.figure:SetText(figure or"-")
		local tone=(def.key=="today"and figure=="0")and"text"or def.color
		cell.tone=figure and tone or"dim"
		A.paint(cell.figure,cell.tone,"text")
		BAND.fitFigure(cell)
		cell.note:SetText(figure and note or"")
		if not figure then
			dashes[#dashes+1]=def.key
		end
	end
	local drawn=#dashes>0 and table.concat(dashes,",")or"none"
	if band.defs==BAND and drawn~=lastDashes then
		lastDashes=drawn
		A.trace("statsBand",{headline=drawn},"data")
	end
end

local function statsRoom(stats,s)
	local measure,figures,byLabel,byId=stats.measure,{},{},statsById()
	for _,line in ipairs(A.statsLines(s,EVERY_ROW))do
		local place=line.label and FIGURE_PLACE[line.label]
		if place and not place.band then
			local column=stats.pages[place.page].columns[place.column]
			local fig=byLabel[line.label]
			if not fig then
				fig={label=line.label,takes={},fixed=0,cut=RANKED[line.label]==true}
				byLabel[line.label]=fig
				figures[column]=figures[column]or{}
				table.insert(figures[column],fig)
			end
			if line.n~=nil or line.char~=nil then
				local need=1
				if line.n~=nil then
					local w=rowWidth(measure,line,byId)
					need=w>math.floor((column.width or STAT_COLUMN_W)/2)and 2 or 1
				end
				fig.takes[#fig.takes+1]=need
			else
				fig.fixed=fig.fixed+1
			end
		end
	end
	measure:SetText("")
	local room={}
	for column,list in pairs(figures)do
		shareRows(list,column.count or 0)
		for _,fig in ipairs(list)do
			if fig.cut then
				room[fig.label]=fig.given
			end
		end
	end
	return room
end

local function pinAt(page,region,x,y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT",page,"TOPLEFT",x,y)
end

local function buildHours(page)
	local h={heading=A.roleText(page,"heading","OVERLAY"),bars={},axis={},
		note=A.roleText(page,"note","OVERLAY")}
	h.heading:SetText("BY HOUR OF DAY")
	for hour=0,23 do
		h.bars[hour]=page:CreateTexture(nil,"ARTWORK")
		h.bars[hour]:Hide()
	end
	for i=1,#HOUR_AXIS do
		h.axis[i]=A.roleText(page,"numberNote","OVERLAY")
	end
	return h
end

local lastHours

local function paintHours(page,s)
	local h=page.hours
	if not h then
		h=buildHours(page)
		page.hours=h
	end
	local any=s.count>0
	shown(h.heading,any)
	shown(h.note,any and s.undated>0)
	local most=0
	for hour=0,23 do
		most=math.max(most,any and s.hours[hour]or 0)
	end
	local used=math.max(page.columns[1].used,page.columns[2].used)
	local y=-(math.min(used,page.columns[1].count)+1)*SLOT_H
	local width=page.pageW or STAT_COLUMN_W*2
	pinAt(page,h.heading,0,y)
	local noteH=s.undated>0 and HOUR_LINE or 0
	local foot=-(page.pageH or 0)+HOUR_LINE+noteH
	local top=y-HOUR_HEAD
	local track=math.max(top-foot,1)
	local slotW=math.floor((width-23*HOUR_GAP)/24)
	local gold,quiet={},0
	for hour=0,23 do
		local bar,n=h.bars[hour],any and s.hours[hour]or 0
		if most>0 then
			local barH,tick=A.chartBarHeight(track,n,most)
			A.paint(bar,tick and"chartQuiet"or n==most and"chartBar"or"chartBarPast")
			bar:SetSize(slotW,barH)
			pinAt(page,bar,hour*(slotW+HOUR_GAP),foot+barH)
			bar:Show()
			if tick then
				quiet=quiet+1
			elseif n==most then
				gold[#gold+1]=tostring(hour)
			end
			bar.tick=tick
		else
			bar:Hide()
			bar.tick=nil
		end
		bar.count=n
	end
	local twelve=A.clockDrawn()=="12"
	for i,label in ipairs(h.axis)do
		local hour=HOUR_AXIS[i]
		label:SetText(twelve and A.clockHour(hour)or("%02d"):format(hour))
		pinAt(page,label,hour*(slotW+HOUR_GAP),foot-2)
		shown(label,most>0)
	end
	h.note:SetText(count(s.undated,"death").." with no time")
	pinAt(page,h.note,0,foot-HOUR_LINE)
	local drawn=any and((#gold>0 and table.concat(gold,",")or"-").."/"..quiet.."/"..s.undated)or"none"
	if drawn~=lastHours then
		lastHours=drawn
		A.trace("statsHours",{peakHours=any and(#gold>0 and table.concat(gold,",")or"-")or nil,
			quiet=any and quiet or nil,undated=any and s.undated or nil,state=any and"drawn"or"withdrawn"},
			"data")
	end
end

local function paintStats()
	local stats=journal.stats
	if view.tab~=STATS then
		stats:Hide()
		return
	end
	view.stats=A.statsLines(view.statFold,statsRoom(stats,view.statFold))
	for _,def in ipairs(STATS_PAGES)do
		for _,column in ipairs(stats.pages[def.key].columns)do
			column.used,column.label=0,nil
			for _,slot in ipairs(column.slots)do
				slot.head:SetText("")
				slot.text:SetText("")
				slot.text:SetWordWrap(false)
				A.nameIcon(column.page or journal,slot.text)
				slot.held=nil
				slot.count:SetText("")
				slot.bar:Hide()
			end
		end
	end
	paintBand(stats.pages[OVERVIEW].band,view.statFold)
	local largest,own,nameW={},{},{}
	local measure,byId=stats.measure,statsById()
	for _,line in ipairs(view.stats)do
		if line.label and line.n then
			if line.n>(largest[line.label]or 0)then
				largest[line.label]=line.n
			end
			local w=rowWidth(measure,line,byId)
			own[line]=w
			nameW[line.label]=math.max(nameW[line.label]or RANK_NAME_W,w)
		end
	end
	measure:SetText("")
	for _,line in ipairs(view.stats)do
		local place=line.label==nil and NO_LABEL_PLACE or FIGURE_PLACE[line.label]
		if not place then
			A.drop("paint:stats-unplaced",line.label)
		elseif line.label==nil then
			putHeading(stats.pages[place.page].columns[place.column],line.text)
		elseif not place.band then
			local column=stats.pages[place.page].columns[place.column]
			if line.label~=column.label then
				if column.used>0 then
					nextSlot(column)
				end
				putHeading(column,line.label,true)
				column.label=line.label
			end
			putRow(column,line,line.of or largest[line.label],byId,nameW[line.label],own[line])
		end
	end
	paintHours(stats.pages[CAUSES],view.statFold)
	for _,def in ipairs(STATS_PAGES)do
		shown(stats.pages[def.key],def.key==view.statsPage)
	end
	A.setSegmentChosen(stats.segment,view.statsPage)
	stats:Show()
	local paint=A.paintChartsPage
	if view.statsPage==CHARTS and type(paint)=="function"then
		local ok,err=pcall(paint,stats.pages[CHARTS],view.statRecords,view.statFold)
		if not ok then
			A.drop("paint:charts",err)
		end
	end
end

local function inside(entry)
	local n=view.narrow
	return n==nil or(entry.inst==n.inst and(n.boss==nil or entry.boss==n.boss))
end

local function listLength()
	return view.tab==DEATHS and#view.entries or 0
end

local function paintControls()
	local page=PAGES[view.tab]~=nil
	for _,part in ipairs({journal.typeStrip,journal.charMenu,journal.search,journal.footer})do
		shown(part,not page)
	end
	for key,host in pairs(journal.pages)do
		shown(host,key==view.tab)
	end
end

local function paintPage()
	local page=PAGES[view.tab]
	local paint=page and A[page.paint]
	if type(paint)~="function"then
		return
	end
	local ok,err=pcall(paint,journal.pages[view.tab])
	if not ok then
		A.drop("paint:"..view.tab,err)
	end
end

local function paintStart()
	local paint=A.paintStartPanel
	if type(paint)~="function"then
		return
	end
	local ok,err=pcall(paint,journal,view.fresh,TYPE_ORDER)
	if not ok then
		A.drop("paint:start",err)
	end
end

local function leavePage(key)
	local page=PAGES[key]
	local leave=page and A[page.leave]
	if type(leave)~="function"then
		return
	end
	local ok,err=pcall(leave)
	if not ok then
		A.drop("leave:"..key,err)
	end
end

local REMEMBER_KEYS={
	rememberTab={"tab"},
	rememberFilters={"type","char","search","sort","descending"},
}

local restored=false

local baseline={}

local function rememberedTable(create)
	local db=A.db()
	if not db then
		return nil
	end
	if create then
		if not A.writable()then
			return nil
		end
		db.ui=type(db.ui)=="table"and db.ui or{}
		db.ui.journal=type(db.ui.journal)=="table"and db.ui.journal or{}
	end
	return type(db.ui)=="table"and type(db.ui.journal)=="table"and db.ui.journal or nil
end

local function forget(switch)
	local held=rememberedTable(false)
	if not held or not A.writable()then
		return
	end
	for _,key in ipairs(REMEMBER_KEYS[switch])do
		held[key]=nil
	end
	if next(held)==nil then
		A.db().ui.journal=nil
	end
end

local REMEMBER_DEFAULTS={tab=DEATHS,type=ALL,char=ALL,search="",sort="when",descending=true}

local function remember(force)
	if not restored or not A.writable()then
		return
	end
	for switch,keys in pairs(REMEMBER_KEYS)do
		if A.setting(switch)then
			for _,key in ipairs(keys)do
				if force or view[key]~=baseline[key]then
					baseline[key]=nil
				end
				local want=view[key]
				if want==REMEMBER_DEFAULTS[key]then
					want=nil
				end
				local held=rememberedTable(false)
				local now=held and held[key]
				if baseline[key]==nil and now~=want then
					if want==nil then
						held[key]=nil
						if next(held)==nil then
							A.db().ui.journal=nil
						end
					else
						held=rememberedTable(true)
						if held then
							held[key]=want
						end
					end
				end
			end
		end
	end
end

local function knownChar(guid)
	local db=A.db()
	return type(guid)=="string"and db and type(db.chars)=="table"and db.chars[guid]~=nil or false
end

local function sortable(key)
	for _,col in ipairs(COLUMNS)do
		if col.key==key then
			return true
		end
	end
	return false
end

local REMEMBER_VALID={
	tab=function(v)return type(v)=="string"and TAB_INDEX[v]~=nil end,
	type=function(v)
		if v==ALL then
			return true
		end
		for _,key in ipairs(TYPE_ORDER)do
			if key==v then
				return true
			end
		end
		return false
	end,
	char=function(v)return v==ALL or knownChar(v)end,
	search=function(v)return type(v)=="string"end,
	sort=sortable,
	descending=function(v)return type(v)=="boolean"end,
}

local function restore()
	if restored then
		return nil
	end
	restored=true
	local held=rememberedTable(false)
	if not held then
		return nil
	end
	local tab
	for switch,keys in pairs(REMEMBER_KEYS)do
		if A.setting(switch)then
			for _,key in ipairs(keys)do
				local v=held[key]
				if v~=nil and REMEMBER_VALID[key](v)then
					if key=="tab"then
						tab=v
					else
						view[key]=v
					end
				end
				if v~=nil then
					baseline[key]=key=="tab"and(tab or view.tab)or view[key]
				end
			end
		end
	end
	return tab
end

local function byName(a,b)
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.guid<b.guid
end

local MENU_INDENT=(" "):rep(5)

local function charMenu(counts,total)
	local choices={{value=ALL,label="All characters",count=total}}
	local db=A.db()
	local chars=db and db.chars
	local list={}
	if type(chars)=="table"then
		for guid,c in pairs(chars)do
			local name=A.charName(c)
			if name and type(guid)=="string"then
				list[#list+1]={guid=guid,name=name,class=type(c.class)=="string"and c.class or nil}
			end
		end
	end
	table.sort(list,byName)
	for _,c in ipairs(list)do
		local icon=A.classIconEscape(c.class,14)
		if icon~=""then
			icon=icon.." "
			choices[1].label=MENU_INDENT.."All characters"
		end
		choices[#choices+1]={value=c.guid,label=icon..A.tinted(c.name,A.classTint(c.class)),count=counts[c.guid]or 0}
	end
	return choices
end

local lastFold

local function foldOf(passed)
	local stamp,today=A.deathsStamp(),A.todayWindow()
	local same=lastFold and lastFold.stamp==stamp and lastFold.today==today and#lastFold.records==#passed
	if same then
		for i,entry in ipairs(passed)do
			if lastFold.records[i]~=entry.rec then
				same=false
				break
			end
		end
	end
	if same then
		return lastFold,"held"
	end
	local records={}
	for i,entry in ipairs(passed)do
		records[i]=entry.rec
	end
	lastFold={records=records,stats=A.stats(records),stamp=stamp,today=today}
	return lastFold,"counted"
end

local function refresh(source)
	local started=type(debugprofilestop)=="function"and debugprofilestop()or nil
	local listed,folded=0,"none"
	A.afterTyping(TYPED)
	local needle=view.search:lower()
	local db=A.db()
	local passed={}
	if not PAGES[view.tab]then
		local kinds,kindTotal,charCounts,charTotal={},0,{},0
		for _,entry in ipairs(view.all)do
			if needle==""or entry.haystack:find(needle,1,true)then
				local char,kind=entry.rec.char,A.classify(entry.rec)
				local kindOn=view.type==ALL or kind==view.type
				local charOn=view.char==ALL or char==view.char
				if kindOn and charOn then
					passed[#passed+1]=entry
				end
				if view.tab~=DEATHS or inside(entry)then
					if charOn then
						kinds[kind],kindTotal=(kinds[kind]or 0)+1,kindTotal+1
					end
					if kindOn then
						charTotal=charTotal+1
						if char~=nil then
							charCounts[char]=(charCounts[char]or 0)+1
						end
					end
				end
			end
		end
		paintTypeStrip(kinds,kindTotal)
		A.setDropdownChoices(journal.charMenu,charMenu(charCounts,charTotal),view.char)
	else
		A.setDropdownChoices(journal.charMenu,journal.charMenu.choices,view.char)
	end
	if PAGES[view.tab]then
		view.entries={}
	elseif view.tab==STATS then
		local fold
		fold,folded=foldOf(passed)
		view.statRecords,view.statFold=fold.records,fold.stats
		listed=#passed
		journal.footer:SetText(count(view.statFold.count,"death").." counted")
	elseif view.tab==INSTANCES then
		local ok,deaths,instances=pcall(A.paintInstancesTab,journal,passed)
		if not ok then
			A.drop("paint:instances",deaths)
		end
		deaths,instances=ok and deaths or 0,ok and instances or 0
		listed=deaths
		journal.footer:SetText(count(deaths,"death").." in "..count(instances,"instance"))
	else
		local entries={}
		for _,entry in ipairs(passed)do
			if inside(entry)then
				entries[#entries+1]=entry
			end
		end
		sortKey=view.sort
		table.sort(entries,view.descending and descending or ascending)
		view.entries,listed=entries,#entries
		local fold
		fold,folded=foldOf(passed)
		view.deathsFold=fold.stats
		local stored=db and type(db.deaths)=="table"and#db.deaths or 0
		journal.footer:SetText(("%d of %d deaths, %d pruned"):format(#entries,stored,db and A.num(db.pruned)or 0))
	end
	view.fresh=view.tab==DEATHS and not(db and type(db.deaths)=="table"and#db.deaths>0)
	view.offset=math.max(0,math.min(view.offset,listLength()-view.rows))
	if view.tab~=INSTANCES then
		A.hideInstancesTab()
	end
	PanelTemplates_SetTab(journal,TAB_INDEX[view.tab])
	A.applyChrome()
	paintControls()
	paintHeaders()
	paintListBox()
	paintNarrow()
	paintRows()
	paintDetail()
	paintStats()
	paintPage()
	paintStart()
	BAND.paintDeaths(view.deathsFold)
	remember()
	A.trace("journal-paint",{source=source,n=listed,state=folded,
		ms=started and A.unitFigure(debugprofilestop()-started)or nil},"ui")
end

local function rebuild()
	lastFold=nil
	local db=A.db()
	local all,chars={},db and db.chars
	for i,rec in ipairs(db and type(db.deaths)=="table"and db.deaths or{})do
		if type(rec)=="table"then
			all[#all+1]=entryFor(rec,i,chars)
		end
	end
	view.all=all
	if journal then
		layout(journal)
	end
end

local function onTypeTab(button)
	if view.type==button.typeKey then
		return
	end
	view.type=button.typeKey
	view.offset=0
	refresh("filter")
end

local function setChar(guid)
	view.char=guid
	view.offset=0
	refresh("filter")
end

local function onSearch(box,typed)
	if typed==false then
		return
	end
	view.search=box:GetText()
	view.offset=0
	remember()
	A.afterTyping(TYPED,A.SEARCH_PAINT,function()
		refresh("typed")
	end)
end

local function onHeader(button)
	if view.sort==button.key then
		view.descending=not view.descending
	else
		view.sort,view.descending=button.key,false
	end
	view.offset=0
	refresh("sort")
end

local revealIndex

local function openDeaths(narrow,rec)
	view.narrow=narrow
	view.tab,view.offset,view.editing=DEATHS,0,nil
	view.selected=rec or view.selected
	refresh("filter")
	for i,entry in ipairs(view.entries)do
		if entry.rec==view.selected then
			revealIndex(i)
			break
		end
	end
end

local function selectEntry(entry)
	view.selected,view.editing=entry.rec,nil
	paintRows()
	paintDetail()
end

local function onRow(row)
	if row.entry then
		selectEntry(row.entry)
	end
end

local function onTypeKiller()
	local rec=view.selected
	if not rec then
		return
	end
	view.editing=rec
	journal.killerBox:SetText(A.typedKiller(rec)or"")
	paintDetail()
	journal.killerBox:SetFocus()
end

local function closeKillerBox()
	view.editing=nil
	journal.killerBox:ClearFocus()
end

local function onKillerEnter(box)
	local rec=view.editing
	if not rec then
		return
	end
	local saved,why=A.typeKiller(rec.id,box:GetText())
	if not saved and why~="empty"then
		print(A.chatPrefix()..A.typedRefusal(why))
		return
	end
	closeKillerBox()
	rebuild()
	refresh("store")
end

local function onKillerEscape()
	closeKillerBox()
	paintDetail()
end

local function onClear()
	view.narrow,view.offset=nil,0
	refresh("filter")
end

local function onTab(tab)
	local left=view.tab
	view.tab,view.offset,view.editing=tab.tabKey,0,nil
	if left~=view.tab then
		leavePage(left)
	end
	refresh("open")
end

local function onStatsPage(key)
	local same=key==view.statsPage
	A.trace("statsPage",{page=key,state=same and"kept"or"moved"},"data")
	if same then
		return
	end
	view.statsPage=key
	paintStats()
end

local function onHide()
	leavePage(view.tab)
	A.afterTyping(TYPED)
	A.recapTip.hide(journal.recapHover)
end

local function onWheel(_,delta)
	view.offset=math.max(0,math.min(view.offset-delta,listLength()-view.rows))
	paintRows()
end

local function onDragStop(f)
	A.stopDrag(f)
end

function A.windowFootLine()
	return A.TAGLINE,A.footCredit(A.version or"-")
end

local function text(parent,role,point,x,y,width)
	local fs=A.roleText(parent,role,"OVERLAY")
	fs:SetPoint(point,parent,point,x,y)
	if width then
		fs:SetWidth(width)
		fs:SetWordWrap(false)
	end
	return fs
end

local function tint(texture,name)
	A.paint(texture,name)
end

local function hoverWash(button)
	local wash=button:CreateTexture(nil,"HIGHLIGHT")
	wash:SetAllPoints(button)
	tint(wash,"hover")
	return wash
end

function A.buildCopyBox(parent,width,onClose)
	local box=A.entry(parent)
	box:SetSize(width,20)
	box:SetScript("OnEscapePressed",onClose)
	box:SetScript("OnEnterPressed",onClose)
	box:Hide()
	return box
end

function A.openCopyBox(box,value)
	box:SetText(value)
	box:Show()
	box:SetFocus()
	box:HighlightText()
end

local function rowsFor(height)
	local room=height+BAND.rowsTop-DETAIL_RISE-LIST_GAP
	return math.max(MIN_ROWS,math.floor(room/rowHeight()))
end

local function buildRow(f,i)
	local row=CreateFrame("Button",nil,f)
	row:SetHeight(rowHeight())
	row:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_X,BAND.rowsTop-(i-1)*rowHeight())
	row.mark=row:CreateTexture(nil,"BACKGROUND")
	row.mark:SetAllPoints(row)
	tint(row.mark,"selection")
	row.hover=hoverWash(row)
	row.cells={}
	for c,col in ipairs(COLUMNS)do
		row.cells[c]=text(row,col.figure and"numberSmall"or"body","LEFT",LABEL_PAD,0,col.width-4)
	end
	row:SetScript("OnClick",onRow)
	row:Hide()
	f.rows[i]=row
	return row
end

local function placeAt(f,region,point,x,y)
	region:ClearAllPoints()
	region:SetPoint(point,f,point,x,y)
end

local function buildSlot(page)
	local slot={
		head=text(page,"heading","TOPLEFT",0,0,280),
		text=text(page,"body","TOPLEFT",0,0,200),
		count=text(page,"numberSmall","TOPLEFT",0,0,44),
		bar=page:CreateTexture(nil,"ARTWORK"),
	}
	slot.count:SetJustifyH("RIGHT")
	slot.bar:SetHeight(RANK_BAR_H)
	tint(slot.bar,"rankBar")
	slot.bar:Hide()
	return slot
end

local function placeColumn(page,column,cx,width,top,slots)
	column.extra=math.max(width-STAT_COLUMN_W,0)
	column.page,column.width,column.count=page,width,slots
	for i=#column.slots+1,slots do
		column.slots[i]=buildSlot(page)
	end
	for i,slot in ipairs(column.slots)do
		local y=-(top or 0)-(i-1)*SLOT_H
		slot.x,slot.y=cx,y
		placeAt(page,slot.head,"TOPLEFT",cx,y)
		placeAt(page,slot.text,"TOPLEFT",cx+RANK_NAME_X,y)
		placeAt(page,slot.count,"TOPLEFT",cx+STAT_COUNT_X+column.extra,y)
		placeAt(page,slot.bar,"TOPLEFT",cx+RANK_BAR_X,y-RANK_BAR_TOP)
	end
end

local function placeBand(band,width)
	local total=0
	for _,def in ipairs(band.defs)do
		total=total+(def.share or 1)
	end
	band:SetWidth(width)
	local x=0
	for i,cell in ipairs(band.cells)do
		local cellW=math.floor(width*(band.defs[i].share or 1)/total)
		local inset=i==1 and 0 or 10
		placeAt(band,cell.label,"TOPLEFT",x+inset,BAND_LABEL_Y)
		placeAt(band,cell.figure,"TOPLEFT",x+inset,BAND_FIGURE_Y)
		placeAt(band,cell.note,"TOPLEFT",x+inset,BAND_NOTE_Y)
		for _,fs in ipairs({cell.label,cell.figure,cell.note})do
			fs:SetWidth(cellW-inset-4)
		end
		cell.room=cellW-inset-4
		BAND.fitFigure(cell)
		if cell.rule then
			placeAt(band,cell.rule,"TOPLEFT",x,0)
		end
		x=x+cellW
	end
end

local function whenWidth(f,floor)
	if type(time)~="function"then
		return floor
	end
	local ok,at=pcall(time,WHEN_SAMPLE[A.clockDrawn()=="12"and"12"or"24"])
	local sample=ok and A.clockShort(at)
	if not sample then
		return floor
	end
	local measure=f.whenMeasure
	measure:SetText(sample)
	local width=measure:GetStringWidth()
	measure:SetText("")
	if type(width)~="number"or width<=0 then
		return floor
	end
	return math.max(floor,math.ceil(width)+8)
end

local function charWidth(f,floor)
	local measure,widest,names,firsts=f.charMeasure,0,{},{}
	local function widthOf(name)
		measure:SetText(name)
		local w=measure:GetStringWidth()
		return type(w)=="number"and w or 0
	end
	for _,entry in ipairs(view.all)do
		local name=entry.text.char
		if name and not names[name]then
			local room=entry.class and A.nameIconRoom()or 0
			local held={first=entry.first,room=room,width=widthOf(name)+room}
			held.firstWidth=held.first and held.first~=name and widthOf(held.first)+room or nil
			names[name]=held
			widest=math.max(widest,held.width)
			if held.first then
				firsts[held.first]=(firsts[held.first]or 0)+1
			end
		end
	end
	f.charNames,f.charFirsts=names,firsts
	measure:SetText("")
	return math.max(floor,math.ceil(widest)+4)
end

local function firstNames(f,width)
	local drawn,n,cut={},0,false
	for name,held in pairs(f.charNames)do
		if math.ceil(held.width)+4>width then
			if held.firstWidth and f.charFirsts[held.first]==1 and math.ceil(held.firstWidth)+4<=width then
				drawn[name],n=held.first,n+1
			else
				cut=true
			end
		end
	end
	f.charDrawn=drawn
	return n,cut
end

local lastCharColumn

function layout(f)
	local floorW,floorH=A.windowFloor(KIND)
	local width=math.max(A.roundUnits(f:GetWidth())or floorW,floorW)
	local height=math.max(A.roundUnits(f:GetHeight())or floorH,floorH)
	local charNeed=charWidth(f,COLUMNS[2].width)
	if f.laidW==width and f.laidH==height and f.laidChar==charNeed then
		return false
	end
	f.laidW,f.laidH,f.laidChar=width,height,charNeed
	placeFootRule(f)

	local listW=width-LIST_X-LIST_RIGHT
	local whenW=whenWidth(f,COLUMNS[1].width)
	local extra=listW-LIST_BASE-(whenW-COLUMNS[1].width)
	local even=math.floor(extra/2)
	local charTake=math.min(charNeed-COLUMNS[2].width,math.max(extra,0))
	local fromZone=math.min(charTake,math.max(even,0))
	local widths,x={},0
	for i,col in ipairs(COLUMNS)do
		local w=col.key=="when"and whenW or col.width
		if col.key=="char"then
			w=w+charTake
		elseif col.grows=="odd"then
			w=w+extra-even-(charTake-fromZone)
		elseif col.grows=="even"then
			w=w+even-fromZone
		end
		widths[i]=w
		local header=f.headers[i]
		header:SetWidth(w)
		placeAt(f,header,"TOPLEFT",LIST_X+x,BAND.top)
		header.label:SetWidth(w-4)
		x=x+w
	end
	local shortened,cut=firstNames(f,widths[2])
	local charCut=cut and"char"or"-"
	local stamp=widths[2].."/"..charCut.."/"..shortened
	if stamp~=lastCharColumn then
		lastCharColumn=stamp
		A.trace("charColumn",{charW=widths[2],cutCols=charCut,firstNames=shortened},"data")
	end

	view.rows=rowsFor(height)
	for i=#f.rows+1,view.rows do
		buildRow(f,i)
	end
	local rh=rowHeight()
	for i,row in ipairs(f.rows)do
		row:SetWidth(listW)
		row:SetHeight(rh)
		placeAt(f,row,"TOPLEFT",LIST_X,BAND.rowsTop-(i-1)*rh)
		local cx=LABEL_PAD
		row.cellX,row.cellW={},{}
		for c,cell in ipairs(row.cells)do
			row.cellX[c],row.cellW[c]=cx,widths[c]-4
			placeAt(row,cell,"LEFT",cx,0)
			cell:SetWidth(widths[c]-4)
			cx=cx+widths[c]
		end
	end
	f.listBox:SetSize(listW+2,LIST_TOP-ROWS_TOP+view.rows*rowHeight()+2)
	if f.deathsBand then
		placeBand(f.deathsBand,listW)
	end
	f.instX,f.instTop,f.instW,f.instH=LIST_X,LIST_TOP,listW,height+LIST_TOP-26-FOOT_BAND
	f.whenW=whenW
	f.typeStrip:SetWidth(width-28)

	local top=DETAIL_RISE-height
	f.detailTop=top
	f.cardFits=width>=PANE.min
	f.paneW=width-LIST_X-PANE.right
	f.detailArea:SetPoint("TOPLEFT",f,"TOPLEFT",8,top+4)

	for _,host in pairs(f.pages)do
		host.pageW,host.pageH=width-16,height-26-6-FOOT_BAND
	end

	local statsW,pageH=width-32,height-CHARTS_CUT
	local leftW=math.floor(statsW/2)
	f.stats:SetSize(statsW,pageH)
	for _,def in ipairs(STATS_PAGES)do
		local page=f.stats.pages[def.key]
		page:SetSize(statsW,pageH)
		page.pageW,page.pageH=statsW,pageH
		local drop=page.band and page.band.drop or 0
		if page.columns[2]then
			local slots=math.max(math.floor((pageH-drop)/SLOT_H),0)
			if def.key==CAUSES then
				slots=math.max(slots-HOUR_SLOTS,0)
			end
			placeColumn(page,page.columns[1],0,leftW,drop,slots)
			placeColumn(page,page.columns[2],leftW,statsW-leftW,drop,slots)
		end
	end
	placeBand(f.stats.pages[OVERVIEW].band,statsW)
	return true
end

local function relayout(f)
	if layout(f)and f:IsShown()then
		refresh("layout")
	end
end

local function onResized()
	if journal then
		relayout(journal)
	end
end

BAND.STEPS={"stripFigure","numberFigure","number","numberSmall"}

function BAND.fitFigure(cell)
	if not cell.steps then
		return
	end
	local fs,room=cell.figure,cell.room or 0
	local measure=fs.GetUnboundedStringWidth or fs.GetStringWidth
	local role,fits
	for _,step in ipairs(BAND.STEPS)do
		role=step
		A.styleRole(fs,step,cell.tone)
		local ok,w=pcall(measure,fs)
		fits=nil
		if ok and type(w)=="number"then
			fits=room>0 and w<=room
		end
		if fits then
			break
		end
	end
	local width=math.floor(room)
	if role~=cell.role or width~=cell.loggedRoom then
		cell.role,cell.loggedRoom=role,width
		local cut="unread"
		if fits~=nil then
			cut=tostring(not fits)
		end
		A.trace("bandFit",{fontRole=role,width=width,cut=cut},"data")
	end
end

function BAND.make(parent,defs)
	local band=CreateFrame("Frame",nil,parent)
	band:SetSize(LIST_BASE,BAND_HEIGHT)
	band.drop=BAND_DROP
	band.defs=defs
	band.cells={}
	for i=1,#defs do
		local cell={
			label=text(band,"stripLabel","TOPLEFT",0,BAND_LABEL_Y),
			figure=text(band,"stripFigure","TOPLEFT",0,BAND_FIGURE_Y),
			note=text(band,"note","TOPLEFT",0,BAND_NOTE_Y),
		}
		for _,fs in ipairs({cell.label,cell.figure,cell.note})do
			fs:SetWordWrap(false)
		end
		cell.steps=defs[i].key=="killer"
		if i>1 then
			cell.rule=band:CreateTexture(nil,"ARTWORK")
			cell.rule:SetSize(1,BAND_HEIGHT-8)
			tint(cell.rule,"listEdge")
		end
		band.cells[i]=cell
	end
	band.foot=band:CreateTexture(nil,"ARTWORK")
	band.foot:SetPoint("TOPLEFT",band,"TOPLEFT",0,-BAND_HEIGHT)
	band.foot:SetPoint("TOPRIGHT",band,"TOPRIGHT",0,-BAND_HEIGHT)
	band.foot:SetHeight(1)
	tint(band.foot,"listEdge")
	return band
end

local function buildBand(page,key)
	if key~=OVERVIEW then
		return nil
	end
	local band=BAND.make(page,BAND)
	band:SetPoint("TOPLEFT",page,"TOPLEFT",0,0)
	return band
end

function BAND.paintDeaths(s)
	local band=journal.deathsBand
	if view.tab~=DEATHS or view.fresh or not s then
		if band then
			band:Hide()
		end
		return
	end
	if not band then
		band=BAND.make(journal,BAND.deaths)
		band:SetPoint("TOPLEFT",journal,"TOPLEFT",LIST_X,LIST_TOP)
		placeBand(band,journal.listBox:GetWidth()-2)
		journal.deathsBand=band
	end
	paintBand(band,s)
	band:Show()
end

local function onTypeTabEnter(tab)
	if tab.shortLabel and type(GameTooltip)=="table"then
		GameTooltip:SetOwner(tab,"ANCHOR_BOTTOM")
		A.styleTooltip(GameTooltip)
		GameTooltip:SetText(A.TYPE_LABELS[tab.typeKey],A.rgb("text"))
		GameTooltip:Show()
		tab.tipShown=true
	end
end

local function onTypeTabLeave(tab)
	if tab.tipShown then
		A.hideOwnedTooltip(tab)
	end
	tab.tipShown=nil
end

local function buildTypeTab(strip,key)
	local tab=A.tab(strip,nil,onTypeTab,0,STRIP_PAD)
	tab.typeKey=key
	if key~=ALL then
		A.tabLead(tab,SWATCH_ROOM)
		tab.swatch=tab:CreateTexture(nil,"ARTWORK")
		tab.swatch:SetSize(SWATCH_SIDE,SWATCH_SIDE)
		tab.swatch:SetPoint("RIGHT",tab.controlLabel,"LEFT",-SWATCH_GAP,0)
		A.paint(tab.swatch,A.typeEntry(key))
		tab:HookScript("OnEnter",onTypeTabEnter)
		tab:HookScript("OnLeave",onTypeTabLeave)
	end
	tab.count=A.roleText(tab,"numberSmall","OVERLAY")
	tab.count:SetPoint("LEFT",tab.controlLabel,"RIGHT",COUNT_GAP,0)
	return tab
end

local function buildKillerBox(f)
	local card=f.deathCard
	f.typeKiller=A.pill(card,"Type killer",onTypeKiller,92)
	f.typeKiller:SetPoint("TOPRIGHT",card,"TOPRIGHT",-10,-5)
	f.typeKiller:Hide()
	local y,x=A.deathCardLine()
	f.killerBox=A.entry(card)
	f.killerBox:SetSize(240,20)
	f.killerBox:SetPoint("TOPLEFT",card,"TOPLEFT",x,y)
	f.killerBox:SetMaxLetters(A.TYPED_MAX)
	f.killerBox:SetScript("OnEnterPressed",onKillerEnter)
	f.killerBox:SetScript("OnEscapePressed",onKillerEscape)
	f.killerBox:Hide()
	f.killerHint=A.roleText(card,"note","OVERLAY")
	f.killerHint:SetPoint("LEFT",f.killerBox,"RIGHT",8,0)
	f.killerHint:SetText("Enter saves, Escape cancels")
	f.killerHint:Hide()
end

local function build()
	local f=CreateFrame("Frame",NAME,UIParent,"BasicFrameTemplateWithInset")
	f:Hide()
	f:SetSize(A.windowFloor(KIND))
	f:SetPoint("CENTER",UIParent,"CENTER",0,0)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart",f.StartMoving)
	f:SetScript("OnDragStop",onDragStop)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel",onWheel)

	f.typeStrip=CreateFrame("Frame",nil,f)
	f.typeStrip:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_X,STRIP_TOP)
	f.typeStrip:SetSize(LIST_BASE+4,22)
	f.typeTabs={}
	for i,key in ipairs({ALL,unpack(TYPE_ORDER)})do
		f.typeTabs[i]=buildTypeTab(f.typeStrip,key)
	end
	f.whenMeasure=text(f,"numberSmall","TOPLEFT",0,0)
	f.charMeasure=text(f,"body","TOPLEFT",0,0)

	f.charMenu=A.dropdown(f,{},setChar)
	f.charMenu:SetPoint("RIGHT",f.CloseButton,"LEFT",-A.metric("titleActionGap"),0)

	f.search=A.entry(f)
	f.search:SetSize(200,A.metric("controlHeight"))
	f.search:SetPoint("TOPLEFT",f,"TOPLEFT",14,FILTER_TOP-2)
	A.entryPlaceholder(f.search,"search killers, zones, characters")
	f.search:HookScript("OnTextChanged",onSearch)
	f.search:SetScript("OnEscapePressed",f.search.ClearFocus)
	f.search:SetScript("OnEnterPressed",f.search.ClearFocus)

	f.narrow=text(f,"body","TOPLEFT",222,FILTER_TOP-6,112)
	f.narrow:Hide()
	f.clear=A.pill(f,"Clear",onClear,48)
	f.clear:SetPoint("TOPLEFT",f,"TOPLEFT",338,FILTER_TOP)
	f.clear:Hide()

	f.headers={}
	for i,col in ipairs(COLUMNS)do
		local header=CreateFrame("Button",nil,f)
		header:SetSize(col.width,HEADER_HEIGHT)
		header.key=col.key
		header.hover=hoverWash(header)
		header.label=text(header,"label","LEFT",LABEL_PAD,0,col.width-4)
		header:SetScript("OnClick",onHeader)
		f.headers[i]=header
	end

	f.listBox=CreateFrame("Frame",nil,f)
	f.listBox:SetFrameLevel(f:GetFrameLevel())
	f.listBox:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_X-1,BAND.top+1)
	f.listBox.ground=f.listBox:CreateTexture(nil,"BACKGROUND")
	f.listBox.ground:SetAllPoints(f.listBox)
	tint(f.listBox.ground,"listGround")
	f.listBox.edges={}
	for i,side in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},
		{"TOPRIGHT","BOTTOMRIGHT"}})do
		local edge=f.listBox:CreateTexture(nil,"BORDER")
		edge:SetPoint(side[1])
		edge:SetPoint(side[2])
		if i<=2 then
			edge:SetHeight(1)
		else
			edge:SetWidth(1)
		end
		tint(edge,"listEdge")
		f.listBox.edges[i]=edge
	end
	f.listBox:Hide()

	f.rows={}

	f.detailArea=CreateFrame("Frame",nil,f)
	f.detailArea:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,26+FOOT_BAND)
	f.deathCard=A.buildDeathCard(f)
	f.recapCard=A.buildRecapCard(f)
	f.recapHover=CreateFrame("Frame",nil,f)
	f.recapHover:EnableMouse(true)
	f.recapHover:SetScript("OnEnter",A.recapTip.show)
	f.recapHover:SetScript("OnLeave",A.recapTip.hide)
	f.recapHover:Hide()
	f.matchHit=CreateFrame("Button",nil,f)
	f.matchHit:SetScript("OnClick",function(self)
		if self.rec and self.match then
			A.openPvpMatch(self.rec,self.match)
		end
	end)
	f.matchHit:Hide()
	buildKillerBox(f)
	f.footer=text(f,"note","BOTTOMRIGHT",-14,10+FOOT_BAND)
	f.sortLine=text(f,"note","BOTTOMLEFT",14,10+FOOT_BAND)
	f.sortLine:Hide()
	f.footer:SetJustifyH("RIGHT")

	local tagline,credit=A.windowFootLine()
	f.footName=text(f,"note","BOTTOMLEFT",FOOT_SIDE,FOOT_Y)
	f.footName:SetWordWrap(false)
	f.footName:SetText(tagline)
	f.footState=text(f,"note","BOTTOMRIGHT",-FOOT_SIDE,FOOT_Y)
	f.footState:SetJustifyH("RIGHT")
	f.footState:SetWordWrap(false)
	f.footState:SetText(credit)
	f.footRule=f:CreateTexture(nil,"ARTWORK")
	f.footRule:SetHeight(1)
	placeFootRule(f)
	tint(f.footRule,"hairline")

	f.stats=CreateFrame("Frame",nil,f)
	f.stats:SetSize(LIST_BASE,BAND_HEIGHT)
	f.stats:SetPoint("TOPLEFT",f,"TOPLEFT",LIST_X,LIST_TOP)
	f.stats:Hide()
	f.stats.pages,f.stats.buttons={},{}
	f.stats.measure=text(f.stats,"body","TOPLEFT",0,0)
	for _,def in ipairs(STATS_PAGES)do
		local page=CreateFrame("Frame",nil,f.stats)
		page:SetSize(LIST_BASE,BAND_HEIGHT)
		page:SetPoint("TOPLEFT",f.stats,"TOPLEFT",0,0)
		page.columns={}
		for c=1,def.key==CHARTS and 0 or 2 do
			page.columns[c]={slots={},used=0,count=0}
		end
		page.band=buildBand(page,def.key)
		f.stats.pages[def.key]=page
	end
	local choices={}
	for p,def in ipairs(STATS_PAGES)do
		choices[p]={value=def.key,label=def.label}
	end
	f.stats.segment=A.segment(f.stats,choices,onStatsPage)
	f.stats.segment:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",12,6+FOOT_BAND)
	for _,chip in ipairs(f.stats.segment.children)do
		f.stats.buttons[chip.segmentValue]=chip
	end

	f.pages={}
	for key in pairs(PAGES)do
		local host=CreateFrame("Frame",nil,f)
		host:SetPoint("TOPLEFT",f,"TOPLEFT",8,-26)
		host:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-8,6+FOOT_BAND)
		host:Hide()
		f.pages[key]=host
	end
	f:SetScript("OnHide",onHide)

	local byKey={}
	local function buildTab(def)
		local tab=CreateFrame("Button",nil,f,"PanelTabButtonTemplate")
		tab.tabKey=def.key
		tab:SetText(def.label)
		tab:SetScript("OnClick",onTab)
		byKey[def.key]=tab
	end
	for _,def in ipairs(LEFT_TABS)do
		buildTab(def)
	end
	for i=#RIGHT_TABS,1,-1 do
		buildTab(RIGHT_TABS[i])
	end
	PanelTemplates_SetNumTabs(f,#LEFT_TABS+#RIGHT_TABS)
	for i,def in ipairs(LEFT_TABS)do
		local tab=byKey[def.key]
		tab:ClearAllPoints()
		if i==1 then
			tab:SetPoint("TOPLEFT",f,"BOTTOMLEFT",TAB_INSET,TAB_OVERLAP)
		else
			tab:SetPoint("TOPLEFT",byKey[LEFT_TABS[i-1].key],"TOPRIGHT",TAB_GAP,0)
		end
	end
	for i,def in ipairs(RIGHT_TABS)do
		local tab=byKey[def.key]
		tab:ClearAllPoints()
		if i==1 then
			tab:SetPoint("TOPRIGHT",f,"BOTTOMRIGHT",-TAB_INSET,TAB_OVERLAP)
		else
			tab:SetPoint("TOPRIGHT",byKey[RIGHT_TABS[i-1].key],"TOPLEFT",-TAB_GAP,0)
		end
	end
	PanelTemplates_SetTab(f,1)

	A.attachResize(f,KIND,onResized)
	layout(f)

	A.closeOnEscape(NAME)
	return f
end

local function window()
	if journal then
		return journal
	end
	local ok,f=pcall(build)
	if not ok then
		A.drop("build:journal",f)
		return nil
	end
	journal=f
	A.registerWindow(f)
	return f
end

local function clearFilters(f)
	view.type,view.char,view.search=ALL,ALL,""
	f.search:SetText("")
end

revealIndex=function(i)
	if i<=view.offset then
		view.offset=i-1
	elseif i>view.offset+view.rows then
		view.offset=i-view.rows
	end
	view.offset=math.max(0,math.min(view.offset,listLength()-view.rows))
	paintRows()
end

local function reveal()
	if view.tab~=DEATHS or not view.selected then
		return
	end
	for i,entry in ipairs(view.entries)do
		if entry.rec==view.selected then
			revealIndex(i)
			return
		end
	end
end

A.journalKeysApi={
	view=view,
	rows=function()
		return view.rows
	end,
	select=selectEntry,
	reveal=revealIndex,
	typeKiller=onTypeKiller,
	canTypeKiller=function()
		return journal~=nil and journal.typeKiller:IsShown()
	end,
}

A.journalInstancesApi={
	view=view,
	openDeaths=openDeaths,
	rowHeight=rowHeight,
	whenWidth=function()
		return journal and journal.whenW or COLUMNS[1].width
	end,
}

function A.openJournal(rec,tab,search,source)
	local statsPage
	if tab==CAUSES or tab==CHARTS then
		tab,statsPage=STATS,tab
	elseif tab==STATS then
		statsPage=OVERVIEW
	end
	if tab~=nil and not TAB_INDEX[tab]then
		return nil
	end
	local f=window()
	if not f then
		return nil
	end
	rebuild()
	local remembered=restore()
	if f.search:GetText()~=view.search then
		f.search:SetText(view.search)
	end
	if tab then
		clearFilters(f)
		view.instPick,view.instBoss,view.instSel,view.instScroll,view.instRowOff=nil,nil,nil,0,0
		if search then
			view.search=search
			f.search:SetText(search)
		end
	end
	if not tab and not rec and A.setting("rememberTab")then
		tab=remembered or view.tab
	end
	local left=view.tab
	view.tab,view.narrow,view.editing=tab or DEATHS,nil,nil
	view.statsPage=statsPage or view.statsPage
	if f:IsShown()and left~=view.tab then
		leavePage(left)
	end
	view.selected=rec or A.last()
	A.applyStoredGeometry(KIND)
	layout(f)
	refresh(source or"open")
	if rec then
		reveal()
	end
	f:Show()
	return f
end

function A.toggleJournal()
	if journal and journal:IsShown()then
		journal:Hide()
		return journal
	end
	return A.openJournal()
end

function A.refreshJournal(rec)
	if not(journal and journal:IsShown())then
		return
	end
	if PAGES[view.tab]then
		rebuild()
		view.selected=rec or A.last()
		refresh("store")
		return
	end
	A.openJournal(rec,nil,nil,"store")
end

function A.journalTab()
	return journal and journal:IsShown()and view.tab or nil
end

function A.journalReplaced()
	if journal then
		clearFilters(journal)
		remember()
	end
	A.refreshJournal()
end

function A.journalRedraw()
	if journal then
		journal.laidW,journal.laidH=nil,nil
		layout(journal)
	end
	if journal and journal:IsShown()then
		rebuild()
		refresh("layout")
	end
end

function A.journalRelayout(key)
	local fallen=A.applyLargeText()
	if journal then
		A.applyWindowScale(KIND)
		journal.laidW,journal.laidH=nil,nil
		layout(journal)
		if journal:IsShown()then
			refresh("layout")
		end
	end
	A.trace("layout",{
		source=key,
		scale=A.windowScale(),
		largeText=A.largeText(),
		bodySize=A.fontSize("body"),
		rowHeight=rowHeight(),
		rows=journal and view.rows or nil,
		fallen=#fallen>0 and table.concat(fallen,",")or nil,
	},"data")
end

function A.journalRememberMoved(switch)
	if not REMEMBER_KEYS[switch]then
		return
	end
	if A.setting(switch)then
		remember(true)
	else
		forget(switch)
	end
end

function A.journalFrame()
	return journal
end

function A.journalDetailFrame()
	return journal and journal.detailArea or nil
end

function A.journalSelectedId()
	return view.selected and view.selected.id or nil
end

function A.journalMatchHit()
	local hit=journal and journal.matchHit or nil
	return hit and hit:IsShown()and hit or nil
end

function A.journalCharMenu()
	return journal and journal.charMenu or nil
end

function A.journalRow(i)
	local row=journal and journal.rows[i]or nil
	return row and row:IsShown()and row or nil
end

function A.sizeJournal(width,height,stored,source)
	local f=window()
	if not f then
		return nil
	end
	local geometry,state
	if stored then
		geometry,state=A.dropSessionSize(KIND),"dropped"
	elseif width==nil then
		geometry,state=A.resetWindowSize(KIND)
	else
		geometry,state=A.sizeWindow(KIND,width,height),"session"
	end
	if not geometry then
		return nil
	end
	relayout(f)
	A.trace("resize",{source=source or"word",width=A.roundUnits(geometry.width),height=A.roundUnits(geometry.height),
		rows=view.rows,state=state},"data")
	return A.roundUnits(geometry.width),A.roundUnits(geometry.height),view.rows
end

function A.placeJournal(x,y)
	local f=window()
	if not f then
		return nil
	end
	pcall(f.ClearAllPoints,f)
	return(pcall(f.SetPoint,f,"CENTER",UIParent,"CENTER",x,y))
end

function A.raiseRecapTip()
	if not A.openJournal(nil,DEATHS)then
		return nil,"no-journal"
	end
	local hover=journal.recapHover
	local reason,n
	if not hover:IsShown()then
		reason="no-recap"
	else
		n,reason=A.recapTip.show(hover)
		reason=reason or"raised"
	end
	A.trace("recap",{source="window",reason=reason,n=n},"data")
	if reason~="raised"then
		return nil,reason
	end
	return true
end

function A.recapTipShown()
	return journal and A.recapTip.shown(journal.recapHover)or nil
end

function A.closeJournal()
	if journal then
		A.recapTip.hide(journal.recapHover)
		journal:Hide()
	end
end

function DeathHistory_OnAddonCompartmentClick()
	A.toggleJournal()
end

function DeathHistory_OnAddonCompartmentEnter(_,button)
	if not(button and GameTooltip)then
		return
	end
	pcall(function()
		GameTooltip:SetOwner(button,"ANCHOR_LEFT")
		A.styleTooltip(GameTooltip)
		local r,g,b=A.rgb("label")
		GameTooltip:SetText("DeathHistory",r,g,b,1,true)
		GameTooltip:AddLine("Click to open or close the death journal.",A.rgb("text"))
		GameTooltip:Show()
	end)
end

function DeathHistory_OnAddonCompartmentLeave(_,button)
	A.hideOwnedTooltip(button)
end
