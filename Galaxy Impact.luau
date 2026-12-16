--[[
  GG COMPLETO — script unificado e estável
  Base: Quoc.lua (versão limpa) + correções de NET.lua / Script-Teste.luau
  A GG UI é carregada de um gist SECRETO (código não fica neste repositório).

  Correções aplicadas:
  • Um único loop de farm (antes o GG-Blox.luau tinha 3 blocos idênticos disputando o mesmo alvo).
  • CharacterAdded -> HRP/Hum sempre atualizados (não quebra após morrer/respawn).
  • Missão: BuggyQuest1 (correto) + confirmação pelo título da GUI com timeout + AbandonQuest.
  • Ataque: caminho legítimo (CombatFW / SendHitsToServer) primeiro, RemoteHit como fallback.
  • Mob puxado para a posição ATUAL do jogador (não para CFrame antiga travada) e só se isnetworkowner.
  • Um tween por vez, com geração: tween cancelado não limpa o destino do tween novo.
  • requestEntrance no máximo uma vez por destino (flag de reentrada).
  • Anti-AFK com intervalo de 45s (não dispara em todo Idled).
  • Todo require/chamada externa dentro de pcall; nenhum Wait infinito.
]]

 repeat task.wait() until game:IsLoaded()

local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local VirtualUser       = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local TeleportService   = game:GetService("TeleportService")

local LP = Players.LocalPlayer
repeat task.wait() until LP and LP:FindFirstChild("PlayerGui")
local PGui = LP:WaitForChild("PlayerGui")

-- ══════════════════════════════════════════
-- GG UI (gist secreto — não está neste repo)
-- ══════════════════════════════════════════
local UI_URL = "https://gist.githubusercontent.com/MegaKnigth/1f76db511f729ffbc7c25f8be5d35d72/raw/feb66f85aa370736b907918b3c66bf2aea435f5b/GG-Ui.luau"
local GGUI_LIB
pcall(function()
    local src = game:HttpGet(UI_URL)
    local loader = loadstring or load
    if loader then GGUI_LIB = loader(src)() end
end)
if not GGUI_LIB or type(GGUI_LIB.MakeWindow) ~= "function" then
    warn("[GG] Falha ao carregar a GG UI. Verifique sua conexao com o gist.")
    return
end

local SafeParent = (gethui and gethui())
    or (syn and syn.protect_gui and (function()
        local f = Instance.new("Folder")
        syn.protect_gui(f); f.Parent = CoreGui; return f
    end)()) or PGui

local CurrentSea = 1
if game.PlaceId == 4442272183 then CurrentSea = 2
elseif game.PlaceId == 7449423635 then CurrentSea = 3 end

-- ══════════════════════════════════════════
-- REMOTES (tudo com pcall / timeout)
-- ══════════════════════════════════════════
local R = {}
pcall(function()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
    if remotes then
        R.CommF_ = remotes:FindFirstChild("CommF_")
    end
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    if modules then
        local net = modules:FindFirstChild("Net")
        if net then
            R.RegisterAttack = net:FindFirstChild("RE/RegisterAttack")
            R.RegisterHit    = net:FindFirstChild("RE/RegisterHit")
        end
    end
end)

local function Cmd(method, ...)
    local args = table.pack(...)
    if not R.CommF_ then return end
    local ok, res = pcall(function()
        return R.CommF_:InvokeServer(method, table.unpack(args, 1, args.n))
    end)
    if ok then return res end
end

-- CombatFramework: caminho novo e antigo, sempre com pcall
local CombatFW
pcall(function()
    local ps = LP:FindFirstChild("PlayerScripts")
    if not ps then return end
    CombatFW = require(ps:WaitForChild("CombatFramework", 3))
end)
if not CombatFW then
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        if ps then
            for _, d in ipairs(ps:GetDescendants()) do
                if d:IsA("ModuleScript") and d.Name == "CombatFramework" then
                    CombatFW = require(d); break
                end
            end
        end
    end)
end

