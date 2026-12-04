-- Core/Phone.lua | AvatarClone v4 | Roblox Luau | iPhone-style UI
-- Full rewrite: iOS status bar (drawn signal/wifi/battery), Dynamic Island,
-- gradient wallpaper, dock with frosted glass, home indicator, spring animations.

local Services    = _G.Services
local T           = _G.T or {}
local Helpers     = _G.Helpers or {}
local Config      = _G.Config or {}
local LocalPlayer = _G.LocalPlayer or game:GetService("Players").LocalPlayer
local Storage     = _G.Storage
local Firebase    = _G.Firebase

-- ==================== LOCAL ALIASES ====================
local function mkCorner(o, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o; return c
end
local function mkStroke(o, col, t, tr)
    local s = Instance.new("UIStroke"); s.Color = col or Color3.new(1,1,1)
    s.Thickness = t or 1; s.Transparency = tr or 0; s.Parent = o; return s
end
local function mkTween(o, props, tm, style)
    local ts = game:GetService("TweenService")
    ts:Create(o, TweenInfo.new(tm or 0.25, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end

local corner  = Helpers.corner  or mkCorner
local stroke  = Helpers.stroke  or mkStroke
local tween   = Helpers.tween   or mkTween
local pressFX = Helpers.pressFX or function(b)
    local orig = b.Size
    b.MouseButton1Down:Connect(function() mkTween(b,{Size=UDim2.new(orig.X.Scale*.94,orig.X.Offset*.94,orig.Y.Scale*.94,orig.Y.Offset*.94)},0.1) end)
    b.MouseButton1Up:Connect(function()   mkTween(b,{Size=orig},0.12) end)
end

-- ==================== GUI ROOT ====================
local gui = Instance.new("ScreenGui")
gui.Name = "PhoneGUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 998
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

local function getGuiParent()
    local ok, r = pcall(function()
        if gethui then return gethui() end
        return game:GetService("CoreGui")
    end)
    return ok and r or game:GetService("CoreGui")
end
gui.Parent = getGuiParent()

-- ==================== PHONE FRAME ====================
local phone = Instance.new("Frame", gui)
phone.Size = UDim2.new(0, 0, 0, 0)
phone.Position = UDim2.new(0.5, 0, 0.52, 0)
phone.AnchorPoint = Vector2.new(0.5, 0.5)
phone.BackgroundColor3 = Color3.new(0, 0, 0)  -- iPhone black chassis
phone.BorderSizePixel = 0
phone.Visible = false
phone.ClipsDescendants = true
corner(phone, 46)  -- Generous curve like iPhone 15

-- Chassis gradient (subtle dark gradient like iPhone sides)
local chassisGrad = Instance.new("UIGradient", phone)
chassisGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(50,50,55)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(18,18,20)),
})
chassisGrad.Rotation = 160

-- Screen inset area (the actual display)
local sa = Instance.new("Frame", phone)
sa.Size = UDim2.new(1, -6, 1, -6)
sa.Position = UDim2.new(0, 3, 0, 3)
sa.BackgroundColor3 = Color3.fromRGB(242, 242, 247)
sa.BorderSizePixel = 0
sa.ClipsDescendants = true
corner(sa, 43)

-- ==================== DYNAMIC ISLAND ====================
local di = Instance.new("Frame", sa)
di.Size = UDim2.new(0, 94, 0, 26)
di.Position = UDim2.new(0.5, -47, 0, 6)
di.BackgroundColor3 = Color3.new(0, 0, 0)
di.ZIndex = 110
corner(di, 100)

local dil = Instance.new("TextLabel", di)
dil.Size = UDim2.new(1, -8, 1, 0)
dil.Position = UDim2.new(0, 4, 0, 0)
dil.BackgroundTransparency = 1
dil.Text = ""
dil.TextColor3 = Color3.new(1, 1, 1)
dil.Font = Enum.Font.GothamBold
dil.TextSize = 10
dil.TextXAlignment = Enum.TextXAlignment.Center
dil.ZIndex = 111

local diStroke = stroke(di, Color3.fromRGB(80,80,80), 1, 0.3)

