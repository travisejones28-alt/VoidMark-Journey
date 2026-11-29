-- Standalone mocked test for GuildInvite.lua (chat-box /ginvite, confirm from game)
local NOWT=1800000000
time=function() return NOWT end
UnitName=function() return 'Voidmark','Soulreaver' end
local canInv=true
CanGuildInvite=function() return canInv end
local direct=0
C_GuildInfo={Invite=function() direct=direct+1 end}
ERR_GUILD_INVITE_S='You have invited %s to join your guild.'
local chat={}
ChatFrameUtil={OpenChat=function(t) chat[#chat+1]=t end}
local who={
 {fullName='Salyanina Nadarr',fullGuildName='',level=33},
 {fullName='Bear Bareington',fullGuildName='Bear Blasters',level=34},
 {fullName='Voidmark Soulreaver',fullGuildName='',level=40},
 {fullName='Jay Judgement',fullGuildName='',level=30},
 {fullName='Romi Lousavi',fullGuildName='',level=30},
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
local evf,tmpl
CreateFrame=function(kind,name,parent,template) local f=obj(); if kind=='Frame' then evf=f end; if name then _G[name]=f; tmpl=template end; return f end
local modify={}
Menu={ModifyMenu=function(tag,fn) modify[tag]=fn end}
VoidMarkJourneyDB={guildInvited={['Salyanina Nadarr']=NOWT}} -- bogus log from 0.1.13 is ignored
dofile(arg and arg[1] or 'GuildInvite.lua')
local GI=VoidMarkJourneyGuildInvite
local function sys(m) evf._s.OnEvent(evf,'CHAT_MSG_SYSTEM',m) end
evf._s.OnEvent(evf,'PLAYER_LOGIN')
LFGWhoListFrame=obj()
evf._s.OnEvent(evf,'ADDON_LOADED')
local b=VoidMarkJourneyGuildInviteButton
assert(not tmpl:find('Secure',1,true),'plain button')
assert(b._text=='Guild Invite (3)',tostring(b._text))
-- click: chat box gets the command; nothing counted until the game confirms
b._s.OnClick(b); assert(chat[1]=='/ginvite Salyanina Nadarr',chat[1])
assert(b._text=='Guild Invite (3)','not counted before confirm')
b._s.OnClick(b); assert(chat[2]=='/ginvite Salyanina Nadarr','same player until sent')
sys('You have invited Salyanina Nadarr to join your guild.')
assert(b._text=='Guild Invite (2)')
b._s.OnClick(b); assert(chat[3]=='/ginvite Jay Judgement')
sys('Jay Judgement is already in a guild.'); assert(b._text=='Guild Invite (2)','other system msgs ignored')
sys('You have invited Jay Judgement to join your guild.')
b._s.OnClick(b); sys('You have invited Romi Lousavi to join your guild.')
assert(b._text=='Guild Invite (0)' and b._en==false)
assert(direct==0,'never calls the blocked API')
-- right-click: puts player on button and in chat box
NOWT=NOWT+8*24*3600; GI.Refresh(); assert(b._text=='Guild Invite (3)')
local items={}
local root={CreateDivider=function() end,CreateButton=function(_,t,fn) items[#items+1]={t=t,fn=fn} end}
modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington',which='FRIEND'})
assert(items[1] and items[1].t=='Guild Invite'); items[1].fn()
assert(chat[#chat]=='/ginvite Bear Bareington' and b._text=='Invite Bear')
sys('You have invited Bear Bareington to join your guild.'); assert(b._text=='Guild Invite (3)')
-- chat name / LFG hidden / no rank
items={}; modify.MENU_UNIT_FRIEND(nil,root,{name='Bob',lineID=5,chatFrame={}}); assert(#items==0)
LFGWhoListFrame._shown=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
LFGWhoListFrame._shown=true
canInv=false; modify.MENU_UNIT_FRIEND(nil,root,{name='Bear',surname='Bareington'}); assert(#items==0)
GI.Refresh(); assert(b._shown==false)
print('PASS guild invite (chat box /ginvite + game confirm)')
