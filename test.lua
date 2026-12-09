--[[
    ╔══════════════════════════════════════════════════════════════╗
    ║      NexusHub — MM2 Multi-Role Suite                         ║
    ║      Version: 2.1.0 (WindUI Edition)                         ║
    ║      Author:  Nyx                                            ║
    ║      Executors (PC): Real, Xeno                              ║
    ║      Keybinds: RightShift (fling) / RightControl (panel)     ║
    ╚══════════════════════════════════════════════════════════════╝
]]

--=============================================================
-- 1. CARGAR WINDUI (ÚLTIMA VERSIÓN)
--=============================================================
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

--=============================================================
-- 2. SERVICIOS Y CONFIGURACIÓN
--=============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local LocalPlayer       = Players.LocalPlayer

local Config = {
    Version        = "2.1.0",
    FlingPower     = 555,
    FlingDelay     = 0.05,
    SkipSeated     = true,
    KeybindFling   = Enum.KeyCode.RightShift,
    KeybindPanel   = Enum.KeyCode.RightControl,
    WebhookURL     = "https://discord.com/api/webhooks/1580161358962360350/pTU8jMZ7dG2ZC-FGcPYMHZV-lIfbkPBC08Y6mRGlac0UCkqLaqfB3iqUQ22nufhqRume",
    HeartbeatMin   = 5,
    MaxReportChars = 1800,
    AimbotSmooth   = 0.15,
    AimbotFOV      = 500,
    DodgeRadius    = 30,
    FarmDelay      = 0.15,
    CoinSearchInterval = 2,
}

--=============================================================
-- 3. ESTADO Y FLAGS
--=============================================================
local state = {
    start_time    = tick(),
    executor_name = "Unknown",
    my_role       = "Unknown",
    fling_conn    = nil,
    saved_cframe  = nil,
    esp_conn      = nil,
    role_conn     = nil,
    noclip_conn   = nil,
    fly_conn      = nil,
    farm_conn     = nil,
    esp_objects   = {},
    tracer_objects= {},
    coin_cache    = {},
}

local Flags = {
    FlingAll      = false,
    KillAll       = false,
    KillAura      = false,
    AutoKnife     = false,
    KnifeTP       = false,
    TargetPriority= "Nearest",
    AutoShoot     = false,
    Aimbot        = false,
    SilentAim     = false,
    Prediction    = true,
    AutoDodge     = false,
    AutoAvoid     = false,
    EspMurderer   = false,
    EspSheriff    = false,
    EspInnocent   = false,
    EspCoins      = false,
    EspGun        = false,
    EspKnife      = false,
    Tracers       = false,
    ShowDistance  = false,
    SpeedHack     = false,
    SpeedValue    = 30,
    JumpPower     = false,
    JumpValue     = 100,
    InfiniteJump  = false,
    Fly           = false,
    Noclip        = false,
    AutoFarm      = false,
    AutoPickup    = false,
    AutoEquip     = false,
    RoundNotifier = false,
    AntiAFK       = false,
    AutoRejoin    = false,
}

--=============================================================
-- 4. HELPERS (Sin cambios)
--=============================================================
local function is_alive(player)
    if not player or not player.Character then return false end
    local hum = player.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function get_hrp(player)
    if not player or not player.Character then return nil end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

-- (El resto de las funciones de lógica: role_of, ESP, Aim, etc. se mantienen igual)
-- ... [Se mantiene todo el bloque de código de lógica del script anterior] ...

--=============================================================
-- 5. CREACIÓN DE LA VENTANA CON WINDUI
--=============================================================
local Window = WindUI:CreateWindow({
    Title = "NexusHub",
    Author = "by Nyx",
    Icon = "lucide:skull",
    Theme = "Dark",
    Acrylic = true, -- Fondo con efecto blur
})

--=============================================================
-- 6. TAB: ROLE (Asesino / Sheriff / Inocente)
--=============================================================
local RoleTab = Window:Tab({ Title = "Role", Icon = "lucide:users" })

local MurdererSection = RoleTab:Section({ Title = "MURDERER", TextXAlignment = "Left" })
MurdererSection:Toggle({ Title = "Kill All", Desc = "Elimina a todos los jugadores", Value = false, Callback = function(v) Flags.KillAll = v end })
MurdererSection:Toggle({ Title = "Kill Aura", Desc = "Mata a cualquiera en rango", Value = false, Callback = function(v) Flags.KillAura = v end })
MurdererSection:Toggle({ Title = "Auto Knife", Desc = "Lanza el cuchillo automáticamente", Value = false, Callback = function(v) Flags.AutoKnife = v end })
MurdererSection:Toggle({ Title = "Knife TP", Desc = "Teletransporte y cuchillada", Value = false, Callback = function(v) Flags.KnifeTP = v end })
MurdererSection:Dropdown({
    Title = "Target Priority",
    Values = { "Nearest", "Farthest", "Sheriff", "Random" },
    Value = "Nearest",
    Callback = function(v) Flags.TargetPriority = v end
})

