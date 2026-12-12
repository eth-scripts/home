-- signal lost autoplay bot blah blah blah
-- discord: theresnothingafter 
-- request any features there

local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "SignalLostAutoplay"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 2147483647
gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.fromOffset(260, 96)
root.Position = UDim2.new(0, 20, 0, 120)
root.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
root.BackgroundTransparency = 0.05
root.BorderSizePixel = 0
root.Active = false
root.Parent = gui

local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 14)
rootCorner.Parent = root

local rootStroke = Instance.new("UIStroke")
rootStroke.Thickness = 1.5
rootStroke.Color = Color3.fromRGB(70, 80, 100)
rootStroke.Transparency = 0.25
rootStroke.Parent = root

local dragHandle = Instance.new("TextButton")
dragHandle.Name = "DragHandle"
dragHandle.Size = UDim2.new(1, 0, 0, 8)
dragHandle.Position = UDim2.new(0, 0, 0, 0)
dragHandle.BackgroundTransparency = 1
dragHandle.Text = ""
dragHandle.AutoButtonColor = false
dragHandle.Parent = root

local btn = Instance.new("TextButton")
btn.Name = "Toggle"
btn.AnchorPoint = Vector2.new(0.5, 0)
btn.Position = UDim2.new(0.5, 0, 0, 10)
btn.Size = UDim2.new(1, -20, 0, 34)
btn.BackgroundColor3 = Color3.fromRGB(40, 44, 56)
btn.BackgroundTransparency = 0
btn.BorderSizePixel = 0
btn.AutoButtonColor = false
btn.Text = "Signal Lost Autoplay: OFF"
btn.TextColor3 = Color3.fromRGB(200, 205, 215)
btn.TextSize = 14
btn.Font = Enum.Font.GothamBold
btn.Parent = root

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 10)
btnCorner.Parent = btn

local btnStroke = Instance.new("UIStroke")
btnStroke.Thickness = 1.5
btnStroke.Color = Color3.fromRGB(70, 80, 100)
btnStroke.Transparency = 0.3
btnStroke.Parent = btn

local credit = Instance.new("TextLabel")
credit.Name = "Credit"
credit.AnchorPoint = Vector2.new(0.5, 0)
credit.Position = UDim2.new(0.5, 0, 0, 50)
credit.Size = UDim2.new(1, -20, 0, 16)
credit.BackgroundTransparency = 1
credit.Text = "discord: theresnothingafter"
credit.TextColor3 = Color3.fromRGB(130, 138, 152)
credit.TextSize = 12
credit.Font = Enum.Font.Gotham
credit.Parent = root

local footer = Instance.new("TextLabel")
footer.Name = "Footer"
footer.AnchorPoint = Vector2.new(0.5, 0)
footer.Position = UDim2.new(0.5, 0, 0, 68)
footer.Size = UDim2.new(1, -20, 0, 14)
footer.BackgroundTransparency = 1
footer.Text = "last updated: 12/12/2026"
footer.TextColor3 = Color3.fromRGB(100, 108, 122)
footer.TextSize = 10
footer.Font = Enum.Font.Gotham
footer.Parent = root

do
    local dragging, dragStart, startPos
    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, root.Position
        end
    end)
    dragHandle.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            root.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

local function safeGet(t, k)
    local ok, v = pcall(function() return t[k] end)
    if ok then return v end
    return nil
end

local runner = nil
for _, obj in next, getgc(true) do
    if type(obj) == "table" then
        local id = safeGet(obj, "id")
        if id == "runner" then
            local step, press, duck, rootObj =
                safeGet(obj, "step"), safeGet(obj, "press"),
                safeGet(obj, "duck"), safeGet(obj, "root")
            if type(step) == "function" and type(press) == "function"
                and type(duck) == "function" and rootObj ~= nil then
                runner = obj
                break
            end
        end
    end
end

if not runner then return end

local function upval(i) return getupvalues(runner.step)[i] end
local function readState() return upval(9)  end
local function readSpeed() return upval(10) end
local function readDuck()  return upval(13) end
local function readY()     return upval(14) end

