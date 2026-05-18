local Pickup = {
    Properties = {
        ItemName     = { default = "Gold Coin", description = "Name of this item" },
        PickupRange  = { default = 2.0, description = "Distance to show prompt" },
        PlayerEntity = { default = EntityId(), description = "Drag your Player entity here" },
        SoundEntity  = { default = EntityId(), description = "Drag PickupSound entity here" },
    }
}

function Pickup:OnActivate()
    self.isPlayerInside = false
    self.collected      = false

    self.tickHandler  = TickBus.Connect(self)
    self.inputHandler = InputEventNotificationBus.Connect(self, InputEventNotificationId("interact"))

    Debug.Log("[Pickup] " .. self.Properties.ItemName .. " activated")
end

function Pickup:OnDeactivate()
    if self.tickHandler  then self.tickHandler:Disconnect()  end
    if self.inputHandler then self.inputHandler:Disconnect() end
end

function Pickup:OnTick(dt, time)
    if self.collected then return end

    local playerEntityId = self.Properties.PlayerEntity
    if not playerEntityId:IsValid() then return end

    local itemPos   = TransformBus.Event.GetWorldTranslation(self.entityId)
    local playerPos = TransformBus.Event.GetWorldTranslation(playerEntityId)

    local diff    = itemPos - playerPos
    local distSq  = diff:Dot(diff)
    local rangeSq = self.Properties.PickupRange * self.Properties.PickupRange

    local wasInside     = self.isPlayerInside
    self.isPlayerInside = (distSq <= rangeSq)

    if self.isPlayerInside and not wasInside then
        Debug.Log("[Pickup] Player in range - Press E to collect " .. self.Properties.ItemName)
        GameplayNotificationBus.Event.OnEventBegin(
            GameplayNotificationId(playerEntityId, "ShowPickupPrompt", "float"), 1.0)

    elseif not self.isPlayerInside and wasInside then
        Debug.Log("[Pickup] Player out of range")
        GameplayNotificationBus.Event.OnEventBegin(
            GameplayNotificationId(playerEntityId, "HidePickupPrompt", "float"), 0.0)
    end
end

function Pickup:OnPressed(value)
    local id   = InputEventNotificationBus.GetCurrentBusId()
    local name = id.actionNameCrc

    if name == Crc32("interact") and self.isPlayerInside and not self.collected then
        self.collected = true
        local playerEntityId = self.Properties.PlayerEntity
        Debug.Log("[Pickup] Collected: " .. self.Properties.ItemName)

        -- Play bell sound
        local soundEntityId = self.Properties.SoundEntity
        if soundEntityId:IsValid() then
            MiniAudioPlaybackRequestBus.Event.Play(soundEntityId)
            Debug.Log("[Pickup] Playing pickup sound")
        else
            Debug.Log("[Pickup] No sound entity assigned")
        end

        GameplayNotificationBus.Event.OnEventBegin(
            GameplayNotificationId(playerEntityId, "ItemCollected", "float"), 1.0)
        GameplayNotificationBus.Event.OnEventBegin(
            GameplayNotificationId(playerEntityId, "HidePickupPrompt", "float"), 0.0)

        GameEntityContextRequestBus.Broadcast.DestroyGameEntityAndDescendants(self.entityId)
    end
end

function Pickup:OnHeld(value)
end

function Pickup:OnReleased(value)
end

return Pickup