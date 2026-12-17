-- DeathHistory 0.53.2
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
local LIST_X,LIST_RIGHT,DETAIL_TEXT_X=14,18,80
local DETAIL_WIDE_CUT,DETAIL_SHORT_CUT=96,202
local DETAIL_LINES=9
local DETAIL_STEP=15
local CARD={
	min=760,width=300,right=16,gap=12,pad=6,rowPad=2,amountGap=8,ageGap=6,
	sampleAmount="88888",sampleAge="88.8s",mono=0.6,
}
local ALL="all"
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
	local killer=A.killerName(rec)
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
			type=typeText,
			killer=killer and killer:lower(),
			zone=type(rec.zone)=="string"and rec.zone:lower()or nil,
		},
		haystack=((killer or"").."\n"..(rec.zone or"").."\n"..(rec.subzone or"").."\n"
			..(instName or"").."\n"..(bossName or"")):lower(),
	}
	placeIn(entry,rec)
	return entry
end

local function passes(entry,needle,anyType,anyChar)
	local rec=entry.rec
	if not anyType and view.type~=ALL and A.classify(rec)~=view.type then
		return false
	end
	if not anyChar and view.char~=ALL and rec.char~=view.char then
		return false
	end
	return needle==""or entry.haystack:find(needle,1,true)~=nil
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

local function typeCounts(entries)
	local counts,total={},0
	for _,entry in ipairs(entries)do
		local kind=A.classify(entry.rec)
		counts[kind]=(counts[kind]or 0)+1
		total=total+1
	end
	return counts,total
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

local function paintEntry(row,entry)
	for c,col in ipairs(COLUMNS)do
		local cell=row.cells[c]
		cell:SetText(entry.text[col.key]or"")
		if col.key=="char"then
			cell:SetTextColor(A.classTint(entry.class))
		elseif col.key=="type"then
			A.paint(cell,A.typeEntry(entry.kind),"text")
		elseif col.key=="killer"then
			local draw=entry.killerDraw
			A.styleRole(cell,draw and"bodyItalic"or"body",
				draw=="environment"and"typeEnvironment"or draw=="typed"and"dim"or"text")
			if entry.killerClass then
				cell:SetTextColor(A.classTint(entry.killerClass))
			end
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

local windowTip

