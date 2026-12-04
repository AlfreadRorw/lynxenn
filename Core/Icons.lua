-- Core/Icons.lua | AvatarClone v4 | Roblox Luau | iOS-style gradient icons
-- Zero emoji. All geometric shapes. Colored gradient squircle + white glyph.

local Helpers = _G.Helpers
local iconBuilders = {}

-- ==================== GRADIENT TILE ====================
local function tile(parent, c1, c2, rotation)
    local t = Instance.new("Frame", parent)
    t.Size = UDim2.new(1, 0, 1, 0)
    t.Position = UDim2.new(0, 0, 0, 0)
    t.BackgroundColor3 = c1
    t.ZIndex = 1
    t.BorderSizePixel = 0
    local corner = Instance.new("UICorner", t)
    corner.CornerRadius = UDim.new(0, 14)
    local grad = Instance.new("UIGradient", t)
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, c1),
        ColorSequenceKeypoint.new(1, c2)
    })
    grad.Rotation = rotation or 145
    return t
end

-- White filled rect centered at offset from parent center
local function wr(parent, w, h, ox, oy, r)
    local f = Instance.new("Frame", parent)
    f.Size = UDim2.new(0, w, 0, h)
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0)
    f.BackgroundColor3 = Color3.new(1,1,1)
    f.ZIndex = 2
    f.BorderSizePixel = 0
    if r and r > 0 then Instance.new("UICorner", f).CornerRadius = UDim.new(0, r) end
    return f
end

-- White ring (outline circle)
local function wring(parent, size, ox, oy, thickness)
    local f = Instance.new("Frame", parent)
    f.Size = UDim2.new(0, size, 0, size)
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0)
    f.BackgroundTransparency = 1
    f.ZIndex = 2
    f.BorderSizePixel = 0
    Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
    local st = Instance.new("UIStroke", f)
    st.Color = Color3.new(1,1,1)
    st.Thickness = thickness or 2.5
    return f
end

-- White rect outline only
local function wo(parent, w, h, ox, oy, r, t)
    local f = Instance.new("Frame", parent)
    f.Size = UDim2.new(0, w, 0, h)
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0)
    f.BackgroundTransparency = 1
    f.ZIndex = 2
    f.BorderSizePixel = 0
    if r and r > 0 then Instance.new("UICorner", f).CornerRadius = UDim.new(0, r) end
    local st = Instance.new("UIStroke", f)
    st.Color = Color3.new(1,1,1)
    st.Thickness = t or 2
    return f
end

-- ================================================================
-- DASHBOARD - 2x2 grid of rounded squares (Calendar-style)
iconBuilders.Dashboard = function(p)
    local t = tile(p, Color3.fromRGB(0,122,255), Color3.fromRGB(0,64,180))
    wr(t,11,11,-7,-7,3); wr(t,11,11, 7,-7,3)
    wr(t,11,11,-7, 7,3); wr(t,11,11, 7, 7,3)
end

-- PLAYERS - Person silhouette (head + body)
iconBuilders.Players = function(p)
    local t = tile(p, Color3.fromRGB(52,199,89), Color3.fromRGB(30,150,60))
    wr(t,13,13, 0,-8,100)
    wr(t,22,12, 0, 6, 5)
end

-- CLONE - Two overlapping squares
iconBuilders.Clone = function(p)
    local t = tile(p, Color3.fromRGB(88,86,214), Color3.fromRGB(140,70,220))
    wo(t,16,16,-4,-4,4,2)
    wr(t,16,16, 4, 4,4)
end

-- PRESET - Three horizontal slot bars
iconBuilders.Preset = function(p)
    local t = tile(p, Color3.fromRGB(255,149,0), Color3.fromRGB(220,100,0))
    wr(t,24,4, 0,-8,2)
    wr(t,24,4, 0, 0,2)
    wr(t,18,4,-3, 8,2)
end

-- FAVS - Star: cross + diagonal arms
iconBuilders.Favs = function(p)
    local t = tile(p, Color3.fromRGB(255,59,48), Color3.fromRGB(200,30,30))
    wr(t,24,5, 0, 1,2)
    wr(t, 5,24, 0, 1,2)
    local function sp(ox,oy) local f=wr(t,4,14,ox,oy,2); f.Rotation=45 end
    sp(-8,-8); sp(8,-8); sp(-8,8); sp(8,8)
end

