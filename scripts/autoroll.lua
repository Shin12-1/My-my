-- Auto Roll + Auto Buy + Auto Buy Missing Index | PlaceId 93036951839201 | GameId 10770544343
if getgenv().ROLL_UNLOAD then pcall(getgenv().ROLL_UNLOAD) end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer

---------------------------------------------------------------- CONFIG
local Config = {
    RollDelay  = 0.02, -- seconds between rolls
    ResultWait = 0.6,  -- max seconds to wait for the 3 slots to refresh after a roll
    BuyWait    = 0.5,  -- max seconds to wait for the UnitBought confirmation
    SlotRange  = 60,   -- only slots within this many studs of you (stand at the Summon Gate)
    IndexEvery = 8,    -- re-read the Index UI every N rolls (Auto Buy Missing)
}

local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Secret", "Godly" }
local MUTATIONS = { "None", "Gold", "Diamond", "Godspeed", "Raijin", "Hollow", "Apostle", "Cursed", "Honored" }

---------------------------------------------------------------- STATE
local State = {
    autoRoll = false, autoBuy = false, autoMissing = false, requireBoth = false,
    rarities = {}, mutations = {},
    rolls = 0, hits = 0, bought = 0, last = "-", lastBought = "-", status = "Idle",
}
local alive = true
local conns = {}
local toggles = {}
local Remotes = RS:WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Remotes")
local RollRemote = Remotes:WaitForChild("Roll")

local rarityLookup, mutationLookup = {}, {}
for _, r in ipairs(RARITIES) do rarityLookup[r:lower()] = r end
rarityLookup["limited"] = "Limited"
for _, m in ipairs(MUTATIONS) do mutationLookup[m:lower()] = m end
mutationLookup["normal"] = "None"

local function norm(s) return (tostring(s):lower():gsub("[^%w]", "")) end
local function hasAny(set) return next(set) ~= nil end

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Auto Roll", Text = text, Duration = 4 })
    end)
end

---------------------------------------------------------------- UnitBought (confirmation + owned tracking)
local ownedSession = {}
local boughtTick = 0
task.spawn(function()
    local ub = Remotes:WaitForChild("UnitBought", 10)
    if not ub then return end
    table.insert(conns, ub.OnClientEvent:Connect(function(name, mutation)
        State.bought += 1
        boughtTick = tick()
        ownedSession[norm(name)] = true
        State.lastBought = tostring(name) .. " / " .. ((mutation == "Normal" or mutation == nil) and "Normal" or tostring(mutation))
    end))
end)

---------------------------------------------------------------- SLOT READING (the 3 slots with the E "Buy" prompt)
local prompts = {}
local function track(d) if d:IsA("ProximityPrompt") then prompts[d] = true end end
for _, d in ipairs(workspace:GetDescendants()) do track(d) end
table.insert(conns, workspace.DescendantAdded:Connect(track))
table.insert(conns, workspace.DescendantRemoving:Connect(function(d) prompts[d] = nil end))

local function posOf(inst)
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then return inst:GetPivot().Position end
end

local function slotRoot(prompt, buyList)
    local best = prompt.Parent
    local cur = best
    for _ = 1, 6 do
        local up = cur.Parent
        if not up or up == workspace then break end
        local n = 0
        for _, q in ipairs(buyList) do if q:IsDescendantOf(up) then n += 1 end end
        if n > 1 then break end -- reached something that holds several slots
        best, cur = up, up
    end
    return best
end

local function readSlot(prompt, buyList)
    local root = slotRoot(prompt, buyList)
    local slot = { prompt = prompt, names = {}, rarity = nil, mutation = "None", dps = nil }
    local label
    for _, d in ipairs(root:GetDescendants()) do
        if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
            local t = d.Text:gsub("<[^>]->", ""):gsub("^%s+", ""):gsub("%s+$", "")
            local l = t:lower()
            if t ~= "" then
                if rarityLookup[l] then slot.rarity = slot.rarity or rarityLookup[l]
                elseif mutationLookup[l] then slot.mutation = mutationLookup[l]
                elseif l:sub(1, 3) == "dps" then slot.dps = t
                elseif t:sub(1, 1) == "$" then slot.price = t
                else label = label or t end
            end
        end
    end
    if label then table.insert(slot.names, label) end
    if prompt.ObjectText ~= "" then table.insert(slot.names, prompt.ObjectText) end
    slot.name = prompt.ObjectText ~= "" and prompt.ObjectText or label or "?"
    slot.rarity = slot.rarity or "Unknown"
    return slot
end

