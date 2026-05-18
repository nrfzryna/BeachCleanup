local HUD = {
    Properties = {
        PlayerEntity   = { default = EntityId(), description = "Drag Player entity here" },
        WinThreshold   = { default = 10, description = "Total items needed to win" },
    }
}

function HUD:OnActivate()
    self.canvasEntityId    = nil
    self.winCanvasEntityId = nil
    self.collectedCount    = 0
    self.pendingPrompt     = nil
    self.pendingCollect    = 0

    self.tickHandler = TickBus.Connect(self)

    local pid = self.Properties.PlayerEntity
    self.showPromptHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(pid, "ShowPickupPrompt", "float"))
    self.hidePromptHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(pid, "HidePickupPrompt", "float"))
    self.itemCollectedHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(pid, "ItemCollected", "float"))
    self.winHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(pid, "ShowWinScreen", "float"))

    Debug.Log("[HUD] Activated")
end

function HUD:OnTick(dt, time)
    -- Try to get GameHUD canvas
    if self.canvasEntityId == nil then
        local c = UiCanvasRefBus.Event.GetCanvas(self.entityId)
        if c == nil or not c:IsValid() then
            c = UiCanvasAssetRefBus.Event.GetCanvas(self.entityId)
        end
        if c ~= nil and c:IsValid() then
            self.canvasEntityId = c
            Debug.Log("[HUD] GameHUD canvas acquired")
            self:SetElementEnabled("PromptText", false)
            self:SetElementText("CollectedText", "Collected: 0 / " .. tostring(self.Properties.WinThreshold))
            if self.pendingPrompt == "show" then
                self:SetElementEnabled("PromptText", true)
            end
            if self.pendingCollect > 0 then
                self:SetElementText("CollectedText", "Collected: " .. tostring(self.collectedCount) .. " / " .. tostring(self.Properties.WinThreshold))
            end
        end
    end

    -- Load win screen canvas when needed
    if self.showWinPending and self.winCanvasEntityId == nil then
        self.winCanvasEntityId = UiCanvasManagerBus.Broadcast.LoadCanvas("WinScreen.uicanvas")
        if self.winCanvasEntityId ~= nil then
            Debug.Log("[HUD] Win screen shown!")
            self.showWinPending = false
        end
    end
end

function HUD:OnDeactivate()
    if self.tickHandler          then self.tickHandler:Disconnect()          end
    if self.showPromptHandler    then self.showPromptHandler:Disconnect()    end
    if self.hidePromptHandler    then self.hidePromptHandler:Disconnect()    end
    if self.itemCollectedHandler then self.itemCollectedHandler:Disconnect() end
    if self.winHandler           then self.winHandler:Disconnect()           end

    if self.winCanvasEntityId ~= nil then
        UiCanvasManagerBus.Broadcast.UnloadCanvas(self.winCanvasEntityId)
    end
end

function HUD:SetElementEnabled(elementName, enabled)
    if self.canvasEntityId == nil then return end
    local elem = UiCanvasBus.Event.FindElementByName(self.canvasEntityId, elementName)
    if elem ~= nil and elem:IsValid() then
        UiElementBus.Event.SetIsEnabled(elem, enabled)
    else
        Debug.Log("[HUD] Element not found: " .. elementName)
    end
end

function HUD:SetElementText(elementName, text)
    if self.canvasEntityId == nil then return end
    local elem = UiCanvasBus.Event.FindElementByName(self.canvasEntityId, elementName)
    if elem ~= nil and elem:IsValid() then
        UiTextBus.Event.SetText(elem, text)
    else
        Debug.Log("[HUD] Element not found: " .. elementName)
    end
end

function HUD:OnEventBegin(value)
    local busId = GameplayNotificationBus.GetCurrentBusId()

    if busId.actionNameCrc == Crc32("ShowPickupPrompt") then
        self.pendingPrompt = "show"
        self:SetElementEnabled("PromptText", true)

    elseif busId.actionNameCrc == Crc32("HidePickupPrompt") then
        self.pendingPrompt = "hide"
        self:SetElementEnabled("PromptText", false)

    elseif busId.actionNameCrc == Crc32("ItemCollected") then
        self.collectedCount  = self.collectedCount + 1
        self.pendingCollect  = self.pendingCollect + 1
        Debug.Log("[HUD] Collected: " .. tostring(self.collectedCount))
        self:SetElementText("CollectedText",
            "Collected: " .. tostring(self.collectedCount) .. " / " .. tostring(self.Properties.WinThreshold))

    elseif busId.actionNameCrc == Crc32("ShowWinScreen") then
        Debug.Log("[HUD] Win condition triggered!")
        self.showWinPending = true
    end
end

function HUD:OnEventUpdating(value)
end

function HUD:OnEventEnd(value)
end

return HUD