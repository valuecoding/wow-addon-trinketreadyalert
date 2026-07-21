-- TrinketReadyAlert - PvP-Trinket-Alarm für Patch 11.1.5 (The War Within)
-- Autor: enjoymygripz


-- Addon-Variablen und Standardwerte
local addonName, TRA = ...
TRA.defaults = {
    sound = SOUNDKIT.READY_CHECK,
    soundName = "Ready Check",
    soundChannel = "SFX",
    showMessage = true,
    message = "Trinket Ready!",
    fontSize = 16,
    -- Position für die Nachricht
    position = {
        point = "CENTER",
        relativePoint = "CENTER",
        xOffset = 0,
        yOffset = 0
    }
}

-- Savedvariables laden oder erstellen
TrinketReadyAlertDB = TrinketReadyAlertDB or CopyTable(TRA.defaults)
-- Sicherstellen, dass die Position initialisiert ist (für Updates)
if not TrinketReadyAlertDB.position then
    TrinketReadyAlertDB.position = CopyTable(TRA.defaults.position)
end

-- Aktuelle PvP-Trinket-IDs (Ehre, Eroberung, Elite)
local PVP_TRINKET_IDS = {
    -- Medaillon (CC-Break)
    [216275] = true, -- Prized Gladiator's Medallion (Allianz)
    [216274] = true, -- Prized Gladiator's Medallion (Horde)
    [216279] = true, -- Prized Aspirant's Medallion (Honor)
    [216283] = true, -- Prized Gladiator's Medallion (Elite)
    -- Abzeichen (Stat-Burst)
    [216276] = true, -- Prized Gladiator's Badge of Ferocity (Conquest)
    [216280] = true, -- Prized Aspirant's Badge of Ferocity (Honor)
    [216284] = true, -- Prized Gladiator's Badge of Ferocity (Elite)
    -- Insignie (Stat-Procc)
    [216277] = true, -- Prized Gladiator's Insignia of Alacrity (Conquest)
    [216281] = true, -- Prized Aspirant's Insignia of Alacrity (Honor)
    [216285] = true, -- Prized Gladiator's Insignia of Alacrity (Elite)
    -- Emblem (HP-Buff)
    [216278] = true, -- Prized Gladiator's Emblem (Conquest)
    [216282] = true, -- Prized Aspirant's Emblem (Honor)
    [216286] = true, -- Prized Gladiator's Emblem (Elite)
    -- IDs Saison "Prized" – Aspirant (Honor)
    [229491] = true, -- Prized Aspirant's Badge of Ferocity
    [229492] = true, -- Prized Aspirant's Medallion
    [229493] = true, -- Prized Aspirant's Insignia of Alacrity
    [229494] = true, -- Prized Aspirant's Emblem
    [229495] = true, -- Prized Aspirant's Sigil of Adaptation (falls wieder eingeführt)
    -- IDs Saison "Prized" – Gladiator (Conquest / Elite)
    [229780] = true, -- Prized Gladiator's Badge of Ferocity
    [229781] = true, -- Prized Gladiator's Insignia of Alacrity
    [229782] = true, -- Prized Gladiator's Emblem
    [229783] = true, -- Prized Gladiator's Medallion
    [229784] = true, -- Prized Gladiator's Sigil of Adaptation
}

-- Verfügbare Sounds für das Dropdown-Menü
TRA.soundOptions = {
    { name = "Ready Check", id = 8960 }, -- SOUNDKIT.READY_CHECK
    { name = "Quest Complete", id = 878 }, -- SOUNDKIT.QUEST_COMPLETE
    { name = "Raid Warning", id = 8959 }, -- Korrekte Sound-ID für Raid Warning
    { name = "Auction Window", id = 877 }, -- SOUNDKIT.AUCTION_WINDOW_OPEN
    { name = "Interface Error", id = 882 }, -- Interface error sound
    { name = "Level Up", id = 888 } -- Level Up Sound (ehemals UI Alert)
}

-- Verfügbare Sound-Kanäle für das Dropdown-Menü
TRA.channelOptions = {
    { name = "Effekte (SFX)", value = "SFX" },
    { name = "Musik", value = "Music" },
    { name = "Umgebung", value = "Ambience" },
    { name = "Dialog", value = "Dialog" },
    { name = "Master", value = "Master" }
}

