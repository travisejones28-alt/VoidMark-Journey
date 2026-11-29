-- Standalone mocked test for GuildInvite.lua (secure /ginvite button)
local NOWT=1800000000
time=function() return NOWT end
UnitName=function() return 'Voidmark','Soulreaver' end
local canInv,combat=true,false
CanGuildInvite=function() return canInv end
InCombatLockdown=function() return combat end
local direct=0
C_GuildInfo={Invite=function() direct=direct+1 end}
local who={
 {fullName='Salyanina Nadarr',fullGuildName='',level=33},
 {fullName='Bear Bareington',fullGuildName='Bear Blasters',level=34},
 {fullName='Voidmark Soulreaver',fullGuildName='',level=40},
 {fullName='Jay Judgement',fullGuildName='',level=30},
 {fullName='Romi Lousavi',fullGuildName='',level=30},
}
C_FriendList={GetNumWhoResults=function() return #who,#who end,GetWhoInfo=function(i) return who[i] end}
local msgs={};DEFAULT_CHAT_FRAME={AddMessage=function(_,m) msgs[#msgs+1]=m end}
local function obj() local o={_shown=true,_s={},_a={}} return setmetatable(o,{__index=function(t,k)
  if k=='SetScript' or k=='HookScript' then return function(s,n,f) s._s[n]=f end end
  if k=='SetText' then return function(s,v) s._text=v end end
  if k=='SetAttribute' then return function(s,a,v) assert(not combat,'SetAttribute in combat'); s._a[a]=v end end
  if k=='GetAttribute' then return function(s,a) return s._a[a] end end
  if k=='Show' then return function(s) s._shown=true end end
  if k=='Hide' then return function(s) s._shown=false end end
  if k=='IsShown' then return function(s) return s._shown end end
  if k=='Enable' then return function(s) s._en=true end end
  if k=='Disable' then return function(s) s._en=false end end
  return function() end end}) end
local evf,tmpl
CreateFrame=function(kind,name,parent,template) local f=obj(); if kind=='Frame' then evf=f end; if name then _G[name]=f; tmpl=template end; return f end
local modify={}
Menu={ModifyMenu=function(tag,fn) modify[tag]=fn end}
dofile(arg and arg[1] or 'GuildInvite.lua')
local GI=VoidMarkJourneyGuildInvite
local ran={}
-- a real click: the secure template runs the macrotext, then PostClick
local function click(b) if b._en==false then return end; if b._a.type=='macro' and b._a.macrotext~='' then ran[#ran+1]=b._a.macrotext end; b._s.PostClick(b,'LeftButton',false) end
evf._s.OnEvent(evf,'PLAYER_LOGIN')
assert(modify.MENU_UNIT_FRIEND,'menu hooked')
LFGWhoListFrame=obj()
evf._s.OnEvent(evf,'ADDON_LOADED')
local b=VoidMarkJourneyGuildInviteButton
assert(tmpl:find('SecureActionButtonTemplate',1,true),'secure button')
assert(b._a.useOnKeyDown==false)
assert(b._text=='Guild Invite (3)',tostring(b._text))
assert(b._a.macrotext=='/ginvite Salyanina Nadarr',b._a.macrotext)
click(b); assert(ran[1]=='/ginvite Salyanina Nadarr')
assert(b._text=='Guild Invite (2)' and b._a.macrotext=='/ginvite Jay Judgement')
click(b); click(b); assert(ran[3]=='/ginvite Romi Lousavi')
assert(b._text=='Guild Invite (0)' and b._en==false)
click(b); assert(#ran==3,'nothing left')
assert(direct==0,'never calls the protected API directly')
-- combat: no attribute changes until combat ends
NOWT=NOWT+8*24*3600; combat=true; GI.Refresh(); assert(b._text=='Guild Invite (0)')
combat=false; evf._s.OnEvent(evf,'PLAYER_REGEN_ENABLED'); assert(b._text=='Guild Invite (3)')
-- right-click: puts that player on the button; the click sends it
local items={}
local root={CreateDivider=function() end,CreateButton=function(_,t,fn) items[#items+1]={t=t,fn=fn} end}
modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington',which='FRIEND'})
assert(items[1] and items[1].t=='Guild Invite'); items[1].fn()
assert(b._text=='Invite Bear' and b._a.macrotext=='/ginvite Bear Bareington',b._a.macrotext)
click(b); assert(ran[4]=='/ginvite Bear Bareington')
assert(b._text=='Guild Invite (3)','back to the list')
-- chat name right-click: no entry; LFG hidden: no entry; rank can't invite: hidden
items={}; modify.MENU_UNIT_FRIEND(nil,root,{name='Bob',lineID=5,chatFrame={}}); assert(#items==0)
LFGWhoListFrame._shown=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
LFGWhoListFrame._shown=true
canInv=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
GI.Refresh(); assert(b._shown==false)
print('PASS guild invite (secure /ginvite)')