-- Dynamic Island notification queue
local diQueue, diProcessing, diId = {}, false, 0
local function diProcess()
    if #diQueue == 0 then diProcessing = false; return end
    diProcessing = true
    local info = table.remove(diQueue, 1)
    diId = diId + 1
    local myId = diId
    dil.Text = info.text
    local tw = math.min(260, 11 * #info.text + 36)
    tween(di, {Size=UDim2.new(0,tw,0,30), Position=UDim2.new(0.5,-tw/2,0,4)}, 0.3, Enum.EasingStyle.Back)
    task.delay(2.4, function()
        if diId ~= myId then return end
        tween(di, {Size=UDim2.new(0,94,0,26), Position=UDim2.new(0.5,-47,0,6)}, 0.25)
        task.delay(0.3, function()
            if diId == myId then dil.Text = ""; diProcess() end
        end)
    end)
end

function _G.showDynamicNotification(text, color)
    table.insert(diQueue, {text=text, color=color})
    if not diProcessing then diProcess() end
end

-- ==================== STATUS BAR ====================
local sb = Instance.new("Frame", sa)
sb.Size = UDim2.new(1, 0, 0, 44)
sb.BackgroundTransparency = 1
sb.ZIndex = 100

-- Left: Signal bars + WiFi
local sbLeft = Instance.new("Frame", sb)
sbLeft.Size = UDim2.new(0.4, 0, 1, 0)
sbLeft.BackgroundTransparency = 1

-- 4 signal bars (iOS style: increasing height, left to right)
local sigFrame = Instance.new("Frame", sbLeft)
sigFrame.Size = UDim2.new(0, 19, 0, 13)
sigFrame.Position = UDim2.new(0, 14, 0.5, -6)
sigFrame.BackgroundTransparency = 1

for i = 1, 4 do
    local h = 4 + i * 2
    local bar = Instance.new("Frame", sigFrame)
    bar.Size = UDim2.new(0, 3, 0, h)
    bar.Position = UDim2.new(0, (i-1)*4, 1, -h)
    bar.BackgroundColor3 = Color3.new(1, 1, 1)
    bar.BorderSizePixel = 0
    mkCorner(bar, 1)
end

-- WiFi icon (3 arcs via clipped semicircles)
local wifiClip = Instance.new("Frame", sbLeft)
wifiClip.Size = UDim2.new(0, 15, 0, 11)
wifiClip.Position = UDim2.new(0, 37, 0.5, -5)
wifiClip.BackgroundTransparency = 1
wifiClip.ClipsDescendants = true

for i, sz in ipairs({6, 10, 15}) do
    local ring = Instance.new("Frame", wifiClip)
    ring.Size = UDim2.new(0, sz, 0, sz)
    ring.AnchorPoint = Vector2.new(0.5, 1)
    ring.Position = UDim2.new(0.5, 0, 1, 1)
    ring.BackgroundTransparency = 1
    ring.BorderSizePixel = 0
    mkCorner(ring, sz/2)
    local rs = mkStroke(ring, Color3.new(1,1,1), 1.5)
    rs.Transparency = (3-i) * 0.3
end
local wdot = Instance.new("Frame", wifiClip)
wdot.Size = UDim2.new(0, 3, 0, 3)
wdot.AnchorPoint = Vector2.new(0.5, 1)
wdot.Position = UDim2.new(0.5, 0, 1, 1)
wdot.BackgroundColor3 = Color3.new(1, 1, 1)
wdot.BorderSizePixel = 0
mkCorner(wdot, 2)

-- Center: Clock
local clockLbl = Instance.new("TextLabel", sb)
clockLbl.Size = UDim2.new(0, 80, 0, 44)
clockLbl.AnchorPoint = Vector2.new(0.5, 0.5)
clockLbl.Position = UDim2.new(0.5, 0, 0.5, 0)
clockLbl.BackgroundTransparency = 1
clockLbl.Text = os.date("%H:%M")
clockLbl.TextColor3 = Color3.new(1, 1, 1)
clockLbl.Font = Enum.Font.GothamBold
clockLbl.TextSize = 15
clockLbl.ZIndex = 101
task.spawn(function()
    while clockLbl.Parent do
        clockLbl.Text = os.date("%H:%M")
        task.wait(30)
    end
end)

-- Right: Battery icon (outline + fill + terminal)
local sbRight = Instance.new("Frame", sb)
sbRight.Size = UDim2.new(0.4, 0, 1, 0)
sbRight.Position = UDim2.new(0.6, 0, 0, 0)
sbRight.BackgroundTransparency = 1

local batOuter = Instance.new("Frame", sbRight)
batOuter.Size = UDim2.new(0, 25, 0, 13)
batOuter.AnchorPoint = Vector2.new(1, 0.5)
batOuter.Position = UDim2.new(1, -14, 0.5, 0)
batOuter.BackgroundTransparency = 1
batOuter.BorderSizePixel = 0
mkCorner(batOuter, 3)
local batStroke = mkStroke(batOuter, Color3.new(1,1,1), 1.5)
batStroke.Transparency = 0.35

-- Battery terminal (small bump on right)
local batTerm = Instance.new("Frame", batOuter)
batTerm.Size = UDim2.new(0, 3, 0, 6)
batTerm.AnchorPoint = Vector2.new(0, 0.5)
batTerm.Position = UDim2.new(1, 2, 0.5, 0)
batTerm.BackgroundColor3 = Color3.new(1, 1, 1)
batTerm.BackgroundTransparency = 0.4
batTerm.BorderSizePixel = 0
mkCorner(batTerm, 1)

-- Battery fill (green, 75% full)
local batFill = Instance.new("Frame", batOuter)
batFill.Size = UDim2.new(0.75, -4, 1, -4)
batFill.Position = UDim2.new(0, 2, 0, 2)
batFill.BackgroundColor3 = Color3.fromRGB(52, 199, 89)
batFill.BorderSizePixel = 0
mkCorner(batFill, 2)

-- ==================== HOME SCREEN ====================
local sh = Instance.new("Frame", sa)
sh.Size = UDim2.new(1, 0, 1, -44)
sh.Position = UDim2.new(0, 0, 0, 44)
sh.BackgroundTransparency = 1
sh.ClipsDescendants = true

local home = Instance.new("Frame", sh)
home.Size = UDim2.new(1, 0, 1, 0)
home.BackgroundTransparency = 1
home.ClipsDescendants = true

-- Wallpaper: deep blue-to-purple gradient (like iOS default)
local homeWall = Instance.new("Frame", home)
homeWall.Size = UDim2.new(1, 0, 1, 0)
homeWall.ZIndex = 0
homeWall.BorderSizePixel = 0
corner(homeWall, 40)

local wallGrad = Instance.new("UIGradient", homeWall)
wallGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(12, 25, 110)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(50, 20, 130)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(80, 10, 100)),
})
wallGrad.Rotation = 160

