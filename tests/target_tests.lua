-- Farm target box.
local J=VoidMarkJourney
local function eq(a,b,m) if a~=b then error((m or 'mismatch')..': expected '..tostring(b)..', got '..tostring(a),2) end end
local S=VoidMarkJourneyDB.settings
local box=VoidMarkJourneyTarget
assert(box,'target box built on login'); assert(not box:IsShown(),'hidden until asked')
assert(VoidMarkJourneyFrame.TargetButton,'Target button on window')
VoidMarkJourneyFrame.TargetButton:GetScript('OnClick')()
eq(S.targetShown,true); assert(box:IsShown(),'box shows')
assert(box.Label:GetText():find('click %+'),'empty hint')

-- Add current target with +.
local units={target={name='Rock Stalker'}}
local oldName=UnitName
UnitName=function(u) if units[u] then return units[u].name end return oldName(u) end
function UnitExists(u) return units[u]~=nil end
function UnitIsPlayer(u) return units[u] and units[u].player or false end
function UnitIsDead(u) return units[u] and units[u].dead or false end
box.Add:GetScript('OnClick')()
eq(S.targets[1],'Rock Stalker'); eq(box:GetAttribute('type'),'macro')
eq(box:GetAttribute('macrotext'),'/cleartarget [dead]\n/targetexact Rock Stalker')
box.Add:GetScript('OnClick')(); eq(#S.targets,1,'no duplicate')
-- Players are refused.
units.target={name='Gankmaster',player=true}; box.Add:GetScript('OnClick')(); eq(#S.targets,1,'player refused')

-- Added in combat: saved now, macro after combat.
COMBAT=true; J.Target.Add('Sand Skitterer')
eq(#S.targets,2); assert(not box:GetAttribute('macrotext'):find('Skitterer'),'macro locked in combat')
COMBAT=false; Emit('PLAYER_REGEN_ENABLED')
assert(box:GetAttribute('macrotext'):find('/targetexact Sand Skitterer',1,true),'macro updated after combat')

-- Nameplate alert: green + one sound, throttled; dead ones don't count.
local s0=sounds
units.nameplate1={name='Sand Skitterer'}
Emit('NAME_PLATE_UNIT_ADDED','nameplate1')
eq(sounds,s0+1,'sound on sight'); assert(box.Label:GetText():find('Sand Skitterer'),'shows found mob')
units.nameplate2={name='Sand Skitterer'}; Emit('NAME_PLATE_UNIT_ADDED','nameplate2'); eq(sounds,s0+1,'throttled')
units.nameplate1.dead=true; units.nameplate2.dead=true; Emit('UNIT_HEALTH','nameplate1')
assert(not box.Label:GetText():find('7cff7c'),'dead mob not shown as found')
S.targetSound=false; NOW=NOW+60; units.nameplate3={name='Rock Stalker'}; Emit('NAME_PLATE_UNIT_ADDED','nameplate3'); eq(sounds,s0+1,'sound off')
S.targetSound=nil
Emit('NAME_PLATE_UNIT_REMOVED','nameplate1')

-- Remove via x; limit of 6; macro stays under 255.
J.Target.Remove(1); eq(S.targets[1],'Sand Skitterer')
for i=1,8 do J.Target.Add('Very Long Mob Name Number '..i) end
eq(#S.targets,6,'capped at 6'); assert(#box:GetAttribute('macrotext')<=255,'macro fits')
J.Target.Clear(); eq(#S.targets,0); eq(box:GetAttribute('macrotext'),nil)

-- Slash toggle; can't toggle in combat.
SlashCmdList.VOIDMARKJOURNEY('target'); assert(not box:IsShown(),'slash hides')
COMBAT=true; SlashCmdList.VOIDMARKJOURNEY('target'); assert(not box:IsShown()); COMBAT=false
SlashCmdList.VOIDMARKJOURNEY('targetsound'); eq(S.targetSound,false); SlashCmdList.VOIDMARKJOURNEY('targetsound'); eq(S.targetSound,true)
UnitName=oldName
print('PASS: target box')
