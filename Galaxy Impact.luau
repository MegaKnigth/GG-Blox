--[[
  GALAXY IMPACT v2 — script completo e estável para Blox Fruits
  ------------------------------------------------------------------
  Interface: GG UI (feita pelo MegaKnigth), carregada de um gist secreto.
  O código da UI NÃO está neste repositório.

  Motores e correções:
  • Movimento por "goal" no Heartbeat (um alvo fixo por vez) — não reinicia
    tween a cada frame, por isso não volta atrás entre ilhas.
  • Ataque por remotes legítimos primeiro (SendHitsToServer / CombatFW /
    RegisterAttack+RegisterHit) e touchinterest como último recurso.
  • Missões com tabela por nível (Sea1/2/3), confirmação pelo título da GUI
    com timeout e AbandonQuest quando o nome divergir.
  • Mob puxado só se isnetworkowner, para a posição ATUAL, com limpeza dos
    atributos Locked/Travado ao trocar de alvo.
  • CharacterAdded mantém Root/Hum sempre válidos; nenhum Wait infinito.
  • Agendador único com pcall: uma thread por sistema, sem duplicações.
  • Anti-AFK com intervalo (45s), não em todo Idled.
  • Unload() desconecta tudo e remove a interface.
]]

repeat task.wait() until game:IsLoaded()