-- Decorative glow orbs (iOS-like blur circles)
local function mkOrb(parent, size, x, y, color, transparency)
    local orb = Instance.new("Frame", parent)
    orb.Size = UDim2.new(0, size, 0, size)
    orb.AnchorPoint = Vector2.new(0.5, 0.5)
    orb.Position = UDim2.new(x, 0, y, 0)
    orb.BackgroundColor3 = color
    orb.BackgroundTransparency = transparency
    orb.ZIndex = 1
    orb.BorderSizePixel = 0
    mkCorner(orb, size/2)
    return orb
end
mkOrb(homeWall, 220, 0.2, 0.25, Color3.fromRGB(0,80,255),  0.75)
mkOrb(homeWall, 160, 0.82, 0.6, Color3.fromRGB(100,0,220), 0.78)
mkOrb(homeWall, 120, 0.5, 0.85, Color3.fromRGB(0,40,160),  0.72)

-- ==================== APP GRID ====================
local appGrid = Instance.new("ScrollingFrame", home)
appGrid.Size = UDim2.new(1, -8, 1, -145)
appGrid.Position = UDim2.new(0, 4, 0, 10)
appGrid.BackgroundTransparency = 1
appGrid.ScrollBarThickness = 0  -- Hidden scrollbar for clean look
appGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
appGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
appGrid.BorderSizePixel = 0
appGrid.ZIndex = 2

local gridLayout = Instance.new("UIGridLayout", appGrid)
gridLayout.CellSize = UDim2.new(0, 76, 0, 96)
gridLayout.CellPadding = UDim2.new(0, 4, 0, 6)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.VerticalAlignment = Enum.VerticalAlignment.Top

-- Page dots (below grid, above dock)
local pageDots = Instance.new("Frame", home)
pageDots.Size = UDim2.new(0, 24, 0, 8)
pageDots.AnchorPoint = Vector2.new(0.5, 1)
pageDots.Position = UDim2.new(0.5, 0, 1, -97)
pageDots.BackgroundTransparency = 1
pageDots.ZIndex = 5
for i = 1, 2 do
    local dot = Instance.new("Frame", pageDots)
    dot.Size = UDim2.new(0, 6, 0, 6)
    dot.Position = UDim2.new(0, (i-1)*12, 0, 1)
    dot.BackgroundColor3 = Color3.new(1,1,1)
    dot.BackgroundTransparency = i == 1 and 0 or 0.5
    dot.BorderSizePixel = 0
    mkCorner(dot, 3)
end

-- ==================== DOCK ====================
local dockArea = Instance.new("Frame", home)
dockArea.Size = UDim2.new(1, -20, 0, 80)
dockArea.Position = UDim2.new(0.5, 0, 1, -86)
dockArea.AnchorPoint = Vector2.new(0.5, 0)
dockArea.BackgroundTransparency = 1
dockArea.ZIndex = 5

-- Frosted glass dock background
local dockBg = Instance.new("Frame", dockArea)
dockBg.Size = UDim2.new(1, 0, 1, 0)
dockBg.BackgroundColor3 = Color3.fromRGB(255,255,255)
dockBg.BackgroundTransparency = 0.12
dockBg.BorderSizePixel = 0
corner(dockBg, 24)
stroke(dockBg, Color3.fromRGB(255,255,255), 1, 0.65)

local dockGrid = Instance.new("UIGridLayout", dockBg)
dockGrid.CellSize = UDim2.new(0, 76, 0, 76)
dockGrid.CellPadding = UDim2.new(0, 2, 0, 0)
dockGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
dockGrid.VerticalAlignment = Enum.VerticalAlignment.Center
dockGrid.FillDirection = Enum.FillDirection.Horizontal

-- Home indicator bar (white pill at bottom)
local homeIndicator = Instance.new("Frame", sa)
homeIndicator.Size = UDim2.new(0, 134, 0, 5)
homeIndicator.AnchorPoint = Vector2.new(0.5, 1)
homeIndicator.Position = UDim2.new(0.5, 0, 1, -8)
homeIndicator.BackgroundColor3 = Color3.new(1,1,1)
homeIndicator.BackgroundTransparency = 0.3
homeIndicator.ZIndex = 90
homeIndicator.BorderSizePixel = 0
mkCorner(homeIndicator, 3)

-- ==================== KEY SCREEN (Lock / Entry) ====================
local keyScreen = Instance.new("Frame", sa)
keyScreen.Size = UDim2.new(1, 0, 1, 0)
keyScreen.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
keyScreen.ZIndex = 80
keyScreen.Visible = false
keyScreen.BorderSizePixel = 0
keyScreen.ClipsDescendants = true
corner(keyScreen, 43)

