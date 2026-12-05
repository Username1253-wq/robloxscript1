local CONFIG = {
    speed = 50,
    flyspeed = 60,
    espColor = Color3.new(0, 1, 0), -- Fixed Color2 to Color3
    enabled = {
        speed = false,
        fly = false,
        esp = false
    } 
}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService") -- Added service
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local RootPart = Character:WaitForChild("HumanoidRootPart")
local Humanoid = Character:WaitForChild("Humanoid")

-- Utility: Get Root Part (handles respawns)
local function GetRoot()
    if LocalPlayer.Character then
        return LocalPlayer.Character:WaitForChild("HumanoidRootPart")
    end
    return nil
end

-- Utility: Get Humanoid (fixed typo LocalPLayer)
local function GetHumanoid()
    if LocalPlayer.Character then
        return LocalPlayer.Character:WaitForChild("Humanoid")
    end
    return nil
end

-- Handle Character Changes
LocalPlayer.CharacterAdded:Connect(function(newChar)
    Character = newChar
    RootPart = Character:WaitForChild("HumanoidRootPart")
    Humanoid = Character:WaitForChild("Humanoid")
    
    -- Re-apply settings if they were enabled
    if CONFIG.enabled.speed then
        SetSpeed(true)
    end
    if CONFIG.enabled.fly then
        -- Restart fly loop if it was active
        ToggleFly() -- This will toggle it off, so we need a better approach
        -- For simplicity, we'll just let the user re-toggle fly after respawn
    end
end)

-- 1. Speed Modifier
local function SetSpeed(active)
    CONFIG.enabled.speed = active
    if active then
        Humanoid.WalkSpeed = CONFIG.speed
        Humanoid.JumpPower = 50
    else
        Humanoid.WalkSpeed = 16 -- Default
        Humanoid.JumpPower = 50 -- Default
    end
end

-- 2. Fly Mode
local flyThread = nil
local function ToggleFly()
    CONFIG.enabled.fly = not CONFIG.enabled.fly
    if CONFIG.enabled.fly then
        Humanoid.WalkSpeed = 0
        Humanoid.JumpPower = 0
        
        -- Remove existing BodyVelocity if present
        local existingBV = RootPart:FindFirstChild("CheatFly")
        if existingBV then existingBV:Destroy() end
        
        local bodyVelocity = Instance.new("BodyVelocity")
        bodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        bodyVelocity.Name = "CheatFly"
        bodyVelocity.Parent = RootPart
        
        -- Update loop for fly
        flyThread = task.spawn(function()
            while CONFIG.enabled.fly do
                local camera = workspace.CurrentCamera
                local lookVec = camera.CFrame.LookVector * CONFIG.flyspeed
                local rightVec = camera.CFrame.RightVector * CONFIG.flyspeed
                
                local v = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then v += lookVec end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then v -= lookVec end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then v += rightVec end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then v -= rightVec end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.y * CONFIG.flyspeed end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then v -= Vector3.y * CONFIG.flyspeed end

                bodyVelocity.Velocity = v
                task.wait()
            end
            -- Clean up when fly is disabled
            if bodyVelocity and bodyVelocity.Parent then
                bodyVelocity:Destroy()
            end
        end)
    else
        -- Stop the fly loop by setting enabled to false, loop will exit
        -- and clean up BodyVelocity
        CONFIG.enabled.fly = false
        Humanoid.WalkSpeed = 16
        Humanoid.JumpPower = 50
    end
end

-- 3. ESP (Highlight Players)
local espHighlight = nil
local function ToggleESP()
    CONFIG.enabled.esp = not CONFIG.enabled.esp
    if CONFIG.enabled.esp then
        if not espHighlight then
            espHighlight = Instance.new("Highlight")
            espHighlight.Name = "CheatESP"
            espHighlight.FillColor = CONFIG.espColor
            espHighlight.OutlineColor = CONFIG.espColor
            espHighlight.FillTransparency = 0.7
            espHighlight.Parent = LocalPlayer
        end
        
        -- Apply to all players
        local playersToHighlight = {}
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                table.insert(playersToHighlight, plr)
            end
        end
        espHighlight.Players = playersToHighlight
        
        -- Handle new players
        Players.PlayerAdded:Connect(function(plr)
            plr.CharacterAdded:Connect(function(char)
                task.wait(1)
                if plr ~= LocalPlayer then
                    table.insert(espHighlight.Players, plr)
                end
            end)
        end)
        
        -- Handle players leaving
        Players.PlayerRemoving:Connect(function(plr)
            if table.find(espHighlight.Players, plr) then
                table.remove(espHighlight.Players, table.find(espHighlight.Players, plr))
            end
        end)
    else
        if espHighlight then
            espHighlight:Destroy()
            espHighlight = nil
        end
    end
end

-- Print Menu Instructions
print("[Cheat Script Loaded]")
print("Commands:")
print("  speed(true/false) - Toggle Speed")
print("  fly() - Toggle Fly")
print("  esp() - Toggle ESP")

-- Expose commands to global scope (optional, for console use)
_G.speed = SetSpeed
_G.fly = ToggleFly
_G.esp = ToggleESP