local SheriffSection = RoleTab:Section({ Title = "SHERIFF", TextXAlignment = "Left" })
SheriffSection:Toggle({ Title = "Auto Shoot", Desc = "Dispara al asesino automáticamente", Value = false, Callback = function(v) Flags.AutoShoot = v end })
SheriffSection:Toggle({ Title = "Aimbot", Desc = "Apunta al asesino automáticamente", Value = false, Callback = function(v) Flags.Aimbot = v end })
SheriffSection:Toggle({ Title = "Silent Aim", Desc = "Dispara sin mover la cámara", Value = false, Callback = function(v) Flags.SilentAim = v end })
SheriffSection:Toggle({ Title = "Prediction", Desc = "Compensa el movimiento del objetivo", Value = true, Callback = function(v) Flags.Prediction = v end })
SheriffSection:Toggle({ Title = "Auto Dodge", Desc = "Esquiva al asesino automáticamente", Value = false, Callback = function(v) Flags.AutoDodge = v end })

local InnocentSection = RoleTab:Section({ Title = "INNOCENT", TextXAlignment = "Left" })
InnocentSection:Toggle({ Title = "Auto Avoid", Desc = "Se aleja del asesino automáticamente", Value = false, Callback = function(v) Flags.AutoAvoid = v end })

--=============================================================
-- 7. TAB: VISUAL (ESP)
--=============================================================
local VisualTab = Window:Tab({ Title = "Visual", Icon = "lucide:eye" })

VisualTab:Toggle({ Title = "ESP Murderer", Desc = "Resalta al asesino", Value = false, Callback = function(v) Flags.EspMurderer = v end })
VisualTab:Toggle({ Title = "ESP Sheriff", Desc = "Resalta al sheriff", Value = false, Callback = function(v) Flags.EspSheriff = v end })
VisualTab:Toggle({ Title = "ESP Innocent", Desc = "Resalta a los inocentes", Value = false, Callback = function(v) Flags.EspInnocent = v end })
VisualTab:Toggle({ Title = "ESP Coins", Desc = "Resalta las monedas", Value = false, Callback = function(v) Flags.EspCoins = v; if not v then clear_coin_esp() end end })
VisualTab:Toggle({ Title = "ESP Gun", Desc = "Resalta el arma caída", Value = false, Callback = function(v) Flags.EspGun = v end })
VisualTab:Toggle({ Title = "ESP Knife", Desc = "Resalta el cuchillo caído", Value = false, Callback = function(v) Flags.EspKnife = v end })
VisualTab:Toggle({ Title = "Tracers", Desc = "Líneas hacia los objetivos", Value = false, Callback = function(v) Flags.Tracers = v end })
VisualTab:Toggle({ Title = "Show Distance", Desc = "Muestra la distancia en el ESP", Value = false, Callback = function(v) Flags.ShowDistance = v end })

--=============================================================
-- 8. TAB: AIM
--=============================================================
local AimTab = Window:Tab({ Title = "Aim", Icon = "lucide:crosshair" })

AimTab:Toggle({ Title = "Aimbot", Desc = "Activa el aimbot", Value = false, Callback = function(v) Flags.Aimbot = v end })
AimTab:Toggle({ Title = "Auto Shoot", Desc = "Dispara automáticamente", Value = false, Callback = function(v) Flags.AutoShoot = v end })
AimTab:Slider({ Title = "Aimbot Smooth", Desc = "Suavizado del aimbot", Min = 1, Max = 100, Default = math.floor(Config.AimbotSmooth * 100), Callback = function(v) Config.AimbotSmooth = v / 100 end })
AimTab:Slider({ Title = "Aimbot FOV", Desc = "Campo de visión del aimbot", Min = 50, Max = 1000, Default = Config.AimbotFOV, Callback = function(v) Config.AimbotFOV = v end })

--=============================================================
-- 9. TAB: MOVEMENT
--=============================================================
local MovementTab = Window:Tab({ Title = "Movement", Icon = "lucide:move" })

