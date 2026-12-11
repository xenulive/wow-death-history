-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

A.TYPED_MAX=40

local function now()
	return type(time)=="function"and A.num(time())or nil
end

function A.killerTypable(rec)
	local k=rec.killer
	return type(k)~="table"or k.from=="target"
end

function A.typedKiller(rec)
	local manual=rec.manual
	local name=type(manual)=="table"and manual.killer or nil
	if type(name)=="string"and A.killerTypable(rec)then
		return name
	end
	return nil
end

function A.typeKiller(id,name)
	local ok,why=A.writable()
	if not ok then
		return nil,why
	end
	if A.sandboxed()then
		return nil,"sandbox"
	end
	local rec=A.find(id)
	if not rec then
		return nil,"no-death"
	end
	if not A.killerTypable(rec)then
		return nil,"captured"
	end
	local typed=tostring(name or""):gsub("|",""):match("^%s*(.-)%s*$")
	if#typed>A.TYPED_MAX then
		return nil,"too-long"
	end
	local manual=type(rec.manual)=="table"and rec.manual or nil
	if typed==""and not(manual and manual.killer~=nil)then
		return nil,"empty"
	end
	manual=manual or{}
	manual.killer=typed~=""and typed or nil
	manual.edits=(A.num(manual.edits)or 0)+1
	local at=now()
	manual.firstAt=A.num(manual.firstAt)or at
	manual.lastAt=at
	rec.manual=manual
	A.trace("edit",{id=rec.id,op=typed~=""and"typed"or"cleared",len=#typed,edits=manual.edits},"data")
	return rec
end