local TRINKET_SLOTS = {13, 14}
local trinketCooldowns = { [13] = 0, [14] = 0 }  -- Startzeit des Cooldowns
local trinketReadyState = { [13] = false, [14] = false }

-- Text-Frame für Trinket-Meldungen
local function CreateTrinketAlertFrame()
    if not TRA.alertFrame then
        TRA.alertFrame = CreateFrame("Frame", "TRA_AlertFrame", UIParent)
        TRA.alertFrame:SetFrameStrata("HIGH")
        TRA.alertFrame:SetSize(400, 30)
        
        -- Text für die Trinket-Meldung
        TRA.alertText = TRA.alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        TRA.alertText:SetPoint("CENTER", TRA.alertFrame, "CENTER", 0, 0)
        TRA.alertText:SetTextColor(1, 1, 0) -- Gelbe Farbe wie bei UIErrorsFrame
    end
    
    -- Position und Schriftgröße aktualisieren
    local pos = TrinketReadyAlertDB.position
    TRA.alertFrame:ClearAllPoints()
    TRA.alertFrame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.xOffset, pos.yOffset)
    TRA.alertText:SetFont(TRA.alertText:GetFont(), TrinketReadyAlertDB.fontSize, "OUTLINE")
    
    return TRA.alertFrame
end

local function IsPvPTrinket(slot)
    local itemID = GetInventoryItemID("player", slot)
    return itemID and PVP_TRINKET_IDS[itemID]
end

local function IsTrinketReady(slot)
    local start, duration, enable = GetInventoryItemCooldown("player", slot)
    return enable == 1 and start == 0
end

local function ShowTrinketAlert(message)
    local frame = CreateTrinketAlertFrame()
    TRA.alertText:SetText(message)
    frame:Show()
    
    -- Nach 3 Sekunden ausblenden
    C_Timer.After(3, function() 
        if frame then
            frame:Hide() 
        end
    end)
end

-- Neue Debug-Funktion
local function DebugPrint(message)
    local debugMode = true -- Auf false setzen, wenn keine Debug-Nachrichten mehr benötigt werden
    if debugMode then
        print("|cFF00FF00TrinketReadyAlert Debug:|r " .. message)
    end
end

local function CheckTrinkets()
    for _, slot in ipairs(TRINKET_SLOTS) do
        if IsPvPTrinket(slot) then
            local start, duration, enable = GetInventoryItemCooldown("player", slot)
            
            -- Debug-Ausgabe für Trinket-Status
            --DebugPrint(string.format("Slot %d: start=%d, duration=%d, enable=%d", slot, start or -1, duration or -1, enable or -1))
            
            if enable == 1 then  -- Trinket ist nutzbar (nicht disabled)
                -- Wenn Trinket gerade auf CD ging (Start > 0), speichern wir die CD-Startzeit
                if start > 0 and trinketCooldowns[slot] == 0 then
                    trinketCooldowns[slot] = start
                    trinketReadyState[slot] = false
                    --DebugPrint(string.format("Trinket Slot %d ist jetzt auf CD", slot))
                
                -- Wenn Trinket bereit ist (Start == 0) und vorher auf CD war
                elseif start == 0 and trinketCooldowns[slot] > 0 then
                    -- Trinket war auf CD und ist jetzt bereit
                    trinketCooldowns[slot] = 0
                    
                    if not trinketReadyState[slot] then
                        trinketReadyState[slot] = true
                        -- Sound abspielen und Benachrichtigung anzeigen
                        DebugPrint(string.format("Trinket in Slot %d ist jetzt bereit!", slot))
                        PlaySound(TrinketReadyAlertDB.sound, TrinketReadyAlertDB.soundChannel or "SFX")
                        if TrinketReadyAlertDB.showMessage then
                            ShowTrinketAlert(TrinketReadyAlertDB.message)
                        end
                    end
                end
            else
                -- Trinket ist nicht nutzbar oder nicht vorhanden
                trinketCooldowns[slot] = 0
                trinketReadyState[slot] = false
            end
        else
            -- Kein PvP-Trinket im Slot
            trinketCooldowns[slot] = 0
            trinketReadyState[slot] = false
        end
    end
