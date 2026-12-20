-- DeathHistory 0.54.3
-- Author:  Xenu-Sentinels
-- Project: wow-death-history
--          https://github.com/xenulive/wow-death-history
-- License: MIT, see LICENSE
local _,A=...

local CUES={
	newBest={kit="UI_EPICLOOT_TOAST",setting="soundBest"},
	saved={kit="UI_BNET_TOAST",setting="soundSaved",label="Sound when a death is recorded"},
}
local ORDER={"newBest","saved"}

local THROTTLE_SECONDS=2

local playedAt={}
local playedFor={}

local SOUND_OFF_CVARS={"Sound_EnableAllSound","Sound_EnableSFX"}

function A.soundKinds()
	local out={}
	for i=1,#ORDER do
		out[i]=ORDER[i]
	end
	return out
end

function A.soundSetting(kind)
	local cue=CUES[kind]
	return cue and cue.setting or nil
end

function A.soundLabel(kind)
	local cue=CUES[kind]
	if cue==nil then
		return nil
	end
	local _,tip=A.settingText(cue.setting)
	return tip or cue.label
end

function A.soundEnabled(kind)
	local cue=CUES[kind]
	return cue~=nil and A.setting(cue.setting)==true
end

local function muted()
	if A.ask(InCinematic)==true then
		return true
	end
	local read=type(C_CVar)=="table"and C_CVar.GetCVar or nil
	for i=1,#SOUND_OFF_CVARS do
		if A.ask(read,SOUND_OFF_CVARS[i])=="0"then
			return true
		end
	end
	return false
end

function A.playCue(kind,once,force)
	local cue=CUES[kind]
	local now=A.ask(GetTime)
	local reason
	if cue==nil then
		reason="no-id"
	elseif not force and not A.soundEnabled(kind)then
		reason="off"
	elseif once~=nil and playedFor[kind]==once then
		reason="throttled"
	elseif type(now)=="number"and playedAt[kind]and now-playedAt[kind]<THROTTLE_SECONDS then
		reason="throttled"
	end

	local id=cue and reason==nil and type(SOUNDKIT)=="table"and rawget(SOUNDKIT,cue.kit)or nil
	if reason==nil and type(id)~="number"then
		reason="no-id"
	elseif reason==nil and muted()then
		reason="muted"
	elseif reason==nil then
		local willPlay=A.ask(PlaySound,id,"SFX")
		if willPlay==true then
			reason="none"
			playedAt[kind]=now
			if once~=nil then
				playedFor[kind]=once
			end
		else
			reason=willPlay==false and"muted"or"no-call"
		end
	end

	local played=reason=="none"
	A.trace("sound",{cue=tostring(kind),played=played,reason=reason},"data")
	return played,reason
end
