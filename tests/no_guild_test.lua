-- Standalone mocked test for NoGuildFilter.lua (No guild window)
local NOWT=1800000000
time=function() return NOWT end
UnitName=function() return 'Voidmark','Soulreaver' end
ERR_GUILD_INVITE_S='You have invited %s to join your guild.'
local who={
 {fullName='Salyanina Nadarr',fullGuildName='',level=33,classStr='Shaman',filename='SHAMAN'},
 {fullName='Bear Bareington',fullGuildName='Bear Blasters',level=34},
 {fullName='Voidmark Soulreaver',fullGuildName='',level=60},
 {fullName='Jay Judgement',fullGuildName='',level=30,classStr='Paladin'},
}
C_FriendList={GetNumWhoResults=function() return #who,#who end,GetWhoInfo=function(i) return who[i] end}
local blocked=0
C_GuildInfo={Invite=function() blocked=blocked+1 end}
ChatFrameUtil={OpenChat=function() blocked=blocked+1 end}
local ctrl=false; IsControlKeyDown=function() return ctrl end
C_Timer={After=function(_,fn) fn() end}
local function obj() local o={_shown=true,_s={},_focus=false} return setmetatable(o,{__index=function(t,k)
  if k=='SetScript' then return function(s,n,f) s._s[n]=f end end
  if k=='SetText' then return function(s,v) s._text=v end end
  if k=='GetText' then return function(s) return s._text end end
  if k=='Show' then return function(s) local was=s._shown; s._shown=true; if not was and s._s.OnShow then s._s.OnShow(s) end end end
  if k=='Hide' then return function(s) local was=s._shown; s._shown=false; if was and s._s.OnHide then s._s.OnHide(s) end end end
  if k=='IsShown' then return function(s) return s._shown end end
  if k=='SetShown' then return function(s,v) s._shown=v and true or false end end
  if k=='SetFocus' then return function(s) s._focus=true; if s._s.OnEditFocusGained then s._s.OnEditFocusGained(s) end end end
  if k=='ClearFocus' then return function(s) if s._focus then s._focus=false; if s._s.OnEditFocusLost then s._s.OnEditFocusLost(s) end end end end
  if k=='HasFocus' then return function(s) return s._focus end end
  if k=='HighlightText' then return function(s,a,b) s._hl=(a==nil) end end
  if k=='SetTextColor' then return function(s,r,g,b) s._color={r,g,b} end end
  if k=='CreateFontString' then return function() return obj() end end
  if k=='GetPoint' then return function() return 'TOPLEFT',nil,'TOPRIGHT',80,-5 end end
  if k=='StartMoving' then return function() end end
  return function() end end}) end
local evf
CreateFrame=function(kind,name) local f=obj(); f._kind=kind; if kind=='Frame' and not evf then evf=f end; if name then _G[name]=f end; return f end
VoidMarkJourneyDB={}
dofile(arg and arg[1] or 'NoGuildFilter.lua')
local NG=VoidMarkJourneyNoGuild
evf._s.OnEvent(evf,'PLAYER_LOGIN'); assert(not NG.window,'waits for LFG window')
LFGWhoListFrame=obj()
evf._s.OnEvent(evf,'ADDON_LOADED')
local w,b=VoidMarkJourneyNoGuildWindow,VoidMarkJourneyNoGuildButton
assert(not w._shown,'closed by default'); assert(b._text=='No guild list >')
b._s.OnClick(b); assert(w._shown and VoidMarkJourneyDB.noGuildOpen==true,'opens, remembered')
assert(w.title._text=='No guild: 2',w.title._text)
local r1,r2,r3=NG.rows[1],NG.rows[2],NG.rows[3]
assert(r1.box._text=='Salyanina Nadarr' and r2.box._text=='Jay Judgement' and not r3._shown,'only no-guild, not me')
assert(r1.info._text=='33 Shaman')
-- click name -> /ginvite command selected
r1.box._s.OnMouseDown(r1.box)
assert(r1.box._text=='/ginvite Salyanina Nadarr' and r1.box._hl and r1.box._focus)
-- typing can't change it
r1.box._text='junk'; r1.box._s.OnTextChanged(r1.box,true); assert(r1.box._text=='/ginvite Salyanina Nadarr')
-- Ctrl+C -> marked copied, focus released so Enter opens chat
ctrl=true; r1.box._s.OnKeyDown(r1.box,'C'); ctrl=false
assert(NG.copied['Salyanina Nadarr'] and not r1.box._focus)
assert(r1.box._text=='Salyanina Nadarr' and r1.box._color[1]==0.5,'grey after copy')
-- game confirms -> drops off for 7 days
evf._s.OnEvent(evf,'CHAT_MSG_SYSTEM','You have invited Salyanina Nadarr to join your guild.')
assert(w.title._text=='No guild: 1' and r1.box._text=='Jay Judgement')
evf._s.OnEvent(evf,'CHAT_MSG_SYSTEM','Jay Judgement is already in a guild.'); assert(w.title._text=='No guild: 1')
NOWT=NOWT+8*24*3600; NG.Refresh(); assert(w.title._text=='No guild: 2','back after 7 days')
-- LFG window closes: stays remembered open; explicit close: remembered closed
LFGWhoListFrame._shown=false; w:Hide(); assert(VoidMarkJourneyDB.noGuildOpen==true)
LFGWhoListFrame._shown=true; w:Show(); w._s.OnHide(w); assert(VoidMarkJourneyDB.noGuildOpen==nil)
assert(blocked==0,'never invites or touches chat')
print('PASS no-guild window')
