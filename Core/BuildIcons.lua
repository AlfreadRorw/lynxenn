-- Core/BuildIcons.lua | AvatarClone v4 | iOS-style icon grid + app navigation

local T = _G.T
local Helpers = _G.Helpers
local Phone = _G.Phone

local appGrid = Phone.appGrid
local dockBg = Phone.dockBg
local gridLayout = Phone.gridLayout
local iconBuilders = _G.Icons or {}

-- ==================== BUILD APP ICON ====================
-- New iOS proportions: btn is the colorful squircle, iconFrame fills it,
-- each icon builder controls its own gradient + glyph via Icons.lua.
local function buildAppIcon(name, order, parent, onOpen)
    local container = Instance.new("Frame", parent)
    container.Size = UDim2.new(0, 76, 0, 96)
    container.BackgroundTransparency = 1
    container.LayoutOrder = order

    -- The squircle button (transparent background, icon fills it)
    local btn = Instance.new("TextButton", container)
    btn.Size = UDim2.new(0, 60, 0, 60)
    btn.Position = UDim2.new(0.5, -30, 0, 2)
    btn.BackgroundTransparency = 1  -- Icon builder sets the visual
    btn.Text = ""
    btn.AutoButtonColor = false
    Helpers.corner(btn, 14)
    Helpers.pressFX(btn)

    -- iconFrame fills btn entirely — icon builder draws into this
    local iconFrame = Instance.new("Frame", btn)
    iconFrame.Size = UDim2.new(1, 0, 1, 0)
    iconFrame.Position = UDim2.new(0, 0, 0, 0)
    iconFrame.BackgroundTransparency = 1
    iconFrame.ClipsDescendants = true
    -- Corner clips the gradient tile to squircle shape
    local ifc = Instance.new("UICorner", iconFrame)
    ifc.CornerRadius = UDim.new(0, 14)

    -- Build the icon content (gradient tile + glyph)
    local builder = iconBuilders[name]
    if builder then
        builder(iconFrame)
    else
        -- Fallback: gray tile + initial letter
        local t = Instance.new("Frame", iconFrame)
        t.Size = UDim2.new(1,0,1,0)
        t.BackgroundColor3 = Color3.fromRGB(100,100,110)
        t.BorderSizePixel = 0
        Instance.new("UICorner", t).CornerRadius = UDim.new(0, 14)
        local lbl = Instance.new("TextLabel", t)
        lbl.Size = UDim2.new(1,0,1,0)
        lbl.BackgroundTransparency = 1
        lbl.Text = string.sub(name, 1, 1):upper()
        lbl.TextColor3 = Color3.new(1,1,1)
        lbl.Font = Enum.Font.GothamBlack
        lbl.TextSize = 22
    end

    -- App name label below icon
    local label = Instance.new("TextLabel", container)
    label.Size = UDim2.new(1, 0, 0, 30)
    label.Position = UDim2.new(0, 0, 0, 65)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = T.TextOnWall or Color3.new(1, 1, 1)
    label.Font = Enum.Font.Gotham
    label.TextSize = 10
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Center

    -- Drop shadow under icon (subtle depth)
    local shadow = Instance.new("Frame", container)
    shadow.Size = UDim2.new(0, 60, 0, 10)
    shadow.Position = UDim2.new(0.5, -30, 0, 58)
    shadow.BackgroundColor3 = Color3.new(0, 0, 0)
    shadow.BackgroundTransparency = 0.85
    shadow.ZIndex = 0
    shadow.BorderSizePixel = 0
    Instance.new("UICorner", shadow).CornerRadius = UDim.new(0.5, 0)

    btn.MouseButton1Click:Connect(onOpen)
    return container
end

-- ==================== DOCK ICONS (3 slots) ====================
local dockGrid = Phone.dockGrid
-- Use same buildAppIcon but with white text label (dock sits on glass)
-- Dock icons use slightly different styling handled by tile fill

buildAppIcon("Profile", 1, dockBg, function() _G.openApp("Profile", _G.openProfileApp) end)
buildAppIcon("Command", 2, dockBg, function() _G.openApp("Commands", _G.openCommandApp) end)
buildAppIcon("Settings", 3, dockBg, function() _G.openApp("Settings", _G.openSettingsApp) end)

