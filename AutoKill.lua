-- Auto Kill Section for Hood Customs Script
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function Notify(title, text, duration)
    pcall(function()
        game.StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = duration or 3})
    end)
end

local VOID_POSITION = Vector3.new(99999, 500, 99999)

local VoidPlatform = {
    Part = nil,
    Created = false,
}

local function CreateVoidPlatform()
    if VoidPlatform.Created then 
        if VoidPlatform.Part and VoidPlatform.Part.Parent then
            return 
        else
            VoidPlatform.Created = false
        end
    end
    
    local part = Instance.new("Part")
    part.Name = "VoidPlatform"
    part.Size = Vector3.new(100, 5, 100)
    part.Position = VOID_POSITION
    part.Anchored = true
    part.CanCollide = true
    part.Transparency = 0.2
    part.Material = Enum.Material.Neon
    part.Color = Color3.fromRGB(255, 0, 255)
    part.Parent = workspace
    
    local selection = Instance.new("SelectionBox")
    selection.Adornee = part
    selection.Color3 = Color3.fromRGB(255, 0, 255)
    selection.Transparency = 0.3
    selection.Parent = part
    
    VoidPlatform.Part = part
    VoidPlatform.Created = true
end

local function RemoveVoidPlatform()
    if VoidPlatform.Part then
        VoidPlatform.Part:Destroy()
        VoidPlatform.Part = nil
    end
    VoidPlatform.Created = false
end

local AutoKill = {
    Enabled = false,
    Target = nil,
    IsWaiting = false,
    IsKilling = false,
    IsHiding = false,
    VoidPosition = VOID_POSITION,
    LastTeleportTime = 0,
    TeleportCooldown = 0.1,
    CycleActive = false,
    IsReloading = false,
    Method = "Connection Exploit",
    KnifeExpander = {
        Enabled = false,
        Size = 40,
    }
}

local StompState = {
    autostomp = false,
    autostomprunning = false,
    autostompreturn = nil,
    currenttarget = nil,
    IsHiding = false
}

local function CE_GetTargetStatus(player)
    if not player then return "invalid" end
    local char = player.Character
    if not char then return "nochar" end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return "nochar" end
    if hum.Health <= 0 then return "dead" end
    local be = char:FindFirstChild("BodyEffects")
    if be then
        local dead = be:FindFirstChild("Dead")
        if dead and dead.Value == true then return "dead" end
        local ko = be:FindFirstChild("K.O")
        if ko and ko.Value == true then return "downed" end
    end
    return "alive"
end

local function CE_HasValidCharacter(player)
    if not player then return false end
    local char = player.Character
    if not char then return false end
    return char:FindFirstChild("HumanoidRootPart") ~= nil
end

local function CE_TryEquipKnife()
    local backpack = LocalPlayer.Backpack
    for _, tool in ipairs(backpack:GetChildren()) do
        if tool:IsA("Tool") and string.find(string.lower(tool.Name), "knife") then
            local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid:EquipTool(tool)
                return true
            end
        end
    end
    return false
end

local function CE_TryStab()
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") and string.find(string.lower(tool.Name), "knife") then
            pcall(function()
                tool:Activate()
            end)
            return
        end
    end
    CE_TryEquipKnife()
end

local function CE_OwnPart(part)
    if part and part:IsA("BasePart") then
        pcall(function() part:SetNetworkOwner(LocalPlayer) end)
    end
end

local toolName = "[DoubleBarrel]"

local function FastEquipDoubleBarrel()
    local char = LocalPlayer.Character
    if not char then return false end
    
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not backpack then return false end
    
    for _, item in pairs(char:GetChildren()) do
        if item:IsA("Tool") and item.Name == toolName then
            return true
        end
    end
    
    for _, item in pairs(backpack:GetChildren()) do
        if item:IsA("Tool") and item.Name == toolName then
            for _, current in pairs(char:GetChildren()) do
                if current:IsA("Tool") then
                    current.Parent = backpack
                    break
                end
            end
            item.Parent = char
            return true
        end
    end
    return false
end

local function GetWeaponAmmo()
    local char = LocalPlayer.Character
    if not char then return 0 end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return 0 end
    local script = tool:FindFirstChild("Script")
    if script then
        local ammo = script:FindFirstChild("Ammo")
        if ammo and ammo:IsA("IntValue") then
            return ammo.Value
        end
    end
    return -1
end

local function GetChestPart(char)
    if not char then return nil end
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
end

