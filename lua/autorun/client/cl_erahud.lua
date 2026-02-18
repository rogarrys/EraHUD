--[[
    EraHUD — DHTML Heads-Up Display
    Matches EraCompanies aesthetics.
]]

local HTML_PATH = "EraHUD/html/hud.html"

EraHUD = EraHUD or {}
EraHUD.Panel = EraHUD.Panel or nil

-- ──── Configuration ────
local HIDE_ELEMENTS = {
    ["CHudHealth"] = true,
    ["CHudBattery"] = true,
    ["CHudSuitPower"] = true,
    ["DarkRP_HUD"] = true,
    ["DarkRP_EntityDisplay"] = true,
    ["DarkRP_Hungermod"] = true,
}

hook.Add("HUDShouldDraw", "EraHUD_HideDefault", function(name)
    if HIDE_ELEMENTS[name] then return false end
end)

-- ──── Lifecycle ────

function EraHUD.Init()
    if IsValid(EraHUD.Panel) then EraHUD.Panel:Remove() end

    EraHUD.Panel = vgui.Create("DHTML")
    EraHUD.Panel:SetSize(ScrW(), ScrH())
    EraHUD.Panel:SetPos(0, 0)
    EraHUD.Panel:SetMouseInputEnabled(false)
    EraHUD.Panel:SetKeyboardInputEnabled(false)
    
    -- Load the HTML file
    local html = file.Read(HTML_PATH, "DATA") or file.Read(HTML_PATH, "GAME")
    if html then
        EraHUD.Panel:SetHTML(html)
    else
        -- Fallback if file not found (dev path)
        print("[EraHUD] Warning: Could not find " .. HTML_PATH)
        -- Attempt to find in addon/EraHUD/html/hud.html
        local altPath = "addons/erahud/html/hud.html"
        EraHUD.Panel:OpenURL("asset://garrysmod/" .. altPath)
    end

    print("[EraHUD] Minimalist DHTML HUD Initialised.")
end

-- ──── Data Bridge ────

local lastMoney = -1
local lastHP = -1
local lastAR = -1
local lastFood = -1
local lastJob = ""
local lastCompany = ""

local function UpdateHUD()
    if not IsValid(EraHUD.Panel) then return end
    if EraHUD.Panel:IsLoading() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local hp = ply:Health()
    local ar = ply:Armor()
    local money = (ply.getDarkRPVar and ply:getDarkRPVar("money")) or 0
    local job = (ply.getDarkRPVar and ply:getDarkRPVar("job")) or "Citoyen"
    local food = (ply.getDarkRPVar and ply:getDarkRPVar("Energy"))

    -- Get company name from EraCompanies if available
    local company = ""
    if EraCompanies and EraCompanies.State and EraCompanies.State.company then
        company = EraCompanies.State.company.name or ""
    end

    -- Update only if values changed to save bridge traffic
    if hp ~= lastHP or ar ~= lastAR or money ~= lastMoney or job ~= lastJob or food ~= lastFood or company ~= lastCompany then
        lastHP, lastAR, lastMoney, lastJob, lastFood, lastCompany = hp, ar, money, job, food, company

        local data = {
            hp = hp,
            ar = ar,
            money = money,
            job = job,
            food = food,
            company = company
        }
        
        local json = util.TableToJSON(data)
        EraHUD.Panel:RunJavascript("if(window.updateHUD) updateHUD(" .. json .. ");")
    end
end

timer.Create("EraHUD_Update", 0.2, 0, UpdateHUD)

-- Initial run
hook.Add("InitPostEntity", "EraHUD_Start", function()
    EraHUD.Init()
end)

-- Reload support (for development)
if IsValid(LocalPlayer()) then
    EraHUD.Init()
end
