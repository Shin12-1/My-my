-- IGKII UI Library
-- UI components, themes, configuration management, and window lifecycle.
-- JSON configs use a stable experience ID. Older configs are read as data only.
-- Public entry points: Library.Window, SaveConfig, LoadConfig, and DestroyAll.
local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService         = game:GetService("GuiService")
local TeleportService    = game:GetService("TeleportService")
local CoreGui            = game:GetService("CoreGui")
local HttpService        = game:GetService("HttpService")

local player = Players.LocalPlayer
while not player do
    task.wait()
    player = Players.LocalPlayer
end

-- Library initialization
local Library = {}
Library.Version = "2.1"
Library.Flags = {}
Library.Windows = {}

-- Close the previous instance before registering this one.
do
    local okEnv, env = pcall(function()
        return getgenv()
    end)
    env = (okEnv and type(env) == "table") and env or _G
    local previous = env.__igkiiLibrary
    if type(previous) == "table" and type(previous.Windows) == "table" and not env.IGKII_ALLOW_MULTI then
        for _, oldWindow in ipairs(table.clone(previous.Windows)) do
            pcall(function()
                oldWindow:Destroy()
            end)
        end
    end
    env.__igkiiLibrary = Library
end
-- Shared motion scale for consistent reduced-motion behavior.
Library.MotionScale = 1

Library.Theme = {
    Background  = Color3.fromRGB(10, 13, 16),
    Surface     = Color3.fromRGB(14, 19, 23),
    Surface2    = Color3.fromRGB(20, 27, 32),
    Surface3    = Color3.fromRGB(29, 39, 45),
    Stroke      = Color3.fromRGB(39, 52, 58),
    StrokeHover = Color3.fromRGB(57, 139, 108),
    Accent      = Color3.fromRGB(93, 232, 174),
    AccentDark  = Color3.fromRGB(10, 35, 26),
    Text        = Color3.fromRGB(237, 245, 241),
    Muted       = Color3.fromRGB(145, 162, 158),
    Warning     = Color3.fromRGB(245, 190, 92),
    Success     = Color3.fromRGB(74, 216, 145),
    Error       = Color3.fromRGB(246, 104, 112),
}
local Theme = Library.Theme

-- Theme key order resolves duplicate colors consistently.
local THEME_KEYS = {
    "Accent", "AccentDark", "Background", "Surface", "Surface2", "Surface3",
    "Stroke", "StrokeHover", "Text", "Muted", "Warning", "Success", "Error",
}

local function rgb(r, g, b)
    return Color3.fromRGB(r, g, b)
end

local function preset(background, surface, surface2, surface3, strokeColor, strokeHover, accent, accentDark, text, muted)
    return {
        Background = rgb(table.unpack(background)),
        Surface = rgb(table.unpack(surface)),
        Surface2 = rgb(table.unpack(surface2)),
        Surface3 = rgb(table.unpack(surface3)),
        Stroke = rgb(table.unpack(strokeColor)),
        StrokeHover = rgb(table.unpack(strokeHover)),
        Accent = rgb(table.unpack(accent)),
        AccentDark = rgb(table.unpack(accentDark)),
        Text = rgb(table.unpack(text)),
        Muted = rgb(table.unpack(muted)),
    }
end

Library.ThemeOrder = {
    "Cybrion", "Nebula", "Midnight", "Ocean", "Rose", "Emerald", "Amber", "Mono",
    "Synthwave", "Crimson", "Sunset", "Dracula", "Aurora", "Frost", "Halloween", "Gold",
}
Library.ThemePresets = {
    Cybrion   = preset({ 10, 13, 16 }, { 14, 19, 23 }, { 20, 27, 32 }, { 29, 39, 45 }, { 39, 52, 58 }, { 57, 139, 108 }, { 93, 232, 174 }, { 10, 35, 26 }, { 237, 245, 241 }, { 145, 162, 158 }),
    Nebula    = preset({ 14, 12, 28 }, { 18, 15, 35 }, { 23, 19, 43 }, { 39, 32, 68 }, { 35, 29, 62 }, { 84, 68, 140 }, { 199, 125, 255 }, { 22, 10, 40 }, { 236, 230, 252 }, { 124, 114, 160 }),
    Midnight  = preset({ 15, 18, 26 }, { 18, 22, 31 }, { 22, 26, 37 }, { 37, 44, 60 }, { 34, 40, 55 }, { 70, 84, 112 }, { 128, 160, 246 }, { 14, 18, 30 }, { 228, 232, 242 }, { 116, 126, 148 }),
    Ocean     = preset({ 12, 20, 24 }, { 15, 24, 29 }, { 18, 29, 35 }, { 31, 48, 56 }, { 29, 44, 52 }, { 58, 92, 104 }, { 110, 214, 222 }, { 10, 24, 28 }, { 226, 238, 240 }, { 108, 134, 140 }),
    Rose      = preset({ 22, 15, 18 }, { 27, 18, 22 }, { 32, 21, 26 }, { 48, 34, 40 }, { 45, 30, 37 }, { 98, 64, 78 }, { 246, 160, 186 }, { 30, 14, 20 }, { 240, 228, 232 }, { 138, 112, 120 }),
    Emerald   = preset({ 13, 20, 17 }, { 16, 24, 20 }, { 20, 29, 24 }, { 33, 47, 40 }, { 30, 44, 37 }, { 62, 96, 78 }, { 132, 226, 170 }, { 12, 26, 18 }, { 228, 240, 233 }, { 110, 136, 122 }),
    Amber     = preset({ 22, 18, 13 }, { 27, 22, 16 }, { 32, 26, 19 }, { 49, 41, 31 }, { 46, 38, 28 }, { 100, 82, 58 }, { 246, 196, 120 }, { 30, 22, 10 }, { 242, 236, 226 }, { 140, 126, 106 }),
    Mono      = preset({ 16, 16, 17 }, { 20, 20, 21 }, { 25, 25, 26 }, { 40, 40, 42 }, { 38, 38, 40 }, { 84, 84, 88 }, { 236, 236, 240 }, { 20, 20, 22 }, { 234, 234, 236 }, { 122, 122, 128 }),
    Synthwave = preset({ 20, 12, 30 }, { 25, 15, 37 }, { 31, 18, 45 }, { 52, 30, 72 }, { 47, 27, 66 }, { 110, 58, 150 }, { 255, 94, 198 }, { 38, 8, 30 }, { 250, 232, 246 }, { 150, 118, 160 }),
    Crimson   = preset({ 18, 10, 12 }, { 23, 12, 15 }, { 28, 14, 18 }, { 46, 24, 29 }, { 42, 22, 27 }, { 104, 46, 56 }, { 244, 74, 94 }, { 32, 8, 12 }, { 244, 230, 232 }, { 142, 106, 112 }),
    Sunset    = preset({ 22, 13, 14 }, { 27, 16, 17 }, { 33, 19, 21 }, { 52, 31, 32 }, { 48, 28, 30 }, { 112, 62, 58 }, { 255, 138, 92 }, { 34, 14, 8 }, { 248, 234, 228 }, { 150, 118, 110 }),
    Dracula   = preset({ 24, 25, 33 }, { 29, 30, 40 }, { 34, 36, 47 }, { 52, 55, 70 }, { 48, 50, 64 }, { 98, 114, 164 }, { 189, 147, 249 }, { 26, 18, 44 }, { 246, 246, 238 }, { 126, 132, 168 }),
    Aurora    = preset({ 10, 20, 22 }, { 12, 25, 27 }, { 15, 30, 33 }, { 26, 50, 53 }, { 24, 45, 48 }, { 50, 104, 104 }, { 94, 240, 180 }, { 6, 30, 22 }, { 224, 246, 240 }, { 102, 142, 134 }),
    Frost     = preset({ 13, 17, 23 }, { 16, 21, 28 }, { 20, 26, 34 }, { 34, 43, 56 }, { 31, 40, 52 }, { 72, 92, 118 }, { 164, 214, 255 }, { 12, 22, 34 }, { 230, 238, 246 }, { 114, 128, 146 }),
    Halloween = preset({ 18, 12, 20 }, { 23, 15, 25 }, { 28, 18, 30 }, { 46, 30, 48 }, { 43, 28, 44 }, { 104, 62, 40 }, { 255, 138, 36 }, { 36, 16, 4 }, { 246, 234, 224 }, { 146, 120, 128 }),
    Gold      = preset({ 14, 13, 11 }, { 18, 17, 14 }, { 23, 21, 17 }, { 38, 35, 28 }, { 35, 32, 26 }, { 92, 80, 54 }, { 232, 196, 122 }, { 30, 22, 8 }, { 240, 234, 222 }, { 136, 126, 106 }),
}
Library.ThemeName = "Cybrion"

Library.Assets = {
    Shadow = "rbxassetid://6014261993",
    Glow   = "rbxassetid://8992230677",
}
local Assets = Library.Assets

-- Bundled icon assets include a fallback for unavailable icons.
local ICONS = {
    house    = "rbxassetid://6031075931",
    home     = "rbxassetid://6031075931",
    settings = "rbxassetid://6031280882",
    search   = "rbxassetid://6031090996",
    star     = "rbxassetid://6031091004",
}

local function resolveIcon(icon)
    if type(icon) ~= "string" or icon == "" then
        return nil
    end
    if icon:find("^rbxassetid://") or icon:find("^rbxthumb://") or icon:find("^rbxasset://") then
        return icon
    end
    return ICONS[icon]
end

local FONT_FAMILY = "rbxasset://fonts/families/BuilderSans.json"
local Fonts = {
    Regular = Font.new(FONT_FAMILY, Enum.FontWeight.Regular),
    Medium  = Font.new(FONT_FAMILY, Enum.FontWeight.Medium),
    Bold    = Font.new(FONT_FAMILY, Enum.FontWeight.SemiBold),
}

local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Shared layout and sizing constants.
local WINDOW_WIDTH = 800
local WINDOW_HEIGHT = 560
local SIDEBAR_WIDTH = 204
local HEADER_HEIGHT = 72
local TAB_TILE_HEIGHT = 40
local CARD_HEIGHT = TOUCH and 58 or 54
local CARD_HEIGHT_DESC = TOUCH and 76 or 72
local PROFILE_HEIGHT = 76
local SEARCH_WIDTH = 196
local STACK_BELOW = 540

local METRICS = {
    Card = {
        Compact = false, Height = CARD_HEIGHT, DescHeight = CARD_HEIGHT_DESC,
        Chip = TOUCH and 36 or 30, Option = TOUCH and 42 or 36,
        TextSize = 14, DescSize = 12, TitleHeight = 18, DescGap = 21, DescLine = 16,
        Slider = CARD_HEIGHT_DESC,
    },
    Row = {
        Compact = true, Height = TOUCH and 44 or 36, DescHeight = TOUCH and 58 or 52,
        Chip = TOUCH and 32 or 26, Option = TOUCH and 36 or 30,
        TextSize = 13, DescSize = 12, TitleHeight = 16, DescGap = 18, DescLine = 16,
        Slider = TOUCH and 58 or 52,
    },
}

-- Theme bindings: tracked properties are repainted by SetTheme.
local tweenInfoCache = {}
local themeBindings, themeLookup, orphanMarks = {}, {}, {}
local bindingCount, sweepAt = 0, 4000

local function sweepBindings()
    for object in pairs(themeBindings) do
        if object.Parent == nil then
            if orphanMarks[object] then
                themeBindings[object] = nil
                orphanMarks[object] = nil
                bindingCount -= 1
            else
                orphanMarks[object] = true
            end
        else
            orphanMarks[object] = nil
        end
    end
    sweepAt = math.max(4000, bindingCount * 2)
end

local function colorKey(color)
    return math.floor(color.R * 255 + 0.5) .. "," .. math.floor(color.G * 255 + 0.5) .. "," .. math.floor(color.B * 255 + 0.5)
end

local function rebuildThemeLookup()
    table.clear(themeLookup)
    for index = #THEME_KEYS, 1, -1 do
        local name = THEME_KEYS[index]
        themeLookup[colorKey(Theme[name])] = name
    end
end
rebuildThemeLookup()

local function bindColors(object, props)
    for property, value in pairs(props) do
        if typeof(value) == "Color3" then
            local name = themeLookup[colorKey(value)]
            local bound = themeBindings[object]
            if name then
                if not bound then
                    bound = {}
                    themeBindings[object] = bound
                    bindingCount += 1
                    if bindingCount >= sweepAt then
                        sweepBindings()
                    end
                end
                bound[property] = name
            elseif bound then
                bound[property] = nil
            end
        end
    end
end

local shownTheme = table.clone(Theme)
local themeDriver = nil

local function paintBindings(colors)
    for object, bound in pairs(themeBindings) do
        pcall(function()
            for property, name in pairs(bound) do
                local color = colors[name]
                if color then
                    object[property] = color
                end
            end
        end)
    end
end

local function driveTheme(duration)
    duration = duration * Library.MotionScale
    if themeDriver then
        themeDriver:Disconnect()
        themeDriver = nil
    end
    local from, colors = {}, {}
    for _, name in ipairs(THEME_KEYS) do
        local target = Theme[name]
        local current = shownTheme[name] or target
        if current ~= target then
            from[name] = current
            colors[name] = current
        end
    end
    local function finish()
        for _, name in ipairs(THEME_KEYS) do
            colors[name] = Theme[name]
            shownTheme[name] = Theme[name]
        end
        paintBindings(colors)
    end
    if duration <= 0 or next(from) == nil then
        finish()
        return
    end
    local elapsed = 0
    themeDriver = RunService.Heartbeat:Connect(function(deltaTime)
        elapsed += deltaTime
        if elapsed >= duration then
            themeDriver:Disconnect()
            themeDriver = nil
            finish()
            return
        end
        local alpha = 1 - (1 - elapsed / duration) ^ 5
        for name, start in pairs(from) do
            local color = start:Lerp(Theme[name], alpha)
            colors[name] = color
            shownTheme[name] = color
        end
        paintBindings(colors)
    end)
end

-- Core helpers
local function tween(object, props, duration, style, direction, raw)
    duration = (duration or 0.2) * Library.MotionScale
    if not raw then
        bindColors(object, props)
    end
    if duration <= 0 then
        for key, value in pairs(props) do
            object[key] = value
        end
        return nil
    end
    style = style or Enum.EasingStyle.Quart
    direction = direction or Enum.EasingDirection.Out
    local key = duration .. style.Name .. direction.Name
    local info = tweenInfoCache[key]
    if not info then
        info = TweenInfo.new(duration, style, direction)
        tweenInfoCache[key] = info
    end
    local t = TweenService:Create(object, info, props)
    t:Play()
    return t
end

function Library:DestroyAll()
    for _, window in ipairs(table.clone(Library.Windows)) do
        local ok, err = pcall(window.Destroy, window)
        if not ok then warn("[igkii] window cleanup failed: " .. tostring(err)) end
    end
end
Library.Unload = Library.DestroyAll

function Library:SetMotionScale(value)
    Library.MotionScale = math.clamp(tonumber(value) or 1, 0, 1)
    return Library.MotionScale
end

function Library:SetReducedMotion(enabled)
    return self:SetMotionScale(enabled and 0 or 1)
end

local function create(className, props, children)
    local inst = Instance.new(className)
    for key, value in pairs(props) do
        if key ~= "Parent" then
            inst[key] = value
        end
    end
    bindColors(inst, props)
    if children then
        for _, child in ipairs(children) do
            child.Parent = inst
        end
    end
    if props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

-- Apply the configured corner radius.
Library.Roundness = 1
Library._cornerBases = {}

local function forgetStyle(object)
    if themeBindings[object] then
        themeBindings[object] = nil
        bindingCount -= 1
    end
    orphanMarks[object] = nil
    Library._cornerBases[object] = nil
end

local function forgetTree(object)
    forgetStyle(object)
    for _, child in ipairs(object:GetDescendants()) do
        forgetStyle(child)
    end
end

local function destroyUI(object)
    forgetTree(object)
    object:Destroy()
end

local function corner(parent, radius)
    radius = radius or UDim.new(0, 8)
    local object = create("UICorner", {
        CornerRadius = radius.Scale == 0 and UDim.new(0, math.floor(radius.Offset * Library.Roundness + 0.5)) or radius,
        Parent = parent,
    })
    if radius.Scale == 0 then
        Library._cornerBases[object] = radius.Offset
    end
    return object
end

local function stroke(parent, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or Theme.Stroke,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

local function padding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        Parent = parent,
    })
end

local function label(props)
    local defaults = {
        BackgroundTransparency = 1,
        TextColor3 = Theme.Text,
        TextSize = 14,
        FontFace = Fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }
    for key, value in pairs(props) do
        defaults[key] = value
    end
    return create("TextLabel", defaults) :: TextLabel
end

local function safeCall(callback, ...)
    if type(callback) ~= "function" then
        return true
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[igkii] callback error: " .. tostring(err))
        return false, tostring(err)
    end
    return true
end

-- Resolve an icon asset, or return nil when unavailable.
local function iconImage(parent, name, color, size, props)
    local asset = resolveIcon(name)
    if not asset then
        return nil
    end
    local data = {
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
        Image = asset,
        ImageColor3 = color,
        ScaleType = Enum.ScaleType.Fit,
        Parent = parent,
    }
    for key, value in pairs(props or {}) do
        data[key] = value
    end
    return create("ImageLabel", data)
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local function usingTouch()
    return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

-- Convert pointer coordinates into the window coordinate space.
local pointerShift = Vector2.zero
local function rectDistance(point, object)
    local pos, size = object.AbsolutePosition, object.AbsoluteSize
    local dx = math.max(pos.X - point.X, 0, point.X - (pos.X + size.X))
    local dy = math.max(pos.Y - point.Y, 0, point.Y - (pos.Y + size.Y))
    return math.sqrt(dx * dx + dy * dy)
end

local function calibratePointer(object)
    local raw = UserInputService:GetMouseLocation()
    local ok, inset = pcall(function()
        return GuiService:GetGuiInset()
    end)
    inset = ok and inset or Vector2.zero
    local best, bestShift = math.huge, pointerShift
    for _, shift in ipairs({ Vector2.zero, -inset, inset }) do
        local distance = rectDistance(raw + shift, object)
        if distance < best - 0.5 then
            best, bestShift = distance, shift
        end
    end
    pointerShift = bestShift
end

local function pointerPosition()
    return UserInputService:GetMouseLocation() + pointerShift
end

local function pointInside(point, object)
    local position, size = object.AbsolutePosition, object.AbsoluteSize
    return point.X >= position.X and point.X <= position.X + size.X
        and point.Y >= position.Y and point.Y <= position.Y + size.Y
end

-- Ignore presses that become scrolling gestures.
local function tapGuard(button, getScroller)
    local startCanvas
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            local frame = getScroller()
            startCanvas = frame and frame.CanvasPosition
        end
    end)
    return function()
        local frame = getScroller()
        return not (startCanvas and frame and (frame.CanvasPosition - startCanvas).Magnitude > 4)
    end
end

local function flashStroke(strokeObject)
    if not strokeObject or strokeObject:GetAttribute("Hidden") then
        return
    end
    tween(strokeObject, { Color = Theme.Accent, Transparency = 0.2 }, 0.08)
    task.delay(0.12, function()
        if strokeObject.Parent then
            tween(strokeObject, { Color = Theme.Stroke, Transparency = 0 }, 0.35)
        end
    end)
end

local function hoverStroke(target, strokeObject)
    target.MouseEnter:Connect(function()
        tween(strokeObject, { Color = Theme.StrokeHover }, 0.12)
    end)
    target.MouseLeave:Connect(function()
        tween(strokeObject, { Color = Theme.Stroke }, 0.25)
    end)
end

local ripplePool = {}
local function ripple(button)
    local mouse = pointerPosition()
    local diameter = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
    local circle = table.remove(ripplePool)
    if circle and not pcall(function()
        circle.Parent = nil
    end) then
        circle = nil
    end
    if not circle then
        circle = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
        })
        corner(circle, UDim.new(1, 0))
    end
    local scale = 1
    local root = button:FindFirstAncestorOfClass("ScreenGui")
    local scaler = root and root:FindFirstChild("Window") and root.Window:FindFirstChildOfClass("UIScale")
    if scaler then
        scale = math.max(scaler.Scale, 0.05)
    end
    circle.Position = UDim2.fromOffset((mouse.X - button.AbsolutePosition.X) / scale, (mouse.Y - button.AbsolutePosition.Y) / scale)
    circle.Size = UDim2.fromOffset(0, 0)
    circle.BackgroundColor3 = Theme.Accent
    circle.BackgroundTransparency = 0.82
    circle.ZIndex = button.ZIndex + 1
    circle.Parent = button
    tween(circle, { Size = UDim2.fromOffset(diameter / scale, diameter / scale), BackgroundTransparency = 1 }, 0.55)
    task.delay(0.55, function()
        if circle.Parent ~= button or not button.Parent then
            pcall(circle.Destroy, circle)
            return
        end
        circle.Parent = nil
        if #ripplePool < 4 then
            table.insert(ripplePool, circle)
        else
            destroyUI(circle)
        end
    end)
end

local function finite(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local function numberFormat(min, max, step)
    assert(finite(min) and finite(max) and min <= max, "Slider requires a valid Min and Max")
    assert(finite(step) and step > 0, "Slider Step must be positive")
    local function precision(value)
        local fractional = string.format("%.12f", value):match("%.(%d+)") or ""
        return #fractional:gsub("0+$", "")
    end
    local decimals = math.max(precision(min), precision(max), precision(step))
    local pattern = "%." .. decimals .. "f"
    return {
        snap = function(value)
            if value <= min then return min end
            if value >= max then return max end
            local snapped = min + math.floor((value - min) / step + 0.5) * step
            return math.clamp(tonumber(string.format(pattern, snapped)) or min, min, max)
        end,
        format = function(value)
            return string.format(pattern, value)
        end,
    }
end

local function formatDuration(seconds)
    seconds = math.max(math.floor(seconds), 0)
    local days = math.floor(seconds / 86400)
    local hours = math.floor(seconds / 3600) % 24
    local minutes = math.floor(seconds / 60) % 60
    if days > 0 then
        return string.format("%dd %dh", days, hours)
    elseif hours > 0 then
        return string.format("%dh %dm", hours, minutes)
    elseif minutes > 0 then
        return string.format("%dm %02ds", minutes, seconds % 60)
    end
    return string.format("%ds", seconds)
end

function Library._healthColor(value, good, bad, lowerIsBetter)
    if type(value) ~= "number" then
        return Theme.Text
    end
    if lowerIsBetter then
        return value <= good and Theme.Success or value <= bad and Theme.Warning or Theme.Error
    end
    return value >= good and Theme.Success or value >= bad and Theme.Warning or Theme.Error
end

-- One sampler feeds every FPS and ping display.
local performanceMetrics = { FPS = 0, PingMs = nil }
local performanceConsumers = 0
local performanceConnection
local performanceFrames, performanceElapsed = 0, 0
local lastPingSample = 0

local function readPingMilliseconds()
    local ok, value = pcall(function()
        local network = game:GetService("Stats"):FindFirstChild("Network")
        local server = network and network:FindFirstChild("ServerStatsItem")
        local ping = server and server:FindFirstChild("Data Ping")
        if ping and ping:IsA("StatsItem") then return ping:GetValue() end
        return nil
    end)
    value = ok and tonumber(value) or nil
    if not value or value ~= value or value == math.huge or value == -math.huge then
        local fallbackOk, fallback = pcall(function()
            return player:GetNetworkPing() * 1000
        end)
        value = fallbackOk and tonumber(fallback) or nil
    end
    if not value or value ~= value or value == math.huge or value == -math.huge then
        return nil
    end
    return math.max(0, math.floor(value + 0.5))
end

local function startPerformanceSampler()
    if performanceConnection then
        return
    end
    performanceFrames, performanceElapsed = 0, 0
    lastPingSample = 0
    performanceConnection = RunService.RenderStepped:Connect(function(dt)
        performanceFrames += 1
        performanceElapsed += math.max(tonumber(dt) or 0, 0)

        if performanceElapsed >= 0.5 then
            performanceMetrics.FPS = math.floor(performanceFrames / performanceElapsed + 0.5)
            performanceFrames, performanceElapsed = 0, 0
        end

        local now = os.clock()
        if now - lastPingSample >= 0.5 then
            performanceMetrics.PingMs = readPingMilliseconds()
            lastPingSample = now
        end
    end)
    performanceMetrics.PingMs = readPingMilliseconds()
end

local function acquirePerformanceMetrics()
    performanceConsumers += 1
    startPerformanceSampler()
    local released = false
    return function()
        if released then
            return
        end
        released = true
        performanceConsumers = math.max(0, performanceConsumers - 1)
        if performanceConsumers == 0 and performanceConnection then
            performanceConnection:Disconnect()
            performanceConnection = nil
            performanceFrames, performanceElapsed = 0, 0
            lastPingSample = 0
        end
    end
end

local function getPerformanceMetrics()
    return performanceMetrics.FPS, performanceMetrics.PingMs
end

local function mountParent()
    local ok, hui = pcall(function()
        return typeof(gethui) == "function" and gethui() or nil
    end)
    if ok and typeof(hui) == "Instance" then
        return hui
    end
    local core
    pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = CoreGui
        probe:Destroy()
        core = CoreGui
    end)
    return core or player:WaitForChild("PlayerGui")
end

local function notificationColor(kind)
    if kind == "Success" then
        return Theme.Success
    elseif kind == "Warning" then
        return Theme.Warning
    elseif kind == "Error" then
        return Theme.Error
    end
    return Theme.Text
