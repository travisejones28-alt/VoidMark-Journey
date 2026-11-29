-- Standalone mocked test for NoGuildFilter.lua
local who={{fullName='A One',fullGuildName=''},{fullName='B Two',fullGuildName='Bear Blasters'},{fullName='C Three',fullGuildName=''}}
C_FriendList={GetNumWhoResults=function() return #who,#who end,GetWhoInfo=function(i) return who[i] end}
local blizzardCalls=0
C_GuildInfo={Invite=function() blizzardCalls=blizzardCalls+1 end}
local function fs(t) return {GetText=function() return t end} end
local function obj() local o={_s={},_alpha=1} return setmetatable(o,{__index=function(t,k)
  if k=='SetScript' then return function(s,n,f) s._s[n]=f end end
  if k=='SetText' then return function(s,v) s._text=v end end
  if k=='SetAlpha' then return function(s,a) s._alpha=a end end
  return function() end end}) end
local rows={obj(),obj(),obj()}
rows[1].GuildName=fs(''); rows[2].GuildName=fs('Bear Blasters'); rows[3].GuildName=fs(nil)
local evf
CreateFrame=function(kind,name) local f=obj(); if kind=='Frame' then evf=f end; if name then _G[name]=f end; return f end
VoidMarkJourneyDB={}
dofile(arg and arg[1] or 'NoGuildFilter.lua')
local NG=VoidMarkJourneyNoGuild
evf._s.OnEvent(evf,'PLAYER_LOGIN'); assert(not NG.button,'waits for LFG window')
LFGWhoListFrame={ScrollBox={ForEachFrame=function(_,fn) for _,r in ipairs(rows) do fn(r) end end}}
evf._s.OnEvent(evf,'ADDON_LOADED')
local b=VoidMarkJourneyNoGuildButton
assert(b._text=='No guild: OFF' and rows[2]._alpha==1,'off by default')
b._s.OnClick(b)
assert(b._text=='No guild: ON (2)',b._text)
assert(rows[1]._alpha==1 and rows[2]._alpha==0.25 and rows[3]._alpha==1,'guilded row faded')
assert(VoidMarkJourneyDB.noGuildFilter==true,'saved')
-- scrolling reuses a row for a guilded player -> faded on next tick
rows[1].GuildName=fs('Chilles Army'); b._s.OnUpdate(b,0.3); assert(rows[1]._alpha==0.25)
b._s.OnClick(b); assert(b._text=='No guild: OFF' and rows[1]._alpha==1 and rows[2]._alpha==1,'off restores rows')
assert(blizzardCalls==0)
print('PASS no-guild filter')