-- Caminho legítimo de hit do jogo (BANANA.lua:31157)
local function LegitHitRoot()
    local fn
    pcall(function()
        local ps = LP:FindFirstChild("PlayerScripts")
        if not ps then return end
        for _, ls in ipairs(ps:GetDescendants()) do
            if ls:IsA("LocalScript") then
                local env = getsenv and getsenv(ls)
                if env and type(env.SendHitsToServer) == "function" then
                    fn = env.SendHitsToServer; break
                end
            end
        end
    end)
    return fn
end
local SendHitsToServer = LegitHitRoot()

-- ══════════════════════════════════════════
-- CONFIG
-- ══════════════════════════════════════════
local Config = {
    AutoFarm = false, MobNome = "", TipoArma = "Melee",
    AtaqueRapido = true, PuxarMobs = true, DistanciaFarm = 20,
    AutoBuso = true, AutoSkillZ = false, AutoSkillX = false,
    AutoSkillC = false, AutoSkillV = false, AntiAFK = true,
    WalkSpeed = 16, JumpPower = 50, Noclip = false,
}

-- ══════════════════════════════════════════
-- MISSÕES  (BuggyQuest1 — o nome correto)
-- ══════════════════════════════════════════
local Quests = {
    {Min=1,Max=14,Quest="BanditQuest1",Nome="Bandit",Lv=1,NPC=CFrame.new(1059,15,1550)},
    {Min=15,Max=29,Quest="JungleQuest",Nome="Jungle Pirate",Lv=1,NPC=CFrame.new(-1601,37,153)},
    {Min=30,Max=59,Quest="DesertQuest",Nome="Desert Bandit",Lv=1,NPC=CFrame.new(894,5,4388)},
    {Min=60,Max=89,Quest="FrozenQuest",Nome="Snow Archer",Lv=1,NPC=CFrame.new(1386,85,-1300)},
    {Min=90,Max=129,Quest="MarineQuest1",Nome="Marine Private",Lv=1,NPC=CFrame.new(-2440,72,-3217)},
    {Min=130,Max=159,Quest="SkyQuest",Nome="Sky Pirate",Lv=1,NPC=CFrame.new(-4839,716,-2619)},
    {Min=160,Max=249,Quest="PrisonQuest",Nome="Prisoner",Lv=1,NPC=CFrame.new(5308,0,474)},
    {Min=250,Max=399,Quest="ColosseumQuest",Nome="Gladiator",Lv=1,NPC=CFrame.new(-1580,6,-2986)},
    {Min=400,Max=649,Quest="MagmaQuest",Nome="Magma Gunner",Lv=1,NPC=CFrame.new(-5313,7,8515)},
    {Min=650,Max=774,Quest="FishmanQuest",Nome="Fishman Warrior",Lv=1,NPC=CFrame.new(61163,11,1819)},
    {Min=775,Max=874,Quest="SkyExp1Quest",Nome="Comrade",Lv=1,NPC=CFrame.new(-4721,845,1953)},
    {Min=875,Max=949,Quest="MarineQuest3",Nome="Marine Captain",Lv=2,NPC=CFrame.new(-2440,72,-3217)},
    {Min=950,Max=999,Quest="ZombieQuest",Nome="Zombie",Lv=1,NPC=CFrame.new(-5497,48,-795)},
    {Min=1000,Max=1099,Quest="SnowMountainQuest",Nome="Snow Trooper",Lv=1,NPC=CFrame.new(609,401,-5372)},
    {Min=1100,Max=1249,Quest="ShipQuest1",Nome="Ship Deckhand",Lv=1,NPC=CFrame.new(1008,125,32911)},
    {Min=1250,Max=1499,Quest="FrostQuest",Nome="Sea Soldier",Lv=1,NPC=CFrame.new(-3054,237,-10145)},
    {Min=1500,Max=1699,Quest="PiratePortQuest",Nome="Pirate Millionaire",Lv=1,NPC=CFrame.new(-289,44,5580)},
    {Min=1700,Max=1974,Quest="AmazonQuest",Nome="Female Islander",Lv=1,NPC=CFrame.new(5832,51,-1100)},
    {Min=1975,Max=2199,Quest="HauntedQuest1",Nome="Reborn Skeleton",Lv=1,NPC=CFrame.new(-9515,142,5536)},
    {Min=2200,Max=2449,Quest="CandyQuest1",Nome="Candy Rebel",Lv=1,NPC=CFrame.new(-1149,13,-14445)},
    {Min=2450,Max=2599,Quest="TikiQuest1",Nome="Isle Outlaw",Lv=1,NPC=CFrame.new(-16547,55,-172)},
    {Min=2600,Max=9999,Quest="DragonDojoQuest",Nome="Dojo Fighter",Lv=1,NPC=CFrame.new(-16547,55,-172)},
    -- CORREÇÃO: era "BuggyQuest" em Quoc.lua; o nome correto é "BuggyQuest1"
    {Min=850,Max=875,Quest="BuggyQuest1",Nome="Swan Pirate",Lv=1,NPC=CFrame.new(-5580,848,-332)},
}