end

function Library:SetCornerRadius(pixels, instant)
    pixels = math.clamp(math.floor((tonumber(pixels) or 10) + 0.5), 0, 20)
    Library.Roundness = pixels / 10
    for object, base in pairs(Library._cornerBases) do
        if not object.Parent then
            Library._cornerBases[object] = nil
        else
            local radius = UDim.new(0, math.floor(base * Library.Roundness + 0.5))
            if instant then
                object.CornerRadius = radius
            else
                tween(object, { CornerRadius = radius }, 0.25, Enum.EasingStyle.Quint)
            end
        end
    end
    return pixels
end

function Library:SetTheme(name, instant)
    local found = Library.ThemePresets[name]
    if not found then
        return false
    end
    Library.ThemeName = name
    local changed = false
    for _, key in ipairs(THEME_KEYS) do
        local color = found[key]
        if color and color ~= Theme[key] then
            Theme[key] = color
            changed = true
        end
    end
    if not changed then
        return true
    end
    rebuildThemeLookup()
    sweepBindings()
    driveTheme(instant and 0 or 0.3)
    return true
end

local cachedPlaceInfo
local function getPlaceInfo()
    if not cachedPlaceInfo then
        local ok, info = pcall(function()
            return MarketplaceService:GetProductInfoAsync(game.PlaceId)
        end)
        if ok and type(info) == "table" then
            cachedPlaceInfo = info
        end
    end
    return cachedPlaceInfo
end

-- Config storage
local SAVEABLE = { Toggle = true, Slider = true, Input = true, Dropdown = true, Keybind = true }
local GAME_SCOPE = tostring((game.GameId and game.GameId > 0) and game.GameId or game.PlaceId)
local ACCOUNT = tostring(player.UserId)
local CONFIG_DIR = "igkii/configs/" .. GAME_SCOPE
local AUTOLOAD_DIR = "igkii/autoload"
local REJOIN_DIR = "igkii/rejoin"
local AUTOLOAD_BASE = AUTOLOAD_DIR .. "/" .. GAME_SCOPE
local REJOIN_BASE = REJOIN_DIR .. "/" .. GAME_SCOPE
local REJOIN_PATH = REJOIN_BASE .. "-" .. ACCOUNT .. ".json"
local MAX_BYTES, MAX_FLAGS, MAX_ITEMS = 1024 * 1024, 2048, 4096

-- Reproduce the old directory name only when looking for a legacy file.
local function safeFolderName(value)
    local name = tostring(value or "")
    name = name:gsub("[%c/\\:*?\"<>|]", " ")
    name = name:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("[%. ]+$", "")
    if name == "" then
        return nil
    end
    if #name > 64 then
        name = name:sub(1, 64):gsub("[%. ]+$", "")
    end
    local upper = name:upper()
    if upper == "CON" or upper == "PRN" or upper == "AUX" or upper == "NUL"
        or upper == "COM1" or upper == "COM2" or upper == "COM3" or upper == "COM4"
        or upper == "COM5" or upper == "COM6" or upper == "COM7" or upper == "COM8" or upper == "COM9"
        or upper == "LPT1" or upper == "LPT2" or upper == "LPT3" or upper == "LPT4"
        or upper == "LPT5" or upper == "LPT6" or upper == "LPT7" or upper == "LPT8" or upper == "LPT9" then
        name = "_" .. name
    end
    return name
end

local function legacyTitle()
    local info = getPlaceInfo()
    local title = safeFolderName(info and info.Name) or safeFolderName(game.Name)
    -- A numeric title could be a different experience's ID.
    if title and not title:match("^%d+$") then
        return title
    end
    return nil
end

local function safeName(name)
    if type(name) ~= "string" or name == "" then
        return nil, "type a config name first"
    end
    local stem = (name:match("^[^.]+") or ""):upper()
    if #name > 100 or name:find("[^%w_%.%- ]") or name:find("^[%. ]") or name:find("[%. ]$")
        or stem == "CON" or stem == "PRN" or stem == "AUX" or stem == "NUL"
        or stem:match("^COM[1-9]$") or stem:match("^LPT[1-9]$") then
        return nil, "invalid config name; use letters, numbers, spaces, dots, _ or -"
    end
    return name
end

-- Create parent directories before creating the target folder.
local function ensureFolders(directory)
    if type(makefolder) ~= "function" or type(isfolder) ~= "function" then
        return false, "folder APIs are unavailable"
    end

    local current = ""
    for segment in tostring(directory or ""):gmatch("[^/\\]+") do
        current = current == "" and segment or (current .. "/" .. segment)
        local checkOk, exists = pcall(isfolder, current)
        if checkOk and exists then
            continue
        end

        local makeOk, makeError = pcall(makefolder, current)
        local verifyOk, created = pcall(isfolder, current)
        if not (verifyOk and created) then
            local reason = makeOk and "folder creation could not be verified" or tostring(makeError)
            return false, reason .. ": " .. current
        end
    end
    return true
end

-- Only accept the literal subset written by the old serializer. No Lua evaluation.
local function decodeLegacy(source: string)
    local pos, count = 1, 0
    local function skip()
        pos = source:find("%S", pos) or #source + 1
    end
    local function take(token)
        skip()
        if source:sub(pos, pos + #token - 1) == token then
            pos += #token
            return true
        end
        return false
    end
    local escapes = { n = "\n", t = "\t", r = "\r", ['"'] = '"', ["\\"] = "\\", ["\n"] = "\n" }
    local function quoted()
        assert(take('"'))
        local parts = {}
        while true do
            local stop = assert(source:find('["\\]', pos))
            table.insert(parts, source:sub(pos, stop - 1))
            pos = stop + 1
            if source:sub(stop, stop) == '"' then
                return table.concat(parts)
            end
            local byte = source:match("^%d%d?%d?", pos)
            if byte then
                table.insert(parts, string.char(assert(tonumber(byte))))
                pos += #byte
            else
                local escaped = source:sub(pos, pos)
                table.insert(parts, assert(escapes[escaped]))
                pos += 1
            end
        end
    end
    local function value(depth)
        count += 1
        assert(depth <= 3 and count <= 32768)
        if take("{") then
            local result = {}
            while not take("}") do
                local key
                if take("[") then
                    key = quoted()
                    assert(take("]") and take("="))
                else
                    local field = source:match("^(%a+)%s*=", pos)
                    if field then
                        pos += #field
                        assert(take("="))
                        key = field
                    else
                        key = #result + 1
                    end
                end
                assert(result[key] == nil)
                result[key] = value(depth + 1)
                if not take(",") then
                    assert(take("}"))
                    break
                end
            end
            return result
        elseif source:sub(pos, pos) == '"' then
            return quoted()
        elseif take("true") then
            return true
        elseif take("false") then
            return false
        elseif take("Enum.KeyCode.") then
            local key = assert(source:match("^[%w_]+", pos))
            pos += #key
            return key
        end
        local text = assert(source:match("^[%d%+%-%.eE]+", pos))
        pos += #text
        local number = tonumber(text)
        assert(finite(number))
        return number
    end
    if take("--") then
        pos = assert(source:find("\n", pos, true)) + 1
    end
    assert(take("return"))
    local result = value(0)
    skip()
    assert(pos > #source)
    return result
end

local function exists(path)
    if type(isfile) == "function" then
        local ok, found = pcall(isfile, path)
        if ok then return found == true end
    end
    if type(readfile) == "function" then
        local ok, data = pcall(readfile, path)
        return ok and type(data) == "string"
    end
    return false
end

local function readDocument(path)
    local ok, source = pcall(readfile, path)
    if not ok or type(source) ~= "string" then return nil, "could not read " .. path end
    if #source > MAX_BYTES then return nil, "file exceeds 1 MiB" end
    local parsed, data
    if path:sub(-4) == ".lua" then
        parsed, data = pcall(decodeLegacy, (source:gsub("\r\n", "\n")))
    else
        parsed, data = pcall(HttpService.JSONDecode, HttpService, source)
    end
    if not parsed or type(data) ~= "table" then
        return nil, "invalid data in " .. path
    end
    return data
end

local function writeDocument(directory, path, data)
    if type(writefile) ~= "function" then return false, "file writing is unavailable" end
    local encoded, text = pcall(HttpService.JSONEncode, HttpService, data)
    if not encoded then return false, "could not encode config data" end
    if #text > MAX_BYTES then return false, "file exceeds 1 MiB" end
    local ready, err = ensureFolders(directory)
    if not ready then return false, err end
    local ok, result = pcall(writefile, path, text)
    if not ok or result == false then return false, "could not write " .. path end
    return true
end

-- Title-only backups have no experience ID. Record which experience imported
-- each file so another experience with the same title cannot import it again.
local function availableToGame(title, name)
    local record = "igkii/imports/" .. title .. "/" .. name .. ".json"
    if not exists(record) then return true end
    local owner = readDocument(record)
    return owner ~= nil and owner.gameId == GAME_SCOPE
end

local function legacyPath(name)
    local title = legacyTitle()
    if title then
        local path = "igkii/configs/" .. title .. "/" .. name .. ".lua"
        if exists(path) and availableToGame(title, name) then return path, title end
    end
    local numeric = CONFIG_DIR .. "/" .. name .. ".lua"
    return exists(numeric) and numeric or nil
end

local function scalar(value)
    return type(value) == "boolean" or finite(value) or (type(value) == "string" and #value <= 65536)
end

local function validFlags(data)
    if type(data) ~= "table" then return false end
    local count = 0
    for flag, value in pairs(data) do
        count += 1
        if count > MAX_FLAGS or type(flag) ~= "string" or #flag == 0 or #flag > 256 then return false end
        if type(value) == "table" then
            if #value > MAX_ITEMS then return false end
            local items = 0
            for key, item in pairs(value) do
                if type(key) ~= "number" or key < 1 or key > #value or key % 1 ~= 0 or not scalar(item) then
                    return false
                end
                items += 1
            end
            if items ~= #value then return false end
        elseif not scalar(value) then
            return false
        end
    end
    return true
end

local function validValue(element, value)
    if element.Kind == "Toggle" then return type(value) == "boolean" end
    if element.Kind == "Slider" then return finite(value) end
    if element.Kind == "Keybind" then
        if type(value) ~= "string" then return false end
        local ok, key = pcall(function() return Enum.KeyCode[value] end)
        return ok and typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode
    end
    if element._validate then return element._validate(value) end
    return true
end

function Library:SaveConfig(name)
    local valid, err = safeName(name)
    if not valid then return false, err end
    local flags = {}
    for flag, element in pairs(self.Flags) do
        if SAVEABLE[element.Kind] and not element._destroyed and type(element.Get) == "function" then
            local ok, value = pcall(element.Get, element)
            if not ok then return false, "could not read " .. tostring(flag) end
            if typeof(value) == "EnumItem" and element.Kind == "Keybind" then value = value.Name end
            if value ~= nil and not validValue(element, value) then
                return false, "invalid value for " .. tostring(flag)
            end
            flags[flag] = value
        end
    end
    if not validFlags(flags) then return false, "unsupported config values or limits exceeded" end
    return writeDocument(CONFIG_DIR, CONFIG_DIR .. "/" .. name .. ".json", { version = 1, flags = flags })
end

function Library:LoadConfig(name)
    local valid, err = safeName(name)
    if not valid then return false, err end
    if type(readfile) ~= "function" then return false, "file reading is unavailable" end
    local base = CONFIG_DIR .. "/" .. name
    local path = base .. ".json"
    local legacy = not exists(path)
    local importedTitle
    if legacy then
        if exists(base .. ".deleted") then return false, "no config named " .. name end
        path, importedTitle = legacyPath(name)
        if not path then return false, "no config named " .. name end
    end
    local data, readError = readDocument(path)
    if not data then return false, readError end
    if not legacy then
        if data.version ~= 1 then return false, "unsupported config version" end
        data = data.flags
    end
    if not validFlags(data) then return false, "invalid config values or limits exceeded" end

    -- Validate everything before firing callbacks. Ignore flags belonging to absent controls.
    local order, targets = { {}, {} }, {}
    for flag, value in pairs(data) do
        local element = self.Flags[flag]
        if element and not element._destroyed and SAVEABLE[element.Kind] and type(element.Set) == "function" then
            if not validValue(element, value) then return false, "invalid value for " .. flag end
            targets[flag] = element
            table.insert(order[element.Kind == "Toggle" and 2 or 1], flag)
        end
    end
    local failed = {}
    for _, pass in ipairs(order) do
        table.sort(pass)
        for _, flag in ipairs(pass) do
            local element = self.Flags[flag]
            if element == targets[flag] and not element._destroyed then
                local ok, result = pcall(element.Set, element, data[flag])
                if not ok or result == false then table.insert(failed, flag) end
            else
                table.insert(failed, flag)
            end
        end
    end
    if #failed > 0 then return false, "could not apply: " .. table.concat(failed, ", ") end
    if legacy and type(writefile) == "function" and not exists(base .. ".json") then
        local saved, reason = writeDocument(CONFIG_DIR, base .. ".json", { version = 1, flags = data })
        if saved and importedTitle then
            local dir = "igkii/imports/" .. importedTitle
            saved, reason = writeDocument(dir, dir .. "/" .. name .. ".json", { gameId = GAME_SCOPE })
        end
        if not saved then warn("[igkii] legacy config loaded; import incomplete: " .. tostring(reason)) end
    end
    return true
end

function Library:ListConfigs()
    local names, current, legacy, deleted = {}, {}, {}, {}
    if type(listfiles) ~= "function" then return names end
    local function scan(directory, title)
        local ok, files = pcall(listfiles, directory)
        if not ok or type(files) ~= "table" then return end
        for _, path in ipairs(files) do
            local name, ext = tostring(path):match("([^/\\]+)%.(%a+)$")
            if safeName(name) and name:sub(1, 1) ~= "_" and exists(path) then
                if ext == "lua" and (not title or availableToGame(title, name)) then
                    legacy[name] = true
                elseif directory == CONFIG_DIR then
                    if ext == "json" then current[name] = true end
                    if ext == "deleted" then deleted[name] = true end
                end
            end
        end
    end
    scan(CONFIG_DIR)
    local title = legacyTitle()
    if title then scan("igkii/configs/" .. title, title) end
    for name in pairs(legacy) do
        if not deleted[name] then current[name] = true end
    end
    for name in pairs(current) do table.insert(names, name) end
    table.sort(names)
    return names
end

local function readAutoLoad()
    local path = AUTOLOAD_BASE .. ".json"
    if not exists(path) then path = AUTOLOAD_BASE .. ".lua" end
    if not exists(path) then return { accounts = {} } end
    local data, err = readDocument(path)
    if not data then return nil, err end
    if type(data.accounts) ~= "table" or (data.all ~= nil and not safeName(data.all)) then
        return nil, "invalid auto-load settings"
    end
    for id, config in pairs(data.accounts) do
        if type(id) ~= "string" or not id:match("^%-?%d+$") or not safeName(config) then
            return nil, "invalid account auto-load settings"
        end
    end
    return { all = data.all, accounts = data.accounts }
end

function Library:DeleteConfig(name)
    local valid, err = safeName(name)
    if not valid then return false, err end
    local base = CONFIG_DIR .. "/" .. name
    local json = exists(base .. ".json")
    local legacy = not exists(base .. ".deleted") and legacyPath(name)
    if not json and not legacy then return false, "no config named " .. name end
    if json and type(delfile) ~= "function" then return false, "file deletion is unavailable" end
    if legacy then
        local marked, reason = writeDocument(CONFIG_DIR, base .. ".deleted", { deleted = true })
        if not marked then return false, reason end
    end
    if json then
        local ok, result = pcall(delfile, base .. ".json")
        if not ok or result == false then return false, "could not delete " .. name end
    end

    -- The file is shared across accounts. Keep every unrelated preference intact.
    local data, readError = readAutoLoad()
    if not data then return true, readError end
    local changed = data.all == name
    if changed then data.all = nil end
    for id, choice in pairs(data.accounts) do
        if choice == name then
            data.accounts[id] = nil
            changed = true
        end
    end
    if changed then
        local ok, reason = writeDocument(AUTOLOAD_DIR, AUTOLOAD_BASE .. ".json", data)
        if not ok then return true, reason end
    end
    return true
end

-- Move between scopes in one write so a failed update cannot erase the old choice.
function Library:SetAutoLoad(name, scope, previousScope)
    if name ~= nil then
        local valid, err = safeName(name)
        if not valid then return false, err end
    end
    local data, err = readAutoLoad()
    if not data then return false, err end
    if previousScope == "account" then data.accounts[ACCOUNT] = nil end
    if previousScope == "all" then data.all = nil end
    if scope == "all" then
        data.all = name
    else
        data.accounts[ACCOUNT] = name
    end
    return writeDocument(AUTOLOAD_DIR, AUTOLOAD_BASE .. ".json", data)
end

-- Resolve the selected config and its scope.
function Library:GetAutoLoad()
    local data, err = readAutoLoad()
    if not data then return nil, nil, err end
    local own = data.accounts[ACCOUNT]
    if own then
        return own, "account"
    end
    if data.all then
        return data.all, "all"
    end
    return nil
end

-- Queue a one-time config load for the next window start or rejoin.
function Library:SetRejoinConfig(name)
    local valid, err = safeName(name)
    if not valid then return false, err end
    return writeDocument(REJOIN_DIR, REJOIN_PATH, { config = name, account = ACCOUNT })
end

function Library:RunAutoLoad()
    local path = exists(REJOIN_PATH) and REJOIN_PATH or REJOIN_BASE .. ".lua"
    if exists(path) then
        local data, readError = readDocument(path)
        if not data then return false, readError end
        if data.account == ACCOUNT then
            local okRejoin, errRejoin = self:LoadConfig(data.config)
            if okRejoin then
                local deleted, result = pcall(delfile, path)
                if not deleted or result == false then
                    warn("[igkii] could not clear the one-time config")
                end
            end
            return okRejoin, okRejoin and data.config or errRejoin, "rejoin"
        end
    end
    local name, scope, readError = Library:GetAutoLoad()
    if not name then
        return false, readError
    end
    local ok, err = self:LoadConfig(name)
    return ok, ok and name or err, scope
end

-- Elements
local Tab = {}
Tab.__index = Tab

local ALIASES = {
    Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default",
    Increment = "Step", PlaceholderText = "Placeholder", CurrentOption = "Default",
    CurrentKeybind = "Default",
}

local function normalize(source)
    local opts = {}
    if type(source) == "string" then
        opts.Name = source
    elseif type(source) == "table" then
        for key, value in pairs(source) do
            opts[key] = value
        end
        for alias, target in pairs(ALIASES) do
            if opts[alias] ~= nil and opts[target] == nil then
                opts[target] = opts[alias]
            end
        end
    end
    return opts
end

local function metricsOf(tab)
    return tab._metrics or METRICS.Card
end

local function rootTab(tab)
    while tab._groupbox do
        tab = tab.Parent
    end
    return tab
end

local function rowControlWidth(frame, window)
    local width = frame.AbsoluteSize.X / window.Scale.Scale
    return math.clamp(math.floor(width * 0.48), 90, 220)
end

function Tab:_nextOrder()
    self._order = self._order + 1
    return self._order
end

local function card(tab, className, height)
    local compact = metricsOf(tab).Compact
    local props = {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = compact and 1 or 0,
        BorderSizePixel = 0,
        LayoutOrder = tab:_nextOrder(),
        Parent = tab.List,
    }
    if className == "TextButton" then
        props.AutoButtonColor = false
        props.Text = ""
    end
    local frame = create(className, props) :: GuiObject
    frame:SetAttribute("NoDrag", true)
    corner(frame, UDim.new(0, 10))
    local frameStroke = stroke(frame, Theme.Stroke, compact and 1 or 0.26)
    if compact then
        frameStroke:SetAttribute("Hidden", true)
    end
    return frame, frameStroke
end

local function titleDesc(parent, name, desc, rightReserve, metrics)
    metrics = metrics or METRICS.Card
    local title, descLabel
    if desc then
        local top = math.floor((metrics.DescHeight - (metrics.DescGap + metrics.DescLine)) / 2)
        title = label({
            Position = UDim2.fromOffset(14, top),
            Size = UDim2.new(1, -(14 + rightReserve), 0, metrics.TitleHeight),
            Text = name,
            TextSize = metrics.TextSize,
            Parent = parent,
        })
        descLabel = label({
            Position = UDim2.fromOffset(14, top + metrics.DescGap),
            Size = UDim2.new(1, -(14 + rightReserve), 0, metrics.DescLine),
            Text = desc,
            TextSize = metrics.DescSize,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = parent,
        })
    else
        title = label({
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -(14 + rightReserve), 1, 0),
            Text = name,
            TextSize = metrics.TextSize,
            Parent = parent,
        })
    end
    return title, descLabel
end

local function beginElement(tab, opts, className, rightReserve, fallbackName)
    opts = normalize(opts)
    local metrics = metricsOf(tab)
    local height = opts.Desc and metrics.DescHeight or metrics.Height
    local frame, frameStroke = card(tab, className or "Frame", height)
    hoverStroke(frame, frameStroke)
    local title, descLabel
    if rightReserve then
        title, descLabel = titleDesc(frame, opts.Name or fallbackName, opts.Desc, rightReserve, metrics)
    end
    return opts, frame, frameStroke, title, descLabel
end

local function reserveRight(title, descLabel, width)
    if title then
        title.Size = UDim2.new(1, -(14 + width), title.Size.Y.Scale, title.Size.Y.Offset)
    end
    if descLabel then
        descLabel.Size = UDim2.new(1, -(14 + width), 0, descLabel.Size.Y.Offset)
    end
end

local function removeItem(list, item)
    local index = table.find(list, item)
    if index then table.remove(list, index) end
end

-- Library.Flags exposes the newest live owner for compatibility. Window configs
-- use the window's own registry, including when several windows reuse a flag.
local flagOwners = {}
local pendingIntro = {}

local function registerFlag(window, flag, element)
    local owners = flagOwners[flag] or {}
    flagOwners[flag] = owners
    local record = { window = window, element = element }
    table.insert(owners, record)
    window.Flags[flag] = element
    Library.Flags[flag] = element
    return function()
        removeItem(owners, record)
        if window.Flags[flag] == element then
            window.Flags[flag] = nil
            for index = #owners, 1, -1 do
                if owners[index].window == window then
                    window.Flags[flag] = owners[index].element
                    break
                end
            end
        end
        if Library.Flags[flag] == element then
            Library.Flags[flag] = owners[#owners] and owners[#owners].element or nil
        end
        if #owners == 0 then flagOwners[flag] = nil end
    end
end

local function finishElement(tab, opts, element, frame, kind)
    local window = tab.Window
    local releaseFlag, entry
    element.Frame = frame
    element.Kind = kind
    window._elements[element] = true
    table.insert(tab._items, element)
    if opts.Flag then
        releaseFlag = registerFlag(window, opts.Flag, element)
    end
    if element.Set then
        local set = element.Set
        function element:Set(...)
            if self._destroyed then return false, "control was destroyed" end
            return set(self, ...)
        end
    end
    function element:SetVisible(value)
        if self._destroyed then return end
        pendingIntro[frame] = nil
        frame.Visible = value == true
        if not frame.Visible then
            if self.Open and self.SetOpen then self:SetOpen(false) end
            if self._cancelCapture then self._cancelCapture() end
        end
    end
    local function release()
        if element._destroyed then return end
        element._destroyed = true
        pendingIntro[frame] = nil
        window._elements[element] = nil
        if releaseFlag then
            releaseFlag()
            releaseFlag = nil
        end
        if entry then removeItem(window._searchIndex, entry) end
        removeItem(tab._items, element)
        if element.Open and element.SetOpen then element:SetOpen(false) end
        if element._cleanup then element._cleanup() end
    end
    frame.Destroying:Connect(function()
        if element._destroyed then return end
        forgetTree(frame)
        release()
    end)
    function element:Destroy()
        if self._destroyed then return end
        release()
        destroyUI(frame)
    end
    if opts.Name and kind ~= "Section" and kind ~= "Label" and window._searchIndex then
        entry = {
            Name = opts.Name,
            Desc = opts.Desc,
            Tab = rootTab(tab),
            Frame = frame,
            Group = tab._groupbox and tab.Name or nil,
        }
        table.insert(window._searchIndex, entry)
    end
    if opts.Visible == false then
        frame.Visible = false
    end
    return element
end

-- Section heading with a trailing divider.
function Tab:Section(text)
    if type(text) == "table" then
        text = text.Name or text.Title or ""
    end
    local inset = metricsOf(self).Compact and 14 or 4
    local holder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List,
    })
    local text_ = label({
        Position = UDim2.fromOffset(inset, 9),
        Size = UDim2.new(0, 0, 0, 15),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = string.upper(text),
        TextSize = 11,
        FontFace = Fonts.Bold,
        TextColor3 = Theme.Muted,
        TextTruncate = Enum.TextTruncate.None,
        Parent = holder,
    })
    local ruleInset = inset == 2 and 0 or inset
    local rule = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -ruleInset, 0, 16),
        Size = UDim2.new(1, -12, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        Parent = holder,
    })
    local function fitRule()
        rule.Size = UDim2.new(1, -(text_.AbsoluteSize.X / self.Window.Scale.Scale + inset + 12 + ruleInset), 0, 1)
    end
    text_:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRule)
    task.defer(fitRule)
    return finishElement(self, {}, {
        Set = function(_, value)
            text_.Text = string.upper(value)
        end,
    }, holder, "Section")
