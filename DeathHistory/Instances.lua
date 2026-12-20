-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local TRASH=""
local GAP,COL_GAP=6,12
local LEFT_SHARE,LEFT_MIN,LEFT_MAX=0.38,200,296
local CARD_PAD,MARK,MARK_STEP,PLUS_ROOM,COUNT_W=8,6,8,28,56
local BOSS_ROW_H,BOX_PAD=16,6
local LANE_SHARE,TRACK_MIN,BOX_COUNT=0.45,40,24
local TILES_WIDE,TILE_PAD=480,6
local LINE_MARK,LINE_MARK_STEP,NAME_SHARE,NAME_MAX=10,13,0.4,150
local NATURAL_ROWS,FEWEST_ROWS,DEAD_W,WHEN_W=4,3,48,92
local TABLE_HEAD=18
local STRIP_H,AXIS_Y,DOT_IN,DOT_OUT,DOT_STEP,TICK_W,TICK_GAP,DOT_FADE=28,-11,8,5,3,56,8,0.35
local HIT_MIN,HIT_MAX,HIT_GAP,HIT_BAR=64,120,6,6
local RECAP={pad=8,hits=24,hitH=42,inset=7}

local host
local lastBlock,lastSize

local function byCount(a,b)
	if(a.key==TRASH)~=(b.key==TRASH)then
		return b.key==TRASH
	end
	if a.count~=b.count then
		return a.count>b.count
	end
	if a.label~=b.label then
		return a.label<b.label
	end
	return a.key<b.key
end

local function newestFirst(a,b)
	if a.id~=b.id then
		return a.id>b.id
	end
	return a.pos>b.pos
end