-- ITEMS - Shopping bag (body + arc handle)
iconBuilders.Items = function(p)
    local t = tile(p, Color3.fromRGB(50,174,230), Color3.fromRGB(0,100,180))
    wr(t,22,18, 0, 4, 5)
    local clip = Instance.new("Frame", t)
    clip.Size = UDim2.new(0,14,0,7)
    clip.AnchorPoint = Vector2.new(0.5,1)
    clip.Position = UDim2.new(0.5,0,0.5,-4)
    clip.BackgroundTransparency = 1
    clip.ZIndex = 2
    clip.ClipsDescendants = true
    local h = Instance.new("Frame", clip)
    h.Size = UDim2.new(0,14,0,14)
    h.AnchorPoint = Vector2.new(0.5,1)
    h.Position = UDim2.new(0.5,0,1,0)
    h.BackgroundTransparency = 1
    h.ZIndex = 2
    Instance.new("UICorner", h).CornerRadius = UDim.new(0.5,0)
    local hs = Instance.new("UIStroke", h)
    hs.Color = Color3.new(1,1,1); hs.Thickness = 2.5
end

-- TELEPORT - Upward arrow + base dot
iconBuilders.Teleport = function(p)
    local t = tile(p, Color3.fromRGB(90,200,250), Color3.fromRGB(0,122,255))
    wr(t,4,16, 0, 2,2)
    local lw=wr(t,4,10,-5,-4,2); lw.Rotation=-45
    local rw=wr(t,4,10, 5,-4,2); rw.Rotation= 45
    wr(t,7, 7, 0,10,100)
end

-- VOLUME - Speaker + 2 wave rings
iconBuilders.Volume = function(p)
    local t = tile(p, Color3.fromRGB(255,120,0), Color3.fromRGB(220,50,50))
    wr(t, 7,10,-8, 0,2)
    wr(t,10,16,-2, 0,3)
    local function wave(sz,ox,alpha)
        local f=Instance.new("Frame",t)
        f.Size=UDim2.new(0,sz,0,sz)
        f.AnchorPoint=Vector2.new(0.5,0.5)
        f.Position=UDim2.new(0.5,ox,0.5,0)
        f.BackgroundTransparency=1; f.ZIndex=2
        Instance.new("UICorner",f).CornerRadius=UDim.new(0.5,0)
        local s=Instance.new("UIStroke",f); s.Color=Color3.new(1,1,1); s.Thickness=2; s.Transparency=alpha
    end
    wave(12,9,0); wave(18,11,0.4)
end

-- FRIENDS - Two person silhouettes
iconBuilders.Friends = function(p)
    local t = tile(p, Color3.fromRGB(48,209,88), Color3.fromRGB(30,160,60))
    wr(t,10,10,-9,-6,100); wr(t,13, 9,-9, 5,4)
    wr(t,10,10, 9,-6,100); wr(t,13, 9, 9, 5,4)
end

-- SERVER - 3-row rack with LED indicators
iconBuilders.Server = function(p)
    local t = tile(p, Color3.fromRGB(0,64,128), Color3.fromRGB(0,100,200))
    for i=-1,1 do
        local y=i*9
        wr(t,24,6, 0,y,2)
        local led=Instance.new("Frame",t)
        led.Size=UDim2.new(0,4,0,4)
        led.AnchorPoint=Vector2.new(0.5,0.5)
        led.Position=UDim2.new(0.5,8,0.5,y)
        led.BackgroundColor3=Color3.fromRGB(80,255,120)
        led.ZIndex=3; led.BorderSizePixel=0
        Instance.new("UICorner",led).CornerRadius=UDim.new(0.5,0)
    end
end

-- WHOONLINE - Presence ring + center dot + signal dots
iconBuilders.WhoOnline = function(p)
    local t = tile(p, Color3.fromRGB(0,199,190), Color3.fromRGB(52,199,89))
    wring(t,22,0, 0,2.5)
    wr(t,8,8, 0, 0,100)
    for i=-1,1 do
        local d=Instance.new("Frame",t)
        d.Size=UDim2.new(0,3,0,3)
        d.AnchorPoint=Vector2.new(0.5,0.5)
        d.Position=UDim2.new(0.5,i*7,0.5,-14)
        d.BackgroundColor3=Color3.new(1,1,1)
        d.BackgroundTransparency=(i==0 and 0 or 0.4)
        d.ZIndex=2; d.BorderSizePixel=0
        Instance.new("UICorner",d).CornerRadius=UDim.new(0.5,0)
    end