local recapWindowTip,fillRecapTip
do
	local TIP={pad=8,gap=10,rowPad=2,headPad=4}

	local function textWidth(fs,role)
		local text=fs:GetText()or""
		local width=fs:GetUnboundedStringWidth()
		if type(width)~="number"or width<=0 then
			width=#text*A.fontSize(role)*CARD.mono
		end
		return text==""and 0 or math.ceil(width)
	end

	local function buildTipRow(tip)
		local row={
			source=A.roleText(tip,"body","OVERLAY"),
			hit=A.roleText(tip,"body","OVERLAY"),
			amount=A.roleText(tip,"numberSmall","OVERLAY","RIGHT"),
			age=A.roleText(tip,"numberNote","OVERLAY","RIGHT"),
		}
		for _,fs in pairs(row)do
			fs:SetWordWrap(false)
			fs:Hide()
		end
		return row
	end

	local function buildRecapTip()
		local tip=CreateFrame("Frame","DeathHistoryRecapTooltip",UIParent)
		tip:SetFrameStrata("TOOLTIP")
		tip:SetClampedToScreen(true)
		tip.ground=tip:CreateTexture(nil,"BACKGROUND")
		tip.ground:SetAllPoints(tip)
		A.paint(tip.ground,"recapTipGround")
		for i,side in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},
			{"TOPRIGHT","BOTTOMRIGHT"}})do
			local edge=tip:CreateTexture(nil,"BORDER")
			edge:SetPoint(side[1])
			edge:SetPoint(side[2])
			if i<=2 then
				edge:SetHeight(1)
			else
				edge:SetWidth(1)
			end
			A.paint(edge,"recapTipEdge")
		end
		tip.heading=A.roleText(tip,"label","OVERLAY")
		tip.heading:SetText("Recap")
		tip.foot=A.roleText(tip,"body","OVERLAY")
		tip.foot:SetWordWrap(false)
		tip.rows={}
		tip:Hide()
		return tip
	end

	function recapWindowTip()
		if windowTip==nil and type(CreateFrame)=="function"then
			local ok,frame=pcall(buildRecapTip)
			if ok then
				windowTip=frame
			else
				A.drop("build:recap",frame)
			end
		end
		return windowTip
	end

	function fillRecapTip(tip,hover)
		local recap=hover.rec and A.recapTooltipRows(hover.rec,true)
		if not recap then
			return nil
		end
		local rowStep,headStep=A.fontSize("body")+TIP.rowPad,A.fontSize("label")+TIP.headPad
		local w={source=0,hit=0,amount=0,age=0}
		for i,hit in ipairs(recap.rows)do
			local row=tip.rows[i]
			if not row then
				row=buildTipRow(tip)
				tip.rows[i]=row
			end
			row.source:SetText(hit.source)
			row.hit:SetText(hit.hit)
			row.amount:SetText(hit.amount or"")
			row.age:SetText(hit.age or"")
			A.paint(row.source,"text","text")
			A.paint(row.amount,"text","text")
			A.paint(row.age,"dim","text")
			w.source=math.max(w.source,textWidth(row.source,"body"))
			w.hit=math.max(w.hit,textWidth(row.hit,"body"))
			w.amount=math.max(w.amount,textWidth(row.amount,"numberSmall"))
			w.age=math.max(w.age,textWidth(row.age,"numberNote"))
		end
		local x={source=TIP.pad}
		x.hit=x.source+w.source+TIP.gap
		x.amount=x.hit+w.hit+TIP.gap+w.amount
		x.age=x.amount+TIP.gap+w.age
		for i,row in ipairs(tip.rows)do
			local drawn=i<=#recap.rows
			local y=-(TIP.pad+headStep+(i-1)*rowStep)
			for _,key in ipairs({"source","hit","amount","age"})do
				local fs=row[key]
				fs:ClearAllPoints()
				if key=="amount"or key=="age"then
					fs:SetPoint("TOPRIGHT",tip,"TOPLEFT",x[key],y)
				else
					fs:SetPoint("TOPLEFT",tip,"TOPLEFT",x[key],y)
				end
				fs:SetWidth(w[key]+2)
				shown(fs,drawn)
			end
		end
		local width=x.age+TIP.pad
		local height=TIP.pad+headStep+#recap.rows*rowStep+TIP.pad
		tip.heading:ClearAllPoints()
		tip.heading:SetPoint("TOPLEFT",tip,"TOPLEFT",TIP.pad,-TIP.pad)
		A.paint(tip.heading,"cardTitle","text")
		tip.foot:SetText(recap.foot or"")
		shown(tip.foot,recap.foot~=nil)
		if recap.foot then
			tip.foot:ClearAllPoints()
			tip.foot:SetPoint("TOPLEFT",tip,"TOPLEFT",TIP.pad,-(height-TIP.pad+TIP.rowPad))
			A.paint(tip.foot,"dim","text")
			local footW=textWidth(tip.foot,"body")
			tip.foot:SetWidth(footW+2)
			width=math.max(width,footW+2*TIP.pad)
			height=height+rowStep+TIP.rowPad
		end
		tip.owner=hover
		tip:ClearAllPoints()
		tip:SetPoint("BOTTOM",hover,"TOP",0,4)
		tip:SetSize(width,height)
		tip:Show()
		return#recap.rows+(recap.foot and 1 or 0)
	end
end

local function showRecapTip(hover)
	local tip=recapWindowTip()
	if tip then
		fillRecapTip(tip,hover)
	end
end

local function ownedBy(tip,hover)
	return type(tip)=="table"and tip.owner==hover and tip:IsShown()
end

local function hideRecapTip(hover)
	if windowTip and windowTip.owner==hover then
		windowTip:Hide()
		windowTip.owner=nil
	end
end

local function refreshRecapTip(hover)
	if ownedBy(windowTip,hover)and not(hover.rec and fillRecapTip(windowTip,hover))then
		hideRecapTip(hover)
	end
end

local function sampleWidth(fs,sample,role)
	fs:SetText(sample)
	local width=fs:GetStringWidth()
	fs:SetText("")
	if type(width)~="number"or width<=0 then
		width=#sample*A.fontSize(role)*CARD.mono
	end
	return math.ceil(width)
end