end

-- Event-Frame erstellen
local f = CreateFrame("Frame")
f:RegisterEvent("SPELL_UPDATE_COOLDOWN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("BAG_UPDATE_COOLDOWN")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:RegisterEvent("UNIT_INVENTORY_CHANGED")  -- Wenn sich Items im Inventar ändern
f:RegisterEvent("ADDON_LOADED")

f:SetScript("OnEvent", function(self, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == addonName then
        -- Einstellungen initialisieren
        TRA.CreateGUI()
        DebugPrint("Addon geladen")
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        -- Reset der Cooldowns wenn Ausrüstung gewechselt wird
        local slot, hasItem = arg1, arg2
        if slot == 13 or slot == 14 then
            trinketCooldowns[slot] = 0
            trinketReadyState[slot] = false
            DebugPrint(string.format("Ausrüstung in Slot %d geändert", slot))
        end
        CheckTrinkets()
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- Reset aller Trinket-Status beim Betreten der Welt
        for _, slot in ipairs(TRINKET_SLOTS) do
            trinketCooldowns[slot] = 0
            trinketReadyState[slot] = false
        end
        C_Timer.After(2, CheckTrinkets)  -- Verzögerter Check
        DebugPrint("Spielwelt betreten, Trinket-Status zurückgesetzt")
    else
        -- Alle anderen Events lösen einfach einen Check aus
        CheckTrinkets()
    end
end)

-- Regelmäßiger Check, um sicherzustellen, dass der Cooldown korrekt erkannt wird
C_Timer.NewTicker(1, function()
    CheckTrinkets()
end)

-- Sound-Test-Funktion
function TRA.PlaySoundTest()
    -- Sichere Fehlerbehandlung für Sound abspielen
    local soundID = TrinketReadyAlertDB.sound
    local soundChannel = TrinketReadyAlertDB.soundChannel or "SFX"
    
    -- Versuche den Sound zu spielen, und fange etwaige Fehler ab
    local success = pcall(function()
        PlaySound(soundID, soundChannel)
    end)
    
    if not success then
        -- Fallback auf einen sicheren Sound, wenn der gewählte Sound nicht funktioniert
        PlaySound(8960, soundChannel) -- Ready Check Sound ist immer verfügbar
        print("|cFFFF0000TrinketReadyAlert:|r Der ausgewählte Sound konnte nicht abgespielt werden. Bitte wähle einen anderen Sound.")
    end
    
    if TrinketReadyAlertDB.showMessage then
        -- Zeige Test-Meldung im eigenen Frame
        ShowTrinketAlert(TrinketReadyAlertDB.message)
    end
end

-- Funktion zum Anzeigen der Nachricht
function TRA.ShowMessage(message, fontSize)
    message = message or TrinketReadyAlertDB.message
    fontSize = fontSize or TrinketReadyAlertDB.fontSize
    
    if not TRA.previewFrame then
        -- Erstelle einen Frame für die Vorschau
        TRA.previewFrame = CreateFrame("Frame", "TRA_PreviewFrame", UIParent)
        TRA.previewFrame:SetFrameStrata("HIGH")
        TRA.previewFrame:SetSize(400, 30)
        TRA.previewFrame:SetMovable(true)
        TRA.previewFrame:EnableMouse(true)
        
        -- Text für die Vorschau
        TRA.previewText = TRA.previewFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        TRA.previewText:SetPoint("CENTER", TRA.previewFrame, "CENTER", 0, 0)
        
        -- Sicherstellen, dass die Position existiert, bevor wir darauf zugreifen
        if not TrinketReadyAlertDB.position then
            TrinketReadyAlertDB.position = CopyTable(TRA.defaults.position)
        end
        
        -- Positionieren gemäß gespeicherter Position
        local pos = TrinketReadyAlertDB.position
        TRA.previewFrame:ClearAllPoints()
        TRA.previewFrame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.xOffset, pos.yOffset)
        
        -- Move Button zum Verschieben des Textes
        TRA.moveButton = CreateFrame("Button", "TRA_MoveButton", TRA.previewFrame)
        TRA.moveButton:SetAllPoints(TRA.previewFrame)
        TRA.moveButton:SetScript("OnMouseDown", function(self, button)
            if button == "LeftButton" then
                TRA.previewFrame:StartMoving()
            end
        end)
        TRA.moveButton:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" then
                TRA.previewFrame:StopMovingOrSizing()
                -- Position speichern
                local point, _, relativePoint, xOffset, yOffset = TRA.previewFrame:GetPoint()
                TrinketReadyAlertDB.position.point = point
                TrinketReadyAlertDB.position.relativePoint = relativePoint
                TrinketReadyAlertDB.position.xOffset = xOffset
                TrinketReadyAlertDB.position.yOffset = yOffset
            end
        end)
        TRA.moveButton:Hide()
    end
    
    -- Text und Schriftgröße aktualisieren
    TRA.previewText:SetText(message)
    TRA.previewText:SetFont(TRA.previewText:GetFont(), fontSize, "OUTLINE")
    TRA.previewText:SetTextColor(1, 1, 0) -- Gelbe Farbe wie bei UIErrorsFrame
    
    -- Frame anzeigen und nach 3 Sekunden ausblenden
    TRA.previewFrame:Show()
    C_Timer.After(3, function() 
        if TRA.previewFrame and not TRA.moveButton:IsShown() then
            TRA.previewFrame:Hide() 
        end
    end)
