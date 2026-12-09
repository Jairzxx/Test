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
    Desc = "Version 0.1.0\nInterface: WindUI " .. tostring(WindUI.Version or "unknown") .. "\nTargets: Android + PC\nTheme: Midnight Violet",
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

notify("NOXIS HUB", "UI foundation loaded. Modules are being built next.", "sparkles")
print("[NOXIS] UI foundation loaded | WindUI " .. tostring(WindUI.Version or "unknown"))