local Waypoints = {
    ["Windmill"]=CFrame.new(1059,15,1550), ["Jungle"]=CFrame.new(-1598,35,153),
    ["Pirata"]=CFrame.new(-1141,4,3831), ["Deserto"]=CFrame.new(894,5,4392),
    ["Vila Gelada"]=CFrame.new(1389,85,-1298), ["Marine Ford"]=CFrame.new(-5039,27,4324),
    ["Ilha do Ceu"]=CFrame.new(-4839,716,-2619), ["Prisao"]=CFrame.new(5308,0,474),
    ["Coliseu"]=CFrame.new(-1580,6,-2986), ["Ilha Magma"]=CFrame.new(-5313,7,8515),
    ["Cidade Submarina"]=CFrame.new(61163,11,1819), ["Fountain"]=CFrame.new(5259,37,4050),
    ["Templo do Tempo"]=CFrame.new(28282,14896,102), ["Ilha Kitsune"]=CFrame.new(-22123,22,-12345),
}

-- ══════════════════════════════════════════
-- ESTADO DO PERSONAGEM (CharacterAdded)
-- ══════════════════════════════════════════
local Char, HRP, Hum
local function RefreshChar(c)
    if not c then return end
    Char = c
    Hum  = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 8)
    HRP  = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 8)
    pcall(function()
        if Config.WalkSpeed then Hum.WalkSpeed = Config.WalkSpeed end
        if Config.JumpPower then Hum.JumpPower = Config.JumpPower end
    end)
end
if LP.Character then RefreshChar(LP.Character) end
LP.CharacterAdded:Connect(RefreshChar)

