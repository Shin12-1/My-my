-- Auto Roll + Auto Buy | PlaceId 93036951839201 | GameId 10770544343
if getgenv().ROLL_UNLOAD then pcall(getgenv().ROLL_UNLOAD) end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

---------------------------------------------------------------- CONFIG
local Config = {
    RollDelay   = 0.08, -- seconds between rolls
    ResultWait  = 1.2,  -- max seconds to wait for the roll result before rolling again
    -- Auto Buy: set these once you have the buy remote from Cobalt
    Buy = {
        Remote = nil,                     -- e.g. RS.Shared.Net.Remotes.Buy
        Args   = function(result) return end, -- return the args to fire for a matched result
    },
}

local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Secret", "Godly" }
local MUTATIONS = { "None", "Gold", "Diamond", "Godspeed", "Raijin", "Hollow", "Apostle", "Cursed", "Honored" }

---------------------------------------------------------------- STATE
local State = {
    autoRoll = false, autoBuy = false, requireBoth = false,
    rarities = {}, mutations = {},
    rolls = 0, hits = 0, last = "-", status = "Idle",
}
local alive = true
local conns = {}
local Remotes = RS:WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Remotes")
local RollRemote = Remotes:WaitForChild("Roll")

local rarityLookup, mutationLookup = {}, {}
for _, r in ipairs(RARITIES) do rarityLookup[r:lower()] = r end
for _, m in ipairs(MUTATIONS) do mutationLookup[m:lower()] = m end
mutationLookup["normal"] = "None"

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Auto Roll", Text = text, Duration = 4 })
    end)
end

---------------------------------------------------------------- RESULT DETECTION
-- Listens to every RemoteEvent in Shared.Net.Remotes and looks for a rarity / mutation name
local latest = nil      -- { rarity = "Legendary", mutation = "None", raw = {...} }
local resultTick = 0

local function scan(value, found, depth)
    depth = depth or 0
    if depth > 5 then return end
    local t = typeof(value)
    if t == "string" then
        local l = value:lower()
        if rarityLookup[l] then found.rarity = found.rarity or rarityLookup[l] end
        if mutationLookup[l] then found.mutation = found.mutation or mutationLookup[l] end
    elseif t == "table" then
        for k, v in pairs(value) do
            scan(k, found, depth + 1)
            scan(v, found, depth + 1)
        end
    end
end

local function hook(remote)
    if not remote:IsA("RemoteEvent") then return end
    local ok, c = pcall(function()
        return remote.OnClientEvent:Connect(function(...)
            local found = {}
            scan({ ... }, found)
            if found.rarity then
                found.mutation = found.mutation or "None" -- no mutation in the payload = Normal
                found.remote = remote.Name
                latest = found
                resultTick = tick()
            end
        end)
    end)
    if ok then table.insert(conns, c) end
end

for _, d in ipairs(Remotes:GetDescendants()) do hook(d) end
table.insert(conns, Remotes.DescendantAdded:Connect(hook))

---------------------------------------------------------------- MATCHING
local function hasAny(set) return next(set) ~= nil end

local function matches(res)
    local rOn, mOn = hasAny(State.rarities), hasAny(State.mutations)
    if not rOn and not mOn then return false end
    local rHit = rOn and State.rarities[res.rarity] or false
    local mHit = mOn and State.mutations[res.mutation] or false
    if State.requireBoth and rOn and mOn then
        return rHit and mHit
    end
    return rHit or mHit
end

---------------------------------------------------------------- LOOP
local toggles = {}

local function stopAll(reason)
    State.autoRoll, State.autoBuy = false, false
    State.status = reason or "Idle"
    for _, t in pairs(toggles) do
        if t and t.Set then pcall(t.Set, t, false) end
    end
end

local buyWarned = false
local function doBuy(res)
    local B = Config.Buy
    if B.Remote then
        local args = { B.Args(res) }
        pcall(function()
            if B.Remote:IsA("RemoteFunction") then B.Remote:InvokeServer(unpack(args))
            else B.Remote:FireServer(unpack(args)) end
        end)
    elseif not buyWarned then
        buyWarned = true
        notify("Buy remote not set yet, Auto Buy is only rolling + counting hits")
    end
end

task.spawn(function()
    while alive do
        if State.autoRoll or State.autoBuy then
            if not hasAny(State.rarities) and not hasAny(State.mutations) then
                stopAll("Pick a target first")
                notify("Select at least one rarity or mutation")
            else
                State.status = State.autoBuy and "Auto Buy running" or "Auto Roll running"
                local before = resultTick
                pcall(function() RollRemote:FireServer() end)
                State.rolls += 1

                local t0 = tick()
                while alive and resultTick == before and tick() - t0 < Config.ResultWait do
                    task.wait()
                end

                if resultTick ~= before and latest then
                    local res = latest
                    State.last = res.rarity .. " / " .. (res.mutation == "None" and "Normal" or res.mutation)
                    if matches(res) then
                        State.hits += 1
                        if State.autoBuy then
                            doBuy(res)          -- Auto Buy keeps rolling
                        else
                            stopAll("Found " .. State.last)
                            notify("Found " .. State.last)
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

Window:BuildHome(features, {
    { Title = "Rolls",  Get = function() return tostring(State.rolls) end },
    { Title = "Hits",   Get = function() return tostring(State.hits) end },
    { Title = "Last",   Get = function() return State.last end },
    { Title = "Status", Get = function() return State.status end },
}, { Tier = "Free" })

-- multi-select dropdown, falls back to one toggle per entry if the dropdown call is rejected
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

local tab = Window:Tab({ Name = "Roll", Icon = "dice", PageTitle = "Auto Roll", Desc = "Target rarities and mutations" })

tab:Section("Targets")
MultiSelect(tab, "Target Rarities", "Stops / keeps when one of these appears", RARITIES, State.rarities)
MultiSelect(tab, "Target Mutations", "None = Normal mutation", MUTATIONS, State.mutations)
tab:Toggle({
    Name = "Require both", Desc = "Rarity AND mutation must match (off = either one, like the game)",
    Default = false, Callback = function(v) State.requireBoth = v end,
})

tab:Section("Auto Roll")
toggles.roll = tab:Toggle({
    Name = "Auto Roll", Desc = "Rolls until a selected rarity or mutation appears",
    Default = false,
    Callback = function(v)
        State.autoRoll = v
        if v then State.autoBuy = false end
        if not v and not State.autoBuy then State.status = "Idle" end
    end,
})

tab:Section("Auto Buy")
toggles.buy = tab:Toggle({
    Name = "Auto Buy", Desc = "Keeps rolling and buys every selected rarity / mutation",
    Default = false,
    Callback = function(v)
        State.autoBuy = v
        if v then State.autoRoll = false end
        if not v and not State.autoRoll then State.status = "Idle" end
    end,
})

misc = Window:BuildMisc()

Window:OnDestroy(function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
end)
getgenv().ROLL_UNLOAD = function() Window:Destroy() end

Window:PlayIntro()