local function tally(group,name,id,entry)
	group.count=group.count+1
	group.deaths[#group.deaths+1]=entry
	if name and(group.nameId==nil or id>group.nameId)then
		group.name,group.nameId=name,id
	end
end

function A.instanceGroups(entries)
	local groups,list={},{}
	for _,e in ipairs(entries)do
		if e.inst then
			local g=groups[e.inst]
			if not g then
				g={key=e.inst,count=0,bosses={},list={},deaths={}}
				groups[e.inst]=g
				list[#list+1]=g
			end
			tally(g,e.instName,e.id,e)
			local b=g.bosses[e.boss]
			if not b then
				b={key=e.boss,count=0,id=e.bossId,deaths={}}
				g.bosses[e.boss]=b
				g.list[#g.list+1]=b
			end
			tally(b,e.bossName,e.id,e)
		end
	end
	for _,g in ipairs(list)do
		g.label=g.name or("Instance "..g.key:sub(4))
		for _,b in ipairs(g.list)do
			b.label=b.key==TRASH and"Trash"or b.name or("Boss "..tostring(b.id))
			table.sort(b.deaths,newestFirst)
		end
		table.sort(g.list,byCount)
		table.sort(g.deaths,newestFirst)
		g.kind=g.deaths[1].kind
	end
	table.sort(list,byCount)
	return list
end

local function pickKey(g)
	return"instance:"..g.key
end

local function bossKey(g,b)
	return"boss:"..g.key..":"..b.key
end

local function blowOf(e)
	if not e.blowRead then
		e.blowRead=true
		local rec=e.rec
		local cols=A.recapColumns(rec)
		e.cols=cols
		local hit=cols and cols.hits[1]
		e.blowKiller=A.killerLabel(rec)
		e.blowHit=hit~=nil
		e.blowName=hit and hit.name or e.blowKiller
		e.blowAmount=hit and hit.amount
	end
	return e.blowName,e.blowAmount
end

local function namedBlow(e,label)
	local name=blowOf(e)
	local killer=e.blowKiller
	if e.blowHit and killer and killer~=label then
		return killer..", "..name
	end
	return name
end

local function rowBoss(e)
	if e.boss==TRASH then
		return nil
	end
	return e.bossName or("Boss "..tostring(e.bossId))
end

local function deadOf(e)
	local after=e.rec.after
	return type(after)=="table"and type(after.seconds)=="number"and after.seconds or nil
end

local function text(parent,role,justify)
	local fs=A.roleText(parent,role,"OVERLAY",justify)
	fs:SetWordWrap(false)
	return fs
end

local function box(frame,ground,edge)
	frame.ground=frame:CreateTexture(nil,"BACKGROUND")
	frame.ground:SetAllPoints(frame)
	A.paint(frame.ground,ground)
	frame.edges={}
	for i,side in ipairs({{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},
		{"TOPRIGHT","BOTTOMRIGHT"}})do
		local e=frame:CreateTexture(nil,"BORDER")
		e:SetPoint(side[1])
		e:SetPoint(side[2])
		if i<=2 then
			e:SetHeight(1)
		else
			e:SetWidth(1)
		end
		A.paint(e,edge)
		frame.edges[i]=e
	end
end

local function tintBox(frame,ground,edge)
	A.paint(frame.ground,ground)
	for _,e in ipairs(frame.edges)do
		A.paint(e,edge)
	end
end

local function heading(parent,words)
	local fs=text(parent,"label")
	A.styleRole(fs,"label","labelMuted")
	fs:SetText(words)
	return fs
end

local function at(region,parent,x,y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
end

local function inRow(cell,row,side,x)
	cell:ClearAllPoints()
	cell:SetPoint(side,row,side,x,0)
end

local function shown(region,show)
	if show then
		region:Show()
	else
		region:Hide()
	end
end

local function pooled(pool,i,make)
	local r=pool[i]
	if not r then
		r=make()
		pool[i]=r
	end
	return r
end

local function hideFrom(pool,from)
	for i=from,#pool do
		pool[i]:Hide()
	end
end

local paint

local function onCard(card)
	local api=A.journalInstancesApi
	if card.group then
		api.view.instPick,api.view.instBoss,api.view.instSel=pickKey(card.group),nil,nil
		paint()
	end
end

local function onLine(line)
	local api=A.journalInstancesApi
	local st=host and host.state
	if st and st.group and line.boss then
		api.view.instBoss,api.view.instSel=bossKey(st.group,line.boss),nil
		paint()
	end
end

local function onWiden()
	local api=A.journalInstancesApi
	if api.view.instBoss then
		api.view.instBoss,api.view.instSel=nil,nil
		paint()
	end
end

local function onRow(row)
	if row.entry then
		A.journalInstancesApi.view.instSel=row.entry.rec
		paint()
	end
end

function A.instancesOpen()
	local st=host and host.state
	if not(st and st.group)then
		return false
	end
	local g,b=st.group,st.boss
	A.journalInstancesApi.openDeaths({inst=g.key,boss=b and b.key or nil,
		label=b and(g.label..", "..b.label)or g.label},st.sel and st.sel.rec or nil)
	return true
end

local paintCards
local function onWheel(_,delta)
	local st=host and host.state
	if st then
		local view=A.journalInstancesApi.view
		view.instScroll=(view.instScroll or 0)-delta
		paintCards(st)
	end
end

local function onHitsEnter(hover)
	A.recapTip.show(hover)
end

local function onHitsLeave(hover)
	A.recapTip.hide(hover)
end

local function buildCard(parent)
	local card=CreateFrame("Button",nil,parent)
	box(card,"listGround","listEdge")
	card.name=text(card,"bodyMedium")
	card.sub=text(card,"note")
	card.count=text(card,"numberFigure","RIGHT")
	A.paint(card.count,"figureBad","text")
	card.split=text(card,"note")
	card.plus=text(card,"note")
	card.marks={}
	card:SetScript("OnClick",onCard)
	card:Hide()
	return card
end

local function buildBossRow(parent)
	local row={name=text(parent,"body"),count=text(parent,"numberSmall","RIGHT"),
		bar=parent:CreateTexture(nil,"ARTWORK")}
	row.bar:SetHeight(MARK)
	function row:Hide()
		self.name:Hide()
		self.count:Hide()
		self.bar:Hide()
		A.nameIcon(parent,self.name)
	end
	row:Hide()
	return row
end

local function buildLine(parent)
	local line=CreateFrame("Button",nil,parent)
	line.name=text(line,"bodyMedium")
	line.blow=text(line,"note")
	line.count=text(line,"number","RIGHT")
	line.rule=line:CreateTexture(nil,"BORDER")
	line.rule:SetHeight(1)
	line.rule:SetPoint("BOTTOMLEFT",line,"BOTTOMLEFT",0,0)
	line.rule:SetPoint("BOTTOMRIGHT",line,"BOTTOMRIGHT",0,0)
	A.paint(line.rule,"divider")
	line.hover=line:CreateTexture(nil,"HIGHLIGHT")
	line.hover:SetAllPoints(line)
	A.paint(line.hover,"hover")
	line.marks={}
	line:SetScript("OnClick",onLine)
	line:Hide()
	return line
end

local function buildRow(parent)
	local row=CreateFrame("Button",nil,parent)
	row.mark=row:CreateTexture(nil,"BACKGROUND")
	row.mark:SetAllPoints(row)
	A.paint(row.mark,"selection")
	row.hover=row:CreateTexture(nil,"HIGHLIGHT")
	row.hover:SetAllPoints(row)
	A.paint(row.hover,"hover")
	row.when=text(row,"numberSmall")
	row.char=text(row,"body")
	row.boss=text(row,"body")
	row.blow=text(row,"body")
	row.dead=text(row,"numberSmall","RIGHT")
	A.paint(row.dead,"figureTime","text")
	row:SetScript("OnClick",onRow)
	row:Hide()
	return row
end

local function buildHit(parent)
	local hit=CreateFrame("Frame",nil,parent)
	local function texture(layer,entry)
		local tex=hit:CreateTexture(nil,layer)
		A.paint(tex,entry)
		return tex
	end
	hit.ground=texture("BACKGROUND","tileGround")
	hit.ground:SetAllPoints(hit)
	hit.rule=texture("ARTWORK","text")
	hit.rule:SetPoint("TOPLEFT",hit,"TOPLEFT",0,0)
	hit.rule:SetPoint("TOPRIGHT",hit,"TOPRIGHT",0,0)
	hit.rule:SetHeight(1)
	hit.rule:SetAlpha(0.55)
	hit.track=texture("BORDER","track")
	hit.track:SetPoint("BOTTOMLEFT",hit,"BOTTOMLEFT",0,0)
	hit.track:SetPoint("BOTTOMRIGHT",hit,"BOTTOMRIGHT",0,0)
	hit.track:SetHeight(HIT_BAR)
	hit.bar=texture("ARTWORK","text")
	hit.bar:SetPoint("BOTTOMLEFT",hit,"BOTTOMLEFT",0,0)
	hit.bar:SetAlpha(0.7)
	hit.amount=text(hit,"number")
	hit.age=text(hit,"numberNote","RIGHT")
	hit.name=text(hit,"body")
	hit:Hide()
	return hit
end

local function buildTile(parent)
	local tile=CreateFrame("Frame",nil,parent)
	box(tile,"listGround","listEdge")
	tile.label=heading(tile,"")
	tile.figure=text(tile,"numberFigure")
	tile.note=text(tile,"note")
	return tile
end

local function build(f)
	local h=CreateFrame("Frame",nil,f)
	h:Hide()
	h.left=CreateFrame("Frame",nil,h)
	h.left:EnableMouseWheel(true)
	h.left:SetScript("OnMouseWheel",onWheel)
	h.cards={}
	h.bossBox=CreateFrame("Frame",nil,h.left)
	box(h.bossBox,"listGround","listEdge")
	h.bossBox.title=heading(h.bossBox,"DEADLIEST BOSSES")
	h.bossRows={}
	h.charBox=CreateFrame("Frame",nil,h.left)
	box(h.charBox,"listGround","listEdge")
	h.charBox.title=heading(h.charBox,"BY CHARACTER")
	h.charRows={}
	h.boxMeasure=text(h.left,"body")
	h.boxMeasure:Hide()

	local r=CreateFrame("Frame",nil,h)
	h.right=r
	r.name=CreateFrame("Button",nil,r)
	r.name.label=text(r.name,"headingLarge")
	r.name.label:SetPoint("TOPLEFT",r.name,"TOPLEFT",0,0)
	r.name:SetScript("OnClick",onWiden)
	r.underline=r:CreateTexture(nil,"ARTWORK")
	r.underline:SetHeight(1)
	A.paint(r.underline,"dim")
	r.chevron=text(r,"headingLarge")
	A.styleRole(r.chevron,"headingLarge","dim")
	r.chevron:SetText(">")
	r.boss=text(r,"headingLarge")
	r.sub=text(r,"body")
	r.open=A.pill(r,"Open in Deaths",A.instancesOpen)
	r.tiles={}
	for i=1,4 do
		r.tiles[i]=buildTile(r)
	end
	r.ladderTitle=heading(r,"BY BOSS")
	r.lines={}
	r.more=text(r,"note")
	r.whenTitle=heading(r,"WHEN")
	r.strip=CreateFrame("Frame",nil,r)
	box(r.strip,"listGround","listEdge")
	r.axis=r.strip:CreateTexture(nil,"ARTWORK")
	r.axis:SetHeight(1)
	A.paint(r.axis,"listEdge")
	r.dots,r.ticks={},{}
	r.tickMeasure=text(r.strip,"numberNote")
	r.tickMeasure:Hide()
	r.table=CreateFrame("Frame",nil,r)
	box(r.table,"listGround","listEdge")
	r.heads={}
	for i,words in ipairs({"WHEN","CHARACTER","BOSS","KILLING BLOW","DEAD"})do
		r.heads[i]=heading(r.table,words)
	end
	r.heads[5]:SetJustifyH("RIGHT")
	r.rows={}
	r.measure=text(r.table,"body")
	r.measure:Hide()
	r.recap=CreateFrame("Frame",nil,r)
	box(r.recap,"recapCardGround","recapCardEdge")
	r.recapTitle=heading(r.recap,"")
	r.recapTitle:SetPoint("TOPLEFT",r.recap,"TOPLEFT",RECAP.pad,-7)
	r.recapHead=A.buildRecapHead(r.recap)
	r.recapLine=text(r.recap,"body")
	A.styleRole(r.recapLine,"body","dim")
	r.recapLine:SetPoint("TOPLEFT",r.recap,"TOPLEFT",RECAP.pad,-RECAP.hits)
	r.recapLine:SetText("no recap kept")
	r.hits={}
	r.amountMeasure=text(r,"number")
	r.amountMeasure:SetText("88,888")
	r.amountMeasure:Hide()
	r.ageMeasure=text(r,"numberNote")
	r.ageMeasure:SetText("88.8s")
	r.ageMeasure:Hide()
	r.older=text(r.recap,"note")
	A.styleRole(r.older,"note","dim")
	r.hitsHover=CreateFrame("Frame",nil,r.recap)
	r.hitsHover:SetAllPoints(r.recap)
	r.hitsHover:EnableMouse(true)
	r.hitsHover:SetScript("OnEnter",onHitsEnter)
	r.hitsHover:SetScript("OnLeave",onHitsLeave)
	return h
end

local function cardHeight()
	return 2*CARD_PAD+A.fontSize("bodyMedium")+2+A.fontSize("note")+4+MARK+4+A.fontSize("note")
end

local function paintMarks(parent,marks,deaths,x,y,room,side,step)
	local fits=math.floor((room+step-side)/step)
	local drawn=#deaths
	if drawn>fits then
		drawn=math.max(0,math.floor((room-PLUS_ROOM+step-side)/step))
	end
	for i=1,drawn do
		local m=pooled(marks,i,function()
			return parent:CreateTexture(nil,"ARTWORK")
		end)
		m:SetSize(side,side)
		at(m,parent,x+(i-1)*step,y)
		m:SetColorTexture(A.classTint(deaths[i].class))
		m:Show()
	end
	hideFrom(marks,drawn+1)
	return drawn,#deaths-drawn
end

local function cardDeaths(g)
	if not g.ordered then
		local out={}
		for _,b in ipairs(g.list)do
			for _,e in ipairs(b.deaths)do
				out[#out+1]=e
			end
		end
		g.ordered=out
	end
	return g.ordered
end

local function splitLine(g)
	if not g.split then
		local parts={}
		for i,b in ipairs(g.list)do
			parts[i]=b.label.." "..b.count
		end
		g.split=table.concat(parts,", ")
	end
	return g.split
end

local function paintCard(card,g,w,y,picked)
	local inner=w-2*CARD_PAD
	card.group=g
	card:SetSize(w,cardHeight())
	at(card,host.left,0,y)
	tintBox(card,picked and"cardPickGround"or"listGround",picked and"cardPickEdge"or"listEdge")
	local nameH,noteH=A.fontSize("bodyMedium"),A.fontSize("note")
	at(card.name,card,CARD_PAD,-CARD_PAD)
	card.name:SetWidth(inner-COUNT_W)
	card.name:SetText(g.label)
	A.paint(card.name,picked and"label"or"text","text")
	card.count:ClearAllPoints()
	card.count:SetPoint("TOPRIGHT",card,"TOPRIGHT",-CARD_PAD,-CARD_PAD)
	card.count:SetWidth(COUNT_W)
	card.count:SetText(tostring(g.count))
	at(card.sub,card,CARD_PAD,-(CARD_PAD+nameH+2))
	card.sub:SetWidth(inner-COUNT_W)
	local day=A.clockDay(g.deaths[1].rec.at)
	card.sub:SetText(A.tinted(A.TYPE_LABELS[g.kind]or g.kind,A.typeColor(g.kind))
		..(day and(", last "..day)or""))
	local markY=-(CARD_PAD+nameH+2+noteH+4)
	local drawn,left=paintMarks(card,card.marks,cardDeaths(g),CARD_PAD,markY,inner,MARK,MARK_STEP)
	shown(card.plus,left>0)
	if left>0 then
		at(card.plus,card,CARD_PAD+drawn*MARK_STEP+2,markY+3)
		card.plus:SetText("+"..left)
	end
	at(card.split,card,CARD_PAD,markY-MARK-4)
	card.split:SetWidth(inner)
	card.split:SetText(splitLine(g))
	card:Show()
end

local function deadliest(st)
	if not st.ranked then
		local out,trash={},0
		for _,g in ipairs(st.groups)do
			for _,b in ipairs(g.list)do
				if b.key~=TRASH then
					out[#out+1]={key=g.key..":"..b.key,label=b.label,count=b.count,kind=g.kind}
				else
					trash=trash+b.count
				end
			end
		end
		table.sort(out,byCount)
		if trash>0 then
			out[#out+1]={key=TRASH,label="Trash",count=trash}
		end
		st.ranked=out
	end
	return st.ranked
end

local function byCharacter(st)
	if not st.byChar then
		local out,seen={},{}
		for _,g in ipairs(st.groups)do
			for _,e in ipairs(g.deaths)do
				local key=e.rec.char or""
				local c=seen[key]
				if not c then
					c={key=key,label=e.text.char or"Unnamed character",count=0,class=e.class}
					seen[key]=c
					out[#out+1]=c
				end
				c.count=c.count+1
			end
		end
		table.sort(out,byCount)
		st.byChar=out
	end
	return st.byChar
end

local function shareBoxes(room,bosses,chars)
	local headH=BOX_PAD+A.fontSize("label")+4
	local both=math.floor((room-2*(headH+BOX_PAD)-GAP)/BOSS_ROW_H)
	if chars==0 or both<2 then
		return math.max(0,math.min(bosses,math.floor((room-headH-BOX_PAD)/BOSS_ROW_H))),0
	end
	if bosses+chars<=both then
		return bosses,chars
	end
	local b,c=0,0
	while b+c<both and(b<bosses or c<chars)do
		if b<bosses then
			b=b+1
		end
		if c<chars and b+c<both then
			c=c+1
		end
	end
	return b,c
end

local function boxLane(w,...)
	local inner=w-2*BOX_PAD
	local widest=0
	for n=1,select("#",...),2 do
		local list,rows=select(n,...)
		for i=1,rows do
			widest=math.max(widest,A.measureText(host.boxMeasure,list[i].label)+(list[i].class and A.nameIconRoom()or 0))
		end
	end
	local least=math.floor(inner*LANE_SHARE)
	return math.max(least,math.min(math.ceil(widest)+4,inner-8-TRACK_MIN-8-BOX_COUNT))
end

local function paintBox(bb,pool,list,rows,w,y,colorOf,nameW)
	shown(bb,rows>0)
	if rows==0 then
		hideFrom(pool,1)
		return 0
	end
	local top=list[1].count
	local barX=BOX_PAD+nameW+8
	local barW=w-barX-BOX_COUNT-BOX_PAD-8
	local headH=BOX_PAD+A.fontSize("label")+4
	local height=headH+rows*BOSS_ROW_H+BOX_PAD
	bb:SetSize(w,height)
	at(bb,host.left,0,y)
	at(bb.title,bb,BOX_PAD+2,-BOX_PAD)
	for i=1,rows do
		local item,row=list[i],pooled(pool,i,function()return buildBossRow(bb)end)
		local ry=-(headH+(i-1)*BOSS_ROW_H)
		local r,g,b=colorOf(item)
		local room=A.nameIcon(bb,row.name,"class",item.class)
		at(row.name,bb,BOX_PAD+2+room,ry)
		row.name:SetWidth(nameW-room)
		row.name:SetText(item.label)
		at(row.bar,bb,barX,ry-5)
		row.bar:SetWidth(math.max(1,math.floor(barW*item.count/top+0.5)))
		row.bar:SetColorTexture(r,g,b)
		row.count:ClearAllPoints()
		row.count:SetPoint("TOPRIGHT",bb,"TOPRIGHT",-BOX_PAD-2,ry)
		row.count:SetWidth(BOX_COUNT)
		row.count:SetText(tostring(item.count))
		row.name:Show()
		row.bar:Show()
		row.count:Show()
		row.item=item
	end
	hideFrom(pool,rows+1)
	return height
end

local function bossColor(item)
	if item.kind then
		return A.typeColor(item.kind)
	end
	return A.color("rankBar")
end

local function charColor(item)
	return A.classTint(item.class)
end

paintCards=function(st)
	local view=A.journalInstancesApi.view
	local w,height=st.leftW,st.height
	local step=cardHeight()+GAP
	local fit=math.max(1,math.floor((height+GAP)/step))
	local n=#st.groups
	local scrolled=n>fit
	view.instScroll=math.max(0,math.min(view.instScroll or 0,n-fit))
	local drawn=math.min(fit,n)
	for i=1,drawn do
		local g=st.groups[view.instScroll+i]
		paintCard(pooled(host.cards,i,function()return buildCard(host.left)end),g,w,-(i-1)*step,g==st.group)
	end
	hideFrom(host.cards,drawn+1)
	local ranked,chars=deadliest(st),byCharacter(st)
	local bossRows,charRows=0,0
	if not scrolled then
		bossRows,charRows=shareBoxes(height-drawn*step,#ranked,#chars)
	end
	local y=-drawn*step
	local lane=boxLane(w,ranked,bossRows,chars,charRows)
	local bossH=paintBox(host.bossBox,host.bossRows,ranked,bossRows,w,y,bossColor,lane)
	for i=1,bossRows do
		local row=host.bossRows[i]
		A.styleRole(row.name,"body",ranked[i].kind and"text"or"dim")
	end
	paintBox(host.charBox,host.charRows,chars,charRows,w,y-bossH-(bossH>0 and GAP or 0),charColor,lane)
	for i=1,charRows do
		host.charRows[i].name:SetTextColor(charColor(chars[i]))
	end
	st.cardsDrawn,st.scrolled,st.bossRows,st.charRows=drawn,scrolled,bossRows,charRows
	return drawn,scrolled
end

local function paintHeading(r,st,w)
	local g,b,scope=st.group,st.boss,st.scope
	local largeH=A.fontSize("headingLarge")
	r.name.label:SetText(g.label)
	A.styleRole(r.name.label,"headingLarge",b and"dim"or"label")
	local nameW=math.ceil(r.name.label:GetStringWidth()or 0)+2
	local openW=r.open:GetWidth()or 0
	nameW=math.min(nameW,w-openW-12)
	r.name.label:SetWidth(nameW)
	r.name:SetSize(nameW,largeH+2)
	at(r.name,r,0,0)
	shown(r.underline,b~=nil)
	shown(r.chevron,b~=nil)
	shown(r.boss,b~=nil)
	if b then
		at(r.underline,r,0,-(largeH+1))
		r.underline:SetWidth(nameW)
		at(r.chevron,r,nameW+8,0)
		local trash=b.key==TRASH
		A.styleRole(r.boss,trash and"headingItalic"or"headingLarge","label")
		at(r.boss,r,nameW+24,0)
		r.boss:SetWidth(math.max(0,w-openW-12-nameW-24))
		r.boss:SetText(b.label)
	end
	r.open:ClearAllPoints()
	r.open:SetPoint("TOPRIGHT",r,"TOPRIGHT",0,-2)
	local first,last=scope[#scope],scope[1]
	local d0,d1=A.clockDay(first.rec.at),A.clockDay(last.rec.at)
	local span
	if#scope==1 then
		span="1 death"..(d1 and(" on "..d1)or"")
	elseif d0 and d1 and d0==d1 then
		span=#scope.." deaths on "..d1
	elseif d0 and d1 then
		span=#scope.." deaths from "..d0.." to "..d1
	else
		span=#scope.." deaths"
	end
	local chars=st.chars
	at(r.sub,r,0,-(largeH+4))
	r.sub:SetWidth(w)
	r.sub:SetText(A.tinted(A.TYPE_LABELS[g.kind]or g.kind,A.typeColor(g.kind))..", "..span..", by "
		..chars..(chars==1 and" character"or" characters"))
	return largeH+4+A.fontSize("body")+2
end

local function tileFigures(st)
	local scope=st.scope
	local n=#scope
	local deadSum,deadN,hardest,hardN=0,0,nil,0
	for _,e in ipairs(scope)do
		local s=deadOf(e)
		if s then
			deadSum,deadN=deadSum+s,deadN+1
		end
		local _,amount=blowOf(e)
		if amount then
			hardN=hardN+1
			hardest=(hardest==nil or amount>hardest)and amount or hardest
		end
	end
	local bosses=0
	if not st.boss then
		for _,b in ipairs(st.group.list)do
			if b.key~=TRASH then
				bosses=bosses+1
			end
		end
	end
	local function over(k)
		return k>0 and k<n and("over %d of %d"):format(k,n)or nil
	end
	return{
		{label="DEATHS",figure=tostring(n),color="figureBad"},
		st.boss and{label="CHARACTERS",figure=tostring(st.chars),color="figureLevel"}
			or{label="BOSSES",figure=tostring(bosses),color="figureLevel"},
		{label="TIME DEAD",figure=deadN>0 and A.shortSpan(deadSum)or nil,note=over(deadN),color="figureTime"},
		{label="HARDEST HIT",figure=hardest and A.grouped(hardest)or nil,note=over(hardN),color="figureBad"},
	}
end

local function paintTiles(r,st,w,y)
	local across=w>=TILES_WIDE and 4 or 2
	local tileW=math.floor((w-(across-1)*GAP)/across)
	local labelH,figH=A.fontSize("label"),A.fontSize("numberFigure")
	local tileH=2*TILE_PAD+labelH+3+figH
	for i,fig in ipairs(tileFigures(st))do
		local tile=r.tiles[i]
		local col,row=(i-1)%across,math.floor((i-1)/across)
		tile:SetSize(tileW,tileH)
		at(tile,r,col*(tileW+GAP),y-row*(tileH+GAP))
		at(tile.label,tile,TILE_PAD+2,-TILE_PAD)
		tile.label:SetText(fig.label)
		at(tile.figure,tile,TILE_PAD+2,-(TILE_PAD+labelH+3))
		tile.figure:SetText(fig.figure or"none read")
		A.styleRole(tile.figure,fig.figure and"numberFigure"or"note",fig.figure and fig.color or"dim")
		local figW=math.ceil(tile.figure:GetStringWidth()or 0)
		at(tile.note,tile,TILE_PAD+2+figW+6,-(TILE_PAD+labelH+3+figH-A.fontSize("note")))
		tile.note:SetWidth(math.max(0,tileW-2*TILE_PAD-figW-8))
		tile.note:SetText(fig.note or"")
		tile:Show()
	end
	local rows=4/across
	return rows*tileH+(rows-1)*GAP
end

local function lineHeight()
	return A.fontSize("bodyMedium")+1+A.fontSize("note")+4
end

local function blowsLine(b)
	local seen,names,most={},{},nil
	local trash=b.key==TRASH
	for _,e in ipairs(b.deaths)do
		local name,amount=blowOf(e)
		if trash then
			name=namedBlow(e,nil)
		end
		if name and name~=b.label and not seen[name]then
			seen[name]=true
			names[#names+1]=name
		end
		if amount then
			most=(most==nil or amount>most)and amount or most
		end
	end
	local words=table.concat(names,", ")
	if most then
		words=(words~=""and(words..", ")or"").."up to "..A.grouped(most)
	end
	return words
end

local function paintLadder(r,st,w,y,shownLines)
	local list=st.group.list
	local lineH,labelH=lineHeight(),A.fontSize("label")
	at(r.ladderTitle,r,0,y)
	r.ladderTitle:Show()
	local nameW=math.min(NAME_MAX,math.floor(w*NAME_SHARE))
	local countW=28
	for i=1,shownLines do
		local b=list[i]
		local line=pooled(r.lines,i,function()return buildLine(r)end)
		line.boss=b
		line:SetSize(w,lineH)
		at(line,r,0,y-labelH-4-(i-1)*lineH)
		local trash=b.key==TRASH
		at(line.name,line,0,-1)
		line.name:SetWidth(nameW)
		A.styleRole(line.name,trash and"bodyItalic"or"bodyMedium",trash and"dim"or"text")
		line.name:SetText(b.label)
		at(line.blow,line,0,-(A.fontSize("bodyMedium")+2))
		line.blow:SetWidth(nameW)
		line.blow:SetText(blowsLine(b))
		paintMarks(line,line.marks,b.deaths,nameW+10,-math.floor((lineH-LINE_MARK)/2),
			w-nameW-10-countW-6,LINE_MARK,LINE_MARK_STEP)
		line.count:ClearAllPoints()
		line.count:SetPoint("RIGHT",line,"RIGHT",0,0)
		line.count:SetWidth(countW)
		line.count:SetText(tostring(b.count))
		line:Show()
	end
	hideFrom(r.lines,shownLines+1)
	local left=#list-shownLines
	shown(r.more,left>0)
	local height=labelH+4+shownLines*lineH
	if left>0 then
		at(r.more,r,0,y-height-1)
		r.more:SetText(left.." more")
		height=height+A.fontSize("note")+3
	end
	return height
end

local function paintWhen(r,st,w,y)
	local labelH=A.fontSize("label")
	at(r.whenTitle,r,0,y)
	r.whenTitle:Show()
	r.strip:SetSize(w,STRIP_H)
	at(r.strip,r,0,y-labelH-4)
	r.axis:SetWidth(w-2)
	at(r.axis,r.strip,1,AXIS_Y)
	local t0,t1
	for _,g in ipairs(st.groups)do
		for _,e in ipairs(g.deaths)do
			local t=type(e.rec.at)=="number"and e.rec.at or nil
			if t then
				t0=(t0==nil or t<t0)and t or t0
				t1=(t1==nil or t>t1)and t or t1
			end
		end
	end
	local inner=w-2*DOT_IN
	local slots,order={},{}
	if t0 then
		local inScope={}
		for _,e in ipairs(st.scope)do
			inScope[e]=true
		end
		for _,g in ipairs(st.groups)do
			for _,e in ipairs(g.deaths)do
				local t=type(e.rec.at)=="number"and e.rec.at or nil
				if t then
					local x=t1>t0 and(t-t0)/(t1-t0)*inner or inner/2
					local slot=math.floor(x/DOT_STEP)
					local held=slots[slot]
					if not held then
						order[#order+1]=slot
					end
					if not held or(inScope[e]and not held.inScope)then
						slots[slot]={e=e,inScope=inScope[e]}
					end
				end
			end
		end
	end
	for i,slot in ipairs(order)do
		local s=slots[slot]
		local dot=pooled(r.dots,i,function()return r.strip:CreateTexture(nil,"OVERLAY")end)
		local side=s.inScope and DOT_IN or DOT_OUT
		dot:SetSize(side,side)
		at(dot,r.strip,DOT_IN+slot*DOT_STEP-math.floor(side/2),AXIS_Y+math.floor(side/2))
		if s.inScope then
			dot:SetColorTexture(A.classTint(s.e.class))
		else
			local tr,tg,tb=A.typeColor(s.e.kind)
			dot:SetColorTexture(tr,tg,tb,DOT_FADE)
		end
		dot:Show()
	end
	hideFrom(r.dots,#order+1)
	local kept={}
	if t0 then
		local most=t1>t0 and math.max(1,math.floor(w/TICK_W))or 1
		local days,lastDay={},nil
		for k=0,most-1 do
			local t=most==1 and t0 or t0+(t1-t0)*k/(most-1)
			local day=A.clockDay(t)
			if day and day~=lastDay then
				lastDay=day
				local x=most==1 and inner/2 or(t-t0)/(t1-t0)*inner
				local boxX=math.max(1,math.min(w-TICK_W,DOT_IN+x-TICK_W/2))
				local tw=math.min(TICK_W,A.measureText(r.tickMeasure,day))
				local left=boxX+(TICK_W-tw)/2
				days[#days+1]={day=day,x=boxX,left=left,right=left+tw}
			end
		end
		for i,d in ipairs(days)do
			local newest=i==#days
			while newest and#kept>0 and d.left<kept[#kept].right+TICK_GAP do
				kept[#kept]=nil
			end
			if#kept==0 or d.left>=kept[#kept].right+TICK_GAP then
				kept[#kept+1]=d
			end
		end
	end
	for i,d in ipairs(kept)do
		local tick=pooled(r.ticks,i,function()return text(r.strip,"numberNote")end)
		at(tick,r.strip,d.x,AXIS_Y-5)
		tick:SetWidth(TICK_W)
		tick:SetJustifyH("CENTER")
		tick:SetText(d.day)
		tick:Show()
	end
	hideFrom(r.ticks,#kept+1)
	return labelH+4+STRIP_H
end

local HEAD_GAP=8
local BOSS_GAP=4
local function headWidth(fs)
	local w=fs:GetStringWidth()
	return(type(w)=="number"and math.ceil(w)or 0)+HEAD_GAP
end

local BLOW_SAMPLE="Melee 1,156"

local function cellWidth(fs,label)
	fs:SetText(label)
	local w=fs:GetStringWidth()
	return type(w)=="number"and math.ceil(w)or 0
end

local function widestLabel(r,st,gap,labelOf,arg)
	local seen,longest={},0
	for _,e in ipairs(st.scope)do
		local label,room=labelOf(e,arg)
		if label~=""and not seen[label]then
			seen[label]=true
			longest=math.max(longest,cellWidth(r.measure,label)+(room or 0))
		end
	end
	return longest>0 and longest+gap or 0
end

local function iconRoom(e)
	return e.class and A.nameIconRoom()or 0
end

local function charLabel(e)
	return e.text.char or"",iconRoom(e)
end

local function bossLabel(e)
	return rowBoss(e)or"Trash"
end

local function firstWord(name)
	return name:match("^(%S+)%s")
end

local function bossFirstWords(st)
	local seen,firsts={},{}
	for _,e in ipairs(st.scope)do
		local boss=rowBoss(e)
		local first=boss and firstWord(boss)
		if boss and first and not seen[boss]then
			seen[boss]=true
			firsts[first]=(firsts[first]or 0)+1
		end
	end
	return firsts
end

local function bossShortLabel(e,firsts)
	local boss=rowBoss(e)
	local first=boss and firstWord(boss)
	if first and firsts[first]==1 then
		return first
	end
	return boss or"Trash"
end

local function blowLabel(e)
	local boss=rowBoss(e)
	if not boss then
		return""
	end
	local _,amount=blowOf(e)
	return(namedBlow(e,boss)or"")..(amount and(" "..A.grouped(amount))or"")
end

local function firstNames(st)
	local seen,firsts={},{}
	for _,e in ipairs(st.scope)do
		local key=e.rec.char or e
		if e.first and not seen[key]then
			seen[key]=true
			firsts[e.first]=(firsts[e.first]or 0)+1
		end
	end
	return firsts
end

local function charShortLabel(e,firsts)
	return e.first and firsts[e.first]==1 and e.first or"",iconRoom(e)
end

local function columnWidths(r,st,rest,bossFirsts,firsts)
	local charHead=headWidth(r.heads[2])
	local charWant=math.max(charHead,widestLabel(r,st,HEAD_GAP,charLabel))
	local charFloor=math.min(charWant,math.max(charHead,widestLabel(r,st,HEAD_GAP,charShortLabel,firsts)))
	local bossHead,bossWant,bossFloor=0,0,0
	if not st.boss then
		bossHead=headWidth(r.heads[3])
		bossWant=math.max(bossHead,widestLabel(r,st,BOSS_GAP,bossLabel))
		bossFloor=math.min(bossWant,math.max(bossHead,widestLabel(r,st,BOSS_GAP,bossShortLabel,bossFirsts)))
	end
	local blowHead=headWidth(r.heads[4])
	local blowLabelW=widestLabel(r,st,HEAD_GAP,blowLabel)
	if blowLabelW==0 then
		blowLabelW=cellWidth(r.measure,BLOW_SAMPLE)+HEAD_GAP
	end
	local blowWant=math.max(blowHead,blowLabelW)
	local blowFloor=math.min(blowWant,math.max(blowHead,rest-charFloor-bossFloor))
	local over=math.max(0,charWant+bossWant+blowFloor-rest)
	local charW=charWant-math.min(over,charWant-charFloor)
	over=over-(charWant-charW)
	local bossW=bossWant-math.min(over,bossWant-bossFloor)
	over=over-(bossWant-bossW)
	local short=math.max(0,over-(blowFloor-math.min(blowFloor,DEAD_W)))
	bossW=bossW-math.min(short,bossW-bossHead)
	local blowW=rest-charW-bossW
	local cut={}
	if charW<charWant then
		cut[#cut+1]="char"
	end
	if bossW<bossWant then
		cut[#cut+1]="boss"
	end
	if blowW<blowWant then
		cut[#cut+1]="blow"
	end
	return charW,bossW,blowW,#cut>0 and table.concat(cut,",")or"-"
end

local function charCell(r,e,charW,firsts)
	local full=e.text.char or""
	charW=charW-iconRoom(e)
	if full==""or cellWidth(r.measure,full)+HEAD_GAP<=charW then
		return full,"whole"
	end
	local first=e.first
	if first and firsts[first]==1 and cellWidth(r.measure,first)+HEAD_GAP<=charW then
		return first,"first"
	end
	return full,"cut"
end

local function bossCell(r,e,bossW,firsts)
	local full=bossLabel(e)
	if cellWidth(r.measure,full)+BOSS_GAP<=bossW then
		return full,"whole"
	end
	local first=bossShortLabel(e,firsts)
	if first~=full and cellWidth(r.measure,first)+BOSS_GAP<=bossW then
		return first,"first"
	end
	return full,"cut"
end

local UTF8_CHAR="[%z\1-\127\194-\244][\128-\191]*"

local function blowCell(r,e,boss,blowW)
	local name=namedBlow(e,boss)or""
	local _,amount=blowOf(e)
	local figure=amount and A.grouped(amount)or nil
	local tail=figure and(" "..figure)or""
	local tinted=figure and(" "..A.tinted(figure,A.color("figureBad")))or""
	local room=blowW-4
	if name==""or cellWidth(r.measure,name..tail)<=room then
		return name..tinted,"whole"
	end
	local chars={}
	for ch in name:gmatch(UTF8_CHAR)do
		chars[#chars+1]=ch
	end
	for n=#chars-1,1,-1 do
		local head=table.concat(chars,"",1,n):gsub("[%s,]+$","")
		if head~=""and cellWidth(r.measure,head.."..."..tail)<=room then
			return head.."..."..tinted,"cut"
		end
	end
	if figure and cellWidth(r.measure,figure)<=room then
		return A.tinted(figure,A.color("figureBad")),"cut"
	end
	return name..tinted,"cut"
end

local function uncut(cols,name)
	local out={}
	for col in cols:gmatch("[^,]+")do
		if col~=name and col~="-"then
			out[#out+1]=col
		end
	end
	return#out>0 and table.concat(out,",")or"-"
end

local function paintTable(r,st,w,y,rows)
	local view=A.journalInstancesApi.view
	local rh=A.journalInstancesApi.rowHeight()
	local scope=st.scope
	local drawn=math.min(rows,#scope)
	local at0=1
	for i,e in ipairs(scope)do
		if e==st.sel then
			at0=i
		end
	end
	local off=math.max(0,math.min(view.instRowOff or 0,#scope-drawn))
	if at0<=off then
		off=at0-1
	elseif at0>off+drawn then
		off=at0-drawn
	end
	view.instRowOff=off
	local height=TABLE_HEAD+math.max(drawn,FEWEST_ROWS)*rh+2
	r.table:SetSize(w,height)
	at(r.table,r,0,y)
	local inner=w-12
	local whenW=math.max(WHEN_W,A.journalInstancesApi.whenWidth())
	local rest=inner-whenW-DEAD_W
	local bossFirsts,firsts=bossFirstWords(st),firstNames(st)
	r.heads[4]:SetText("KILLING BLOW")
	local charW,bossW,blowW,cutCols=columnWidths(r,st,rest,bossFirsts,firsts)
	local shortened,charCut,counted=0,false,{}
	local bossShort,bossCut,bossCounted=0,false,{}
	for _,e in ipairs(st.scope)do
		local key=e.rec.char or e
		if not counted[key]then
			counted[key]=true
			local _,how=charCell(r,e,charW,firsts)
			shortened=shortened+(how=="first"and 1 or 0)
			charCut=charCut or how=="cut"
		end
		local boss=bossLabel(e)
		if bossW>0 and not bossCounted[boss]then
			bossCounted[boss]=true
			local _,how=bossCell(r,e,bossW,bossFirsts)
			bossShort=bossShort+(how=="first"and 1 or 0)
			bossCut=bossCut or how=="cut"
		end
	end
	if not charCut then
		cutCols=uncut(cutCols,"char")
	end
	if not bossCut then
		cutCols=uncut(cutCols,"boss")
	end
	local xs={6,6+whenW,6+whenW+charW,6+whenW+charW+bossW}
	for i=1,4 do
		at(r.heads[i],r.table,xs[i],-4)
	end
	shown(r.heads[3],bossW>0)
	local blowRoom=blowW+DEAD_W-headWidth(r.heads[5])
	local blowHeadCut=headWidth(r.heads[4])-HEAD_GAP>blowRoom
	if blowHeadCut then
		r.heads[4]:SetText("BLOW")
	end
	r.heads[4]:SetWidth(math.max(1,blowRoom))
	r.heads[5]:ClearAllPoints()
	r.heads[5]:SetPoint("TOPRIGHT",r.table,"TOPRIGHT",-6,-4)
	for i=1,drawn do
		local e=scope[off+i]
		local row=pooled(r.rows,i,function()return buildRow(r.table)end)
		row.entry=e
		row:SetSize(w-2,rh)
		at(row,r.table,1,-(TABLE_HEAD+(i-1)*rh))
		shown(row.mark,e==st.sel)
		inRow(row.when,row,"LEFT",5)
		row.when:SetWidth(whenW-4)
		row.when:SetText(A.shortTime(e.rec)or"")
		local room=A.nameIcon(row,row.char,"class",e.class)
		inRow(row.char,row,"LEFT",xs[2]-1+room)
		row.char:SetWidth(charW-4-room)
		row.char:SetText((charCell(r,e,charW,firsts)))
		row.char:SetTextColor(A.classTint(e.class))
		local boss=rowBoss(e)
		shown(row.boss,bossW>0)
		if bossW>0 then
			inRow(row.boss,row,"LEFT",xs[3]-1)
			row.boss:SetWidth(bossW-4)
			A.styleRole(row.boss,boss and"body"or"bodyItalic",boss and"text"or"dim")
			row.boss:SetText((bossCell(r,e,bossW,bossFirsts)))
		end
		inRow(row.blow,row,"LEFT",xs[4]-1)
		row.blow:SetWidth(blowW-4)
		row.blow:SetText((blowCell(r,e,boss,blowW)))
		inRow(row.dead,row,"RIGHT",-5)
		row.dead:SetWidth(DEAD_W-4)
		local dead=deadOf(e)
		row.dead:SetText(dead and A.shortSpan(dead)or"")
		row:Show()
	end
	hideFrom(r.rows,drawn+1)
	return height,drawn,cutCols,shortened,bossShort,blowHeadCut and"blow"or"-"
end

local function hitHeight()
	return math.max(RECAP.hitH,3+A.fontSize("number")+2+A.fontSize("body")+4+HIT_BAR)
end

local function recapHeight(lines)
	return RECAP.hits+lines*hitHeight()+(lines-1)*HIT_GAP+RECAP.pad
end

local function hitFloor(r)
	local amountW,ageW=r.amountMeasure:GetStringWidth(),r.ageMeasure:GetStringWidth()
	amountW=type(amountW)=="number"and amountW or 0
	ageW=type(ageW)=="number"and ageW or 0
	return math.max(HIT_MIN,math.ceil(RECAP.inset+amountW+4+ageW+RECAP.inset))
end

local function paintRecap(r,st,w,y,hitRows)
	local e=st.sel
	at(r.recap,r,0,y)
	r.recapTitle:SetText("RECAP, DEATH #"..tostring(e.rec.id or"?"))
	blowOf(e)
	local cols=e.cols
	local kept=cols and#cols.hits or 0
	A.paintRecapHead(r.recapHead,r.recap,RECAP.pad,6,cols and cols.total,cols and cols.span)
	shown(r.recapLine,kept==0)
	if kept==0 then
		r.recap:SetSize(w,recapHeight(1))
		hideFrom(r.hits,1)
		r.older:Hide()
		r.hitsHover:Hide()
		r.hitsHover.rec=nil
		A.recapTip.refresh(r.hitsHover)
		return 0,0,0
	end
	local inner=w-2*RECAP.pad
	local across=math.max(1,math.floor((inner+HIT_GAP)/(hitFloor(r)+HIT_GAP)))
	local lines=(kept>across and hitRows>=2)and 2 or 1
	local slots=across*lines
	local drawn=kept<=slots and kept or slots-1
	local perRow=math.min(kept,across)
	local cardW=math.floor((inner-(perRow-1)*HIT_GAP)/perRow)
	if kept<=across then
		cardW=math.min(HIT_MAX,cardW)
	end
	local hh=hitHeight()
	r.recap:SetSize(w,recapHeight(lines))
	local function slotAt(i)
		return RECAP.pad+((i-1)%across)*(cardW+HIT_GAP),-RECAP.hits-math.floor((i-1)/across)*(hh+HIT_GAP)
	end
	for i=1,drawn do
		local hit=cols.hits[i]
		local card=pooled(r.hits,i,function()return buildHit(r.recap)end)
		local tone=hit.killing and"figureBad"or hit.color or"text"
		card:SetSize(cardW,hh)
		at(card,r.recap,slotAt(i))
		A.paint(card.rule,tone)
		A.styleRole(card.amount,"number",hit.killing and"figureBad"or"text")
		at(card.amount,card,RECAP.inset,-3)
		card.amount:SetText(hit.amount and A.grouped(hit.amount)or"")
		card.age:ClearAllPoints()
		card.age:SetPoint("TOPRIGHT",card,"TOPRIGHT",-RECAP.inset,-4)
		card.age:SetText(hit.age and("%.1fs"):format(hit.age)or"")
		at(card.name,card,RECAP.inset,-(3+A.fontSize("number")+2))
		card.name:SetWidth(cardW-2*RECAP.inset)
		card.name:SetText(hit.name)
		A.styleRole(card.name,"body",not hit.killing and hit.color or"text")
		local share=hit.amount and cols.top>0 and hit.amount/cols.top or 0
		shown(card.bar,share>0)
		if share>0 then
			A.paint(card.bar,tone)
			card.bar:SetSize(math.max(1,math.floor(cardW*share+0.5)),HIT_BAR)
		end
		card:Show()
	end
	hideFrom(r.hits,drawn+1)
	local cut=kept-drawn
	shown(r.older,cut>0)
	if cut>0 then
		local x,sy=slotAt(drawn+1)
		at(r.older,r.recap,x+4,sy-math.floor(hh/2)+6)
		r.older:SetWidth(cardW-8)
		r.older:SetText(cut.." older")
	end
	r.hitsHover.rec=e.rec
	r.hitsHover:Show()
	A.recapTip.refresh(r.hitsHover)
	return drawn,cut,lines
end

local function plan(st,fixed,height)
	local rh=A.journalInstancesApi.rowHeight()
	local lineH,labelH,noteH=lineHeight(),A.fontSize("label"),A.fontSize("note")
	local when=labelH+4+STRIP_H+GAP
	local lines=st.boss and 0 or#st.group.list
	local ladderHead=labelH+4+GAP
	local function ladderFor(n)
		return st.boss and 0 or ladderHead+n*lineH+(n<lines and(noteH+3)or 0)
	end
	local space=height-fixed
	local hidden={}
	local showWhen=space-ladderFor(lines)-NATURAL_ROWS*rh>=when
	if not showWhen then
		hidden[#hidden+1]="when"
	end
	local left=space-(showWhen and when or 0)
	local shownLines=lines
	local rows=NATURAL_ROWS
	if not st.boss and ladderFor(lines)+rows*rh>left then
		shownLines=math.floor((left-rows*rh-ladderHead-noteH-3)/lineH)
		if shownLines<0 then
			rows=FEWEST_ROWS
			shownLines=math.floor((left-rows*rh-ladderHead-noteH-3)/lineH)
		end
		hidden[#hidden+1]="ladder"
	end
	local ladder=not st.boss and shownLines>=0
	local used=ladder and ladderFor(shownLines)or 0
	rows=math.min(math.max(rows,math.floor((left-used)/rh)),math.max(#st.scope,FEWEST_ROWS))
	local spare=left-used-rows*rh
	local hitRows=spare>=hitHeight()+HIT_GAP and 2 or 1
	return rows,math.max(shownLines,0),ladder,showWhen,hidden,hitRows
end

local function paintRight(st,w,height)
	local r=host.right
	r:SetSize(w,height)
	local y=-paintHeading(r,st,w)-GAP
	y=y-paintTiles(r,st,w,y)-GAP
	local fixed=-y+TABLE_HEAD+2+GAP+recapHeight(1)
	local rows,shownLines,ladder,showWhen,hidden,hitRows=plan(st,fixed,height)
	if ladder then
		y=y-paintLadder(r,st,w,y,shownLines)-GAP
	else
		r.ladderTitle:Hide()
		hideFrom(r.lines,1)
		r.more:Hide()
	end
	shown(r.whenTitle,showWhen)
	shown(r.strip,showWhen)
	if showWhen then
		y=y-paintWhen(r,st,w,y)-GAP
	end
	local tableH,drawn,cutCols,shortened,bossShort,headCut=paintTable(r,st,w,y,rows)
	y=y-tableH-GAP
	local hits,cut,lines=paintRecap(r,st,w,y,hitRows)
	r:Show()
	return drawn,hits,cut,hidden,lines,cutCols,shortened,bossShort,headCut
end

local function isHeld(e,held)
	return held~=nil and(e.rec==held or(type(held)=="table"and type(held.id)=="number"and e.id==held.id))
end

local function resolve(st,view)
	local g
	for _,x in ipairs(st.groups)do
		if pickKey(x)==view.instPick then
			g=x
		end
	end
	g=g or st.groups[1]
	local b
	if g and view.instBoss then
		for _,x in ipairs(g.list)do
			if bossKey(g,x)==view.instBoss then
				b=x
			end
		end
	end
	local scope=b and b.deaths or g and g.deaths or{}
	local sel
	for _,e in ipairs(scope)do
		if isHeld(e,view.instSel)then
			sel=e
		end
	end
	sel=sel or scope[1]
	view.instPick=g and pickKey(g)or nil
	view.instBoss=b and bossKey(g,b)or nil
	view.instSel=sel and sel.rec or nil
	st.group,st.boss,st.scope,st.sel=g,b,scope,sel
	local seen,chars={},0
	for _,e in ipairs(scope)do
		local c=e.rec.char or e
		if not seen[c]then
			seen[c]=true
			chars=chars+1
		end
	end
	st.chars=chars
end

paint=function()
	local st=host and host.state
	if not st then
		return
	end
	local view=A.journalInstancesApi.view
	resolve(st,view)
	local f=host.journal
	local width,height=f.instW or 0,f.instH or 0
	local size=width.."x"..height
	if size~=lastSize then
		lastSize,lastBlock=size,nil
	end
	st.leftW=math.max(LEFT_MIN,math.min(LEFT_MAX,math.floor(width*LEFT_SHARE)))
	st.height=height
	host:SetSize(width,height)
	host.left:SetSize(st.leftW,height)
	at(host.left,host,0,0)
	at(host.right,host,st.leftW+COL_GAP,0)
	local cards,scrolled=paintCards(st)
	local rows,hits,cut,hidden,hitRows,cutCols,shortened,bossShort,headCut=
		0,0,0,{},0,nil,nil,nil,nil
	if st.group then
		rows,hits,cut,hidden,hitRows,cutCols,shortened,bossShort,headCut=paintRight(st,width-st.leftW-COL_GAP,height)
	else
		host.right:Hide()
		host.right.hitsHover.rec=nil
		A.recapTip.refresh(host.right.hitsHover)
	end
	local narrowed=st.boss and"boss"or st.group and"instance"or nil
	local hid=#hidden>0 and table.concat(hidden,",")or nil
	local stamp=table.concat({cards,tostring(scrolled),narrowed or"-",rows,#st.scope,hits,cut,hitRows,
		hid or"-",cutCols or"-",shortened or"-",bossShort or"-",headCut or"-",st.bossRows,st.charRows},
		"/")
	if stamp~=lastBlock then
		lastBlock=stamp
		A.trace("instancesBlock",{cards=cards,scrolled=scrolled,narrowed=narrowed,rows=rows,
			deaths=#st.scope,hits=hits,cut=cut,hitRows=hitRows,hidden=hid,cutCols=cutCols,
			firstNames=shortened,bossFirsts=bossShort,headCut=headCut,bossRows=st.bossRows,
			charRows=st.charRows},"data")
	end
	host:Show()
end

function A.paintInstancesTab(f,entries)
	if not host then
		local ok,h=pcall(build,f)
		if not ok then
			A.drop("build:instances",h)
			return nil
		end
		host=h
		host.journal=f
		at(host,f,f.instX or 0,f.instTop or 0)
	end
	local st={groups=A.instanceGroups(entries)}
	host.state=st
	paint()
	local deaths=0
	for _,g in ipairs(st.groups)do
		deaths=deaths+g.count
	end
	return deaths,#st.groups
end

function A.hideInstancesTab()
	if host then
		host:Hide()
		lastBlock=nil
		A.recapTip.hide(host.right.hitsHover)
	end
end

function A.instancesScope()
	local st=host and host.state
	return st and st.scope or{}
end

function A.instancesSelect(entry)
	if host and host.state then
		A.journalInstancesApi.view.instSel=entry.rec
		paint()
	end
end

function A.instancesCard(step)
	local st=host and host.state
	if not(st and st.group)then
		return false
	end
	local view=A.journalInstancesApi.view
	local at0=1
	for i,g in ipairs(st.groups)do
		if g==st.group then
			at0=i
		end
	end
	local to=math.max(1,math.min(#st.groups,at0+step))
	if to==at0 then
		return false
	end
	view.instPick,view.instBoss,view.instSel=pickKey(st.groups[to]),nil,nil
	local fit=st.cardsDrawn or 1
	local off=view.instScroll or 0
	if to<=off then
		view.instScroll=to-1
	elseif to>off+fit then
		view.instScroll=to-fit
	end
	paint()
	return true
end

function A.instancesNarrowFirst()
	local st=host and host.state
	if not(st and st.group and st.group.list[1])then
		return nil
	end
	local view=A.journalInstancesApi.view
	view.instBoss,view.instSel=bossKey(st.group,st.group.list[1]),nil
	paint()
	return st.group.label,st.boss and st.boss.label
end

function A.instancesPicked()
	local st=host and host.state
	if not(st and st.group)then
		return nil
	end
	return st.group.label,st.boss and st.boss.label or nil,st.sel and st.sel.rec.id or nil
end

function A.instancesFrame()
	return host
end