local function getSlots()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return {}, "" end
    local list = {}
    for p in pairs(prompts) do
        if p.Parent and p.Enabled and p.ActionText:lower() == "buy" then
            local pos = posOf(p.Parent)
            if pos and (pos - hrp.Position).Magnitude <= Config.SlotRange then
                table.insert(list, p)
            end
        end
    end
    table.sort(list, function(a, b)
        local pa, pb = posOf(a.Parent), posOf(b.Parent)
        return pa.X < pb.X
    end)
    local slots, sig = {}, {}
    for _, p in ipairs(list) do
        local s = readSlot(p, list)
        table.insert(slots, s)
        table.insert(sig, s.name .. "|" .. s.mutation .. "|" .. s.rarity)
    end
    return slots, table.concat(sig, ";")
end

local function slotText(s)
    return s.name .. " (" .. (s.mutation == "None" and "Normal" or s.mutation) .. " " .. s.rarity .. ")"
end

---------------------------------------------------------------- MATCHING
local function matches(s)
    local rOn, mOn = hasAny(State.rarities), hasAny(State.mutations)
    if not rOn and not mOn then return false end
    local rHit = rOn and State.rarities[s.rarity] or false
    local mHit = mOn and State.mutations[s.mutation] or false
    if State.requireBoth and rOn and mOn then return rHit and mHit end
    return rHit or mHit
end

---------------------------------------------------------------- INDEX (Auto Buy Missing)
-- Reads the Index window: a unit shown as a black silhouette = not indexed yet.
-- Open the Index once so its entries exist. A slot is only bought when a locked entry with its name is found.
local Index = { missing = {}, found = false }

local function refreshIndex()
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    local root
    for _, g in ipairs(pg:GetChildren()) do
        if g:IsA("ScreenGui") and g.Name:lower():find("index") then root = g break end
    end
    if not root then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiObject") and d.Name:lower() == "index" then root = d break end
        end
    end
    if not root then Index.found = false return end

    local missing, count = {}, 0
    for _, d in ipairs(root:GetDescendants()) do
        if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.ImageColor3 == Color3.new(0, 0, 0) then
            local entry = d.Parent
            if entry and entry ~= root then
                count += 1
                missing[norm(entry.Name)] = true
                for _, c in ipairs(entry:GetDescendants()) do
                    if c:IsA("TextLabel") and c.Text ~= "" then missing[norm(c.Text)] = true end
                end
            end
        end
    end
    Index.missing, Index.found = missing, count > 0
end

local function isMissing(s)
    for _, n in ipairs(s.names) do
        if ownedSession[norm(n)] then return false end
    end
    for _, n in ipairs(s.names) do
        if Index.missing[norm(n)] then return true end
    end
    return false
end

---------------------------------------------------------------- BUY
local warnedPrompt = false
local function buySlot(s)
    local p = s.prompt
    if not p or not p.Parent then return end
    pcall(function() p.HoldDuration = 0 end)
    if fireproximityprompt then
        local before = boughtTick
        pcall(fireproximityprompt, p)
        local t0 = tick()
        while alive and boughtTick == before and tick() - t0 < Config.BuyWait do task.wait() end
    elseif not warnedPrompt then
        warnedPrompt = true
        notify("Your executor has no fireproximityprompt, buying is not possible")
    end
end

---------------------------------------------------------------- LOOP
local function stopAll(reason)
    State.autoRoll, State.autoBuy, State.autoMissing = false, false, false
    State.status = reason or "Idle"
    for _, t in pairs(toggles) do
        if t and t.Set then pcall(t.Set, t, false) end
    end
end

local function running() return State.autoRoll or State.autoBuy or State.autoMissing end