local ksBg = Instance.new("UIGradient", keyScreen)
ksBg.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 20, 80)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(8, 10, 40)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 10, 60)),
})
ksBg.Rotation = 135

mkOrb(keyScreen, 220, 0.5, 0.2, Color3.fromRGB(0,80,255), 0.82)
mkOrb(keyScreen, 160, 0.9, 0.8, Color3.fromRGB(100,0,220), 0.85)

-- Key screen content
local ksContent = Instance.new("Frame", keyScreen)
ksContent.Size = UDim2.new(1,-40,1,-40)
ksContent.Position = UDim2.new(0,20,0,20)
ksContent.BackgroundTransparency = 1
ksContent.ZIndex = 82

local ksLayout = Instance.new("UIListLayout", ksContent)
ksLayout.Padding = UDim.new(0, 10)
ksLayout.SortOrder = Enum.SortOrder.LayoutOrder
ksLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
ksLayout.VerticalAlignment = Enum.VerticalAlignment.Center

-- Lock icon (drawn, not emoji)
local lockFrame = Instance.new("Frame", ksContent)
lockFrame.Size = UDim2.new(0, 72, 0, 72)
lockFrame.BackgroundColor3 = Color3.fromRGB(255,255,255)
lockFrame.BackgroundTransparency = 0.88
lockFrame.LayoutOrder = 0; lockFrame.ZIndex = 83
corner(lockFrame, 20)
stroke(lockFrame, Color3.fromRGB(255,255,255), 1.5, 0.75)

-- Lock glyph (shackle + body)
local lbody = Instance.new("Frame", lockFrame)
lbody.Size = UDim2.new(0,26,0,20); lbody.Position = UDim2.new(0.5,-13,0.56,0)
lbody.BackgroundColor3 = Color3.fromRGB(255,255,255); lbody.ZIndex = 84
corner(lbody, 5)
local lhole = Instance.new("Frame", lbody)
lhole.Size = UDim2.new(0,6,0,8); lhole.Position = UDim2.new(0.5,-3,0.5,-3)
lhole.BackgroundColor3 = Color3.fromRGB(80,60,180); lhole.ZIndex = 85
corner(lhole, 3)
local lshack = Instance.new("Frame", lockFrame)
lshack.Size = UDim2.new(0,16,0,14); lshack.Position = UDim2.new(0.5,-8,0.3,-2)
lshack.BackgroundTransparency = 1; lshack.ZIndex = 84
corner(lshack, 100)
stroke(lshack, Color3.fromRGB(255,255,255), 3.5, 0)

-- App name
local ksAppName = Instance.new("TextLabel", ksContent)
ksAppName.Size = UDim2.new(1,0,0,22)
ksAppName.BackgroundTransparency = 1
ksAppName.Text = Config.TOOL_NAME or "AvatarClone"
ksAppName.TextColor3 = Color3.fromRGB(180,180,200)
ksAppName.Font = Enum.Font.Gotham
ksAppName.TextSize = 11
ksAppName.LayoutOrder = 1; ksAppName.ZIndex = 83

-- Main title
local ksTitle = Instance.new("TextLabel", ksContent)
ksTitle.Size = UDim2.new(1,0,0,32)
ksTitle.BackgroundTransparency = 1
ksTitle.Text = "PHONE ID VIEWER"
ksTitle.TextColor3 = Color3.new(1,1,1)
ksTitle.Font = Enum.Font.GothamBlack
ksTitle.TextSize = 20
ksTitle.LayoutOrder = 2; ksTitle.ZIndex = 83

-- Desc
local ksDesc = Instance.new("TextLabel", ksContent)
ksDesc.Size = UDim2.new(1,-20,0,32)
ksDesc.BackgroundTransparency = 1
ksDesc.Text = "Masukkan access key untuk membuka semua fitur."
ksDesc.TextColor3 = Color3.fromRGB(140,140,160)
ksDesc.Font = Enum.Font.Gotham
ksDesc.TextSize = 11; ksDesc.TextWrapped = true
ksDesc.LayoutOrder = 3; ksDesc.ZIndex = 83

-- Input container (iOS-style pill input)
local ksInputFrame = Instance.new("Frame", ksContent)
ksInputFrame.Size = UDim2.new(1,0,0,48)
ksInputFrame.BackgroundColor3 = Color3.fromRGB(255,255,255)
ksInputFrame.BackgroundTransparency = 0.88
ksInputFrame.LayoutOrder = 4; ksInputFrame.ZIndex = 84
corner(ksInputFrame, 14)
stroke(ksInputFrame, Color3.fromRGB(255,255,255), 1, 0.72)

local keyInput = Instance.new("TextBox", ksInputFrame)
keyInput.Size = UDim2.new(1,-24,1,0)
keyInput.Position = UDim2.new(0,12,0,0)
keyInput.BackgroundTransparency = 1
keyInput.Text = ""
keyInput.PlaceholderText = "KEY-XXXXXXXX"
keyInput.PlaceholderColor3 = Color3.fromRGB(100,100,120)
keyInput.TextColor3 = Color3.new(1,1,1)
keyInput.Font = Enum.Font.GothamBold
keyInput.TextSize = 14
keyInput.TextXAlignment = Enum.TextXAlignment.Center
keyInput.ClearTextOnFocus = false
keyInput.ZIndex = 85