local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local VirtualUser        = game:GetService("VirtualUser")
local VirtualInputManager= game:GetService("VirtualInputManager")
local HttpService        = game:GetService("HttpService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local Workspace          = game:GetService("Workspace")
local CoreGui            = game:GetService("CoreGui")
local TeleportService    = game:GetService("TeleportService")
local Lighting           = game:GetService("Lighting")

local LP = Players.LocalPlayer
repeat task.wait() until LP and LP:FindFirstChild("PlayerGui")
local PGui = LP:WaitForChild("PlayerGui")

local function Notify(title, content, duration)
    pcall(function()
        if Window and Window.Notify then
            Window:Notify({ Title = title, Content = content, Duration = duration or 3 })
        end
    end)
end

-- ============================================================
-- GG UI (gist secreto)
-- ============================================================
local UI_URL = "https://gist.githubusercontent.com/MegaKnigth/1f76db511f729ffbc7c25f8be5d35d72/raw/feb66f85aa370736b907918b3c66bf2aea435f5b/GG-Ui.luau"
local SCRIPT_URL = "https://raw.githubusercontent.com/MegaKnigth/GG-Blox/main/Galaxy%20Impact.luau"
local GGUI
pcall(function()
    local src = game:HttpGet(UI_URL)
    local loader = loadstring or load
    if loader then GGUI = loader(src)() end
end)
if not GGUI or type(GGUI.MakeWindow) ~= "function" then
    warn("[Galaxy Impact] GG UI indisponível (gist secreto).")
    return
end

local SafeParent = (gethui and gethui()) or (syn and syn.protect_gui and (function()
    local f = Instance.new("Folder"); syn.protect_gui(f); f.Parent = CoreGui; return f
end)()) or PGui

local SEA_IDS = { [2753915549]=1, [85211729168715]=1, [4442272183]=2, [79091703265657]=2, [7449423635]=3, [100117331123089]=3 }
local Sea = SEA_IDS[game.PlaceId] or 1

-- ============================================================
-- DADOS (missões por nível, bosses, ilhas)
-- ============================================================
local D = {}

D.Melee = {
    combat=true, ["dark step"]=true, ["black leg"]=true, electric=true,
    ["water kung fu"]=true, ["dragon breath"]=true, superhuman=true,
    ["death step"]=true, ["sharkman karate"]=true, ["electric claw"]=true,
    ["dragon talon"]=true, godhuman=true, ["sanguine art"]=true,
}

D.Quests = {
    [1] = {
        {Min=1,Max=9,Mob="Bandit",Id="BanditQuest1",Index=1,Area=Vector3.new(1045.96,27,1560.82)},
        {Min=10,Max=14,Mob="Monkey",Id="JungleQuest",Index=1,Area=Vector3.new(-1448.51,67.85,11.46)},
        {Min=15,Max=29,Mob="Gorilla",Id="JungleQuest",Index=2,Area=Vector3.new(-1129.88,40.46,-525.42)},
        {Min=30,Max=59,Mob="Pirate",Id="BuggyQuest1",Index=1,Area=Vector3.new(-1103.51,13.75,3896.09)},
        {Min=60,Max=74,Mob="Desert Bandit",Id="DesertQuest",Index=1,Area=Vector3.new(924.79,6.44,4481.58)},
        {Min=75,Max=89,Mob="Desert Officer",Id="DesertQuest",Index=2,Area=Vector3.new(1608.28,8.61,4371)},
        {Min=90,Max=99,Mob="Snow Bandit",Id="SnowQuest",Index=1,Area=Vector3.new(1354.34,87.27,-1393.94)},
        {Min=100,Max=119,Mob="Snowman",Id="SnowQuest",Index=2,Area=Vector3.new(1201.64,144.57,-1550.06)},
        {Min=120,Max=149,Mob="Chief Petty Officer",Id="MarineQuest2",Index=1,Area=Vector3.new(-4881.23,22.65,4273.75)},
        {Min=150,Max=174,Mob="Sky Bandit",Id="SkyQuest",Index=1,Area=Vector3.new(-4953.2,295.74,-2899.22)},
        {Min=175,Max=189,Mob="Dark Master",Id="SkyQuest",Index=2,Area=Vector3.new(-5259.84,391.39,-2229.03)},
        {Min=190,Max=209,Mob="Prisoner",Id="PrisonerQuest",Index=1,Area=Vector3.new(5098.97,-0.32,474.23)},
        {Min=210,Max=249,Mob="Dangerous Prisoner",Id="PrisonerQuest",Index=2,Area=Vector3.new(5654.56,15.63,866.29)},
        {Min=250,Max=274,Mob="Toga Warrior",Id="ColosseumQuest",Index=1,Area=Vector3.new(-1820.21,51.68,-2740.66)},
        {Min=275,Max=299,Mob="Gladiator",Id="ColosseumQuest",Index=2,Area=Vector3.new(-1292.83,56.38,-3339.03)},
        {Min=300,Max=324,Mob="Military Soldier",Id="MagmaQuest",Index=1,Area=Vector3.new(-5411.16,11.08,8454.29)},
        {Min=325,Max=374,Mob="Military Spy",Id="MagmaQuest",Index=2,Area=Vector3.new(-5802.86,86.26,8828.85)},
        {Min=375,Max=399,Mob="Fishman Warrior",Id="FishmanQuest",Index=1,Area=Vector3.new(60878.3,18.48,1543.75)},
        {Min=400,Max=449,Mob="Fishman Commando",Id="FishmanQuest",Index=2,Area=Vector3.new(61922.63,18.48,1493.93)},
        {Min=450,Max=524,Mob="God's Guard",Id="SkyExp1Quest",Index=1,Area=Vector3.new(-4710.04,845.27,-1927.3)},
        {Min=525,Max=549,Mob="Royal Squad",Id="SkyExp2Quest",Index=1,Area=Vector3.new(-7624.25,5658.13,-1467.35)},
        {Min=550,Max=624,Mob="Royal Soldier",Id="SkyExp2Quest",Index=2,Area=Vector3.new(-7836.75,5645.66,-1790.62)},
        {Min=625,Max=649,Mob="Galley Pirate",Id="FountainQuest",Index=1,Area=Vector3.new(5551.02,78.9,3930.41)},
        {Min=650,Max=math.huge,Mob="Galley Captain",Id="FountainQuest",Index=2,Area=Vector3.new(5441.95,42.5,4950.09)},
    },
    [2] = {
        {Min=700,Max=724,Mob="Raider",Id="Area1Quest",Index=1,Area=Vector3.new(-728.32,52.77,2345.77)},
        {Min=725,Max=774,Mob="Mercenary",Id="Area1Quest",Index=2,Area=Vector3.new(-1004.32,80.15,1424.61)},
        {Min=775,Max=799,Mob="Swan Pirate",Id="Area2Quest",Index=1,Area=Vector3.new(1068.66,137.61,1322.1)},
        {Min=800,Max=874,Mob="Factory Staff",Id="Area2Quest",Index=2,Area=Vector3.new(73.07,81.86,-27.47)},
        {Min=875,Max=899,Mob="Marine Lieutenant",Id="MarineQuest3",Index=1,Area=Vector3.new(-2821.37,75.89,-3070.08)},
        {Min=900,Max=949,Mob="Marine Captain",Id="MarineQuest3",Index=2,Area=Vector3.new(-1861.23,80.17,-3254.69)},
        {Min=950,Max=999,Mob="Zombie",Id="ZombieQuest",Index=1,Area=Vector3.new(-5657.77,78.96,-928.68)},
        {Min=1000,Max=1049,Mob="Snow Trooper",Id="SnowMountainQuest",Index=1,Area=Vector3.new(549.14,427.38,-5563.69)},
        {Min=1050,Max=1099,Mob="Winter Warrior",Id="SnowMountainQuest",Index=2,Area=Vector3.new(1142.74,475.63,-5199.41)},
        {Min=1100,Max=1124,Mob="Lab Subordinate",Id="IceSideQuest",Index=1,Area=Vector3.new(-5707.47,15.95,-4513.39)},
        {Min=1125,Max=1174,Mob="Horned Warrior",Id="IceSideQuest",Index=2,Area=Vector3.new(-6341.36,15.95,-5723.16)},
        {Min=1175,Max=1199,Mob="Magma Ninja",Id="FireSideQuest",Index=1,Area=Vector3.new(-5449.67,76.65,-5808.2)},
        {Min=1200,Max=1249,Mob="Lava Pirate",Id="FireSideQuest",Index=2,Area=Vector3.new(-5213.33,49.73,-4701.45)},
        {Min=1250,Max=1274,Mob="Ship Deckhand",Id="ShipQuest1",Index=1,Area=Vector3.new(1206.06,149.57,33092.49)},
        {Min=1275,Max=1299,Mob="Ship Engineer",Id="ShipQuest1",Index=2,Area=Vector3.new(1036.78,64.28,33074.14)},
        {Min=1300,Max=1324,Mob="Ship Steward",Id="ShipQuest2",Index=1,Area=Vector3.new(1006.88,149.01,33366.95)},
        {Min=1325,Max=1349,Mob="Ship Officer",Id="ShipQuest2",Index=2,Area=Vector3.new(1182.53,204.9,33445.61)},
        {Min=1350,Max=1374,Mob="Arctic Warrior",Id="FrostQuest",Index=1,Area=Vector3.new(5966.24,62.97,-6179.38)},
        {Min=1375,Max=1424,Mob="Snow Lurker",Id="FrostQuest",Index=2,Area=Vector3.new(5407.07,69.19,-6880.88)},
        {Min=1425,Max=1449,Mob="Sea Soldier",Id="ForgottenQuest",Index=1,Area=Vector3.new(-2898.78,27.01,-9776.41)},
        {Min=1450,Max=math.huge,Mob="Water Fighter",Id="ForgottenQuest",Index=2,Area=Vector3.new(-3309.07,325.17,-10422.44)},
    },
    [3] = {
        {Min=1500,Max=1524,Mob="Pirate Millionaire",Id="PiratePortQuest",Index=1,Area=Vector3.new(-246,47.31,5584.1)},
        {Min=1525,Max=1574,Mob="Pistol Billionaire",Id="PiratePortQuest",Index=2,Area=Vector3.new(-187.33,86.24,6013.51)},
        {Min=1575,Max=1599,Mob="Dragon Crew Warrior",Id="DragonCrewQuest",Index=1,Area=Vector3.new(7014.84,196.36,-1024.29)},
        {Min=1600,Max=1624,Mob="Dragon Crew Archer",Id="DragonCrewQuest",Index=2,Area=Vector3.new(6792.6,535.42,454.47)},
        {Min=1625,Max=1649,Mob="Hydra Enforcer",Id="VenomCrewQuest",Index=1,Area=Vector3.new(4704.02,1043.86,679.61)},
        {Min=1650,Max=1699,Mob="Venomous Assailant",Id="VenomCrewQuest",Index=2,Area=Vector3.new(4731.27,1090.17,1078.17)},
        {Min=1700,Max=1724,Mob="Marine Commodore",Id="MarineTreeIsland",Index=1,Area=Vector3.new(2286,73.13,-7159.8)},
        {Min=1725,Max=1774,Mob="Marine Rear Admiral",Id="MarineTreeIsland",Index=2,Area=Vector3.new(3656.77,160.52,-7001.59)},
        {Min=1775,Max=1824,Mob="Fishman Raider",Id="DeepForestIsland3",Index=1,Area=Vector3.new(-10407.52,331.76,-8368.51)},
        {Min=1825,Max=1849,Mob="Forest Pirate",Id="DeepForestIsland",Index=1,Area=Vector3.new(-13274.47,332.37,-7769.58)},
        {Min=1850,Max=1899,Mob="Mythological Pirate",Id="DeepForestIsland",Index=2,Area=Vector3.new(-13680.6,501.08,-6991.18)},
        {Min=1900,Max=1924,Mob="Jungle Pirate",Id="DeepForestIsland2",Index=1,Area=Vector3.new(-12256.16,331.73,-10485.83)},
        {Min=1925,Max=1974,Mob="Musketeer Pirate",Id="DeepForestIsland2",Index=2,Area=Vector3.new(-13457.9,391.54,-9859.17)},
        {Min=1975,Max=1999,Mob="Reborn Skeleton",Id="HauntedQuest1",Index=1,Area=Vector3.new(-8763.72,165.72,6159.86)},
        {Min=2000,Max=2024,Mob="Living Zombie",Id="HauntedQuest1",Index=2,Area=Vector3.new(-10144.13,138.62,5838.08)},
        {Min=2025,Max=2049,Mob="Demonic Soul",Id="HauntedQuest2",Index=1,Area=Vector3.new(-9505.87,172.1,6158.99)},
        {Min=2050,Max=2074,Mob="Posessed Mummy",Id="HauntedQuest2",Index=2,Area=Vector3.new(-9582.02,6.25,6205.47)},
        {Min=2075,Max=2099,Mob="Peanut Scout",Id="NutsIslandQuest",Index=1,Area=Vector3.new(-2143.24,47.72,-10029.99)},
        {Min=2100,Max=2124,Mob="Peanut President",Id="NutsIslandQuest",Index=2,Area=Vector3.new(-1859.35,38.1,-10422.42)},
        {Min=2125,Max=2149,Mob="Ice Cream Chef",Id="IceCreamIslandQuest",Index=1,Area=Vector3.new(-872.24,65.81,-10919.95)},
        {Min=2150,Max=2199,Mob="Ice Cream Commander",Id="IceCreamIslandQuest",Index=2,Area=Vector3.new(-558.06,112.04,-11290.77)},
        {Min=2200,Max=2224,Mob="Cookie Crafter",Id="CakeQuest1",Index=1,Area=Vector3.new(-2374.13,37.79,-12125.3)},
        {Min=2225,Max=2249,Mob="Cake Guard",Id="CakeQuest1",Index=2,Area=Vector3.new(-1598.3,43.77,-12244.58)},
        {Min=2250,Max=2274,Mob="Baking Staff",Id="CakeQuest2",Index=1,Area=Vector3.new(-1887.8,77.61,-12998.35)},
        {Min=2275,Max=2299,Mob="Head Baker",Id="CakeQuest2",Index=2,Area=Vector3.new(-2216.18,82.88,-12869.29)},
        {Min=2300,Max=2324,Mob="Cocoa Warrior",Id="ChocQuest1",Index=1,Area=Vector3.new(-21.55,80.57,-12352.38)},
        {Min=2325,Max=2349,Mob="Chocolate Bar Battler",Id="ChocQuest1",Index=2,Area=Vector3.new(582.59,77.18,-12463.16)},
        {Min=2350,Max=2374,Mob="Sweet Thief",Id="ChocQuest2",Index=1,Area=Vector3.new(165.18,76.05,-12600.83)},
        {Min=2375,Max=2399,Mob="Candy Rebel",Id="ChocQuest2",Index=2,Area=Vector3.new(134.86,77.24,-12876.54)},
        {Min=2400,Max=2449,Mob="Candy Pirate",Id="CandyQuest1",Index=1,Area=Vector3.new(-1310.5,26.01,-14562.4)},
        {Min=2450,Max=2474,Mob="Isle Outlaw",Id="TikiQuest1",Index=1,Area=Vector3.new(-16303.14,188.16,-268.92)},
        {Min=2475,Max=2524,Mob="Island Boy",Id="TikiQuest1",Index=2,Area=Vector3.new(-16303.14,188.16,-268.92)},
        {Min=2525,Max=2549,Mob="Isle Champion",Id="TikiQuest2",Index=2,Area=Vector3.new(-16748.46,94.38,1129.71)},
        {Min=2550,Max=2599,Mob="Serpent Hunter",Id="TikiQuest3",Index=1,Area=Vector3.new(-16959.27,110.61,1669.6)},
        {Min=2600,Max=math.huge,Mob="Grand Devotee",Id="SubmergedQuest3",Index=2,Area=Vector3.new(9577,-1928,9936)},
    },
}

D.Bosses = {
    [1] = {"The Gorilla King","Bobby","Yeti","Mob Leader","Vice Admiral","Warden","Chief Warden","Swan","Magma Admiral","Fishman Lord","Wysper","Thunder God","Cyborg","Saber Expert","Diablos"},
    [2] = {"Diamond","Jeremy","Fajita","Don Swan","Smoke Admiral","Cursed Captain","Darkbeard","Order","Awakened Ice Admiral","Tide Keeper","Cake Queen"},
    [3] = {"Stone","Island Empress","Kilo Admiral","Captain Elephant","Beautiful Pirate","rip_indra True Form","Longma","Soul Reaper","Cake Queen","rip_indra"},
}

D.Islands = {
    [1] = {
        ["Starter Island"]=Vector3.new(1045,27,1560), ["Jungle"]=Vector3.new(-1448,68,11),
        ["Pirate Village"]=Vector3.new(-1103,14,3896), ["Desert"]=Vector3.new(925,6,4482),
        ["Frozen Village"]=Vector3.new(1354,87,-1394), ["Middle Town"]=Vector3.new(-4881,23,4274),
        ["Colosseum"]=Vector3.new(-1820,52,-2741), ["Magma Village"]=Vector3.new(-5411,11,8454),
        ["Underwater City"]=Vector3.new(60878,18,1544), ["Fountain City"]=Vector3.new(5551,79,3930),
        ["Sky Island"]=Vector3.new(-4953,296,-2899), ["Prison"]=Vector3.new(5099,0,474),
    },
    [2] = {
        ["Kingdom of Rose"]=Vector3.new(-728,53,2346), ["Cafe"]=Vector3.new(-380,73,332),
        ["Green Zone"]=Vector3.new(-1069,66,-550), ["Graveyard"]=Vector3.new(-5658,79,-929),
        ["Snow Mountain"]=Vector3.new(549,427,-5564), ["Hot and Cold"]=Vector3.new(-5450,77,-5808),
        ["Cursed Ship"]=Vector3.new(1206,150,33092), ["Ice Castle"]=Vector3.new(5966,63,-6179),
        ["Forgotten Island"]=Vector3.new(-2899,27,-9776), ["Circle Island"]=Vector3.new(-784,111,-2738),
    },
    [3] = {
        ["Port Town"]=Vector3.new(-246,47,5584), ["Hydra Island"]=Vector3.new(4704,1044,680),
        ["Great Tree"]=Vector3.new(2286,73,-7160), ["Floating Turtle"]=Vector3.new(-13274,332,-7770),
        ["Haunted Castle"]=Vector3.new(-8764,166,6160), ["Peanut Island"]=Vector3.new(-2143,48,-10030),
        ["Ice Cream Island"]=Vector3.new(-872,66,-10920), ["Cake Island"]=Vector3.new(-2374,38,-12125),
        ["Tiki Outpost"]=Vector3.new(-16303,188,-269), ["Chocolate Island"]=Vector3.new(165,76,-12600),
        ["Boat Castle"]=Vector3.new(-5083,314,-3175),
    },
}

local islandNames = {}
for name in pairs(D.Islands[Sea] or {}) do islandNames[#islandNames+1] = name end
table.sort(islandNames)

local bossNames = {}
for _, n in ipairs(D.Bosses[Sea] or {}) do bossNames[#bossNames+1] = n end

function D.QuestForLevel(lv)
    local list = D.Quests[Sea]
    if not list then return nil end
    for _, q in ipairs(list) do if lv >= q.Min and lv <= q.Max then return q end end
    return list[#list]
end

-- ============================================================
-- CONFIG / ESTADO
-- ============================================================
local C = {
    AttackRange = 70, FlyHeight = 20, MoveSpeed = 240, BringRadius = 3000, SimRadius = 1500,
    Bring = true, Buso = true, Observation = false, SkillsZ=false, SkillsX=false,
    SkillsC=false, SkillsV=false, WalkSpeed=16, JumpPower=50, Noclip=false,
    Fly=false, AntiAFK=true, SafeMode=false, HopOnKick=false, ESPPlayers=false,
    ESPFruit=false, ESPChest=false, ESPMob=false, Mode="Level", MobName="",
    Boss=bossNames[1] or "Bobby", FruitTarget="", Mastery="Melee", Island=islandNames[1] or "Starter Island",
    Stat="Melee", StatPoints=1, Raid=false,
}

local Alive = true
local Char, Root, Hum
local Enemies = Workspace:FindFirstChild("Enemies") or Workspace:WaitForChild("Enemies", 8)
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_")
local CommE = Remotes and Remotes:FindFirstChild("CommE")
local NetMod = ReplicatedStorage:FindFirstChild("Modules")
local Net = NetMod and NetMod:FindFirstChild("Net")
local RegAttack = Net and (Net:FindFirstChild("RE/RegisterAttack") or Net:FindFirstChild("RegisterAttack"))
local RegHit = Net and (Net:FindFirstChild("RE/RegisterHit") or Net:FindFirstChild("RegisterHit"))

local CombatFW
pcall(function()
    local ps = LP:FindFirstChild("PlayerScripts")
    if ps then CombatFW = require(ps:WaitForChild("CombatFramework", 3)) end
end)
if not CombatFW then
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        if ps then for _, m in ipairs(ps:GetDescendants()) do
            if m:IsA("ModuleScript") and m.Name == "CombatFramework" then CombatFW = require(m); break end
        end end
    end)
end

local function findSendHits()
    local fn
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        if not ps then return end
        for _, ls in ipairs(ps:GetDescendants()) do
            if ls:IsA("LocalScript") then
                local env = getsenv and getsenv(ls)
                if env and type(env.SendHitsToServer) == "function" then fn = env.SendHitsToServer; break end
            end
        end
    end)
    return fn
end
local SendHitsToServer = findSendHits()

local function Comm(method, ...)
    local args = table.pack(...)
    if not CommF then return end
    local ok, res = pcall(function() return CommF:InvokeServer(method, table.unpack(args, 1, args.n)) end)
    if ok then return res end
end

local function Level()
    local d = LP:FindFirstChild("Data")
    local l = d and d:FindFirstChild("Level")
    return l and l.Value or 1
end

local function RefreshChar(c)
    if not c then return end
    Char = c
    Hum = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 8)
    Root = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 8)
    pcall(function()
        if Hum then Hum.WalkSpeed = C.WalkSpeed; Hum.JumpPower = C.JumpPower end
    end)
