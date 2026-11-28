repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer
task.wait(0.5)

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local VirtualUser       = game:GetService("VirtualUser")
local HttpService       = game:GetService("HttpService")
local TeleportService   = game:GetService("TeleportService")
local Lighting          = game:GetService("Lighting")

local plr = Players.LocalPlayer
local Char, Humanoid, HRP

local function RefreshChar(c)
    if not c then return end
    Char = c
    Humanoid = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 8)
    HRP = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 8)
end
if plr.Character then RefreshChar(plr.Character) end
plr.CharacterAdded:Connect(RefreshChar)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
if not Remotes then warn("[BF] Remotes nil") return end

local Enemies = workspace:WaitForChild("Enemies", 15)
local Modules = ReplicatedStorage:WaitForChild("Modules", 15)
local NetFolder = Modules and Modules:WaitForChild("Net", 10)
local RERegAtk = NetFolder and NetFolder:FindFirstChild("RE/RegisterAttack")
local RERegHit = NetFolder and NetFolder:FindFirstChild("RE/RegisterHit")
local NetSeed  = NetFolder and NetFolder:FindFirstChild("seed")

local xorRemote, xorAttr
task.spawn(function()
    for _, fname in ipairs({"Util","Common","Remotes","Assets","FX"}) do
        local f = ReplicatedStorage:FindFirstChild(fname)
        if f then
            for _, c in ipairs(f:GetChildren()) do
                if c:IsA("RemoteEvent") and c:GetAttribute("Id") then
                    xorRemote = c
                    xorAttr = c:GetAttribute("Id")
                end
            end
        end
    end
end)

local combatFlag = false
local SendHitsToServer = nil
pcall(function()
    if Modules and Modules:FindFirstChild("Flags") then
        combatFlag = require(Modules.Flags).COMBAT_REMOTE_THREAD or false
    end
end)
if getsenv then
    task.spawn(function()
        local ps = plr:WaitForChild("PlayerScripts", 10)
        local ls = ps and ps:FindFirstChildOfClass("LocalScript")
        if ls then
            local ok, env = pcall(getsenv, ls)
            if ok and env and env._G then SendHitsToServer = env._G.SendHitsToServer end
        end
    end)
end

local sea1 = game.PlaceId == 2753915549 or game.PlaceId == 85211729168715
local sea2 = game.PlaceId == 4442272183 or game.PlaceId == 79091703265657
local sea3 = game.PlaceId == 7449423635 or game.PlaceId == 100117331123089
local CurrentSea = sea1 and 1 or sea2 and 2 or sea3 and 3 or 1

pcall(function() Remotes.CommF_:InvokeServer("SetTeam", "Pirates") end)
pcall(function()
    local util = ReplicatedStorage:FindFirstChild("Util")
    if util and util:FindFirstChild("CameraShaker") then
        require(util.CameraShaker):Stop()
    end
end)

_G.Seriality = false
_G.Level = false
_G.AutoFarmNear = false
_G.FarmBoss = false
_G.BringMob = true
_G.SelectWeapon = "Melee"
_G.FarmDistance = 25
_G.AutoFarmChest = false
_G.AutoStats = false
_G.AutoSnipeFruit = false
_G.ESP_Players = false
_G.ESP_Mobs = false
_G.ESP_Chests = false
_G.ESP_Fruits = false
_G.AntiAFK = true
_G.InfiniteJump = false
_G.FPSBoost = false
_G.StatsMap = {Melee=true, Defense=true, Sword=false, Gun=false, ["Demon Fruit"]=false}
_G.StatChunk = 3
_G.FindBoss = "The Gorilla King"
_G.AutoBuso = true
_G.KillAuraPlayers = false
_G.WasOnFarm = false

getgenv().TweenSpeedNear = 180
getgenv().TweenSpeedFar = 150
getgenv().OnFarm = false

local Mon, LevelQuest, NameQuest, NameMon
local CFrameQuest, CFrameMon
local PosMon = nil
local _B = true
local shouldTween = false

local function AnyFarmActive()
    return _G.Level or _G.AutoFarmNear or _G.FarmBoss or _G.AutoFarmChest or _G.AutoSnipeFruit
end

local function GetLevel()
    local d = plr:FindFirstChild("Data")
    local lv = d and d:FindFirstChild("Level")
    return (lv and lv.Value) or 1
end

