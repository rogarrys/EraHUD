--[[
    EraHUD — Custom Weapon Selector
    Premium GMod Weapon Selection matching EraStyle.
]]

local HTML_PATH = "EraHUD/html/selector.html"

EraHUD = EraHUD or {}
EraHUD.Selector = EraHUD.Selector or nil

-- ──── Configuration ────
local SELECTOR_DELAY = 1.5 -- Seconds to hide after inactivity
local SWEEP_DELAY = 0.3 -- Delay before actually selecting the weapon

-- ──── State ────
local isOpen = false
local curIndex = 1
local weaponList = {}
local lastKeyTime = 0

-- ──── UI Lifecycle ────

function EraHUD.InitSelector()
    if IsValid(EraHUD.Selector) then EraHUD.Selector:Remove() end

    EraHUD.Selector = vgui.Create("DHTML")
    EraHUD.Selector:SetSize(ScrW(), 600)
    EraHUD.Selector:SetPos(0, 0)
    EraHUD.Selector:SetMouseInputEnabled(false)
    EraHUD.Selector:SetKeyboardInputEnabled(false)
    
    local html = file.Read(HTML_PATH, "DATA") or file.Read(HTML_PATH, "GAME")
    if html then
        EraHUD.Selector:SetHTML(html)
    else
        -- Fallback
        local altPath = "addons/erahud/html/selector.html"
        EraHUD.Selector:OpenURL("asset://garrysmod/" .. altPath)
    end
end

-- ──── Logic ────

local function GetWeaponList()
    local ply = LocalPlayer()
    if not IsValid(ply) then return {} end

    local guns = ply:GetWeapons()
    local list = {}
    
    -- Filter and sort by Slot and SlotPos
    table.sort(guns, function(a, b)
        if a:GetSlot() ~= b:GetSlot() then
            return a:GetSlot() < b:GetSlot()
        end
        return a:GetSlotPos() < b:GetSlotPos()
    end)

    for i, wep in ipairs(guns) do
        local name = wep:GetPrintName() or wep:GetClass()
        if name:StartWith("#") then
            name = language.GetPhrase(name)
        end

        table.insert(list, {
            name = name,
            class = wep:GetClass(),
            slot = wep:GetSlot(),
            pos = wep:GetSlotPos(),
            icon = "asset://garrysmod/materials/gui/weapons/" .. wep:GetClass() .. ".png"
        })
    end

    return list
end

local function UpdateSelectorUI()
    if not IsValid(EraHUD.Selector) then return end
    
    local data = {
        weapons = weaponList,
        index = curIndex - 1 -- JS 0-indexed
    }

    local json = util.TableToJSON(data)
    EraHUD.Selector:RunJavascript("if(window.updateSelector) window.updateSelector(" .. json .. ");")
    
    -- Play a satisfying soft tick sound
    surface.PlaySound("UI/buttonrollover.wav")
end

local function SelectWeapon()
    if not isOpen then return end
    local wepData = weaponList[curIndex]
    if not wepData then 
        isOpen = false
        return 
    end
    
    local ply = LocalPlayer()
    local wep = ply:GetWeapon(wepData.class)
    if IsValid(wep) then
        input.SelectWeapon(wep)
    end
    
    isOpen = false
end

-- ──── Hooks ────

hook.Add("HUDShouldDraw", "EraHUD_HideSelector", function(name)
    if name == "CHudWeaponSelection" then return false end
end)

hook.Add("PlayerBindPress", "EraHUD_SelectorBinds", function(ply, bind, pressed)
    if not pressed then return end

    -- Normalize binds
    bind = bind:lower()

    if not (bind:find("invnext") or bind:find("invprev") or bind:find("slot") or (bind == "+attack" and isOpen)) then
        return
    end

    local list = GetWeaponList()
    if #list == 0 then return end

    local newIndex = curIndex

    -- If the menu was closed, find the current weapon index first
    if not isOpen then
        local activeWep = ply:GetActiveWeapon()
        if IsValid(activeWep) then
            for i, w in ipairs(list) do
                if w.class == activeWep:GetClass() then
                    curIndex = i
                    newIndex = i
                    break
                end
            end
        end
    end

    if bind:find("invnext") then
        isOpen = true
        newIndex = curIndex + 1
        if newIndex > #list then newIndex = 1 end
    elseif bind:find("invprev") then
        isOpen = true
        newIndex = curIndex - 1
        if newIndex < 1 then newIndex = #list end
    elseif bind:find("slot") then
        local slot = tonumber(bind:match("slot(%d+)"))
        if slot then
            isOpen = true
            -- Cycle through weapons in that slot if already open
            local startSearch = 1
            if isOpen and list[curIndex] and list[curIndex].slot == (slot - 1) then
                startSearch = curIndex + 1
            end

            local found = false
            for i = startSearch, #list do
                if list[i].slot == (slot - 1) then
                    newIndex = i
                    found = true
                    break
                end
            end

            if not found then -- Wrap around for the same slot
                for i = 1, startSearch - 1 do
                    if list[i].slot == (slot - 1) then
                        newIndex = i
                        found = true
                        break
                    end
                end
            end
        end
    elseif bind == "+attack" and isOpen then
        SelectWeapon()
        return true -- Block attack while selecting
    end

    if isOpen then
        curIndex = newIndex
        weaponList = list
        UpdateSelectorUI()
        
        -- Auto-select timer (reset every time)
        timer.Create("EraHUD_AutoSelect", 0.8, 1, function()
            SelectWeapon()
        end)

        return true -- Block default behavior
    end
end)

-- Reload / Start
if IsValid(LocalPlayer()) then
    EraHUD.InitSelector()
end
hook.Add("InitPostEntity", "EraHUD_SelectorInit", function()
    EraHUD.InitSelector()
end)