local function IsWallBetween(startPos, endPos, targetChar)
    local direction = (endPos - startPos)
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    local filterList = {}
    if LocalPlayer and LocalPlayer.Character then table.insert(filterList, LocalPlayer.Character) end
    if targetChar then table.insert(filterList, targetChar) end
    raycastParams.FilterDescendantsInstances = filterList
    local result = Workspace:Raycast(startPos, direction, raycastParams)
    return result ~= nil
end

local function HasForceField(char)
    if not char then return false end
    return char:FindFirstChildOfClass("ForceField") ~= nil
end

local function TeleportBehindTarget(target)
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local targetChar = target.Character
    if not targetChar then return end
    local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return end
    
    local behindPos = targetRoot.CFrame * CFrame.new(0, 0, 2)
    root.CFrame = behindPos
    root.Velocity = Vector3.new(0, 0, 0)
end

local function HideCharacter()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    if not VoidPlatform.Created or not VoidPlatform.Part or not VoidPlatform.Part.Parent then
        CreateVoidPlatform()
        task.wait(0.1)
    end
    
    local platformPos = VOID_POSITION + Vector3.new(0, 5, 0)
    root.CFrame = CFrame.new(platformPos)
    root.Velocity = Vector3.new(0, 0, 0)
    root.RotVelocity = Vector3.new(0, 0, 0)
    
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Transparency = 1
        end
    end
    
    AutoKill.IsHiding = true
    StompState.IsHiding = true
end

local function UnhideCharacter()
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Transparency = 0
        end
    end
    
    AutoKill.IsHiding = false
    StompState.IsHiding = false
end

local function StartAutoStomp(target)
    if StompState.autostomprunning then return end
    
    StompState.currenttarget = target
    StompState.autostomp = true
    
    StompState.autostomprunning = true
    task.spawn(function()
        while StompState.autostomp do
            local c = LocalPlayer.Character
            local hrp = c and c:FindFirstChild("HumanoidRootPart")
            local hum = c and c:FindFirstChildWhichIsA("Humanoid")
            if not c or not hrp or not hum then 
                task.wait() 
                continue 
            end

            if not StompState.currenttarget then 
                StompState.currenttarget = target
            end

            local t = StompState.currenttarget
            local tc = t and t.Character
            local b = tc and tc:FindFirstChild("BodyEffects")
            local ko = b and b:FindFirstChild("K.O")
            local dead = b and b:FindFirstChild("Dead")

            if not t or not ko or not ko.Value or (dead and dead.Value) then
                if StompState.autostompreturn then 
                    hrp.CFrame = StompState.autostompreturn 
                end
                StompState.autostompreturn = nil
                StompState.currenttarget = nil
                StompState.autostomp = false
                task.wait()
                break
            end

            local ut = tc:FindFirstChild("UpperTorso")
            if ut then
                if not StompState.autostompreturn then 
                    StompState.autostompreturn = hrp.CFrame 
                end
                hum.Sit = false
                hum.PlatformStand = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                hrp.Velocity = Vector3.zero
                hrp.CFrame = CFrame.new(ut.Position + Vector3.new(0, 3.5, 0))
                RunService.RenderStepped:Wait()
                for _ = 1, 5 do 
                    if getgenv().MainEvent then
                        getgenv().MainEvent:FireServer("Stomp") 
                    end
                end
                HideCharacter()
                hrp.CFrame = StompState.autostompreturn
            end

            task.wait()
        end
        StompState.currenttarget = nil
        StompState.autostompreturn = nil
        StompState.autostomprunning = false
        HideCharacter()
    end)
end

local function StopAutoStomp()
    StompState.autostomp = false
    if StompState.autostompreturn then
        local c = LocalPlayer.Character
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        if hrp then 
            hrp.CFrame = StompState.autostompreturn 
        end
        StompState.autostompreturn = nil
    end
    StompState.currenttarget = nil
    StompState.autostomprunning = false
    HideCharacter()
end

local function IsValidTarget(Player)
    if not Player or Player == LocalPlayer then return false end
    if not Player.Character then return false end
    local Root = Player.Character:FindFirstChild("HumanoidRootPart")
    local Humanoid = Player.Character:FindFirstChildOfClass("Humanoid")
    return Root ~= nil and Humanoid ~= nil and Humanoid.Health > 0
end