-- ==================== APP GRID ====================
local sh = Phone.sh
local appScr = Instance.new("Frame", sh)
appScr.Size = UDim2.new(1, 0, 1, 0)
appScr.Position = UDim2.new(1, 0, 0, 0)
appScr.BackgroundTransparency = 1
appScr.ClipsDescendants = true

-- App screen background (white/light when app is open)
local appBg = Instance.new("Frame", appScr)
appBg.Size = UDim2.new(1,0,1,0)
appBg.BackgroundColor3 = T.BG or Color3.fromRGB(242,242,247)
appBg.BorderSizePixel = 0
appBg.ZIndex = 0
appBg.Visible = false

-- ==================== APP HEADER (iOS navigation bar) ====================
local appHdr = Instance.new("Frame", appScr)
appHdr.Size = UDim2.new(1, 0, 0, 44)
appHdr.BackgroundColor3 = T.Card or Color3.fromRGB(255,255,255)
appHdr.BorderSizePixel = 0
appHdr.ZIndex = 10

local hdrBorder = Instance.new("Frame", appHdr)
hdrBorder.Size = UDim2.new(1, 0, 0, 1)
hdrBorder.Position = UDim2.new(0, 0, 1, -1)
hdrBorder.BackgroundColor3 = T.Border or Color3.fromRGB(199,199,204)
hdrBorder.BorderSizePixel = 0

-- Back button (iOS style: < symbol + parent title)
local backBtn = Instance.new("TextButton", appHdr)
backBtn.Size = UDim2.new(0, 80, 0, 44)
backBtn.Position = UDim2.new(0, 0, 0, 0)
backBtn.BackgroundTransparency = 1
backBtn.Text = "< Back"
backBtn.TextColor3 = T.Accent or Color3.fromRGB(0, 122, 255)
backBtn.Font = Enum.Font.GothamBold
backBtn.TextSize = 14
backBtn.TextXAlignment = Enum.TextXAlignment.Left
-- Left padding via UIPadding
local bp = Instance.new("UIPadding", backBtn)
bp.PaddingLeft = UDim.new(0, 12)

-- App title (centered)
local appTitle = Instance.new("TextLabel", appHdr)
appTitle.Size = UDim2.new(1, -160, 1, 0)
appTitle.Position = UDim2.new(0, 80, 0, 0)
appTitle.BackgroundTransparency = 1
appTitle.Text = ""
appTitle.TextColor3 = T.Text or Color3.fromRGB(0, 0, 0)
appTitle.Font = Enum.Font.GothamBlack
appTitle.TextSize = 15
appTitle.TextXAlignment = Enum.TextXAlignment.Center

-- ==================== APP CONTENT AREA ====================
local appContent = Instance.new("ScrollingFrame", appScr)
appContent.Size = UDim2.new(1, 0, 1, -44)
appContent.Position = UDim2.new(0, 0, 0, 44)
appContent.BackgroundTransparency = 1
appContent.BorderSizePixel = 0
appContent.ScrollBarThickness = 3
appContent.ScrollBarImageColor3 = T.Accent or Color3.fromRGB(0,122,255)
appContent.CanvasSize = UDim2.new(0, 0, 0, 0)
appContent.AutomaticCanvasSize = Enum.AutomaticSize.Y

local acl = Instance.new("UIListLayout", appContent)
acl.Padding = UDim.new(0, 8)
acl.SortOrder = Enum.SortOrder.LayoutOrder

local acp = Instance.new("UIPadding", appContent)
acp.PaddingLeft = UDim.new(0, 10)
acp.PaddingRight = UDim.new(0, 10)
acp.PaddingTop = UDim.new(0, 8)
acp.PaddingBottom = UDim.new(0, 24)

local function clearAppContent()
    for _, c in ipairs(appContent:GetChildren()) do
        if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
    end
end

local currOpener, currTitle = nil, nil

