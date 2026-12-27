-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

function A.lossText()
	local lost,db=A.lossHeld(),A.savedDB()
	if not(lost and db)then
		return nil
	end
	local held=A.backupHeld()
	local back=held and("This character's backup holds %d deaths: type /dh restore to bring them back."):format(held.count)
		or"A copy of DeathHistory.lua taken outside the game is the only way back."
	local holds=type(db.deaths)=="table"and#db.deaths or 0
	if lost.why=="count"and lost.count then
		return("saved deaths are missing. This character last saw %d saved, and the saved file now holds %d, fewer than deletions account for. %s"):format(
			lost.count,holds,back)
	elseif lost.why=="other"then
		return("saved deaths are missing. The saved file was lost after this character last saw it, with death #%d%s, and another character has saved to a new one since. %s"):format(
			lost.seq,lost.count and(" and "..lost.count.." saved")or"",back)
	end
	return("saved deaths are missing. This character last saw death #%d%s, and the saved file now holds %d. %s"):format(
		lost.seq,lost.count and(" with "..lost.count.." saved")or"",holds,back)
end

local function dropCount()
	local n=0
	for _,d in pairs(A.drops)do
		n=n+(A.num(d.count)or 0)
	end
	return n
end

local function sizeLine()
	if not A.savedDB()then
		return nil
	end
	local ok,size=pcall(A.sizeAsSeen)
	if not ok then
		A.drop("login:size",size)
		return nil
	end
	local line=size and A.sizeNoticeLine(size)
	if not line then
		return nil
	end
	return line,A.sizeBand(size)=="loss"and"fault"or"standing"
end

local function charSizeLine()
	if type(A.charStore)~="table"then
		return nil
	end
	local ok,size=pcall(A.charFileSize)
	if not ok then
		A.drop("login:charSize",size)
		return nil
	end
	local line=A.charSizeNoticeLine(size)
	if not line then
		return nil
	end
	return line,A.sizeBand(size)=="loss"and"fault"or"standing"
end

function A.loginLines()
	local out={}
	local function add(text,register)
		out[#out+1]={text=text,register=register}
	end

	local size,sizeRegister=sizeLine()
	local charSize,charRegister=charSizeLine()

	local lost=A.lossText()
	if lost then
		add(lost,"fault")
	end
	if not A.savedDB()then
		add("nothing is saved: the saved file did not load","fault")
	end
	if A.held then
		add(A.refusedText(A.held),"fault")
	end
	if charRegister=="fault"and sizeRegister~="fault"then
		size,sizeRegister,charSize,charRegister=charSize,charRegister,size,sizeRegister
	end
	if size then
		add(size,sizeRegister)
	end
	if charSize then
		add(charSize,charRegister)
	end

	local refused=type(A.charStore)=="table"and A.charStore.backupRefused or nil
	if type(refused)=="table"then
		add(("the last logout wrote no backup: %s"):format(A.backupRefusal(refused.why)),"standing")
	end
	local drops=dropCount()
	if drops>0 then
		add(("%s counted this load: /dh drops lists them"):format(count(drops,"failure")),"standing")
	end

	if#out==0 and A.setting("loginLine")then
		add((A.version and(A.version.." ")or"").."loaded. /dh opens the journal","routine")
	end
	return out
end

function A.announceLogin()
	local lines=A.loginLines()
	for i=1,#lines do
		A.say(lines[i].text)
	end
	A.trace("login",{n=#lines,reason=lines[1]and lines[1].register or"none"},"data")
	return lines
end
