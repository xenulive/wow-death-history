-- DeathHistory 0.61.0
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

function A.roundUnits(value)
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then
		return nil
	end
	return math.floor(value+0.5)
end

function A.scaleStep(value)
	local number=tonumber(value)
	if number==nil or number~=number or number==math.huge or number==-math.huge then
		return nil
	end
	local least,most,step=A.windowScaleRange()
	local stepped=math.floor(number/step+0.5)*step
	return math.max(least,math.min(most,stepped))
end

function A.moveWindowScale(db)
	if type(db)~="table"or type(db.settings)~="table"or type(db.ui)~="table"then
		return nil
	end
	local settings=db.settings
	local held=settings.windowScale
	if held==nil then
		return nil
	end
	if type(held)~="number"or held~=held or held==math.huge or held==-math.huge then
		return"invalid"
	end
	settings.windowScale=nil
	if db.ui.windowScale~=nil then
		return"kept"
	end
	local _,_,_,default=A.windowScaleRange()
	local stepped=A.scaleStep(held)
	db.ui.windowScale=stepped~=default and stepped or nil
	return"moved"
end

function A.notifyWindowScaleSetting()
	A.journalRelayout("windowScale")
end
