-- DeathHistory 0.53.2
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

A.HEAT_CELLS=64

local SIGMA=1.5
local KERNEL_REACH=3
local HEAT_FLOOR=0.08
local HEAT_ALPHA_LOW,HEAT_ALPHA_HIGH=0.2,0.7

local KERNEL={}
for drow=-KERNEL_REACH,KERNEL_REACH do
	for dcol=-KERNEL_REACH,KERNEL_REACH do
		KERNEL[#KERNEL+1]={dcol,drow,math.exp(-(dcol*dcol+drow*drow)/(2*SIGMA*SIGMA))}
	end
end

A.MAP_MARKERS={
	{value="dot",label="Dot",file=A.MARKER_TEXTURES.dot},
	{value="skull",label="Skull",file=A.MARKER_TEXTURES.skull},
	{value="grave",label="Gravestone",file=A.MARKER_TEXTURES.grave},
	{value="cross",label="Cross",file=A.MARKER_TEXTURES.cross},
}

A.MAP_MARKER_COLORS={
	{value="type",label="By death type"},
	{value="red",label="Red",paletteKey="markerRed"},
	{value="white",label="White",paletteKey="markerWhite"},
	{value="yellow",label="Yellow",paletteKey="markerYellow"},
	{value="green",label="Green",paletteKey="markerGreen"},
	{value="blue",label="Blue",paletteKey="markerBlue"},
	{value="purple",label="Purple",paletteKey="markerPurple"},
}

local function choice(list,v)
	for _,c in ipairs(list)do
		if c.value==v then
			return c
		end
	end
	return nil
end

function A.isMapMarker(v)
	return choice(A.MAP_MARKERS,v)~=nil
end

function A.isMapMarkerColor(v)
	return choice(A.MAP_MARKER_COLORS,v)~=nil
end

local MAX_DEPTH=12

local function stored(v)
	return type(v)=="number"and v or nil
end

local function position(rec)
	if type(rec)~="table"or(type(rec.why)=="table"and rec.why.x~=nil)then
		return nil
	end
	local mapID,x,y=stored(rec.mapID),stored(rec.x),stored(rec.y)
	if mapID and x and y then
		return mapID,x,y
	end
	return nil
end

local function placement(deathMap,shownMap)
	if deathMap==shownMap then
		return{0,1,0,1}
	end
	local map=C_Map
	if type(map)~="table"then
		return false
	end
	local id=deathMap
	for _=1,MAX_DEPTH do
		local parent=A.num(A.field((A.ask(map.GetMapInfo,id)),"parentMapID"))
		if not parent or parent==0 then
			return false
		end
		if parent==shownMap then
			local rect=map.GetMapRectOnMap
			if type(rect)~="function"then
				return false
			end
			local ok,minX,maxX,minY,maxY=pcall(rect,deathMap,shownMap)
			if not ok then
				return false
			end
			minX,maxX,minY,maxY=A.num(minX),A.num(maxX),A.num(minY),A.num(maxY)
			if not(minX and maxX and minY and maxY)or maxX-minX<=0 or maxY-minY<=0 then
				return false
			end
			return{minX,maxX-minX,minY,maxY-minY}
		end
		id=parent
	end
	return false
end

function A.mapDeaths(shownMap)
	local out={}
	local db=A.db()
	if type(shownMap)~="number"or not db or type(db.deaths)~="table"then
		return out
	end
	local placed={}
	for _,rec in ipairs(db.deaths)do
		local mapID,x,y=position(rec)
		if mapID then
			local p=placed[mapID]
			if p==nil then
				p=placement(mapID,shownMap)
				placed[mapID]=p
			end
			if p then
				out[#out+1]={rec=rec,x=p[1]+x*p[2],y=p[3]+y*p[4]}
			end
		end
	end
	return out
end

function A.busiestMap()
	local db=A.db()
	if not db or type(db.deaths)~="table"then
		return nil
	end
	local counts,best,most={},nil,0
	for _,rec in ipairs(db.deaths)do
		local mapID=position(rec)
		if mapID then
			local n=(counts[mapID]or 0)+1
			counts[mapID]=n
			if n>most or(n==most and mapID<best)then
				best,most=mapID,n
			end
		end
	end
	return best
end

local heldLayer,heldMarker

function A.holdMapLayer(layer,marker)
	heldLayer=layer
	heldMarker=layer and marker or nil
end

function A.mapLayers()
	if heldLayer then
		return heldLayer=="points"or heldLayer=="both",heldLayer=="heat"or heldLayer=="both"
	end
	return A.setting("mapPoints"),A.setting("mapHeatmap")
end

function A.mapMarker()
	local c=choice(A.MAP_MARKERS,heldMarker or A.setting("mapMarker"))or A.MAP_MARKERS[1]
	return c.file
end

function A.mapMarkerColor(rec)
	local c=choice(A.MAP_MARKER_COLORS,A.setting("mapMarkerColor"))
	if c and c.paletteKey then
		return A.color(c.paletteKey)
	end
	return A.typeColor(A.classify(rec))
end

local function cell(v)
	return math.max(0,math.min(A.HEAT_CELLS-1,math.floor(v*A.HEAT_CELLS)))
end

local function blend(a,b,f)
	local ar,ag,ab=A.color(a)
	local br,bg,bb=A.color(b)
	return ar+(br-ar)*f,ag+(bg-ag)*f,ab+(bb-ab)*f
end

function A.heatCells(drawn)
	local n=A.HEAT_CELLS
	local density,keys,busiest={},{},0
	for _,d in ipairs(drawn)do
		local col,row=cell(d.x),cell(d.y)
		for _,k in ipairs(KERNEL)do
			local c,r=col+k[1],row+k[2]
			if c>=0 and c<n and r>=0 and r<n then
				local key=r*n+c
				local v=density[key]
				if not v then
					keys[#keys+1]=key
					v=0
				end
				v=v+k[3]
				density[key]=v
				if v>busiest then
					busiest=v
				end
			end
		end
	end
	table.sort(keys)
	local out={}
	for _,key in ipairs(keys)do
		local t=density[key]/busiest
		if t>=HEAT_FLOOR then
			local r,g,b
			if t<=0.5 then
				r,g,b=blend("heatLow","heatMid",t/0.5)
			else
				r,g,b=blend("heatMid","heatHigh",(t-0.5)/0.5)
			end
			out[#out+1]={
				col=key%n,row=math.floor(key/n),t=t,r=r,g=g,b=b,
				alpha=HEAT_ALPHA_LOW+(HEAT_ALPHA_HIGH-HEAT_ALPHA_LOW)*t,
			}
		end
	end
	return out
end
