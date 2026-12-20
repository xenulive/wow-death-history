-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

local about

local FACT_ROWS,RECORD_ROWS=3,6

local PAD,GAP,ICON,FACT_GAP=12,8,48,24
local HOST_W,HOST_H=616,456
local RECORD_CARD_H,RECORD_CARD_EDGE=32,3
local RECORD_CARD_CAP,RECORD_WASH_W,RECORD_WASH_ALPHA=46,200,0.13
local TABLE_HEAD,TABLE_NAMES=20,17
local TABLE_TALL,TABLE_SHORT={row=32,icon=16,bar=8},{row=16,icon=14,bar=6}
local CREST_GAP,NAME_GAP,NAME_MIN,TYPES_MIN=4,6,193,80
local TABLE_COLS={
	{key="deaths",label="DEATHS",width=56,role="number"},
	{key="last",label="LAST DEATH",width=112,role="numberSmall"},
	{key="pace",label="PLAYED PER DEATH",width=120,role="numberSmall"},
}
local RECORD_CARD_INSET=28

local LINE=14
local CREST=14

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

local function counted()
	local db=A.db()
	local out={}
	for _,rec in ipairs(db and type(db.deaths)=="table"and db.deaths or{})do
		if type(rec)=="table"and rec.simulated~=true then
			out[#out+1]=rec
		end
	end
	return out
end

function A.aboutFacts()
	local unread={}
	local function read(key,value)
		if type(value)=="string"and value~=""then
			return value
		end
		unread[#unread+1]=key
		return"-"
	end
	local who=A.authorCharacter()
	local credits=nil
	if who then
		local crest=A.atlasEscape(A.factionAtlas(who.faction),CREST)
		credits={{
			name=(crest~=""and(crest.." ")or"")..who.name,
			dim=type(who.note)=="string"and(" ("..who.note..")")or"",
			class=who.class,
		}}
	end
	local facts={
		name=ADDON,
		version=read("version",A.version),
		rows={
			{key="BY",value=A.authorCredit()or"-",credits=credits},
			{key="LICENSE",value=read("license",A.license)},
			{key="WEBSITE",value=read("website",A.website)},
		},
	}
	if type(A.description)=="string"and A.description~=""then
		facts.description=A.description
	else
		unread[#unread+1]="description"
	end
	facts.unread=table.concat(unread,",")
	return facts
end

local function wrapped(text,room,measure)
	local lines,line={},nil
	for word in text:gmatch("%S+")do
		local joined=line and line.." "..word or word
		if line and A.measureText(measure,joined)>room then
			lines[#lines+1]=line
			line=word
		else
			line=joined
		end
	end
	lines[#lines+1]=line
	return lines
end

local function twoLines(text,room,measure)
	local first,second=text:match("^(.-%.)%s+([^%.]+%.)$")
	if first and A.measureText(measure,first)<=room and A.measureText(measure,second)<=room then
		return first.."\n"..second,"split"
	end
	local lines=wrapped(text,room,measure)
	if#lines<=2 then
		return table.concat(lines,"\n"),"wrapped"
	end
end

function A.aboutDescription(room,measure)
	local text=A.aboutFacts().description
	if text==nil then
		return nil,"withdrawn"
	end
	if type(room)~="number"then
		return text,"whole"
	end
	local laid,how=twoLines(text,room,measure)
	if laid then
		return laid,how
	end
	local head=text:match("^(.-),[^,]*%.$")
	if head~=nil and head~=""then
		head=head.."."
	else
		head=text:match("^(.-%.)%s+[^%.]+%.$")
	end
	if head~=nil and head~=""then
		laid=twoLines(head,room,measure)
		return laid or head,"shortened"
	end
	return text,"whole"
end

local function newestTop(list)
	local best
	for _,g in ipairs(list.all or list.rows)do
		if best==nil or g.count>best.count or(g.count==best.count and g.id>best.id)then
			best=g
		end
	end
	return best
end

local function largest(records,read)
	local best,bestValue,bestId
	for _,rec in ipairs(records)do
		local value=read(rec)
		local id=A.num(rec.id)or 0
		if value and(best==nil or value>bestValue or(value==bestValue and id>bestId))then
			best,bestValue,bestId=rec,value,id
		end
	end
	return best,bestValue
end

local function joined(a,b)
	if a and b then
		return a..", "..b
	end
	return a or b
end

function A.aboutRecords(records,stats)
	local rows={}
	local function put(key,label,build)
		local ok,value,why=pcall(build)
		local row={key=key,label=label}
		if not ok then
			row.withdrawn="failed"
			row.err=value
		elseif type(value)~="table"then
			row.withdrawn=why or"none"
		else
			row.value,row.sub,row.traced=value.value,value.sub,value.traced
		end
		rows[#rows+1]=row
	end

	put("stretch","Longest without dying",function()
		local s=stats.stretch
		if not s then
			return nil,"none"
		end
		return{value=A.span(s.seconds),sub=s.name,traced=s.seconds}
	end)
	put("killer","Top killer",function()
		local g=newestTop(stats.killers)
		if not g then
			return nil,"none"
		end
		return{value=tostring(g.name),sub=count(g.count,"death"),traced=g.count}
	end)
	put("zone","Deadliest zone",function()
		local g=newestTop(stats.zones)
		if not g then
			return nil,"none"
		end
		return{value=tostring(g.name),sub=count(g.count,"death"),traced=g.count}
	end)
	put("day","Most in one day",function()
		local days,best={},nil
		for _,rec in ipairs(records)do
			local day=A.dayOpening(A.num(rec.at))
			if day then
				days[day]=(days[day]or 0)+1
				if best==nil or days[day]>days[best]or(days[day]==days[best]and day>best)then
					best=day
				end
			end
		end
		if not best then
			return nil,"none"
		end
		return{value=tostring(days[best]),sub=A.weekDayLabel(best),traced=days[best]}
	end)
	put("dead","Longest time dead",function()
		local rec,seconds=largest(records,function(r)
			return type(r.after)=="table"and A.num(r.after.seconds)or nil
		end)
		if not rec then
			return nil,"none"
		end
		return{value=A.span(seconds),sub=joined(A.killerLabel(rec,true),A.weekDayLabel(A.num(rec.at))),
			traced=seconds}
	end)
	put("level","Highest level at death",function()
		local rec,level=largest(records,function(r)
			return A.num(r.level)
		end)
		if not rec then
			return nil,"none"
		end
		return{value=tostring(level),sub=joined(A.chartsCharName(rec.char),A.weekDayLabel(A.num(rec.at))),traced=level}
	end)
	return rows
end

local function deadlier(a,b)
	if a.deaths~=b.deaths then
		return a.deaths>b.deaths
	end
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.guid<b.guid
end

local function commoner(a,b)
	if a.count~=b.count then
		return a.count>b.count
	end
	return a.key<b.key
end

function A.aboutCharacters(records,stats)
	local db=A.db()
	local chars=db and type(db.chars)=="table"and db.chars or{}
	local paces={}
	for _,p in ipairs(stats and stats.pace and stats.pace.all or{})do
		paces[p.guid]=p.seconds
	end
	local byGuid,rows={},{}
	for _,rec in ipairs(records)do
		local guid=A.str(rec.char)
		if guid then
			local row=byGuid[guid]
			if not row then
				local c=type(chars[guid])=="table"and chars[guid]or{}
				row={guid=guid,name=A.charName(c)or"Unnamed character",class=A.str(c.class),
					faction=A.str(c.faction),deaths=0,types={},pace=paces[guid]}
				byGuid[guid]=row
				rows[#rows+1]=row
			end
			row.deaths=row.deaths+1
			local kind=A.classify(rec)
			local held=row.types[kind]
			if not held then
				held={key=kind,count=0}
				row.types[kind],row.types[#row.types+1]=held,held
			end
			held.count=held.count+1
			local at,id=A.num(rec.at),A.num(rec.id)or 0
			if at and(row.at==nil or at>row.at or(at==row.at and id>row.id))then
				row.at,row.id,row.level=at,id,A.num(rec.level)
			end
		end
	end
	for _,row in ipairs(rows)do
		table.sort(row.types,commoner)
	end
	table.sort(rows,deadlier)
	return rows
end

local function text(parent,role,justify)
	local held=A.roleText(parent,role or"body",nil,justify)
	held:SetWordWrap(false)
	return held
end

local function texture(parent,layer)
	return parent:CreateTexture(nil,layer or"ARTWORK")
end

local function at(widget,half,x,y)
	widget:ClearAllPoints()
	widget:SetPoint("TOPLEFT",half,"TOPLEFT",x,-y)
end

local function setShown(region,show)
	if show then
		region:Show()
	else
		region:Hide()
	end
end

local function closeCopyBox()
	local box=about and about.left and about.left.copyBox
	if box then
		box:ClearFocus()
		box:Hide()
	end
end

local function buildLeft(frame)
	local half=CreateFrame("Frame",nil,frame)
	half:SetPoint("TOPLEFT",frame,"TOPLEFT",0,0)
	half:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",0,0)

	half.icon=texture(half)
	half.icon:SetSize(ICON,ICON)
	half.icon:SetTexture(A.ICON_TEXTURE)
	half.name=text(half,"headingLarge")
	half.version=text(half,"note")
	half.description=text(half,"body")
	half.description:SetWordWrap(true)

	half.rows={}
	for i=1,FACT_ROWS do
		half.rows[i]={key=text(half,"label"),value=text(half,"body"),
			dim=text(half,"note")}
	end
	half.copy=A.pill(half,"Copy link",function()
		A.aboutCopyLink()
	end,72)
	half.copyBox=A.buildCopyBox(half,math.floor(HOST_W/2)-PAD*2-8,closeCopyBox)
	frame.left=half
	return half
end

local CARD_EDGES={
	stretch="recordStretch",killer="recordKiller",zone="recordZone",day="recordDay",
	dead="recordDead",level="recordLevel",
}

function A.buildRecordCard(parent)
	local card=CreateFrame("Frame",nil,parent)
	card:SetHeight(RECORD_CARD_H)
	card.ground=card:CreateTexture(nil,"BACKGROUND")
	card.ground:SetAllPoints(card)
	A.paint(card.ground,"recordGround")
	card.edge=card:CreateTexture(nil,"BORDER")
	card.edge:SetPoint("TOPLEFT",card,"TOPLEFT",0,0)
	card.edge:SetPoint("BOTTOMLEFT",card,"BOTTOMLEFT",0,0)
	card.edge:SetWidth(RECORD_CARD_EDGE)
	card.label=text(card,"label")
	card.label:SetPoint("TOPLEFT",card,"TOPLEFT",10,-4)
	card.sub=text(card,"note")
	card.sub:SetPoint("TOPLEFT",card,"TOPLEFT",10,-18)
	card.value=text(card,"number","RIGHT")
	card.value:SetPoint("RIGHT",card,"RIGHT",-8,0)
	card:Hide()
	return card
end

function A.placeRecordCard(card,row,lit,host,x,y,width,height)
	if not row or row.value==nil then
		card.label:SetText("")
		card.value:SetText("")
		card.sub:SetText("")
		card:Hide()
		return false
	end
	height=math.max(height or RECORD_CARD_H,RECORD_CARD_H)
	card:SetSize(width,height)
	local top=math.floor((height-RECORD_CARD_H)/2)
	card.label:ClearAllPoints()
	card.label:SetPoint("TOPLEFT",card,"TOPLEFT",10,-(top+4))
	card.sub:ClearAllPoints()
	card.sub:SetPoint("TOPLEFT",card,"TOPLEFT",10,-(top+18))
	card:ClearAllPoints()
	card:SetPoint("TOPLEFT",host,"TOPLEFT",x,-y)
	local edge=CARD_EDGES[row.key]or"recordStretch"
	A.paint(card.edge,edge)
	if card.wash then
		A.paintWash(card.wash,edge,RECORD_WASH_ALPHA)
	end
	card.label:SetText(row.label:upper())
	A.paint(card.label,lit and"label"or"labelMuted","text")
	card.sub:SetText(row.sub or"")
	card.value:SetText(row.value)
	local inner=width-RECORD_CARD_INSET
	local labelNeeds=card.label:GetUnboundedStringWidth()
	local figure=math.min(card.value:GetUnboundedStringWidth()+2,
		math.max(inner*0.45,inner-labelNeeds))
	card.value:SetWidth(figure)
	card.label:SetWidth(inner-figure)
	card.sub:SetWidth(inner-figure)
	card:Show()
	return true
end

local function buildRight(frame)
	local half=CreateFrame("Frame",nil,frame)
	half.body=frame
	half.recordsHeading=text(half,"heading")
	half.recordsHeading:SetText("YOUR RECORDS")
	half.records={}
	for i=1,RECORD_ROWS do
		local card=A.buildRecordCard(half)
		A.styleRole(card.value,"numberFigure")
		card.wash=texture(card,"BORDER")
		card.wash:SetPoint("TOPLEFT",card,"TOPLEFT",RECORD_CARD_EDGE,0)
		card.wash:SetPoint("BOTTOMLEFT",card,"BOTTOMLEFT",RECORD_CARD_EDGE,0)
		card.wash:SetWidth(RECORD_WASH_W)
		half.records[i]=card
	end
	half.charHeading=text(half,"heading")
	half.charHeading:SetText("BY CHARACTER")
	half.charCols={char=text(half,"label"),types=text(half,"label")}
	half.charCols.char:SetText("CHARACTER")
	half.charCols.types:SetText("BY TYPE")
	for _,col in ipairs(TABLE_COLS)do
		half.charCols[col.key]=text(half,"label","RIGHT")
		half.charCols[col.key]:SetText(col.label)
	end
	for _,fs in pairs(half.charCols)do
		A.paint(fs,"labelMuted","text")
	end
	half.charRows={}
	half.charMore=text(half,"note")
	frame.right=half
	return half
end

local function buildAbout(host)
	local frame=CreateFrame("Frame",nil,host)
	frame:SetAllPoints(host)
	frame.host=host
	for _,half in ipairs({{"left",buildLeft},{"right",buildRight}})do
		local ok,err=pcall(half[2],frame)
		if not ok then
			frame[half[1]]=nil
			A.drop("build:about/"..half[1],err)
		end
	end
	return frame
end

local function paintCredits(half,row,credits,x,y)
	local step=LINE
	row.lines=row.lines or{{name=row.value,dim=row.dim}}
	local drew=0
	for i,held in ipairs(credits)do
		local line=row.lines[i]
		if not line then
			line={name=text(half,"body"),dim=text(half,"note")}
			row.lines[i]=line
		end
		line.name:SetText(held.name)
		line.name:SetTextColor(A.classTint(held.class))
		line.dim:SetText(held.dim or"")
		line.dim:ClearAllPoints()
		line.dim:SetPoint("LEFT",line.name,"RIGHT",0,0)
		at(line.name,half,x,y+(i-1)*step)
		line.name:Show()
		line.dim:Show()
		drew=i
	end
	for i=drew+1,#row.lines do
		row.lines[i].name:SetText("")
		row.lines[i].dim:SetText("")
		row.lines[i].name:Hide()
		row.lines[i].dim:Hide()
	end
	return drew,math.max(drew-1,0)*step
end

local function pageSize(host)
	return A.num(host.pageW)or HOST_W,A.num(host.pageH)or HOST_H
end

local function paintHead(half,width,facts)
	local y=PAD
	at(half.icon,half,PAD,y)
	half.name:SetText(facts.name)
	at(half.name,half,PAD+ICON+GAP,y+8)
	half.version:SetText(facts.version)
	at(half.version,half,PAD+ICON+GAP,y+28)
	local nameW=math.max(A.measureText(half.name,facts.name),A.measureText(half.version,facts.version))
	local descX=PAD+ICON+GAP+math.ceil(nameW)+FACT_GAP
	local room=width-descX-PAD
	local line,laid=A.aboutDescription(room,half.description)
	if line then
		half.description:SetText(line)
		half.description:SetWidth(room)
		at(half.description,half,descX,y+10)
		half.description:Show()
	else
		half.description:SetText("")
		half.description:Hide()
	end
	return laid,y+math.max(ICON,10+LINE*2)+GAP
end

local function paintFacts(half,width,height,facts)
	local creditLines=0
	for _,held in ipairs(facts.rows)do
		if type(held.credits)=="table"then
			creditLines=math.max(creditLines,#held.credits)
		end
	end
	local top=height-PAD-LINE-math.max(creditLines,1)*LINE
	local x=PAD
	for i,row in ipairs(half.rows)do
		local held=facts.rows[i]
		row.key:SetText(held.key)
		at(row.key,half,x,top)
		local value=held.value
		local w=A.measureText(row.key,held.key)
		if type(held.credits)=="table"and#held.credits>0 then
			creditLines=paintCredits(half,row,held.credits,x,top+LINE)
			for _,line in ipairs(row.lines)do
				if line.name:IsShown()then
					w=math.max(w,A.measureText(line.name,line.name:GetText())+A.measureText(line.dim,line.dim:GetText()))
				end
			end
		else
			local shown=held.key=="WEBSITE"and(value:gsub("^https?://",""))or value
			row.value:SetText(shown)
			at(row.value,half,x,top+LINE)
			row.dim:SetText("")
			row.dim:Hide()
			if held.key=="WEBSITE"then
				row.value:SetWidth(math.max(width-PAD-x-72-GAP,1))
			else
				w=math.max(w,A.measureText(row.value,shown))
				row.value:SetWidth(math.ceil(w))
			end
		end
		if held.key=="WEBSITE"then
			half.copy:ClearAllPoints()
			half.copy:SetPoint("RIGHT",half,"TOPRIGHT",-PAD,-(top+LINE))
			if value~="-"then
				half.copy:Enable()
			else
				half.copy:Disable()
			end
			half.copyBox:SetWidth(math.max(width-PAD-x-8,1))
			at(half.copyBox,half,x,top+LINE-4)
		end
		x=x+math.ceil(w)+FACT_GAP
	end
	return facts.unread,creditLines,top
end

local function paintLeft(half,width,height)
	half:SetWidth(width)
	local facts=A.aboutFacts()
	local laid,headBottom=paintHead(half,width,facts)
	local unread,creditLines,footTop=paintFacts(half,width,height,facts)
	half.bottom=footTop+LINE+math.max(creditLines,1)*LINE
	half.headBottom,half.footTop=headBottom,footTop
	return unread,creditLines,laid
end

local function recordsFit(half,shown,width)
	local card=half.records[1]
	for _,held in ipairs(shown)do
		local need=A.measureText(card.label,held.label:upper())+A.measureText(card.value,held.value)+RECORD_CARD_INSET
		if need>width then
			return false
		end
	end
	return true
end

local function buildCharRow(half)
	local row={line=texture(half,"BORDER"),crest=texture(half),class=texture(half),char=text(half,"cardText"),
		hover=CreateFrame("Frame",nil,half),parts={}}
	A.paint(row.line,"hairline")
	row.line:SetHeight(1)
	for _,col in ipairs(TABLE_COLS)do
		row[col.key]=text(half,col.role,"RIGHT")
	end
	row.hover:EnableMouse(true)
	row.hover:SetScript("OnEnter",function(self)
		local lines={self.name}
		for _,held in ipairs(self.types or{})do
			lines[#lines+1]={key=A.TYPE_LABELS[held.key],text=tostring(held.count)}
		end
		A.keyedTooltip(self,lines,"ANCHOR_TOP","chartypes")
	end)
	row.hover:SetScript("OnLeave",function(self)
		A.hideOwnedTooltip(self)
	end)
	return row
end

local function hideCharRow(row)
	for _,part in ipairs({row.line,row.crest,row.class,row.char,row.hover})do
		part:Hide()
	end
	for _,col in ipairs(TABLE_COLS)do
		row[col.key]:Hide()
	end
	for _,part in ipairs(row.parts)do
		part:Hide()
	end
end

local function iconRoom(held,side)
	local crest,class=held.faction~=nil,held.class~=nil
	return(crest and side+(class and CREST_GAP or NAME_GAP)or 0)+(class and side+NAME_GAP or 0)
end

local function charWords(held)
	return held.name..(held.level and(" "..A.tinted("("..held.level..")",A.color("dim")))or"")
end

local function paintTypes(half,row,held,x,y,length,height)
	local n=#held.types
	length=math.max(length,2*n-1)
	local room,left=length-(n-1),held.deaths
	for i,kind in ipairs(held.types)do
		local part=row.parts[i]or texture(half)
		row.parts[i]=part
		local w=i==n and room or math.min(math.max(1,math.floor(room*kind.count/left+0.5)),room-(n-i))
		part:SetSize(w,height)
		A.paint(part,A.typeEntry(kind.key))
		at(part,half,x,y)
		part.count=kind.count
		part:Show()
		x,room,left=x+w+1,room-w,left-kind.count
	end
	for i=n+1,#row.parts do
		row.parts[i]:Hide()
	end
	row.hover.name,row.hover.types=held.name,held.types
	return length
end

local function paintCharTable(half,records,stats,width,top,bottom)
	local rows=A.aboutCharacters(records,stats)
	local space=bottom-GAP-top-TABLE_HEAD-TABLE_NAMES
	local form=#rows*TABLE_TALL.row<=space and TABLE_TALL or TABLE_SHORT
	local room=math.floor(space/form.row)
	local fit=#rows<=room and#rows or math.max(room-1,0)
	local show=#rows>0 and fit>0
	local right,edges=PAD+width,{}
	for i=#TABLE_COLS,1,-1 do
		edges[i]=right
		right=right-TABLE_COLS[i].width
	end
	local rest,widest=right-PAD-GAP,NAME_MIN
	if not half.charMeasure then
		half.charMeasure=text(half,"cardText")
		half.charMeasure:Hide()
	end
	for i=1,fit do
		widest=math.max(widest,math.ceil(A.measureText(half.charMeasure,charWords(rows[i])))+2+iconRoom(rows[i],form.icon))
	end
	local nameW=math.min(widest,rest-GAP-TYPES_MIN)
	local types=nameW>=NAME_MIN
	nameW=types and nameW or rest
	local typesX=PAD+nameW+GAP
	local typesW=PAD+rest-typesX
	setShown(half.charHeading,show)
	for key,fs in pairs(half.charCols)do
		setShown(fs,show and(key~="types"or types))
	end
	local drawn=0
	if show then
		at(half.charHeading,half,PAD,top)
		local y=top+TABLE_HEAD
		at(half.charCols.char,half,PAD,y)
		half.charCols.char:SetWidth(nameW)
		at(half.charCols.types,half,typesX,y)
		for i,col in ipairs(TABLE_COLS)do
			local fs=half.charCols[col.key]
			fs:ClearAllPoints()
			fs:SetPoint("TOPRIGHT",half,"TOPLEFT",edges[i],-y)
			fs:SetWidth(col.width-4)
		end
		for i=1,fit do
			local held,row=rows[i],half.charRows[i]
			if not row then
				row=buildCharRow(half)
				half.charRows[i]=row
			end
			hideCharRow(row)
			local ry=y+TABLE_NAMES+(i-1)*form.row
			local function middle(size)
				return ry+math.floor((form.row-size)/2)
			end
			if form==TABLE_TALL then
				at(row.line,half,PAD,ry)
				row.line:SetWidth(width)
				row.line:Show()
			end
			local x=PAD
			local crest=A.drawCrest(row.crest,held.faction)
			local class=A.drawClassIcon(row.class,held.class)
			for _,icon in ipairs({{crest,row.crest,class and CREST_GAP or NAME_GAP},{class,row.class,NAME_GAP}})do
				if icon[1]then
					icon[2]:SetSize(form.icon,form.icon)
					at(icon[2],half,x,middle(form.icon))
					x=x+form.icon+icon[3]
				end
			end
			row.char:SetText(charWords(held))
			row.char:SetTextColor(A.classTint(held.class))
			at(row.char,half,x,middle(A.fontSize("cardText")))
			row.char:SetWidth(nameW-(x-PAD))
			row.char:Show()
			if types then
				local length=math.floor(typesW*held.deaths/rows[1].deaths+0.5)
				length=paintTypes(half,row,held,typesX,middle(form.bar),length,form.bar)
				at(row.hover,half,typesX,ry)
				row.hover:SetSize(length,form.row)
				row.hover:Show()
			end
			local figures={
				deaths=tostring(held.deaths),
				last=held.at and A.clockShort(held.at)or"",
				pace=held.pace and A.shortSpan(held.pace)or"",
			}
			for c,col in ipairs(TABLE_COLS)do
				local fs=row[col.key]
				fs:SetText(figures[col.key])
				fs:ClearAllPoints()
				fs:SetPoint("TOPRIGHT",half,"TOPLEFT",edges[c],-middle(A.fontSize(col.role)))
				fs:SetWidth(col.width-4)
				fs:Show()
			end
			drawn=i
		end
	end
	for i=drawn+1,#half.charRows do
		hideCharRow(half.charRows[i])
	end
	local more=show and(#rows-fit)or 0
	setShown(half.charMore,more>0)
	if more>0 then
		half.charMore:SetText(("and %d more"):format(more))
		at(half.charMore,half,PAD,top+TABLE_HEAD+TABLE_NAMES+fit*form.row+2)
	end
	return drawn,more,show and form.row or nil
end

local function paintRight(half,records,stats,width,top,bottom)
	local frame=half.body
	half:ClearAllPoints()
	half:SetPoint("TOPLEFT",frame,"TOPLEFT",0,0)
	half:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",0,0)
	local inner=width-PAD*2
	local y=top
	at(half.recordsHeading,half,PAD,y)
	y=y+20
	local rows=A.aboutRecords(records,stats)
	local shown={}
	for _,held in ipairs(rows)do
		if held.value~=nil then
			shown[#shown+1]=held
		end
	end
	local halfW=math.floor((inner-GAP)/2)
	local cols=(#shown>0 and recordsFit(half,shown,halfW))and 2 or 1
	local lines=math.max(math.ceil(#shown/cols),1)
	local cardW=cols==2 and halfW or inner
	local cardH=math.floor((bottom-GAP-y-(lines-1)*GAP)/lines)
	cardH=math.max(math.min(cardH,RECORD_CARD_CAP),RECORD_CARD_H)
	for i,card in ipairs(half.records)do
		local col,line=(i-1)%cols,math.floor((i-1)/cols)
		A.placeRecordCard(card,shown[i],i==1,half,PAD+col*(cardW+GAP),y+line*(cardH+GAP),cardW,cardH)
	end
	if#shown>0 then
		half.recordsHeading:Show()
	else
		half.recordsHeading:Hide()
	end
	half.bottom=y+lines*(cardH+GAP)
	half.columns=#shown>0 and cols or nil
	local charRows,charMore,charRowH=paintCharTable(half,records,stats,inner,half.bottom,bottom)
	return rows,half.columns,charRows,charMore,charRowH
end

function A.paintAboutPage(host)
	if not about then
		local ok,built=pcall(buildAbout,host)
		if not ok then
			A.drop("build:about",built)
			return false
		end
		about=built
	end
	local records=counted()
	local stats=A.stats(records)
	local width,height=pageSize(about.host)

	local leftOk,unread,credits,laid=false,nil,nil,nil
	if about.left then
		local ok,a,b,c=pcall(paintLeft,about.left,width,height)
		if ok then
			leftOk,unread,credits,laid=true,a,b,c
		else
			A.drop("paint:about/left",a)
		end
	end
	local rightOk,rows,cols,charRows,charMore,charRowH=false,nil,nil,nil,nil,nil
	if about.right then
		local left=about.left or{}
		local ok,res,c,cr,cm,ch=pcall(paintRight,about.right,records,stats,width,left.headBottom or 68,left.footTop or(height-56))
		if ok then
			rightOk,rows,cols,charRows,charMore,charRowH=true,res,c,cr,cm,ch
		else
			A.drop("paint:about/right",res)
		end
	end

	local words={}
	for _,row in ipairs(rows or{})do
		if row.value~=nil then
			words[#words+1]=("%s=%s"):format(row.key,tostring(row.traced))
		else
			words[#words+1]=("%s:%s"):format(row.key,tostring(row.withdrawn))
		end
	end
	A.trace("about",{
		state=(leftOk and rightOk)and"painted"or(leftOk and"right-failed")or(rightOk and"left-failed")or"failed",
		records=rightOk and table.concat(words," ")or nil,
		credits=credits,
		unread=leftOk and unread~=""and unread or nil,
		desc=laid,
		recordCols=cols,
		byCharRows=charRows,
		byCharMore=charMore,
		rowHeight=charRowH,
	},"data")
	return leftOk or rightOk
end

function A.aboutCopyLink()
	local site=A.aboutFacts().rows[3].value
	local box=about and about.left and about.left.copyBox
	local opened=site~="-"and box~=nil
	if opened then
		A.openCopyBox(box,site)
	end
	A.trace("about",{state=opened and"copy"or"copy-refused",reason=not opened and(site=="-"and"no-website"or"unbuilt")or nil},"data")
	return opened
end

function A.leaveAboutPage()
	closeCopyBox()
end