local lastSig, round = "", 0
task.spawn(function()
    while alive do
        if running() then
            if State.autoRoll and not (hasAny(State.rarities) or hasAny(State.mutations)) then
                stopAll("Pick a target first"); notify("Select at least one rarity or mutation")
            elseif State.autoBuy and not State.autoMissing and not (hasAny(State.rarities) or hasAny(State.mutations)) then
                stopAll("Pick a target first"); notify("Select at least one rarity or mutation")
            else
                State.status = State.autoRoll and "Auto Roll running" or "Auto Buy running"
                round += 1
                if State.autoMissing and (round == 1 or round % Config.IndexEvery == 0) then refreshIndex() end

                local prevSig = lastSig
                pcall(function() RollRemote:FireServer() end)
                State.rolls += 1

                -- wait for the 3 slots to show the new roll
                local slots, sig = {}, ""
                local t0 = tick()
                repeat
                    task.wait(0.03)
                    slots, sig = getSlots()
                until not alive or (#slots > 0 and sig ~= prevSig) or tick() - t0 > Config.ResultWait
                lastSig = sig

                if #slots > 0 then
                    local parts = {}
                    for _, s in ipairs(slots) do table.insert(parts, slotText(s)) end
                    State.last = table.concat(parts, " | ")

                    for _, s in ipairs(slots) do
                        if not alive then break end
                        local hit = matches(s)
                        if State.autoRoll then
                            if hit then
                                State.hits += 1
                                stopAll("Found " .. slotText(s)); notify("Found " .. slotText(s))
                                break
                            end
                        else
                            local want = (State.autoBuy and hit) or (State.autoMissing and isMissing(s))
                            if want then
                                State.hits += 1
                                buySlot(s)
                            end
                        end
                    end
                end
                task.wait(Config.RollDelay)
            end
        else
            task.wait(0.2)
        end
    end
end)

---------------------------------------------------------------- UI (igkii lib)
local fetch = getgenv().IGKII_FETCH or function(p)
    return game:HttpGet("https://igkii.kiantejero.workers.dev/scripts/" .. p)
end
local Library = loadstring(fetch("igkii_lib.lua"))()
local Window = Library.Window({ Title = "Auto Roll" })

local misc
local features = Library.MiscFeatures(function() return misc end)
table.insert(features, { Name = "Auto Roll", Get = function() return State.autoRoll end })
table.insert(features, { Name = "Auto Buy", Get = function() return State.autoBuy end })
table.insert(features, { Name = "Auto Buy Missing Index", Get = function() return State.autoMissing end })

Window:BuildHome(features, {
    { Title = "Rolls",  Get = function() return tostring(State.rolls) end },
    { Title = "Bought", Get = function() return tostring(State.bought) end },
    { Title = "Last bought", Get = function() return State.lastBought end },
    { Title = "Status", Get = function() return State.status end },
}, { Tier = "Free" })

local function normalize(v)
    local set = {}
    if type(v) == "string" then set[v] = true
    elseif type(v) == "table" then
        for k, val in pairs(v) do
            if type(k) == "number" and type(val) == "string" then set[val] = true
            elseif type(k) == "string" and val then set[k] = true end
        end
    end
    return set
end

local function MultiSelect(tab, name, desc, options, target)
    local ok = pcall(function()
        tab:Dropdown({
            Name = name, Desc = desc, Options = options,
            Multi = true, MultiSelect = true, Default = {},
            Callback = function(v)
                for k in pairs(target) do target[k] = nil end
                for k in pairs(normalize(v)) do target[k] = true end
            end,
        })
    end)
    if not ok then
        tab:Section(name)
        for _, o in ipairs(options) do
            tab:Toggle({ Name = o, Default = false, Callback = function(v) target[o] = v or nil end })
        end
    end
end

local function off(key) local t = toggles[key]; if t and t.Set then pcall(t.Set, t, false) end end

local tab = Window:Tab({ Name = "Roll", Icon = "dice", PageTitle = "Auto Roll", Desc = "Target rarities and mutations" })

tab:Section("Targets")
MultiSelect(tab, "Target Rarities", "Used by Auto Roll and Auto Buy", RARITIES, State.rarities)
MultiSelect(tab, "Target Mutations", "None = Normal mutation", MUTATIONS, State.mutations)
tab:Toggle({
    Name = "Require both", Desc = "Rarity AND mutation must match (off = either one, like the game)",
    Default = false, Callback = function(v) State.requireBoth = v end,
})

tab:Section("Auto Roll")
toggles.roll = tab:Toggle({
    Name = "Auto Roll", Desc = "Rolls until one of the 3 slots matches, then stops (stand at the Summon Gate)",
    Default = false,
    Callback = function(v)
        State.autoRoll = v
        if v then State.autoBuy, State.autoMissing = false, false; off("buy"); off("missing") end
        if not running() then State.status = "Idle" end
    end,
})

tab:Section("Auto Buy")
toggles.buy = tab:Toggle({
    Name = "Auto Buy", Desc = "Keeps rolling and buys every matching slot",
    Default = false,
    Callback = function(v)
        State.autoBuy = v
        if v then State.autoRoll = false; off("roll") end
        if not running() then State.status = "Idle" end
    end,
})

local tab2 = Window:Tab({ Name = "Index", Icon = "book", PageTitle = "Index", Desc = "Buy the units you are missing" })
tab2:Section("Auto Buy Missing Index")
toggles.missing = tab2:Toggle({
    Name = "Auto Buy Missing Index", Desc = "Open the Index once first. Buys any slot whose unit is still a silhouette",
    Default = false,
    Callback = function(v)
        State.autoMissing = v
        if v then
            State.autoRoll = false; off("roll")
            refreshIndex()
            if not Index.found then notify("Index not found, open the Index window once") end
        end
        if not running() then State.status = "Idle" end
    end,
})

misc = Window:BuildMisc()

Window:OnDestroy(function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
end)
getgenv().ROLL_UNLOAD = function() Window:Destroy() end

Window:PlayIntro()
