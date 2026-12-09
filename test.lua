--[[
    NOXIS HUB | Murder Mystery 2
    UI foundation: WindUI 1.6.66
    Platform target: Android + PC

    This first build establishes the interface and navigation.
    Gameplay modules and the report backend are intentionally not connected yet.
]]

--// Services
local UserInputService = game:GetService("UserInputService")

--// WindUI loader (official repository, current main build)
local WINDUI_VERSION = "1.6.66"
local WINDUI_URL = "https://github.com/Footagesus/WindUI/releases/download/" .. WINDUI_VERSION .. "/main.lua"

local loaded, WindUI = pcall(function()
    local source = game:HttpGet(WINDUI_URL)
    assert(type(source) == "string" and #source > 0, "HTTP returned an empty WindUI response")

    assert(type(loadstring) == "function", "This executor does not expose loadstring")
    local chunk, compileError = loadstring(source)
    assert(type(chunk) == "function", "WindUI compile failed: " .. tostring(compileError))

    local ok, library = pcall(chunk)
    assert(ok, "WindUI initialization failed: " .. tostring(library))
    return library
end)

if not loaded or type(WindUI) ~= "table" or type(WindUI.CreateWindow) ~= "function" then
    warn("[NOXIS] WindUI failed to load from: " .. WINDUI_URL)
    warn("[NOXIS] Details: " .. tostring(WindUI))
    return
end

--// Brand palette
local Palette = {
    Background = Color3.fromHex("#0B0A12"),
    Panel = Color3.fromHex("#151321"),
    Purple = Color3.fromHex("#8B5CF6"),
    Violet = Color3.fromHex("#A78BFA"),
    Pink = Color3.fromHex("#D946EF"),
    Red = Color3.fromHex("#EF4444"),
    Blue = Color3.fromHex("#3B82F6"),
    Gold = Color3.fromHex("#EAB308"),
    Green = Color3.fromHex("#22C55E"),
    Muted = Color3.fromHex("#9290A6"),
    White = Color3.fromHex("#F8FAFC"),
}

--// Custom WindUI theme: Midnight Violet
local themeRegistered, themeError = pcall(function()
    WindUI:AddTheme({
        Name = "NOXIS",
        Accent = Palette.Purple,
        Dialog = Color3.fromHex("#171322"),
        Outline = Color3.fromHex("#3B3152"),
        Text = Palette.White,
        Placeholder = Color3.fromHex("#938BA8"),
        Background = Color3.fromHex("#0B0912"),
        Button = Color3.fromHex("#5B3B91"),
        Icon = Palette.Violet,
        Toggle = Palette.Purple,
        Slider = Palette.Pink,
        Checkbox = Palette.Purple,
        PanelBackground = Color3.fromHex("#BBA6FF"),
        PanelBackgroundTransparency = 0.96,
        SliderIcon = Palette.Violet,
        Primary = Palette.Purple,
        LabelBackground = Color3.fromHex("#151020"),
        LabelBackgroundTransparency = 0.18,
        ElementBackground = Color3.fromHex("#191426"),
        ElementBackgroundTransparency = 0,
    })
end)

local activeTheme = themeRegistered and "NOXIS" or "Dark"
if not themeRegistered then
    warn("[NOXIS] Custom theme unavailable; using WindUI Dark theme: " .. tostring(themeError))
end

local function notify(title, content, icon)
    WindUI:Notify({
        Title = title,
        Content = content,
        Icon = icon or "sparkles",
        Duration = 4,
    })
end

local Window -- assigned after WindUI has loaded

local function addSection(tab, title, description)
    return tab:Section({
        Title = title,
        Desc = description,
        Box = true,
        BoxBorder = true,
        Opened = true,
    })
end

-- Locked controls make the first UI build honest: the layout is ready,
-- while each gameplay module will be connected in its own development pass.
local function addPlannedToggle(parent, title, description)
    parent:Toggle({
        Title = title,
        Desc = description,
        Value = false,
        Locked = true,
        LockedTitle = "Coming in a future module update",
    })
end

local function addTab(title, icon, iconColor, description)
    return Window:Tab({
        Title = title,
        Desc = description,
        Icon = icon,
        IconColor = iconColor,
        IconShape = "Square",
        Border = true,
    })
end

--// Responsive initial window size
local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local windowWidth = math.clamp(viewport.X * (touchOnly and 0.94 or 0.66), 300, 760)
local windowHeight = math.clamp(viewport.Y * (touchOnly and 0.82 or 0.78), 390, 680)

--// Main window
Window = WindUI:CreateWindow({
    Title = "NOXIS HUB",
    Author = "MURDER MYSTERY 2  •  MOBILE + PC",
    Folder = "NOXIS_HUB",
    Icon = "sparkles",
    Theme = activeTheme,
    NewElements = true,
    Size = UDim2.fromOffset(windowWidth, windowHeight),
    HideSearchBar = false,
    ToggleKey = Enum.KeyCode.RightShift,

    OpenButton = {
        Title = "NOXIS",
        CornerRadius = UDim.new(1, 0),
        StrokeThickness = 2,
        Enabled = true,
        Draggable = true,
        OnlyMobile = false,
        Scale = touchOnly and 0.72 or 0.62,
        Color = ColorSequence.new(
            Color3.fromHex("#7C3AED"),
            Color3.fromHex("#D946EF")
        ),
    },

    Topbar = {
        Height = 46,
        ButtonsType = "Mac",
    },
})

Window:Tag({
    Title = "MM2",
    Icon = "gamepad-2",
    Color = Palette.Purple,
    Border = true,
})

Window:Tag({
    Title = "BETA",
    Icon = "flask-conical",
    Color = Palette.Pink,
    Border = true,
})

--// HOME
local HomeTab = addTab("Home", "house", Palette.Purple, "Your MM2 control center")

HomeTab:Paragraph({
    Title = "Welcome to NOXIS",
    Desc = "A polished MM2 hub built for touch and desktop. Choose a section from the navigation to explore the modules.",
    TextSize = 16,
    Justify = "Left",
})

local HomeOverview = addSection(HomeTab, "PROJECT OVERVIEW", "The foundation is in place")
HomeOverview:Paragraph({
    Title = "Interface",
    Desc = "Premium dark styling • Purple accents • Responsive window • Floating open button",
})
HomeOverview:Paragraph({
    Title = "Compatibility target",
    Desc = "Android touch controls and Windows desktop controls. Executor compatibility will be verified separately.",
})

local HomeStatus = addSection(HomeTab, "BUILD STATUS", "Current development stage")
HomeStatus:Paragraph({
    Title = "Version 0.1.1  •  COMBAT CONTROLS LAYOUT",
    Desc = "Navigation and visual layout are created. Combat controls are now organized; gameplay actions, saved settings and report delivery are not connected in this build.",
})
HomeTab:Button({
    Title = "UI loaded successfully",
    Desc = "WindUI version: " .. tostring(WindUI.Version or "unknown"),
    Icon = "check-circle-2",
    Color = Palette.Purple,
    Callback = function()
        notify("NOXIS HUB", "Interface is running. Next step: connect the modules.", "sparkles")
    end,
})

--// VISUALS
local VisualsTab = addTab("Visuals", "eye", Palette.Violet, "Role and item indicators")
local RoleVisuals = addSection(VisualsTab, "ROLE ESP", "Official NOXIS role colors")
addPlannedToggle(RoleVisuals, "Murderer ESP", "Red highlight  •  #EF4444")
addPlannedToggle(RoleVisuals, "Sheriff ESP", "Blue highlight  •  #3B82F6")
addPlannedToggle(RoleVisuals, "Innocent ESP", "Neutral player highlight")

local ItemVisuals = addSection(VisualsTab, "ITEM ESP", "Important objects around the map")
addPlannedToggle(ItemVisuals, "Dropped Gun ESP", "Gold highlight for the dropped gun")
addPlannedToggle(ItemVisuals, "Coin ESP", "Show coin locations")
addPlannedToggle(ItemVisuals, "Player Names", "Display player names")
addPlannedToggle(ItemVisuals, "Distance ESP", "Display distance to players")

--// MURDERER
local MurdererTab = addTab("Murderer", "swords", Palette.Red, "Murderer role module")
local MurderActions = addSection(MurdererTab, "COMBAT ACTIONS", "Murderer-only controls")
addPlannedToggle(MurderActions, "Kill All", "Attempt to target all eligible players")
addPlannedToggle(MurderActions, "Kill Aura", "Target nearby players within knife range")
addPlannedToggle(MurderActions, "Auto Throw", "Automatically trigger a knife throw at a valid target")
addPlannedToggle(MurderActions, "Auto Throw at Sheriff", "Prioritize the Sheriff when their role is known")
addPlannedToggle(MurderActions, "Auto Target", "Select the nearest eligible target")
addPlannedToggle(MurderActions, "Target Lock", "Keep the selected target highlighted")
addPlannedToggle(MurderActions, "Quick Throw", "Provide a quick-throw action control")
addPlannedToggle(MurderActions, "Auto Equip Knife", "Equip the knife when the Murderer role is active")

local MurderInfo = addSection(MurdererTab, "KNIFE INFORMATION", "Compact in-round indicators")
addPlannedToggle(MurderInfo, "Knife Range", "Show the configured knife range")
addPlannedToggle(MurderInfo, "Throw Cooldown", "Display knife throw cooldown")
addPlannedToggle(MurderInfo, "Kill Counter", "Track eliminations during the round")
addPlannedToggle(MurderInfo, "Nearby Player Count", "Show the number of nearby players")

--// SHERIFF
local SheriffTab = addTab("Sheriff", "crosshair", Palette.Blue, "Sheriff role module")
local SheriffActions = addSection(SheriffTab, "SHOOTING ACTIONS", "Sheriff-only controls")
addPlannedToggle(SheriffActions, "Auto Shoot Murderer", "Automatically trigger a shot when a valid Murderer target is available")
addPlannedToggle(SheriffActions, "Aim Assist", "Assist target alignment toward the known Murderer")
addPlannedToggle(SheriffActions, "Silent Aim", "Target-selection option for the Sheriff module")
addPlannedToggle(SheriffActions, "Aim Lock", "Keep the selected Murderer highlighted")
addPlannedToggle(SheriffActions, "Auto Equip Gun", "Equip the gun when the Sheriff role is active")
addPlannedToggle(SheriffActions, "Auto Pickup Gun", "Request pickup assistance when the dropped gun is nearby")
addPlannedToggle(SheriffActions, "Quick Shoot", "Provide a quick-shoot action control")

local SheriffInfo = addSection(SheriffTab, "GUN INFORMATION", "Gun and shot indicators")
addPlannedToggle(SheriffInfo, "Murderer Alert", "Notify when the Murderer is identified")
addPlannedToggle(SheriffInfo, "Gun ESP", "Show the dropped gun location")
addPlannedToggle(SheriffInfo, "Gun Finder", "Highlight the dropped gun")
addPlannedToggle(SheriffInfo, "Custom Crosshair", "Display a mobile-friendly custom crosshair")
addPlannedToggle(SheriffInfo, "Shot Counter", "Track shots during the round")
addPlannedToggle(SheriffInfo, "Hitbox Display", "Display a visual target boundary")

--// COINS
local CoinsTab = addTab("Coins", "coins", Palette.Gold, "Coin collection and tracking")
local CoinTools = addSection(CoinsTab, "COLLECTION", "Coin-related options")
addPlannedToggle(CoinTools, "Auto Collect", "Planned collection module")
addPlannedToggle(CoinTools, "Coin ESP", "Show coin locations")
addPlannedToggle(CoinTools, "Coin Bag Full Alert", "Notify when the coin bag is full")
addPlannedToggle(CoinTools, "Coin Counter", "Track coins collected")

--// RADAR
local RadarTab = addTab("Radar", "radar", Palette.Green, "Compact player and item radar")
local RadarOptions = addSection(RadarTab, "RADAR", "Radar display options")
addPlannedToggle(RadarOptions, "Player Radar", "Show nearby players")
addPlannedToggle(RadarOptions, "Murderer Indicator", "Red marker")
addPlannedToggle(RadarOptions, "Sheriff Indicator", "Blue marker")
addPlannedToggle(RadarOptions, "Gun Indicator", "Gold marker for dropped gun")

--// REPORT
local ReportTab = addTab("Report", "bug", Palette.Pink, "Send feedback and bug reports")
local reportCategory = "Bug / Error"
local reportTitle = ""
local reportDescription = ""
local reportSteps = ""

local ReportForm = addSection(ReportTab, "SUBMIT A REPORT", "Help improve NOXIS HUB")
ReportForm:Dropdown({
    Title = "Report Category",
    Values = {
        "Bug / Error",
        "UI Problem",
        "Executor Compatibility",
        "Feature Request",
        "Other",
    },
    Value = "Bug / Error",
    Callback = function(value)
        reportCategory = value
    end,
})

ReportForm:Input({
    Title = "Report Title",
    Desc = "A short summary of the issue",
    Placeholder = "Example: ESP is not updating",
    Value = "",
    Callback = function(value)
        reportTitle = value
    end,
})

ReportForm:Input({
    Title = "Description",
    Desc = "Explain what happened",
    Type = "Textarea",
    Placeholder = "Describe the problem...",
    Value = "",
    Callback = function(value)
        reportDescription = value
    end,
})

ReportForm:Input({
    Title = "Steps to Reproduce",
    Desc = "Optional details to reproduce the issue",
    Type = "Textarea",
    Placeholder = "1. Open the tab...  2. Enable the option...",
    Value = "",
    Callback = function(value)
        reportSteps = value
    end,
})

ReportForm:Button({
    Title = "Submit Report",
    Icon = "send",
    Color = Palette.Purple,
    Callback = function()
        if reportTitle:gsub("%s+", "") == "" or reportDescription:gsub("%s+", "") == "" then
            notify("Missing information", "Add a title and description before submitting.", "alert-circle")
            return
        end

        notify(
            "Report form ready",
            "The report backend is not connected yet. Your text has not been sent anywhere.",
            "info"
        )
        print("[NOXIS REPORT PREVIEW]", reportCategory, reportTitle, reportDescription, reportSteps)
    end,
})

--// KEYBINDS
local KeybindsTab = addTab("Keybinds", "keyboard", Palette.Violet, "Custom keyboard shortcuts")
local KeybindSection = addSection(KeybindsTab, "MENU SHORTCUT", "The menu toggle works on keyboard-enabled devices")
KeybindSection:Keybind({
    Title = "Toggle UI",
    Desc = "Default: RightShift",
    Value = "RightShift",
    Callback = function(value)
        local keyCode = Enum.KeyCode[value]
        if keyCode then
            Window:SetToggleKey(keyCode)
            notify("Keybind updated", "Menu toggle: " .. value, "keyboard")
        end
    end,
})

local PlannedBinds = addSection(KeybindsTab, "MODULE SHORTCUTS", "Suggested defaults; assignments will be connected with each module")
PlannedBinds:Paragraph({
    Title = "Reserved shortcuts",
    Desc = "F1  •  Toggle Visuals\nF2  •  Murderer ESP\nF3  •  Sheriff ESP\nF4  •  Radar\nF5  •  Coin ESP",
})

--// SETTINGS
local SettingsTab = addTab("Settings", "settings", Palette.Muted, "Interface preferences")
local AppearanceSection = addSection(SettingsTab, "APPEARANCE", "Adjust the interface")
AppearanceSection:Slider({
    Title = "UI Scale",
    Desc = "Adjust the interface size",
    Step = 0.05,
    Value = {
        Min = 0.75,
        Max = 1.15,
        Default = 1,
    },
    Callback = function(value)
        pcall(function()
            Window:SetUIScale(value)
        end)
    end,
})

AppearanceSection:Toggle({
    Title = "Panel Background",
    Desc = "Show or hide the main panel background",
    Value = true,
    Callback = function(value)
        pcall(function()
            Window:SetPanelBackground(value)
        end)
    end,
})

local GeneralSection = addSection(SettingsTab, "GENERAL", "Basic interface controls")
GeneralSection:Button({
    Title = "Reset UI Scale",
    Icon = "maximize-2",
    Callback = function()
        pcall(function()
            Window:SetUIScale(1)
        end)
        notify("Settings", "UI scale reset to 100%.", "check-circle-2")
    end,
})

GeneralSection:Button({
    Title = "Destroy UI",
    Desc = "Close and remove the NOXIS interface",
    Icon = "x-circle",
    Color = Palette.Red,
    Callback = function()
        Window:Destroy()
    end,
})

--// ABOUT
local AboutTab = addTab("About", "info", Palette.Muted, "Version and project information")
local AboutSection = addSection(AboutTab, "NOXIS HUB", "Project information")
AboutSection:Paragraph({
    Title = "NOXIS HUB • MM2",
    Desc = "Version 0.1.1\nInterface: WindUI " .. tostring(WindUI.Version or "unknown") .. "\nTargets: Android + PC\nTheme: Midnight Violet",
})
AboutSection:Button({
    Title = "Copy WindUI Repository",
    Icon = "github",
    Callback = function()
        local repo = "https://github.com/Footagesus/WindUI"
        if setclipboard then
            setclipboard(repo)
            notify("Copied", "WindUI repository link copied.", "copy")
        else
            notify("WindUI Repository", repo, "github")
        end
    end,
})

notify("NOXIS HUB", "Combat controls layout loaded. Gameplay modules are not connected yet.", "sparkles")
print("[NOXIS] UI foundation + combat controls loaded | WindUI " .. tostring(WindUI.Version or "unknown"))