end

function Tab:Label(opts)
    opts = normalize(opts)
    local compact = metricsOf(self).Compact
    local frame = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List,
    })
    padding(frame, 14, 14, 6, 6)
    local text_ = label({
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = opts.Name or opts.Text or "",
        TextSize = compact and 12 or 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        Parent = frame,
    })
    return finishElement(self, opts, {
        Set = function(_, value)
            text_.Text = tostring(value)
        end,
    }, frame, "Label")
end

-- Read-only label and value row.
function Tab:Status(opts)
    opts = normalize(opts)
    local metrics = metricsOf(self)
    local frame, frameStroke = card(self, "Frame", metrics.Height)
    hoverStroke(frame, frameStroke)
    local value = label({
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 0),
        Size = UDim2.new(0.55, 0, 1, 0),
        Text = tostring(opts.Default or "-"),
        TextSize = metrics.TextSize,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = frame,
    })
    label({
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(0.45, -14, 1, 0),
        Text = opts.Name or "Status",
        TextSize = metrics.TextSize,
        Parent = frame,
    })
    return finishElement(self, opts, {
        Set = function(_, text, color)
            value.Text = tostring(text)
            if color then
                tween(value, { TextColor3 = color }, 0.25)
            end
        end,
    }, frame, "Status")
end

-- Button row used in groupboxes and pages.
local function rowButton(tab, opts)
    local primary = opts.Style == "Primary"
    local boxHeight = TOUCH and 34 or 28
    local height = boxHeight + 8 + (opts.Desc and 16 or 0)
    local button = card(tab, "TextButton", height)

    local box = create("Frame", {
        Position = UDim2.fromOffset(14, 4),
        Size = UDim2.new(1, -28, 0, boxHeight),
        BackgroundColor3 = primary and Theme.Accent or Theme.Surface3,
        BackgroundTransparency = primary and 0.12 or 0.45,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = button,
    })
    corner(box, UDim.new(0, 9))
    local boxStroke = stroke(box, primary and Theme.Accent or Theme.Stroke, primary and 0.32 or 0.22)

    local row = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Parent = box,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
        Parent = row,
    })
    if opts.Icon then
        iconImage(row, opts.Icon, primary and Theme.AccentDark or Theme.Accent, 14, { LayoutOrder = 1 })
    end
    local title = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = opts.Name or "Button",
        TextSize = 13,
        TextColor3 = primary and Theme.AccentDark or Theme.Text,
        TextTruncate = Enum.TextTruncate.None,
        LayoutOrder = 2,
        Parent = row,
    })
    if opts.Desc then
        label({
            Position = UDim2.fromOffset(14, boxHeight + 6),
            Size = UDim2.new(1, -28, 0, 14),
            Text = opts.Desc,
            TextSize = 12,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = button,
        })
    end

    local restBg = primary and 0.12 or 0.45
    button.MouseEnter:Connect(function()
        tween(box, { BackgroundTransparency = primary and 0 or 0.2 }, 0.12)
        tween(boxStroke, primary and { Transparency = 0 } or { Color = Theme.StrokeHover }, 0.12)
    end)
    button.MouseLeave:Connect(function()
        tween(box, { BackgroundTransparency = restBg }, 0.25)
        tween(boxStroke, primary and { Transparency = 0.4 } or { Color = Theme.Stroke }, 0.25)
    end)
    button.MouseButton1Click:Connect(function()
        ripple(box)
        safeCall(opts.Callback)
    end)

    return finishElement(tab, opts, {
        SetText = function(_, value)
            title.Text = value
        end,
    }, button, "Button")
end

function Tab:Button(opts)
    opts = normalize(opts)
    if metricsOf(self).Compact then
        return rowButton(self, opts)
    end
    local primary = opts.Style == "Primary"
    local height = opts.Desc and CARD_HEIGHT_DESC or CARD_HEIGHT
    local button, buttonStroke = card(self, "TextButton", height)
    button.ClipsDescendants = true

    if primary then
        tween(button, { BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.12 }, 0)
        tween(buttonStroke, { Color = Theme.Accent }, 0)
        buttonStroke.Transparency = 0.4
        button.MouseEnter:Connect(function()
            tween(button, { BackgroundTransparency = 0 }, 0.12)
            tween(buttonStroke, { Transparency = 0 }, 0.12)
        end)
        button.MouseLeave:Connect(function()
            tween(button, { BackgroundTransparency = 0.12 }, 0.25)
            tween(buttonStroke, { Transparency = 0.4 }, 0.25)
        end)
    else
        hoverStroke(button, buttonStroke)
    end

    local textColor = primary and Theme.AccentDark or Theme.Text
    local title = titleDesc(button, opts.Name or "Button", opts.Desc, 30)
    if primary then
        for _, child in ipairs(button:GetChildren()) do
            if child:IsA("TextLabel") then
                tween(child, { TextColor3 = textColor }, 0)
            end
        end
    end
    label({
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(16, 20),
        Text = "›",
        TextSize = 22,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextColor3 = primary and Theme.AccentDark or Theme.Muted,
        TextTruncate = Enum.TextTruncate.None,
        Parent = button,
    })

    button.MouseButton1Click:Connect(function()
        ripple(button)
        safeCall(opts.Callback)
    end)

    return finishElement(self, opts, {
        SetText = function(_, value)
            title.Text = value
        end,
    }, button, "Button")
end

function Tab:Toggle(opts)
    local button, buttonStroke
    opts, button, buttonStroke = beginElement(self, opts, "TextButton", 56, "Toggle")

    local pillW = TOUCH and 46 or 40
    local knobSize = TOUCH and 18 or 16
    local pill = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(pillW, TOUCH and 24 or 20),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = button,
    })
    corner(pill, UDim.new(1, 0))
    stroke(pill, Theme.Stroke)

    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(knobSize, knobSize),
        BackgroundColor3 = Theme.Muted,
        BorderSizePixel = 0,
        Parent = pill,
    })
    corner(knob, UDim.new(1, 0))
    local pillGlow = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 24, 1, 24),
        BackgroundTransparency = 1,
        Image = Assets.Glow,
        ImageColor3 = Theme.Accent,
        ImageTransparency = 1,
        ZIndex = 0,
        Parent = pill,
    })

    local self_: any = { Value = opts.Default == true }

    local function render(animate)
        local on = self_.Value
        local duration = animate and 0.25 or 0
        tween(pill, { BackgroundColor3 = on and Theme.Accent or Theme.Surface3 }, duration)
        tween(pillGlow, { ImageTransparency = on and 0.75 or 1 }, duration)
        tween(knob, {
            Position = on and UDim2.new(0, pillW - 3 - knobSize, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = on and Theme.AccentDark or Theme.Muted,
        }, duration, Enum.EasingStyle.Back)
        if animate then
            tween(knob, { Size = UDim2.fromOffset(knobSize + 4, knobSize - 2) }, 0.08)
            task.delay(0.08, function()
                if self_._destroyed then return end
                tween(knob, { Size = UDim2.fromOffset(knobSize, knobSize) }, 0.2, Enum.EasingStyle.Back)
            end)
        end
    end

    local fromClick = false
    function self_:Set(value, silent)
        value = value == true
        if value == self_.Value then
            return true
        end
        self_.Value = value
        render(true)
        if not fromClick then
            flashStroke(buttonStroke)
        end
        if not silent then
            return safeCall(opts.Callback, value)
        end
        return true
    end

    function self_:Get()
        return self_.Value
    end

    render(false)
    button.MouseButton1Click:Connect(function()
        fromClick = true
        self_:Set(not self_.Value)
        fromClick = false
    end)

    local handle = finishElement(self, opts, self_, button, "Toggle")
    if self_.Value then
        safeCall(opts.Callback, true)
    end
    return handle
end

function Tab:Slider(opts)
    opts = normalize(opts)
    local min = opts.Min or 0
    local max = opts.Max or 100
    local step = opts.Step or 1
    local suffix = opts.Suffix or ""
    local numbers = numberFormat(min, max, step)

    local metrics = metricsOf(self)
    local compact = metrics.Compact
    local height = metrics.Slider
    local frame, frameStroke = card(self, "Frame", height)
    hoverStroke(frame, frameStroke)
    if opts.Desc then
        self.Window:_attachTooltip(frame, opts.Desc)
    end

    label({
        Position = UDim2.fromOffset(14, compact and 5 or 12),
        Size = UDim2.new(1, -120, 0, 18),
        Text = opts.Name or "Slider",
        TextSize = metrics.TextSize,
        Parent = frame,
    })

    local valueChip = create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, compact and -14 or -10, 0, compact and 2 or 9),
        Size = UDim2.fromOffset(40, 24),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = frame,
    })
    corner(valueChip, UDim.new(0, 6))
    local chipStroke = stroke(valueChip)
    local valueLabel = label({
        Size = UDim2.new(1, 0, 1, 0),
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Parent = valueChip,
    })
    local valueBox = create("TextBox", {
        Position = UDim2.fromOffset(9, 0),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 13,
        FontFace = Fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Visible = false,
        Parent = valueChip,
    }) :: TextBox
    create("UISizeConstraint", { MinSize = Vector2.new(14, 0), Parent = valueBox })
    local suffixLabel = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = suffix,
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextTruncate = Enum.TextTruncate.None,
        Visible = false,
        Parent = valueChip,
    })
    local chipButton = create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 2,
        Parent = valueChip,
    })
    local editing = false
    local function fitChip(instant)
        if not frame.Parent then return end
        local width
        if editing then
            width = 9 + valueBox.AbsoluteSize.X / self.Window.Scale.Scale + suffixLabel.TextBounds.X + 9
            suffixLabel.Position = UDim2.fromOffset(9 + valueBox.AbsoluteSize.X / self.Window.Scale.Scale, 0)
        else
            width = valueLabel.TextBounds.X + 18
        end
        width = math.max(width, 36)
        if instant then
            valueChip.Size = UDim2.fromOffset(width, 24)
        else
            tween(valueChip, { Size = UDim2.fromOffset(width, 24) }, 0.2)
        end
    end
    valueLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
        if not editing then
            fitChip(false)
        end
    end)
    valueBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if editing then
            fitChip(false)
        end
    end)

    local track = create("Frame", {
        Position = UDim2.new(0, 14, 0, height - (compact and 13 or 18)),
        Size = UDim2.new(1, -28, 0, 6),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(track, UDim.new(1, 0))
    local fill = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(fill, UDim.new(1, 0))

    local knobGlow = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1,
        Image = Assets.Glow,
        ImageColor3 = Theme.Accent,
        ImageTransparency = 0.85,
        ZIndex = 2,
        Parent = track,
    })
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(13, 13),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = track,
    })
    corner(knob, UDim.new(1, 0))

    local hit = create("TextButton", {
        Position = UDim2.new(0, 8, 0, height - (compact and 13 or 18) - (TOUCH and 19 or 13)),
        Size = UDim2.new(1, -16, 0, TOUCH and 40 or 28),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
        Parent = frame,
    })

    local initial = tonumber(opts.Default)
    local self_: any = { Value = finite(initial) and initial or min }
    local dragging = false
    chipButton.MouseEnter:Connect(function()
        tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
    end)
    chipButton.MouseLeave:Connect(function()
        if not valueBox:IsFocused() then
            tween(chipStroke, { Color = Theme.Stroke }, 0.2)
        end
    end)
    chipButton.MouseButton1Click:Connect(function()
        editing = true
        valueBox.Text = numbers.format(self_.Value)
        valueLabel.Visible = false
        valueBox.Visible = true
        suffixLabel.Visible = suffix ~= ""
        chipButton.Visible = false
        tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
        valueBox:CaptureFocus()
        task.defer(fitChip, false)
    end)
    valueBox.FocusLost:Connect(function()
        local typed = tonumber(valueBox.Text)
        editing = false
        valueBox.Visible = false
        suffixLabel.Visible = false
        valueLabel.Visible = true
        chipButton.Visible = true
        tween(chipStroke, { Color = Theme.Stroke }, 0.2)
        if typed then
            self_:Set(typed)
        end
        fitChip(false)
    end)
    hit.MouseEnter:Connect(function()
        if not dragging then
            tween(knobGlow, { ImageTransparency = 0.78, Size = UDim2.fromOffset(34, 34) }, 0.15)
        end
    end)
    hit.MouseLeave:Connect(function()
        if not dragging then
            tween(knobGlow, { ImageTransparency = 0.85, Size = UDim2.fromOffset(28, 28) }, 0.2)
        end
    end)

    local snap = numbers.snap

    local function fraction()
        return (max - min) == 0 and 0 or (self_.Value - min) / (max - min)
    end

    local function moveTo(frac, duration, style)
        style = style or Enum.EasingStyle.Linear
        tween(fill, { Size = UDim2.new(frac, 0, 1, 0) }, duration, style)
        tween(knob, { Position = UDim2.new(frac, 0, 0.5, 0) }, duration, style)
        tween(knobGlow, { Position = UDim2.new(frac, 0, 0.5, 0) }, duration, style)
    end

    local function render(duration, style)
        moveTo(fraction(), duration, style)
        valueLabel.Text = numbers.format(self_.Value) .. suffix
    end

    local function settleTo(previousFrac)
        local target = fraction()
        local width = math.max(track.AbsoluteSize.X, 1)
        local overshoot = (target >= previousFrac and 1 or -1) * (5 / width)
        moveTo(math.clamp(target + overshoot, 0, 1), 0.22, Enum.EasingStyle.Quint)
        task.delay(0.22, function()
            if not dragging and not self_._destroyed then
                moveTo(fraction(), 0.18, Enum.EasingStyle.Quint)
            end
        end)
        valueLabel.Text = numbers.format(self_.Value) .. suffix
    end

    local function bounceKnob()
        tween(knob, { Size = UDim2.fromOffset(14, 12) }, 0.08)
        tween(knobGlow, { Size = UDim2.fromOffset(32, 32), ImageTransparency = 0.78 }, 0.12)
        task.delay(0.1, function()
            if self_._destroyed then return end
            tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.25, Enum.EasingStyle.Quint)
            tween(knobGlow, { Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.85 }, 0.25)
        end)
    end

    function self_:Set(value, silent)
        value = tonumber(value)
        if not finite(value) then return false, "expected a finite number" end
        value = snap(value)
        if value == self_.Value then
            return true
        end
        local previousFrac = fraction()
        self_.Value = value
        if dragging then
            render(0.05)
        else
            settleTo(previousFrac)
            bounceKnob()
            flashStroke(frameStroke)
        end
        if not silent then
            return safeCall(opts.Callback, value)
        end
        return true
    end

    function self_:Get()
        return self_.Value
    end

    local function updateFromX(x)
        local frac = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        self_:Set(min + (max - min) * frac)
    end

    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            tween(knob, { Size = UDim2.fromOffset(16, 16) }, 0.15, Enum.EasingStyle.Back)
            tween(knobGlow, { Size = UDim2.fromOffset(44, 44), ImageTransparency = 0.7 }, 0.15)
            updateFromX(pointerPosition().X)
        end
    end)

    local stopChanged = self.Window:_listen("Changed", function(input)
        if dragging and isMove(input) then
            updateFromX(pointerPosition().X)
        end
    end)
    local stopEnded = self.Window:_listen("Ended", function(input)
        if dragging and isPress(input) then
            dragging = false
            tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.2)
            tween(knobGlow, { Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.85 }, 0.2)
            safeCall(opts.OnRelease, self_.Value)
        end
    end)

    self_._cleanup = function()
        dragging = false
        stopChanged()
        stopEnded()
    end
    self_.Value = snap(self_.Value)
    render(0)
    task.defer(fitChip, true)
    local handle = finishElement(self, opts, self_, frame, "Slider")
    safeCall(opts.OnInit, self_.Value)
    return handle
end

function Tab:Input(opts)
    local frame, frameStroke, titleLabel, descLabel
    opts, frame, frameStroke, titleLabel, descLabel = beginElement(self, opts, "Frame", 184, "Input")
    local metrics = metricsOf(self)
    local compact = metrics.Compact
    local boxHeight = compact and metrics.Chip + 2 or 30

    local boxHolder = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, compact and -14 or -10, 0.5, 0),
        Size = UDim2.fromOffset(120, boxHeight),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = frame,
    })
    corner(boxHolder, UDim.new(0, 6))
    local boxStroke = stroke(boxHolder)
    local box = create("TextBox", {
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -16, 1, 0),
        BackgroundTransparency = 1,
        Text = tostring(opts.Default or ""),
        PlaceholderText = opts.Placeholder or "",
        PlaceholderColor3 = Theme.Muted,
        TextColor3 = Theme.Text,
        TextSize = compact and 13 or 14,
        FontFace = Fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = true,
        Parent = boxHolder,
    })

    local lastText = box.Text
    local focused = false
    local function fitBox(instant)
        if not frame.Parent then return end
        local width
        if compact then
            width = rowControlWidth(frame, self.Window) * 0.75
        else
            width = 130
        end
        width = math.max(math.floor(width), 90) + (focused and 8 or 0)
        reserveRight(titleLabel, descLabel, width + (compact and 24 or 20))
        if instant then
            boxHolder.Size = UDim2.fromOffset(width, boxHeight)
        else
            tween(boxHolder, { Size = UDim2.fromOffset(width, boxHeight) }, 0.18)
        end
    end
    local lastWidth = 0
    frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if frame.AbsoluteSize.X ~= lastWidth then
            lastWidth = frame.AbsoluteSize.X
            fitBox(true)
        end
    end)
    task.defer(fitBox, true)

    box.Focused:Connect(function()
        focused = true
        tween(boxStroke, { Color = Theme.StrokeHover }, 0.15)
        fitBox(false)
    end)
    box.FocusLost:Connect(function(enterPressed)
        focused = false
        tween(boxStroke, { Color = Theme.Stroke }, 0.15)
        fitBox(false)
        if opts.Numeric then
            local number = tonumber(box.Text)
            if not finite(number) then
                box.Text = lastText
                return
            end
            lastText = box.Text
            safeCall(opts.Callback, number, enterPressed)
            return
        end
        lastText = box.Text
        safeCall(opts.Callback, box.Text, enterPressed)
    end)

    return finishElement(self, opts, {
        _validate = function(value)
            if opts.Numeric then return finite(value) end
            return type(value) == "string"
        end,
        Set = function(_, newValue, silent)
            if opts.Numeric then
                newValue = tonumber(newValue)
                if not finite(newValue) then return false, "expected a finite number" end
            else
                newValue = tostring(newValue)
            end
            local changed = lastText ~= tostring(newValue)
            box.Text = tostring(newValue)
            lastText = box.Text
            if not changed then return true end
            flashStroke(frameStroke)
            if not silent then return safeCall(opts.Callback, newValue, false) end
            return true
        end,
        Get = function()
            if opts.Numeric then
                return tonumber(box.Text)
            end
            return box.Text
        end,
    }, frame, "Input")
end

-- Dropdown: compact value chip with a floating options list.
-- Multi = true turns it into a multi-select: the list stays open, every row has a checkbox,
-- Value / Get() is an array of the picked options and Callback receives that array.
-- Extra multi options: Default = { "a", "b" }, EmptyText ("None"), AllText ("All"), Actions = false (hide Select all / Clear).
function Tab:Dropdown(opts)
    local frame, frameStroke, titleLabel, descLabel
    opts, frame, frameStroke, titleLabel, descLabel = beginElement(self, opts, "TextButton", 170, "Dropdown")
    local window = self.Window
    local metrics = metricsOf(self)
    local compact = metrics.Compact
    local options = opts.Options or {}
    local multi = opts.Multi == true
    local emptyText = opts.EmptyText or (multi and "None" or "")
    local current = nil
    local picked = {}

    if multi then
        local default = opts.Default
        if type(default) == "table" then
            for _, value in ipairs(default) do
                picked[value] = true
            end
        elseif default ~= nil then
            picked[default] = true
        end
    else
        current = opts.Default or options[1]
    end

    local function pickedList()
        local list = {}
        for _, option in ipairs(options) do
            if picked[option] then
                table.insert(list, option)
            end
        end
        return list
    end

    local function valueText()
        if not multi then
            return (current == nil or current == "") and emptyText or tostring(current)
        end
        local list = pickedList()
        if #list == 0 then
            return emptyText
        end
        if #list == #options and #options > 1 then
            return opts.AllText or "All"
        end
        if #list == 1 then
            return tostring(list[1])
        end
        return #list .. " selected"
    end

    local chip = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, compact and -14 or -10, 0.5, 0),
        Size = UDim2.fromOffset(130, metrics.Chip + 2),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(chip, UDim.new(0, 6))
    local chipStroke = stroke(chip)
    local valueLabel = label({
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -32, 1, 0),
        Text = valueText(),
        TextSize = compact and 13 or 14,
        FontFace = Fonts.Regular,
        Parent = chip,
    })
    local arrow = label({
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        Text = "›",
        TextSize = 20,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Rotation = 90,
        Parent = chip,
    })

    local function fitChip()
        if not frame.Parent then return end
        local width = math.clamp(math.floor(frame.AbsoluteSize.X / window.Scale.Scale * 0.46), 110, 200)
        chip.Size = UDim2.fromOffset(width, metrics.Chip + 2)
        reserveRight(titleLabel, descLabel, width + 24)
    end
    frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitChip)
    task.defer(fitChip)

    local self_: any = { Value = multi and pickedList() or current, Open = false }
    local popupClose: any = nil
    self_._validate = function(value)
        if not multi then return table.find(options, value) ~= nil end
        if type(value) ~= "table" then return false end
        for _, item in ipairs(value) do
            if not table.find(options, item) then return false end
        end
        return true
    end

    local function setValue(value, silent)
        self_.Value = value
        valueLabel.Text = (value == nil or value == "") and emptyText or tostring(value)
        if not silent then
            return safeCall(opts.Callback, value)
        end
        return true
    end

    local function refreshMulti()
        self_.Value = pickedList()
        valueLabel.Text = valueText()
    end

    local function setMulti(value, silent)
        picked = {}
        if type(value) == "table" then
            for _, item in ipairs(value) do
                picked[item] = true
            end
        elseif value ~= nil then
            picked[value] = true
        end
        refreshMulti()
        if not silent then
            return safeCall(opts.Callback, self_.Value)
        end
        return true
    end

    function self_:Set(value, silent)
        if multi then
            flashStroke(frameStroke)
            return setMulti(value, silent)
        end
        if value == self_.Value then
            return true
        end
        flashStroke(frameStroke)
        return setValue(value, silent)
    end
    function self_:Get()
        if multi then
            return pickedList()
        end
        return self_.Value
    end
    function self_:IsSelected(option)
        if multi then
            return picked[option] == true
        end
        return self_.Value == option
    end
    function self_:SetOpen(state)
        if not state and popupClose then
            popupClose()
        end
    end

    local function open()
        -- Close other dropdowns immediately; avoid popup exit animations.
        if window._dropdown then
            window._dropdown()
        end

        local body = window.Body
        local scale = window.Scale.Scale
        local overlay = create("TextButton", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 60,
            Parent = body,
        })

        local optionH = metrics.Option
        local actionRows = (multi and opts.Actions ~= false and #options > 0) and 2 or 0
        local rowCount = #options + actionRows
        local rows = math.min(rowCount, 7)
        -- Keep an empty Saved Configs list blank while allowing it to open.
        local height = (rowCount > 0)
            and (rows * optionH + math.max(rows - 1, 0) * 2 + 12)
            or (optionH + 12)
        local abs = (chip.AbsolutePosition - body.AbsolutePosition) / scale
        local bodyWidth = body.AbsoluteSize.X / scale
        local bodyHeight = body.AbsoluteSize.Y / scale
        local maxWidth = math.max(bodyWidth - 16, 96)
        local width = math.min(math.max(chip.AbsoluteSize.X / scale, 130), maxWidth)
        local maxHeight = math.max(bodyHeight - 16, optionH + 12)
        height = math.min(height, maxHeight)
        local x = math.clamp(abs.X + chip.AbsoluteSize.X / scale - width, 8, math.max(8, bodyWidth - width - 8))
        local y = abs.Y + chip.AbsoluteSize.Y / scale + 6
        if y + height > bodyHeight - 8 then
            y = abs.Y - height - 6
        end
        y = math.clamp(y, 8, math.max(8, bodyHeight - height - 8))

        local popup = create("Frame", {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(width, height),
            BackgroundColor3 = Theme.Background,
            BorderSizePixel = 0,
            ZIndex = 61,
            Parent = overlay,
        })
        corner(popup, UDim.new(0, 10))
        stroke(popup, Theme.Stroke)

        local list = create("ScrollingFrame", {
            Position = UDim2.fromOffset(6, 6),
            Size = UDim2.new(1, -12, 1, -12),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Accent,
            ScrollBarImageTransparency = 0.4,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            ZIndex = 62,
            Parent = popup,
        })
        create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 2),
            Parent = list,
        })

        if multi then
            -- Multi-select: rows toggle in place and the popup stays open.
            local refreshers = {}
            local function refreshAll()
                for _, fn in ipairs(refreshers) do
                    fn()
                end
            end
            local order = 0

            local function addAction(text, run)
                order += 1
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, optionH),
                    BackgroundColor3 = Theme.Surface3,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = order,
                    ZIndex = 63,
                    Parent = list,
                })
                corner(row, UDim.new(0, 6))
                label({
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -20, 1, 0),
                    Text = text,
                    TextSize = 13,
                    TextColor3 = Theme.Muted,
                    ZIndex = 64,
                    Parent = row,
                })
                row.MouseEnter:Connect(function()
                    row.BackgroundTransparency = 0.72
                end)
                row.MouseLeave:Connect(function()
                    row.BackgroundTransparency = 1
                end)
                row.MouseButton1Click:Connect(function()
                    run()
                    flashStroke(frameStroke)
                    refreshAll()
                end)
            end

            if actionRows > 0 then
                addAction("Select all", function()
                    local all = {}
                    for _, option in ipairs(options) do
                        table.insert(all, option)
                    end
                    setMulti(all)
                end)
                addAction("Clear", function()
                    setMulti({})
                end)
            end

            for _, option in ipairs(options) do
                order += 1
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, optionH),
                    BackgroundColor3 = Theme.Surface3,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = order,
                    ZIndex = 63,
                    Parent = list,
                })
                corner(row, UDim.new(0, 6))
                local text = label({
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -38, 1, 0),
                    Text = tostring(option),
                    TextSize = 13,
                    TextColor3 = Theme.Text,
                    ZIndex = 64,
                    Parent = row,
                })
                local box = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = Theme.Accent,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 64,
                    Parent = row,
                })
                corner(box, UDim.new(0, 4))
                local boxStroke = stroke(box, Theme.Muted)

                local function refresh()
                    local on = picked[option] == true
                    box.BackgroundTransparency = on and 0 or 1
                    boxStroke.Color = on and Theme.Accent or Theme.Muted
                    text.TextColor3 = on and Theme.Accent or Theme.Text
                    row.BackgroundTransparency = on and 0.58 or 1
                end
                table.insert(refreshers, refresh)
                refresh()

                row.MouseEnter:Connect(function()
                    if not picked[option] then
                        row.BackgroundTransparency = 0.72
                    end
                end)
                row.MouseLeave:Connect(refresh)
                row.MouseButton1Click:Connect(function()
                    picked[option] = (not picked[option]) or nil
                    refreshMulti()
                    safeCall(opts.Callback, self_.Value)
                    flashStroke(frameStroke)
                    refresh()
                end)
            end
        else
            for index, option in ipairs(options) do
                local selected = option == self_.Value
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, optionH),
                    BackgroundColor3 = Theme.Surface3,
                    BackgroundTransparency = selected and 0.58 or 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = index,
                    ZIndex = 63,
                    Parent = list,
                })
                corner(row, UDim.new(0, 6))
                label({
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -30, 1, 0),
                    Text = tostring(option),
                    TextSize = 13,
                    TextColor3 = selected and Theme.Accent or Theme.Text,
                    ZIndex = 64,
                    Parent = row,
                })
                if selected then
                    local dot = create("Frame", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -10, 0.5, 0),
                        Size = UDim2.fromOffset(6, 6),
                        BackgroundColor3 = Theme.Accent,
                        BorderSizePixel = 0,
                        ZIndex = 64,
                        Parent = row,
                    })
                    corner(dot, UDim.new(1, 0))
                end

                -- Use direct property changes instead of hover tweens.
                row.MouseEnter:Connect(function()
                    if not selected then
                        row.BackgroundTransparency = 0.72
                    end
                end)
                row.MouseLeave:Connect(function()
                    if not selected then
                        row.BackgroundTransparency = 1
                    end
                end)
                row.MouseButton1Click:Connect(function()
                    if popupClose then
                        popupClose()
                    end
                    if option ~= self_.Value then
                        setValue(option)
                        flashStroke(frameStroke)
                    end
                end)
            end
        end

        local closed = false
        local closePopup
        closePopup = function()
            if closed then
                return
            end
            closed = true
            self_.Open = false
            if popupClose == closePopup then
                popupClose = nil
            end
            if window._dropdown == closePopup then
                window._dropdown = nil
            end

            -- Close immediately without delayed destruction.
            arrow.Rotation = 90
            arrow.TextColor3 = Theme.Muted
            chipStroke.Color = Theme.Stroke
            if overlay and overlay.Parent then
                destroyUI(overlay)
            end
        end
        popupClose = closePopup
        window._dropdown = closePopup
        overlay.MouseButton1Click:Connect(closePopup)

        self_.Open = true
        arrow.Rotation = 270
        arrow.TextColor3 = Theme.Accent
        chipStroke.Color = Theme.StrokeHover
    end

    frame.MouseButton1Click:Connect(function()
        if self_.Open then
            if popupClose then
                popupClose()
            end
        else
            open()
        end
    end)

    local handle = finishElement(self, opts, self_, frame, "Dropdown")
    safeCall(opts.OnInit, self_.Value)
    return handle
