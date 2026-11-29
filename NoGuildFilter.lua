-- VoidMark Journey: "No guild" filter for the Looking For Group people list.
-- Turn it on with the button at the bottom of the list: players already in a
-- guild fade out, so the ones with no guild stand out. Right-click one ->
-- Copy Character Name (Blizzard's own menu), then /ginvite and paste.
-- Only fades rows; never changes Blizzard's list, data or menus, so nothing
-- gets blocked.
local NG = {}
_G.VoidMarkJourneyNoGuild = NG
if VoidMarkJourney then VoidMarkJourney.NoGuild = NG end

local FADED = 0.25
local THROTTLE = 0.2

function NG.On()
    VoidMarkJourneyDB = type(VoidMarkJourneyDB) == "table" and VoidMarkJourneyDB or {}
    return VoidMarkJourneyDB.noGuildFilter == true
end

function NG.Set(on)
    VoidMarkJourneyDB = type(VoidMarkJourneyDB) == "table" and VoidMarkJourneyDB or {}
    VoidMarkJourneyDB.noGuildFilter = on and true or nil
end

local function guildOf(row)
    local fs = row and row.GuildName
    local t = fs and fs.GetText and fs:GetText()
    if type(t) ~= "string" then return "" end
    return t
end

-- How many people in the current results have no guild.
function NG.Count()
    local n = 0
    if not (C_FriendList and C_FriendList.GetNumWhoResults) then return n end
    local ok, num = pcall(C_FriendList.GetNumWhoResults)
    if not ok or type(num) ~= "number" then return n end
    for i = 1, num do
        local ok2, info = pcall(C_FriendList.GetWhoInfo, i)
        if ok2 and type(info) == "table" and (info.fullGuildName == nil or info.fullGuildName == "") then n = n + 1 end
    end
    return n
end

-- Fade/unfade the rows on screen.
function NG.Apply()
    local box = LFGWhoListFrame and LFGWhoListFrame.ScrollBox
    if not box or not box.ForEachFrame then return end
    local on = NG.On()
    box:ForEachFrame(function(row)
        if on and guildOf(row) ~= "" then row:SetAlpha(FADED) else row:SetAlpha(1) end
    end)
end

local btn
function NG.Refresh()
    if not btn then return end
    if NG.On() then
        btn:SetText(("No guild: ON (%d)"):format(NG.Count()))
    else
        btn:SetText("No guild: OFF")
    end
    NG.Apply()
end

function NG.Toggle()
    NG.Set(not NG.On())
    NG.Refresh()
end

function NG.Attach()
    if btn or not LFGWhoListFrame or not CreateFrame then return end
    btn = CreateFrame("Button", "VoidMarkJourneyNoGuildButton", LFGWhoListFrame, "UIPanelButtonTemplate")
    btn:SetSize(140, 22)
    btn:SetPoint("BOTTOMLEFT", LFGWhoListFrame, "BOTTOMLEFT", 12, 8)
    btn:SetScript("OnClick", NG.Toggle)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("No guild filter")
        GameTooltip:AddLine("Fades players who are already in a guild.", 1, 1, 1, true)
        GameTooltip:AddLine("Right-click a bright one > Copy Character Name, then type /ginvite and paste (Ctrl+V).", 1, 1, 1, true)
        GameTooltip:AddLine("Narrow level searches (e.g. 20-24) find more than one wide search: the list stops at 50.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    -- Rows get reused while scrolling, so re-check what's on screen a few times a second
    -- while the list is open.
    local elapsed = 0
    btn:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + (dt or 0)
        if elapsed < THROTTLE then return end
        elapsed = 0
        if NG.On() then NG.Apply() end
    end)
    NG.button = btn
    NG.Refresh()
end

if CreateFrame then
    local f = CreateFrame("Frame")
    for _, ev in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "WHO_LIST_UPDATE" }) do f:RegisterEvent(ev) end
    f:SetScript("OnEvent", function()
        NG.Attach() -- LFG window loads on demand; attach once it exists
        NG.Refresh()
    end)
    NG.frame = f
end
