local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LP = Players.LocalPlayer

local IdleRejoin
do
    local ok, nameroll = pcall(function() return RS:WaitForChild("Nameroll", 10) end)
    if ok and nameroll then
        local remotes = nameroll:FindFirstChild("Remotes")
        if remotes then
            IdleRejoin = remotes:FindFirstChild("IdleRejoin")
        end
    end
end

if IdleRejoin then
    local hooked = false
    local ok1 = pcall(function()
        local oldFire
        oldFire = hookfunction(IdleRejoin.FireServer, function(self, ...)
            if rawequal(self, IdleRejoin) then
                return
            end
            return oldFire(self, ...)
        end)
        hooked = true
    end)

    if not hooked then
        local ok2 = pcall(function()
            local mt = getrawmetatable(game)
            local oldIndex = mt.__index
            setreadonly(mt, false)
            mt.__index = newcclosure(function(self, key)
                if rawequal(self, IdleRejoin) and key == "FireServer" then
                    return function() end
                end
                return oldIndex(self, key)
            end)
            setreadonly(mt, true)
        end)
        hooked = ok2
    end
end

do
    local ps = LP:FindFirstChild("PlayerScripts")
    if ps then
        local guard = ps:FindFirstChild("IdleGuard")
        if guard then
            pcall(function() guard:Destroy() end)
        end
    end
    if getconnections then
        local ok, conns = pcall(function() return getconnections(IdleRejoin and IdleRejoin.OnClientEvent or nil) end)
        if ok and conns then
            for _, c in ipairs(conns) do
                pcall(function()
                    if c.Disable then c:Disable() end
                end)
            end
        end
    end
end

do
    local connections = {}
    local ok, conns = pcall(function()
        return getconnections(RunService.Heartbeat)
    end)
    if ok and conns and debug and debug.info then
        for _, c in ipairs(conns) do
            local ok2, src = pcall(function() return debug.info(c.Function, "s") end)
            if ok2 and src and tostring(src):find("IdleGuard") then
                pcall(function() c:Disconnect() end)
            end
        end
    end
end

task.spawn(function()
    while true do
        task.wait(60)
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(5, workspace.CurrentCamera.ViewportSize.Y - 5))
        end)
        pcall(function()
            if VirtualInputManager then
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.W, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.W, false, game)
            end
        end)
    end
end)

task.spawn(function()
    while true do
        task.wait(45)
        pcall(function()
            local char = LP.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hrp or not hum or hum.Health <= 0 then return end
            local orig = hrp.CFrame
            hrp.CFrame = orig * CFrame.new(0, 0.05, 0)
            RunService.Heartbeat:Wait()
            hrp.CFrame = orig
        end)
    end
end)

if LP.Idled then
    LP.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end)
end