-- Status text
local ksStatus = Instance.new("TextLabel", ksContent)
ksStatus.Size = UDim2.new(1,0,0,20)
ksStatus.BackgroundTransparency = 1
ksStatus.Text = ""
ksStatus.TextColor3 = Color3.new(1,1,1)
ksStatus.Font = Enum.Font.GothamBold
ksStatus.TextSize = 10
ksStatus.LayoutOrder = 5; ksStatus.ZIndex = 83

-- Unlock button (iOS-style white pill)
local ksUnlockBtn = Instance.new("TextButton", ksContent)
ksUnlockBtn.Size = UDim2.new(1,0,0,46)
ksUnlockBtn.BackgroundColor3 = Color3.fromRGB(0,122,255)
ksUnlockBtn.Text = "Unlock"
ksUnlockBtn.TextColor3 = Color3.new(1,1,1)
ksUnlockBtn.Font = Enum.Font.GothamBlack
ksUnlockBtn.TextSize = 15
ksUnlockBtn.AutoButtonColor = false
ksUnlockBtn.LayoutOrder = 6; ksUnlockBtn.ZIndex = 84
corner(ksUnlockBtn, 14)
pressFX(ksUnlockBtn)

-- Buy key button
local ksBuyBtn = Instance.new("TextButton", ksContent)
ksBuyBtn.Size = UDim2.new(1,0,0,38)
ksBuyBtn.BackgroundColor3 = Color3.fromRGB(255,255,255)
ksBuyBtn.BackgroundTransparency = 0.88
ksBuyBtn.Text = "Buy Key"
ksBuyBtn.TextColor3 = Color3.fromRGB(255,255,255)
ksBuyBtn.Font = Enum.Font.GothamBold
ksBuyBtn.TextSize = 13
ksBuyBtn.AutoButtonColor = false
ksBuyBtn.LayoutOrder = 7; ksBuyBtn.ZIndex = 84
corner(ksBuyBtn, 10)
stroke(ksBuyBtn, Color3.fromRGB(255,255,255), 1, 0.6)
pressFX(ksBuyBtn)

-- Free trial button
local ksTrialBtn = Instance.new("TextButton", ksContent)
ksTrialBtn.Size = UDim2.new(1,0,0,38)
ksTrialBtn.BackgroundColor3 = Color3.fromRGB(52,199,89)
ksTrialBtn.BackgroundTransparency = 0.8
ksTrialBtn.Text = "Coba Gratis 24 Jam"
ksTrialBtn.TextColor3 = Color3.fromRGB(80,255,140)
ksTrialBtn.Font = Enum.Font.GothamBold
ksTrialBtn.TextSize = 13
ksTrialBtn.AutoButtonColor = false
ksTrialBtn.LayoutOrder = 8; ksTrialBtn.ZIndex = 84
corner(ksTrialBtn, 10)
stroke(ksTrialBtn, Color3.fromRGB(52,199,89), 1, 0.5)
pressFX(ksTrialBtn)

-- Build info
local ksBuild = Instance.new("TextLabel", ksContent)
ksBuild.Size = UDim2.new(1,0,0,14)
ksBuild.BackgroundTransparency = 1
ksBuild.Text = "v" .. (Config.UI_VERSION or "4.0.0") .. "  ·  " .. (Config.DEVELOPER_USERNAME or "AvatarClone")
ksBuild.TextColor3 = Color3.fromRGB(70,70,90)
ksBuild.Font = Enum.Font.Gotham
ksBuild.TextSize = 8
ksBuild.LayoutOrder = 9; ksBuild.ZIndex = 83

-- ==================== CHAT NOTIFICATION BANNER ====================
local chatNotifBanner, chatNotifBusy = nil, false
local chatNotifQueue = {}

local function dismissChatNotif()
    if not chatNotifBanner then chatNotifBusy = false; return end
    local b = chatNotifBanner; chatNotifBanner = nil
    tween(b, {Position = UDim2.new(0, 10, -0.28, 0)}, 0.3, Enum.EasingStyle.Quart)
    task.delay(0.35, function()
        pcall(function() b:Destroy() end)
        chatNotifBusy = false
        if #chatNotifQueue > 0 then
            task.wait(0.2)
            local nxt = table.remove(chatNotifQueue, 1)
            if nxt then nxt() end
        end
    end)
end