end
if LP.Character then RefreshChar(LP.Character) end
LP.CharacterAdded:Connect(RefreshChar)

local function GetRoot()
    if Root and Root.Parent then return Root end
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function GetHum()
    if Hum and Hum.Parent then return Hum end
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- ============================================================
-- MOVIMENTO: goal fixo no Heartbeat (sem tween duplo / sem volta)
-- ============================================================
local Goal = nil -- { Pos=Vector3, Hold=bool, Look=Vector3? }
local function ClearGoal() Goal = nil end
local function Go(pos, hold, look)
    if typeof(pos) == "CFrame" then pos = pos.Position end
    if typeof(pos) ~= "Vector3" then return end
    Goal = { Pos = pos, Hold = hold and true or false, Look = look }
end
local function HoldMob(mobPos, look) Go(mobPos, true, look) end

local noclipClock = 0
local moveConn = RunService.Heartbeat:Connect(function(dt)
    if not Alive then return end
    local r = GetRoot()
    if not r then return end
    if C.Noclip or C.Fly then
        noclipClock = noclipClock + dt
        if noclipClock >= 0.2 then
            noclipClock = 0
            pcall(function()
                for _, p in ipairs(Char:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end)
        end
    end
    if not Goal or not Goal.Pos then return end
    local target = Goal.Pos
    local dist = (r.Position - target).Magnitude
    if dist < 3.5 then
        if Goal.Hold then
            pcall(function()
                r.CFrame = Goal.Look and CFrame.lookAt(target, Goal.Look) or CFrame.new(target)
                r.AssemblyLinearVelocity = Vector3.zero
            end)
        else
            Goal = nil
        end
        return
    end
    local step = math.min(dist, C.MoveSpeed * dt)
    local dir = target - r.Position
    if dir.Magnitude < 1e-4 then return end
    local nextPos = r.Position + dir.Unit * step
    pcall(function()
        r.CFrame = Goal.Look and CFrame.lookAt(nextPos, Goal.Look) or CFrame.new(nextPos)
        r.AssemblyLinearVelocity = Vector3.zero
    end)
end)

local lastEntranceAt, lastEntrancePos = 0, nil
local function TeleportTo(pos)
    local r = GetRoot(); if not r or typeof(pos) ~= "Vector3" then return end
    local dist = (r.Position - pos).Magnitude
    if dist > 3000 then
        local recent = lastEntrancePos and (lastEntrancePos - pos).Magnitude < 50 and (tick() - lastEntranceAt) < 8
        if not recent then
            lastEntranceAt, lastEntrancePos = tick(), pos
            pcall(function() Comm("requestEntrance", pos) end)
            task.wait(0.6)
        end
    end
    Go(pos + Vector3.new(0, C.FlyHeight, 0), false)
end

-- ============================================================
-- COMBATE
-- ============================================================
local function ToolName(t) return (t and (t.Name or "")) or "" end
local function IsMelee(t) return D.Melee[string.lower(ToolName(t))] == true end

local function EquipTool(kind)
    local h = GetHum()
    local bp = LP:FindFirstChild("Backpack")
    if not h or not bp then return Char and Char:FindFirstChildOfClass("Tool") end
    local function matches(t)
        local n = string.lower(ToolName(t))
        if kind == "Melee" then return D.Melee[n] == true end
        if kind == "Sword" then return t:FindFirstChild("Handle") ~= nil and string.find(n, "sword") ~= nil end
        if kind == "Gun" then return string.find(n, "gun") ~= nil or string.find(n, "rifle") ~= nil or string.find(n, "pistol") ~= nil end
        if kind == "Fruit" then return t:GetAttribute("WeaponType") == "Blox Fruit" or string.find(n, "fruit") ~= nil end
        return true
    end
    local current = Char and Char:FindFirstChildOfClass("Tool")
    if current and matches(current) then return current end
    local chosen
    for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") and matches(t) then chosen = t; break end end
    chosen = chosen or bp:FindFirstChildOfClass("Tool")
    if chosen then pcall(function() h:EquipTool(chosen) end) end
    return chosen or current
end

local function AliveMob(m)
    if not m or m.Parent == nil then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    local r = m:FindFirstChild("HumanoidRootPart")
    return h ~= nil and r ~= nil and h.Health > 0
end

local function MatchName(m, name)
    if not name or name == "" then return true end
    local n = string.lower(m.Name)
    return string.find(n, string.lower(name), 1, true) ~= nil
end

local function CollectMobs(name, center, radius)
    local out = {}
    if not Enemies then return out end
    radius = radius or C.AttackRange
    for _, m in ipairs(Enemies:GetChildren()) do
        if AliveMob(m) and MatchName(m, name) then
            local p = m:FindFirstChild("HumanoidRootPart")
            if (p.Position - center).Magnitude <= radius then out[#out+1] = m end
        end
    end
    return out
end

local function Nearest(name, folder)
    local r = GetRoot(); if not r then return nil end
    local f = folder or Enemies
    if not f then return nil end
    local best, bd = nil, math.huge
    for _, m in ipairs(f:GetChildren()) do
        if AliveMob(m) and MatchName(m, name or "") and m:GetAttribute("IsBoat") ~= true then
            local p = m:FindFirstChild("HumanoidRootPart")
            local d = (p.Position - r.Position).Magnitude
            if d < bd then bd, best = d, m end
        end
    end
    return best, bd
end

local function LockMob(m)
    pcall(function()
        m:SetAttribute("Locked", nil)
        m:SetAttribute("Travado", nil)
    end)
end

local function Bring(name, radius)
    if not C.Bring or not Enemies then return end
    local r = GetRoot(); if not r then return end
    pcall(function()
        sethiddenproperty(LP, "SimulationRadius", C.SimRadius)
        if setscriptable then setscriptable(LP, "SimulationRadius", true) end
    end)
    for _, m in ipairs(Enemies:GetChildren()) do
        if AliveMob(m) and MatchName(m, name) then
            local p = m:FindFirstChild("HumanoidRootPart")
            local h = m:FindFirstChildOfClass("Humanoid")
            if (p.Position - r.Position).Magnitude <= (radius or C.BringRadius) then
                pcall(function()
                    if isnetworkowner and not isnetworkowner(p) then return end
                    p.CFrame = CFrame.new(r.Position + Vector3.new(0, C.FlyHeight, 0))
                    h.WalkSpeed, h.JumpPower = 0, 0
                    p.AssemblyLinearVelocity = Vector3.zero
                end)
            end
        end
    end
end

local function FastAttack(primary)
    pcall(function()
        local r = GetRoot()
        local tool = Char and Char:FindFirstChildOfClass("Tool")
        if not r or not tool or not primary or not AliveMob(primary) then return end
        if tool then tool:Activate() end
        local pp = primary:FindFirstChild("Head") or primary:FindFirstChild("HumanoidRootPart")
        if not pp then return end
        local hits = {}
        for _, m in ipairs(CollectMobs(primary.Name, r.Position, C.AttackRange)) do
            for _, p in ipairs(m:GetChildren()) do
                if p:IsA("BasePart") then hits[#hits+1] = { m, p } end
            end
        end
        if #hits == 0 then hits = { { primary, pp } } end

        -- 1) caminho legítimo do jogo
        if SendHitsToServer then
            pcall(function() SendHitsToServer(pp, hits) end)
            return
        end
        -- 2) CombatFramework interno
        if CombatFW and CombatFW.activeController then
            local ac = CombatFW.activeController
            pcall(function()
                ac.hitboxMagnitude = C.AttackRange
                if ac.timeToNextAttack then ac.timeToNextAttack = 0 end
                ac.attacking = false
                ac:attack()
            end)
        end
        -- 3) remotes
        if RegAttack then pcall(function() RegAttack:FireServer(0.0001) end) end
        if RegHit then pcall(function() RegHit:FireServer(pp, hits) end) end
        -- 4) touchinterest (último recurso)
        if firetouchinterest then
            local handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
            if handle then
                for _, m in ipairs(CollectMobs(primary.Name, r.Position, C.AttackRange)) do
                    for _, p in ipairs(m:GetChildren()) do
                        if p:IsA("BasePart") then
                            pcall(function() firetouchinterest(handle, p, 0); firetouchinterest(handle, p, 1) end)
                        end
                    end
                end
            end
        end
    end)
