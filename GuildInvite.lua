-- VoidMark Journey: guild invites from the Looking For Group window.
--  * Right-click a player in the LFG people list -> "Guild Invite".
--  * "Guild Invite" button at the bottom of that list: each click invites the
--    next player in the results who has no guild and hasn't been invited by
--    you in the last 7 days. Search (e.g. 30-40), then click through the list.
-- One invite per click on purpose: it keeps you clear of spam/throttle limits.
-- Only shows when your guild rank is allowed to invite.
local GI = {}
_G.VoidMarkJourneyGuildInvite = GI
if VoidMarkJourney then VoidMarkJourney.GuildInvite = GI end

local REINVITE_AFTER = 7 * 24 * 3600

local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok then return nil end
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

local function say(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff9966ffJourney:|r " .. msg) end
end

-- Invited names, saved per account so you don't re-invite the same people.
function GI.Log()
    VoidMarkJourneyDB = type(VoidMarkJourneyDB) == "table" and VoidMarkJourneyDB or {}
    local db = VoidMarkJourneyDB
    db.guildInvited = type(db.guildInvited) == "table" and db.guildInvited or {}
    return db.guildInvited
end

function GI.CanInvite()
    if safe(CanGuildInvite) then return true end
    return false
end

function GI.RecentlyInvited(name)
    local t = GI.Log()[name]
    return type(t) == "number" and (time() - t) < REINVITE_AFTER
end

function GI.Invite(name)
    if type(name) ~= "string" or name == "" then return false end
    local ok
    if C_GuildInfo and C_GuildInfo.Invite then ok = pcall(C_GuildInfo.Invite, name)
    elseif GuildInvite then ok = pcall(GuildInvite, name) end
    if not ok then return false end
    GI.Log()[name] = time()
    say("guild invite sent to " .. name)
    return true
end

local function myName()
    local n, s = UnitName("player")
    if n and s and s ~= "" then return n .. " " .. s end
    return n
end

-- Current LFG/who results as plain tables.
function GI.Results()
    local list = {}
    if not (C_FriendList and C_FriendList.GetNumWhoResults) then return list end
    local n = safe(C_FriendList.GetNumWhoResults) or 0
    for i = 1, n do
        local info = safe(C_FriendList.GetWhoInfo, i)
        if type(info) == "table" and type(info.fullName) == "string" then list[#list + 1] = info end
    end
    return list
end

function GI.Eligible(info)
    if not info or not info.fullName then return false end
    if info.fullName == myName() then return false end
    if info.fullGuildName and info.fullGuildName ~= "" then return false end
    return not GI.RecentlyInvited(info.fullName)
end

function GI.Queue()
    local q = {}
    for _, info in ipairs(GI.Results()) do
        if GI.Eligible(info) then q[#q + 1] = info.fullName end
    end
    return q
end

function GI.InviteNext()
    if not GI.CanInvite() then say("your guild rank can't invite."); return nil end
    local q = GI.Queue()
    if #q == 0 then say("nobody left to invite in this search."); return nil end
    GI.Invite(q[1])
    return q[1]
end

-- The menu splits "First Surname" into name + surname; rebuild the full name,
-- matching against the who results so the right character gets the invite.
function GI.FullName(contextData)
    local name, surname = contextData and contextData.name, contextData and contextData.surname
    if type(name) ~= "string" then return nil end
    if type(surname) ~= "string" or surname == "" then return name end
    for _, info in ipairs(GI.Results()) do
        local f = info.fullName
        if f == name then return f end
        if f:sub(1, #name) == name and f:sub(-#surname) == surname then return f end
    end
    return name .. " " .. surname
end

-- Only the LFG people list opens this menu without a chat line/frame.
local function fromLFG(contextData)
    if type(contextData) ~= "table" then return false end
    if contextData.lineID or contextData.chatFrame or contextData.friendsList or contextData.unit then return false end
    return LFGWhoListFrame ~= nil and LFGWhoListFrame:IsShown() and true or false
end

function GI.AddToMenu(owner, rootDescription, contextData)
    if not fromLFG(contextData) or not GI.CanInvite() then return end
    local full = GI.FullName(contextData)
    if not full then return end
    rootDescription:CreateDivider()
    rootDescription:CreateButton("Guild Invite", function() GI.Invite(full); GI.Refresh() end)
end

-- "Guild Invite" button on the LFG people list.
local btn
function GI.Refresh()
    if not btn then return end
    if not GI.CanInvite() then btn:Hide(); return end
    btn:Show()
    local left = #GI.Queue()
    btn:SetText(("Guild Invite (%d)"):format(left))
    if left > 0 then btn:Enable() else btn:Disable() end
end

function GI.AttachButton()
    if btn or not LFGWhoListFrame or not CreateFrame then return end
    btn = CreateFrame("Button", "VoidMarkJourneyGuildInviteButton", LFGWhoListFrame, "UIPanelButtonTemplate")
    btn:SetSize(130, 22)
    btn:SetPoint("BOTTOMLEFT", LFGWhoListFrame, "BOTTOMLEFT", 12, 8)
    btn:SetScript("OnClick", function() GI.InviteNext(); GI.Refresh() end)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Guild Invite")
        local q = GI.Queue()
        GameTooltip:AddLine("Each click invites the next player here with no guild.", 1, 1, 1, true)
        GameTooltip:AddLine("Skips anyone you invited in the last 7 days.", 1, 1, 1, true)
        if q[1] then GameTooltip:AddLine("Next: " .. q[1], 0.6, 0.4, 1) end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    if LFGWhoListFrame.HookScript then LFGWhoListFrame:HookScript("OnShow", GI.Refresh) end
    GI.button = btn
    GI.Refresh()
end

local menuHooked
function GI.HookMenu()
    if menuHooked or not (Menu and Menu.ModifyMenu) then return end
    menuHooked = true
    Menu.ModifyMenu("MENU_UNIT_FRIEND", GI.AddToMenu)
end

if CreateFrame then
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:RegisterEvent("ADDON_LOADED")
    f:RegisterEvent("WHO_LIST_UPDATE")
    f:RegisterEvent("PLAYER_GUILD_UPDATE")
    f:SetScript("OnEvent", function(_, event)
        GI.HookMenu()
        GI.AttachButton() -- LFG window loads on demand; attach once it exists
        GI.Refresh()
    end)
    GI.frame = f
end