local function GetClosestTarget()
    local Closest, MinDist = nil, math.huge
    local MousePos = UserInputService:GetMouseLocation()
    
    for _, Player in ipairs(Players:GetPlayers()) do
        if IsValidTarget(Player) then
            local Root = Player.Character:FindFirstChild("HumanoidRootPart")
            local pos, onScreen = Camera:WorldToViewportPoint(Root.Position)
            if onScreen then
                local screenPos2D = Vector2.new(pos.X, pos.Y)
                local mouseDist = (screenPos2D - Vector2.new(MousePos.X, MousePos.Y)).Magnitude
                if mouseDist < MinDist then
                    MinDist = mouseDist
                    Closest = Player
                end
            end
        end
    end
    return Closest
end

local function pressR()
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.R, false, game)
    task.wait(0.05)
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.R, false, game)
end

local function watchTool(tool)
    local scriptObj = tool:FindFirstChildWhichIsA("LocalScript") or tool:FindFirstChildWhichIsA("Script")
    if not scriptObj then return end

    local ammo = scriptObj:FindFirstChild("Ammo")
    if not ammo or not ammo:IsA("IntValue") then return end

    ammo:GetPropertyChangedSignal("Value"):Connect(function()
        if ammo.Value == 0 then
            AutoKill.IsReloading = true
            HideCharacter()
            pressR()
            
            task.spawn(function()
                while AutoKill.IsReloading do
                    task.wait(0.1)
                    if ammo.Value > 0 then
                        AutoKill.IsReloading = false
                        UnhideCharacter()
                        break
                    end
                end
            end)
        end
    end)

    if ammo.Value == 0 then
        AutoKill.IsReloading = true
        HideCharacter()
        pressR()
        
        task.spawn(function()
            while AutoKill.IsReloading do
                task.wait(0.1)
                if ammo.Value > 0 then
                    AutoKill.IsReloading = false
                    UnhideCharacter()
                    break
                end
            end
        end)
    end
end

getgenv().FH_Fire = function(targetPlayer)
    if not getgenv().ForceHit.Enabled then return false end
    if not targetPlayer or not targetPlayer.Character then return false end
    if AutoKill.IsReloading then return false end
    
    local char = LocalPlayer.Character
    if not char then return false end
    
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return false end
    
    if GetWeaponAmmo() == 0 then return false end
    
    local currentTime = tick()
    if currentTime - getgenv().ForceHit.LastShotTime < getgenv().ForceHit.DefaultCooldown then return false end
    
    local targetChar = targetPlayer.Character
    local humanoid = targetChar:FindFirstChildOfClass("Humanoid")
    
    if getgenv().ForceHit.DeathCheck then
        if not humanoid or humanoid.Health <= 0 then return false end
        local be = targetChar:FindFirstChild("BodyEffects")
        if be and be:FindFirstChild("K.O") and be["K.O"].Value then return false end
    end
    
    local targetPart = targetChar:FindFirstChild(getgenv().ForceHit.HitPart) or GetChestPart(targetChar)
    if not targetPart then return false end
    
    if HasForceField(targetChar) then
        HideCharacter()
        return false
    end
    
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    
    local playerPos = root.Position
    local targetPos = targetPart.Position
    
    if (playerPos - targetPos).Magnitude > getgenv().ForceHit.MaxDistance then return false end
    
    if getgenv().ForceHit.WallCheck then
        if IsWallBetween(playerPos, targetPos, targetChar) then
            return false
        end
    end
    
    if getgenv().ForceHit.PrefireForceField then
        if HasForceField(targetChar) then 
            HideCharacter()
            return false 
        end
    end
    
    local args = {
        [1] = "Shoot",
        [2] = {
            [1] = {
                [1] = {Normal=targetPos,Instance=targetPart,Position=targetPos},
                [2] = {Normal=targetPos,Instance=targetPart,Position=targetPos},
                [3] = {Normal=targetPos,Instance=targetPart,Position=targetPos},
                [4] = {Normal=targetPos,Instance=targetPart,Position=targetPos},
                [5] = {Normal=targetPos,Instance=targetPart,Position=targetPos},
            },
            [2] = {
                [1] = {thePart=targetPart,theOffset=Vector3.new(0,0,0)},
                [2] = {thePart=targetPart,theOffset=Vector3.new(0,0,0)},
                [3] = {thePart=targetPart,theOffset=Vector3.new(0,0,0)},
                [4] = {thePart=targetPart,theOffset=Vector3.new(0,0,0)},
                [5] = {thePart=targetPart,theOffset=Vector3.new(0,0,0)},
            },
            [3] = playerPos,
            [4] = playerPos,
            [5] = Workspace:GetServerTimeNow()
        }
    }
    
    local success, err = pcall(function()
        getgenv().MainEvent:FireServer(unpack(args))
    end)

    if success then
        getgenv().ForceHit.LastShotTime = currentTime
        return true
    end

    return false