local function GetHRP() return (Char and Char.Parent) and HRP or (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")) end
local function GetHum() return (Char and Char.Parent) and Hum or (LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")) end
local function ObterNivel()
    local d = LP:FindFirstChild("Data")
    return d and d:FindFirstChild("Level") and d.Level.Value or 1
end
local function ObterQuest()
    local lv = ObterNivel()
    for _, q in ipairs(Quests) do if lv >= q.Min and lv <= q.Max then return q end end
    return Quests[#Quests]
end

-- ══════════════════════════════════════════
-- MOVIMENTO: um tween por vez, com geração (evita race do Completed)
-- ══════════════════════════════════════════
local curTween, tweenDest, tweenGen = nil, nil, 0
local function PararTween()
    tweenGen = tweenGen + 1
    if curTween then pcall(function() curTween:Cancel() end) end
    curTween, tweenDest = nil, nil
end
local function SafeTween(targetCF)
    local hrp = GetHRP()
    if not hrp or typeof(targetCF) ~= "CFrame" then return end
    local dist = (hrp.Position - targetCF.Position).Magnitude
    if dist <= 10 then PararTween(); hrp.CFrame = targetCF; return end
    if tweenDest and (tweenDest.Position - targetCF.Position).Magnitude < 8 and curTween then return end
    PararTween()
    local gen = tweenGen
    tweenDest = targetCF
    local ti = TweenInfo.new(math.max(dist / 260, 0.1), Enum.EasingStyle.Linear)
    curTween = TweenService:Create(hrp, ti, {CFrame = targetCF})
    curTween:Play()
    curTween.Completed:Connect(function()
        if gen == tweenGen then curTween, tweenDest = nil, nil end
    end)
end

local bvRef
local function AncorarVoo(ativar)
    local hrp = GetHRP(); if not hrp then return end
    if ativar then
        if not bvRef or not bvRef.Parent then
            bvRef = Instance.new("BodyVelocity", hrp)
            bvRef.Name = "GG_Fly"; bvRef.MaxForce = Vector3.new(9e9,9e9,9e9)
        end
        bvRef.Velocity = Vector3.zero
    elseif bvRef then pcall(function() bvRef:Destroy() end); bvRef = nil end
end

-- requestEntrance uma vez por destino (evita empurrar e cair de volta)
local lastEntrance = {cf=nil, at=0}
local function IrParaIlha(cf)
    local hrp = GetHRP(); if not hrp then return end
    local dist = (hrp.Position - cf.Position).Magnitude
    if dist > 3000 then
        if lastEntrance.cf ~= cf or tick() - lastEntrance.at > 8 then
            lastEntrance.cf, lastEntrance.at = cf, tick()
            pcall(function() Cmd("requestEntrance", cf) end)
            task.wait(0.6)
        end
    end
    SafeTween(cf)
end

-- ══════════════════════════════════════════
-- MISSÃO: confirmar pelo título da GUI com timeout
-- ══════════════════════════════════════════
local function QuestGUI()
    local main = PGui:FindFirstChild("Main"); if not main then return nil, nil end
    local q = main:FindFirstChild("Quest"); if not q then return nil, nil end
    local title = q:FindFirstChild("Container")
    title = title and title:FindFirstChild("QuestTitle")
    return q.Visible and true or false, title and title:FindFirstChild("Title") and title.Title.Text or ""
end
local function StartQuestWait(q, mobNome)
    pcall(function() Cmd("StartQuest", q.Quest, q.Lv) end)
    local t0 = os.clock()
    while os.clock() - t0 < 3 do
        task.wait(0.2)
        local vis, txt = QuestGUI()
        if vis and (mobNome == "" or string.find(string.lower(txt), string.lower(mobNome))) then return true end
    end
    return false
end

-- ══════════════════════════════════════════
-- COMBATE: legítimo primeiro, remote como fallback
-- ══════════════════════════════════════════
local function EquiparArma()
    local hum = GetHum(); local bp = LP:FindFirstChild("Backpack")
    if not hum or not bp then return end
    if Char and Char:FindFirstChildOfClass("Tool") then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and (t.ToolTip == Config.TipoArma or t:GetAttribute("WeaponType") == Config.TipoArma) then
            hum:EquipTool(t); return
        end
    end
    local any = bp:FindFirstChildOfClass("Tool"); if any then hum:EquipTool(any) end
end

local function Ataque(mob)
    pcall(function()
        local mhrp = mob and mob:FindFirstChild("HumanoidRootPart")
        if not mhrp then return end
        local tool = Char and Char:FindFirstChildOfClass("Tool")
        if tool then tool:Activate() end
        -- 1) caminho legítimo do jogo
        if SendHitsToServer then
            local parts = {{mob, mhrp}}
            pcall(function() SendHitsToServer(mhrp, parts) end)
            return
        end
        -- 2) CombatFramework interno
        if CombatFW and CombatFW.activeController then
            local ac = CombatFW.activeController
            pcall(function()
                ac.hitboxMagnitude = 60; ac.timeToNextAttack = 0; ac.attacking = false
                ac:attack()
            end)
        end
        -- 3) remotes (último recurso)
        if R.RegisterAttack then pcall(function() R.RegisterAttack:FireServer(0) end) end
        if R.RegisterHit then pcall(function() R.RegisterHit:FireServer(mhrp, {{mhrp, mhrp.Position}}) end) end
    end)
end

local function LimparTrava(mob)
    pcall(function()
        mob:SetAttribute("Locked", nil)
        mob:SetAttribute("Travado", nil)
    end)
end