end

local KEY_NAMES = {
    [Enum.KeyCode.LeftControl] = "LCtrl", [Enum.KeyCode.RightControl] = "RCtrl",
    [Enum.KeyCode.LeftShift] = "LShift", [Enum.KeyCode.RightShift] = "RShift",
    [Enum.KeyCode.LeftAlt] = "LAlt", [Enum.KeyCode.RightAlt] = "RAlt",
    [Enum.KeyCode.Return] = "Enter", [Enum.KeyCode.Escape] = "Esc",
    [Enum.KeyCode.Backspace] = "Backspace",
}
local function keyName(keyCode)
    if keyCode == nil then
        return "None"
    end
    return KEY_NAMES[keyCode] or keyCode.Name
end

function Tab:Keybind(opts)
    local frame
    opts, frame = beginElement(self, opts, "TextButton", 110, "Keybind")
    local window = self.Window
    local metrics = metricsOf(self)
    local key = opts.Default
    if type(key) == "string" then
        key = Enum.KeyCode[key]
    end

    local chip = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, metrics.Compact and -14 or -10, 0.5, 0),
        Size = UDim2.fromOffset(0, metrics.Chip),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(chip, UDim.new(0, 6))
    local chipStroke = stroke(chip)
    padding(chip, 10, 10)
    local text_ = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = keyName(key),
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextTruncate = Enum.TextTruncate.None,
        Parent = chip,
    })

    local self_: any = { Value = key }
    local listening = false
    local function stop()
        if not listening then return end
        listening = false
        window._keyCapture = nil
        window._stopCapture = nil
        if not self_._destroyed and not window._destroyed then
            tween(chipStroke, { Color = Theme.Stroke }, 0.2)
            text_.Text = keyName(self_.Value)
        end
    end
    self_._cancelCapture = stop
    self_._cleanup = stop
    function self_:Set(value, silent)
        if type(value) == "string" then
            local ok, parsed = pcall(function() return Enum.KeyCode[value] end)
            if not ok or not parsed then return false, "invalid key name" end
            value = parsed
        end
        if value ~= nil and (typeof(value) ~= "EnumItem" or value.EnumType ~= Enum.KeyCode) then
            return false, "expected a key code"
        end
        self_.Value = value
        text_.Text = keyName(value)
        if not silent then
            return safeCall(opts.OnChanged or opts.Callback, value)
        end
        return true
    end
    function self_:Get()
        return self_.Value
    end
    frame.MouseButton1Click:Connect(function()
        if listening then
            stop()
            return
        end
        if window._stopCapture then window._stopCapture() end
        listening = true
        text_.Text = "..."
        tween(chipStroke, { Color = Theme.Accent }, 0.12)
        window._stopCapture = stop
        window._keyCapture = function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then
                return false
            end
            window._consumedKey = input.KeyCode
            window._consumedAt = os.clock()
            stop()
            if input.KeyCode ~= Enum.KeyCode.Escape then
                self_:Set(input.KeyCode)
            end
            return true
        end
    end)
    return finishElement(self, opts, self_, frame, "Keybind")
end

-- Containers
local function buildContainer(owner, parent, top)
    local list = create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, top),
        Size = UDim2.new(1, 0, 1, -top),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.32,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = parent,
    })
    padding(list, 22, 22, 8, 28)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 11),
        Parent = list,
    })
    owner.List = list
    owner._items = {}
    owner._groupboxes = {}
    return list
end

function Tab:_columns()
    if self._columnSet then
        return self._columnSet
    end
    local holder = create("Frame", {
        Name = "Columns",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 100000,
        Parent = self.List,
    }) :: Frame
    local layout = create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 10),
        Parent = holder,
    })
    local function column(order)
        local frame = create("Frame", {
            Size = UDim2.new(0.5, -5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = order,
            Parent = holder,
        })
        create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 10),
            Parent = frame,
        })
        return frame
    end
    local set = { Holder = holder, Left = column(1), Right = column(2), Counts = { 0, 0 }, Stacked = false }
    local window = self.Window
    local function relayout()
        local width = holder.AbsoluteSize.X / window.Scale.Scale
        if width <= 0 then
            return
        end
        local stacked = width < STACK_BELOW
        if stacked == set.Stacked then
            return
        end
        set.Stacked = stacked
        layout.FillDirection = stacked and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
        local size = stacked and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -5, 0, 0)
        set.Left.Size = size
        set.Right.Size = size
    end
    holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
    task.defer(relayout)
    self._columnSet = set
    return set
end

function Tab:Groupbox(opts)
    if self._groupbox then
        return self.Parent:Groupbox(opts)
    end
    opts = normalize(opts)
    local window = self.Window
    local set = self:_columns()
    local side = opts.Side
    if side == "Left" or side == 1 then
        side = 1
    elseif side == "Right" or side == 2 then
        side = 2
    else
        side = set.Counts[1] <= set.Counts[2] and 1 or 2
    end
    set.Counts[side] += 1

    local box = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = set.Counts[side],
        Parent = side == 1 and set.Left or set.Right,
    })
    box:SetAttribute("NoDrag", true)
    corner(box, UDim.new(0, 14))
    stroke(box, Theme.Stroke, 0.2)
    create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })

    local header = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = 1,
        Parent = box,
    })
    corner(header, UDim.new(0, 10))
    local headerFill = create("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 10),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = header,
    })
    local titleX = 14
    if opts.Icon and resolveIcon(opts.Icon) then
        iconImage(header, opts.Icon, Theme.Accent, 14, {
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 2,
        })
        titleX = 37
    end
    local chevron = label({
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, -21, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        Text = "›",
        TextSize = 22,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Rotation = 90,
        ZIndex = 2,
        Parent = header,
    })
    label({
        Position = UDim2.fromOffset(titleX, 0),
        Size = UDim2.new(1, -(titleX + 40), 1, 0),
        Text = opts.Name or "Groupbox",
        TextSize = 13,
        FontFace = Fonts.Bold,
        ZIndex = 2,
        Parent = header,
    })

    local rule = create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        Parent = box,
    })
    local body = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        LayoutOrder = 3,
        Parent = box,
    })
    local inner = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = body,
    })
    padding(inner, 0, 0, 8, 10)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = inner,
    })

    local group = setmetatable({
        Name = opts.Name or "Groupbox",
        Window = window,
        Parent = self,
        List = inner,
        Frame = box,
        _order = 0,
        _groupbox = true,
        _metrics = METRICS.Row,
        _items = {},
    }, Tab)
    table.insert(self._groupboxes, group)

    local collapsed = false
    local generation = 0
    local function setCollapsed(value, instant)
        value = value == true
        if value == collapsed then
            return
        end
        collapsed = value
        generation += 1
        local current = generation
        local duration = instant and 0 or 0.32
        if value then
            for _, element in ipairs(group._items) do
                if element.Open and type(element.SetOpen) == "function" then
                    element:SetOpen(false)
                end
            end
        end
        local scale = window.Scale.Scale
        if value then
            body.AutomaticSize = Enum.AutomaticSize.None
            body.Size = UDim2.new(1, 0, 0, body.AbsoluteSize.Y / scale)
            tween(body, { Size = UDim2.new(1, 0, 0, 0) }, duration, Enum.EasingStyle.Quint)
            task.delay(duration, function()
                if generation == current and collapsed then
                    rule.Visible = false
                    headerFill.Visible = false
                end
            end)
        else
            rule.Visible = true
            headerFill.Visible = true
            tween(body, { Size = UDim2.new(1, 0, 0, inner.AbsoluteSize.Y / scale) }, duration, Enum.EasingStyle.Quint)
            task.delay(duration, function()
                if generation == current and not collapsed then
                    body.AutomaticSize = Enum.AutomaticSize.Y
                    body.Size = UDim2.new(1, 0, 0, 0)
                end
            end)
        end
        tween(chevron, { Rotation = value and 0 or 90 }, instant and 0 or 0.3, Enum.EasingStyle.Quint)
    end

    header.MouseEnter:Connect(function()
        tween(chevron, { TextColor3 = Theme.Text }, 0.15)
    end)
    header.MouseLeave:Connect(function()
        tween(chevron, { TextColor3 = Theme.Muted }, 0.25)
    end)
    local isTap = tapGuard(header, function()
        return box:FindFirstAncestorWhichIsA("ScrollingFrame")
    end)
    header.MouseButton1Click:Connect(function()
        if isTap() then
            setCollapsed(not collapsed)
        end
    end)

    function group:SetCollapsed(value, instant)
        setCollapsed(value, instant)
    end
    return group
end

-- Window
local Window = {}
Window.__index = Window
Window.SaveConfig = Library.SaveConfig
Window.LoadConfig = Library.LoadConfig
Window.RunAutoLoad = Library.RunAutoLoad

local function fadeSlideIn(group)
    group.GroupTransparency = 1
    group.Position = UDim2.fromOffset(0, 14)
    group.Visible = true
    tween(group, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.32, Enum.EasingStyle.Quint)
end

local function popIn(object, delay)
    if not object.Visible or Library.MotionScale <= 0 then return end
    pendingIntro[object] = true
    object.Visible = false
    task.delay(delay * Library.MotionScale, function()
        if not pendingIntro[object] then return end
        pendingIntro[object] = nil
        if not object.Parent then return end
        local scaleObject = create("UIScale", { Scale = 0.94, Parent = object })
        object.Visible = true
        tween(scaleObject, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
        task.delay(0.4, function()
            scaleObject:Destroy()
        end)
    end)
end

function Window:_syncRenderConnection()
    local active = not self._destroyed and self.Open and not self.Minimized
        and self.Root and self.Root.Visible and self.Home and self.CurrentTab == self.Home
    if active and not self._renderConnection then
        self._renderConnection = RunService.RenderStepped:Connect(function(...)
            for _, listener in ipairs(self._inputListeners.Render) do
                listener(...)
            end
        end)
    elseif not active and self._renderConnection then
        self._renderConnection:Disconnect()
        self._renderConnection = nil
    end
end

function Window:_listen(kind, handler)
    local handlers = self._inputListeners[kind]
    table.insert(handlers, handler)
    -- Sample performance only while the dashboard is visible.
    if kind == "Render" then
        self:_syncRenderConnection()
    end
    return function()
        removeItem(handlers, handler)
    end
end

function Window:_fitToScreen()
    local view = self.Gui.AbsoluteSize
    local fit = math.min(1, (view.X * 0.96) / WINDOW_WIDTH, (view.Y * 0.94) / WINDOW_HEIGHT)
    -- Allow additional down-scaling on narrow screens.
    self._fitScale = math.max(fit, 0.35)
    self.Scale.Scale = self._fitScale * self._userScale
    task.defer(function()
        if not self._destroyed then
            self:_clampToViewport()
            self:_clampIslandToViewport()
        end
    end)
end

function Window:SetUIScale(value)
    self._userScale = math.clamp(tonumber(value) or 1, 0.6, 1.4)
    self.Scale.Scale = self._fitScale * self._userScale
    task.defer(function()
        if not self._destroyed then
            self:_clampToViewport()
        end
    end)
end

function Window:_clampToViewport()
    local root, gui = self.Root, self.Gui
    if root.AnchorPoint ~= Vector2.zero then
        return
    end
    local view, size = gui.AbsoluteSize, root.AbsoluteSize
    local position = root.Position
    root.Position = UDim2.fromOffset(
        math.clamp(position.X.Offset, 0, math.max(view.X - size.X, 0)),
        math.clamp(position.Y.Offset, 0, math.max(view.Y - size.Y, 0))
    )
end

function Window:_setIslandPosition(position)
    local island = self.Island
    if not island then
        return
    end
    local view, size = self.Gui.AbsoluteSize, island.AbsoluteSize
    local x = math.clamp(position.X, 0, math.max(view.X - size.X, 0))
    local y = math.clamp(position.Y, 0, math.max(view.Y - size.Y, 0))
    self._islandPosition = Vector2.new(x, y)
    if self.Minimized then
        island.AnchorPoint = Vector2.zero
        island.Position = UDim2.fromOffset(x, y)
    end
end

function Window:_clampIslandToViewport()
    if self._islandPosition then
        self:_setIslandPosition(self._islandPosition)
    end
end

function Window:Center()
    if self._destroyed then
        return
    end
    self.Root.AnchorPoint = Vector2.new(0.5, 0.5)
    self.Root.Position = UDim2.fromScale(0.5, 0.5)
end

function Window:SetKeybind(keyCode)
    self.Keybind = keyCode
end

-- Tooltip shown after a short hover.
function Window:_attachTooltip(frame, text)
    local hoverId = 0
    frame.MouseEnter:Connect(function()
        hoverId += 1
        local id = hoverId
        task.delay(0.5, function()
            if id ~= hoverId or self._destroyed or not self.Open or not frame.Parent then
                return
            end
            self:_hideTooltip()
            local scale = self.Scale.Scale
            local tip = create("Frame", {
                Size = UDim2.new(0, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.XY,
                BackgroundColor3 = Theme.Background,
                BorderSizePixel = 0,
                ZIndex = 70,
                Parent = self.Body,
            })
            corner(tip, UDim.new(0, 8))
            stroke(tip, Theme.Stroke)
            padding(tip, 10, 10, 7, 7)
            create("UISizeConstraint", { MaxSize = Vector2.new(240, math.huge), Parent = tip })
            label({
                Size = UDim2.new(0, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = text,
                TextSize = 12,
                FontFace = Fonts.Regular,
                TextColor3 = Theme.Muted,
                TextWrapped = true,
                TextTruncate = Enum.TextTruncate.None,
                ZIndex = 71,
                Parent = tip,
            })
            local p = (pointerPosition() - self.Body.AbsolutePosition) / scale
            tip.Position = UDim2.fromOffset(math.clamp(p.X + 12, 8, self.Body.AbsoluteSize.X / scale - 250), p.Y + 16)
            self._tooltip = tip
        end)
    end)
    frame.MouseLeave:Connect(function()
        hoverId += 1
        self:_hideTooltip()
    end)
end

function Window:_hideTooltip()
    if self._tooltip then
        destroyUI(self._tooltip)
        self._tooltip = nil
    end
end

function Library.Window(opts)
    opts = opts or {}
    local self = setmetatable({
        Tabs = {},
        Flags = {},
        _elements = {},
        CurrentTab = nil,
        Open = true,
        Minimized = false,
        Keybind = opts.Keybind or Enum.KeyCode.RightControl,
        _connections = {},
        _destroyHooks = {},
        _inputListeners = { Began = {}, Changed = {}, Ended = {}, Render = {} },
        _searchIndex = {},
        _destroyed = false,
        Title = opts.Title or "igkii",
        _userScale = 1,
        _fitScale = 1,
    }, Window)

    local function dispatch(kind)
        return function(...)
            if self._destroyed then return end
            if kind == "Began" and self._keyCapture and self._keyCapture(...) then return end
            for _, handler in ipairs(self._inputListeners[kind]) do
                handler(...)
            end
        end
    end
    table.insert(self._connections, UserInputService.InputBegan:Connect(dispatch("Began")))
    table.insert(self._connections, UserInputService.InputChanged:Connect(dispatch("Changed")))
    table.insert(self._connections, UserInputService.InputEnded:Connect(dispatch("Ended")))

    local gui = create("ScreenGui", {
        Name = opts.Name or "igkiiUI",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }) :: ScreenGui
    self.Gui = gui
    table.insert(self._connections, gui.Destroying:Connect(function()
        if not self._destroyed then
            self._guiDestroying = true
            self:Destroy()
        end
    end))

    local root = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT),
        BackgroundTransparency = 1,
        Parent = gui,
    })
    self.Root = root
    self.Scale = create("UIScale", { Parent = root })

    local shadow = create("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = Assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 0.6,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Parent = root,
    })
    self.Shadow = shadow

    local body = create("Frame", {
        Name = "Body",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = root,
    })
    self.Body = body
    corner(body, UDim.new(0, 14))
    self.BodyStroke = stroke(body, Theme.Stroke, 0.16, 1)
    body.MouseEnter:Connect(function()
        calibratePointer(root)
    end)

    -- Sidebar rail.
    local sidebar = create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = body,
    })
    local sidebarFill = create("Frame", {
        Name = "Fill",
        Size = UDim2.new(1, 24, 1, 0),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = sidebar,
    })
    corner(sidebarFill, UDim.new(0, 10))
    create("Frame", {
        Name = "Divider",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = sidebar,
    })

    local header = create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    -- Use the player avatar in the header.
    local function logoMark(parent, size, position)
        local mark = create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = position,
            Size = UDim2.fromOffset(size, size),
            BackgroundColor3 = Theme.Surface3,
            BorderSizePixel = 0,
            Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
            ScaleType = Enum.ScaleType.Crop,
            Parent = parent,
        })
        corner(mark, UDim.new(0, math.floor(size * 0.3)))
        stroke(mark, Theme.Accent, 0.35)
        return mark
    end
    logoMark(header, 32, UDim2.new(0, 14, 0.5, 0))
    self._logoMark = logoMark
    local subtitle = opts.Subtitle
    label({
        Position = UDim2.new(0, 56, 0.5, subtitle and -15 or -9),
        Size = UDim2.new(1, -68, 0, 18),
        Text = self.Title,
        TextSize = 14,
        FontFace = Fonts.Bold,
        Parent = header,
    })
    if subtitle then
        label({
            Position = UDim2.new(0, 56, 0.5, 3),
            Size = UDim2.new(1, -68, 0, 14),
            Text = tostring(subtitle),
            TextSize = 11,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = header,
        })
    end

    local tabList = create("ScrollingFrame", {
        Name = "Tabs",
        Position = UDim2.fromOffset(0, HEADER_HEIGHT),
        Size = UDim2.new(1, 0, 1, -(HEADER_HEIGHT + PROFILE_HEIGHT + 4)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = sidebar,
    })
    self.TabList = tabList
    local indicator = create("Frame", {
        Position = UDim2.fromOffset(8, 2),
        Size = UDim2.new(1, -16, 0, TAB_TILE_HEIGHT),
        BackgroundColor3 = Theme.Surface3,
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0,
        Visible = false,
        Parent = tabList,
    })
    corner(indicator, UDim.new(0, 9))
    local indicatorRail = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 20),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = indicator,
    })
    corner(indicatorRail, UDim.new(1, 0))
    self.Indicator = indicator
    self.IndicatorRail = indicatorRail
    local stack = create("Frame", {
        Name = "Stack",
        Position = UDim2.fromOffset(8, 2),
        Size = UDim2.new(1, -16, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 2,
        Parent = tabList,
    })
    create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = stack })
    self._tabStack = stack

    self:_buildProfile(sidebar)

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(SIDEBAR_WIDTH + 1, 0),
        Size = UDim2.new(1, -(SIDEBAR_WIDTH + 1), 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = body,
    })
    self.Content = content
    self._outLayer = create("CanvasGroup", {
        Name = "TransitionOut", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Visible = false, ZIndex = 2, Parent = content,
    })
    self._inLayer = create("CanvasGroup", {
        Name = "TransitionIn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Visible = false, ZIndex = 3, Parent = content,
    })

    -- Minimize button hover state.
    local minimizeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 14),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = 0.3,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = content,
    })
    corner(minimizeButton, UDim.new(0, 9))
    local minimizeStroke = stroke(minimizeButton, Theme.Stroke, 0.35)
    minimizeButton:SetAttribute("NoDrag", true)
    local glyph = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 2),
        BackgroundColor3 = Theme.Muted,
        BorderSizePixel = 0,
        Parent = minimizeButton,
    })
    corner(glyph, UDim.new(1, 0))
    minimizeButton.MouseEnter:Connect(function()
        tween(minimizeButton, { BackgroundTransparency = 0.05 }, 0.16, Enum.EasingStyle.Quint)
        tween(minimizeStroke, { Color = Theme.StrokeHover, Transparency = 0 }, 0.16)
        tween(glyph, { BackgroundColor3 = Theme.Accent, Size = UDim2.fromOffset(12, 2) }, 0.2, Enum.EasingStyle.Quint)
    end)
    minimizeButton.MouseLeave:Connect(function()
        tween(minimizeButton, { BackgroundTransparency = 0.3 }, 0.22, Enum.EasingStyle.Quint)
        tween(minimizeStroke, { Color = Theme.Stroke, Transparency = 0.35 }, 0.22)
        tween(glyph, { BackgroundColor3 = Theme.Muted, Size = UDim2.fromOffset(14, 2) }, 0.25, Enum.EasingStyle.Quint)
    end)
    minimizeButton.MouseButton1Click:Connect(function()
        self:Minimize()
    end)

    self:_buildSearch(content)
    -- Search access.
    self:_listen("Began", function(input, processed)
        if processed or not self.Open or input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local commandHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
            or UserInputService:IsKeyDown(Enum.KeyCode.LeftMeta)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightMeta)
        if input.KeyCode == Enum.KeyCode.F and commandHeld and self.SearchBox then
            self.SearchBox:CaptureFocus()
        end
    end)

    local notifyHolder = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -22, 1, -22),
        Size = UDim2.new(0, 300, 1, -44),
        BackgroundTransparency = 1,
        Parent = gui,
    })
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 4),
        Parent = notifyHolder,
    })
    self.NotifyHolder = notifyHolder
    self._notifyOrder = 0
    self._toasts = {}

    self:_enableDrag()

    table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, processed)
        if processed or input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode ~= self.Keybind then
            return
        end
        task.defer(function()
            local consumed = self._consumedKey == input.KeyCode and os.clock() - (self._consumedAt or 0) < 0.2
            self._consumedKey = nil
            if not consumed and not self._destroyed then
                if self.Minimized then
                    self:Restore()
                elseif self.Open then
                    self:Minimize()
                else
                    self:Toggle(true)
                end
            end
        end)
    end))

    gui.Parent = mountParent()
    self:_fitToScreen()
    table.insert(self._connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:_fitToScreen()
    end))
    self:_createToggleButton()
    table.insert(Library.Windows, self)

    self._introDone = false
    root.Visible = false
    -- PlayIntro runs once after the tabs have been registered.
    task.defer(function()
        if self._destroyed then
            return
        end
        if not self._settingsBuilt then
            local hasSettings = false
            for _, existing in ipairs(self.Tabs) do
                if existing.Name == "Settings" then
                    hasSettings = true
                end
            end
            if not hasSettings then
                self:BuildSettings()
            end
        end
        local loaded, detail
        if self._autoLoad then
            local okAuto, autoLoaded, autoDetail = pcall(function()
                return self:RunAutoLoad()
            end)
            if okAuto then
                loaded, detail = autoLoaded, autoDetail
            else
                warn("[igkii] auto load failed: " .. tostring(autoLoaded))
            end
        end
        if self._destroyed then return end
        local okIntro, introError = pcall(function()
            self:PlayIntro()
        end)
        if not okIntro then
            warn("[igkii] opening the window failed: " .. tostring(introError))
            self.Root.Visible = true
        end
        if loaded then
            self:Notify({ Title = "Config loaded", Content = tostring(detail) .. " was loaded automatically", Type = "Success", Duration = 3 })
        elseif detail then
            self:Notify({ Title = "Auto load failed", Content = tostring(detail), Type = "Error", Duration = 4 })
        end
    end)
    return self