task.spawn(function()
    while task.wait() do
        pcall(function()
            shouldTween = AnyFarmActive()
            if HRP then
                if shouldTween then
                    if not HRP:FindFirstChild("BodyClip") then
                        local bv = Instance.new("BodyVelocity")
                        bv.Name = "BodyClip"
                        bv.MaxForce = Vector3.new(100000,100000,100000)
                        bv.Velocity = Vector3.zero
                        bv.Parent = HRP
                    end
                else
                    local bc = HRP:FindFirstChild("BodyClip")
                    if bc then bc:Destroy() end
                end
            end
        end)
    end
end)

-- Part tween Banana-style
local Part = Instance.new("Part")
Part.Size = Vector3.new(1,1,1)
Part.Name = "Rip_Indra"
Part.Anchored = true
Part.CanCollide = false
Part.CanTouch = false
Part.Transparency = 1
Part.Parent = workspace
do
    for _, p in ipairs(workspace:GetChildren()) do
        if p.Name == "Rip_Indra" and p \~= Part then p:Destroy() end
    end
end

task.spawn(function()
    while task.wait() do
        if Part and Part.Parent == workspace and shouldTween then
            getgenv().OnFarm = true
        else
            getgenv().OnFarm = false
        end
    end
end)

task.spawn(function()
    while task.wait() do
        if plr.Character and plr.Character.PrimaryPart then
            Part.CFrame = plr.Character.PrimaryPart.CFrame
            break
        end
    end
    while task.wait() do
        pcall(function()
            if getgenv().OnFarm then
                _G.WasOnFarm = true
                if Part and Part.Parent == workspace and plr.Character and plr.Character.PrimaryPart then
                    local pp = plr.Character.PrimaryPart
                    if (pp.Position - Part.Position).Magnitude <= 200 then
                        pp.CFrame = CFrame.new(Part.Position)
                    else
                        Part.CFrame = pp.CFrame
                    end
                end
                if plr.Character then
                    for _, child in pairs(plr.Character:GetChildren()) do
                        if child:IsA("BasePart") then child.CanCollide = false end
                    end
                end
            elseif _G.WasOnFarm then
                _G.WasOnFarm = false
                if plr.Character then
                    for _, child in pairs(plr.Character:GetChildren()) do
                        if child:IsA("BasePart") then child.CanCollide = true end
                    end
                end
            end
        end)
    end
end)

_tp = function(p53)
    local cFrame3
    if typeof(p53) == "Vector3" then
        cFrame3 = CFrame.new(p53)
    elseif typeof(p53) == "CFrame" then
        cFrame3 = p53
    elseif p53 and typeof(p53) == "Instance" and p53.CFrame then
        cFrame3 = p53.CFrame
    end
    if not cFrame3 then return end
    if not plr.Character or not plr.Character:FindFirstChild("HumanoidRootPart") then return end

    local HumanoidRootPart = plr.Character.HumanoidRootPart
    getgenv().OnFarm = false

    local Magnitude = (cFrame3.Position - HumanoidRootPart.Position).Magnitude
    if Magnitude < 1 then Magnitude = 1 end
    local spd = Magnitude <= 15 and (getgenv().TweenSpeedNear or 180) or (getgenv().TweenSpeedFar or 150)
    local tween = TweenService:Create(Part, TweenInfo.new(Magnitude / spd, Enum.EasingStyle.Linear), {
        CFrame = CFrame.new(cFrame3.Position)
    })

    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    if hum and hum.Sit then
        Part.CFrame = CFrame.new(Part.Position.X, cFrame3.Y, Part.Position.Z)
    end

    tween:Play()
    task.spawn(function()
        while tween.PlaybackState == Enum.PlaybackState.Playing do
            if shouldTween then
                task.wait(0.1)
            else
                tween:Cancel()
                break
            end
        end
        getgenv().OnFarm = true
    end)
    return tween
end

notween = function(p56)
    if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") and typeof(p56) == "CFrame" then
        plr.Character.HumanoidRootPart.CFrame = p56
    end
end

