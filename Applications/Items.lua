-- Applications/Items.lua | AvatarClone v4 | Roblox Luau | Fixed accessories display
-- FIX: Defaults to LocalPlayer (no more "Select player first" screen)
-- FIX: Filters out all animations / emotes from the item list
-- FIX: Async task cancellation token prevents stale renders in other screens
-- FIX: Improved item type display with proper labels

local Services      = _G.Services
local LocalPlayer   = _G.LocalPlayer
local Players       = Services.Players
local HttpService   = Services.HttpService
local ReplicatedStorage = Services.ReplicatedStorage
local T             = _G.T
local Helpers       = _G.Helpers
local Config        = _G.Config
local Storage       = _G.Storage

local corner  = Helpers.corner
local stroke  = Helpers.stroke
local tween   = Helpers.tween
local pressFX = Helpers.pressFX

-- ==================== THEME (iOS Light) ====================
local colors = {
    card    = T.Card  or Color3.fromRGB(255,255,255),
    card2   = T.Card2 or Color3.fromRGB(242,242,247),
    accent  = T.Accent or Color3.fromRGB(0,122,255),
    text    = T.Text  or Color3.fromRGB(0,0,0),
    text2   = T.Text2 or Color3.fromRGB(60,60,67),
    text3   = T.Text3 or Color3.fromRGB(174,174,178),
    border  = T.Border or Color3.fromRGB(199,199,204),
    green   = T.Green  or Color3.fromRGB(52,199,89),
    red     = T.Red    or Color3.fromRGB(255,59,48),
    gold    = T.Gold   or Color3.fromRGB(255,204,0),
}

local favItems = Storage.favItems or {}

-- ==================== ANIMATION / EMOTE TYPE FILTER ====================
-- These asset type names indicate non-wearable items — skip them entirely.
-- This is the core fix for the "emote-looking items" bug.
local SKIP_TYPE_PATTERNS = {
    "animation", "emote", "climb", "death", "fall", "idle",
    "jump", "run", "swim", "walk", "pose", "package",
    "plugin", "video", "audio", "mesh", "decal", "place",
    "game", "model", "badge", "gamepass",
}

local function shouldSkipType(typeName)
    if not typeName then return false end
    local lower = typeName:lower()
    for _, pat in ipairs(SKIP_TYPE_PATTERNS) do
        if lower:find(pat) then return true end
    end
    return false
end

-- Pretty display names for known asset type IDs
local TYPE_DISPLAY = {
    [2]  = "Hat",         [8]  = "Shirt",      [9]  = "Pants",
    [17] = "Head",        [18] = "Face",        [19] = "Gear",
    [41] = "Hair",        [42] = "Face",        [43] = "Neck",
    [44] = "Shoulder",    [45] = "Front",       [46] = "Back",
    [47] = "Waist",       [57] = "Ear",         [58] = "Eye",
    [29] = "Torso",       [30] = "R.Arm",       [31] = "L.Arm",
    [32] = "R.Leg",       [33] = "L.Leg",       [27] = "Arms",
    [28] = "Legs",
}

-- Badge colors per type category
local function getTypeBadgeColor(typeStr)
    local s = typeStr:lower()
    if s:find("hair") then return Color3.fromRGB(0,100,200), Color3.new(1,1,1) end
    if s:find("hat") or s:find("back") or s:find("shoulder") or s:find("waist") or s:find("front") then
        return Color3.fromRGB(100,60,200), Color3.new(1,1,1) end
    if s:find("face") then return Color3.fromRGB(255,100,100), Color3.new(1,1,1) end
    if s:find("shirt") or s:find("pants") then return Color3.fromRGB(0,160,100), Color3.new(1,1,1) end
    if s:find("neck") or s:find("ear") or s:find("eye") then return Color3.fromRGB(200,120,0), Color3.new(1,1,1) end
    return Color3.fromRGB(100,100,110), Color3.new(1,1,1)
end