end

-- GUI für TrinketReadyAlert erstellen
function TRA.CreateGUI()
    -- Hauptfenster erstellen
    local frame = CreateFrame("Frame", "TrinketReadyAlertFrame", UIParent, "BackdropTemplate")
    frame:SetSize(480, 480) -- Noch größer für mehr Platz
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop({
        bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
        edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    
    -- Titel hinzufügen
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -20)
    title:SetText("TrinketReadyAlert Einstellungen")
    
    -- Schließen-Button
    local closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    closeButton:SetPoint("TOPRIGHT", -5, -5)
    closeButton:SetScript("OnClick", function() frame:Hide() end)
    
    -- Sound-Label und Dropdown
    local soundLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    soundLabel:SetPoint("TOPLEFT", 20, -60)
    soundLabel:SetText("Sound-Effekt:")
    
    local soundDropdown = CreateFrame("Frame", "TRA_SoundDropdown", frame, "UIDropDownMenuTemplate")
    soundDropdown:SetPoint("LEFT", soundLabel, "RIGHT", 10, 0)
    UIDropDownMenu_SetWidth(soundDropdown, 150)
    
    -- Sound-Test-Button neben Sound-Dropdown
    local soundTestButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    soundTestButton:SetSize(80, 22)
    soundTestButton:SetPoint("LEFT", soundDropdown, "RIGHT", 5, 0)
    soundTestButton:SetText("Testen")
    soundTestButton:SetScript("OnClick", function() TRA.PlaySoundTest() end)
    
    -- Sound-Kanal Label und Dropdown
    local channelLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    channelLabel:SetPoint("TOPLEFT", soundLabel, "BOTTOMLEFT", 0, -30)
    channelLabel:SetText("Sound-Kanal:")
    
    local channelDropdown = CreateFrame("Frame", "TRA_ChannelDropdown", frame, "UIDropDownMenuTemplate")
    channelDropdown:SetPoint("LEFT", channelLabel, "RIGHT", 10, 0)
    UIDropDownMenu_SetWidth(channelDropdown, 150)
    
    -- Kanal-Test-Button neben Kanal-Dropdown
    local channelTestButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    channelTestButton:SetSize(80, 22)
    channelTestButton:SetPoint("LEFT", channelDropdown, "RIGHT", 5, 0)
    channelTestButton:SetText("Testen")
    channelTestButton:SetScript("OnClick", function() TRA.PlaySoundTest() end)
    
    -- Aktuellen Sound-Wert anzeigen
    local function UpdateSoundDropdownText()
        for _, option in ipairs(TRA.soundOptions) do
            if option.id == TrinketReadyAlertDB.sound then
                UIDropDownMenu_SetText(soundDropdown, option.name)
                break
            end
        end
    end
    UpdateSoundDropdownText()
    
    -- Aktuellen Kanal-Wert anzeigen
    local function UpdateChannelDropdownText()
        for _, option in ipairs(TRA.channelOptions) do
            if option.value == TrinketReadyAlertDB.soundChannel then
                UIDropDownMenu_SetText(channelDropdown, option.name)
                break
            end
        end
    end
    UpdateChannelDropdownText()
    
    -- Sound-Dropdown-Menü initialisieren
    UIDropDownMenu_Initialize(soundDropdown, function(self, level)
        local radioGroup = "SoundOptionsRadioGroup"
        for _, option in ipairs(TRA.soundOptions) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.name
            info.value = option.id
            info.func = function(self)
                TrinketReadyAlertDB.sound = self.value
                TrinketReadyAlertDB.soundName = self.text
                UpdateSoundDropdownText()
                CloseDropDownMenus()
            end
            info.checked = (option.id == TrinketReadyAlertDB.sound)
            -- Eindeutige Radio-Buttons für jede Option
            info.isRadio = true
            info.radioGroup = radioGroup
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    
    -- Kanal-Dropdown-Menü initialisieren
    UIDropDownMenu_Initialize(channelDropdown, function(self, level)
        local radioGroup = "ChannelOptionsRadioGroup"
        for _, option in ipairs(TRA.channelOptions) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = option.name
            info.value = option.value
            info.func = function(self)
                TrinketReadyAlertDB.soundChannel = self.value
                UpdateChannelDropdownText()
                CloseDropDownMenus()
            end
            info.checked = (option.value == TrinketReadyAlertDB.soundChannel)
            -- Eindeutige Radio-Buttons für jede Option
            info.isRadio = true
            info.radioGroup = radioGroup
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    
    -- Checkbox für Nachrichtenanzeige
    local showMessageCheckbox = CreateFrame("CheckButton", "TRA_ShowMessageCheckbox", frame, "UICheckButtonTemplate")
    showMessageCheckbox:SetPoint("TOPLEFT", channelLabel, "BOTTOMLEFT", 0, -35)
    showMessageCheckbox.text:SetText("Text-Benachrichtigung anzeigen")
    showMessageCheckbox:SetChecked(TrinketReadyAlertDB.showMessage)
    showMessageCheckbox:SetScript("OnClick", function(self)
        TrinketReadyAlertDB.showMessage = self:GetChecked()
    end)
    
    -- Texteingabe für benutzerdefinierte Nachricht
    local messageLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    messageLabel:SetPoint("TOPLEFT", showMessageCheckbox, "BOTTOMLEFT", 0, -15)
    messageLabel:SetText("Benachrichtigungstext:")
    
    local messageBox = CreateFrame("EditBox", "TRA_MessageInput", frame, "InputBoxTemplate")
    messageBox:SetSize(200, 20)
    messageBox:SetPoint("TOPLEFT", messageLabel, "BOTTOMLEFT", 5, -5)
    messageBox:SetText(TrinketReadyAlertDB.message)
    messageBox:SetAutoFocus(false)
    messageBox:SetScript("OnEnterPressed", function(self)
        TrinketReadyAlertDB.message = self:GetText()
        self:ClearFocus()
        TRA.ShowMessage() -- Vorschau aktualisieren
    end)
    messageBox:SetScript("OnEscapePressed", function(self)
        self:SetText(TrinketReadyAlertDB.message)
        self:ClearFocus()
    end)
    
    -- Slider für Schriftgröße
    local fontSizeLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fontSizeLabel:SetPoint("TOPLEFT", messageBox, "BOTTOMLEFT", -5, -20)
    fontSizeLabel:SetText("Schriftgröße:")
    
    local fontSizeSlider = CreateFrame("Slider", "TRA_FontSizeSlider", frame, "OptionsSliderTemplate")
    fontSizeSlider:SetSize(200, 20)
    fontSizeSlider:SetPoint("TOPLEFT", fontSizeLabel, "BOTTOMLEFT", 0, -15)
    fontSizeSlider:SetMinMaxValues(10, 30)
    fontSizeSlider:SetValueStep(1)
    fontSizeSlider:SetValue(TrinketReadyAlertDB.fontSize)
    fontSizeSlider:SetObeyStepOnDrag(true)
    getglobal(fontSizeSlider:GetName() .. "Low"):SetText("10")
    getglobal(fontSizeSlider:GetName() .. "High"):SetText("30")
    getglobal(fontSizeSlider:GetName() .. "Text"):SetText("Schriftgröße: " .. TrinketReadyAlertDB.fontSize)
    fontSizeSlider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        TrinketReadyAlertDB.fontSize = value
        getglobal(self:GetName() .. "Text"):SetText("Schriftgröße: " .. value)
        TRA.ShowMessage() -- Vorschau aktualisieren
    end)
    
    -- Vorschau-Button
    local previewButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    previewButton:SetSize(120, 22)
    previewButton:SetPoint("TOPLEFT", fontSizeSlider, "BOTTOMLEFT", 0, -25)
    previewButton:SetText("Vorschau")
    previewButton:SetScript("OnClick", function() 
        TRA.ShowMessage() 
    end)
    
    -- Position-Button
    local positionButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    positionButton:SetSize(120, 22)
    positionButton:SetPoint("LEFT", previewButton, "RIGHT", 10, 0)
    positionButton:SetText("Position ändern")
    
    -- Positionstext
    local positionText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    positionText:SetPoint("TOPLEFT", previewButton, "BOTTOMLEFT", 0, -15)
    
    -- Sicherstellen, dass die Position existiert, bevor wir darauf zugreifen
    if not TrinketReadyAlertDB.position then
        TrinketReadyAlertDB.position = CopyTable(TRA.defaults.position)
    end
    
    positionText:SetText("Position: " .. TrinketReadyAlertDB.position.point .. " (" .. 
                         math.floor(TrinketReadyAlertDB.position.xOffset) .. ", " .. 
                         math.floor(TrinketReadyAlertDB.position.yOffset) .. ")")
    
    -- Position ändern
    positionButton:SetScript("OnClick", function()
        -- Sicherstellen, dass TRA.previewFrame existiert und damit auch TRA.moveButton
        TRA.ShowMessage()
        
        if TRA.moveButton:IsShown() then
            -- Position sichern und Button ausblenden
            TRA.moveButton:Hide()
            positionButton:SetText("Position ändern")
            
            -- Position anzeigen
            positionText:SetText("Position: " .. TrinketReadyAlertDB.position.point .. " (" .. 
                               math.floor(TrinketReadyAlertDB.position.xOffset) .. ", " .. 
                               math.floor(TrinketReadyAlertDB.position.yOffset) .. ")")
            
            if TRA.previewFrame then
                TRA.previewFrame:Hide()
            end
        else
            -- Zeige den Positionierungs-Modus an
            TRA.moveButton:Show()
            positionButton:SetText("Position speichern")
        end
    end)
    
    -- Reset-Button
    local resetButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    resetButton:SetSize(120, 22)
    resetButton:SetPoint("BOTTOMRIGHT", -20, 50) -- Höher positionieren
    resetButton:SetText("Zurücksetzen")
    resetButton:SetScript("OnClick", function()
        TrinketReadyAlertDB = CopyTable(TRA.defaults)
        ReloadUI()
    end)
    
    -- Speichern-Button
    local saveButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    saveButton:SetSize(120, 22)
    saveButton:SetPoint("RIGHT", resetButton, "LEFT", -10, 0)
    saveButton:SetText("Schließen")
    saveButton:SetScript("OnClick", function() 
        -- Sicherstellen, dass der Positionierungs-Modus beendet ist
        if TRA.moveButton and TRA.moveButton:IsShown() then
            TRA.moveButton:Hide()
        end
        if TRA.previewFrame then
            TRA.previewFrame:Hide()
        end
        frame:Hide() 
    end)
    
    -- Credits hinzufügen
    local creditsText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    creditsText:SetPoint("BOTTOM", 0, 20) -- Zentriert am unteren Rand
    creditsText:SetTextColor(0.4, 0.25, 0.65) -- Twitch-Lila Farbe
    creditsText:SetText("c0ded by twitch.tv/petergripihn")
    
    -- Funktion zum Anzeigen des Fensters
    function TRA.ShowGUI()
        frame:Show()
    end
end

-- Slash-Command zum Öffnen der GUI
SLASH_TRINKETREADYALERT1 = "/tra"
SLASH_TRINKETREADYALERT2 = "/trinketalert"
SlashCmdList["TRINKETREADYALERT"] = function(msg)
    TRA.ShowGUI()
end 