end

-- Window dragging, excluding interactive controls.
function Window:_enableDrag()
    local dragging, dragStart, startPos = false, nil, nil
    local root, gui = self.Root, self.Gui
    local function overControl(point)
        for _, object in ipairs(gui:GetGuiObjectsAtPosition(point.X, point.Y)) do
            local node = object
            while node and node ~= root do
                if node:GetAttribute("NoDrag") or node:IsA("TextBox") then
                    return true
                end
                node = node.Parent
            end
        end
        return false
    end
    self:_listen("Began", function(input)
        if not self.Open or self.Minimized or not isPress(input) or UserInputService:GetFocusedTextBox() then
            return
        end
        if self._dropdown or self._dialog then
            return
        end
        local point = pointerPosition()
        if not pointInside(point, root) or overControl(point) then
            return
        end
        dragging = true
        dragStart = point
        local abs = root.AbsolutePosition - gui.AbsolutePosition
        local scale = self.Scale.Scale
        root.AnchorPoint = Vector2.zero
        root.Position = UDim2.fromOffset(abs.X, abs.Y)
        startPos = abs
        self._dragScale = scale
    end)
    self:_listen("Changed", function(input)
        if not dragging or not isMove(input) then
            return
        end
        local delta = pointerPosition() - dragStart
        local view = gui.AbsoluteSize
        local size = root.AbsoluteSize
        root.Position = UDim2.fromOffset(
            math.clamp(startPos.X + delta.X, 0, math.max(view.X - size.X, 0)),
            math.clamp(startPos.Y + delta.Y, 0, math.max(view.Y - size.Y, 0))
        )
    end)
    self:_listen("Ended", function(input)
        if isPress(input) then
            dragging = false
        end
    end)
end

-- Sidebar profile card.
function Window:_setGameTitle(title)
    if type(title) == "string" and title ~= "" then
        self._gameTitle = title
    elseif type(self._gameTitle) ~= "string" or self._gameTitle == "" then
        self._gameTitle = game.Name
    end
    if self._islandTitle then
        self._islandTitle.Text = self._gameTitle
        if self._islandPosition then
            task.defer(function()
                if not self._destroyed then
                    self:_clampIslandToViewport()
                end
            end)
        end
    end
end

function Window:_buildProfile(sidebar)
    create("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -PROFILE_HEIGHT),
        Size = UDim2.new(1, -20, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        Parent = sidebar,
    })
    local cardFrame = create("TextButton", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -8),
        Size = UDim2.new(1, -16, 0, PROFILE_HEIGHT - 16),
        BackgroundColor3 = Theme.Surface2,
        Text = "",
        AutoButtonColor = false,
        Parent = sidebar,
    })
    corner(cardFrame, UDim.new(0, 11))
    local cardStroke = stroke(cardFrame, Theme.Stroke, 0.2)
    local head = create("ImageLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 8, 0.5, 0),
        Size = UDim2.fromOffset(36, 36),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
        Parent = cardFrame,
    })
    corner(head, UDim.new(1, 0))
    self._avatarImages = { head }
    local online = create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 1, 1, 1),
        Size = UDim2.fromOffset(9, 9),
        BackgroundColor3 = Theme.Success,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = head,
    })
    corner(online, UDim.new(1, 0))
    stroke(online, Theme.Surface2, 0, 2)
    self._nameLabels = {}
    local name = label({
        Position = UDim2.new(0, 52, 0.5, -16),
        Size = UDim2.new(1, -78, 0, 17),
        Text = player.DisplayName,
        TextSize = 13,
        FontFace = Fonts.Bold,
        Parent = cardFrame,
    })
    table.insert(self._nameLabels, { name, player.DisplayName })
    local gameLabel = label({
        Position = UDim2.new(0, 52, 0.5, 2),
        Size = UDim2.new(1, -78, 0, 14),
        Text = "…",
        TextSize = 11,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = cardFrame,
    })
    local chevron = label({
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(14, 20),
        Text = "›",
        TextSize = 22,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Parent = cardFrame,
    })
    task.spawn(function()
        local info = getPlaceInfo()
        if self._destroyed then return end
        self:_setGameTitle(info and info.Name)
        gameLabel.Text = self._gameTitle
    end)
    cardFrame.MouseEnter:Connect(function()
        if usingTouch() then
            return
        end
        tween(cardStroke, { Color = Theme.StrokeHover }, 0.12)
        tween(chevron, { TextColor3 = Theme.Text, Position = UDim2.new(1, -6, 0.5, 0) }, 0.15)
    end)
    cardFrame.MouseLeave:Connect(function()
        tween(cardStroke, { Color = Theme.Stroke }, 0.2)
        tween(chevron, { TextColor3 = Theme.Muted, Position = UDim2.new(1, -8, 0.5, 0) }, 0.2)
    end)
    cardFrame.MouseButton1Click:Connect(function()
        if self.Home then
            self:SelectTab(self.Home)
        end
    end)
    cardFrame:SetAttribute("NoDrag", true)
end

-- Search field and floating results.
function Window:_buildSearch(content)
    local holder = create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -56, 0, 14),
        Size = UDim2.fromOffset(SEARCH_WIDTH, 36),
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = content,
    })
    corner(holder, UDim.new(0, 9))
    local holderStroke = stroke(holder, Theme.Stroke, 0.25)
    holder:SetAttribute("NoDrag", true)
    local baseline = create("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 10, 1, -1),
        Size = UDim2.new(1, -20, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = holder,
    })
    local focusLine = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -1),
        Size = UDim2.new(0, 0, 0, 2),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = holder,
    })
    corner(focusLine, UDim.new(1, 0))
    local icon = iconImage(holder, "search", Theme.Muted, 15, {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, -1),
    })
    local box = create("TextBox", {
        Position = UDim2.fromOffset(icon and 26 or 2, 0),
        Size = UDim2.new(1, icon and -28 or -4, 1, -2),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search",
        PlaceholderColor3 = Theme.Muted,
        TextColor3 = Theme.Text,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ClearTextOnFocus = false,
        Parent = holder,
    }) :: TextBox
    holder.MouseEnter:Connect(function()
        if not box:IsFocused() then
            tween(holderStroke, { Color = Theme.StrokeHover, Transparency = 0.05 }, 0.15)
        end
    end)
    holder.MouseLeave:Connect(function()
        if not box:IsFocused() then
            tween(holderStroke, { Color = Theme.Stroke, Transparency = 0.25 }, 0.25)
        end
    end)
    self.SearchBox = box

    local rowHeight = TOUCH and 40 or 34
    local popup = create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Size = UDim2.fromOffset(300, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 45,
        Parent = self.Body,
    })
    popup:SetAttribute("NoDrag", true)
    local panel = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 45,
        Parent = popup,
    })
    corner(panel, UDim.new(0, 10))
    stroke(panel, Theme.Stroke)
    local list = create("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.new(1, -12, 1, -12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.4,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        ZIndex = 46,
        Parent = panel,
    })
    create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2), Parent = list })

    local function hidePopup()
        popup.Visible = false
    end
    local function jump(entry)
        hidePopup()
        box.Text = ""
        self:SelectTab(entry.Tab)
        task.delay(0.4, function()
            local frame = entry.Frame
            if not frame.Parent then
                return
            end
            local scroller = entry.Tab.List
            local target = frame.AbsolutePosition.Y - scroller.AbsolutePosition.Y + scroller.CanvasPosition.Y - 24
            scroller.CanvasPosition = Vector2.new(0, math.max(target, 0))
            local flash = create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Theme.Accent,
                BackgroundTransparency = 0.8,
                BorderSizePixel = 0,
                ZIndex = frame.ZIndex + 5,
                Parent = frame,
            })
            corner(flash)
            tween(flash, { BackgroundTransparency = 1 }, 0.9)
            task.delay(0.95, function()
                destroyUI(flash)
            end)
        end)
    end
    local function refresh()
        local query = string.lower(box.Text)
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("TextButton") then
                destroyUI(child)
            end
        end
        if query == "" then
            hidePopup()
            return
        end
        local shown = 0
        for _, entry in ipairs(self._searchIndex) do
            local hay = string.lower(entry.Name .. " " .. (entry.Desc or "") .. " " .. entry.Tab.Name)
            if string.find(hay, query, 1, true) and entry.Frame.Parent and entry.Frame.Visible then
                shown += 1
                if shown > 8 then
                    break
                end
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, rowHeight),
                    BackgroundColor3 = Theme.Surface3,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = shown,
                    ZIndex = 47,
                    Parent = list,
                })
                corner(row, UDim.new(0, 6))
                label({
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -110, 1, 0),
                    Text = entry.Name,
                    TextSize = 13,
                    ZIndex = 48,
                    Parent = row,
                })
                label({
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, -10, 0, 0),
                    Size = UDim2.new(0, 90, 1, 0),
                    Text = entry.Tab.Name,
                    TextSize = 11,
                    FontFace = Fonts.Regular,
                    TextColor3 = Theme.Muted,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    ZIndex = 48,
                    Parent = row,
                })
                row.MouseEnter:Connect(function()
                    tween(row, { BackgroundTransparency = 0.6 }, 0.1)
                end)
                row.MouseLeave:Connect(function()
                    tween(row, { BackgroundTransparency = 1 }, 0.15)
                end)
                row.MouseButton1Click:Connect(function()
                    jump(entry)
                end)
            end
        end
        if shown == 0 then
            hidePopup()
            return
        end
        shown = math.min(shown, 8)
        local scale = self.Scale.Scale
        local abs = (holder.AbsolutePosition - self.Body.AbsolutePosition) / scale
        popup.Position = UDim2.fromOffset(abs.X + SEARCH_WIDTH, abs.Y + 40)
        popup.Size = UDim2.fromOffset(300, shown * rowHeight + (shown - 1) * 2 + 12)
        popup.Visible = true
    end
    box:GetPropertyChangedSignal("Text"):Connect(refresh)
    box.Focused:Connect(function()
        tween(focusLine, { Size = UDim2.new(1, -20, 0, 2) }, 0.25, Enum.EasingStyle.Quint)
        tween(holderStroke, { Color = Theme.Accent, Transparency = 0 }, 0.16)
        tween(baseline, { BackgroundTransparency = 1 }, 0.12)
        if icon then
            tween(icon, { ImageColor3 = Theme.Accent }, 0.16)
        end
    end)
    box.FocusLost:Connect(function()
        tween(focusLine, { Size = UDim2.new(0, 0, 0, 2) }, 0.2, Enum.EasingStyle.Quint)
        tween(holderStroke, { Color = Theme.Stroke, Transparency = 0.25 }, 0.2)
        tween(baseline, { BackgroundTransparency = 0.55 }, 0.2)
        if icon then
            tween(icon, { ImageColor3 = Theme.Muted }, 0.2)
        end
        task.delay(0.2, hidePopup)
    end)
    self._resetSearch = function()
        box.Text = ""
        hidePopup()
    end
end

-- Tabs
function Window:_indicatorY(tab)
    local stack = self._tabStack
    return (tab._button.AbsolutePosition.Y - stack.AbsolutePosition.Y) / self.Scale.Scale + stack.Position.Y.Offset
end

function Window:_placeIndicator(tab)
    local indicator = self.Indicator
    local targetY = self:_indicatorY(tab)
    if not indicator.Visible then
        indicator.Visible = true
        indicator.Position = UDim2.fromOffset(8, targetY)
        indicator.BackgroundTransparency = 1
        tween(indicator, { BackgroundTransparency = 0.18 }, 0.3)
    end
    tween(indicator, { Position = UDim2.fromOffset(8, targetY) }, 0.45, Enum.EasingStyle.Quint)
end

function Window:Tab(opts)
    opts = normalize(opts)
    local tab = setmetatable({
        Name = opts.Name or "Tab",
        Window = self,
        _order = 0,
    }, Tab)

    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 0, TAB_TILE_HEIGHT),
        BackgroundColor3 = Theme.Surface3,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = #self.Tabs + 1,
        Parent = self._tabStack,
    })
    button:SetAttribute("NoDrag", true)
    corner(button, UDim.new(0, 9))
    tab._button = button

    local tabIcon = opts.Icon and iconImage(button, opts.Icon, Theme.Muted, 16, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 20, 0.5, 0),
    })
    tab._icon = tabIcon
    tab._label = label({
        Position = UDim2.fromOffset(tabIcon and 38 or 14, 0),
        Size = UDim2.new(1, tabIcon and -46 or -22, 1, 0),
        Text = tab.Name,
        TextSize = 13,
        TextColor3 = Theme.Muted,
        Parent = button,
    })

    local page = create("Frame", {
        Name = tab.Name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = self.Content,
    })
    tab._page = page
    local titleX = 24
    if tabIcon and opts.Icon then
        iconImage(page, opts.Icon, Theme.Accent, 20, {
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0, 32),
        })
        titleX = 54
    end
    label({
        Position = UDim2.fromOffset(titleX, 20),
        Size = UDim2.new(1, -(titleX + 270), 0, 24),
        Text = opts.PageTitle or tab.Name,
        TextSize = 23,
        FontFace = Fonts.Bold,
        Parent = page,
    })
    if opts.Desc then
        local descLabel = label({
            Position = UDim2.fromOffset(titleX, 44),
            Size = UDim2.new(1, -(titleX + 270), 0, 16),
            Text = opts.Desc,
            TextSize = 12,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = page,
        })
        -- NamePrefix also replaces the player's name in matching descriptions.
        if opts.NamePrefix and self._nameLabels then
            table.insert(self._nameLabels, { descLabel, opts.NamePrefix .. player.DisplayName, opts.NamePrefix })
            if self._fakeName then
                descLabel.Text = opts.NamePrefix .. self._fakeName
            end
        end
    end
    local contentTop = opts.Desc and 82 or 68
    create("Frame", {
        Name = "HeaderDivider",
        Position = UDim2.fromOffset(22, contentTop - 1),
        Size = UDim2.new(1, -44, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Parent = page,
    })
    buildContainer(tab, page, contentTop)

    local pressScale = create("UIScale", { Parent = button })
    local function release()
        tween(pressScale, { Scale = 1 }, 0.3, Enum.EasingStyle.Quint)
    end
    button.MouseEnter:Connect(function()
        if self.CurrentTab ~= tab and not usingTouch() then
            tween(button, { BackgroundTransparency = 0.55 }, 0.2, Enum.EasingStyle.Quint)
            tween(tab._label, { TextColor3 = Theme.Text }, 0.2)
            if tab._icon then
                tween(tab._icon, { ImageColor3 = Theme.Text }, 0.2)
            end
        end
    end)
    button.MouseLeave:Connect(function()
        release()
        if self.CurrentTab ~= tab then
            tween(button, { BackgroundTransparency = 1 }, 0.3, Enum.EasingStyle.Quint)
            tween(tab._label, { TextColor3 = Theme.Muted }, 0.3)
            if tab._icon then
                tween(tab._icon, { ImageColor3 = Theme.Muted }, 0.3)
            end
        end
    end)
    button.MouseButton1Down:Connect(function()
        tween(pressScale, { Scale = 0.97 }, 0.15, Enum.EasingStyle.Quint)
    end)
    button.MouseButton1Up:Connect(release)
    local isTap = tapGuard(button, function()
        return self.TabList
    end)
    button.MouseButton1Click:Connect(function()
        release()
        if isTap() then
            self:SelectTab(tab)
        end
    end)

    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then
        task.defer(function()
            if not self._destroyed and not self.CurrentTab then
                self:SelectTab(tab)
            end
        end)
    end
    return tab
end

function Window:_settleOut()
    local page = self._outPage
    if page then
        page.Parent = self.Content
        page.Visible = false
        self._outPage = nil
    end
    self._outLayer.Visible = false
end

function Window:_settleIn()
    local page = self._inPage
    if page then
        page.Parent = self.Content
        page.Position = UDim2.fromOffset(0, 0)
        self._inPage = nil
    end
    self._inLayer.Visible = false
end

function Window:SelectTab(tab)
    if self._destroyed or self.CurrentTab == tab then
        return
    end
    if self._stopCapture then self._stopCapture() end
    local previous = self.CurrentTab
    if self._resetSearch then
        self._resetSearch()
    end
    if self._dropdown then
        self._dropdown()
    end
    self.CurrentTab = tab
    self:_settleOut()
    self:_settleIn()
    local generation = (self._transitionGeneration or 0) + 1
    self._transitionGeneration = generation

    if previous then
        tween(previous._label, { TextColor3 = Theme.Muted }, 0.3)
        if previous._icon then
            tween(previous._icon, { ImageColor3 = Theme.Muted }, 0.3)
        end
        local outLayer = self._outLayer
        previous._page.Parent = outLayer
        self._outPage = previous._page
        outLayer.GroupTransparency = 0
        outLayer.Position = UDim2.fromOffset(0, 0)
        outLayer.Visible = true
        tween(outLayer, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -6) }, 0.2, Enum.EasingStyle.Quint)
        task.delay(0.18, function()
            if not self._destroyed and self._transitionGeneration == generation then
                self:_settleOut()
            end
        end)
    end

    self:_syncRenderConnection()

    tween(tab._button, { BackgroundTransparency = 1 }, 0.2)
    tween(tab._label, { TextColor3 = Theme.Accent }, 0.3)
    if tab._icon then
        tween(tab._icon, { ImageColor3 = Theme.Accent }, 0.3)
    end
    self:_placeIndicator(tab)

    local page = tab._page
    page.Position = UDim2.fromOffset(0, 0)
    page.Visible = true
    page.Parent = self._inLayer
    self._inPage = page
    fadeSlideIn(self._inLayer)
    task.delay(0.32, function()
        if not self._destroyed and self._transitionGeneration == generation then
            self:_settleIn()
        end
    end)
end

-- Notifications
function Window:Notify(opts)
    if self._destroyed then return nil end
    opts = normalize(opts)
    opts.Content = opts.Content or opts.Text
    local duration = opts.Duration or 4
    -- Resolve colors at display time to follow theme changes.
    local titleColor = notificationColor(opts.Type)

    self._notifyOrder += 1
    local outer = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        LayoutOrder = self._notifyOrder,
        Parent = self.NotifyHolder,
    })
    local slide = create("Frame", {
        Position = UDim2.fromOffset(320, 0),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = outer,
    })
    local shadow = create("ImageLabel", {
        Position = UDim2.fromOffset(-20, -20),
        Size = UDim2.new(1, 40, 1, 40),
        BackgroundTransparency = 1,
        Image = Assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = slide,
    })
    local toast = create("CanvasGroup", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Parent = slide,
    })
    corner(toast, UDim.new(0, 10))
    local toastStroke = stroke(toast, Theme.Stroke)
    local inner = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = toast,
    })
    padding(inner, 16, 16, 14, 24)
    label({
        Size = UDim2.new(1, -28, 0, 16),
        Text = opts.Title or "Notification",
        TextSize = 14,
        TextColor3 = titleColor,
        Parent = inner,
    })
    local closeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 6, 0, -5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = Theme.Muted,
        TextSize = 22,
        FontFace = Fonts.Bold,
        AutoButtonColor = false,
        Parent = inner,
    })
    closeButton.MouseEnter:Connect(function()
        tween(closeButton, { TextColor3 = Theme.Text }, 0.15)
    end)
    closeButton.MouseLeave:Connect(function()
        tween(closeButton, { TextColor3 = Theme.Muted }, 0.2)
    end)
    if opts.Content then
        label({
            Position = UDim2.fromOffset(0, 21),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = opts.Content,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            Parent = inner,
        })
    end
    local track = create("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 16, 1, -8),
        Size = UDim2.new(1, -32, 0, 3),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = toast,
    })
    corner(track, UDim.new(1, 0))
    local progress = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(progress, UDim.new(1, 0))

    task.defer(function()
        if outer.Parent then
            tween(outer, { Size = UDim2.new(1, 0, 0, toast.AbsoluteSize.Y) }, 0.3, Enum.EasingStyle.Quint)
        end
    end)
    tween(slide, { Position = UDim2.fromOffset(0, 0) }, 0.5, Enum.EasingStyle.Back)
    tween(toast, { GroupTransparency = 0 }, 0.3)
    tween(shadow, { ImageTransparency = 0.6 }, 0.4)
    tween(progress, { Size = UDim2.fromScale(0, 1) }, duration, Enum.EasingStyle.Linear)

    local dismissed = false
    local function dismiss()
        if dismissed or self._destroyed then
            return
        end
        dismissed = true
        for index, entry in ipairs(self._toasts) do
            if entry == dismiss then
                table.remove(self._toasts, index)
                break
            end
        end
        tween(slide, { Position = UDim2.fromOffset(320, 0) }, 0.3, Enum.EasingStyle.Quint)
        tween(toast, { GroupTransparency = 1 }, 0.2)
        tween(toastStroke, { Transparency = 1 }, 0.15)
        tween(shadow, { ImageTransparency = 1 }, 0.2)
        task.delay(0.22, function()
            if not outer.Parent then return end
            outer.ClipsDescendants = true
            tween(outer, { Size = UDim2.new(1, 0, 0, -4) }, 0.22, Enum.EasingStyle.Quint)
            task.delay(0.24, function()
                if outer.Parent then destroyUI(outer) end
            end)
        end)
    end
    task.delay(duration, dismiss)
    closeButton.MouseButton1Click:Connect(dismiss)
    table.insert(self._toasts, dismiss)
    while #self._toasts > 4 do
        local oldest = table.remove(self._toasts, 1)
        if oldest then
            oldest()
        end
    end
    return { Dismiss = dismiss }
end