local function cardSlots(f)
	local m=f.recapMeasure
	if not m then
		m={amount=A.roleText(f,"numberSmall","OVERLAY"),age=A.roleText(f,"numberNote","OVERLAY")}
		f.recapMeasure=m
	end
	return sampleWidth(m.amount,CARD.sampleAmount,"numberSmall"),sampleWidth(m.age,CARD.sampleAge,"numberNote")
end

local function cardRowStep()
	return A.fontSize("body")+CARD.rowPad
end

local function cardHeight()
	return DETAIL_LINES*DETAIL_STEP
end

local function cardRoom()
	return math.floor((cardHeight()-2*CARD.pad-DETAIL_STEP)/cardRowStep())
end

local function buildCardRow(card)
	local row=CreateFrame("Frame",nil,card)
	row.wash=row:CreateTexture(nil,"BACKGROUND")
	row.wash:SetAllPoints(row)
	A.paint(row.wash,"recapKillWash")
	row.name=A.roleText(row,"body","OVERLAY")
	row.amount=A.roleText(row,"numberSmall","OVERLAY","RIGHT")
	row.age=A.roleText(row,"numberNote","OVERLAY","RIGHT")
	for _,fs in ipairs({row.name,row.amount,row.age})do
		fs:SetWordWrap(false)
	end
	row:Hide()
	return row
end

local function paintCardRow(row,hit,i,x)
	local step,inner=cardRowStep(),CARD.width-2*CARD.pad
	local amountW,ageW=journal.cardAmountW,journal.cardAgeW
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT",journal.recapCard,"TOPLEFT",CARD.pad+x,-(CARD.pad+DETAIL_STEP+(i-1)*step))
	row:SetSize(inner,step)
	row.age:ClearAllPoints()
	row.age:SetPoint("TOPRIGHT",row,"TOPRIGHT",-2,-1)
	row.age:SetWidth(ageW)
	row.amount:ClearAllPoints()
	row.amount:SetPoint("TOPRIGHT",row,"TOPRIGHT",-(2+ageW+CARD.ageGap),-1)
	row.amount:SetWidth(amountW)
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT",row,"TOPLEFT",2,-1)
	row.name:SetWidth(inner-4-ageW-CARD.ageGap-amountW-CARD.amountGap)

	row.name:SetText(hit.label)
	A.paint(row.name,hit.color or(hit.killing and hit.swing and"figureBad")or"dim","text")
	row.amount:SetText(hit.amount and tostring(hit.amount)or"")
	A.paint(row.amount,hit.killing and"figureBad"or hit.color or"text","text")
	row.age:SetText(hit.age and("%.1fs"):format(hit.age)or"")
	shown(row.wash,hit.killing)
	row:Show()
end

local function paintCard(cols,two)
	local card=journal.recapCard
	local cardW=two and 2*CARD.width or CARD.width
	card:ClearAllPoints()
	card:SetPoint("TOPLEFT",journal,"TOPLEFT",journal.cardX+CARD.width-cardW,journal.detailTop-DETAIL_STEP+2)
	card:SetSize(cardW,cardHeight())
	card.figures:SetText(cols.heading or"")
	local kept,room=#cols.hits,cardRoom()
	local holds=two and 2*room or room
	local fit=kept<=holds and kept or math.max(0,holds-1)
	local cut=kept-fit
	local perCol=(two and kept<=holds)and math.ceil(kept/2)or room
	local function slot(i)
		if i>perCol then
			return CARD.width,i-perCol
		end
		return 0,i
	end
	local pool=journal.recapRows
	local drawn=0
	for i=1,fit do
		if not pool[i]then
			local ok,row=pcall(buildCardRow,card)
			if not ok then
				A.drop("build:recap",row)
				break
			end
			pool[i]=row
		end
		local x,at=slot(i)
		paintCardRow(pool[i],cols.hits[i],at,x)
		drawn=i
	end
	for i=drawn+1,#pool do
		pool[i]:Hide()
	end
	shown(card.more,cut>0)
	if cut>0 then
		local x,at=slot(fit+1)
		card.more:ClearAllPoints()
		card.more:SetPoint("TOPLEFT",card,"TOPLEFT",CARD.pad+2+x,-(CARD.pad+DETAIL_STEP+(at-1)*cardRowStep()+1))
		card.more:SetText(cut==1 and"1 older hit on hover"or("%d older hits on hover"):format(cut))
	end
	card:Show()
	return drawn,cut
