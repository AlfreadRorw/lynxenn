-- Core/FloatingIcon.lua | AvatarClone v4 | iOS-style floating launcher button

local Services = _G.Services
local LocalPlayer = _G.LocalPlayer
local UserInputService = Services.UserInputService
local Helpers = _G.Helpers

local corner = Helpers.corner
local stroke = Helpers.stroke
local tween  = Helpers.tween

local phoneIcon = nil
local isDragging, dragStart, iconStartPos = false, nil, nil
local clickMoved = false
local btn, container
local hasAppeared = false

local function createFloatingIcon()
    if phoneIcon then pcall(function() phoneIcon:Destroy() end) end

    local gui = Instance.new("ScreenGui")
    gui.Name = "PhoneIcon"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    container = Instance.new("Frame", gui)
    container.Size = UDim2.new(0, 54, 0, 72)
    container.Position = UDim2.new(0, 15, 0.5, -36)
    container.BackgroundTransparency = 1
    container.ZIndex = 10

    -- iPhone-shaped button: dark chassis
    btn = Instance.new("TextButton", container)
    btn.Size = UDim2.new(0, 0, 0, 0)  -- starts at 0, animates in
    btn.Position = UDim2.new(0.5, -22, 0.5, -36)
    btn.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 2
    corner(btn, 12)
    stroke(btn, Color3.fromRGB(80,80,85), 1.5, 0.3)

    -- Screen area
    local screen = Instance.new("Frame", btn)
    screen.Size = UDim2.new(1, -6, 1, -20)
    screen.Position = UDim2.new(0, 3, 0, 14)
    screen.BackgroundColor3 = Color3.fromRGB(12, 25, 110)
    screen.ZIndex = 3
    corner(screen, 7)
    -- Wallpaper gradient on miniscreen
    local sg = Instance.new("UIGradient", screen)
    sg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(12,25,110)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(80,10,100)),
    })
    sg.Rotation = 150

    -- Dynamic Island notch
    local notch = Instance.new("Frame", btn)
    notch.Size = UDim2.new(0, 18, 0, 5)
    notch.Position = UDim2.new(0.5, -9, 0, 6)
    notch.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    notch.ZIndex = 4
    corner(notch, 100)

    -- Mini app icons on screen (3 dots as icon grid)
    for iy = 0, 1 do
        for ix = 0, 2 do
            local dot = Instance.new("Frame", screen)
            dot.Size = UDim2.new(0, 5, 0, 5)
            dot.Position = UDim2.new(0, 4+(ix*8), 0, 6+(iy*8))
            dot.ZIndex = 4
            dot.BorderSizePixel = 0
            corner(dot, 1)
            -- Different colors like iOS icons
            local hue = (ix + iy*3) / 5
            dot.BackgroundColor3 = Color3.fromHSV(hue, 0.7, 1)
        end
    end

    -- Home indicator line at bottom of screen
    local homeBar = Instance.new("Frame", screen)
    homeBar.Size = UDim2.new(0.5, 0, 0, 2)
    homeBar.AnchorPoint = Vector2.new(0.5, 1)
    homeBar.Position = UDim2.new(0.5, 0, 1, -2)
    homeBar.BackgroundColor3 = Color3.new(1,1,1)
    homeBar.BackgroundTransparency = 0.3
    homeBar.ZIndex = 5
    corner(homeBar, 1)

    -- Green online LED dot
    local led = Instance.new("Frame", btn)
    led.Size = UDim2.new(0, 6, 0, 6)
    led.Position = UDim2.new(1, -8, 1, -8)
    led.BackgroundColor3 = Color3.fromRGB(52,199,89)
    led.ZIndex = 5
    corner(led, 100)

    -- Pulsing LED animation
    task.spawn(function()
        while led.Parent do
            tween(led, {BackgroundTransparency = 0.3, Size = UDim2.new(0,7,0,7)}, 0.8)
            task.wait(0.9)
            tween(led, {BackgroundTransparency = 0, Size = UDim2.new(0,6,0,6)}, 0.8)
            task.wait(0.9)
        end
    end)

    -- ==================== DRAG SYSTEM ====================
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            clickMoved = false
            dragStart = input.Position
            iconStartPos = container.AbsolutePosition
        end
    end)

    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not isDragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            if math.abs(delta.X) > 5 or math.abs(delta.Y) > 5 then
                clickMoved = true
            end
            if clickMoved then
                local newX = iconStartPos.X + delta.X
                local newY = iconStartPos.Y + delta.Y
                local cam = Services.Workspace.CurrentCamera
                if cam then
                    local vp = cam.ViewportSize
                    newX = math.clamp(newX, 5, vp.X - 60)
                    newY = math.clamp(newY, 5, vp.Y - 80)
                end
                container.Position = UDim2.new(0, newX, 0, newY)
            end
        end
    end)

    -- Hover effect
    btn.MouseEnter:Connect(function()
        if hasAppeared then tween(btn, {Size = UDim2.new(0,48,0,76)}, 0.18) end
    end)
    btn.MouseLeave:Connect(function()
        if hasAppeared then tween(btn, {Size = UDim2.new(0,44,0,72)}, 0.18) end
    end)

    -- Click: toggle phone
    btn.MouseButton1Click:Connect(function()
        if clickMoved then return end
        local phoneFrame = _G.Phone and _G.Phone.phone
        if phoneFrame and phoneFrame.Visible then
            if _G.closePhone then _G.closePhone() end
        else
            if _G.openPhone then _G.openPhone() end
        end
    end)

    -- Appear animation
    task.spawn(function()
        task.wait(0.1)
        tween(btn, {Size = UDim2.new(0,44,0,72)}, 0.45, Enum.EasingStyle.Back)
        hasAppeared = true
    end)

    phoneIcon = gui
    print("[FloatingIcon] v4 ready!")
end

task.spawn(function()
    task.wait(1)
    createFloatingIcon()
end)

task.spawn(function()
    while true do
        task.wait(5)
        if not phoneIcon or not phoneIcon.Parent then
            if hasAppeared then createFloatingIcon() end
        end
    end
end)

print("[FloatingIcon] Module loaded!")
