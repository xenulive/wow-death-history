-- DeathHistory 0.39.2-rc.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local function count(n,noun)
	return("%d %s%s"):format(n,noun,n==1 and""or"s")
end

local function lostLine()
	local lost,db=A.lost,A.savedDB()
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
	local ok,size=pcall(A.storedSize,A.savedDB())
	if not ok then
		A.drop("login:size",size)
		return nil
	end
	local line=A.sizeNoticeLine(size)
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

	local lost=lostLine()
	if lost then
		add(lost,"fault")
	end
	if not A.savedDB()then
		add("nothing is saved: the saved file did not load","fault")
	end
	if A.newer then
		add(A.refusedText("newer-schema"),"fault")
	end
	if size then
		add(size,sizeRegister)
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
