-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local ADDON,A=...

local about

local FACT_ROWS,RECORD_ROWS=3,6

local PAD,GAP,ICON,KEY_COLUMN,FACT_ROW,RECORD_ROW=12,8,48,64,18,36
local HOST_W=616
local RECORD_CARD_H,RECORD_CARD_EDGE=32,3
local RECORD_CARD_INSET=28

local LINE=14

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
	local credit=(A.windowCredit():gsub("^by%s+",""))
	local facts={
		name=ADDON,
		version=read("version",A.version),
		rows={
			{key="BY",value=credit,credits=A.authorCharacters()},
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
		if line and A.textRoom(measure,joined)>room then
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
	if first and A.textRoom(measure,first)<=room and A.textRoom(measure,second)<=room then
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
		return{value=A.span(seconds),sub=joined(A.capturedKillerName(rec),A.weekDayLabel(A.num(rec.at))),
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

local function text(parent,role,justify)
	local held=A.text(parent,role or"body",nil,justify)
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
	half.rule=texture(half,"BORDER")
	half.rule:SetColorTexture(A.color("hairline"))
	half.rule:SetWidth(1)
	half.rule:SetPoint("TOPRIGHT",half,"TOPRIGHT",0,-4)
	half.rule:SetPoint("BOTTOMRIGHT",half,"BOTTOMRIGHT",0,12)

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
	card.ground:SetColorTexture(A.color("recordGround"))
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

function A.placeRecordCard(card,row,lit,host,x,y,width)
	if not row or row.value==nil then
		card.label:SetText("")
		card.value:SetText("")
		card.sub:SetText("")
		card:Hide()
		return false
	end
	card:SetWidth(width)
	card:ClearAllPoints()
	card:SetPoint("TOPLEFT",host,"TOPLEFT",x,-y)
	card.edge:SetColorTexture(A.color(CARD_EDGES[row.key]or"recordStretch"))
	card.label:SetText(row.label:upper())
	card.label:SetTextColor(A.color(lit and"label"or"labelMuted"))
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
	half.recordsHeading:SetText("Your records")
	half.records={}
	for i=1,RECORD_ROWS do
		half.records[i]=A.buildRecordCard(half)
	end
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
		line.name:SetTextColor(A.classColor(held.class))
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

local function halves(host)
	local width=A.num(host.pageW)or HOST_W
	local left=math.floor(width/2)
	return left,width-left
end

local function paintLeft(half,width)
	half:SetWidth(width)
	half.copyBox:SetWidth(width-PAD*2-8)
	local facts=A.aboutFacts()
	local inner=width-PAD*2
	local y=PAD
	at(half.icon,half,PAD,y)
	half.name:SetText(facts.name)
	at(half.name,half,PAD+ICON+GAP,y+8)
	half.version:SetText(facts.version)
	at(half.version,half,PAD+ICON+GAP,y+28)
	y=y+ICON+GAP

	local line,laid=A.aboutDescription(inner,half.description)
	if line then
		half.description:SetText(line)
		half.description:SetWidth(inner)
		at(half.description,half,PAD,y)
		half.description:Show()
		y=y+LINE*2+GAP
	else
		half.description:SetText("")
		half.description:Hide()
	end

	local creditLines=0
	for i,row in ipairs(half.rows)do
		local held=facts.rows[i]
		local rowH=FACT_ROW
		row.key:SetText(held.key)
		at(row.key,half,PAD,y+3)
		local value=held.value
		if type(held.credits)=="table"and#held.credits>0 then
			local grew
			creditLines,grew=paintCredits(half,row,held.credits,PAD+KEY_COLUMN,y+3)
			rowH=FACT_ROW+grew
		else
			row.value:SetWidth(inner-KEY_COLUMN-(held.key=="WEBSITE"and 76 or 0))
			row.value:SetText(held.key=="WEBSITE"and(value:gsub("^https?://",""))or value)
			at(row.value,half,PAD+KEY_COLUMN,y+3)
			row.dim:SetText("")
			row.dim:Hide()
		end
		if held.key=="WEBSITE"then
			half.copy:ClearAllPoints()
			half.copy:SetPoint("RIGHT",half,"TOPRIGHT",-PAD,-(y+FACT_ROW/2))
			if value~="-"then
				half.copy:Enable()
			else
				half.copy:Disable()
			end
			at(half.copyBox,half,PAD+6,y-1)
		end
		y=y+rowH
	end

	half.bottom=y
	return facts.unread,creditLines,laid
end

local function paintRight(half,records,stats,left,width)
	local frame=half.body
	half:ClearAllPoints()
	half:SetPoint("TOPLEFT",frame,"TOPLEFT",left,0)
	half:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",0,0)
	local inner=width-PAD*2
	local y=PAD
	at(half.recordsHeading,half,PAD,y)
	y=y+20
	local rows=A.aboutRecords(records,stats)
	local shown={}
	for _,held in ipairs(rows)do
		if held.value~=nil then
			shown[#shown+1]=held
		end
	end
	for i,card in ipairs(half.records)do
		if A.placeRecordCard(card,shown[i],i==1,half,PAD,y,inner)then
			y=y+RECORD_ROW
		end
	end
	if#shown>0 then
		half.recordsHeading:Show()
	else
		half.recordsHeading:Hide()
	end
	half.bottom=y
	return rows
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
	local leftW,rightW=halves(about.host)

	local leftOk,unread,credits,laid=false,nil,nil,nil
	if about.left then
		local ok,a,b,c=pcall(paintLeft,about.left,leftW)
		if ok then
			leftOk,unread,credits,laid=true,a,b,c
		else
			A.drop("paint:about/left",a)
		end
	end
	local rightOk,rows=false,nil
	if about.right then
		local ok,res=pcall(paintRight,about.right,records,stats,leftW,rightW)
		if ok then
			rightOk,rows=true,res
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
