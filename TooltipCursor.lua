local addonName, ns = ...

hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
    if TooltipCursorDB and TooltipCursorDB.enabled then
        tooltip:SetOwner(parent or UIParent, "ANCHOR_CURSOR")
    end
end)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddonName)
    if loadedAddonName ~= addonName then
        return
    end

    if type(TooltipCursorDB) ~= "table" then
        TooltipCursorDB = {}
    end
    if TooltipCursorDB.enabled == nil then
        TooltipCursorDB.enabled = true
    end
    if TooltipCursorDB.minimapAngle == nil then
        TooltipCursorDB.minimapAngle = 45
    end

    local button = CreateFrame("Button", "TooltipCursorMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForDrag("LeftButton")

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(24, 24)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\AddOns\\TooltipCursor\\TooltipIcon.png")
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local function updateButton()
        if TooltipCursorDB.enabled then
            icon:SetDesaturated(false)
            icon:SetVertexColor(1, 1, 1)
        else
            icon:SetDesaturated(true)
            icon:SetVertexColor(0.5, 0.5, 0.5)
        end
    end

    local minimapShapes = {
        ROUND = {true, true, true, true},
        SQUARE = {false, false, false, false},
        ["CORNER-TOPLEFT"] = {false, false, false, true},
        ["CORNER-TOPRIGHT"] = {false, false, true, false},
        ["CORNER-BOTTOMLEFT"] = {false, true, false, false},
        ["CORNER-BOTTOMRIGHT"] = {true, false, false, false},
        ["SIDE-LEFT"] = {false, true, false, true},
        ["SIDE-RIGHT"] = {true, false, true, false},
        ["SIDE-TOP"] = {false, false, true, true},
        ["SIDE-BOTTOM"] = {true, true, false, false},
        ["TRICORNER-TOPLEFT"] = {false, true, true, true},
        ["TRICORNER-TOPRIGHT"] = {true, false, true, true},
        ["TRICORNER-BOTTOMLEFT"] = {true, true, false, true},
        ["TRICORNER-BOTTOMRIGHT"] = {true, true, true, false},
    }

    local function updateMinimapPosition()
        local angle = math.rad(TooltipCursorDB.minimapAngle)
        local x, y = math.cos(angle), math.sin(angle)
        local quadrant = 1
        if x < 0 then
            quadrant = quadrant + 1
        end
        if y > 0 then
            quadrant = quadrant + 2
        end

        local width = Minimap:GetWidth() / 2 + 5
        local height = Minimap:GetHeight() / 2 + 5
        local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
        local shapeData = minimapShapes[shape] or minimapShapes.ROUND

        if shapeData[quadrant] then
            x, y = x * width, y * height
        else
            x = math.max(-width, math.min(x * (math.sqrt(2 * width ^ 2) - 10), width))
            y = math.max(-height, math.min(y * (math.sqrt(2 * height ^ 2) - 10), height))
        end

        button:ClearAllPoints()
        button:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end

    local function showButtonTooltip()
        GameTooltip:SetOwner(button, "ANCHOR_LEFT")
        GameTooltip:SetText("Tooltip Cursor")
        GameTooltip:AddLine(TooltipCursorDB.enabled and "Enabled" or "Disabled", 1, 1, 1)
        if ns.KillSummary then GameTooltip:AddLine(ns.KillSummary(), 1, 0.82, 0) end
        GameTooltip:AddLine("Click to toggle", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Drag to move", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end

    button:SetScript("OnClick", function()
        TooltipCursorDB.enabled = not TooltipCursorDB.enabled
        updateButton()
        if GameTooltip:GetOwner() == button then
            showButtonTooltip()
        end
    end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local minimapX, minimapY = Minimap:GetCenter()
            local cursorX, cursorY = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cursorX, cursorY = cursorX / scale, cursorY / scale
            TooltipCursorDB.minimapAngle = math.deg(math.atan2(cursorY - minimapY, cursorX - minimapX)) % 360
            updateMinimapPosition()
        end)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", showButtonTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)

    updateButton()
    updateMinimapPosition()
    eventFrame:UnregisterEvent("ADDON_LOADED")
end)