local function showChatNotifBanner(fromName, messageText, chatId, replyCallback)
    local function show()
        chatNotifBusy = true
        if chatNotifBanner then pcall(function() chatNotifBanner:Destroy() end); chatNotifBanner = nil end

        local banner = Instance.new("Frame", gui)
        banner.Size = UDim2.new(1, -20, 0, 86)
        banner.Position = UDim2.new(0, 10, -0.28, 0)
        banner.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
        banner.ZIndex = 999
        banner.ClipsDescendants = true
        banner.BorderSizePixel = 0
        corner(banner, 18)
        stroke(banner, Color3.fromRGB(0,122,255), 1.5, 0.3)

        -- Blue left strip
        local strip = Instance.new("Frame", banner)
        strip.Size = UDim2.new(0, 4, 1, -20); strip.Position = UDim2.new(0, 8, 0, 10)
        strip.BackgroundColor3 = Color3.fromRGB(0,122,255); strip.ZIndex = 1000
        mkCorner(strip, 2)

        -- Sender label (no emoji - just name)
        local fromLbl = Instance.new("TextLabel", banner)
        fromLbl.Size = UDim2.new(1,-80,0,18); fromLbl.Position = UDim2.new(0,20,0,8)
        fromLbl.BackgroundTransparency = 1
        fromLbl.Text = fromName or "Admin"
        fromLbl.TextColor3 = Color3.fromRGB(0,180,255)
        fromLbl.Font = Enum.Font.GothamBlack; fromLbl.TextSize = 12
        fromLbl.TextXAlignment = Enum.TextXAlignment.Left
        fromLbl.ZIndex = 1001

        local msgLbl = Instance.new("TextLabel", banner)
        msgLbl.Size = UDim2.new(1,-24,0,20); msgLbl.Position = UDim2.new(0,20,0,27)
        msgLbl.BackgroundTransparency = 1
        msgLbl.Text = messageText or ""
        msgLbl.TextColor3 = Color3.fromRGB(200,200,220)
        msgLbl.Font = Enum.Font.Gotham; msgLbl.TextSize = 11
        msgLbl.TextXAlignment = Enum.TextXAlignment.Left
        msgLbl.TextTruncate = Enum.TextTruncate.AtEnd
        msgLbl.ZIndex = 1001

        local replyBtn = Instance.new("TextButton", banner)
        replyBtn.Size = UDim2.new(0,80,0,24); replyBtn.Position = UDim2.new(0,20,0,54)
        replyBtn.BackgroundColor3 = Color3.fromRGB(0,122,255)
        replyBtn.Text = "Reply"
        replyBtn.TextColor3 = Color3.new(1,1,1)
        replyBtn.Font = Enum.Font.GothamBold; replyBtn.TextSize = 11
        replyBtn.AutoButtonColor = false; replyBtn.ZIndex = 1002
        mkCorner(replyBtn, 7)

        local closeBtn = Instance.new("TextButton", banner)
        closeBtn.Size = UDim2.new(0,24,0,24); closeBtn.Position = UDim2.new(1,-32,0,8)
        closeBtn.BackgroundTransparency = 1
        closeBtn.Text = "x"; closeBtn.TextColor3 = Color3.fromRGB(150,150,170)
        closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 13
        closeBtn.ZIndex = 1002

        chatNotifBanner = banner
        tween(banner, {Position = UDim2.new(0, 10, 0, 10)}, 0.4, Enum.EasingStyle.Back)

        -- Quick reply inline
        local isReplying = false
        local replyBox = Instance.new("Frame", banner)
        replyBox.Size = UDim2.new(1,-20,0,32); replyBox.Position = UDim2.new(0,10,1,4)
        replyBox.BackgroundColor3 = Color3.fromRGB(28,28,36); replyBox.ZIndex = 1002
        mkCorner(replyBox, 10)
        stroke(replyBox, Color3.fromRGB(0,122,255), 1, 0.5)

        local replyInput = Instance.new("TextBox", replyBox)
        replyInput.Size = UDim2.new(1,-44,1,-8); replyInput.Position = UDim2.new(0,8,0,4)
        replyInput.BackgroundTransparency = 1
        replyInput.PlaceholderText = "Balas pesan..."
        replyInput.PlaceholderColor3 = Color3.fromRGB(100,100,120)
        replyInput.Text = ""; replyInput.TextColor3 = Color3.new(1,1,1)
        replyInput.Font = Enum.Font.Gotham; replyInput.TextSize = 11
        replyInput.ClearTextOnFocus = false; replyInput.ZIndex = 1003

        local sendBtn = Instance.new("TextButton", replyBox)
        sendBtn.Size = UDim2.new(0,28,0,24); sendBtn.Position = UDim2.new(1,-34,0,4)
        sendBtn.BackgroundColor3 = Color3.fromRGB(0,200,100); sendBtn.Text = ">"
        sendBtn.TextColor3 = Color3.new(1,1,1); sendBtn.Font = Enum.Font.GothamBlack
        sendBtn.TextSize = 13; sendBtn.AutoButtonColor = false; sendBtn.ZIndex = 1003
        mkCorner(sendBtn, 100)

        local function expandReply()
            if isReplying then return end; isReplying = true
            tween(banner, {Size = UDim2.new(1,-20,0,130)}, 0.25, Enum.EasingStyle.Quart)
            tween(replyBox, {Position = UDim2.new(0,10,0,90)}, 0.25, Enum.EasingStyle.Quart)
            task.wait(0.3); pcall(function() replyInput:CaptureFocus() end)
        end

        local function doSendReply()
            local txt = replyInput.Text
            if txt == "" or txt:match("^%s*$") then return end
            replyInput.Text = ""
            if Firebase and Firebase.SendChat then
                pcall(function()
                    Firebase.SendChat(LocalPlayer.UserId, LocalPlayer.DisplayName,
                        LocalPlayer.Name, txt, chatId, fromName)
                end)
            end
            if replyCallback then pcall(replyCallback, txt) end
            _G.showDynamicNotification("Balasan terkirim!", Color3.fromRGB(52,199,89))
            dismissChatNotif()
        end

        replyBtn.MouseButton1Click:Connect(expandReply)
        closeBtn.MouseButton1Click:Connect(dismissChatNotif)
        sendBtn.MouseButton1Click:Connect(doSendReply)
        replyInput.FocusLost:Connect(function(enter) if enter then doSendReply() end end)
        task.delay(8, function()
            if chatNotifBanner == banner and not isReplying then dismissChatNotif() end
        end)
    end

    if chatNotifBusy then table.insert(chatNotifQueue, show) else show() end