end

local function GunMethodKill(target)
    if not target or not target.Character then return end
    
    local status = CE_GetTargetStatus(target)
    local targetChar = target.Character
    
    if HasForceField(targetChar) then
        HideCharacter()
        return
    end
    
    if status == "downed" then
        if not StompState.autostomprunning then
            StartAutoStomp(target)
        end
        if not AutoKill.IsHiding then
            HideCharacter()
        end
        return
    end
    
    if status == "alive" then
        if AutoKill.IsHiding and not AutoKill.IsReloading then
            UnhideCharacter()
            task.wait(0.05)
        end
        
        if StompState.autostomprunning then
            StopAutoStomp()
        end
        
        TeleportBehindTarget(target)
        FastEquipDoubleBarrel()
        
        if not AutoKill.IsReloading then
            task.spawn(function()
                getgenv().FH_Fire(target)
            end)
        end
    end
end

local function ConnectionMethodKill(target)
    if not target or not target.Character then return end
    
    local status = CE_GetTargetStatus(target)
    local targetChar = target.Character
    
    if HasForceField(targetChar) then
        HideCharacter()
        return
    end
    
    if status == "downed" then
        if not StompState.autostomprunning then
            StartAutoStomp(target)
        end
        if not AutoKill.IsHiding then
            HideCharacter()
        end
        return
    end
    
    if status == "alive" then
        if AutoKill.IsHiding and not AutoKill.IsReloading then
            UnhideCharacter()
            task.wait(0.05)
        end
        
        if StompState.autostomprunning then
            StopAutoStomp()
        end
        
        local char = LocalPlayer.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        
        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
        if not targetRoot then return end
        
        CE_OwnPart(root)
        CE_OwnPart(targetRoot)
        pcall(function()
            sethiddenproperty(root, "PhysicsRepRootPart", targetRoot)
            root.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 2)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
        
        CE_TryStab()
    end
end

local function StartAutoKillCycle()
    if AutoKill.CycleActive then return end
    AutoKill.CycleActive = true
    
    task.spawn(function()
        while AutoKill.Enabled and AutoKill.Target do
            if AutoKill.IsReloading then
                if not AutoKill.IsHiding then
                    HideCharacter()
                end
                task.wait(0.1)
                continue
            end
            
            local target = AutoKill.Target
            
            if not IsValidTarget(target) then
                local newTarget = GetClosestTarget()
                if newTarget and newTarget ~= target then
                    AutoKill.Target = newTarget
                    target = newTarget
                elseif not newTarget then
                    task.wait(0.5)
                    continue
                end
            end
            
            if AutoKill.Method == "Connection Exploit" then
                ConnectionMethodKill(target)
            else
                GunMethodKill(target)
            end
            
            task.wait(0.05)
        end
        
        AutoKill.CycleActive = false
        AutoKill.IsWaiting = false
        AutoKill.IsKilling = false
        StopAutoStomp()
        UnhideCharacter()
        RemoveVoidPlatform()
    end)
end

local function ToggleAutoKill()
    AutoKill.Enabled = not AutoKill.Enabled
    
    if AutoKill.Enabled then
        AutoKill.Target = GetClosestTarget()
        if AutoKill.Target then
            CreateVoidPlatform()
            if not AutoKill.CycleActive then
                StartAutoKillCycle()
            end
            Notify("Auto Kill", "Enabled - Target: " .. AutoKill.Target.Name, 2)
        else
            AutoKill.Enabled = false
            Notify("Auto Kill", "No target found!", 2)
        end
    else
        AutoKill.Target = nil
        AutoKill.CycleActive = false
        StopAutoStomp()
        UnhideCharacter()
        RemoveVoidPlatform()
        Notify("Auto Kill", "Disabled", 2)
    end
end

local function SetManualTarget(playerName)
    if not playerName or playerName == "" then
        AutoKill.Target = nil
        if AutoKill.Enabled then
            AutoKill.Target = GetClosestTarget()
            if AutoKill.Target then
                Notify("Auto Kill", "Target set to: " .. AutoKill.Target.Name, 2)
            else
                Notify("Auto Kill", "No target found!", 2)
            end
        end
        return
    end
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Name == playerName then
            AutoKill.Target = plr
            if AutoKill.Enabled then
                if not AutoKill.CycleActive then
                    StartAutoKillCycle()
                end
                Notify("Auto Kill", "Manual target set to: " .. plr.Name, 2)
            end
            return
        end
    end
    Notify("Auto Kill", "Player not found!", 2)