-- ==================== HTTP REQUEST ====================
local function httpGet(url)
    local tryFns = {
        function()
            if syn and syn.request then
                local r = syn.request({Url=url, Method="GET"})
                if r and r.StatusCode == 200 and r.Body then return r.Body end
            end
        end,
        function()
            if http_request then
                local r = http_request({Url=url, Method="GET"})
                if r and r.StatusCode == 200 and r.Body then return r.Body end
            end
        end,
        function()
            if request then
                local r = request({Url=url, Method="GET"})
                if r then return r.Body or r end
            end
        end,
        function() return game:HttpGet(url) end,
    }
    for _, fn in ipairs(tryFns) do
        local ok, res = pcall(fn)
        if ok and res and res ~= "" then return res end
    end
    return nil
end

-- ==================== FIRE ITEM (EQUIP) ====================
local function fireHat(ids)
    if #ids == 0 then return end
    local remote = ReplicatedStorage
    local ok, _ = pcall(function()
        for _, part in ipairs(Config.REMOTE_PATH:split(".")) do
            remote = remote:WaitForChild(part, 3)
        end
        remote:FireServer("hat", {"hat", table.unpack(ids)})
    end)
    return ok
end

-- ==================== FETCH ITEMS (Accessories Only) ====================
local function getItems(player)
    local items = {}
    if not player then return items end

    local raw = httpGet(
        "https://avatar.roblox.com/v1/users/" .. player.UserId .. "/avatar"
    )
    if not raw then return items end

    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok or not data or not data.assets then return items end

    for _, asset in ipairs(data.assets) do
        if asset and asset.id then
            local assetId = tonumber(asset.id)
            if assetId and assetId > 0 then
                -- Get type info
                local typeId, typeName = 0, ""
                if type(asset.assetType) == "table" then
                    typeId   = tonumber(asset.assetType.id)   or 0
                    typeName = tostring(asset.assetType.name) or ""
                elseif asset.assetType then
                    typeName = tostring(asset.assetType)
                end

                -- CORE FIX: skip all animation / emote assets
                if shouldSkipType(typeName) then continue end

                local displayType = TYPE_DISPLAY[typeId] or "Item"
                table.insert(items, {
                    Value    = tostring(assetId),
                    Label    = asset.name or ("Item " .. assetId),
                    Type     = displayType,
                    TypeRaw  = typeName,
                    TypeId   = typeId,
                })
            end
        end
    end

    return items
end

-- ==================== OPEN ITEMS APP ====================
-- Cancellation token: each call to openItemsApp increments _loadToken.
-- If the token changes mid-load, the render is aborted (user left screen).
local _loadToken = 0

