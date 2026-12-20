-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local ROW_H,ROW_STEP,ROW_INSET,AGE_GAP,AMOUNT_GAP=15,17,6,8,6
local BAR_ALPHA,KILL_ALPHA=0.2,0.34
local SAMPLE_AMOUNT,SAMPLE_AGE,MONO="88888","88.8s",0.6
local CARD_H,CARD_W,CARD_PAD,HEAD_Y,ROWS_Y=145,300,10,7,26
local TIP_W,TIP_PAD,TIP_HEAD_Y,TIP_NAME_Y,TIP_ROWS_Y,TIP_ROWS_BARE_Y,TIP_FOOT=252,9,8,27,43,25,17

function A.recapCardSize()
	return CARD_H,CARD_W
end

function A.recapCardRoom()
	return math.floor((CARD_H-ROWS_Y)/ROW_STEP)
end

local function text(parent,role,justify)
	local fs=A.roleText(parent,role,"OVERLAY",justify)
	fs:SetWordWrap(false)
	return fs
end

local function drawnWidth(fs,role)
	local held=fs:GetText()or""
	if held==""then
		return 0
	end
	local width=fs:GetUnboundedStringWidth()
	if type(width)~="number"or width<=0 then
		width=#held*A.fontSize(role)*MONO
	end
	return math.ceil(width)
end

function A.hitSlots(host)
	local m=host.hitMeasure
	if not m then
		m={amount=text(host,"numberSmall"),age=text(host,"numberNote")}
		host.hitMeasure=m
	end
	m.amount:SetText(SAMPLE_AMOUNT)
	m.age:SetText(SAMPLE_AGE)
	local amountW,ageW=drawnWidth(m.amount,"numberSmall"),drawnWidth(m.age,"numberNote")
	m.amount:SetText("")
	m.age:SetText("")
	return amountW,ageW
end

function A.buildHitRow(parent)
	local row=CreateFrame("Frame",nil,parent)
	row.ground=row:CreateTexture(nil,"BACKGROUND")
	row.ground:SetAllPoints(row)
	A.paint(row.ground,"recapRowGround")
	row.bar=row:CreateTexture(nil,"BORDER")
	row.bar:SetPoint("TOPLEFT",row,"TOPLEFT",0,0)
	row.bar:SetHeight(ROW_H)
	row.name=text(row,"body")
	row.name:SetPoint("LEFT",row,"LEFT",ROW_INSET,0)
	row.source=text(row,"note")
	row.source:SetPoint("LEFT",row.name,"RIGHT",4,0)
	row.amount=text(row,"numberSmall","RIGHT")
	row.age=text(row,"numberNote","RIGHT")
	row.age:SetPoint("RIGHT",row,"RIGHT",-ROW_INSET,0)
	row:Hide()
	return row
end

function A.paintHitRow(row,hit,width,top,amountW,ageW,source)
	row:SetSize(width,ROW_H)
	local share=hit.amount and top>0 and hit.amount/top or 0
	A.paint(row.bar,hit.killing and"figureBad"or hit.color or"text")
	row.bar:SetAlpha(hit.killing and KILL_ALPHA or BAR_ALPHA)
	row.bar:SetShown(share>0)
	if share>0 then
		row.bar:SetWidth(math.max(1,math.floor(width*share+0.5)))
	end
	local nameRole=hit.killing and"stripLabel"or"body"
	A.styleRole(row.name,nameRole,not hit.killing and hit.color or"text")
	row.name:SetText(hit.name)
	A.styleRole(row.amount,hit.killing and"label"or"numberSmall",hit.killing and"figureBad"or"text")
	row.amount:SetText(hit.amount and tostring(hit.amount)or"")
	row.amount:ClearAllPoints()
	row.amount:SetPoint("RIGHT",row,"RIGHT",-(ROW_INSET+ageW+AGE_GAP),0)
	row.amount:SetWidth(amountW)
	row.age:SetText(hit.age and("%.1fs"):format(hit.age)or"")
	row.age:SetWidth(ageW)
	local room=width-2*ROW_INSET-ageW-AGE_GAP-amountW-AMOUNT_GAP
	local nameW=math.min(drawnWidth(row.name,nameRole)+1,room)
	row.name:SetWidth(math.max(nameW,1))
	local sourceW=source and room-nameW-4 or 0
	row.source:SetShown(sourceW>0)
	row.source:SetText(sourceW>0 and source or"")
	if sourceW>0 then
		row.source:SetWidth(sourceW)
	end
	row:Show()
end

function A.paintRecapHead(head,parent,inset,y,total,rest)
	head.rest:SetText(rest or"")
	head.rest:ClearAllPoints()
	head.rest:SetPoint("TOPRIGHT",parent,"TOPRIGHT",-inset,-y)
	head.total:SetText(total or"")
	head.total:ClearAllPoints()
	if rest then
		head.total:SetPoint("RIGHT",head.rest,"LEFT",-4,0)
	else
		head.total:SetPoint("TOPRIGHT",parent,"TOPRIGHT",-inset,-y)
	end
end

function A.buildRecapHead(parent)
	local head={total=text(parent,"number","RIGHT"),rest=text(parent,"body","RIGHT")}
	A.styleRole(head.total,"number","figureBad")
	A.styleRole(head.rest,"body","dim")
	return head
end