end

-- MESSAGE - Chat bubble + tail + text lines
iconBuilders.Message = function(p)
    local t = tile(p, Color3.fromRGB(52,199,89), Color3.fromRGB(30,160,60))
    wr(t,24,18, 0,-2,6)
    local tail=wr(t,8,8,-7,7,2); tail.Rotation=15
    wr(t,13,2.5, 0,-5,1.5)
    wr(t, 9,2.5,-2, 1,1.5)
end

-- PREMIUM - Crown: 3 peaks + base + gem dots
iconBuilders.Premium = function(p)
    local t = tile(p, Color3.fromRGB(255,214,10), Color3.fromRGB(255,149,0))
    wr(t,24,4, 0, 7,1)
    local lp=wr(t,5,16,-8,-1,2); lp.Rotation=-15
    wr(t,5,20, 0,-2,2)
    local rp=wr(t,5,16, 8,-1,2); rp.Rotation= 15
    for _,ox in ipairs({-10,0,10}) do local d=wr(t,5,5,ox,-13,1); d.Rotation=45 end
end

-- ALFREADAI - 4-point sparkle star
iconBuilders.AlfreadAI = function(p)
    local t = tile(p, Color3.fromRGB(110,108,247), Color3.fromRGB(191,90,242))
    wr(t, 4,24, 0, 0,2)
    wr(t,24, 4, 0, 0,2)
    local d1=wr(t,3,15, 0, 0,2); d1.Rotation= 45
    local d2=wr(t,3,15, 0, 0,2); d2.Rotation=-45
    wr(t,7,7, 0, 0,100)
end

-- SHADER - Prism diamond wireframe
iconBuilders.Shader = function(p)
    local t = tile(p, Color3.fromRGB(0,199,190), Color3.fromRGB(0,122,255))
    local outer=wo(t,20,20, 0, 0,3,2.5); outer.Rotation=45
    local inner=wr(t, 9, 9, 0, 0,1); inner.Rotation=45; inner.BackgroundTransparency=0.3
    wr(t,2,10,-6,-3,1); wr(t,2,7, 5, 3,1)
end

-- GAMES - Gamepad body + D-pad + face buttons
iconBuilders.Games = function(p)
    local t = tile(p, Color3.fromRGB(44,44,50), Color3.fromRGB(80,80,88))
    wr(t,28,15, 0, 2,7)
    wr(t, 8,2.5,-8, 1,1); wr(t,2.5,8,-8, 1,1)
    wr(t, 4, 4, 7,-2,100); wr(t,4,4,11, 3,100)
    wring(t,6,-1,7,1.5)
end

-- EMOTE - Geometric face (ring + eyes + smile arc)
iconBuilders.Emote = function(p)
    local t = tile(p, Color3.fromRGB(255,55,95), Color3.fromRGB(191,90,242))
    wring(t,24, 0, 0,2.5)
    wr(t,4,4,-6,-4,100); wr(t,4,4, 6,-4,100)
    local sc=Instance.new("Frame",t)
    sc.Size=UDim2.new(0,14,0,7)
    sc.AnchorPoint=Vector2.new(0.5,0); sc.Position=UDim2.new(0.5,-7,0.5,2)
    sc.BackgroundTransparency=1; sc.ZIndex=2; sc.ClipsDescendants=true
    local sr=Instance.new("Frame",sc)
    sr.Size=UDim2.new(0,14,0,14); sr.Position=UDim2.new(0,0,0,0)
    sr.BackgroundTransparency=1; sr.ZIndex=2
    Instance.new("UICorner",sr).CornerRadius=UDim.new(0.5,0)
    local ss=Instance.new("UIStroke",sr); ss.Color=Color3.new(1,1,1); ss.Thickness=2.5
end

-- MYCLONE - Two mirrored silhouettes + center divider
iconBuilders.MyClone = function(p)
    local t = tile(p, Color3.fromRGB(94,92,230), Color3.fromRGB(0,122,255))
    wr(t,10,10,-8,-7,100); wr(t,13, 9,-8, 4,4)
    wr(t,10,10, 8,-7,100); wr(t,13, 9, 8, 4,4)
    local div=wr(t,2,24,0,0,1); div.BackgroundTransparency=0.3
end

