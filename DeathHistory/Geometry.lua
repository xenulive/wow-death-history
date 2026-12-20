-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local KINDS={
	journal={width=760,height=710,floorW=632,floorH=700},
}

local frames={}

local queued={}

local typedSize={}

function A.roundUnits(value)
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then
		return nil
	end
	return math.floor(value+0.5)
end

local SCALE_MIN,SCALE_MAX,SCALE_STEP,SCALE_DEFAULT=70,150,5,100

function A.scaleStep(value)
	local number=tonumber(value)
	if number==nil or number~=number or number==math.huge or number==-math.huge then
		return nil
	end
	local stepped=math.floor(number/SCALE_STEP+0.5)*SCALE_STEP
	return math.max(SCALE_MIN,math.min(SCALE_MAX,stepped))
end

function A.windowScale()
	return A.scaleStep(A.setting("windowScale"))or SCALE_DEFAULT
end

function A.windowScaleRange()
	return SCALE_MIN,SCALE_MAX,SCALE_STEP,SCALE_DEFAULT
end

local function screenSize()
	local factor=A.windowScale()/100
	local width,height
	if type(GetScreenWidth)=="function"then
		local ok,value=pcall(GetScreenWidth)
		if ok and type(value)=="number"and value>0 then
			width=value/factor
		end
	end
	if type(GetScreenHeight)=="function"then
		local ok,value=pcall(GetScreenHeight)
		if ok and type(value)=="number"and value>0 then
			height=value/factor
		end
	end
	return width,height
end

function A.stopDrag(frame)
	pcall(frame.StopMovingOrSizing,frame)
	pcall(frame.SetUserPlaced,frame,false)
end

function A.windowFloor(kind)
	local spec=KINDS[kind]
	if not spec then
		return nil
	end
	return spec.floorW,spec.floorH
end

function A.authoredGeometry(kind)
	local spec=KINDS[kind]
	if not spec then
		return nil
	end
	return spec.width,spec.height
end

local function fit(value,floor,ceiling)
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then
		value=floor
	end
	if type(ceiling)=="number"and value>ceiling then
		value=ceiling
	end
	if value<floor then
		value=floor
	end
	return value
end

function A.clampGeometry(kind,geometry)
	local floorW,floorH=A.windowFloor(kind)
	if type(floorW)~="number"then
		return nil
	end
	if type(geometry)~="table"then
		return nil
	end
	local screenW,screenH=screenSize()
	return{
		width=fit(geometry.width,floorW,screenW),
		height=fit(geometry.height,floorH,screenH),
	}
end

local function boundResize(frame,kind)
	local floorW,floorH=A.windowFloor(kind)
	if type(floorW)~="number"then
		return false
	end
	local screenW,screenH=screenSize()
	if type(screenW)=="number"and screenW<floorW then
		screenW=floorW
	end
	if type(screenH)=="number"and screenH<floorH then
		screenH=floorH
	end
	local ok=pcall(frame.SetResizable,frame,true)
	if ok then
		pcall(frame.SetResizeBounds,frame,floorW,floorH,screenW,screenH)
	end
	return ok
end

local function store(create)
	local db=A.savedDB()
	if not db then
		return nil
	end
	if create then
		db.ui=type(db.ui)=="table"and db.ui or{}
		db.ui.geometry=type(db.ui.geometry)=="table"and db.ui.geometry or{}
	end
	return type(db.ui)=="table"and type(db.ui.geometry)=="table"and db.ui.geometry or nil
end

function A.storedGeometry(kind)
	if not KINDS[kind]then
		return nil
	end
	local held=store(false)
	local entry=held and held[kind]
	if type(entry)~="table"then
		return nil
	end
	local width,height=A.roundUnits(entry.width),A.roundUnits(entry.height)
	if width==nil or height==nil then
		return nil
	end
	return{width=width,height=height}
end

local function isAuthored(kind,geometry)
	local width,height=A.authoredGeometry(kind)
	return math.abs(geometry.width-width)<=1 and math.abs(geometry.height-height)<=1
end