end

_G.showChatNotif = showChatNotifBanner

-- ==================== KEY SUBMIT LOGIC ====================
local ksChecking = false

local function doSubmitKey()
    if ksChecking then return end
    local key = keyInput.Text:upper():gsub("%s+", "")
    if key == "" then
        ksStatus.Text = "Masukkan key terlebih dahulu"
        ksStatus.TextColor3 = Color3.fromRGB(255, 200, 50)
        return
    end
    if not Firebase or not Firebase.ValidateKey then _G.unlock(); return end
    ksChecking = true
    ksUnlockBtn.Text = "Checking..."
    ksUnlockBtn.BackgroundColor3 = Color3.fromRGB(100,100,100)
    ksStatus.Text = "Menghubungi server..."
    ksStatus.TextColor3 = Color3.fromRGB(180,180,200)

    task.spawn(function()
        local ok, res = pcall(function()
            local v, m = Firebase.ValidateKey(key, LocalPlayer.UserId,
                LocalPlayer.DisplayName, LocalPlayer.Name)
            return {valid=v, msg=m}
        end)
        ksChecking = false
        ksUnlockBtn.Text = "Unlock"
        ksUnlockBtn.BackgroundColor3 = Color3.fromRGB(0,122,255)
        if ok and res and res.valid then
            ksStatus.Text = res.msg or "Key valid!"
            ksStatus.TextColor3 = Color3.fromRGB(52,199,89)
            if Storage then
                if Storage.saveKey then pcall(Storage.saveKey, key)
                elseif Storage.appSettings then
                    Storage.appSettings.savedKey = key
                    pcall(function() if Storage.persistSettings then Storage.persistSettings() end end)
                end
            end
            task.wait(0.8); _G.unlock()
        else
            ksStatus.Text = (ok and res and res.msg) or "Key tidak valid."
            ksStatus.TextColor3 = Color3.fromRGB(255,59,48)
        end
    end)
end

ksUnlockBtn.MouseButton1Click:Connect(doSubmitKey)
keyInput.FocusLost:Connect(function(enter) if enter then doSubmitKey() end end)

ksBuyBtn.MouseButton1Click:Connect(function()
    local url = Config.BUY_KEY_URL or "https://google.com"
    local tryFns = {
        function() return _G.OpenUrl and _G.OpenUrl(url) end,
        function() return openurl and openurl(url) end,
    }
    for _, fn in ipairs(tryFns) do if pcall(fn) then break end end
    if Helpers.copyToClipboard then pcall(Helpers.copyToClipboard, url) end
    _G.showDynamicNotification("Link disalin!", Color3.fromRGB(255,180,50))
end)

local ksTrialChecking = false
ksTrialBtn.MouseButton1Click:Connect(function()
    if ksTrialChecking or ksChecking then return end
    if not Firebase or not Firebase.ClaimTrialKey then
        ksStatus.Text = "Trial tidak tersedia."; ksStatus.TextColor3 = Color3.fromRGB(255,59,48); return
    end
    ksTrialChecking = true
    ksTrialBtn.Text = "Checking..."
    ksStatus.Text = "Mengecek status trial..."
    ksStatus.TextColor3 = Color3.fromRGB(180,180,200)
    task.spawn(function()
        local ok, res = pcall(function()
            local v, m, k = Firebase.ClaimTrialKey(LocalPlayer.UserId,
                LocalPlayer.DisplayName, LocalPlayer.Name)
            return {valid=v, msg=m, key=k}
        end)
        ksTrialChecking = false
        ksTrialBtn.Text = "Coba Gratis 24 Jam"
        if ok and res and res.valid then
            ksStatus.Text = res.msg or "Trial aktif!"
            ksStatus.TextColor3 = Color3.fromRGB(52,199,89)
            if Storage then
                if Storage.saveKey then pcall(Storage.saveKey, res.key)
                elseif Storage.appSettings then Storage.appSettings.savedKey = res.key end
            end
            task.wait(0.8); _G.unlock()
        else
            ksStatus.Text = (ok and res and res.msg) or "Gagal. Coba lagi."
            ksStatus.TextColor3 = Color3.fromRGB(255,59,48)
        end
    end)
end)

-- ==================== PHONE STATE ====================
_G.PhoneState = {
    selectedPlayer = nil,
    isLocked       = true,
    isCloning      = false,
    toolEquipped   = true,
    currentScreen  = "home",
}

function _G.setCurrentScreen(s) _G.PhoneState.currentScreen = s or "home" end
function _G.getCurrentScreen() return _G.PhoneState.currentScreen or "home" end