-- Dialogs and confirmations
function Window:Dialog(opts)
    opts = normalize(opts)
    if self._dialog then
        self._dialog.Close()
    end
    local WIDTH, PAD = 300, 18
    local overlay = create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 80,
        Parent = self.Body,
    })
    local cardFrame = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 10),
        Size = UDim2.fromOffset(WIDTH, 120),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 81,
        Parent = overlay,
    })
    corner(cardFrame, UDim.new(0, 10))
    local cardStroke = stroke(cardFrame, Theme.Stroke, 1)
    local cardScale = create("UIScale", { Scale = 0.94, Parent = cardFrame })
    local fading = {}

    local title = label({
        Position = UDim2.fromOffset(PAD, PAD),
        Size = UDim2.new(1, -PAD * 2, 0, 18),
        Text = opts.Title or "Are you sure?",
        TextSize = 15,
        TextTransparency = 1,
        ZIndex = 82,
        Parent = cardFrame,
    })
    table.insert(fading, { title, "TextTransparency", 0 })

    local contentHeight = 0
    if opts.Content then
        local content = label({
            Position = UDim2.fromOffset(PAD, PAD + 24),
            Size = UDim2.new(1, -PAD * 2, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = opts.Content,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            TextWrapped = true,
            TextTransparency = 1,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 82,
            Parent = cardFrame,
        })
        table.insert(fading, { content, "TextTransparency", 0 })
        contentHeight = 34
        content:GetPropertyChangedSignal("TextBounds"):Connect(function()
            contentHeight = math.max(content.TextBounds.Y, 16) + 6
            cardFrame.Size = UDim2.fromOffset(WIDTH, PAD + 24 + contentHeight + 12 + 34 + PAD)
            local rowFrame = cardFrame:FindFirstChild("ButtonRow")
            if rowFrame then
                rowFrame.Position = UDim2.fromOffset(PAD, PAD + 24 + contentHeight + 12)
            end
        end)
    end

    local row = create("Frame", {
        Name = "ButtonRow",
        Position = UDim2.fromOffset(PAD, PAD + 24 + contentHeight + 12),
        Size = UDim2.new(1, -PAD * 2, 0, 34),
        BackgroundTransparency = 1,
        ZIndex = 82,
        Parent = cardFrame,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = row,
    })
    cardFrame.Size = UDim2.fromOffset(WIDTH, PAD + 24 + contentHeight + 12 + 34 + PAD)

    local dialog = {}
    local closed = false
    function dialog.Close()
        if closed then
            return
        end
        closed = true
        if self._dialog == dialog then
            self._dialog = nil
        end
        tween(overlay, { BackgroundTransparency = 1 }, 0.18)
        tween(cardFrame, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 8) }, 0.18, Enum.EasingStyle.Quint)
        tween(cardScale, { Scale = 0.96 }, 0.18, Enum.EasingStyle.Quint)
        tween(cardStroke, { Transparency = 1 }, 0.12)
        for _, entry in ipairs(fading) do
            tween(entry[1], { [entry[2]] = 1 }, 0.12)
        end
        task.delay(0.2, function()
            if overlay.Parent then destroyUI(overlay) end
        end)
    end

    for index, spec in ipairs(opts.Buttons or {}) do
        local primary = spec.Variant == "Primary"
        local buttonFrame = create("TextButton", {
            Size = UDim2.fromOffset(0, 34),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = primary and Theme.Accent or Theme.Surface2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            LayoutOrder = index,
            ZIndex = 83,
            Parent = row,
        })
        corner(buttonFrame, UDim.new(0, 7))
        local buttonStroke = stroke(buttonFrame, primary and Theme.Accent or Theme.Stroke, 1)
        padding(buttonFrame, 14, 14)
        local text = label({
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = spec.Title or "OK",
            TextSize = 13,
            TextColor3 = primary and Theme.AccentDark or Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextTransparency = 1,
            ZIndex = 84,
            Parent = buttonFrame,
        })
        local restBg = primary and 0.12 or 0
        local restStroke = primary and 0.4 or 0
        table.insert(fading, { buttonFrame, "BackgroundTransparency", restBg })
        table.insert(fading, { buttonStroke, "Transparency", restStroke })
        table.insert(fading, { text, "TextTransparency", 0 })
        buttonFrame.MouseEnter:Connect(function()
            if closed then
                return
            end
            if primary then
                tween(buttonFrame, { BackgroundTransparency = 0 }, 0.12)
                tween(buttonStroke, { Transparency = 0 }, 0.12)
            else
                tween(buttonStroke, { Color = Theme.StrokeHover }, 0.12)
            end
        end)
        buttonFrame.MouseLeave:Connect(function()
            if closed then
                return
            end
            if primary then
                tween(buttonFrame, { BackgroundTransparency = restBg }, 0.2)
                tween(buttonStroke, { Transparency = restStroke }, 0.2)
            else
                tween(buttonStroke, { Color = Theme.Stroke }, 0.2)
            end
        end)
        buttonFrame.MouseButton1Click:Connect(function()
            dialog.Close()
            safeCall(spec.Callback)
        end)
    end

    overlay.MouseButton1Click:Connect(function()
        dialog.Close()
        safeCall(opts.OnCancel)
    end)

    self._dialog = dialog
    tween(overlay, { BackgroundTransparency = 0.45 }, 0.25)
    tween(cardFrame, { BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.3, Enum.EasingStyle.Quint)
    tween(cardStroke, { Transparency = 0 }, 0.25)
    tween(cardScale, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
    for _, entry in ipairs(fading) do
        tween(entry[1], { [entry[2]] = entry[3] }, 0.25)
    end
    return dialog
end

function Window:Confirm(opts)
    opts = normalize(opts)
    return self:Dialog({
        Title = opts.Title or "Are you sure?",
        Content = opts.Content,
        OnCancel = opts.OnCancel,
        Buttons = {
            { Title = opts.CancelText or "Cancel", Callback = opts.OnCancel },
            { Title = opts.ConfirmText or "Confirm", Variant = "Primary", Callback = opts.Callback },
        },
    })
end

-- Visibility and minimization
function Window:Toggle(open)
    if self._destroyed then
        return
    end
    self.Open = open == true
    if not self.Open and self._stopCapture then self._stopCapture() end
    self._hideToken = (self._hideToken or 0) + 1
    self:_hideTooltip()
    local root = self.Root
    if self.Open then
        root.Visible = true
        self.Scale.Scale = self._fitScale * self._userScale * 0.94
        tween(self.Scale, { Scale = self._fitScale * self._userScale }, 0.35, Enum.EasingStyle.Back)
        tween(self.Shadow, { ImageTransparency = 0.6 }, 0.3)
        tween(self.BodyStroke, { Transparency = 0 }, 0.3)
    else
        tween(self.Scale, { Scale = self._fitScale * self._userScale * 0.94 }, 0.2, Enum.EasingStyle.Quint)
        tween(self.Shadow, { ImageTransparency = 1 }, 0.2)
        local token = self._hideToken
        task.delay(0.2, function()
            if token == self._hideToken and (not self.Open or self.Minimized) then
                root.Visible = false
            end
        end)
    end
    self:_syncRenderConnection()
    self:_refreshToggleButton()
end

function Window:_buildIsland()
    local island = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -50),
        Size = UDim2.fromOffset(0, 40),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 20,
        Parent = self.Gui,
    })
    corner(island, UDim.new(1, 0))
    local islandStroke = stroke(island, Theme.Stroke)
    padding(island, 8, 18)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = island,
    })
    local restoreButton = create("TextButton", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = 1,
        ZIndex = 21,
        Parent = island,
    })
    local row = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Parent = restoreButton,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 10),
        Parent = row,
    })
    local gameIcon = create("ImageLabel", {
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150",
        ScaleType = Enum.ScaleType.Fit,
        LayoutOrder = 1,
        Parent = row,
    })
    corner(gameIcon, UDim.new(0, 7))
    stroke(gameIcon)
    self._islandTitle = label({
        Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = self._gameTitle or game.Name,
        TextSize = 13, FontFace = Fonts.Bold, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2, Parent = row,
    })
    island.MouseEnter:Connect(function()
        tween(islandStroke, { Color = Theme.StrokeHover }, 0.12)
    end)
    island.MouseLeave:Connect(function()
        tween(islandStroke, { Color = Theme.Stroke }, 0.25)
    end)

    local moveHandle = create("TextButton", {
        Name = "Move island handle",
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "Move island",
        TextTransparency = 1,
        AutoButtonColor = false,
        LayoutOrder = 2,
        ZIndex = 21,
        Parent = island,
    })
    local moveIconParts = {}
    local function addMoveIconPart(size, x, y, rotation)
        local part = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, x, 0.5, y),
            Size = UDim2.fromOffset(size.X, size.Y),
            Rotation = rotation or 0,
            BackgroundColor3 = Theme.Muted,
            BorderSizePixel = 0,
            ZIndex = 22,
            Parent = moveHandle,
        })
        corner(part, UDim.new(1, 0))
        table.insert(moveIconParts, part)
    end
    addMoveIconPart(Vector2.new(14, 3), 0, 0, 0)
    addMoveIconPart(Vector2.new(3, 14), 0, 0, 0)
    addMoveIconPart(Vector2.new(7, 3), -2.5, -7.5, -45)
    addMoveIconPart(Vector2.new(7, 3), 2.5, -7.5, 45)
    addMoveIconPart(Vector2.new(7, 3), -2.5, 7.5, 45)
    addMoveIconPart(Vector2.new(7, 3), 2.5, 7.5, -45)
    addMoveIconPart(Vector2.new(7, 3), -7.5, -2.5, -45)
    addMoveIconPart(Vector2.new(7, 3), -7.5, 2.5, 45)
    addMoveIconPart(Vector2.new(7, 3), 7.5, -2.5, 45)
    addMoveIconPart(Vector2.new(7, 3), 7.5, 2.5, -45)
    moveHandle.MouseEnter:Connect(function()
        for _, part in ipairs(moveIconParts) do
            tween(part, { BackgroundColor3 = Theme.Text }, 0.12)
        end
    end)
    moveHandle.MouseLeave:Connect(function()
        for _, part in ipairs(moveIconParts) do
            tween(part, { BackgroundColor3 = Theme.Muted }, 0.2)
        end
    end)

    local function pointerForInput(input)
        if input and input.UserInputType == Enum.UserInputType.Touch then
            return Vector2.new(input.Position.X, input.Position.Y) + pointerShift
        end
        return pointerPosition()
    end

    local dragging, dragged = false, false
    local dragPointer, dragOrigin
    local function beginIslandDrag(input)
        if not isPress(input) then
            return
        end
        dragging, dragged = true, false
        dragPointer = pointerForInput(input)
        dragOrigin = island.AbsolutePosition - self.Gui.AbsolutePosition
    end
    restoreButton.InputBegan:Connect(beginIslandDrag)
    moveHandle.InputBegan:Connect(beginIslandDrag)
    restoreButton.Activated:Connect(function()
        if not dragged then
            self:Restore()
        end
    end)
    self:_listen("Changed", function(input)
        if not dragging or not isMove(input) then
            return
        end
        local point = pointerForInput(input)
        local delta = point - dragPointer
        if delta.Magnitude <= 4 then
            return
        end
        dragged = true
        self:_setIslandPosition(dragOrigin + delta)
    end)
    self:_listen("Ended", function(input)
        if dragging and isPress(input) then
            dragging = false
        end
    end)

    self.Island = island
end

function Window:Minimize()
    if self.Minimized or self._destroyed then
        return
    end
    if not self.Island then
        self:_buildIsland()
    end
    self.Minimized = true
    self:Toggle(false)
    self.Open = true
    local island = self.Island
    island.Visible = true
    local targetPosition
    if self._islandPosition then
        self:_setIslandPosition(self._islandPosition)
        targetPosition = island.Position
        island.Position = UDim2.fromOffset(self._islandPosition.X, self._islandPosition.Y - 50)
    else
        island.AnchorPoint = Vector2.new(0.5, 0)
        island.Position = UDim2.new(0.5, 0, 0, -50)
        targetPosition = UDim2.new(0.5, 0, 0, 14)
    end
    tween(island, { Position = targetPosition }, 0.5, Enum.EasingStyle.Back)
end

function Window:Restore()
    if not self.Minimized then
        return
    end
    self.Minimized = false
    self.Island.Visible = false
    self:Toggle(true)
end

-- Floating touch control.
function Window:_createToggleButton()
    local size = 50
    local button = create("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 18 + size / 2, 0.5, 0),
        Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 30,
        Parent = self.Gui,
    })
    corner(button, UDim.new(0, 12))
    stroke(button, Theme.Stroke)
    self._logoMark(button, 24, UDim2.new(0.5, -12, 0.5, 0))
    self.ToggleButton = button
    local dragging, moved, grab = false, false, Vector2.zero
    button.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging, moved = true, false
            grab = pointerPosition() - button.AbsolutePosition
        end
    end)
    self:_listen("Changed", function(input)
        if not dragging or not isMove(input) then
            return
        end
        local point = pointerPosition() - grab - self.Gui.AbsolutePosition
        if (point - (button.AbsolutePosition - self.Gui.AbsolutePosition)).Magnitude > 3 then
            moved = true
        end
        if moved then
            button.AnchorPoint = Vector2.zero
            button.Position = UDim2.fromOffset(
                math.clamp(point.X, 0, math.max(self.Gui.AbsoluteSize.X - size, 0)),
                math.clamp(point.Y, 0, math.max(self.Gui.AbsoluteSize.Y - size, 0))
            )
        end
    end)
    self:_listen("Ended", function(input)
        if not dragging or not isPress(input) then
            return
        end
        dragging = false
        if moved then
            return
        end
        ripple(button)
        if not self.Open then
            self:Toggle(true)
        elseif self.Minimized then
            self:Restore()
        else
            self:Minimize()
        end
    end)
end

function Window:_refreshToggleButton()
    if self.ToggleButton then
        self.ToggleButton.Visible = TOUCH
    end
end

function Window:PlayIntro()
    if self._introDone or self._destroyed then
        return
    end
    self._introDone = true
    local root = self.Root
    root.Visible = true
    self:_syncRenderConnection()
    self.Scale.Scale = self._fitScale * self._userScale * 0.9
    root.Position = UDim2.new(0.5, 0, 0.5, 24)
    self.Shadow.ImageTransparency = 1
    self.BodyStroke.Transparency = 1
    tween(self.Scale, { Scale = self._fitScale * self._userScale }, 0.5, Enum.EasingStyle.Back)
    tween(root, { Position = UDim2.fromScale(0.5, 0.5) }, 0.5, Enum.EasingStyle.Quint)
    tween(self.BodyStroke, { Transparency = 0 }, 0.35)
    tween(self.Shadow, { ImageTransparency = 0.6 }, 0.5)
    for index, tab in ipairs(self.Tabs) do
        popIn(tab._button, 0.1 + index * 0.05)
    end
    self.Indicator.Visible = false
    task.delay(0.15 + #self.Tabs * 0.05, function()
        if not self._destroyed and self.CurrentTab then
            self:_placeIndicator(self.CurrentTab)
        end
    end)
    local current = self.CurrentTab
    if current then
        local index = 0
        local function reveal(child)
            popIn(child, 0.25 + index * 0.035)
            index += 1
        end
        local columns = current._columnSet
        for _, child in ipairs(current.List:GetChildren()) do
            if child:IsA("GuiObject") then
                if columns and child == columns.Holder then
                    for _, column in ipairs({ columns.Left, columns.Right }) do
                        for _, boxFrame in ipairs(column:GetChildren()) do
                            if boxFrame:IsA("GuiObject") then
                                reveal(boxFrame)
                            end
                        end
                    end
                else
                    reveal(child)
                end
            end
        end
    end
end

-- Register cleanup to run once when the window is destroyed.
function Window:OnDestroy(callback)
    if type(callback) == "function" then
        table.insert(self._destroyHooks, callback)
    end
end

function Window:Destroy()
    if self._destroyed then
        return
    end
    self._destroyed = true
    if self._stopCapture then self._stopCapture() end
    for index = #self._destroyHooks, 1, -1 do
        safeCall(self._destroyHooks[index])
    end
    table.clear(self._destroyHooks)
    self:_syncRenderConnection()
    for element in pairs(self._elements) do
        element:Destroy()
    end
    for _, handlers in pairs(self._inputListeners) do table.clear(handlers) end
    table.clear(self._searchIndex)
    table.clear(self._toasts)
    for _, connection in ipairs(self._connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    table.clear(self._connections)
    if self._guiDestroying then
        forgetTree(self.Gui)
    else
        destroyUI(self.Gui)
    end
    for index, window in ipairs(Library.Windows) do
        if window == self then
            table.remove(Library.Windows, index)
            break
        end
    end
    if #Library.Windows == 0 then
        if themeDriver then
            themeDriver:Disconnect()
            themeDriver = nil
            shownTheme = table.clone(Theme)
        end
        for _, circle in ipairs(ripplePool) do destroyUI(circle) end
        table.clear(ripplePool)
    end
end

-- Home tab
local function panelCard(parent, height, order)
    local frame = create("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = order,
        Parent = parent,
    })
    frame:SetAttribute("NoDrag", true)
    corner(frame, UDim.new(0, 12))
    stroke(frame, Theme.Stroke, 0.22)
    return frame
end

local function homeCard(parent, order)
    local frame = panelCard(parent, 0, order)
    frame.AutomaticSize = Enum.AutomaticSize.Y
    padding(frame, 18, 18, 16, 16)
    create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
    return frame
end

local function homeCaption(parent, text, order)
    return label({
        Size = UDim2.new(1, 0, 0, 24),
        Text = string.upper(text),
        TextSize = 10,
        FontFace = Fonts.Bold,
        TextColor3 = Theme.Muted,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = order,
        Parent = parent,
    })
end

local function homeChip(parent, order, text, color)
    local chip = create("TextButton", {
        Size = UDim2.fromOffset(0, 24),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Surface3,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        Parent = parent,
    })
    corner(chip, UDim.new(0, 6))
    local chipStroke = stroke(chip)
    padding(chip, 9, 9)
    local text_ = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = text,
        TextSize = 12,
        TextColor3 = color or Theme.Muted,
        TextTruncate = Enum.TextTruncate.None,
        Parent = chip,
    })
    return chip, text_, chipStroke
end

local function homeToggleChip(parent, order, text, initial, callback)
    local chip, text_, chipStroke = homeChip(parent, order, text)
    local on = initial == true
    local function paint(duration)
        tween(chip, { BackgroundColor3 = on and Theme.Accent or Theme.Surface3, BackgroundTransparency = on and 0.85 or 0.2 }, duration)
        tween(chipStroke, { Color = on and Theme.Accent or Theme.Stroke, Transparency = on and 0.6 or 0 }, duration)
        tween(text_, { TextColor3 = on and Theme.Accent or Theme.Muted }, duration)
    end
    paint(0)
    chip.MouseButton1Click:Connect(function()
        on = not on
        paint(0.2)
        safeCall(callback, on)
    end)
    -- Repaint the chip without firing its callback.
    return chip, function(value)
        value = value == true
        if value ~= on then
            on = value
            paint(0.2)
        end
    end
end

-- Replace the player name in this UI; nil or an empty string restores it.
function Window:SetFakeName(fake)
    if type(fake) ~= "string" or (fake:gsub("%s", "")) == "" then
        fake = nil
    end
    self._fakeName = fake
    for _, entry in ipairs(self._nameLabels or {}) do
        local target = entry[1]
        if target and target.Parent then
            if fake then
                local prefix = entry[3] or (entry[2]:sub(1, 1) == "@" and "@") or ""
                target.Text = prefix .. fake
            else
                target.Text = entry[2]
            end
        end
    end
    if self._nameChipSync then
        self._nameChipSync(fake ~= nil)
    end
end

function Window:SetNameHidden(hidden)
    self:SetFakeName(hidden and (self._fakeNameChoice or "Hidden") or nil)
end

local function homeGraph(parent, order, title, ceiling)
    local cell = create("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
    label({
        Size = UDim2.new(1, 0, 0, 14),
        Text = string.upper(title),
        TextSize = 10,
        TextColor3 = Theme.Muted,
        Parent = cell,
    })
    local value = label({
        Position = UDim2.fromOffset(0, 16),
        Size = UDim2.new(1, 0, 0, 28),
        Text = "…",
        TextSize = 24,
        FontFace = Fonts.Bold,
        Parent = cell,
    })
    local track = create("Frame", {
        Position = UDim2.fromOffset(0, 50),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Parent = cell,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
        Parent = track,
    })
    local COUNT = 24
    local bars, samples = {}, {}
    for index = 1, COUNT do
        local bar = create("Frame", {
            Size = UDim2.new(1 / COUNT, -2, 0, 2),
            BackgroundColor3 = Theme.Surface3,
            BorderSizePixel = 0,
            LayoutOrder = index,
            Parent = track,
        })
        corner(bar, UDim.new(0, 2))
        bars[index] = bar
    end
    local function push(sample, color)
        table.insert(samples, sample)
        if #samples > COUNT then
            table.remove(samples, 1)
        end
        local top = ceiling or 1
        for _, s in ipairs(samples) do
            top = math.max(top, s)
        end
        local offset = COUNT - #samples
        for index, bar in ipairs(bars) do
            local s = samples[index - offset]
            local latest = index == COUNT
            tween(bar, {
                Size = UDim2.new(1 / COUNT, -2, s and math.max(s / top, 0.08) or 0, s and 0 or 2),
                BackgroundColor3 = (latest and color) or (s and Theme.Muted or Theme.Surface3),
                BackgroundTransparency = latest and 0 or (s and 0.6 or 0),
            }, 0.35, Enum.EasingStyle.Quint)
        end
    end
    return value, push
end

local function homeFigure(parent, order, title)
    local cell = create("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
    local value = label({
        Size = UDim2.new(1, -8, 0, 20),
        Text = "…",
        TextSize = 15,
        FontFace = Fonts.Bold,
        Parent = cell,
    })
    label({
        Position = UDim2.fromOffset(0, 21),
        Size = UDim2.new(1, -8, 0, 14),
        Text = string.upper(title),
        TextSize = 10,
        TextColor3 = Theme.Muted,
        Parent = cell,
    })
    return value
end

local function homeAction(parent, order, text, callback)
    local button = create("TextButton", {
        BackgroundColor3 = Theme.Surface3,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        LayoutOrder = order,
        Parent = parent,
    })
    corner(button, UDim.new(0, 9))
    local buttonStroke = stroke(button, Theme.Stroke, 0.2)
    local text_ = label({
        Size = UDim2.new(1, -8, 1, 0),
        Position = UDim2.fromOffset(4, 0),
        Text = text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Center,
        Parent = button,
    })
    button.MouseEnter:Connect(function()
        tween(button, { BackgroundTransparency = 0 }, 0.15, Enum.EasingStyle.Quint)
        tween(buttonStroke, { Color = Theme.StrokeHover }, 0.15)
        tween(text_, { TextColor3 = Theme.Accent }, 0.15)
    end)
    button.MouseLeave:Connect(function()
        tween(button, { BackgroundTransparency = 0.5 }, 0.25, Enum.EasingStyle.Quint)
        tween(buttonStroke, { Color = Theme.Stroke }, 0.25)
        tween(text_, { TextColor3 = Theme.Text }, 0.25)
    end)
    button.MouseButton1Click:Connect(function()
        ripple(button)
        safeCall(callback)
    end)
    return button
end

local function copyText(text)
    local env: any = (getgenv and getgenv()) or {}
    local fn = env.setclipboard or env.toclipboard or (env.syn and env.syn.write_clipboard) or (env.Clipboard and env.Clipboard.set)
    if type(fn) ~= "function" then
        return false
    end
    return pcall(fn, tostring(text))
end

local function fetchServers(order)
    local ok, result = pcall(function()
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100"):format(game.PlaceId, order)
        -- HttpGet is a host extension and may be unavailable on a standard client.
        local client = game :: DataModel & { HttpGet: (DataModel, string) -> string }
        return HttpService:JSONDecode(client:HttpGet(url))
    end)
    if ok and type(result) == "table" and type(result.data) == "table" then
        return result.data
    end
    return nil
end

function Window:Rejoin()
    self:Notify({ Title = "Rejoining", Content = "Teleporting back into this server", Duration = 3 })
    task.spawn(function()
        local ok, err = pcall(function()
            if #Players:GetPlayers() <= 1 or game.JobId == "" then
                TeleportService:Teleport(game.PlaceId, player)
            else
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
            end
        end)
        if not ok then
            self:Notify({ Title = "Rejoin failed", Content = tostring(err), Type = "Error", Duration = 4 })
        end
    end)
end

function Window:Hop(order, pick, title)
    task.spawn(function()
        local servers = fetchServers(order)
        if not servers then
            self:Notify({ Title = title .. " failed", Content = "Could not load the server list", Type = "Error", Duration = 4 })
            return
        end
        local candidates = {}
        for _, server in ipairs(servers) do
            if type(server) == "table" and server.id ~= game.JobId and tonumber(server.playing) and tonumber(server.maxPlayers) and server.playing < server.maxPlayers then
                table.insert(candidates, server)
            end
        end
        local target = #candidates > 0 and pick(candidates) or nil
        if not target then
            self:Notify({ Title = title .. " failed", Content = "No other open server found", Type = "Warning", Duration = 4 })
            return
        end
        self:Notify({ Title = title, Content = string.format("Joining a server with %d/%d players", target.playing, target.maxPlayers), Duration = 3 })
        local ok, err = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, target.id, player)
        end)
        if not ok then
            self:Notify({ Title = title .. " failed", Content = tostring(err), Type = "Error", Duration = 4 })
        end
    end)
end