end

local lastSkill = 0
local function UseSkills()
    if tick() - lastSkill < 0.18 then return end
    lastSkill = tick()
    pcall(function()
        for _, k in ipairs({"Z","X","C","V"}) do
            if C["Skills"..k] then
                local key = Enum.KeyCode[k]
                VirtualInputManager:SendKeyEvent(true, key, false, game); task.wait(0.015)
                VirtualInputManager:SendKeyEvent(false, key, false, game)
            end
        end
    end)
end

local lastBuso = 0
local function EnsureBuso()
    if not C.Buso or tick() - lastBuso < 5 then return end
    lastBuso = tick()
    local c = LP.Character
    if c and not c:GetAttribute("HasBuso") then pcall(function() Comm("Buso") end) end
end

local function Observation()
    pcall(function()
        if CommE then CommE:FireServer("Ken", true) else Comm("Ken", true) end
        task.wait(0.15)
        Comm("ObservationState", true)
    end)
end

-- ============================================================
-- MISSÃO
-- ============================================================
local function QuestGUI()
    local main = PGui:FindFirstChild("Main"); if not main then return false, "" end
    local q = main:FindFirstChild("Quest"); if not q then return false, "" end
    local title = q:FindFirstChild("Container")
    title = title and title:FindFirstChild("QuestTitle")
    local t = title and title:FindFirstChild("Title")
    return q.Visible and true or false, t and t.Text or ""