end

CombatAutoKill:AddToggle('AutoKillEnabled', {
    Text = "Auto Kill",
    Default = false,
    Callback = function(Value)
        if Value then
            ToggleAutoKill()
        else
            if AutoKill.Enabled then
                ToggleAutoKill()
            end
        end
    end
})

CombatAutoKill:AddDropdown('AutoKillMethod', {
    Text = "Method",
    Default = "Connection Exploit",
    Values = {"Connection Exploit", "Gun Method"},
    Callback = function(Value)
        AutoKill.Method = Value
        Notify("Auto Kill", "Method set to: " .. Value, 2)
    end
})

CombatAutoKill:AddDropdown('ManualTarget', {
    Text = "Manual Target",
    SpecialType = 'Player',
    AllowNull = true,
    Callback = function(Value)
        SetManualTarget(Value)
    end
})

CombatAutoKill:AddToggle('AutoKillKnifeExpander', {
    Text = "Knife Hitbox Expander",
    Default = false,
    Callback = function(Value)
        AutoKill.KnifeExpander.Enabled = Value
    end
})

CombatAutoKill:AddSlider('AutoKillKnifeSize', {
    Text = "Knife Hitbox Size",
    Min = 5,
    Max = 100,
    Default = 40,
    Rounding = 1,
    Callback = function(Value)
        AutoKill.KnifeExpander.Size = Value
    end
})

RunService.Heartbeat:Connect(function()
    if not AutoKill.KnifeExpander.Enabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local knife = char:FindFirstChild("[Knife]") or LocalPlayer.Backpack:FindFirstChild("[Knife]")
    if not knife then return end
    local handle = knife:FindFirstChild("Handle")
    if not handle then return end
    local hitbox = handle:FindFirstChild("HITBOX_PART")
    if hitbox then
        pcall(function()
            hitbox.Size = Vector3.new(AutoKill.KnifeExpander.Size, AutoKill.KnifeExpander.Size, AutoKill.KnifeExpander.Size)
            hitbox.Transparency = 1
            hitbox.CanCollide = false
        end)
    end
end)

local GunMethodSettings = {
    PartColor = Color3.fromRGB(255, 0, 255),
    PartMaterial = "Neon"
}

CombatAutoKill:AddColorPicker('GunMethodPartColor', {
    Title = "Part Color (Gun Method)",
    Default = Color3.fromRGB(255, 0, 255),
    Callback = function(Value)
        GunMethodSettings.PartColor = Value
    end
})

CombatAutoKill:AddDropdown('GunMethodPartMaterial', {
    Text = "Part Material (Gun Method)",
    Values = {"Neon", "ForceField", "Glass", "SmoothPlastic", "Metal"},
    Default = "Neon",
    Callback = function(Value)
        GunMethodSettings.PartMaterial = Value
    end
})

local GunMethodPart = Instance.new("Part")
GunMethodPart.Name = "GunMethodPart"
GunMethodPart.Size = Vector3.new(1, 1, 1)
GunMethodPart.Anchored = true
GunMethodPart.CanCollide = false
GunMethodPart.Transparency = 0.3
GunMethodPart.Material = Enum.Material.Neon
GunMethodPart.Color = GunMethodSettings.PartColor
GunMethodPart.Parent = workspace

local function UpdateGunMethodPart()
    GunMethodPart.Material = Enum.Material[GunMethodSettings.PartMaterial]
    GunMethodPart.Color = GunMethodSettings.PartColor
end

RunService.Heartbeat:Connect(function()
    if not AutoKill.Enabled then
        GunMethodPart.Transparency = 1
        return
    end
    
    if AutoKill.Method == "Gun Method" and AutoKill.Target and AutoKill.Target.Character then
        local targetRoot = AutoKill.Target.Character:FindFirstChild("HumanoidRootPart")
        if targetRoot then
            GunMethodPart.Transparency = 0.3
            GunMethodPart.CFrame = targetRoot.CFrame * CFrame.new(0, 2, 0)
            UpdateGunMethodPart()
        end
    else
        GunMethodPart.Transparency = 1
    end
end)

local function onCharacter(character)
    character.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            watchTool(child)
        end
    end)

    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") then
            watchTool(child)
        end
    end
end

if LocalPlayer.Character then
    onCharacter(LocalPlayer.Character)
end

LocalPlayer.CharacterAdded:Connect(onCharacter)

getgenv().ForceHit.Enabled = true