do
    local s = readState()
    if type(s) ~= "string" or (s ~= "idle" and s ~= "run" and s ~= "over" and s ~= "paused") then
        return
    end
    local spd = readSpeed()
    if type(spd) ~= "number" or spd < 100 or spd > 320 then
        return
    end
end

local cacti, birds
for i = 1, #getupvalues(runner.step) do
    local v = upval(i)
    if type(v) == "table" then
        local n = 0
        for _ in next, v do n = n + 1 end
        if n == 6 or n == 2 then
            local f = v[1]
            if type(f) == "table"
                and type(safeGet(f, "active")) == "boolean"
                and type(safeGet(f, "x")) == "number"
                and type(safeGet(f, "w")) == "number"
                and type(safeGet(f, "h")) == "number"
                and safeGet(f, "o") ~= nil then
                if n == 6 then cacti = v else birds = v end
            end
        end
    end
end

if not cacti or not birds then return end

local PLAYER_X_NEAR, PLAYER_X_FAR = 47, 37
local botEnabled = false
local lastRetry  = 0

local function nearestThreat()
    local y = readY()
    local best, bestGap = nil, math.huge
    for _, o in next, cacti do
        if o.active then
            local gap = o.x - PLAYER_X_NEAR
            if gap > -6 and gap < bestGap and y < o.h - 2 then
                best, bestGap = {kind="cactus", o=o, gap=gap, h=o.h}, gap
            end
        end
    end
    for _, o in next, birds do
        if o.active then
            local gap = o.x - PLAYER_X_NEAR
            if gap > -6 and gap < bestGap then
                best, bestGap = {kind="bird", o=o, gap=gap, h=o.h, top=o.y + o.h}, gap
            end
        end
    end
    return best
end

local function decide()
    local state = readState()
    if state == "over" then
        if tick() - lastRetry > 0.55 then
            runner.press()
            lastRetry = tick()
        end
        return
    end
    if state ~= "run" then return end

    local y   = readY()
    local spd = readSpeed()
    local grounded = y <= 0.01
    local threat = nearestThreat()

    if not threat then
        if readDuck() then runner.duck(false) end
        return
    end

    local ttc = threat.gap / math.max(spd, 1)

    if threat.kind == "cactus" then
        if grounded and threat.gap > 0 and ttc <= 0.20 then
            runner.press()
        end
    else
        if threat.top <= 13 then
            if grounded and threat.gap > 0 and ttc <= 0.20 then
                runner.press()
            end
        else
            if not readDuck() then runner.duck(true) end
            if threat.o.x + threat.o.w < PLAYER_X_FAR - 2 then
                runner.duck(false)
            end
        end
    end
end

local COL_OFF_BG, COL_OFF_TXT = Color3.fromRGB(40, 44, 56), Color3.fromRGB(200, 205, 215)
local COL_ON_BG,  COL_ON_TXT  = Color3.fromRGB(30, 130, 80),  Color3.fromRGB(225, 255, 235)

local function applyVisuals()
    if botEnabled then
        btn.Text = "Signal Lost Autoplay: ON"
        btn.BackgroundColor3 = COL_ON_BG
        btn.TextColor3 = COL_ON_TXT
        btnStroke.Color = Color3.fromRGB(90, 220, 150)
        btnStroke.Transparency = 0.1
    else
        btn.Text = "Signal Lost Autoplay: OFF"
        btn.BackgroundColor3 = COL_OFF_BG
        btn.TextColor3 = COL_OFF_TXT
        btnStroke.Color = Color3.fromRGB(70, 80, 100)
        btnStroke.Transparency = 0.3
    end
end

applyVisuals()

btn.MouseButton1Click:Connect(function()
    botEnabled = not botEnabled
    if not botEnabled and readDuck() then
        runner.duck(false)
    end
    applyVisuals()
end)

RunService.Heartbeat:Connect(function()
    if not botEnabled then return end
    pcall(decide)
end)