local function EquipWeapon(tip)
    tip = tip or _G.SelectWeapon
    if not Char or not Humanoid then return end
    local cur = Char:FindFirstChildOfClass("Tool")
    if cur and cur.ToolTip == tip then return end
    for _, t in ipairs(plr.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == tip then
            Humanoid:EquipTool(t)
            return
        end
    end
end

local function isNetOwner(part)
    if isnetworkowner then return isnetworkowner(part) end
    return part.ReceiveAge == 0 and not part.Anchored
end

BringEnemy = function(mainMob)
    if not _B or not PosMon then return end
    pcall(function()
        if sethiddenproperty then sethiddenproperty(plr, "SimulationRadius", math.huge) end
        local pivot = PosMon
        local mainName = mainMob and mainMob.Name or nil
        for _, child in ipairs(Enemies:GetChildren()) do
            if not mainName or child.Name == mainName then
                local hum = child:FindFirstChildOfClass("Humanoid")
                local hrp = child:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and (hrp.Position - pivot).Magnitude <= 3000 then
                    if not hrp:FindFirstChild("BodyVelocity") then
                        local bv = Instance.new("BodyVelocity")
                        bv.Name = "BodyVelocity"
                        bv.MaxForce = Vector3.new(1e9,1e9,1e9)
                        bv.Velocity = Vector3.zero
                        bv.Parent = hrp
                    end
                    if isNetOwner(hrp) then hrp.CFrame = CFrame.new(pivot) end
                    hrp.CanCollide = false
                    hum.WalkSpeed = 0
                    hum.JumpPower = 0
                end
            end
        end
    end)
end

local function Kill(mob, flag)
    if not mob or not flag then return end
    local mhrp = mob:FindFirstChild("HumanoidRootPart")
    if not mhrp then return end
    if not mob:GetAttribute("Locked") then
        mob:SetAttribute("Locked", mhrp.CFrame)
    end
    local locked = mob:GetAttribute("Locked")
    PosMon = (typeof(locked) == "CFrame") and locked.Position or mhrp.Position
    BringEnemy(mob)
    EquipWeapon(_G.SelectWeapon)
    local tool = Char and Char:FindFirstChildOfClass("Tool")
    local toolTip = tool and tool.ToolTip or ""
    if toolTip == "Blox Fruit" then
        _tp(mhrp.CFrame * CFrame.new(0, 30, 0))
    else
        _tp(mhrp.CFrame * CFrame.new(0, _G.FarmDistance or 25, 0))
    end
end

local function GetNearbyTargets(radius)
    if not Char then return {} end
    local pos = Char:GetPivot().Position
    local targets = {}
    for _, child in ipairs(Enemies:GetChildren()) do
        local hum = child:FindFirstChild("Humanoid")
        local hrp = child:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 and not child:GetAttribute("IsBoat")
           and (hrp.Position - pos).Magnitude <= (radius or 60) then
            table.insert(targets, child)
        end
    end
    return targets
end

local function GetTargetParts(targets)
    local parts, mainPt = {}, nil
    local limbs = {"RightLowerArm","RightUpperArm","LeftLowerArm","LeftUpperArm","RightHand","LeftHand"}
    for _, mob in ipairs(targets) do
        local part = mob:FindFirstChild(limbs[math.random(#limbs)]) or mob:FindFirstChild("Head") or mob.PrimaryPart
        if part then
            table.insert(parts, {mob, part})
            if not mainPt then mainPt = part end
        end
    end
    return parts, mainPt
end

local function ExecuteFastAttack()
    if not RERegAtk or not RERegHit then return end
    if not Char or not Char:FindFirstChildOfClass("Tool") then return end
    local targets = GetNearbyTargets(60)
    if #targets == 0 then return end
    local parts, mainPt = GetTargetParts(targets)
    if not mainPt then return end
    pcall(function() RERegAtk:FireServer(2e-9) end)
    pcall(function()
        if combatFlag and SendHitsToServer then
            SendHitsToServer(mainPt, parts)
        else
            RERegHit:FireServer(mainPt, parts)
        end
    end)
end

task.spawn(function()
    while task.wait(0.03) do
        if _G.Seriality then pcall(ExecuteFastAttack) end
    end
end)

RunService.Heartbeat:Connect(function()
    pcall(function()
        if not _G.Seriality then return end
        local tool = Char and Char:FindFirstChildOfClass("Tool")
        if tool and tool.ToolTip == "Blox Fruit" then
            local lcr = tool:FindFirstChild("LeftClickRemote")
            if lcr then
                lcr:FireServer(Vector3.new(0.01, -500, 0.01), 1, true)
                lcr:FireServer(false)
            end
        end
    end)
end)

local function HasQuestVisible()
    local ok, vis = pcall(function() return plr.PlayerGui.Main.Quest.Visible end)
    return ok and vis == true
end

local function GetQuestTitle()
    local ok, t = pcall(function()
        return plr.PlayerGui.Main.Quest.Container.QuestTitle.Title.Text
    end)
    return (ok and t) and tostring(t) or ""
end

local function HasCorrectQuest(name)
    if not name or not HasQuestVisible() then return false end
    local t = GetQuestTitle()
    return t \~= "" and string.find(string.lower(t), string.lower(name), 1, true) \~= nil
end

local function StartQuestWait(qname, qdata, mobName)
    if HasCorrectQuest(mobName) then return true end
    pcall(function() Remotes.CommF_:InvokeServer("StartQuest", qname, qdata) end)
    local t0 = os.clock()
    while os.clock() - t0 < 3 do
        if HasCorrectQuest(mobName) then return true end
        task.wait(0.2)
    end
    return HasCorrectQuest(mobName)
end

local function CheckQuest()
    local lv = GetLevel()
    if sea1 then
        if lv <= 9 then Mon,LevelQuest,NameQuest,NameMon="Bandit",1,"BanditQuest1","Bandit"; CFrameQuest=CFrame.new(1059.37,15.45,1550.42); CFrameMon=CFrame.new(1045.96,27,1560.82)
        elseif lv <= 14 then Mon,LevelQuest,NameQuest,NameMon="Monkey",1,"JungleQuest","Monkey"; CFrameQuest=CFrame.new(-1598.09,35.55,153.38); CFrameMon=CFrame.new(-1448.52,67.85,11.47)
        elseif lv <= 29 then Mon,LevelQuest,NameQuest,NameMon="Gorilla",2,"JungleQuest","Gorilla"; CFrameQuest=CFrame.new(-1598.09,35.55,153.38); CFrameMon=CFrame.new(-1129.88,40.46,-525.42)
        elseif lv <= 39 then Mon,LevelQuest,NameQuest,NameMon="Pirate",1,"BuggyQuest1","Pirate"; CFrameQuest=CFrame.new(-1141.07,4.1,3831.55); CFrameMon=CFrame.new(-1103.51,13.75,3896.09)
        elseif lv <= 59 then Mon,LevelQuest,NameQuest,NameMon="Brute",2,"BuggyQuest1","Brute"; CFrameQuest=CFrame.new(-1141.07,4.1,3831.55); CFrameMon=CFrame.new(-1140.08,14.81,4322.92)
        elseif lv <= 74 then Mon,LevelQuest,NameQuest,NameMon="Desert Bandit",1,"DesertQuest","Desert Bandit"; CFrameQuest=CFrame.new(894.49,5.14,4392.43); CFrameMon=CFrame.new(924.8,6.45,4481.59)
        elseif lv <= 89 then Mon,LevelQuest,NameQuest,NameMon="Desert Officer",2,"DesertQuest","Desert Officer"; CFrameQuest=CFrame.new(894.49,5.14,4392.43); CFrameMon=CFrame.new(1608.28,8.61,4371.01)
        elseif lv <= 99 then Mon,LevelQuest,NameQuest,NameMon="Snow Bandit",1,"SnowQuest","Snow Bandit"; CFrameQuest=CFrame.new(1389.74,88.15,-1298.91); CFrameMon=CFrame.new(1354.35,87.27,-1393.95)
        elseif lv <= 119 then Mon,LevelQuest,NameQuest,NameMon="Snowman",2,"SnowQuest","Snowman"; CFrameQuest=CFrame.new(1389.74,88.15,-1298.91); CFrameMon=CFrame.new(1201.64,144.58,-1550.07)
        elseif lv <= 149 then Mon,LevelQuest,NameQuest,NameMon="Chief Petty Officer",1,"MarineQuest2","Chief Petty Officer"; CFrameQuest=CFrame.new(-5039.59,27.35,4324.68); CFrameMon=CFrame.new(-4881.23,22.65,4273.75)
        else Mon,LevelQuest,NameQuest,NameMon="Sky Bandit",1,"SkyQuest","Sky Bandit"; CFrameQuest=CFrame.new(-4839.53,716.37,-2619.44); CFrameMon=CFrame.new(-4953.21,295.74,-2899.23)
        end
    elseif sea2 then
        if lv <= 724 then Mon,LevelQuest,NameQuest,NameMon="Raider",1,"Area1Quest","Raider"; CFrameQuest=CFrame.new(-429.54,71.77,1836.18); CFrameMon=CFrame.new(-728.33,52.78,2345.77)
        elseif lv <= 774 then Mon,LevelQuest,NameQuest,NameMon="Mercenary",2,"Area1Quest","Mercenary"; CFrameQuest=CFrame.new(-429.54,71.77,1836.18); CFrameMon=CFrame.new(-1004.32,80.16,1424.62)
        else Mon,LevelQuest,NameQuest,NameMon="Swan Pirate",1,"Area2Quest","Swan Pirate"; CFrameQuest=CFrame.new(638.44,71.77,918.28); CFrameMon=CFrame.new(1068.66,137.61,1322.11)
        end
    else
        Mon,LevelQuest,NameQuest,NameMon="Pirate Millionaire",1,"PiratePortQuest","Pirate Millionaire"; CFrameQuest=CFrame.new(-450,84,5660); CFrameMon=CFrame.new(-712.83,98.58,5711.95)
    end
end

task.spawn(function()
    while task.wait(0.1) do
        if _G.Level then
            pcall(function()
                if not HRP then return end
                CheckQuest()
                if not NameMon or not CFrameQuest then return end
                if HasQuestVisible() and not HasCorrectQuest(NameMon) then
                    _G.Seriality = false
                    Remotes.CommF_:InvokeServer("AbandonQuest")
                    task.wait(0.2)
                    return
                end
                if not HasCorrectQuest(NameMon) then
                    _G.Seriality = false
                    local d = (HRP.Position - CFrameQuest.Position).Magnitude
                    if d > 15 then
                        _tp(CFrameQuest)
                    else
                        StartQuestWait(NameQuest, LevelQuest, NameMon)
                    end
                    return
                end
                local target, bestD = nil, math.huge
                for _, v in ipairs(Enemies:GetChildren()) do
                    if v.Name == Mon then
                        local hum = v:FindFirstChild("Humanoid")
                        local hrp = v:FindFirstChild("HumanoidRootPart")
                        if hum and hum.Health > 0 and hrp then
                            local d = (hrp.Position - HRP.Position).Magnitude
                            if d < bestD then bestD = d; target = v end
                        end
                    end
                end
                if target then
                    Kill(target, true)
                    local mhrp = target:FindFirstChild("HumanoidRootPart")
                    _G.Seriality = mhrp and (HRP.Position - mhrp.Position).Magnitude <= 70 or false
                else
                    _G.Seriality = false
                    if CFrameMon then _tp(CFrameMon) end
                end
            end)
        else
            _G.Seriality = false
        end
    end
end)

task.spawn(function()
    while task.wait() do
        if _G.AutoFarmNear then
            pcall(function()
                for _, child in ipairs(Enemies:GetChildren()) do
                    local hum = child:FindFirstChild("Humanoid")
                    local hrp = child:FindFirstChild("HumanoidRootPart")
                    if hum and hum.Health > 0 and hrp then
                        while hum.Health > 0 and _G.AutoFarmNear do
                            task.wait()
                            Kill(child, true)
                            if HRP and hrp then
                                _G.Seriality = (HRP.Position - hrp.Position).Magnitude <= 70
                            end
                        end
                        child:SetAttribute("Locked", nil)
                    end
                end
            end)
        else
            -- idle
        end
    end
end)

local BossData = {
    [1] = {
        {Name="The Gorilla King", CF=CFrame.new(-1088.76,8.13,-488.56)},
        {Name="Bobby", CF=CFrame.new(-1087.38,46.95,4040.15)},
        {Name="Yeti", CF=CFrame.new(1218.8,138,-1488.03)},
        {Name="Vice Admiral", CF=CFrame.new(-5006.55,88,4353.16)},
        {Name="Warden", CF=CFrame.new(5278.05,2.15,944.1)},
        {Name="Chief Warden", CF=CFrame.new(5206.93,1,814.98)},
        {Name="Swan", CF=CFrame.new(5325.1,7.04,719.57)},
        {Name="Magma Admiral", CF=CFrame.new(-5765.9,82.92,8718.3)},
    },
    [2] = {
        {Name="Diamond", CF=CFrame.new(-1576,198,-266)},
        {Name="Jeremy", CF=CFrame.new(2292,448,715)},
        {Name="Fajita", CF=CFrame.new(-2153,92,-6765)},
        {Name="Don Swan", CF=CFrame.new(2285,15,905)},
        {Name="Darkbeard", CF=CFrame.new(3677,63,-3145)},
    },
    [3] = {
        {Name="Stone", CF=CFrame.new(-1028,92,6579)},
        {Name="Hydra Leader", CF=CFrame.new(5822,1019,-74)},
        {Name="Cake Queen", CF=CFrame.new(-679,381,-11114)},
        {Name="Soul Reaper", CF=CFrame.new(-9525,316,6656)},
    },
}
local seaBosses = BossData[CurrentSea] or BossData[1]
local seaBossNames, seaBossCFMap = {}, {}
for _, b in ipairs(seaBosses) do
    table.insert(seaBossNames, b.Name)
    seaBossCFMap[b.Name] = b.CF
end
if #seaBossNames == 0 then table.insert(seaBossNames, "The Gorilla King") end
_G.FindBoss = seaBossNames[1]

task.spawn(function()
    while task.wait(0.1) do
        if _G.FarmBoss then
            pcall(function()
                if not HRP then return end
                local found = false
                for _, child in ipairs(Enemies:GetChildren()) do
                    if child.Name == _G.FindBoss then
                        local hum = child:FindFirstChild("Humanoid")
                        if hum and hum.Health > 0 then
                            Kill(child, true)
                            local hrp = child:FindFirstChild("HumanoidRootPart")
                            _G.Seriality = hrp and (HRP.Position - hrp.Position).Magnitude <= 70 or false
                            found = true
                            break
                        end
                    end
                end
                if not found then
                    _G.Seriality = false
                    local pos = seaBossCFMap[_G.FindBoss]
                    if pos then _tp(pos) end
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(5) do
        if _G.AutoBuso and AnyFarmActive() then
            pcall(function() Remotes.CommF_:InvokeServer("Buso") end)
        end
    end
end)

task.spawn(function()
    while task.wait(1.5) do
        if _G.AutoStats then
            pcall(function()
                local d = plr:FindFirstChild("Data")
                if not d then return end
                local pts = d:FindFirstChild("Points") and d.Points.Value or 0
                if pts <= 0 then return end
                local chunk = math.min(pts, _G.StatChunk or 3)
                for stat, en in pairs(_G.StatsMap) do
                    if en then
                        Remotes.CommF_:InvokeServer("AddPoint", stat, chunk)
                        task.wait(0.08)
                    end
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(0.4) do
        if _G.AutoFarmChest and HRP then
            pcall(function()
                local nearest, nearD = nil, math.huge
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and string.find(obj.Name, "Chest") then
                        local d = (HRP.Position - obj.Position).Magnitude
                        if d < nearD then nearest = obj; nearD = d end
                    end
                end
                if nearest then
                    _tp(nearest.CFrame * CFrame.new(0, 2, 0))
                    if nearD <= 12 and firetouchinterest then
                        pcall(function() firetouchinterest(HRP, nearest, 0) end)
                        pcall(function() firetouchinterest(HRP, nearest, 1) end)
                    end
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(1) do
        if _G.AutoSnipeFruit and HRP then
            pcall(function()
                for _, obj in ipairs(workspace:GetChildren()) do
                    if string.find(obj.Name, "Fruit") then
                        local handle = obj:FindFirstChild("Handle") or (obj:IsA("BasePart") and obj)
                        if handle then
                            _tp(handle.CFrame)
                            if (HRP.Position - handle.Position).Magnitude <= 10 and firetouchinterest then
                                pcall(function() firetouchinterest(HRP, handle, 0) end)
                                pcall(function() firetouchinterest(HRP, handle, 1) end)
                            end
                        end
                    end
                end
            end)
        end
    end
end)

local espCache = {}
local function CreateESP(obj, label, color)
    if espCache[obj] then return end
    pcall(function()
        local hl = Instance.new("Highlight")
        hl.FillColor = color
        hl.OutlineColor = Color3.new(1,1,1)
        hl.FillTransparency = 0.5
        hl.Adornee = obj
        hl.Parent = plr.PlayerGui
        local bb = Instance.new("BillboardGui")
        bb.AlwaysOnTop = true
        bb.Size = UDim2.new(0, 160, 0, 28)
        bb.Adornee = obj:IsA("Model") and (obj:FindFirstChild("HumanoidRootPart") or obj.PrimaryPart) or obj
        bb.Parent = plr.PlayerGui
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1,0,1,0)
        lbl.BackgroundTransparency = 1
        lbl.Text = label
        lbl.TextColor3 = color
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.Parent = bb
        espCache[obj] = {hl, bb}
    end)
end
local function ClearESP()
    for obj, parts in pairs(espCache) do
        for _, v in pairs(parts) do pcall(function() v:Destroy() end) end
        espCache[obj] = nil
    end
end

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if not HRP then return end
            if _G.ESP_Players then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p \~= plr and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        CreateESP(p.Character, p.Name, Color3.fromRGB(0,230,255))
                    end
                end
            end
            if _G.ESP_Mobs then
                for _, mob in ipairs(Enemies:GetChildren()) do
                    local mh = mob:FindFirstChildOfClass("Humanoid")
                    if mh and mh.Health > 0 then
                        CreateESP(mob, mob.Name, Color3.fromRGB(255,120,50))
                    end
                end
            end
            if _G.ESP_Fruits then
                for _, obj in ipairs(workspace:GetChildren()) do
                    if string.find(obj.Name, "Fruit") then
                        CreateESP(obj, obj.Name, Color3.fromRGB(220,80,255))
                    end
                end
            end
            if not (_G.ESP_Players or _G.ESP_Mobs or _G.ESP_Chests or _G.ESP_Fruits) then
                ClearESP()
            end
        end)
    end
end)

UserInputService.JumpRequest:Connect(function()
    if _G.InfiniteJump and Humanoid then
        pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end)
plr.Idled:Connect(function()
    if _G.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- GG-UI safe load
local GGUI
do
    local okFetch, src = pcall(function()
        return game:HttpGet("https://raw.githubusercontent.com/MegaKnigth/GG-Blox/refs/heads/main/GG-Ui.luau")
    end)
    if not okFetch or type(src) \~= "string" or #src < 100 then
        warn("[BF] HttpGet GG-UI falhou:", okFetch, type(src))
        return
    end
    local okLoad, fn = pcall(function() return loadstring(src) end)
    if not okLoad or type(fn) \~= "function" then
        warn("[BF] loadstring GG-UI falhou:", okLoad, fn)
        return
    end
    local okRun, lib = pcall(fn)
    if not okRun or type(lib) \~= "table" or type(lib.MakeWindow) \~= "function" then
        warn("[BF] GG-UI run falhou:", okRun, lib)
        return
    end
    GGUI = lib
end

local Win = GGUI:MakeWindow({
    Title = "BF Script",
    SubTitle = "Sea " .. tostring(CurrentSea) .. " | Lv." .. tostring(GetLevel()),
    ScriptFolder = "BFScript"
})

local tFarm = Win:MakeTab({Title = "Farm"})
tFarm:AddSection("Level Farm")
tFarm:AddToggle({Title = "Auto Farm Level", Default = false, Callback = function(v)
    _G.Level = v
    if not v then _G.Seriality = false end
end})
tFarm:AddToggle({Title = "Seriality (Ataque)", Default = false, Callback = function(v) _G.Seriality = v end})
tFarm:AddToggle({Title = "Bring Mobs", Default = true, Callback = function(v) _G.BringMob = v; _B = v end})
tFarm:AddToggle({Title = "Auto Buso Haki", Default = true, Callback = function(v) _G.AutoBuso = v end})
tFarm:AddSection("Nearest / Boss")
tFarm:AddToggle({Title = "Auto Farm Nearest", Default = false, Callback = function(v)
    _G.AutoFarmNear = v
    if not v then _G.Seriality = false end
end})
tFarm:AddDropdown({
    Title = "Boss",
    Options = seaBossNames,
    Default = seaBossNames[1],
    Callback = function(v) if v then _G.FindBoss = v end end
})
tFarm:AddToggle({Title = "Auto Farm Boss", Default = false, Callback = function(v)
    _G.FarmBoss = v
    if not v then _G.Seriality = false end
end})
tFarm:AddSection("Itens")
tFarm:AddToggle({Title = "Auto Pegar Baus", Default = false, Callback = function(v) _G.AutoFarmChest = v end})
tFarm:AddToggle({Title = "Auto Snipe Fruta", Default = false, Callback = function(v) _G.AutoSnipeFruit = v end})

local tStats = Win:MakeTab({Title = "Stats"})
tStats:AddToggle({Title = "Auto Stats", Default = false, Callback = function(v) _G.AutoStats = v end})
tStats:AddSlider({Title = "Pontos por Rodada", Min = 1, Max = 10, Default = 3, Increment = 1,
    Callback = function(v) if v then _G.StatChunk = v end end})
for _, stat in ipairs({"Melee","Defense","Sword","Gun","Demon Fruit"}) do
    tStats:AddToggle({Title = stat, Default = _G.StatsMap[stat] == true,
        Callback = function(v) _G.StatsMap[stat] = v end})
end

local tESP = Win:MakeTab({Title = "ESP"})
tESP:AddToggle({Title = "Players", Default = false, Callback = function(v) _G.ESP_Players = v end})
tESP:AddToggle({Title = "Mobs", Default = false, Callback = function(v) _G.ESP_Mobs = v end})
tESP:AddToggle({Title = "Frutas", Default = false, Callback = function(v) _G.ESP_Fruits = v end})
tESP:AddButton({Title = "Limpar ESP", Callback = ClearESP})

local teleMap = {
    [1] = {
        ["Starter Island"] = CFrame.new(1059,15,1550),
        ["Jungle"] = CFrame.new(-1448,68,11),
        ["Pirate Village"] = CFrame.new(-1141,4,3831),
        ["Desert"] = CFrame.new(924,6,4481),
        ["Marine Fortress"] = CFrame.new(-5035,28,4324),
        ["Prison"] = CFrame.new(5310,0,474),
    },
    [2] = {
        ["Kingdom of Rose"] = CFrame.new(-429,71,1836),
        ["Green Zone"] = CFrame.new(638,72,918),
        ["Graveyard"] = CFrame.new(-5497,48,-795),
    },
    [3] = {
        ["Pirate Port"] = CFrame.new(-289,44,5580),
        ["Hydra Island"] = CFrame.new(5657,1013,-335),
        ["Haunted Castle"] = CFrame.new(-9515,142,5536),
    },
}
local seaMap = teleMap[CurrentSea] or teleMap[1]
local destKeys = {}
for k in pairs(seaMap) do table.insert(destKeys, k) end
table.sort(destKeys)
local selDest = destKeys[1] or "Starter Island"

local tTP = Win:MakeTab({Title = "Teleport"})
tTP:AddDropdown({Title = "Destino", Options = destKeys, Default = selDest,
    Callback = function(v) if v then selDest = v end end})
tTP:AddButton({Title = "Teleportar", Callback = function()
    local cf = seaMap[selDest]
    if cf then notween(cf) end
end})
tTP:AddButton({Title = "Server Hop", Callback = function()
    pcall(function()
        local d = HttpService:JSONDecode(game:HttpGet(
            "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=100"))
        for _, s in ipairs(d.data or {}) do
            if s.playing < s.maxPlayers and s.id \~= game.JobId then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, plr)
                break
            end
        end
    end)
end})

local tCfg = Win:MakeTab({Title = "Config"})
tCfg:AddDropdown({Title = "Arma", Options = {"Melee","Sword","Blox Fruit","Gun"}, Default = "Melee",
    Callback = function(v) if v then _G.SelectWeapon = v; EquipWeapon(v) end end})
tCfg:AddSlider({Title = "Altura sobre mob", Min = 5, Max = 60, Default = 25, Increment = 1,
    Callback = function(v) if v then _G.FarmDistance = v end end})
tCfg:AddToggle({Title = "Infinite Jump", Default = false, Callback = function(v) _G.InfiniteJump = v end})
tCfg:AddToggle({Title = "Anti-AFK", Default = true, Callback = function(v) _G.AntiAFK = v end})
tCfg:AddButton({Title = "Desligar Tudo", Callback = function()
    _G.Level = false
    _G.AutoFarmNear = false
    _G.FarmBoss = false
    _G.AutoFarmChest = false
    _G.AutoSnipeFruit = false
    _G.AutoStats = false
    _G.Seriality = false
    getgenv().OnFarm = false
    ClearESP()
end})

pcall(function()
    Win:Notify({Title = "BF Script", Content = "Sea " .. tostring(CurrentSea) .. " OK", Duration = 4})
end)
print("[BF Script] Sea " .. tostring(CurrentSea) .. " loaded")