function _G.openItemsApp()
    local appContent = _G.appContent
    local T          = _G.T

    -- CORE FIX: default to LocalPlayer, never show "select player first"
    local selectedPlayer = (_G.PhoneState and _G.PhoneState.selectedPlayer)
        or LocalPlayer

    _loadToken = _loadToken + 1
    local myToken = _loadToken

    -- ==================== PLAYER HEADER ====================
    local headerCard = Instance.new("Frame", appContent)
    headerCard.Size = UDim2.new(1, 0, 0, 56)
    headerCard.BackgroundColor3 = colors.card
    headerCard.LayoutOrder = 0
    corner(headerCard, 14)

    local avatar = Instance.new("ImageLabel", headerCard)
    avatar.Size = UDim2.new(0, 38, 0, 38)
    avatar.Position = UDim2.new(0, 10, 0.5, -19)
    avatar.BackgroundColor3 = colors.card2
    avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. selectedPlayer.UserId .. "&w=100&h=100"
    corner(avatar, 100)

    local nameLbl = Instance.new("TextLabel", headerCard)
    nameLbl.Size = UDim2.new(1, -120, 0, 20)
    nameLbl.Position = UDim2.new(0, 56, 0, 9)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = selectedPlayer.DisplayName
    nameLbl.TextColor3 = colors.text
    nameLbl.Font = Enum.Font.GothamBlack
    nameLbl.TextSize = 12
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left

    local userLbl = Instance.new("TextLabel", headerCard)
    userLbl.Size = UDim2.new(1, -120, 0, 14)
    userLbl.Position = UDim2.new(0, 56, 0, 30)
    userLbl.BackgroundTransparency = 1
    userLbl.Text = "@" .. selectedPlayer.Name
    userLbl.TextColor3 = colors.text3
    userLbl.Font = Enum.Font.Gotham
    userLbl.TextSize = 9
    userLbl.TextXAlignment = Enum.TextXAlignment.Left

    -- "Switch Player" pill button
    local switchBtn = Instance.new("TextButton", headerCard)
    switchBtn.Size = UDim2.new(0, 76, 0, 28)
    switchBtn.Position = UDim2.new(1, -86, 0.5, -14)
    switchBtn.BackgroundColor3 = colors.card2
    switchBtn.Text = "Switch"
    switchBtn.TextColor3 = colors.accent
    switchBtn.Font = Enum.Font.GothamBold
    switchBtn.TextSize = 11
    switchBtn.AutoButtonColor = false
    corner(switchBtn, 10)
    stroke(switchBtn, colors.border, 1, 0)
    pressFX(switchBtn)
    switchBtn.MouseButton1Click:Connect(function()
        _G.openApp("Players", _G.openPlayersApp)
    end)

    -- ==================== LOADING STATE ====================
    local loadingFrame = Instance.new("Frame", appContent)
    loadingFrame.Size = UDim2.new(1, 0, 0, 80)
    loadingFrame.BackgroundTransparency = 1
    loadingFrame.LayoutOrder = 1

    local loadingLbl = Instance.new("TextLabel", loadingFrame)
    loadingLbl.Size = UDim2.new(1, 0, 1, 0)
    loadingLbl.BackgroundTransparency = 1
    loadingLbl.Text = "Loading accessories..."
    loadingLbl.TextColor3 = colors.text3
    loadingLbl.Font = Enum.Font.Gotham
    loadingLbl.TextSize = 12

    -- Loading dots animation
    local dotCount = 0
    local dotTask = task.spawn(function()
        while loadingFrame.Parent do
            dotCount = (dotCount % 3) + 1
            if loadingLbl and loadingLbl.Parent then
                loadingLbl.Text = "Loading accessories" .. string.rep(".", dotCount)
            end
            task.wait(0.4)
        end
    end)

    -- ==================== ASYNC LOAD ====================
    task.spawn(function()
        local items = getItems(selectedPlayer)

        -- Abort if user navigated away (token changed)
        if myToken ~= _loadToken then return end

        -- Cleanup loading state
        pcall(function() task.cancel(dotTask) end)
        pcall(function() loadingFrame:Destroy() end)

        -- ==================== EMPTY STATE ====================
        if #items == 0 then
            local emptyFrame = Instance.new("Frame", appContent)
            emptyFrame.Size = UDim2.new(1, 0, 0, 100)
            emptyFrame.BackgroundTransparency = 1
            emptyFrame.LayoutOrder = 1

            local emptyLbl = Instance.new("TextLabel", emptyFrame)
            emptyLbl.Size = UDim2.new(1, 0, 0, 24)
            emptyLbl.Position = UDim2.new(0, 0, 0.5, -20)
            emptyLbl.BackgroundTransparency = 1
            emptyLbl.Text = "No accessories found"
            emptyLbl.TextColor3 = colors.text2
            emptyLbl.Font = Enum.Font.GothamBold
            emptyLbl.TextSize = 13

            local emptySubLbl = Instance.new("TextLabel", emptyFrame)
            emptySubLbl.Size = UDim2.new(1, 0, 0, 16)
            emptySubLbl.Position = UDim2.new(0, 0, 0.5, 8)
            emptySubLbl.BackgroundTransparency = 1
            emptySubLbl.Text = selectedPlayer.DisplayName .. " may not have any accessories."
            emptySubLbl.TextColor3 = colors.text3
            emptySubLbl.Font = Enum.Font.Gotham
            emptySubLbl.TextSize = 10
            return
        end

        -- ==================== COUNTER HEADER ====================
        local counterRow = Instance.new("Frame", appContent)
        counterRow.Size = UDim2.new(1, 0, 0, 24)
        counterRow.BackgroundTransparency = 1
        counterRow.LayoutOrder = 1

        local countLbl = Instance.new("TextLabel", counterRow)
        countLbl.Size = UDim2.new(0.5, 0, 1, 0)
        countLbl.BackgroundTransparency = 1
        countLbl.Text = tostring(#items) .. " Accessories"
        countLbl.TextColor3 = colors.text2
        countLbl.Font = Enum.Font.GothamBold
        countLbl.TextSize = 11
        countLbl.TextXAlignment = Enum.TextXAlignment.Left

        -- Wear All button
        local wearAllBtn = Instance.new("TextButton", counterRow)
        wearAllBtn.Size = UDim2.new(0, 76, 0, 22)
        wearAllBtn.Position = UDim2.new(1, -76, 0, 1)
        wearAllBtn.BackgroundColor3 = colors.accent
        wearAllBtn.Text = "Wear All"
        wearAllBtn.TextColor3 = Color3.new(1,1,1)
        wearAllBtn.Font = Enum.Font.GothamBold
        wearAllBtn.TextSize = 10
        wearAllBtn.AutoButtonColor = false
        corner(wearAllBtn, 7)
        pressFX(wearAllBtn)
        wearAllBtn.MouseButton1Click:Connect(function()
            local ids = {}
            for _, item in ipairs(items) do table.insert(ids, item.Value) end
            fireHat(ids)
            _G.showDynamicNotification("Wearing " .. #ids .. " items", colors.accent)
        end)

        -- ==================== 2-COLUMN GRID ====================
        local gridHolder = Instance.new("Frame", appContent)
        gridHolder.Size = UDim2.new(1, 0, 0, 0)
        gridHolder.AutomaticSize = Enum.AutomaticSize.Y
        gridHolder.BackgroundTransparency = 1
        gridHolder.LayoutOrder = 2

        local gridLayout = Instance.new("UIGridLayout", gridHolder)
        gridLayout.CellSize = UDim2.new(0.5, -6, 0, 164)
        gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
        gridLayout.FillDirection = Enum.FillDirection.Horizontal
        gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

        -- Build item cards in batches (keeps UI responsive)
        local BATCH = 6
        for batchStart = 1, #items, BATCH do
            if myToken ~= _loadToken then return end  -- re-check cancel
            for i = batchStart, math.min(batchStart+BATCH-1, #items) do
                local item = items[i]

                -- Card
                local card = Instance.new("Frame", gridHolder)
                card.Size = UDim2.new(0, 0, 0, 164)
                card.BackgroundColor3 = colors.card
                card.LayoutOrder = i
                corner(card, 14)
                stroke(card, colors.border, 1, 0)

                -- Thumbnail container
                local thumbBg = Instance.new("Frame", card)
                thumbBg.Size = UDim2.new(1, -16, 0, 90)
                thumbBg.Position = UDim2.new(0, 8, 0, 8)
                thumbBg.BackgroundColor3 = colors.card2
                corner(thumbBg, 10)

                local thumb = Instance.new("ImageLabel", thumbBg)
                thumb.Size = UDim2.new(1, -8, 1, -8)
                thumb.Position = UDim2.new(0.5, 0, 0.5, 0)
                thumb.AnchorPoint = Vector2.new(0.5, 0.5)
                thumb.BackgroundTransparency = 1
                thumb.Image = "https://www.roblox.com/asset-thumbnail/image?assetId="
                    .. item.Value .. "&width=150&height=150&format=png"
                thumb.ScaleType = Enum.ScaleType.Fit
                corner(thumb, 7)

                -- Type badge (top-right of thumbnail)
                local badgeBg, badgeText = getTypeBadgeColor(item.Type)
                local badge = Instance.new("TextLabel", card)
                badge.Size = UDim2.new(0, 44, 0, 16)
                badge.Position = UDim2.new(1, -52, 0, 10)
                badge.BackgroundColor3 = badgeBg
                badge.BackgroundTransparency = 0.1
                badge.Text = item.Type
                badge.TextColor3 = badgeText
                badge.Font = Enum.Font.GothamBlack
                badge.TextSize = 7
                badge.ZIndex = 2
                corner(badge, 8)

                -- Item name
                local nameLbl2 = Instance.new("TextLabel", card)
                nameLbl2.Size = UDim2.new(1, -16, 0, 28)
                nameLbl2.Position = UDim2.new(0, 8, 0, 102)
                nameLbl2.BackgroundTransparency = 1
                nameLbl2.Text = item.Label
                nameLbl2.TextColor3 = colors.text
                nameLbl2.Font = Enum.Font.GothamBold
                nameLbl2.TextSize = 9
                nameLbl2.TextWrapped = true
                nameLbl2.TextXAlignment = Enum.TextXAlignment.Center

                -- ID row
                local idRow = Instance.new("Frame", card)
                idRow.Size = UDim2.new(1, -16, 0, 14)
                idRow.Position = UDim2.new(0, 8, 0, 132)
                idRow.BackgroundColor3 = colors.card2
                corner(idRow, 5)

                local idLbl = Instance.new("TextLabel", idRow)
                idLbl.Size = UDim2.new(1, 0, 1, 0)
                idLbl.BackgroundTransparency = 1
                idLbl.Text = item.Value
                idLbl.TextColor3 = colors.text3
                idLbl.Font = Enum.Font.Code
                idLbl.TextSize = 8

                -- Action row: Wear + Fav
                local wearBtn = Instance.new("TextButton", card)
                wearBtn.Size = UDim2.new(0.5, -12, 0, 24)
                wearBtn.Position = UDim2.new(0, 8, 0, 148)
                wearBtn.BackgroundColor3 = colors.accent
                wearBtn.Text = "Wear"
                wearBtn.TextColor3 = Color3.new(1,1,1)
                wearBtn.Font = Enum.Font.GothamBold
                wearBtn.TextSize = 9
                wearBtn.AutoButtonColor = false
                corner(wearBtn, 7)
                pressFX(wearBtn)
                wearBtn.MouseButton1Click:Connect(function()
                    local ok = fireHat({item.Value})
                    _G.showDynamicNotification(ok and "Wearing item!" or "Failed to wear", colors.accent)
                end)

                local favBtn = Instance.new("TextButton", card)
                favBtn.Size = UDim2.new(0.5, -12, 0, 24)
                favBtn.Position = UDim2.new(0.5, 4, 0, 148)
                favBtn.BackgroundColor3 = colors.card2
                favBtn.Text = "Fav"
                favBtn.TextColor3 = colors.text2
                favBtn.Font = Enum.Font.GothamBold
                favBtn.TextSize = 9
                favBtn.AutoButtonColor = false
                corner(favBtn, 7)
                stroke(favBtn, colors.border, 1, 0)
                pressFX(favBtn)
                favBtn.MouseButton1Click:Connect(function()
                    -- Check duplicate
                    for _, fav in ipairs(favItems) do
                        if tostring(fav.id) == item.Value then
                            _G.showDynamicNotification("Already in Favorites", colors.gold)
                            return
                        end
                    end
                    table.insert(favItems, {
                        id    = item.Value,
                        label = item.Label,
                        date  = os.date("%d/%m/%Y %H:%M"),
                    })
                    if Storage.persistFavItems then pcall(Storage.persistFavItems) end
                    favBtn.BackgroundColor3 = colors.gold
                    favBtn.TextColor3 = Color3.fromRGB(100,60,0)
                    favBtn.Text = "Saved"
                    _G.showDynamicNotification("Added to Favorites!", colors.gold)
                end)
            end
            task.wait()  -- yield per batch so Roblox can render
        end
    end)
end