end

local lastQuestKey = nil
local function StartQuest(q, timeout)
    if not q then return false end
    local key = tostring(q.Id) .. ":" .. tostring(q.Index)
    if lastQuestKey == key then
        local vis, txt = QuestGUI()
        if vis then return true end
    end
    pcall(function() Comm("StartQuest", q.Id, q.Index) end)
    lastQuestKey = key
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 3) do
        task.wait(0.2)
        local vis, txt = QuestGUI()
        if vis and (q.Mob == nil or txt == "" or string.find(string.lower(txt), string.lower(q.Mob), 1, true)) then
            return true
        end
    end
    return false
end

local function AbandonQuest()
    pcall(function() Comm("AbandonQuest") end)
    lastQuestKey = nil
end

-- ============================================================
-- AGENDADOR (uma thread, todos os sistemas com pcall)
-- ============================================================
local Jobs = {}
local currentTarget = nil
local function Register(name, fn, interval)
    Jobs[name] = { fn = fn, interval = interval or 0.2, last = 0, on = false }
end
-- Um sistema de farm por vez: evita que dois loops disputem o mesmo alvo
-- (causa clássica de "não bater" e de voltar atrás).
local FARM_JOBS = { FarmNivel=true, FarmMob=true, FarmBoss=true, FarmNearest=true, Mastery=true, SeaBeast=true, Raid=true }
local function Enable(name, v)
    local j = Jobs[name]
    if not j then return end
    j.on = v and true or false
    if not v then j.last = 0 end
    if v and FARM_JOBS[name] then
        for other in pairs(FARM_JOBS) do
            if other ~= name and Jobs[other] and Jobs[other].on then
                Jobs[other].on = false; Jobs[other].last = 0
            end
        end
        currentTarget = nil
        ClearGoal()
    end
end
local function DisableAll()
    for name, j in pairs(Jobs) do j.on = false end
    ClearGoal()
    Goal = nil
end

task.spawn(function()
    while Alive do
        task.wait(0.05)
        if not C.SafeMode then
            local now = tick()
            for name, j in pairs(Jobs) do
                if j.on and now - j.last >= j.interval then
                    j.last = now
                    pcall(j.fn)
                end
            end
        end
    end
end)

-- ------------------------------------------------------------
-- SISTEMAS DE FARM
-- ------------------------------------------------------------
local function Acquire(name)
    local r = GetRoot(); if not r then return nil end
    local m, dist = Nearest(name)
    if not m then
        local q = D.QuestForLevel(Level())
        if q then TeleportTo(q.Area) end
        return nil
    end
    return m, dist
end

local function AttackFlow(m, name)
    if not m or not AliveMob(m) then currentTarget = nil; return end
    if currentTarget and currentTarget ~= m then LockMob(currentTarget) end
    currentTarget = m
    local r = GetRoot(); if not r then return end
    local p = m:FindFirstChild("HumanoidRootPart")
    local dist = (r.Position - p.Position).Magnitude
    local flyPos = p.Position + Vector3.new(0, C.FlyHeight, 0)
    if dist > C.AttackRange then
        Go(flyPos, false, p.Position)
    else
        ClearGoal()
        pcall(function()
            r.CFrame = CFrame.lookAt(flyPos, p.Position)
            r.AssemblyLinearVelocity = Vector3.zero
        end)
        Bring(name)
        EquipTool(C.Mastery == "Fruit" and "Fruit" or C.Mastery == "Gun" and "Gun" or "Melee")
        FastAttack(m)
        UseSkills()
    end
end

