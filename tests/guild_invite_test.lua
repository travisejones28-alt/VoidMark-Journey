-- Standalone mocked test for GuildInvite.lua
local NOWT=1800000000
time=function() return NOWT end
UnitName=function() return 'Voidmark','Soulreaver' end
local canInv=true
CanGuildInvite=function() return canInv end
local sent={}
C_GuildInfo={Invite=function(n) sent[#sent+1]=n end}
local who={
 {fullName='Salyanina Nadarr',fullGuildName='',level=33},
 {fullName='Bear Bareington',fullGuildName='Bear Blasters',level=34},
 {fullName='Voidmark Soulreaver',fullGuildName='',level=40},
 {fullName='Jay Judgement',fullGuildName='',level=30},
}
C_FriendList={GetNumWhoResults=function() return #who,#who end,GetWhoInfo=function(i) return who[i] end}
local msgs={};DEFAULT_CHAT_FRAME={AddMessage=function(_,m) msgs[#msgs+1]=m end}
local function obj() local o={_shown=true,_s={}} return setmetatable(o,{__index=function(t,k)
  if k=='SetScript' or k=='HookScript' then return function(s,n,f) s._s[n]=f end end
  if k=='SetText' then return function(s,v) s._text=v end end
  if k=='Show' then return function(s) s._shown=true end end
  if k=='Hide' then return function(s) s._shown=false end end
  if k=='IsShown' then return function(s) return s._shown end end
  if k=='Enable' then return function(s) s._en=true end end
  if k=='Disable' then return function(s) s._en=false end end
  return function() end end}) end
local evf
CreateFrame=function(kind,name) local f=obj(); if kind=='Frame' then evf=f end; if name then _G[name]=f end; return f end
local modify={}
Menu={ModifyMenu=function(tag,fn) modify[tag]=fn end}
dofile(arg and arg[1] or 'GuildInvite.lua')
local GI=VoidMarkJourneyGuildInvite
evf._s.OnEvent(evf,'PLAYER_LOGIN')
assert(modify.MENU_UNIT_FRIEND,'menu hooked')
assert(not GI.button,'no button before LFG window loads')
LFGWhoListFrame=obj()
evf._s.OnEvent(evf,'ADDON_LOADED')
local b=VoidMarkJourneyGuildInviteButton
assert(b and b._text=='Guild Invite (2)',tostring(b and b._text))
-- mass invite: skips guilded, self; one per click
b._s.OnClick(b); assert(sent[1]=='Salyanina Nadarr')
assert(b._text=='Guild Invite (1)')
b._s.OnClick(b); assert(sent[2]=='Jay Judgement')
assert(b._text=='Guild Invite (0)' and b._en==false)
b._s.OnClick(b); assert(#sent==2,'nothing left')
-- 7 days later they're eligible again
NOWT=NOWT+8*24*3600; GI.Refresh(); assert(b._text=='Guild Invite (2)')
-- right-click menu from LFG list, surname split by the menu
local items={}
local root={CreateDivider=function() end,CreateButton=function(_,t,fn) items[#items+1]={t=t,fn=fn} end}
modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington',which='FRIEND'})
assert(items[1] and items[1].t=='Guild Invite'); items[1].fn(); assert(sent[3]=='Bear Bareington',tostring(sent[3]))
-- chat name right-click: no entry
items={}; modify.MENU_UNIT_FRIEND(nil,root,{name='Bob',lineID=5,chatFrame={}}); assert(#items==0,'not from chat')
-- LFG window hidden: no entry
LFGWhoListFrame._shown=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
LFGWhoListFrame._shown=true
-- rank can't invite: no entry, button hidden
canInv=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
GI.Refresh(); assert(b._shown==false)
print('PASS guild invite')