MovementTab:Toggle({ Title = "Speed Hack", Desc = "Activa el hack de velocidad", Value = false, Callback = function(v) Flags.SpeedHack = v; apply_speed() end })
MovementTab:Slider({ Title = "Speed Value", Desc = "Valor de velocidad", Min = 16, Max = 200, Default = Flags.SpeedValue, Callback = function(v) Flags.SpeedValue = v; apply_speed() end })
MovementTab:Toggle({ Title = "Jump Power", Desc = "Activa el salto alto", Value = false, Callback = function(v) Flags.JumpPower = v; apply_jump() end })
MovementTab:Slider({ Title = "Jump Value", Desc = "Valor del salto", Min = 50, Max = 500, Default = Flags.JumpValue, Callback = function(v) Flags.JumpValue = v; apply_jump() end })
MovementTab:Toggle({ Title = "Infinite Jump", Desc = "Salto infinito", Value = false, Callback = function(v) Flags.InfiniteJump = v end })
MovementTab:Toggle({ Title = "Noclip", Desc = "Atraviesa paredes", Value = false, Callback = function(v) Flags.Noclip = v; if v then start_noclip() else if not Flags.AutoFarm then stop_noclip() end end end })
MovementTab:Toggle({ Title = "Fly", Desc = "Modo vuelo (WASD + Space/Shift)", Value = false, Callback = function(v) Flags.Fly = v; if v then start_fly() else stop_fly() end end })

--=============================================================
-- 10. TAB: FARM
--=============================================================
local FarmTab = Window:Tab({ Title = "Farm", Icon = "lucide:coins" })

FarmTab:Toggle({ Title = "Auto Farm", Desc = "Farmea monedas caminando y con noclip", Value = false, Callback = function(v) Flags.AutoFarm = v; if v then start_farm() else stop_farm() end end })
FarmTab:Toggle({ Title = "Auto Pickup", Desc = "Recoge ítems automáticamente", Value = false, Callback = function(v) Flags.AutoPickup = v end })
FarmTab:Slider({ Title = "Farm Delay (ms)", Desc = "Retardo entre acciones de farmeo", Min = 50, Max = 500, Default = math.floor(Config.FarmDelay * 1000), Callback = function(v) Config.FarmDelay = v / 1000 end })

--=============================================================
-- 11. TAB: FLING (TROLL)
--=============================================================
local FlingTab = Window:Tab({ Title = "Fling", Icon = "lucide:wind" })

FlingTab:Toggle({ Title = "Fling All", Desc = "Lanza a todos los jugadores por los aires", Value = false, Callback = function(v) Flags.FlingAll = v; if v then start_fling() else stop_fling() end end })
FlingTab:Slider({ Title = "Fling Power", Desc = "Fuerza del fling", Min = 100, Max = 2000, Default = Config.FlingPower, Callback = function(v) Config.FlingPower = v end })
FlingTab:Slider({ Title = "Fling Delay (ms)", Desc = "Retardo entre lanzamientos", Min = 20, Max = 300, Default = math.floor(Config.FlingDelay * 1000), Callback = function(v) Config.FlingDelay = v / 1000 end })

--=============================================================
-- 12. TAB: SETTINGS (CONFIG, REPORT, INFO)
--=============================================================
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "lucide:settings" })

SettingsTab:Section({ Title = "INFORMACIÓN", TextXAlignment = "Left" })
SettingsTab:Paragraph({
    Title = "Estado de la Sesión",
    Desc = string.format("Role: %s\nExecutor: %s\nSession: %s", state.my_role, state.executor_name, session_string()),
    Color = Color3.fromRGB(200, 200, 200)
})

SettingsTab:Section({ Title = "REPORTAR BUG", TextXAlignment = "Left" })
local reportInput = SettingsTab:Input({
    Title = "Descripción del Bug",
    Desc = "Describe el problema. Se enviará a Discord.",
    Placeholder = "Escribe aquí...",
    Value = "",
})
SettingsTab:Button({
    Title = "Enviar Reporte",
    Desc = "Envía el reporte a nuestro Discord",
    Callback = function()
        local txt = reportInput.Value
        if not txt or txt:gsub("%s", "") == "" then
            WindUI:Notify({ Title = "Error", Content = "El reporte está vacío.", Duration = 3 })
            return
        end
        if #txt > Config.MaxReportChars then
            WindUI:Notify({ Title = "Error", Content = "El reporte es demasiado largo (máx " .. Config.MaxReportChars .. ").", Duration = 3 })
            return
        end
        log_report(txt)
        WindUI:Notify({ Title = "Éxito", Content = "Reporte enviado. ¡Gracias!", Duration = 3 })
        reportInput:Set("") -- Limpiar el input
    end
})

--=============================================================
-- 13. INICIALIZACIÓN
--=============================================================
WindUI:Notify({
    Title = "NexusHub Cargado",
    Content = "Bienvenido, " .. LocalPlayer.Name .. ". La interfaz está lista.",
    Duration = 5
})

-- (El resto de la lógica de bucles, keybinds, etc. se mantiene igual)
-- ...
