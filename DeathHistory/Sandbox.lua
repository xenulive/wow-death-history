-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

function A.sandboxed()
	return A.sandbox~=nil
end

local function deepCopy(value)
	if type(value)~="table"then
		return value
	end
	local copy={}
	for key,inner in pairs(value)do
		copy[key]=deepCopy(inner)
	end
	return copy
end

local REPAINTS={
	{"index","dropKillerIndex"},
	{"toast","dropToast"},
	{"journal","journalReplaced"},
	{"map","redrawMap"},
	{"broker","brokerRefresh"},
	{"look","restoreLook"},
	{"palette","repaintPalette"},
}

function A.storeReplaced()
	for _,step in ipairs(REPAINTS)do
		local run=A[step[2]]
		if type(run)=="function"then
			local ran,err=pcall(run)
			if not ran then
				A.drop("replaced."..step[1],err)
			end
		end
	end
end

function A.startSandbox()
	local db=A.savedDB()
	if not db then
		return nil
	end
	local sandbox={
		schema=A.SCHEMA,deaths={},chars={},nextId=0,pruned=0,
		settings=type(db.settings)=="table"and deepCopy(db.settings)or nil,
		ui=type(db.ui)=="table"and deepCopy(db.ui)or nil,
	}
	A.sandbox=sandbox
	A.storeReplaced()
	return sandbox
end

function A.endSandbox(why)
	local was=A.sandbox~=nil
	A.sandbox=nil
	if was then
		A.trace("sandbox",{state="ended",reason=why},"data")
		A.storeReplaced()
	end
	return was
end