function _G.goHome()
    if _G.PhoneState.isLocked then return end
    Phone.home.Visible = true
    appBg.Visible = false
    Helpers.tween(appScr, {Position = UDim2.new(1, 0, 0, 0)}, 0.28, Enum.EasingStyle.Quart)
    Helpers.tween(Phone.home, {Position = UDim2.new(0, 0, 0, 0)}, 0.28, Enum.EasingStyle.Quart)
    currOpener = nil; currTitle = nil
    if _G.PhoneState then _G.PhoneState.currentScreen = "home" end
end

function _G.openApp(title, fn)
    if _G.PhoneState.isLocked then return end
    Phone.home.Visible = false
    appBg.Visible = true
    appTitle.Text = title
    clearAppContent()
    currOpener = fn; currTitle = title
    fn()
    appScr.Position = UDim2.new(1, 0, 0, 0)
    Helpers.tween(appScr, {Position = UDim2.new(0, 0, 0, 0)}, 0.28, Enum.EasingStyle.Quart)
    _G.showDynamicNotification(title, T.Accent)
    if _G.PhoneState then _G.PhoneState.currentScreen = title end
end

function _G.refreshCurr()
    if currOpener then clearAppContent(); currOpener() end
end

function _G.reopenCurrentApp()
    if _G.PhoneState.isLocked then return end
    if currOpener and currTitle then
        Phone.home.Visible = false
        appBg.Visible = true
        appScr.Position = UDim2.new(0, 0, 0, 0)
        appTitle.Text = currTitle
    end
end

backBtn.MouseButton1Click:Connect(_G.goHome)

_G.buildAppIcon = buildAppIcon
_G.appContent = appContent
_G.appScr = appScr
_G.appTitle = appTitle

-- ==================== GRID ICONS ====================
buildAppIcon("Dashboard",  1, appGrid, function() _G.openApp("Dashboard",   _G.openDashboardApp) end)
buildAppIcon("Players",    2, appGrid, function() _G.openApp("Players",     _G.openPlayersApp) end)
buildAppIcon("Clone",      3, appGrid, function() _G.openApp("Clone",       _G.openCloneApp) end)
buildAppIcon("Preset",     4, appGrid, function() _G.openApp("Preset",      _G.openPresetApp) end)
buildAppIcon("Favs",       5, appGrid, function() _G.openApp("Favorites",   _G.openFavoritesApp) end)
buildAppIcon("Items",      6, appGrid, function() _G.openApp("Items",       _G.openItemsApp) end)
buildAppIcon("Teleport",   7, appGrid, function() _G.openApp("Teleport",    _G.openTeleportApp) end)
buildAppIcon("Volume",     8, appGrid, function() _G.openApp("Volume",      _G.openVolumeApp) end)
buildAppIcon("Friends",    9, appGrid, function() _G.openApp("Friends",     _G.openFriendsApp) end)
buildAppIcon("Server",    10, appGrid, function() _G.openApp("Server",      _G.openServerListApp) end)
buildAppIcon("WhoOnline", 11, appGrid, function() _G.openApp("Who's Online",_G.openWhoOnlineApp) end)
buildAppIcon("Message",   12, appGrid, function() _G.openApp("Messages",    _G.openMessageApp) end)
buildAppIcon("Premium",   13, appGrid, function() _G.openApp("Premium",     _G.openPremiumApp) end)
buildAppIcon("AlfreadAI", 14, appGrid, function() _G.openApp("AlfreadAI",   _G.openAlfreadAIApp) end)
buildAppIcon("Shader",    15, appGrid, function() _G.openApp("Shader",      _G.openShaderApp) end)
buildAppIcon("Games",     16, appGrid, function() _G.openApp("Games",       _G.openGamesApp) end)
buildAppIcon("Emote",     17, appGrid, function() _G.openApp("Emote",       _G.openEmoteApp) end)
buildAppIcon("MyClone",   18, appGrid, function() _G.openApp("MyClone",     _G.openMyCloneApp) end)
buildAppIcon("Model3D",   19, appGrid, function() _G.openApp("Model3D",     _G.openModel3DApp) end)
buildAppIcon("Appearance",20, appGrid, function() _G.openApp("Appearance",  _G.openAppearanceApp) end)

return {
    buildAppIcon    = buildAppIcon,
    appScr          = appScr,
    appContent      = appContent,
    appTitle        = appTitle,
    clearAppContent = clearAppContent,
}