-- ==================== PHONE FUNCTIONS ====================
local function isPortrait()
    local cam = workspace.CurrentCamera
    if not cam then return true end
    return cam.ViewportSize.Y >= cam.ViewportSize.X
end

local function getPhoneSize()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.Y > 0 and not isPortrait() then
        local maxH = math.floor(cam.ViewportSize.Y * 0.9)
        local targetH = math.clamp(maxH, 280, 560)
        local targetW = math.floor(targetH * (320/560))
        return UDim2.new(0, math.max(200, targetW), 0, targetH)
    end
    return UDim2.new(0, 320, 0, 560)
end

local PHONE_SIZE = getPhoneSize()

function _G.showKeyEntry()
    keyScreen.Visible = true
    keyInput.Text = ""; ksStatus.Text = ""
    task.wait(0.15); pcall(function() keyInput:CaptureFocus() end)
end

function _G.hideKeyEntry() keyScreen.Visible = false end

function _G.unlock()
    _G.PhoneState.isLocked = false
    keyScreen.Visible = false
    keyInput.Text = ""; ksStatus.Text = ""
    if _G.goHome then _G.goHome() end
    _G.PhoneState.currentScreen = "home"
    _G.showDynamicNotification("Unlocked!", Color3.fromRGB(52,199,89))
end

function _G.openPhone()
    if phone.Visible then return end
    phone.Visible = true
    phone.Size = UDim2.new(0, 0, 0, 0)
    local targetSize = getPhoneSize()
    tween(phone, {Size = targetSize}, 0.34, Enum.EasingStyle.Back)

    if _G.PhoneState.isLocked then
        task.spawn(function()
            if Firebase and Firebase.CheckSavedKey then
                local ok, isValid = pcall(function() return Firebase.CheckSavedKey(LocalPlayer.UserId) end)
                if ok and isValid then
                    _G.PhoneState.isLocked = false
                    task.wait(0.3)
                    if _G.goHome then _G.goHome() end
                    _G.PhoneState.currentScreen = "home"
                    _G.showDynamicNotification("Welcome back!", Color3.fromRGB(52,199,89))
                    return
                end
            end
            task.wait(0.4); _G.showKeyEntry()
        end)
    else
        if _G.PhoneState.currentScreen == "home" or not _G.PhoneState.currentScreen then
            if _G.goHome then _G.goHome() end
            _G.PhoneState.currentScreen = "home"
        elseif _G.reopenCurrentApp then
            _G.reopenCurrentApp()
        end
    end
end

function _G.closePhone()
    if not phone.Visible then return end
    tween(phone, {Size = UDim2.new(0,0,0,0)}, 0.22)
    task.delay(0.22, function() phone.Visible = false end)
end

-- ==================== ORIENTATION HANDLER ====================
local camera = workspace.CurrentCamera
if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if phone and phone.Visible then
            tween(phone, {Size = getPhoneSize()}, 0.25)
        end
    end)
end

-- ==================== ONLINE PRESENCE ====================
task.spawn(function()
    if not Firebase or not Firebase.SetOnline then return end
    local function sendPresence()
        pcall(function()
            Firebase.SetOnline(LocalPlayer.UserId, {
                name=LocalPlayer.Name, displayName=LocalPlayer.DisplayName,
                userId=LocalPlayer.UserId, mapName=tostring(game.PlaceId),
                jobId=game.JobId, lastUpdate=os.time(),
            })
        end)
    end
    sendPresence()
    while true do task.wait(55); sendPresence() end
end)

game:GetService("Players").LocalPlayer.OnTeleport:Connect(function()
    if Firebase and Firebase.RemoveOnline then
        pcall(function() Firebase.RemoveOnline(LocalPlayer.UserId) end)
    end
end)

-- ==================== AUTO LOCK SYSTEM ====================
task.spawn(function()
    while true do
        task.wait(5)
        if not _G.PhoneState.isLocked and Firebase and Firebase.CheckSavedKey then
            local ok, isValid = pcall(function() return Firebase.CheckSavedKey(LocalPlayer.UserId) end)
            if ok and not isValid then
                _G.PhoneState.isLocked = true
                _G.PhoneState.currentScreen = "home"
                if Storage and Storage.clearSavedKey then pcall(Storage.clearSavedKey) end
                if home then home.Visible = false end
                if _G.showKeyEntry then _G.showKeyEntry() end
                _G.showDynamicNotification("Key Expired!", Color3.fromRGB(255,59,48))
            end
        end
    end
end)

-- ==================== EXPORT ====================
return {
    gui              = gui,
    phone            = phone,
    sa               = sa,
    sb               = sb,
    clockLbl         = clockLbl,
    di               = di,
    dil              = dil,
    diStroke         = diStroke,
    home             = home,
    homeWall         = homeWall,
    sh               = sh,
    dockArea         = dockArea,
    dockBg           = dockBg,
    dockGrid         = dockGrid,
    appGrid          = appGrid,
    gridLayout       = gridLayout,
    keyScreen        = keyScreen,
    isPortrait       = isPortrait,
    getPhoneSize     = getPhoneSize,
    PHONE_SIZE       = PHONE_SIZE,
    setCurrentScreen = _G.setCurrentScreen,
    getCurrentScreen = _G.getCurrentScreen,
}