-- BuildHome input: feature getters, figures, and optional banner info.
function Window:BuildHome(features, figures, info)
    local tab = self:Tab({
        Name = "Home",
        Icon = "house",
        PageTitle = "Home",
        Desc = "Welcome back, " .. (self._fakeName or player.DisplayName),
        NamePrefix = "Welcome back, ",
    })
    self.Home = tab
    local list = tab.List

    -- Banner
    local banner = panelCard(list, 152, tab:_nextOrder())
    banner.ClipsDescendants = true
    local bannerAccent = create("Frame", {
        Position = UDim2.fromOffset(0, 14),
        Size = UDim2.fromOffset(3, 44),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = banner,
    })
    corner(bannerAccent, UDim.new(1, 0))
    local bust = create("ImageLabel", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, 0),
        Size = UDim2.fromOffset(152, 152),
        BackgroundTransparency = 1,
        Image = "rbxthumb://type=AvatarBust&id=" .. player.UserId .. "&w=420&h=420",
        ScaleType = Enum.ScaleType.Fit,
        Parent = banner,
    })
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.45, 0),
            NumberSequenceKeypoint.new(1, 0),
        }),
        Parent = bust,
    })
    label({
        Position = UDim2.fromOffset(24, 22),
        Size = UDim2.new(1, -200, 0, 14),
        Text = "WELCOME BACK",
        TextSize = 10,
        TextColor3 = Theme.Muted,
        Parent = banner,
    })
    local nameLabel = label({
        Position = UDim2.fromOffset(24, 39),
        Size = UDim2.new(1, -200, 0, 34),
        Text = player.DisplayName,
        TextSize = 26,
        FontFace = Fonts.Bold,
        Parent = banner,
    })
    local userLabel = label({
        Position = UDim2.fromOffset(24, 74),
        Size = UDim2.new(1, -200, 0, 17),
        Text = "@" .. player.Name,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = banner,
    })
    table.insert(self._nameLabels, { nameLabel, player.DisplayName })
    table.insert(self._nameLabels, { userLabel, "@" .. player.Name })
    if self._fakeName then
        self:SetFakeName(self._fakeName)
    end
    local chips = create("Frame", {
        Position = UDim2.new(0, 24, 1, -42),
        Size = UDim2.new(1, -48, 0, 26),
        BackgroundTransparency = 1,
        Parent = banner,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
        Parent = chips,
    })
    local tierChip, tierText = homeChip(chips, 1, tostring((info and info.Tier) or self.Title), Theme.Accent)
    tierChip.Active = false
    tierText.FontFace = Fonts.Bold
    local _, syncNameChip = homeToggleChip(chips, 2, "Name", self._fakeName ~= nil, function(on)
        self:SetNameHidden(on)
    end)
    self._nameChipSync = syncNameChip
    homeToggleChip(chips, 3, "Avatar", false, function(on)
        tween(bust, { ImageTransparency = on and 1 or 0 }, 0.25)
        for _, image in ipairs(self._avatarImages or {}) do
            tween(image, { ImageTransparency = on and 1 or 0 }, 0.25)
        end
    end)

    -- Performance card
    local stats = homeCard(list, tab:_nextOrder())
    homeCaption(stats, "Live performance", 0)
    local graphs = create("Frame", { Size = UDim2.new(1, 0, 0, 76), BackgroundTransparency = 1, LayoutOrder = 1, Parent = stats })
    create("UIGridLayout", {
        CellPadding = UDim2.fromOffset(28, 0),
        CellSize = UDim2.new(0.5, -14, 0, 76),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = graphs,
    })
    create("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, LayoutOrder = 2, Parent = stats })
    local figureHolder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        Parent = stats,
    })
    padding(figureHolder, 0, 0, 12, 0)
    create("UIGridLayout", {
        CellPadding = UDim2.fromOffset(0, 8),
        CellSize = UDim2.new(0.25, 0, 0, 36),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = figureHolder,
    })
    local fpsValue, fpsPush = homeGraph(graphs, 1, "FPS", 60)
    local pingValue, pingPush = homeGraph(graphs, 2, "Ping", 100)
    local playersValue = homeFigure(figureHolder, 1, "Players")
    local sessionValue = homeFigure(figureHolder, 2, "Session")
    local extraValues = {}
    for index, figure in ipairs(figures or {}) do
        extraValues[index] = { Value = homeFigure(figureHolder, 2 + index, figure.Title), Get = figure.Get }
    end

    -- Server and feature status layout
    local split = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = tab:_nextOrder(),
        Parent = list,
    }) :: Frame
    local splitLayout = create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12), Parent = split })
    local function column(order)
        local frame = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = order,
            Parent = split,
        })
        create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
        return frame
    end
    local leftColumn, rightColumn = column(1), column(2)

    local gameCard = homeCard(leftColumn, 1)
    local head = create("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, LayoutOrder = 1, Parent = gameCard })
    local gameIcon = create("ImageLabel", {
        Size = UDim2.fromOffset(44, 44),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150",
        Parent = head,
    })
    corner(gameIcon, UDim.new(0, 10))
    stroke(gameIcon)
    local gameName = label({
        Position = UDim2.fromOffset(56, 3),
        Size = UDim2.new(1, -56, 0, 20),
        Text = "Loading",
        TextSize = 15,
        FontFace = Fonts.Bold,
        Parent = head,
    })
    local detail = label({
        Position = UDim2.fromOffset(56, 24),
        Size = UDim2.new(1, -56, 0, 16),
        Text = "",
        TextSize = 12,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = head,
    })
    local owner
    task.spawn(function()
        local info = getPlaceInfo()
        if self._destroyed then return end
        self:_setGameTitle(info and info.Name)
        gameName.Text = self._gameTitle
        owner = info and type(info.Creator) == "table" and info.Creator.Name or nil
    end)
    local actions = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = gameCard,
    })
    padding(actions, 0, 0, 12, 0)
    create("UIGridLayout", {
        CellPadding = UDim2.fromOffset(6, 6),
        CellSize = UDim2.new(0.25, -5, 0, 40),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = actions,
    })
    homeAction(actions, 1, "Rejoin", function() self:Rejoin() end)
    homeAction(actions, 2, "Hop", function()
        self:Hop("Desc", function(l) return l[math.random(1, #l)] end, "Server hop")
    end)
    homeAction(actions, 3, "Lowest", function()
        self:Hop("Asc", function(l)
            table.sort(l, function(a, b) return a.playing < b.playing end)
            return l[1]
        end, "Lowest server")
    end)
    homeAction(actions, 4, "Job ID", function()
        local ok = copyText(game.JobId)
        self:Notify({
            Title = ok and "Copied" or "Clipboard unavailable",
            Content = ok and "Job ID" or "Your executor has no setclipboard",
            Type = ok and "Success" or "Error",
            Duration = 2.5,
        })
    end)
    label({
        Size = UDim2.new(1, 0, 0, 26),
        Text = "Job " .. string.sub(game.JobId, 1, 8) .. "  ·  Place " .. game.PlaceId,
        TextSize = 11,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        TextYAlignment = Enum.TextYAlignment.Bottom,
        LayoutOrder = 3,
        Parent = gameCard,
    })

    local featureCard = homeCard(rightColumn, 1)
    homeCaption(featureCard, "Features", 0)
    local featureStates = {}
    for index, feature in ipairs(features or {}) do
        local row = create("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = index, Parent = featureCard })
        if index > 1 then
            create("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, Parent = row })
        end
        label({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -70, 1, 0), Text = feature.Name, TextSize = 13, Parent = row })
        local state = label({
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.fromOffset(60, 38),
            Text = "Off",
            TextSize = 12,
            TextColor3 = Theme.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = row,
        })
        featureStates[index] = { Label = state, Get = feature.Get, Last = nil }
    end

    local function fitSplit()
        local wide = split.AbsoluteSize.X / self.Scale.Scale >= 540
        splitLayout.FillDirection = wide and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
        local size = wide and UDim2.new(0.5, -5, 0, 0) or UDim2.new(1, 0, 0, 0)
        leftColumn.Size = size
        rightColumn.Size = size
    end
    split:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSplit)
    task.defer(fitSplit)

    -- Live refresh
    local releaseMetrics = acquirePerformanceMetrics()
    self:OnDestroy(releaseMetrics)
    local started = os.clock()
    local function refresh()
        local fps, ping = getPerformanceMetrics()
        fps = fps or 0
        fpsValue.Text = tostring(fps)
        local fpsColor = Library._healthColor(fps, 50, 30)
        tween(fpsValue, { TextColor3 = fpsColor }, 0.3)
        fpsPush(fps, fpsColor)
        ping = ping or 0
        pingValue.Text = ping .. "ms"
        local pingColor = Library._healthColor(ping, 90, 180, true)
        tween(pingValue, { TextColor3 = pingColor }, 0.3)
        pingPush(ping, pingColor)
        playersValue.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
        sessionValue.Text = formatDuration(os.clock() - started)
        for _, extra in ipairs(extraValues) do
            local good, text = pcall(extra.Get)
            extra.Value.Text = good and tostring(text) or "-"
        end
        local count = #Players:GetPlayers() .. "/" .. Players.MaxPlayers .. " players"
        detail.Text = owner and ("by " .. owner .. "  ·  " .. count) or count
        for _, entry in ipairs(featureStates) do
            local good, on = pcall(entry.Get)
            on = good and on == true
            if entry.Last ~= on then
                entry.Last = on
                entry.Label.Text = on and "On" or "Off"
                tween(entry.Label, { TextColor3 = on and Theme.Accent or Theme.Muted }, 0.25)
            end
        end
    end
    refresh()
    task.spawn(function()
        while not self._destroyed do
            task.wait(1)
            if not self._destroyed and self.Open and self.Root.Visible and self.CurrentTab == tab then
                refresh()
            end
        end
    end)
    return tab
end

-- Misc feature helpers
Library.MiscFeatureList = {
    { "GodMode", "God Mode" },
    { "Speed", "Movement Speed" },
    { "InfiniteJump", "Infinite Jump" },
    { "NoClip", "No Clip" },
    { "Fly", "Fly" },
    { "HideUsername", "Hide Username" },
    { "InstantPrompts", "Instant Prompts" },
    { "AutoRejoin", "Auto Rejoin" },
}

-- Resolve the feature list lazily so the Home tab can be built first.
function Library.MiscFeatures(getMisc)
    local list = {}
    for _, entry in ipairs(Library.MiscFeatureList) do
        local key = entry[1]
        table.insert(list, {
            Name = entry[2],
            Get = function()
                local misc = getMisc()
                return misc ~= nil and misc.Active[key] == true
            end,
        })
    end
    return list
end

-- Callbacks capture these tables before all controls and saved values exist.
type ValueControl<T> = {
    Get: (self: ValueControl<T>) -> T,
    Set: (self: ValueControl<T>, value: T, silent: boolean?) -> (boolean?, string?),
}

type GraphicsSnapshot = {
    quality: Enum.QualityLevel?,
    Decoration: boolean?,
    WaterWaveSize: number?,
    WaterWaveSpeed: number?,
    WaterReflectance: number?,
}

type MiscSnapshot = {
    health: { humanoid: Humanoid, max: number }?,
    walkSpeed: number?,
    platformStand: boolean?,
    humanoidName: string?,
    lowGraphics: GraphicsSnapshot?,
    fpsCap: number?,
}

function Window:_buildMisc(opts)
    opts = opts or {}
    local Workspace = game:GetService("Workspace")
    local ProximityPromptService = game:GetService("ProximityPromptService")
    local window = self

    local tab = self:Tab({
        Name = opts.Name or "Misc",
        Icon = opts.Icon or "settings",
        PageTitle = opts.Name or "Misc",
        Desc = "Works in every game",
    })

    local active: { [string]: boolean } = {}
    local saved: MiscSnapshot = {}
    local bags = {}
    local appliers = {}
    local toggles: { [string]: ValueControl<boolean> } = {}
    local controls: { [string]: ValueControl<string | number> } = {}
    local weakKeys = { __mode = "k" }

    -- Track each feature resource for centralized cleanup.
    local function hold(name, item)
        local list = bags[name]
        if not list then
            list = {}
            bags[name] = list
        end
        table.insert(list, item)
        return item
    end

    local function clearBag(name)
        local list = bags[name]
        bags[name] = nil
        if not list then
            return
        end
        for _, item in ipairs(list) do
            local kind = typeof(item)
            if kind == "RBXScriptConnection" then
                item:Disconnect()
            elseif kind == "Instance" then
                pcall(item.Destroy, item)
            elseif kind == "function" then
                pcall(item)
            end
        end
    end

    local function humanoid()
        local char = player.Character
        return char and char:FindFirstChildOfClass("Humanoid")
    end

    local function rootPart()
        local char = player.Character
        return char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
    end

    local function trimmed(value)
        local text = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
        return text
    end

    local function sliderValue(name, fallback)
        local slider = controls[name]
        local value = slider and slider:Get()
        return tonumber(value) or fallback
    end

    -- God mode
    appliers.GodMode = function()
        clearBag("god")
        local hum = humanoid()
        if not active.GodMode then
            local record = saved.health
            if record and hum and record.humanoid == hum and hum.Health > 0 then
                hum.MaxHealth = record.max
                hum.Health = math.min(hum.Health, record.max)
            end
            saved.health = nil
            return
        end
        if not hum then
            return
        end
        if not saved.health or saved.health.humanoid ~= hum then
            saved.health = { humanoid = hum, max = hum.MaxHealth }
        end
        hum.MaxHealth = math.huge
        hum.Health = math.huge
        hold("god", hum.HealthChanged:Connect(function()
            if active.GodMode and hum.Parent and hum.Health > 0 and hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
        end))
        hold("god", hum:GetPropertyChangedSignal("MaxHealth"):Connect(function()
            if active.GodMode and hum.MaxHealth ~= math.huge then
                hum.MaxHealth = math.huge
                hum.Health = math.huge
            end
        end))
    end

    -- Movement speed
    appliers.Speed = function()
        clearBag("speed")
        local hum = humanoid()
        if not active.Speed then
            if hum and saved.walkSpeed then
                hum.WalkSpeed = saved.walkSpeed
            end
            saved.walkSpeed = nil
            return
        end
        if not hum then
            return
        end
        saved.walkSpeed = saved.walkSpeed or hum.WalkSpeed
        hum.WalkSpeed = sliderValue("SpeedSlider", 50)
        hold("speed", hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            local target = sliderValue("SpeedSlider", 50)
            if active.Speed and hum.WalkSpeed ~= target then
                hum.WalkSpeed = target
            end
        end))
    end

    -- Infinite jump
    appliers.InfiniteJump = function()
        clearBag("jump")
        if not active.InfiniteJump then
            return
        end
        hold("jump", UserInputService.JumpRequest:Connect(function()
            local hum = humanoid()
            if hum and hum:GetState() ~= Enum.HumanoidStateType.Dead then
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end))
    end

    -- No clip
    local clipped = setmetatable({}, weakKeys)
    appliers.NoClip = function()
        clearBag("noclip")
        if not active.NoClip then
            for part in pairs(clipped) do
                if part.Parent then
                    part.CanCollide = true
                end
                clipped[part] = nil
            end
            return
        end
        hold("noclip", RunService.Stepped:Connect(function()
            local char = player.Character
            if not char then
                return
            end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    clipped[part] = true
                    part.CanCollide = false
                end
            end
        end))
    end

    -- Fly
    local flyJumpUntil = 0
    appliers.Fly = function()
        clearBag("fly")
        local hum = humanoid()
        if hum and saved.platformStand ~= nil then
            hum.PlatformStand = saved.platformStand
        end
        saved.platformStand = nil
        if not active.Fly then
            return
        end
        local root = rootPart()
        if not hum or not root then
            return
        end
        local velocity = Instance.new("BodyVelocity")
        velocity.Name = "igkiiFlyVelocity"
        velocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
        velocity.Velocity = Vector3.zero
        velocity.Parent = root
        local gyro = Instance.new("BodyGyro")
        gyro.Name = "igkiiFlyGyro"
        gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
        gyro.P = 9e4
        gyro.D = 500
        gyro.CFrame = root.CFrame
        gyro.Parent = root
        hold("fly", velocity)
        hold("fly", gyro)
        saved.platformStand = hum.PlatformStand
        hum.PlatformStand = true
        hold("fly", UserInputService.JumpRequest:Connect(function()
            flyJumpUntil = os.clock() + 0.2
        end))
        hold("fly", RunService.RenderStepped:Connect(function()
            local cam = Workspace.CurrentCamera
            if not cam or not velocity.Parent then
                return
            end
            local move = hum.MoveDirection
            local direction = Vector3.zero
            if move.Magnitude > 0 then
                local relative = cam.CFrame:VectorToObjectSpace(move)
                direction = cam.CFrame.RightVector * relative.X + cam.CFrame.LookVector * -relative.Z
                if direction.Magnitude > 0 then
                    direction = direction.Unit * math.min(move.Magnitude, 1)
                end
            end
            local vertical = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) or os.clock() < flyJumpUntil then
                vertical += 1
            end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
                vertical -= 1
            end
            velocity.Velocity = (direction + Vector3.new(0, vertical, 0)) * sliderValue("FlySlider", 60)
            local look = cam.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.001 then
                gyro.CFrame = CFrame.lookAt(Vector3.zero, flat)
            end
        end))
    end

    -- Hide username
    local nameFake = "Player"
    local nameTouched = setmetatable({}, weakKeys)   -- label -> { orig, set }
    local nameWatch = setmetatable({}, weakKeys)     -- label -> Text connection
    local nameGeneration = 0

    local function fakeName()
        local text = trimmed(controls.FakeName and controls.FakeName:Get())
        if text == "" then
            text = "Player"
        end
        return text
    end

    local function escapePattern(text)
        return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
    end

    -- Replace the real name once, avoiding repeated substitutions.
    local MARK_HANDLE, MARK_NAME = "\1h\1", "\1n\1"
    local function swapNames(text, fake)
        local result = text
        for _, target in ipairs({
            { "@" .. player.Name, MARK_HANDLE },
            { player.Name, MARK_NAME },
            { player.DisplayName, MARK_NAME },
        }) do
            local find = target[1]
            if find ~= "" and result:find(find, 1, true) then
                result = result:gsub(escapePattern(find), target[2])
            end
        end
        if result == text then
            return text
        end
        local plain = fake:gsub("%%", "%%%%")
        local handle = ("@" .. fake):gsub("%%", "%%%%")
        result = result:gsub(MARK_HANDLE, handle)
        result = result:gsub(MARK_NAME, plain)
        return result
    end

    local function scrub(label)
        if not active.HideUsername or not (label:IsA("TextLabel") or label:IsA("TextButton")) then
            return
        end
        if window.Gui and label:IsDescendantOf(window.Gui) then
            return
        end
        local current = label.Text
        local info = nameTouched[label]
        if info and current == info.set then
            return
        end
        local swapped = swapNames(current, nameFake)
        if swapped ~= current then
            nameTouched[label] = { orig = current, set = swapped }
            label.Text = swapped
            if not nameWatch[label] then
                nameWatch[label] = label:GetPropertyChangedSignal("Text"):Connect(function()
                    scrub(label)
                end)
            end
        end
    end

    local function restoreNames()
        for label, connection in pairs(nameWatch) do
            connection:Disconnect()
            nameWatch[label] = nil
        end
        for label, info in pairs(nameTouched) do
            if label.Parent and label.Text == info.set then
                label.Text = info.orig
            end
            nameTouched[label] = nil
        end
    end

    local function nameRoots()
        local roots = {}
        pcall(function()
            table.insert(roots, game:GetService("CoreGui"))
        end)
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if gui then
            table.insert(roots, gui)
        end
        return roots
    end

    appliers.HideUsername = function()
        nameGeneration += 1
        local generation = nameGeneration
        clearBag("hidename")
        restoreNames()
        local hum = humanoid()
        if active.HideUsername then
            nameFake = fakeName()
            window._fakeNameChoice = nameFake
            window:SetFakeName(nameFake)
            if hum then
                if saved.humanoidName == nil then
                    saved.humanoidName = hum.DisplayName
                end
                hum.DisplayName = nameFake
            end
            for _, root in ipairs(nameRoots()) do
                hold("hidename", root.DescendantAdded:Connect(scrub))
            end
            task.spawn(function()
                while active.HideUsername and generation == nameGeneration do
                    local count = 0
                    for _, root in ipairs(nameRoots()) do
                        local ok, list = pcall(root.GetDescendants, root)
                        if ok then
                            for _, instance in ipairs(list) do
                                if generation ~= nameGeneration then
                                    return
                                end
                                scrub(instance)
                                count += 1
                                if count % 1500 == 0 then
                                    task.wait()
                                end
                            end
                        end
                    end
                    task.wait(1.5)
                end
            end)
        else
            window:SetFakeName(nil)
            if hum and saved.humanoidName ~= nil then
                hum.DisplayName = saved.humanoidName
            end
            saved.humanoidName = nil
        end
    end

    -- Instant prompts
    local promptHold = setmetatable({}, weakKeys)
    local function makeInstant(prompt)
        if prompt:IsA("ProximityPrompt") and prompt.HoldDuration ~= 0 then
            if promptHold[prompt] == nil then
                promptHold[prompt] = prompt.HoldDuration
            end
            prompt.HoldDuration = 0
        end
    end

    local promptSweep = 0
    appliers.InstantPrompts = function()
        clearBag("prompts")
        promptSweep += 1
        local sweep = promptSweep
        if not active.InstantPrompts then
            for prompt, original in pairs(promptHold) do
                if prompt.Parent then
                    prompt.HoldDuration = original
                end
                promptHold[prompt] = nil
            end
            return
        end
        hold("prompts", Workspace.DescendantAdded:Connect(makeInstant))
        hold("prompts", ProximityPromptService.PromptShown:Connect(makeInstant))
        task.spawn(function()
            local count = 0
            for _, descendant in ipairs(Workspace:GetDescendants()) do
                if sweep ~= promptSweep then
                    return
                end
                makeInstant(descendant)
                count += 1
                if count % 4000 == 0 then
                    task.wait()
                end
            end
        end)
    end

    -- Visual and performance helpers
    local function service(name)
        return game:GetService(name)
    end

    local function setProperty(object, property, value)
        pcall(function()
            object[property] = value
        end)
    end

    -- Track original property values and restore them when disabled.
    local function pinProperties(key, getObject, values)
        local original
        return function()
            clearBag(key)
            local object = getObject()
            if active[key] and object then
                if not original then
                    original = {}
                    for property in pairs(values) do
                        local ok, value = pcall(function()
                            return object[property]
                        end)
                        if ok then
                            original[property] = value
                        end
                    end
                end
                for property, value in pairs(values) do
                    setProperty(object, property, value)
                    pcall(function()
                        hold(key, object:GetPropertyChangedSignal(property):Connect(function()
                            local ok, current = pcall(function()
                                return object[property]
                            end)
                            if active[key] and ok and current ~= value then
                                setProperty(object, property, value)
                            end
                        end))
                    end)
                end
            elseif original then
                if object then
                    for property, value in pairs(original) do
                        setProperty(object, property, value)
                    end
                end
                original = nil
            end
        end
    end

    -- Apply to existing and newly added instances; retain undo handlers.
    local function trackInstances(key, getRoots, classes, apply, undo)
        local originals = setmetatable({}, weakKeys)
        local generation = 0
        local function keep(instance, property, value)
            hold(key, instance:GetPropertyChangedSignal(property):Connect(function()
                if originals[instance] ~= nil and instance[property] ~= value then
                    instance[property] = value
                end
            end))
        end
        local function handle(instance)
            if originals[instance] ~= nil then
                return
            end
            for _, class in ipairs(classes) do
                if instance:IsA(class) then
                    local ok, original = pcall(apply, instance, keep)
                    if ok then
                        originals[instance] = original or true
                    end
                    return
                end
            end
        end
        return function(on)
            generation += 1
            local mine = generation
            clearBag(key)
            if on then
                local roots = getRoots()
                for _, root in ipairs(roots) do
                    hold(key, root.DescendantAdded:Connect(handle))
                end
                task.spawn(function()
                    local count = 0
                    for _, root in ipairs(roots) do
                        for _, instance in ipairs(root:GetDescendants()) do
                            if mine ~= generation then
                                return
                            end
                            handle(instance)
                            count += 1
                            if count % 3000 == 0 then
                                task.wait()
                            end
                        end
                    end
                end)
            else
                for instance, original in pairs(originals) do
                    pcall(undo, instance, original)
                    originals[instance] = nil
                end
            end
        end
    end

    local function lighting()
        return service("Lighting")
    end

    local function lightingRoots()
        local roots = { lighting() }
        if Workspace.CurrentCamera then
            table.insert(roots, Workspace.CurrentCamera)
        end
        return roots
    end

    local function workspaceRoots()
        return { Workspace }
    end

    -- Visual options
    appliers.FullBright = pinProperties("FullBright", lighting, {
        Brightness = 2,
        ClockTime = 14,
        Ambient = Color3.fromRGB(178, 178, 178),
        OutdoorAmbient = Color3.fromRGB(178, 178, 178),
    })
    appliers.NoFog = pinProperties("NoFog", lighting, { FogStart = 0, FogEnd = 1e9 })

    local blurTracker = trackInstances("RemoveBlur", lightingRoots, { "BlurEffect", "DepthOfFieldEffect" }, function(instance, keep)
        local original = { enabled = instance.Enabled }
        instance.Enabled = false
        keep(instance, "Enabled", false)
        return original
    end, function(instance, original)
        instance.Enabled = original.enabled
    end)
    appliers.RemoveBlur = function()
        blurTracker(active.RemoveBlur == true)
    end

    local bloomTracker = trackInstances("DisableBloom", lightingRoots, { "BloomEffect" }, function(instance, keep)
        local original = { enabled = instance.Enabled }
        instance.Enabled = false
        keep(instance, "Enabled", false)
        return original
    end, function(instance, original)
        instance.Enabled = original.enabled
    end)
    appliers.DisableBloom = function()
        bloomTracker(active.DisableBloom == true)
    end

    local atmosphereTracker = trackInstances("DisableAtmosphere", lightingRoots, { "Atmosphere" }, function(instance, keep)
        local original = { density = instance.Density, haze = instance.Haze, glare = instance.Glare }
        instance.Density = 0
        instance.Haze = 0
        instance.Glare = 0
        keep(instance, "Density", 0)
        keep(instance, "Haze", 0)
        keep(instance, "Glare", 0)
        return original
    end, function(instance, original)
        instance.Density = original.density
        instance.Haze = original.haze
        instance.Glare = original.glare
    end)
    appliers.DisableAtmosphere = function()
        atmosphereTracker(active.DisableAtmosphere == true)
    end

    -- Best-effort camera adjustment; game-specific camera systems may differ.
    appliers.NoCameraShake = function()
        clearBag("noshake")
        local step = "igkiiNoCameraShake"
        pcall(function()
            RunService:UnbindFromRenderStep(step)
        end)
        if not active.NoCameraShake then
            return
        end
        RunService:BindToRenderStep(step, Enum.RenderPriority.Camera.Value + 1, function()
            local hum = humanoid()
            if hum and hum.CameraOffset ~= Vector3.zero then
                hum.CameraOffset = Vector3.zero
            end
            local cam = Workspace.CurrentCamera
            if cam then
                local position, look = cam.CFrame.Position, cam.CFrame.LookVector
                if math.abs(look.Y) < 0.999 then
                    cam.CFrame = CFrame.lookAt(position, position + look)
                end
            end
        end)
        hold("noshake", function()
            pcall(function()
                RunService:UnbindFromRenderStep(step)
            end)
        end)
    end

    -- Performance options
    local statsLabel, statsHolder
    local function refreshStats()
        clearBag("stats")
        if not active.FpsCounter and not active.PingDisplay then
            return
        end
        local gui = Instance.new("ScreenGui")
        gui.Name = "igkiiStats"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 998
        statsHolder = Instance.new("Frame")
        statsHolder.Position = UDim2.fromOffset(12, 64)
        statsHolder.Size = UDim2.fromOffset(112, 30)
        statsHolder.BackgroundColor3 = Color3.fromRGB(10, 12, 10)
        statsHolder.BackgroundTransparency = 0.25
        statsHolder.BorderSizePixel = 0
        statsHolder.Parent = gui
        local holderCorner = Instance.new("UICorner")
        holderCorner.CornerRadius = UDim.new(0, 8)
        holderCorner.Parent = statsHolder
        statsLabel = Instance.new("TextLabel")
        statsLabel.Size = UDim2.fromScale(1, 1)
        statsLabel.BackgroundTransparency = 1
        statsLabel.Font = Enum.Font.GothamMedium
        statsLabel.TextSize = 14
        statsLabel.TextColor3 = Theme.Accent
        statsLabel.Text = ""
        statsLabel.Parent = statsHolder
        local parent = (window.Gui and window.Gui.Parent) or player:FindFirstChildOfClass("PlayerGui")
        gui.Parent = parent
        hold("stats", gui)

        local label, holder = statsLabel, statsHolder
        hold("stats", acquirePerformanceMetrics())
        local refreshElapsed = 0
        hold("stats", RunService.Heartbeat:Connect(function(dt)
            refreshElapsed += dt
            if refreshElapsed < 0.25 then
                return
            end
            refreshElapsed = 0
            local fps, ping = getPerformanceMetrics()
            local lines = {}
            if active.FpsCounter then
                table.insert(lines, "FPS  " .. tostring(fps or 0))
            end
            if active.PingDisplay then
                table.insert(lines, "Ping  " .. (ping and (tostring(ping) .. " ms") or "--"))
            end
            label.Text = table.concat(lines, "\n")
            holder.Size = UDim2.fromOffset(112, #lines * 18 + 12)
        end))
    end
    appliers.FpsCounter = refreshStats
    appliers.PingDisplay = refreshStats

    local TERRAIN_PROPERTIES = { "Decoration", "WaterWaveSize", "WaterWaveSpeed", "WaterReflectance" }
    appliers.LowGraphics = function()
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if active.LowGraphics then
            if not saved.lowGraphics then
                local original: GraphicsSnapshot = {}
                pcall(function()
                    original.quality = settings().Rendering.QualityLevel
                end)
                if terrain then
                    for _, property in ipairs(TERRAIN_PROPERTIES) do
                        pcall(function()
                            original[property] = terrain[property]
                        end)
                    end
                end
                saved.lowGraphics = original
            end
            pcall(function()
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            end)
            if terrain then
                setProperty(terrain, "Decoration", false)
                setProperty(terrain, "WaterWaveSize", 0)
                setProperty(terrain, "WaterWaveSpeed", 0)
                setProperty(terrain, "WaterReflectance", 0)
            end
        elseif saved.lowGraphics then
            local original = saved.lowGraphics
            saved.lowGraphics = nil
            if original.quality ~= nil then
                pcall(function()
                    settings().Rendering.QualityLevel = original.quality
                end)
            end
            if terrain then
                for _, property in ipairs(TERRAIN_PROPERTIES) do
                    if original[property] ~= nil then
                        setProperty(terrain, property, original[property])
                    end
                end
            end
        end
    end

    appliers.DisableShadows = pinProperties("DisableShadows", lighting, { GlobalShadows = false })

    local particleTracker = trackInstances("ReduceParticles", workspaceRoots, { "ParticleEmitter", "Fire", "Smoke", "Sparkles", "Trail" }, function(instance)
        if instance:IsA("ParticleEmitter") then
            local rate = instance.Rate
            instance.Rate = rate * 0.25
            return { rate = rate }
        end
        local enabled = instance.Enabled
        instance.Enabled = false
        return { enabled = enabled }
    end, function(instance, original)
        if original.rate then
            instance.Rate = original.rate
        else
            instance.Enabled = original.enabled
        end
    end)
    appliers.ReduceParticles = function()
        particleTracker(active.ReduceParticles == true)
    end

    local textureTracker = trackInstances("HideTextures", workspaceRoots, { "BasePart", "Decal", "SurfaceAppearance" }, function(instance)
        if instance:IsA("BasePart") then
            local original = { material = instance.Material, reflectance = instance.Reflectance }
            instance.Material = Enum.Material.SmoothPlastic
            instance.Reflectance = 0
            if instance:IsA("MeshPart") then
                local ok, id = pcall(function()
                    return instance.TextureID
                end)
                if ok and id ~= "" then
                    original.texture = id
                    setProperty(instance, "TextureID", "")
                end
            end
            return original
        elseif instance:IsA("SurfaceAppearance") then
            local original = { parent = instance.Parent, instance = instance }
            instance.Parent = nil
            return original
        end
        local original = { transparency = instance.Transparency }
        instance.Transparency = 1
        return original
    end, function(instance, original)
        if original.material then
            instance.Material = original.material
            instance.Reflectance = original.reflectance
            if original.texture then
                setProperty(instance, "TextureID", original.texture)
            end
        elseif original.parent then
            instance.Parent = original.parent
        else
            instance.Transparency = original.transparency
        end
    end)
    appliers.HideTextures = function()
        textureTracker(active.HideTextures == true)
    end

    -- Set the client FPS cap when the executor exposes setfpscap.
    appliers.UncappedFps = function()
        if active.UncappedFps then
            if type(setfpscap) ~= "function" then
                active.UncappedFps = false
                window:Notify({ Title = "Uncapped FPS", Content = "This executor has no setfpscap", Type = "Warning", Duration = 3 })
                pcall(function()
                    toggles.UncappedFps:Set(false, true)
                end)
                return
            end
            if saved.fpsCap == nil then
                local cap = type(getfpscap) == "function" and tonumber(getfpscap()) or nil
                saved.fpsCap = (cap and cap > 0 and cap < 9999) and cap or 240
            end
            pcall(setfpscap, 9999)
        elseif saved.fpsCap ~= nil then
            if type(setfpscap) == "function" then
                pcall(setfpscap, saved.fpsCap)
            end
            saved.fpsCap = nil
        end
    end

    -- Auto rejoin and restore the queued config after teleporting.
    appliers.AutoRejoin = function()
        clearBag("rejoin")
        if not active.AutoRejoin then
            return
        end
        local CoreGui = service("CoreGui")
        local GuiService = service("GuiService")
        local TeleportService = service("TeleportService")
        local env = (getgenv and getgenv()) or _G
        local synApi = env.syn
        local queue = queue_on_teleport or queueonteleport or (type(synApi) == "table" and synApi.queue_on_teleport)

        local running = false
        local function rejoin()
            if running then
                return
            end
            running = true
            task.spawn(function()
                if window._destroyed or not active.AutoRejoin then return end
                if not Library:GetAutoLoad() then
                    local snapshot = "_rejoin_" .. tostring(player.UserId)
                    local okSave = window:SaveConfig(snapshot)
                    if okSave then
                        Library:SetRejoinConfig(snapshot)
                    end
                end
                if type(queue) == "function" and type(env.IGKII_LOADER) == "string" then
                    pcall(queue, env.IGKII_LOADER)
                end
                for attempt = 1, 6 do
                    if window._destroyed or not active.AutoRejoin then return end
                    pcall(function()
                        if attempt == 1 then
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
                        else
                            TeleportService:Teleport(game.PlaceId, player)
                        end
                    end)
                    task.wait(8)
                end
                running = false
            end)
        end

        local function onPrompt(child)
            if child.Name == "ErrorPrompt" then
                rejoin()
            end
        end
        task.spawn(function()
            local ok, overlay = pcall(function()
                local prompts = CoreGui:WaitForChild("RobloxPromptGui", 10)
                return prompts and prompts:WaitForChild("promptOverlay", 10)
            end)
            if ok and overlay and active.AutoRejoin then
                hold("rejoin", overlay.ChildAdded:Connect(onPrompt))
                for _, child in ipairs(overlay:GetChildren()) do
                    onPrompt(child)
                end
            end
        end)
        hold("rejoin", GuiService.ErrorMessageChanged:Connect(function()
            if (GuiService:GetErrorMessage() or "") ~= "" then
                rejoin()
            end
        end))

        if type(queue) ~= "function" or type(env.IGKII_LOADER) ~= "string" then
            window:Notify({ Title = "Auto Rejoin", Content = "Put the loader in your autoexec folder so it runs again after rejoining", Type = "Warning", Duration = 5 })
        elseif not Library:GetAutoLoad() then
            window:Notify({ Title = "Auto Rejoin", Content = "Auto Load is off, so your current settings are carried over once", Duration = 4 })
        end
    end

    -- UI options
    local function setActive(name, value)
        active[name] = value == true
        local ok, err = pcall(appliers[name])
        if not ok then
            warn("[igkii] " .. name .. " failed: " .. tostring(err))
            window:Notify({ Title = name, Content = "Could not apply this in this game", Type = "Warning", Duration = 3 })
        end
    end

    local function featureToggle(box, name, title, description)
        toggles[name] = box:Toggle({
            Name = title,
            Desc = description,
            Flag = "Misc." .. name,
            Callback = function(value)
                setActive(name, value)
            end,
        })
    end

    -- Layout: character and utility controls on the left; display controls on the right.
    local unload

    local character = tab:Groupbox({ Name = "Character", Side = "Left" })
    toggles.GodMode = character:Toggle({
        Name = "God Mode",
        Desc = "Keeps your health full (client side)",
        Flag = "Misc.GodMode",
        Callback = function(value)
            setActive("GodMode", value)
        end,
    })
    toggles.Speed = character:Toggle({
        Name = "Movement Speed",
        Desc = "Run faster than normal",
        Flag = "Misc.Speed",
        Callback = function(value)
            setActive("Speed", value)
        end,
    })
    controls.SpeedSlider = character:Slider({
        Name = "Speed",
        Min = 16,
        Max = 300,
        Step = 1,
        Default = 50,
        Flag = "Misc.SpeedValue",
        Callback = function()
            if active.Speed then
                setActive("Speed", true)
            end
        end,
    })
    toggles.InfiniteJump = character:Toggle({
        Name = "Infinite Jump",
        Desc = "Jump again in mid-air",
        Flag = "Misc.InfiniteJump",
        Callback = function(value)
            setActive("InfiniteJump", value)
        end,
    })
    toggles.Fly = character:Toggle({
        Name = "Fly",
        Desc = "Space up, Ctrl or Q down",
        Flag = "Misc.Fly",
        Callback = function(value)
            setActive("Fly", value)
        end,
    })
    controls.FlySlider = character:Slider({
        Name = "Fly Speed",
        Min = 10,
        Max = 300,
        Step = 1,
        Default = 60,
        Flag = "Misc.FlySpeed",
    })
    toggles.NoClip = character:Toggle({
        Name = "No Clip",
        Desc = "Walk through walls",
        Flag = "Misc.NoClip",
        Callback = function(value)
            setActive("NoClip", value)
        end,
    })

    local utility = tab:Groupbox({ Name = "Utility", Side = "Left" })
    toggles.HideUsername = utility:Toggle({
        Name = "Hide Username",
        Desc = "Replaces it everywhere on screen",
        Flag = "Misc.HideUsername",
        Callback = function(value)
            setActive("HideUsername", value)
        end,
    })
    controls.FakeName = utility:Input({
        Name = "Fake Name",
        Placeholder = "Type any name...",
        Default = "",
        Flag = "Misc.FakeName",
        Callback = function()
            if active.HideUsername then
                setActive("HideUsername", true)
            end
        end,
    })
    featureToggle(utility, "InstantPrompts", "Instant Prompts", "Hold prompts trigger at once")
    featureToggle(utility, "UncappedFps", "Uncapped FPS", "Removes the 240 FPS limit")
    featureToggle(utility, "AutoRejoin", "Auto Rejoin", "Rejoins and reloads your config")
    utility:Button({
        Name = "Turn Off Everything",
        Callback = function()
            unload(false)
            window:Notify({ Title = "Misc", Content = "Every feature is off", Type = "Success", Duration = 2 })
        end,
    })

    local visual = tab:Groupbox({ Name = "Visual", Side = "Right" })
    featureToggle(visual, "FullBright", "Full Bright", "Brightens dark areas at any time")
    featureToggle(visual, "NoFog", "No Fog", "A clear view across the map")
    featureToggle(visual, "RemoveBlur", "Remove Blur", "Keeps the screen sharp")
    featureToggle(visual, "DisableBloom", "Disable Bloom", "Removes glow on bright objects")
    featureToggle(visual, "DisableAtmosphere", "Disable Atmosphere", "A cleaner, less hazy view")
    featureToggle(visual, "NoCameraShake", "Disable Camera Shake", "A steadier camera (best effort)")
    featureToggle(visual, "FpsCounter", "FPS Counter", "Shows frames per second")
    featureToggle(visual, "PingDisplay", "Ping Display", "Shows latency in ms")

    local performance = tab:Groupbox({ Name = "Performance", Side = "Right" })
    featureToggle(performance, "LowGraphics", "Low Graphics", "Lowers quality and water detail")
    featureToggle(performance, "DisableShadows", "Disable Shadows", "Less rendering work")
    featureToggle(performance, "ReduceParticles", "Reduce Particle Effects", "Fewer particles on screen")
    featureToggle(performance, "HideTextures", "Hide Textures", "Simpler surfaces, less detail")

    -- Potato mode toggles the performance options as a group.
    local POTATO_FEATURES = { "LowGraphics", "DisableShadows", "ReduceParticles", "HideTextures", "RemoveBlur", "DisableBloom", "DisableAtmosphere" }
    local potatoTurnedOn = {}
    toggles.PotatoMode = performance:Toggle({
        Name = "Potato Graphics Mode",
        Desc = "Lowest settings, best performance",
        Flag = "Misc.PotatoMode",
        Callback = function(value)
            active.PotatoMode = value == true
            if value then
                for _, name in ipairs(POTATO_FEATURES) do
                    if toggles[name] and not toggles[name]:Get() then
                        potatoTurnedOn[name] = true
                        toggles[name]:Set(true)
                    end
                end
            else
                for name in pairs(potatoTurnedOn) do
                    potatoTurnedOn[name] = nil
                    if toggles[name] then
                        toggles[name]:Set(false)
                    end
                end
            end
        end,
    })

    -- Reapply character-bound options after respawn.
    local CHARACTER_FEATURES = { "GodMode", "Speed", "Fly", "HideUsername" }
    hold("core", player.CharacterAdded:Connect(function(char)
        saved.health, saved.walkSpeed, saved.platformStand, saved.humanoidName = nil, nil, nil, nil
        char:WaitForChild("Humanoid", 10)
        char:WaitForChild("HumanoidRootPart", 10)
        task.wait(0.1)
        if window._destroyed then
            return
        end
        for _, name in ipairs(CHARACTER_FEATURES) do
            if active[name] then
                setActive(name, true)
            end
        end
    end))

    local ORDER = {
        "Fly", "NoClip", "Speed", "GodMode", "InfiniteJump", "HideUsername", "InstantPrompts",
        "FullBright", "NoFog", "RemoveBlur", "DisableBloom", "DisableAtmosphere", "NoCameraShake",
        "FpsCounter", "PingDisplay", "LowGraphics", "DisableShadows", "ReduceParticles", "HideTextures",
        "UncappedFps", "AutoRejoin",
    }
    unload = function(final)
        for _, name in ipairs(ORDER) do
            if active[name] then
                active[name] = false
                pcall(appliers[name])
            end
        end
        active.PotatoMode = false
        table.clear(potatoTurnedOn)
        for _, toggle in pairs(toggles) do
            if toggle.Get and toggle:Get() then
                pcall(function()
                    toggle:Set(false, true)
                end)
            end
        end
        -- Keep hotkey and respawn listeners until window cleanup.
        for name in pairs(table.clone(bags)) do
            if final == true or name ~= "core" then
                clearBag(name)
            end
        end
    end
    self:OnDestroy(function()
        unload(true)
    end)

    local result
    result = {
        Tab = tab,
        Toggles = toggles,
        Controls = controls,
        Active = active,
        Set = function(name, value)
            local toggle = toggles[name]
            if toggle then
                toggle:Set(value == true)
            end
        end,
        Unload = function()
            unload(false)
        end,
    }
    result.Features = Library.MiscFeatures(function()
        return result
    end)
    return result
end

-- Config controls
function Window:_buildConfigBox(box, opts)
    opts = opts or {}
    local window = self
    local controls: { [string]: ValueControl<string | boolean | nil> } = {}

    local function trimmed(value)
        local text = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
        return text
    end

    -- Refresh the config list before displaying it.
    local configNames = Library:ListConfigs()   -- the dropdown reads this table, so it is refreshed in place
    local function refreshConfigs()
        local fresh = Library:ListConfigs()
        table.clear(configNames)
        for _, name in ipairs(fresh) do
            table.insert(configNames, name)
        end
    end
    -- The name input saves new configs; the dropdown selects existing configs.
    local function typedName()
        local text = trimmed(controls.ConfigName and controls.ConfigName:Get())
        return text ~= "" and text or nil
    end
    local function pickedName()
        local picked = controls.ConfigList and controls.ConfigList:Get()
        picked = picked and trimmed(picked) or ""
        return picked ~= "" and picked or nil
    end
    local function nameToSave()
        return typedName() or pickedName()
    end
    local function nameToUse()
        return pickedName() or typedName()
    end
    local function report(ok, title, detail)
        window:Notify({
            Title = ok and title or (title .. " failed"),
            Content = tostring(detail or ""),
            Type = ok and "Success" or "Error",
            Duration = 3,
        })
    end

    controls.ConfigName = box:Input({
        Name = "Config Name",
        Placeholder = "Type a config name...",
        Default = "",
    })
    controls.ConfigList = box:Dropdown({
        Name = "Saved Configs",
        Options = configNames,
        Default = configNames[1],
        EmptyText = "",
        Callback = function()
            controls.ConfigName:Set("", true)
        end,
    })
    box:Button({
        Name = "Save Config",
        Callback = function()
            local name = nameToSave()
            if not name then
                report(false, "Save", "Type a config name first")
                return
            end
            if name:sub(1, 1) == "_" then
                report(false, "Save", "Names starting with _ are reserved")
                return
            end
            local ok, err = window:SaveConfig(name)
            refreshConfigs()
            if ok and table.find(configNames, name) then
                controls.ConfigList:Set(name, true)
                controls.ConfigName:Set("", true)
            end
            report(ok, "Config saved", ok and ("Saved as " .. name) or err)
        end,
    })
    box:Button({
        Name = "Load Config",
        Callback = function()
            local name = nameToUse()
            if not name then
                report(false, "Load", "Pick a saved config first")
                return
            end
            local ok, err = window:LoadConfig(name)
            report(ok, "Config loaded", ok and ("Loaded " .. name) or err)
        end,
    })
    local SCOPE_ACCOUNT, SCOPE_ALL = "This account only", "All accounts"
    local lastScope = "account"
    local lastName
    local function chosenScope()
        return controls.AutoScope:Get() == SCOPE_ALL and "all" or "account"
    end
    local function syncAutoLoad()
        local name, scope, err = Library:GetAutoLoad()
        if not err then
            lastName = name
            lastScope = scope or chosenScope()
        end
        if lastName and table.find(configNames, lastName) then
            controls.ConfigList:Set(lastName, true)
        end
        controls.AutoScope:Set(lastScope == "all" and SCOPE_ALL or SCOPE_ACCOUNT, true)
        controls.AutoLoad:Set(lastName ~= nil, true)
        return lastName, err
    end
    box:Button({
        Name = "Delete Config",
        Callback = function()
            local name = pickedName()
            if not name then
                report(false, "Delete", "Pick a saved config first")
                return
            end
            window:Confirm({
                Title = "Delete config?",
                Content = 'Delete "' .. name .. '" and clear auto-load selections that use it for this experience?',
                ConfirmText = "Delete",
                Callback = function()
                    local ok, err = Library:DeleteConfig(name)
                    if not ok then
                        report(false, "Delete", err)
                        return
                    end
                    refreshConfigs()
                    controls.ConfigList:Set(configNames[1] or "", true)
                    if typedName() == name then controls.ConfigName:Set("", true) end
                    syncAutoLoad()
                    if err then
                        window:Notify({ Title = "Config deleted", Content = "Check auto load: " .. err, Type = "Warning" })
                    else
                        report(true, "Config deleted", "Deleted " .. name)
                    end
                end,
            })
        end,
    })
    local function updateAutoLoad(enabled)
        local name = enabled and nameToUse() or nil
        if enabled and (not name or not table.find(configNames, name)) then
            syncAutoLoad()
            report(false, "Auto load", "Pick a saved config first")
            return
        end
        local ok, err = Library:SetAutoLoad(name, enabled and chosenScope() or lastScope, lastScope)
        local actual, syncError = syncAutoLoad()
        if not ok or syncError then
            report(false, "Auto load", err or syncError)
        elseif actual then
            local scope = lastScope == "all" and SCOPE_ALL or SCOPE_ACCOUNT
            report(true, enabled and "Auto load on" or "Using shared auto load", actual .. " · " .. scope)
        else
            report(true, "Auto load off", "No config will load automatically")
        end
    end
    controls.AutoScope = box:Dropdown({
        Name = "Auto Load For",
        Options = { SCOPE_ACCOUNT, SCOPE_ALL },
        Default = SCOPE_ACCOUNT,
        Callback = function()
            if controls.AutoLoad:Get() then
                updateAutoLoad(true)
            else
                lastScope = chosenScope()
            end
        end,
    })
    controls.AutoLoad = box:Toggle({
        Name = "Auto Load",
        Desc = "Loads the config when the script starts",
        Callback = updateAutoLoad,
    })
    syncAutoLoad()
    if opts.AutoLoad ~= false then
        self._autoLoad = true
    end
    return controls

end

-- Settings tab: interface, script, and config controls.
function Window:_buildSettings(opts)
    opts = opts or {}
    local window = self
    local tab = self:Tab({ Name = "Settings", Icon = "settings", PageTitle = "Settings", Desc = "Manage the script" })

    local interface = tab:Groupbox({ Name = "Interface", Side = "Left" })
    interface:Keybind({
        Name = "Menu Key",
        Default = self.Keybind,
        Flag = "Settings.MenuKey",
        OnChanged = function(key)
            if key then
                window:SetKeybind(key)
            end
        end,
    })
    interface:Dropdown({
        Name = "Theme",
        Options = Library.ThemeOrder,
        Default = Library.ThemeName,
        Flag = "Settings.Theme",
        Callback = function(name)
            Library:SetTheme(name)
        end,
    })
    interface:Slider({
        Name = "Corner Radius",
        Min = 0,
        Max = 20,
        Step = 1,
        Suffix = "px",
        Default = math.floor((Library.Roundness or 1) * 10 + 0.5),
        Flag = "Settings.CornerRadius",
        Callback = function(value)
            Library:SetCornerRadius(value)
        end,
    })
    interface:Slider({
        Name = "UI Scale",
        Min = 60,
        Max = 140,
        Step = 5,
        Suffix = "%",
        Default = 100,
        Flag = "Settings.UIScale",
        Callback = function(value)
            window:SetUIScale(value / 100)
        end,
    })

    local scriptBox = tab:Groupbox({ Name = "Script", Side = "Right" })
    scriptBox:Label({ Text = "Press the menu key to minimize or restore the window." })
    scriptBox:Button({
        Name = "Unload",
        Style = "Primary",
        Callback = function()
            window:Confirm({
                Title = "Unload interface?",
                Content = "Are you sure you want to unload this interface? This will close the UI and stop its running features.",
                CancelText = "Cancel",
                ConfirmText = "Unload",
                Callback = function()
                    window:Destroy()
                end,
            })
        end,
    })
    local configBox = tab:Groupbox({ Name = "Config", Side = "Right" })
    self:_buildConfigBox(configBox, opts)
    return tab
end

-- Build the Misc tab; report errors without preventing the window from opening.
function Window:BuildMisc(opts)
    local ok, result = xpcall(function()
        return self:_buildMisc(opts)
    end, function(err)
        return debug.traceback(tostring(err), 2)
    end)
    if ok then
        return result
    end
    warn("[igkii] the Misc tab failed to build:\n" .. tostring(result))
    pcall(function()
        self:Notify({ Title = "Misc tab", Content = "It failed to build, see the console", Type = "Error", Duration = 6 })
    end)
    return { Active = {}, Toggles = {}, Controls = {}, Features = {}, Set = function() end, Unload = function() end }
end

-- Build the Settings tab and report any setup errors.
function Window:BuildSettings(opts)
    if self._settingsBuilt then
        return self._settingsTab
    end
    self._settingsBuilt = true
    local ok, result = xpcall(function()
        return self:_buildSettings(opts)
    end, function(err)
        return debug.traceback(tostring(err), 2)
    end)
    if ok then
        self._settingsTab = result
        return result
    end
    warn("[igkii] the Settings tab failed to build:\n" .. tostring(result))
    return nil
end

return Library
