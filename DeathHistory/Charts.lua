-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local charts

local TILE_COUNT,WEEK_BARS,CHARACTER_ROWS=4,52,6

local GAP,FALLBACK_WIDTH,FALLBACK_HEIGHT=8,600,376
local DAY_SPAN=59
local CARD_FALLBACK_H=32
local HEADLINES={killer=1,zone=2,day=3}

local TILE_H,WEEK_CHART,WEEK_MIN,WEEK_GAP,WEEK_BAR_MAX,WEEK_LABEL=36,64,10,2,14,60

local TICK_H=3
local BAR_MIN=TICK_H+1

function A.chartBarHeight(track,n,most)
	if n>0 then
		return math.max(math.floor(track*n/most+0.5),BAR_MIN),false
	end
	return TICK_H,true
end

local CHAR_ROW,CHAR_BAR,CHAR_NAME,CHAR_COUNT,TYPE_BAR,CHAR_TRACK_MIN=14,8,90,28,10,40

local LINE=14

local PVP="pvp"

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

local function counted(records)
	local out={}
	for _,rec in ipairs(type(records)=="table"and records or{})do
		if type(rec)=="table"and rec.simulated~=true then
			out[#out+1]=rec
		end
	end
	return out
end

local function calendar(at)
	if type(at)~="number"or type(date)~="function"then
		return nil
	end
	local ok,t=pcall(date,"*t",at)
	if ok and type(t)=="table"and type(t.hour)=="number"and type(t.min)=="number"and type(t.sec)=="number"then
		return t
	end
	return nil
end

function A.dayOpening(at)
	local t=calendar(at)
	if not t then
		return nil
	end
	return at-(t.hour*3600+t.min*60+t.sec)
end

function A.weekOpening(at)
	local open=A.dayOpening(at)
	local t=open and calendar(open)
	if not(t and type(t.wday)=="number")then
		return nil
	end
	local back=(t.wday+5)%7
	if back==0 then
		return open
	end
	return A.dayOpening(open-back*86400+43200)
end

function A.weekDayLabel(at)
	local t=calendar(at)
	if not(t and type(t.day)=="number")then
		return nil
	end
	local ok,month=pcall(date,"%b",at)
	if not(ok and type(month)=="string"and month~="")then
		return nil
	end
	return("%s %d"):format(month,t.day)
end

function A.chartsCharName(guid)
	local db=A.db()
	local c=db and type(db.chars)=="table"and type(guid)=="string"and db.chars[guid]or nil
	return A.charName(c)or"Unnamed character"
end

function A.chartsSinceLine(first,now)
	local from,to=A.dayOpening(first),A.dayOpening(now)
	local label=from and A.weekDayLabel(from)
	if not(to and label)then
		return nil
	end
	local days=math.floor((to-from)/86400+0.5)
	return("since %s, %s"):format(label,count(days,"day"))
end

function A.chartsWeeks(records,now,room)
	if#records==0 then
		return nil,"no-death",0
	end
	local counts,first,undated={},nil,0
	for _,rec in ipairs(records)do
		local monday=A.weekOpening(A.num(rec.at))
		if monday==nil then
			undated=undated+1
		else
			counts[monday]=(counts[monday]or 0)+1
			if first==nil or monday<first then
				first=monday
			end
		end
	end
	if first==nil then
		return nil,"no-dated-death",undated
	end

	local current=A.weekOpening(now)
	local newestFirst={}
	local monday=current
	while monday~=nil and monday>=first and#newestFirst<600 do
		newestFirst[#newestFirst+1]={monday=monday,count=counts[monday]or 0,
			current=monday==current,label=A.weekDayLabel(monday)}
		monday=A.weekOpening(monday-7*86400+43200)
	end
	local bars={}
	for i=#newestFirst,1,-1 do
		bars[#bars+1]=newestFirst[i]
	end
	if#bars==0 then
		return nil,"after-now",undated
	end
	local dropped=0
	room=type(room)=="number"and math.max(math.floor(room),1)or#bars
	while#bars>room do
		table.remove(bars,1)
		dropped=dropped+1
	end
	return bars,dropped,undated
end

function A.chartsDays(records,now,most)
	local counts,first,undated={},nil,0
	for _,rec in ipairs(records)do
		local day=A.dayOpening(A.num(rec.at))
		if day==nil then
			undated=undated+1
		else
			counts[day]=(counts[day]or 0)+1
			if first==nil or day<first then
				first=day
			end
		end
	end
	if first==nil then
		return nil,#records==0 and"no-death"or"no-dated-death",undated
	end
	local today=A.dayOpening(now)
	if today==nil or first>today then
		return nil,"after-now",undated
	end
	if math.floor((today-first)/86400+0.5)+1>most then
		return nil,"long",undated
	end
	local newestFirst,day={},today
	while day~=nil and day>=first and#newestFirst<most do
		newestFirst[#newestFirst+1]={day=day,count=counts[day]or 0,current=day==today,
			monday=A.weekOpening(day)==day,label=A.weekDayLabel(day)}
		day=A.dayOpening(day-86400+43200)
	end
	local bars={}
	for i=#newestFirst,1,-1 do
		bars[#bars+1]=newestFirst[i]
	end
	return bars,undated
end

local function byDeaths(a,b)
	if a.total~=b.total then
		return a.total>b.total
	end
	if a.name~=b.name then
		return a.name<b.name
	end
	return a.guid<b.guid
end

function A.chartsCharacters(records)
	local db=A.db()
	local chars=db and type(db.chars)=="table"and db.chars or{}
	local totals,rows={},{}
	for _,rec in ipairs(records)do
		local guid=A.str(rec.char)
		if guid then
			if not totals[guid]then
				local c=chars[guid]
				totals[guid]={guid=guid,name=A.chartsCharName(guid),total=0,
					classToken=type(c)=="table"and A.str(c.class)or nil}
				rows[#rows+1]=totals[guid]
			end
			totals[guid].total=totals[guid].total+1
		end
	end
	table.sort(rows,byDeaths)
	return rows
end

function A.chartsTypes(records)
	local byKey,segments,unknown={},{},nil
	for _,rec in ipairs(records)do
		local kind=A.classify(rec)
		local key=(kind=="battleground"or kind=="arena")and PVP or kind
		local segment=byKey[key]
		if not segment then
			segment={key=key,count=0,kind=key==PVP and"battleground"or kind,
				label=key==PVP and"Battleground or arena"or A.TYPE_LABELS[kind]}
			byKey[key]=segment
			if key=="unknown"then
				unknown=segment
			else
				segments[#segments+1]=segment
			end
		end
		segment.count=segment.count+1
	end
	table.sort(segments,function(a,b)
		if a.count~=b.count then
			return a.count>b.count
		end
		return a.label<b.label
	end)
	if unknown then
		segments[#segments+1]=unknown
	end
	return segments
end

function A.chartsTiles(records,stats)
	local db=A.db()
	local chars,killers,nChars,nKillers={},{},0,0
	for _,rec in ipairs(records)do
		local guid=A.str(rec.char)
		if guid and not chars[guid]then
			chars[guid],nChars=true,nChars+1
		end
		local key=A.killerKey(rec.killer)
		if key and not killers[key]then
			killers[key],nKillers=true,nKillers+1
		end
	end
	local pruned=db and A.num(db.pruned)or 0
	local dead=stats.dead
	return{
		{key="DEATHS",trace="deaths",value=tostring(#records),sub=("%d pruned"):format(pruned),traced=#records},
		{key="CHARACTERS",trace="chars",value=tostring(nChars),traced=nChars},
		{key="KILLERS",trace="killers",value=tostring(nKillers),traced=nKillers},
		{key="TIME DEAD",trace="dead",value=dead and A.shortSpan(dead.seconds)or nil,
			sub=dead and("over %s"):format(count(dead.count,"death"))or nil,traced=dead and dead.seconds or nil},
	}
end

local function text(parent,role,justify)
	local held=A.roleText(parent,role or"body",nil,justify)
	held:SetWordWrap(false)
	return held
end

local function texture(parent,layer)
	return parent:CreateTexture(nil,layer or"ARTWORK")
end

local function at(widget,page,x,y)
	widget:ClearAllPoints()
	widget:SetPoint("TOPLEFT",page,"TOPLEFT",x,-y)
end

local function showAll(parts,show)
	for _,part in ipairs(parts)do
		if show then
			part:Show()
		else
			part:Hide()
		end
	end
end

local function buildCharts(host)
	local page=CreateFrame("Frame",nil,host)
	page:SetAllPoints(host)
	page.heading=text(page,"heading")
	page.heading:SetText("YOUR HISTORY")
	page.cards={}
	for i=1,3 do
		page.cards[i]=A.buildRecordCard(page)
	end
	page.since=text(page,"note","RIGHT")
	page.empty=text(page,"body")
	page.empty:SetText("No deaths to count")

	page.tiles={}
	for i=1,TILE_COUNT do
		page.tiles[i]={
			ground=texture(page,"BACKGROUND"),
			key=text(page,"label"),
			figure=text(page,"number","RIGHT"),
			sub=text(page,"note"),
		}
		A.paint(page.tiles[i].ground,"tileGround")
	end

	page.weekHeading=text(page,"heading")
	page.weekHeading:SetText("DEATHS BY WEEK")
	page.weeks={}
	for i=1,WEEK_BARS do
		page.weeks[i]={fill=texture(page),label=text(page,"numberNote","CENTER")}
	end

	page.characterHeading=text(page,"heading")
	page.characterHeading:SetText("BY CHARACTER")
	page.characters={}
	for i=1,CHARACTER_ROWS do
		local row={name=text(page,"body"),track=texture(page,"BORDER"),fill=texture(page),
			count=text(page,"numberSmall","RIGHT")}
		A.paint(row.track,"track")
		page.characters[i]=row
	end

	page.typeHeading=text(page,"heading")
	page.typeHeading:SetText("BY TYPE")
	page.segments,page.legend={},{}
	for i=1,7 do
		page.segments[i]=texture(page)
		page.legend[i]={swatch=texture(page),label=text(page,"body")}
	end
	return page
end

local function paintWeeks(page,records,inner,y,height)
	local drew={}
	local room=math.min(math.max(math.floor((inner+WEEK_GAP)/(WEEK_MIN+WEEK_GAP)),1),WEEK_BARS)
	local now=type(time)=="function"and A.num(time())or nil
	local days,why,dayUndated=A.chartsDays(records,now,math.min(DAY_SPAN,room))
	local daily=type(days)=="table"
	local bars,dropped,undated
	if daily then
		bars,dropped,undated=days,0,why
	else
		bars,dropped,undated=A.chartsWeeks(records,now,room)
	end
	drew.undated=undated or dayUndated
	if type(bars)~="table"then
		showAll({page.weekHeading},false)
		for _,slot in ipairs(page.weeks)do
			showAll({slot.fill,slot.label},false)
			slot.label:SetText("")
			slot.monday,slot.day,slot.count,slot.current=nil,nil,nil,nil
		end
		drew.weeks,drew.withdrawn=0,"weeks:"..tostring(dropped)
		return drew,0
	end
	page.weekHeading:SetText(daily and"DEATHS BY DAY"or"DEATHS BY WEEK")
	page.weekHeading:Show()
	at(page.weekHeading,page,0,y)
	local top=y+18
	local most=1
	for _,bar in ipairs(bars)do
		most=math.max(most,bar.count)
	end
	local slotW=math.floor((inner-WEEK_GAP*(#bars-1))/#bars)
	local barW=math.min(slotW,WEEK_BAR_MAX)
	local inset=math.floor((slotW-barW)/2)
	local track=math.max(height,WEEK_CHART)-LINE-22
	local foot=top+track
	local firstLeft=inset
	local lastRight=(#bars-1)*(slotW+WEEK_GAP)+inset+barW
	local bothLabels=#bars>1 and lastRight-WEEK_LABEL>=firstLeft+WEEK_LABEL
	local quiet=0
	for i,slot in ipairs(page.weeks)do
		local bar=bars[i]
		if bar then
			local bx=(i-1)*(slotW+WEEK_GAP)
			local h,tick=A.chartBarHeight(track,bar.count,most)
			if tick then
				A.paint(slot.fill,"chartQuiet")
				quiet=quiet+1
			else
				A.paint(slot.fill,bar.current and"chartBar"or"chartBarPast")
			end
			slot.fill:SetSize(barW,h)
			at(slot.fill,page,bx+inset,foot-h)
			slot.fill:Show()
			local last,labeled
			local x=bx+inset
			if daily then
				labeled=bar.monday
				x=math.min(x,inner-WEEK_LABEL)
				last=x<bx+inset
			else
				last=i==#bars and bothLabels
				labeled=i==1 or last
				x=last and lastRight-WEEK_LABEL or x
			end
			slot.label:SetText(labeled and(bar.label or"")or"")
			slot.label:SetWidth(WEEK_LABEL)
			at(slot.label,page,x,foot+4)
			slot.label:SetJustifyH(last and"RIGHT"or"LEFT")
			slot.label:Show()
			slot.monday,slot.day=not daily and bar.monday or nil,daily and bar.day or nil
			slot.count,slot.current=bar.count,bar.current
		else
			showAll({slot.fill,slot.label},false)
			slot.label:SetText("")
			slot.monday,slot.day,slot.count,slot.current=nil,nil,nil,nil
		end
	end
	if daily then
		drew.days=#bars
	else
		drew.weeks=#bars
		drew.firstWeek=bars[1].label
		drew.lastWeek=bothLabels and bars[#bars].label or nil
	end
	drew.dropped=dropped
	drew.quiet=quiet
	return drew,track+LINE+22+GAP
end

local function paintCards(page,records,stats,y,inner)
	local rows={}
	if#records>0 then
		for _,row in ipairs(A.aboutRecords(records,stats))do
			if HEADLINES[row.key]then
				rows[HEADLINES[row.key]]=row
			end
		end
	end
	local cardW=math.floor((inner-GAP*2)/3)
	local words,drawn={},0
	for i,card in ipairs(page.cards)do
		local row=rows[i]
		local x=drawn*(cardW+GAP)
		if A.placeRecordCard(card,row,drawn==0,page,x,y,cardW)then
			drawn=drawn+1
			words[#words+1]=("%s=%s"):format(row.key,tostring(row.traced))
		elseif row then
			words[#words+1]=("%s:%s"):format(row.key,tostring(row.withdrawn))
		end
	end
	return#words>0 and table.concat(words," ")or nil
end

local function paintCharacters(page,records,x,width,y)
	local characters=A.chartsCharacters(records)
	local largestTotal=1
	for _,held in ipairs(characters)do
		largestTotal=math.max(largestTotal,held.total)
	end
	if#characters>0 then
		page.characterHeading:Show()
		at(page.characterHeading,page,x,y)
		y=y+18
	else
		page.characterHeading:Hide()
	end
	local widest=0
	for i=1,math.min(#characters,#page.characters)do
		local iconRoom=characters[i].classToken and A.nameIconRoom()or 0
		widest=math.max(widest,A.measureText(page.characters[i].name,characters[i].name)+iconRoom)
	end
	local lane=math.min(math.max(CHAR_NAME,math.ceil(widest)+4),width-CHAR_COUNT-16-CHAR_TRACK_MIN)
	lane=math.max(lane,CHAR_NAME)
	page.charLane=lane
	local barX=x+lane+8
	local barW=math.max(width-lane-CHAR_COUNT-16,1)
	local drawn=0
	for i,row in ipairs(page.characters)do
		local held=characters[i]
		local parts={row.name,row.track,row.fill,row.count}
		if held then
			local r,g,b=A.classTint(held.classToken)
			local _,_,_,shade=A.color("classBar")
			row.name:SetText(held.name)
			row.name:SetTextColor(r,g,b)
			local room=A.nameIcon(page,row.name,"class",held.classToken)
			row.name:SetWidth(lane-room)
			at(row.name,page,x+room,y)
			row.track:SetSize(barW,CHAR_BAR)
			at(row.track,page,barX,y+3)
			row.fill:SetColorTexture(r,g,b,shade)
			row.fill:SetSize(math.max(math.floor(barW*held.total/largestTotal+0.5),1),CHAR_BAR)
			at(row.fill,page,barX,y+3)
			row.count:SetText(tostring(held.total))
			row.count:SetWidth(CHAR_COUNT)
			at(row.count,page,x+width-CHAR_COUNT,y)
			showAll(parts,true)
			row.total=held.total
			drawn=drawn+1
			y=y+CHAR_ROW
		else
			showAll(parts,false)
			A.nameIcon(page,row.name)
			row.name:SetText("")
			row.count:SetText("")
			row.total=nil
		end
	end
	return drawn,#characters,drawn>0 and 18+drawn*CHAR_ROW or 0
end

local function paintTypes(page,records,x,width,y)
	local segments=A.chartsTypes(records)
	local total,handed,top=0,0,y
	for _,segment in ipairs(segments)do
		total=total+segment.count
		if segment.count>0 then
			handed=handed+1
		end
	end
	if total>0 then
		page.typeHeading:Show()
		at(page.typeHeading,page,x,y)
		y=y+18
	else
		page.typeHeading:Hide()
	end
	local before,drawn=0,0
	local legendX,legendY=x,y+TYPE_BAR+6
	for i,part in ipairs(page.segments)do
		local segment=segments[i]
		local entry=page.legend[i]
		if segment and segment.count>0 then
			local from=math.floor(width*before/total+0.5)
			before=before+segment.count
			local to=math.floor(width*before/total+0.5)
			A.paint(part,A.typeEntry(segment.kind))
			part:SetSize(math.max(to-from-2,1),TYPE_BAR)
			at(part,page,x+math.min(from,width-1),y)
			A.paint(entry.swatch,A.typeEntry(segment.kind))
			entry.swatch:SetSize(8,8)
			local label=("%s %d"):format(segment.label,segment.count)
			entry.label:SetText(label)
			local need=12+A.measureText(entry.label,label)+10
			if legendX>x and legendX+need>x+width then
				legendX,legendY=x,legendY+LINE
			end
			at(entry.swatch,page,legendX,legendY+3)
			at(entry.label,page,legendX+12,legendY)
			showAll({part,entry.swatch,entry.label},true)
			legendX=legendX+need
			part.key,part.count=segment.key,segment.count
			drawn=drawn+1
		else
			showAll({part,entry.swatch,entry.label},false)
			entry.label:SetText("")
			part.key,part.count=nil,nil
		end
	end
	return drawn,handed,total>0 and legendY+LINE-top or 0
end

local function paintBody(page,records,stats)
	local width=type(page.GetWidth)=="function"and A.num(page:GetWidth())or nil
	local inner=width and width>0 and width or FALLBACK_WIDTH
	local y=0
	at(page.heading,page,0,y)
	local first
	for _,rec in ipairs(records)do
		local t=A.num(rec.at)
		if t and(first==nil or t<first)then
			first=t
		end
	end
	local now=type(time)=="function"and A.num(time())or nil
	page.since:SetText(first and A.chartsSinceLine(first,now)or"")
	page.since:ClearAllPoints()
	page.since:SetPoint("TOPRIGHT",page,"TOPRIGHT",0,-(y+3))
	y=y+20

	local any=#records>0
	if any then
		page.empty:Hide()
	else
		at(page.empty,page,0,y)
		page.empty:Show()
	end

	local tiles=A.chartsTiles(records,stats)
	local tileW=math.floor((inner-GAP*(TILE_COUNT-1))/TILE_COUNT)
	local traced={}
	for i,tile in ipairs(page.tiles)do
		local held=tiles[i]
		local parts={tile.ground,tile.key,tile.figure,tile.sub}
		if any and held.value~=nil then
			local tx=(i-1)*(tileW+GAP)
			tile.ground:SetSize(tileW,TILE_H)
			at(tile.ground,page,tx,y)
			tile.key:SetText(held.key)
			at(tile.key,page,tx+6,y+5)
			tile.figure:SetText(held.value)
			tile.figure:SetWidth(tileW-12)
			tile.figure:ClearAllPoints()
			tile.figure:SetPoint("TOPRIGHT",page,"TOPLEFT",tx+tileW-6,-(y+4))
			tile.sub:SetText(held.sub or"")
			tile.sub:SetWidth(tileW-12)
			at(tile.sub,page,tx+6,y+20)
			showAll(parts,true)
			traced[#traced+1]=("%s=%s"):format(held.trace,tostring(held.traced))
		else
			tile.key:SetText("")
			tile.figure:SetText("")
			tile.sub:SetText("")
			showAll(parts,false)
		end
	end
	local drew={tiles=table.concat(traced," ")}
	local halfW=math.floor((inner-GAP*2)/2)
	if not any then
		paintCards(page,records,stats,y,inner)
		paintWeeks(page,records,inner,y)
		paintCharacters(page,records,0,halfW,y)
		paintTypes(page,records,halfW+GAP*2,halfW,y)
		drew.weeks,drew.withdrawn,drew.undated=0,"weeks:no-death",0
		drew.chars,drew.total,drew.segments,drew.handed=0,0,0,0
		return drew
	end
	y=y+TILE_H+GAP

	local height=type(page.GetHeight)=="function"and A.num(page:GetHeight())or nil
	height=height and height>0 and height or FALLBACK_HEIGHT
	local cardH=A.num(page.cards[1]:GetHeight())or CARD_FALLBACK_H
	local _,_,typesH=paintTypes(page,records,halfW+GAP*2,halfW,0)
	local charsH=math.min(#A.chartsCharacters(records),#page.characters)*CHAR_ROW
	local lower=math.max(charsH>0 and 18+charsH or 0,typesH)+GAP*2
	local weeks,used=paintWeeks(page,records,inner,y,height-cardH-lower-GAP-y)
	for k,v in pairs(weeks)do
		drew[k]=v
	end
	y=math.max(y+used,height-cardH-lower)

	drew.chars,drew.total=paintCharacters(page,records,0,halfW,y)
	drew.segments,drew.handed=paintTypes(page,records,halfW+GAP*2,halfW,y)
	drew.records=paintCards(page,records,stats,y+lower,inner)
	return drew
end

function A.paintChartsPage(host,records,stats)
	if not charts then
		local ok,built=pcall(buildCharts,host)
		if not ok then
			A.drop("build:charts",built)
			A.trace("charts",{state="failed"},"data")
			return false
		end
		charts=built
	end
	local deaths=counted(records)
	local ok,drew=pcall(paintBody,charts,deaths,type(stats)=="table"and stats or A.stats(deaths))
	if not ok then
		A.drop("paint:charts",drew)
		A.trace("charts",{state="failed"},"data")
		return false
	end
	A.trace("charts",{
		state="painted",
		tiles=drew.tiles,
		weeks=drew.weeks,
		days=drew.days,
		quiet=drew.quiet,
		firstWeek=drew.firstWeek,
		lastWeek=drew.lastWeek,
		dropped=drew.dropped,
		undated=drew.undated,
		chars=drew.chars,
		total=drew.total,
		segments=drew.segments,
		handed=drew.handed,
		records=drew.records,
		withdrawn=drew.withdrawn,
	},"data")
	return true
end