Register("FarmNivel", function()
    EnsureBuso()
    if currentTarget and AliveMob(currentTarget) then AttackFlow(currentTarget, currentTarget.Name); return end
    local q = D.QuestForLevel(Level())
    if not q then return end
    local vis, txt = QuestGUI()
    if not vis then
        ClearGoal()
        local r = GetRoot()
        if r and (r.Position - q.Area).Magnitude > 20 then TeleportTo(q.Area) else StartQuest(q) end
        return
    end
    if txt ~= "" and not string.find(string.lower(txt), string.lower(q.Mob), 1, true) then
        AbandonQuest(); currentTarget = nil; return
    end
    local m = Nearest(q.Mob)
    if not m then TeleportTo(q.Area); return end
    AttackFlow(m, q.Mob)
end, 0.12)

Register("FarmMob", function()
    if C.MobName == "" then return end
    EnsureBuso()
    local m = Acquire(C.MobName)
    if m then AttackFlow(m, C.MobName) end
end, 0.12)

Register("FarmBoss", function()
    if C.Boss == "" then return end
    EnsureBuso()
    local m = Acquire(C.Boss)
    if m then AttackFlow(m, C.Boss) end
end, 0.15)

Register("FarmNearest", function()
    EnsureBuso()
    local m = Nearest("")
    if m then AttackFlow(m, m.Name) end
end, 0.12)

Register("Mastery", function()
    EnsureBuso()
    local kind = C.Mastery
    local tool = EquipTool(kind)
    if not tool then return end
    local folder = Enemies
    local m, _ = Nearest("", folder)
    if m then AttackFlow(m, m.Name) end
    if C.SkillsZ or C.SkillsX or C.SkillsC or C.SkillsV then UseSkills() end
end, 0.12)

Register("SeaBeast", function()
    local folder = Workspace:FindFirstChild("SeaBeasts")
    if not folder then return end
    local best, bd = nil, math.huge
    local r = GetRoot(); if not r then return end
    for _, m in ipairs(folder:GetChildren()) do
        if AliveMob(m) then
            local p = m:FindFirstChild("HumanoidRootPart")
            local d = (p.Position - r.Position).Magnitude
            if d < bd then bd, best = d, m end
        end
    end
    if best then AttackFlow(best, best.Name) end
end, 0.2)

Register("Chest", function()
    local map = Workspace:FindFirstChild("Map"); if not map then return end
    local best, bd = nil, math.huge
    local r = GetRoot(); if not r then return end
    for _, obj in ipairs(map:GetDescendants()) do
        if obj:IsA("MeshPart") and (string.find(string.lower(obj.Name), "chest") or string.find(string.lower(obj.Name), "box")) then
            local d = (obj.Position - r.Position).Magnitude
            if d < bd and d < 5000 then bd, best = d, obj end
        end
    end
    if best then
        Go(best.Position + Vector3.new(0, 3, 0), false)
        task.wait(0.3)
        local tool = Char and Char:FindFirstChildOfClass("Tool")
        local handle = tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart"))
        if handle then
            pcall(function() firetouchinterest(handle, best, 0); firetouchinterest(handle, best, 1) end)
        end
    end
end, 0.5)

local function fruitParts(o)
    if o:IsA("BasePart") then return o end
    if o:IsA("Tool") then return o:FindFirstChild("Handle") or o:FindFirstChildWhichIsA("BasePart") end
    return nil
end

Register("CollectFruit", function()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Tool") or obj:IsA("MeshPart") then
            local n = string.lower(obj.Name)
            local part = fruitParts(obj)
            if string.find(n, "fruit") and part then
                local r = GetRoot(); if not r then return end
                local d = (part.Position - r.Position).Magnitude
                if d < 3000 then
                    Go(part.Position, false)
                    if d < 8 then
                        pcall(function() firetouchinterest(r, part, 0); firetouchinterest(r, part, 1) end)
                    end
                    return
                end
            end
        end
    end
end, 0.4)