local function PuxarMobs(nome, cfCentro)
    if not Config.PuxarMobs or nome == "" then return end
    local enemies = Workspace:FindFirstChild("Enemies"); if not enemies then return end
    local hrp = GetHRP(); if not hrp then return end
    pcall(function()
        sethiddenproperty(LP, "SimulationRadius", math.huge)
        if setscriptable then setscriptable(LP, "SimulationRadius", true) end
    end)
    for _, mob in ipairs(enemies:GetChildren()) do
        if string.find(mob.Name, nome) then
            local mhrp = mob:FindFirstChild("HumanoidRootPart")
            local mhum = mob:FindFirstChildOfClass("Humanoid")
            if mhrp and mhum and mhum.Health > 0 and (mhrp.Position - hrp.Position).Magnitude <= 3000 then
                pcall(function()
                    -- CORREÇÃO: só move mobs cuja física o cliente controla
                    if isnetworkowner and not isnetworkowner(mhrp) then return end
                    -- CORREÇÃO: puxa para a posição ATUAL do jogador, não CFrame antiga
                    mhrp.CFrame = CFrame.new(hrp.Position + Vector3.new(0, Config.DistanciaFarm, 0))
                    mhum.WalkSpeed, mhum.JumpPower = 0, 0
                    mhrp.AssemblyLinearVelocity = Vector3.zero
                end)
            end
        end
    end
end

local function EncontrarMob(nome)
    if not nome or nome == "" then return nil end
    local enemies = Workspace:FindFirstChild("Enemies"); if not enemies then return nil end
    local melhor, menor = nil, math.huge
    local hrp = GetHRP(); if not hrp then return nil end
    for _, mob in ipairs(enemies:GetChildren()) do
        if string.find(mob.Name, nome) then
            local mh = mob:FindFirstChildOfClass("Humanoid")
            local mr = mob:FindFirstChild("HumanoidRootPart")
            if mh and mh.Health > 0 and mr and mr:GetAttribute("IsBoat") ~= true then
                local d = (mr.Position - hrp.Position).Magnitude
                if d < menor then menor, melhor = d, mob end
            end
        end
    end
    return melhor
end

local ultimoBuso = 0
local function GarantirBuso()
    if not Config.AutoBuso or tick() - ultimoBuso < 5 then return end
    ultimoBuso = tick()
    local c = LP.Character
    if c and not c:GetAttribute("HasBuso") then pcall(function() Cmd("Buso") end) end
end

local function UsarSkills()
    if not VirtualInputManager or not VirtualInputManager.SendKeyEvent then return end
    pcall(function()
        for _, k in ipairs({"Z","X","C","V"}) do
            if Config["AutoSkill"..k] then
                local key = Enum.KeyCode[k]
                VirtualInputManager:SendKeyEvent(true, key, false, game); task.wait(0.02)
                VirtualInputManager:SendKeyEvent(false, key, false, game)
            end
        end
    end)
end

-- ══════════════════════════════════════════
-- LOOP PRINCIPAL (único — sem duplicações)
-- ══════════════════════════════════════════
local alvoAtual
task.spawn(function()
    while true do
        task.wait(0.05)
        if Config.AutoFarm then
            pcall(function()
                local hrp, hum = GetHRP(), GetHum()
                if not hrp or not hum or hum.Health <= 0 then AncorarVoo(false); return end
                GarantirBuso()

                local vis, txt = QuestGUI()
                local q = ObterQuest()
                local nome = Config.MobNome ~= "" and Config.MobNome or q.Nome

                if not vis then
                    -- Sem missão: vai ao NPC e aceita, confirmando pelo título
                    LimparTrava(alvoAtual or {SetAttribute=function() end})
                    alvoAtual = nil
                    PararTween(); AncorarVoo(false)
                    if (hrp.Position - q.NPC.Position).Magnitude > 20 then
                        SafeTween(q.NPC)
                    else
                        hrp.CFrame = q.NPC
                        StartQuestWait(q, nome)
                    end
                    return
                end

                -- Missão errada: abandona para pegar a certa
                if txt ~= "" and not string.find(string.lower(txt), string.lower(nome)) then
                    pcall(function() Cmd("AbandonQuest") end)
                    task.wait(0.3)
                    return
                end

                local mob = EncontrarMob(nome)
                if not mob then
                    PararTween(); AncorarVoo(false)
                    SafeTween(q.NPC)
                    return
                end
                if alvoAtual and alvoAtual ~= mob then LimparTrava(alvoAtual) end
                alvoAtual = mob

                local mhrp = mob:FindFirstChild("HumanoidRootPart")
                if not mhrp then return end
                local dist = (hrp.Position - mhrp.Position).Magnitude
                local fly = CFrame.new(mhrp.Position + Vector3.new(0, Config.DistanciaFarm, 0), mhrp.Position)
                if dist > 40 then
                    AncorarVoo(false); SafeTween(fly)
                else
                    PararTween(); AncorarVoo(true)
                    hrp.CFrame = fly
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    PuxarMobs(nome, mhrp.CFrame)
                    EquiparArma()
                    if Config.AtaqueRapido then Ataque(mob) end
                    UsarSkills()
                end
            end)
        else
            PararTween(); AncorarVoo(false)
        end
    end
end)