function A.buildRecapCard(f)
	local card=CreateFrame("Frame",nil,f)
	A.sunkenBox(card,"recapCardGround","recapCardEdge")
	card.label=text(card,"label")
	A.styleRole(card.label,"label","labelMuted")
	card.label:SetPoint("TOPLEFT",card,"TOPLEFT",CARD_PAD,-HEAD_Y)
	card.label:SetText("RECAP")
	card.head=A.buildRecapHead(card)
	card.more=text(card,"note")
	card.more:Hide()
	card.rows={}
	card:Hide()
	return card
end

function A.paintRecapCard(card,f,cols,two,right,y)
	card:ClearAllPoints()
	card:SetPoint("TOPRIGHT",f,"TOPRIGHT",-right,y)
	card:SetSize(two and 2*CARD_W or CARD_W,CARD_H)
	A.paintRecapHead(card.head,card,CARD_PAD,HEAD_Y-1,cols.total,cols.span)
	local amountW,ageW=A.hitSlots(card)
	local kept,room=#cols.hits,A.recapCardRoom()
	local holds=two and 2*room or room
	local fit=kept<=holds and kept or math.max(0,holds-1)
	local cut=kept-fit
	local perCol=(two and kept<=holds)and math.ceil(kept/2)or room
	local function slot(i)
		local x,at=0,i
		if i>perCol then
			x,at=CARD_W,i-perCol
		end
		return CARD_PAD+x,-(ROWS_Y+(at-1)*ROW_STEP)
	end
	local pool,drawn=card.rows,0
	for i=1,fit do
		local row=pool[i]
		if not row then
			local ok,built=pcall(A.buildHitRow,card)
			if not ok then
				A.drop("build:recap",built)
				break
			end
			row=built
			pool[i]=row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT",card,"TOPLEFT",slot(i))
		A.paintHitRow(row,cols.hits[i],CARD_W-2*CARD_PAD,cols.top,amountW,ageW)
		drawn=i
	end
	for i=drawn+1,#pool do
		pool[i]:Hide()
	end
	card.more:SetShown(cut>0)
	if cut>0 then
		local x,at=slot(fit+1)
		card.more:ClearAllPoints()
		card.more:SetPoint("TOPLEFT",card,"TOPLEFT",x,at-2)
		card.more:SetText(cut==1 and"1 older hit on hover"or("%d older hits on hover"):format(cut))
	end
	card:Show()
	return drawn,cut
end

local tip

local function buildTip()
	local f=CreateFrame("Frame","DeathHistoryRecapTooltip",UIParent)
	f:SetFrameStrata("TOOLTIP")
	f:SetClampedToScreen(true)
	A.sunkenBox(f,"recapTipGround","recapTipEdge")
	f.heading=text(f,"label")
	A.styleRole(f.heading,"label","labelMuted")
	f.heading:SetPoint("TOPLEFT",f,"TOPLEFT",TIP_PAD,-TIP_HEAD_Y)
	f.heading:SetText("RECAP")
	f.head=A.buildRecapHead(f)
	f.source=text(f,"heading")
	A.styleRole(f.source,"heading","text")
	f.source:SetPoint("TOPLEFT",f,"TOPLEFT",TIP_PAD,-TIP_NAME_Y)
	f.source:SetWidth(TIP_W-2*TIP_PAD)
	f.foot=text(f,"note")
	f.rows={}
	f:Hide()
	return f
end

local function tipFrame()
	if tip==nil and type(CreateFrame)=="function"then
		local ok,frame=pcall(buildTip)
		if ok then
			tip=frame
		else
			A.drop("build:recap",frame)
		end
	end
	return tip
end

local function fill(hover)
	local recap=hover.rec and A.recapTooltipRows(hover.rec)
	if not recap then
		return nil
	end
	A.paintRecapHead(tip.head,tip,TIP_PAD,TIP_HEAD_Y-1,recap.total,recap.of)
	tip.source:SetShown(recap.source~=nil)
	tip.source:SetText(recap.source or"")
	local top=recap.source and TIP_ROWS_Y or TIP_ROWS_BARE_Y
	local amountW,ageW=A.hitSlots(tip)
	for i,hit in ipairs(recap.hits)do
		local row=tip.rows[i]
		if not row then
			row=A.buildHitRow(tip)
			tip.rows[i]=row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT",tip,"TOPLEFT",TIP_PAD,-(top+(i-1)*ROW_STEP))
		A.paintHitRow(row,hit,TIP_W-2*TIP_PAD,recap.top,amountW,ageW,not recap.source and hit.source or nil)
	end
	for i=#recap.hits+1,#tip.rows do
		tip.rows[i]:Hide()
	end
	local height=top+#recap.hits*ROW_STEP
	tip.foot:SetText(recap.foot)
	tip.foot:ClearAllPoints()
	tip.foot:SetPoint("TOPLEFT",tip,"TOPLEFT",TIP_PAD,-(height+1))
	tip.owner=hover
	tip:ClearAllPoints()
	tip:SetPoint("BOTTOM",hover,"TOP",0,4)
	tip:SetSize(TIP_W,height+TIP_FOOT)
	tip:Show()
	return#recap.hits+1+(recap.source and 1 or 0)
end

A.recapTip={}

function A.recapTip.show(hover)
	if not tipFrame()then
		return nil,"unbuilt"
	end
	local n=fill(hover)
	return n,n==nil and"no-lines"or nil
end

function A.recapTip.shown(hover)
	return type(tip)=="table"and tip.owner==hover and tip:IsShown()and tip or nil
end

function A.recapTip.hide(hover)
	if tip and tip.owner==hover then
		tip:Hide()
		tip.owner=nil
	end
end

function A.recapTip.refresh(hover)
	if A.recapTip.shown(hover)and not(hover.rec and fill(hover))then
		A.recapTip.hide(hover)
	end
end