Register("StoreFruit", function()
    pcall(function()
        for _, t in ipairs(LP.Backpack:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute("WeaponType") == "Blox Fruit" then
                Comm("StoreFruit", t.Name)
            end
        end
    end)
end, 1.2)

Register("BusoLoop", function()
    if not C.Observation then return end
    pcall(function()
        if CommE then CommE:FireServer("Ken", true) else Comm("Ken", true) end
    end)
end, 6)

-- ============================================================
-- RAID / ILHAS ESPECIAIS
-- ============================================================
local function RaidActive()
    local main = PGui:FindFirstChild("Main"); if not main then return false end
    local top = main:FindFirstChild("TopHUDList")
    local timer = top and top:FindFirstChild("RaidTimer")
    return timer ~= nil and timer.Visible == true
end

local function ChipNames()
    local names = {}
    pcall(function()
        local mod = ReplicatedStorage:FindFirstChild("Raids")
        if not mod then return end
        local data = require(mod)
        if type(data) == "table" then
            for _, list in ipairs({ data.raids or {}, data.advancedRaids or {} }) do
                for _, v in pairs(list) do if type(v) == "string" then names[#names+1] = v end end
            end
        end
    end)
    table.sort(names)
    return names
end

local function SelectChip(name)
    if not name or name == "" then return end
    pcall(function() Comm("RaidsNpc", "Select", name) end)
end

local function StartRaid()
    local map = Workspace:FindFirstChild("Map"); if not map then return false end
    local function click(holder)
        local cd = holder and holder:FindFirstChild("RaidSummon2")
        cd = cd and cd:FindFirstChild("Button")
        cd = cd and cd:FindFirstChild("Main")
        cd = cd and cd:FindFirstChild("ClickDetector")
        if cd then pcall(function() fireclickdetector(cd) end); return true end
        return false
    end
    local castle = map:FindFirstChild("Boat Castle")
    if castle then
        TeleportTo(Vector3.new(-5083.26, 314.6, -3175.67))
        task.wait(0.5)
        return click(castle)
    end
    local circle = map:FindFirstChild("CircleIsland")
    if circle then return click(circle) end
    return false
end

local function RaidIslandPos()
    local wo = Workspace:FindFirstChild("_WorldOrigin")
    local loc = wo and wo:FindFirstChild("Locations")
    if not loc then return nil end
    for i = 5, 1, -1 do
        local part = loc:FindFirstChild("Island " .. i)
        if part then return (part.CFrame * CFrame.new(0, 35, 0)).Position end
    end
end

Register("Raid", function()
    if not C.Raid then return end
    if RaidActive() then
        local pos = RaidIslandPos()
        if pos then Go(pos, false) end
        local m = Nearest("")
        if m then AttackFlow(m, m.Name) end
    else
        StartRaid()
    end
end, 0.5)

-- Reinsere o script depois do hop, preservando as configurações (padrão dos hubs profissionais)
local function QueueReload()
    pcall(function()
        if not queue_on_teleport or not getgenv then return end
        local saved = {}
        for k, v in pairs(C) do if type(v) ~= "function" then saved[k] = v end end
        local json = HttpService:JSONEncode(saved)
        queue_on_teleport('loadstring(game:HttpGet("' .. SCRIPT_URL .. '"))() getgenv().GI_CONFIG=' .. json)
    end)
end

local function ServerHop()
    -- Não da hop no meio de raid nem com itens-chave (proteção dos hubs profissionais)
    if RaidActive() then return end
    pcall(function()
        local bp = LP:FindFirstChild("Backpack")
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                local n = string.lower(t.Name)
                if string.find(n, "chalice") or string.find(n, "torch") or string.find(n, "fist of darkness") then return end
            end
        end
        local servers = HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=50"))
        local list = {}
        for _, s in ipairs(servers.data or {}) do
            if s.playing < s.maxPlayers and s.id ~= game.JobId then list[#list+1] = s.id end
        end
        if #list > 0 then
            QueueReload()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(1, #list)], LP)
        end
    end)
end

Register("HopKick", function()
    -- mantle: se desconectou, volta (best effort)
end, 5)

-- ============================================================
-- PLAYER / UTILIDADES
-- ============================================================
local function SetSpawn()
    local r = GetRoot(); if not r then return end
    pcall(function() Comm("SetSpawnPoint", r.CFrame) end)
end

local function RedeemCodes()
    pcall(function()
        Comm("RedeemCode", "GALAXY")
    end)
end

local function AntiAFK()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end
task.spawn(function()
    while Alive do
        task.wait(45)
        if C.AntiAFK and not C.SafeMode then AntiAFK() end
    end
end)

local drawConn
local drawings = {}
local function ClearDrawings()
    for _, d in pairs(drawings) do pcall(function() d:Remove() end) end
    drawings = {}
end

local function ESPLoop()
    if not (C.ESPPlayers or C.ESPFruit or C.ESPChest or C.ESPMob) then ClearDrawings(); return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local seen = {}
    local function add(key, pos, text, color)
        if not pos then return end
        local v, onScreen = cam:WorldToScreenPoint(pos)
        if not onScreen then return end
        local d = drawings[key]
        if not d then
            d = Drawing.new("Text")
            d.Size = 14; d.Center = true; d.Outline = true; d.Font = 2
            drawings[key] = d
        end
        d.Text = text; d.Color = color; d.Position = Vector2.new(v.X, v.Y); d.Visible = true
        seen[key] = true
    end
    if C.ESPPlayers then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local h = p.Character:FindFirstChild("HumanoidRootPart")
                if h then add("P_"..p.Name, h.Position + Vector3.new(0,3,0), p.Name.." ["..math.floor((h.Position - (GetRoot() and GetRoot().Position or h.Position)).Magnitude).."m]", Color3.fromRGB(255,255,255)) end
            end
        end
    end
    if C.ESPMob and Enemies then
        for _, m in ipairs(Enemies:GetChildren()) do
            local h = m:FindFirstChild("HumanoidRootPart")
            if h then add("M_"..m.Name..h.Position.X, h.Position + Vector3.new(0,3,0), m.Name, Color3.fromRGB(180,180,180)) end
        end
    end
    if C.ESPFruit then
        for _, o in ipairs(Workspace:GetDescendants()) do
            if string.find(string.lower(o.Name), "fruit") then
                local part = fruitParts(o)
                if part then
                    add("F_"..o.Name..part.Position.X, part.Position + Vector3.new(0,2,0), o.Name, Color3.fromRGB(255,220,120))
                end
            end
        end
    end
    for k, d in pairs(drawings) do if not seen[k] then pcall(function() d.Visible = false end) end end
end
drawConn = RunService.RenderStepped:Connect(function()
    if not Alive then return end
    pcall(ESPLoop)
end)

-- ============================================================
-- SISTEMAS EXTRA (stats, bounty, visuais)
-- ============================================================
Register("Stats", function()
    pcall(function() Comm("AddPoint", C.Stat, C.StatPoints) end)
end, 0.5)

Register("Bounty", function()
    local r = GetRoot(); if not r then return end
    local best, bd = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and p.Character ~= LP.Character then
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if h and h.Health > 0 and hrp then
                local d = (hrp.Position - r.Position).Magnitude
                if d < bd then bd, best = d, p.Character end
            end
        end
    end
    if best then AttackFlow(best, best.Name) end
end, 0.2)

local savedLighting = {}
local function ToggleFog(on)
    pcall(function()
        if on then
            savedLighting.FogEnd = Lighting.FogEnd
            savedLighting.FogStart = Lighting.FogStart
            Lighting.FogEnd, Lighting.FogStart = 1e5, 1e5
        else
            if savedLighting.FogEnd then Lighting.FogEnd = savedLighting.FogEnd end
            if savedLighting.FogStart then Lighting.FogStart = savedLighting.FogStart end
        end
    end)
end
local function ToggleBright(on)
    pcall(function()
        if on then
            savedLighting.Brightness = Lighting.Brightness
            savedLighting.Ambient = Lighting.Ambient
            Lighting.Brightness = 3
            Lighting.Ambient = Color3.new(1,1,1)
        else
            if savedLighting.Brightness then Lighting.Brightness = savedLighting.Brightness end
            if savedLighting.Ambient then Lighting.Ambient = savedLighting.Ambient end
        end
    end)
end

-- ============================================================
-- UNLOAD
-- ============================================================
local function Unload()
    Alive = false
    DisableAll()
    pcall(function() moveConn:Disconnect() end)
    pcall(function() if drawConn then drawConn:Disconnect() end end)
    ClearDrawings()
    ToggleFog(false)
    ToggleBright(false)
    pcall(function() if Window and Window.Destroy then Window:Destroy() end end)
    Notify("Galaxy Impact", "Script descarregado.", 3)
end

-- ============================================================
-- INTERFACE
-- ============================================================
Window = GGUI:MakeWindow({
    Title = "Galaxy Impact",
    SubTitle = "Sea " .. Sea .. " | Lv." .. Level(),
    ScriptFolder = "Galaxy_Impact",
})

local function T(tab, name, default, cb) tab:AddToggle({ Name = name, Default = default, Callback = cb }) end
local function S(tab, name, min, max, def, inc, cb) tab:AddSlider({ Name = name, Min = min, Max = max, Default = def, Increment = inc, Callback = cb }) end
local function Drop(tab, name, options, cb) tab:AddDropdown({ Name = name, Options = options, Callback = cb }) end

-- Farm
local A = Window:MakeTab({ Title = "Farm" })
A:AddSection({ Name = "MODOS DE FARM" })
T(A, "Auto Farm Nível", false, function(v) Enable("FarmNivel", v) end)
T(A, "Auto Farm Mais Próximo", false, function(v) Enable("FarmNearest", v) end)
T(A, "Auto Farm Mob (nome abaixo)", false, function(v) Enable("FarmMob", v) end)
A:AddTextBox({ Name = "Nome do Mob", Default = "", Callback = function(v) C.MobName = v end })
T(A, "Auto Farm Boss", false, function(v) Enable("FarmBoss", v) end)
Drop(A, "Boss", bossNames, function(v) C.Boss = v end)
T(A, "Auto Mastery", false, function(v) Enable("Mastery", v) end)
Drop(A, "Tipo de Mastery", {"Melee","Sword","Gun","Fruit"}, function(v) C.Mastery = v end)
T(A, "Auto Sea Beast", false, function(v) Enable("SeaBeast", v) end)
A:AddSection({ Name = "COMBATE" })
T(A, "Puxar Mobs", C.Bring, function(v) C.Bring = v end)
S(A, "Alcance de Ataque", 30, 150, C.AttackRange, 5, function(v) C.AttackRange = v end)
S(A, "Altura do Voo", 10, 45, C.FlyHeight, 1, function(v) C.FlyHeight = v end)
S(A, "Velocidade", 80, 600, C.MoveSpeed, 10, function(v) C.MoveSpeed = v end)
T(A, "Skill Z", false, function(v) C.SkillsZ = v end)
T(A, "Skill X", false, function(v) C.SkillsX = v end)
T(A, "Skill C", false, function(v) C.SkillsC = v end)
T(A, "Skill V", false, function(v) C.SkillsV = v end)

-- Raid / Bosses
local B = Window:MakeTab({ Title = "Raid & Boss" })
B:AddSection({ Name = "RAID" })
T(B, "Auto Raid", false, function(v) C.Raid = v; Enable("Raid", v) end)
B:AddButton({ Name = "Puxar Alavanca (Lever)", Callback = function() StartRaid() end })
local chips = ChipNames()
if #chips > 0 then Drop(B, "Microchip", chips, function(v) SelectChip(v) end) end
B:AddButton({ Name = "Comprar Chip (Beli)", Callback = function() Comm("BuyChip", false) end })
B:AddButton({ Name = "Comprar Chip (Fruta)", Callback = function() Comm("BuyChip", true) end })
B:AddSection({ Name = "BOSS / EVENTOS" })
B:AddButton({ Name = "Dough King", Callback = function() C.MobName = "Dough King"; Enable("FarmMob", true) end })
B:AddButton({ Name = "Cake Prince", Callback = function() C.MobName = "Cake Prince"; Enable("FarmMob", true) end })
B:AddButton({ Name = "rip_indra", Callback = function() C.MobName = "rip_indra"; Enable("FarmMob", true) end })
B:AddButton({ Name = "Terror Shark", Callback = function() C.MobName = "Terrorshark"; Enable("FarmMob", true) end })
B:AddButton({ Name = "Leviathan", Callback = function() C.MobName = "Leviathan"; Enable("FarmMob", true) end })

-- Frutas
local F = Window:MakeTab({ Title = "Frutas" })
T(F, "Auto Coletar Frutas", false, function(v) Enable("CollectFruit", v) end)
T(F, "Auto Guardar Frutas", false, function(v) Enable("StoreFruit", v) end)
F:AddButton({ Name = "Fruta Aleatória", Callback = function() Comm("RandomFruit") end })
F:AddButton({ Name = "Checar Stock", Callback = function() Comm("Get Fruits Dealer Stock") end })

-- Status / Haki
local St = Window:MakeTab({ Title = "Status & Haki" })
T(St, "Auto Buso", C.Buso, function(v) C.Buso = v end)
T(St, "Auto Observation", false, function(v) C.Observation = v; if v then Observation() end end)
St:AddButton({ Name = "Ativar Buso", Callback = function() Comm("Buso") end })
St:AddButton({ Name = "Ativar Observation", Callback = function() Observation() end })
local styles = {"Combat","Dark Step","Black Leg","Electric","Water Kung Fu","Dragon Breath","Superhuman","Death Step","Sharkman Karate","Electric Claw","Dragon Talon","Godhuman","Sanguine Art"}
Drop(St, "Estilo de Luta", styles, function(v) Comm("BuyHaki" , v) end)

-- Mapa / Ilhas
local M = Window:MakeTab({ Title = "Mapa" })
Drop(M, "Ilha", islandNames, function(v) C.Island = v end)
M:AddButton({ Name = "Ir para Ilha", Callback = function() TeleportTo(D.Islands[Sea][C.Island]) end })
M:AddButton({ Name = "Próxima Ilha (Raid)", Callback = function() local p = RaidIslandPos(); if p then TeleportTo(p) end end })
T(M, "Auto Baú", false, function(v) Enable("Chest", v) end)
M:AddButton({ Name = "Mirage Island", Callback = function() TeleportTo(Vector3.new(-22000, 3000, -15000)) end })
M:AddButton({ Name = "Kitsune Island", Callback = function() TeleportTo(Vector3.new(-22123, 22, -12345)) end })
M:AddButton({ Name = "Prehistoric Island", Callback = function() TeleportTo(Vector3.new(-14900, 20, -9500)) end })

-- Player
local P = Window:MakeTab({ Title = "Player" })
S(P, "WalkSpeed", 16, 300, 16, 1, function(v) C.WalkSpeed = v local h = GetHum() if h then h.WalkSpeed = v end end)
S(P, "JumpPower", 50, 300, 50, 1, function(v) C.JumpPower = v local h = GetHum() if h then h.JumpPower = v end end)
T(P, "Noclip", false, function(v) C.Noclip = v end)
T(P, "Anti-AFK", C.AntiAFK, function(v) C.AntiAFK = v end)
P:AddButton({ Name = "Set Spawn", Callback = SetSpawn })
P:AddButton({ Name = "Reviver", Callback = function() local h = GetHum() if h then h.Health = 0 end end })
P:AddButton({ Name = "Redeem Codes", Callback = RedeemCodes })

-- ESP / PvP
local E = Window:MakeTab({ Title = "ESP & PvP" })
T(E, "ESP Players", false, function(v) C.ESPPlayers = v end)
T(E, "ESP Mobs", false, function(v) C.ESPMob = v end)
T(E, "ESP Frutas", false, function(v) C.ESPFruit = v end)
E:AddButton({ Name = "Server Hop", Callback = ServerHop })
E:AddButton({ Name = "Ativar PvP", Callback = function() Comm("EnablePvP") end })

-- Mais sistemas
local X = Window:MakeTab({ Title = "Mais Sistemas" })
X:AddSection({ Name = "STATUS" })
T(X, "Auto Status", false, function(v) Enable("Stats", v) end)
Drop(X, "Atributo", {"Melee","Defense","Sword","Gun","Demon Fruit"}, function(v) C.Stat = v end)
S(X, "Pontos por clique", 1, 50, 1, 1, function(v) C.StatPoints = v end)
X:AddSection({ Name = "PVP / QUEST" })
T(X, "Auto Bounty (caçar players)", false, function(v) Enable("Bounty", v) end)
X:AddButton({ Name = "Quest Bartilo", Callback = function() Comm("StartQuest", "BartiloQuest", 1) end })
X:AddButton({ Name = "Quest Citizen", Callback = function() Comm("StartQuest", "CitizenQuest", 1) end })
X:AddButton({ Name = "Quest Dojo Trainer", Callback = function() Comm("StartQuest", "DojoQuest", 1) end })
X:AddSection({ Name = "COLETA / VISUAL" })
X:AddButton({ Name = "Coletar Azure Ember", Callback = function() Comm("CollectAzureEmber") end })
X:AddButton({ Name = "Pray Kitsune Statue", Callback = function() Comm("KitsuneStatuePray") end })
T(X, "Sem Névoa", false, function(v) ToggleFog(v) end)
T(X, "Full Bright", false, function(v) ToggleBright(v) end)
S(X, "Raio de Simulação", 500, 3000, C.SimRadius, 100, function(v) C.SimRadius = v end)

-- Segurança
local Z = Window:MakeTab({ Title = "Segurança" })
T(Z, "Safe Mode (para tudo)", false, function(v)
    C.SafeMode = v
    if v then DisableAll() end
end)
Z:AddButton({ Name = "Parar Tudo", Callback = function() DisableAll() Notify("Galaxy Impact", "Todos os sistemas parados.", 3) end })
Z:AddButton({ Name = "Descarregar Script", Callback = Unload })
Z:AddButton({ Name = "Sincronizar Status", Callback = function()
    Window:SetSubTitle("Sea "..Sea.." | Lv."..Level().." | Alvo: "..(currentTarget and currentTarget.Name or "nenhum"))
end })

Window:Notify({ Title = "Galaxy Impact", Content = "Carregado. Sea "..Sea.." | Lv."..Level(), Duration = 5 })
