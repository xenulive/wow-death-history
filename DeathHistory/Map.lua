-- DeathHistory 0.40.4-rc.1
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

A.HEAT_CELLS=40
local HEAT_LOW,HEAT_HIGH=0.15,0.7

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

local heldLayer

function A.holdMapLayer(layer)
	heldLayer=layer
end

function A.mapLayers()
	if heldLayer then
		return heldLayer=="points",heldLayer=="heat"
	end
	return A.setting("mapPoints"),A.setting("mapHeatmap")
end

local function cell(v)
	return math.max(0,math.min(A.HEAT_CELLS-1,math.floor(v*A.HEAT_CELLS)))
end

function A.heatCells(drawn)
	local counts,keys,busiest={},{},0
	for _,d in ipairs(drawn)do
		local key=cell(d.y)*A.HEAT_CELLS+cell(d.x)
		if not counts[key]then
			keys[#keys+1]=key
		end
		counts[key]=(counts[key]or 0)+1
		busiest=math.max(busiest,counts[key])
	end
	table.sort(keys)
	local out={}
	for i,key in ipairs(keys)do
		local n=counts[key]
		local alpha=HEAT_HIGH
		if busiest>1 then
			alpha=HEAT_LOW+(HEAT_HIGH-HEAT_LOW)*(n-1)/(busiest-1)
		end
		out[i]={col=key%A.HEAT_CELLS,row=math.floor(key/A.HEAT_CELLS),count=n,alpha=alpha}
	end
	return out
end