end

local lastRecapBlock

local function paintDetail()
	local pane=view.tab==DEATHS and not view.fresh
	shown(journal.detailArea,pane)
	shown(journal.head,pane)
	for _,line in ipairs(journal.detail)do
		shown(line.label,pane)
		shown(line.text,pane)
	end
	local rec=view.selected
	local editing=pane and rec~=nil and view.editing==rec
	local typable=pane and rec~=nil and not A.newer and not A.sandboxed()and A.killerTypable(rec)
	shown(journal.typeKiller,typable)
	shown(journal.killerBox,editing)
	shown(journal.killerHint,editing)
	local lines=rec and A.detailLines(rec,true)or{}
	local cols=(pane and rec~=nil)and A.recapColumns(rec,true)or nil
	local card=cols~=nil and journal.cardFits and not editing
	local wide=card and journal.cardWide or journal.detailWide
	local short=card and journal.cardShort or journal.detailShort
	local match=pane and A.pvpAsks(rec)and A.pvpMatch(rec)or nil
	if match then
		local labeled,gear=0,nil
		for i,line in ipairs(lines)do
			if line.label=="Where"then
				table.insert(lines,i+1,{label="Match",text=A.tone(true,A.pvpMatchText(match),A.color("linkText"))})
				break
			end
		end
		for i,line in ipairs(lines)do
			if line.label~=nil and(line.label~="Recap"or not card)then
				labeled=labeled+1
			end
			gear=line.label=="Gear"and i or gear
		end
		if labeled>DETAIL_LINES and gear then
			table.remove(lines,gear)
		end
	end
	local recapSlot,matchSlot
	local head,n="",0
	for _,line in ipairs(lines)do
		if line.label==nil then
			head=line.text
		elseif(line.label~="Recap"or not card)and n<DETAIL_LINES then
			n=n+1
			journal.detail[n].label:SetText(line.label)
			journal.detail[n].text:SetText((line.label=="Recap"and cols)and cols.line or line.text)
			journal.detail[n].text:SetWidth((n==1 and typable)and short or wide)
			if line.label=="Recap"then
				recapSlot=n
			elseif line.label=="Match"then
				matchSlot=n
			end
			if editing and line.label=="Killer"and n<DETAIL_LINES then
				n=n+1
				journal.detail[n].label:SetText("")
				journal.detail[n].text:SetText("")
			end
		end
	end
	for i=n+1,DETAIL_LINES do
		journal.detail[i].label:SetText("")
		journal.detail[i].text:SetText("")
	end
	local two=false
	if card and cols and#cols.hits>cardRoom()then
		local widest=0
		for i=1,n do
			local w=journal.detail[i].text:GetUnboundedStringWidth()
			w=(type(w)=="number"and w or 0)+((i==1 and typable)and(DETAIL_SHORT_CUT-DETAIL_WIDE_CUT)or 0)
			widest=math.max(widest,w)
		end
		two=DETAIL_TEXT_X+widest+CARD.gap<=journal.cardX-CARD.width
		if two then
			for i=1,n do
				journal.detail[i].text:SetWidth(((i==1 and typable)and short or wide)-CARD.width)
			end
		end
	end
	local cardW=two and 2*CARD.width or CARD.width
	journal.head:SetText(head)
	journal.typeKiller:ClearAllPoints()
	journal.typeKiller:SetPoint("TOPRIGHT",journal,"TOPRIGHT",-(16+(card and(cardW+CARD.gap)or 0)),
		journal.detailTop-12)
	if card and cols then
		local drawn,cut=paintCard(cols,two)
		local kept=#cols.hits
		local stamp="card/"..drawn.."/"..cut.."/"..kept.."/"..(two and 2 or 1)
		if stamp~=lastRecapBlock or drawn+cut~=kept then
			lastRecapBlock=stamp
			A.trace("recapBlock",{layout="card",cols=two and 2 or 1,rows=drawn,cut=cut,kept=kept,
				reason=drawn+cut~=kept and"mismatch"or nil},"data")
		end
	else
		journal.recapCard:Hide()
		if cols and recapSlot then
			local stamp="line/"..#cols.hits
			if stamp~=lastRecapBlock then
				lastRecapBlock=stamp
				A.trace("recapBlock",{layout="line",kept=#cols.hits},"data")
			end
		end
	end
	local hover=pane and(card or recapSlot~=nil)
	shown(journal.recapHover,hover)
	journal.recapHover.rec=hover and rec or nil
	if card then
		journal.recapHover:ClearAllPoints()
		journal.recapHover:SetPoint("TOPLEFT",journal.recapCard,"TOPLEFT",0,0)
		journal.recapHover:SetSize(cardW,cardHeight())
	elseif hover then
		journal.recapHover:ClearAllPoints()
		journal.recapHover:SetPoint("TOPLEFT",journal,"TOPLEFT",LIST_X,journal.detailTop-recapSlot*DETAIL_STEP+2)
		journal.recapHover:SetSize(journal.hoverW,DETAIL_STEP)
	end
	refreshRecapTip(journal.recapHover)
	local hit=journal.matchHit
	shown(hit,matchSlot~=nil)
	hit.rec,hit.match=matchSlot and rec or nil,matchSlot and match or nil
	if matchSlot then
		local w=journal.detail[matchSlot].text:GetUnboundedStringWidth()
		hit:ClearAllPoints()
		hit:SetPoint("TOPLEFT",journal,"TOPLEFT",DETAIL_TEXT_X,journal.detailTop-matchSlot*DETAIL_STEP+2)
		hit:SetSize(math.min(type(w)=="number"and w or 0,two and wide-CARD.width or wide)+4,DETAIL_STEP)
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

local function putRow(column,line,scale,byId,nameW,own)
	local slot=nextSlot(column)
	if not slot then
		return
	end
	local half=math.floor((column.width or STAT_COLUMN_W)/2)
	nameW=math.min(nameW or RANK_NAME_W,half)
	local wraps=line.n~=nil and(own or 0)>nameW
	slot.text:SetWordWrap(wraps)
	local text=line.text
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
	slot.text:SetWidth(line.n and nameW or STAT_LINE_W+column.extra)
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
	local measure,figures,byLabel=stats.measure,{},{}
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
					measure:SetText(line.text)
					local w=math.ceil(measure:GetStringWidth()or 0)+2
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
				slot.held=nil
				slot.count:SetText("")
				slot.bar:Hide()
			end
		end
	end
	paintBand(stats.pages[OVERVIEW].band,view.statFold)
	local largest,own,nameW={},{},{}
	local measure=stats.measure
	for _,line in ipairs(view.stats)do
		if line.label and line.n then
			if line.n>(largest[line.label]or 0)then
				largest[line.label]=line.n
			end
			measure:SetText(line.text)
			local w=math.ceil(measure:GetStringWidth()or 0)+2
			own[line]=w
			nameW[line.label]=math.max(nameW[line.label]or RANK_NAME_W,w)
		end
	end
	measure:SetText("")
	local byId={}
	for _,rec in ipairs(view.statRecords)do
		if type(rec.id)=="number"then
			byId[rec.id]=rec
		end
	end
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
		choices[#choices+1]={value=c.guid,label=A.tinted(c.name,A.classTint(c.class)),count=counts[c.guid]or 0}
	end
	return choices
end

local function refresh()
	local needle=view.search:lower()
	local db=A.db()
	local passed,anyType={},{}
	if not PAGES[view.tab]then
		local charCounts,charTotal={},0
		for _,entry in ipairs(view.all)do
			if passes(entry,needle)then
				passed[#passed+1]=entry
			end
			local narrowed=view.tab~=DEATHS or inside(entry)
			if passes(entry,needle,true)and narrowed then
				anyType[#anyType+1]=entry
			end
			if narrowed and passes(entry,needle,false,true)then
				charTotal=charTotal+1
				local char=entry.rec.char
				if char~=nil then
					charCounts[char]=(charCounts[char]or 0)+1
				end
			end
		end
		paintTypeStrip(typeCounts(anyType))
		A.setDropdownChoices(journal.charMenu,charMenu(charCounts,charTotal),view.char)
	else
		A.setDropdownChoices(journal.charMenu,journal.charMenu.choices,view.char)
	end
	if PAGES[view.tab]then
		view.entries={}
	elseif view.tab==STATS then
		local records={}
		for i,entry in ipairs(passed)do
			records[i]=entry.rec
		end
		local stats=A.stats(records)
		view.statRecords,view.statFold=records,stats
		journal.footer:SetText(count(stats.count,"death").." counted")
	elseif view.tab==INSTANCES then
		local ok,deaths,instances=pcall(A.paintInstancesTab,journal,passed)
		if not ok then
			A.drop("paint:instances",deaths)
		end
		deaths,instances=ok and deaths or 0,ok and instances or 0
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
		view.entries=entries
		local records={}
		for i,entry in ipairs(passed)do
			records[i]=entry.rec
		end
		view.deathsFold=A.stats(records)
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
end

local function rebuild()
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
	refresh()
end

local function setChar(guid)
	view.char=guid
	view.offset=0
	refresh()
end

local function onSearch(box)
	view.search=box:GetText()
	view.offset=0
	refresh()
end

local function onHeader(button)
	if view.sort==button.key then
		view.descending=not view.descending
	else
		view.sort,view.descending=button.key,false
	end
	view.offset=0
	refresh()
end

local revealIndex

local function openDeaths(narrow,rec)
	view.narrow=narrow
	view.tab,view.offset,view.editing=DEATHS,0,nil
	view.selected=rec or view.selected
	refresh()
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
	refresh()
end

local function onKillerEscape()
	closeKillerBox()
	paintDetail()
end

local function onClear()
	view.narrow,view.offset=nil,0
	refresh()
end

local function onTab(tab)
	local left=view.tab
	view.tab,view.offset,view.editing=tab.tabKey,0,nil
	if left~=view.tab then
		leavePage(left)
	end
	refresh()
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
	hideRecapTip(journal.recapHover)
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
	return math.max(floor,math.ceil(width)+4)
end

local function charWidth(f,floor)
	local measure,widest,seen=f.charMeasure,0,{}
	for _,entry in ipairs(view.all)do
		local name=entry.text.char
		if name and not seen[name]then
			seen[name]=true
			measure:SetText(name)
			local w=measure:GetStringWidth()
			if type(w)=="number"and w>widest then
				widest=w
			end
		end
	end
	measure:SetText("")
	return math.max(floor,math.ceil(widest)+4)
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
	local charCut=charNeed>widths[2]and"char"or"-"
	local stamp=widths[2].."/"..charCut
	if stamp~=lastCharColumn then
		lastCharColumn=stamp
		A.trace("charColumn",{charW=widths[2],cutCols=charCut},"data")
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
		for c,cell in ipairs(row.cells)do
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
	f.detailWide,f.detailShort=width-DETAIL_WIDE_CUT,width-DETAIL_SHORT_CUT
	f.cardFits=width>=CARD.min
	f.cardX=width-CARD.right-CARD.width
	f.cardWide=f.cardX-CARD.gap-DETAIL_TEXT_X
	f.cardShort=f.cardWide-(DETAIL_SHORT_CUT-DETAIL_WIDE_CUT)
	f.cardAmountW,f.cardAgeW=cardSlots(f)
	f.hoverW=width-30
	f.detailArea:SetPoint("TOPLEFT",f,"TOPLEFT",8,top+4)
	placeAt(f,f.head,"TOPLEFT",LIST_X,top)
	f.head:SetWidth(width-32)
	for i,line in ipairs(f.detail)do
		local y=top-i*DETAIL_STEP
		placeAt(f,line.label,"TOPLEFT",LIST_X,y)
		placeAt(f,line.text,"TOPLEFT",DETAIL_TEXT_X,y)
		line.text:SetWidth(f.detailWide)
	end
	placeAt(f,f.typeKiller,"TOPRIGHT",-16,top-12)
	placeAt(f,f.killerBox,"TOPLEFT",86,top-26)
	placeAt(f,f.killerHint,"TOPLEFT",336,top-30)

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
		refresh()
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
	f.head=text(f,"heading","TOPLEFT",LIST_X,0,LIST_BASE)
	f.detail={}
	for i=1,DETAIL_LINES do
		f.detail[i]={
			label=text(f,"label","TOPLEFT",LIST_X,0,60),
			text=text(f,"body","TOPLEFT",DETAIL_TEXT_X,0,LIST_BASE),
		}
	end
	local card=CreateFrame("Frame",nil,f)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	tint(card.ground,"recapCardGround")
	card.edges={}
	for i,side in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},
		{"TOPRIGHT","BOTTOMRIGHT"}})do
		local edge=card:CreateTexture(nil,"BORDER")
		edge:SetPoint(side[1])
		edge:SetPoint(side[2])
		if i<=2 then
			edge:SetHeight(1)
		else
			edge:SetWidth(1)
		end
		tint(edge,"recapCardEdge")
		card.edges[i]=edge
	end
	card.label=text(card,"label","TOPLEFT",CARD.pad+2,-(CARD.pad+1),60)
	card.label:SetText("Recap")
	card.figures=text(card,"numberSmall","TOPRIGHT",-(CARD.pad+2),-(CARD.pad+1),CARD.width-2*CARD.pad-70)
	card.figures:SetJustifyH("RIGHT")
	card.more=text(card,"note","TOPLEFT",CARD.pad+2,0,CARD.width-2*CARD.pad-4)
	card.more:Hide()
	card:Hide()
	f.recapCard=card
	f.recapRows={}
	f.recapHover=CreateFrame("Frame",nil,f)
	f.recapHover:SetSize(LIST_BASE,DETAIL_STEP)
	f.recapHover:EnableMouse(true)
	f.recapHover:SetScript("OnEnter",showRecapTip)
	f.recapHover:SetScript("OnLeave",hideRecapTip)
	f.recapHover:Hide()
	f.matchHit=CreateFrame("Button",nil,f)
	f.matchHit:SetSize(LIST_BASE,DETAIL_STEP)
	f.matchHit:SetScript("OnClick",function(self)
		if self.rec and self.match then
			A.openPvpMatch(self.rec,self.match)
		end
	end)
	f.matchHit:Hide()
	f.typeKiller=A.pill(f,"Type killer",onTypeKiller,96)
	f.typeKiller:Hide()
	f.killerBox=A.entry(f)
	f.killerBox:SetSize(240,20)
	f.killerBox:SetMaxLetters(A.TYPED_MAX)
	f.killerBox:SetScript("OnEnterPressed",onKillerEnter)
	f.killerBox:SetScript("OnEscapePressed",onKillerEscape)
	f.killerBox:Hide()
	f.killerHint=text(f,"note","TOPLEFT",336,0,200)
	f.killerHint:SetText("Enter saves, Escape cancels")
	f.killerHint:Hide()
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

	A.attachResize(f,KIND,onResized,rowsFor)
	layout(f)

	tinsert(UISpecialFrames,NAME)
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
	recapTip={show=showRecapTip,hide=hideRecapTip,refresh=refreshRecapTip},
}

function A.openJournal(rec,tab,search)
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
	refresh()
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
		refresh()
		return
	end
	A.openJournal(rec)
end

function A.journalTab()
	return journal and journal:IsShown()and view.tab or nil
end

function A.journalReplaced()
	if journal then
		clearFilters(journal)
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
		refresh()
	end
end

function A.journalRelayout(key)
	local fallen=A.applyLargeText()
	if journal then
		A.applyWindowScale(KIND)
		journal.laidW,journal.laidH=nil,nil
		layout(journal)
		if journal:IsShown()then
			refresh()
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
		geometry,state=A.dropTypedSize(KIND),"dropped"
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

function A.resetJournalGeometry()
	if not journal then
		local state=A.setStoredGeometry(KIND,nil)
		A.trace("resize",{source="reset",state=state},"data")
		return state~="refused"
	end
	pcall(journal.ClearAllPoints,journal)
	pcall(journal.SetPoint,journal,"CENTER",UIParent,"CENTER",0,0)
	return A.sizeJournal(nil,nil,nil,"reset")~=nil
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
		local tip=recapWindowTip()
		if not tip then
			reason="unbuilt"
		else
			n=fillRecapTip(tip,hover)
			reason=n and"raised"or"no-lines"
		end
	end
	A.trace("recap",{source="window",reason=reason,n=n},"data")
	if reason~="raised"then
		return nil,reason
	end
	return true
end

function A.recapTipShown()
	if journal and ownedBy(windowTip,journal.recapHover)then
		return windowTip
	end
	return nil
end

function A.closeJournal()
	if journal then
		hideRecapTip(journal.recapHover)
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