function A.setStoredGeometry(kind,geometry)
	if not KINDS[kind]or not A.writable()then
		return"refused"
	end
	if geometry==nil or isAuthored(kind,geometry)then
		local held=store(false)
		if held then
			held[kind]=nil
			if next(held)==nil then
				A.savedDB().ui.geometry=nil
			end
		end
		return"cleared"
	end
	local width,height=A.roundUnits(geometry.width),A.roundUnits(geometry.height)
	local held=store(true)
	if not(held and width and height)then
		return"refused"
	end
	held[kind]={width=width,height=height}
	return"stored"
end

function A.frameGeometry(frame)
	if type(frame)~="table"then
		return nil
	end
	local okW,width=pcall(frame.GetWidth,frame)
	local okH,height=pcall(frame.GetHeight,frame)
	if not okW or not okH or type(width)~="number"or type(height)~="number"then
		return nil
	end
	return{width=width,height=height}
end

local function place(frame,geometry)
	return pcall(frame.SetSize,frame,geometry.width,geometry.height)
end

function A.applyWindowScale(kind)
	local frame=frames[kind]
	if not frame then
		return nil
	end
	local scale=A.windowScale()
	local ok,err=pcall(frame.SetScale,frame,scale/100)
	if not ok then
		A.drop("scale:window",err)
		return nil
	end
	return scale
end

function A.applyStoredGeometry(kind)
	local frame=frames[kind]
	if not frame then
		return nil
	end
	A.applyWindowScale(kind)
	local want=typedSize[kind]and A.frameGeometry(frame)or A.storedGeometry(kind)
	if not want then
		local width,height=A.authoredGeometry(kind)
		want={width=width,height=height}
	end
	local clamped=A.clampGeometry(kind,want)
	if not clamped then
		return nil
	end
	boundResize(frame,kind)
	if not place(frame,clamped)then
		return nil
	end
	return clamped
end

function A.sizeWindow(kind,width,height)
	local frame=frames[kind]
	local clamped=frame and A.clampGeometry(kind,{width=width,height=height})
	if not(clamped and place(frame,clamped))then
		return nil
	end
	typedSize[kind]=true
	return clamped
end

function A.dropTypedSize(kind)
	typedSize[kind]=nil
	return A.applyStoredGeometry(kind)
end

function A.resetWindowSize(kind)
	local state=A.setStoredGeometry(kind,nil)
	local width,height=A.authoredGeometry(kind)
	return A.sizeWindow(kind,width,height),state
end

local function leftButtonUp()
	if type(IsMouseButtonDown)~="function"then
		return false
	end
	local read,down=pcall(IsMouseButtonDown,"LeftButton")
	return read and down==false
end

function A.seatGripPoint(grip)
	local window=grip and grip.window
	if not window then
		return false
	end
	local inset=A.metric("gripInset")
	grip:ClearAllPoints()
	grip:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-inset,inset)
	return true
end

function A.attachResize(frame,kind,onResize,rowsFor)
	if not(KINDS[kind]and type(frame)=="table")then
		return false
	end
	frames[kind]=frame
	if not boundResize(frame,kind)then
		return false
	end

	local pressed=false

	local function fireRepaint()
		queued[kind]=nil
		if onResize then
			local ok,err=pcall(onResize)
			if not ok then
				A.drop("paint:resize",err)
			end
		end
	end

	local function queueRepaint()
		if queued[kind]then
			return
		end
		queued[kind]=true
		local after=C_Timer and C_Timer.After
		if type(after)~="function"or not pcall(after,0,fireRepaint)then
			fireRepaint()
		end
	end

	frame:SetScript("OnSizeChanged",function()
		if pressed and leftButtonUp()then
			pressed=false
		end
		if not pressed then
			queueRepaint()
		end
	end)

	local function released()
		pressed=false
		typedSize[kind]=nil
		local geometry=A.frameGeometry(frame)
		local state=geometry and A.setStoredGeometry(kind,geometry)or"refused"
		local height=geometry and A.roundUnits(geometry.height)
		A.trace("resize",{
			source="grip",
			width=geometry and A.roundUnits(geometry.width),
			height=height,
			rows=height and rowsFor and rowsFor(height)or nil,
			state=state,
			reason=not geometry and"unread"or nil,
		},"data")
		queueRepaint()
	end
	local function pressedDown()
		pressed=true
	end
	local built,grip=pcall(A.grip,frame,released,pressedDown)
	if built and grip then
		frame.grip=grip
		A.seatGripPoint(grip)
	else
		A.drop("build:grip",grip)
	end

	A.applyStoredGeometry(kind)
	return true
end