-- MODEL3D - Isometric box wireframe
iconBuilders.Model3D = function(p)
    local t = tile(p, Color3.fromRGB(71,85,105), Color3.fromRGB(30,41,59))
    wo(t,14,14, 3,-3,2,1.5)
    wo(t,14,14,-3, 3,2,2)
    local fill=wr(t,12,12,-3,3,2); fill.BackgroundTransparency=0.75
    local line=wr(t,1.5,9,0,-1,1); line.Rotation=48
end

-- APPEARANCE - T-shirt outline
iconBuilders.Appearance = function(p)
    local t = tile(p, Color3.fromRGB(255,45,85), Color3.fromRGB(220,30,60))
    wo(t,22,15, 0, 3,3,2)
    wo(t, 7, 8,-13,-1,2,2); wo(t,7,8,13,-1,2,2)
    wr(t, 8, 5, 0,-6,100)
end

-- SETTINGS - Gear: 8 teeth + ring + center hole
iconBuilders.Settings = function(p)
    local t = tile(p, Color3.fromRGB(100,100,105), Color3.fromRGB(55,55,60))
    for i=0,7 do
        local ang=i*45
        local rad=math.rad(ang)
        local tx=math.sin(rad)*11
        local ty=-math.cos(rad)*11
        local tooth=Instance.new("Frame",t)
        tooth.Size=UDim2.new(0,5,0,7)
        tooth.AnchorPoint=Vector2.new(0.5,0.5)
        tooth.Position=UDim2.new(0.5,tx,0.5,ty)
        tooth.BackgroundColor3=Color3.new(1,1,1)
        tooth.ZIndex=2; tooth.BorderSizePixel=0; tooth.Rotation=ang
        Instance.new("UICorner",tooth).CornerRadius=UDim.new(0,1)
    end
    wring(t,14,0,0,2.5)
    local ch=Instance.new("Frame",t)
    ch.Size=UDim2.new(0,10,0,10)
    ch.AnchorPoint=Vector2.new(0.5,0.5); ch.Position=UDim2.new(0.5,0,0.5,0)
    ch.BackgroundColor3=Color3.fromRGB(55,55,60)
    ch.ZIndex=3; ch.BorderSizePixel=0
    Instance.new("UICorner",ch).CornerRadius=UDim.new(0.5,0)
    wring(t,7,0,0,2)
end

-- PROFILE - Single person silhouette (larger)
iconBuilders.Profile = function(p)
    local t = tile(p, Color3.fromRGB(0,122,255), Color3.fromRGB(0,64,180))
    wr(t,14,14, 0,-7,100)
    wr(t,22,12, 0, 6, 6)
end

-- COMMAND - Terminal: window + macOS dots + green prompt cursor
iconBuilders.Command = function(p)
    local t = tile(p, Color3.fromRGB(28,28,30), Color3.fromRGB(55,55,60))
    wo(t,26,20, 0, 1,3,2)
    local dots={{255,95,86},{255,189,46},{39,201,63}}
    for i,col in ipairs(dots) do
        local d=Instance.new("Frame",t)
        d.Size=UDim2.new(0,3,0,3)
        d.AnchorPoint=Vector2.new(0.5,0.5)
        d.Position=UDim2.new(0.5,-9+(i-1)*5,0.5,-7)
        d.BackgroundColor3=Color3.fromRGB(col[1],col[2],col[3])
        d.ZIndex=3; d.BorderSizePixel=0
        Instance.new("UICorner",d).CornerRadius=UDim.new(0.5,0)
    end
    local prompt=Instance.new("TextLabel",t)
    prompt.Size=UDim2.new(0,10,0,10)
    prompt.AnchorPoint=Vector2.new(0,0.5)
    prompt.Position=UDim2.new(0.5,-11,0.5,2)
    prompt.BackgroundTransparency=1
    prompt.Text=">"; prompt.TextColor3=Color3.fromRGB(50,220,50)
    prompt.Font=Enum.Font.Code; prompt.TextSize=10; prompt.ZIndex=3
    local cursor=wr(t,2,8,-1,2,1); cursor.BackgroundColor3=Color3.fromRGB(50,220,50)
    task.spawn(function()
        while cursor.Parent do
            cursor.BackgroundTransparency=0; task.wait(0.52)
            cursor.BackgroundTransparency=1; task.wait(0.52)
        end
    end)
end

return iconBuilders