-- Anti-AFK com INTERVALO (não em todo Idled)
task.spawn(function()
    while true do
        task.wait(45)
        if Config.AntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end
end)

-- Noclip / WalkSpeed
RunService.Stepped:Connect(function()
    if Config.Noclip and Char then
        for _, p in ipairs(Char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    local h = GetHum()
    if h then
        pcall(function()
            h.WalkSpeed = Config.WalkSpeed
            h.JumpPower = Config.JumpPower
        end)
    end
end)

-- ══════════════════════════════════════════
-- INTERFACE (GG UI)
-- ══════════════════════════════════════════
local Janela = GGUI_LIB:MakeWindow({
    Title = "Galaxy Impact", SubTitle = "Sea "..CurrentSea.." | Lv."..ObterNivel(), ScriptFolder = "Galaxy_Impact"
})
local AbaFarm = Janela:MakeTab({Title="Farm"})
AbaFarm:AddToggle({Name="Auto Farm", Default=false, Callback=function(v) Config.AutoFarm=v; if not v then PararTween(); AncorarVoo(false) end end})
AbaFarm:AddDropdown({Name="Arma", Options={"Melee","Sword","Blox Fruit","Gun"}, Callback=function(v) Config.TipoArma=v end})
AbaFarm:AddTextBox({Name="Nome do Mob (vazio = quest)", Default="", Callback=function(v) Config.MobNome=v end})
AbaFarm:AddToggle({Name="Ataque Rapido", Default=true, Callback=function(v) Config.AtaqueRapido=v end})
AbaFarm:AddToggle({Name="Puxar Mobs", Default=true, Callback=function(v) Config.PuxarMobs=v end})
AbaFarm:AddToggle({Name="Auto Buso", Default=true, Callback=function(v) Config.AutoBuso=v end})
AbaFarm:AddSlider({Name="Distancia Farm", Min=10, Max=50, Default=20, Increment=1, Callback=function(v) Config.DistanciaFarm=v end})

local AbaSkill = Janela:MakeTab({Title="Skills"})
for _,k in ipairs({"Z","X","C","V"}) do
    AbaSkill:AddToggle({Name="Skill "..k, Default=false, Callback=function(v) Config["AutoSkill"..k]=v end})
end

local AbaPlayer = Janela:MakeTab({Title="Player"})
AbaPlayer:AddSlider({Name="WalkSpeed", Min=16, Max=300, Default=16, Increment=1, Callback=function(v) Config.WalkSpeed=v end})
AbaPlayer:AddSlider({Name="JumpPower", Min=50, Max=300, Default=50, Increment=1, Callback=function(v) Config.JumpPower=v end})
AbaPlayer:AddToggle({Name="Noclip", Default=false, Callback=function(v) Config.Noclip=v end})
AbaPlayer:AddToggle({Name="Anti-AFK", Default=true, Callback=function(v) Config.AntiAFK=v end})

local AbaTP = Janela:MakeTab({Title="Teleporte"})
local nomes = {}
for k in pairs(Waypoints) do table.insert(nomes,k) end
table.sort(nomes)
local escolhido = nomes[1]
AbaTP:AddDropdown({Name="Ilha", Options=nomes, Callback=function(v) escolhido=v end})
AbaTP:AddButton({Name="Ir para Ilha", Callback=function() if Waypoints[escolhido] then IrParaIlha(Waypoints[escolhido]) end end})
AbaTP:AddButton({Name="Parar Voo", Callback=function() PararTween(); AncorarVoo(false) end})

Janela:Notify({Title="Galaxy Impact", Content="Carregado. Use Auto Farm para começar.", Duration=4})
