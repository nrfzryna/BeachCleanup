local PlayerController = {
    Properties = {
        MoveSpeed    = { default = 5.0, description = "m/s" },
        RotateSpeed  = { default = 180.0, description = "deg/s" },
        WinThreshold = { default = 10, description = "Items needed to win" },
    }
}

function PlayerController:OnActivate()
    self.moveDir       = Vector3(0, 0, 0)
    self.yaw           = 0.0
    self.itemCount     = 0
    self.gameWon       = false
    self.gameStarted   = false  -- frozen until start screen dismissed
    self.showingPrompt = false

    self.fwdHandler  = InputEventNotificationBus.Connect(self, InputEventNotificationId("move_forward"))
    self.bwdHandler  = InputEventNotificationBus.Connect(self, InputEventNotificationId("move_backward"))
    self.leftHandler = InputEventNotificationBus.Connect(self, InputEventNotificationId("move_left"))
    self.rgtHandler  = InputEventNotificationBus.Connect(self, InputEventNotificationId("move_right"))

    self.tickBusHandler = TickBus.Connect(self)

    self.itemCollectedHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(self.entityId, "ItemCollected", "float"))
    self.showPromptHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(self.entityId, "ShowPickupPrompt", "float"))
    self.hidePromptHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(self.entityId, "HidePickupPrompt", "float"))
    self.gameStartedHandler = GameplayNotificationBus.Connect(
        self, GameplayNotificationId(self.entityId, "GameStarted", "float"))

    Debug.Log("[PlayerController] Activated — waiting for game start")
end

function PlayerController:OnDeactivate()
    self.fwdHandler:Disconnect()
    self.bwdHandler:Disconnect()
    self.leftHandler:Disconnect()
    self.rgtHandler:Disconnect()
    self.tickBusHandler:Disconnect()
    self.itemCollectedHandler:Disconnect()
    self.showPromptHandler:Disconnect()
    self.hidePromptHandler:Disconnect()
    self.gameStartedHandler:Disconnect()
end

function PlayerController:OnEventBegin(value)
    local busId = GameplayNotificationBus.GetCurrentBusId()

    if busId.actionNameCrc == Crc32("GameStarted") then
        self.gameStarted = true
        Debug.Log("[PlayerController] Game started! Player can now move.")

    elseif busId.actionNameCrc == Crc32("ItemCollected") then
        self.itemCount = self.itemCount + 1
        Debug.Log("[PlayerController] Items collected: " .. tostring(self.itemCount))

        GameplayNotificationBus.Event.OnEventBegin(
            GameplayNotificationId(self.entityId, "UpdateHUD", "float"),
            self.itemCount * 1.0)

        if self.itemCount >= self.Properties.WinThreshold and not self.gameWon then
            self.gameWon = true
            Debug.Log("[PlayerController] WIN!")
            GameplayNotificationBus.Event.OnEventBegin(
                GameplayNotificationId(self.entityId, "ShowWinScreen", "float"), 1.0)
        end

    elseif busId.actionNameCrc == Crc32("ShowPickupPrompt") then
        self.showingPrompt = true

    elseif busId.actionNameCrc == Crc32("HidePickupPrompt") then
        self.showingPrompt = false
    end
end

function PlayerController:OnEventUpdating(value)
end

function PlayerController:OnEventEnd(value)
end

function PlayerController:OnPressed(value)
end

function PlayerController:OnHeld(value)
    if not self.gameStarted then return end  -- frozen before start
    if self.gameWon then return end          -- frozen after win
    local id = InputEventNotificationBus.GetCurrentBusId()
    local name = id.actionNameCrc
    if     name == Crc32("move_forward")  then self.moveDir.y =  1
    elseif name == Crc32("move_backward") then self.moveDir.y = -1
    elseif name == Crc32("move_left")     then self.moveDir.x = -1
    elseif name == Crc32("move_right")    then self.moveDir.x =  1
    end
end

function PlayerController:OnReleased(value)
    local id = InputEventNotificationBus.GetCurrentBusId()
    local name = id.actionNameCrc
    if     name == Crc32("move_forward")  then self.moveDir.y = 0
    elseif name == Crc32("move_backward") then self.moveDir.y = 0
    elseif name == Crc32("move_left")     then self.moveDir.x = 0
    elseif name == Crc32("move_right")    then self.moveDir.x = 0
    end
end

function PlayerController:OnTick(dt, time)
    if not self.gameStarted then return end
    if self.gameWon then return end
    if self.moveDir:GetLengthSq() > 0 then
        local tm      = TransformBus.Event.GetWorldTM(self.entityId)
        local forward = tm:GetBasisY()
        local right   = tm:GetBasisX()

        local velocity = (forward * self.moveDir.y + right * self.moveDir.x)

        if velocity:GetLengthSq() > 0.001 then
            velocity:Normalize()
            velocity = velocity * self.Properties.MoveSpeed
            CharacterControllerRequestBus.Event.AddVelocity(self.entityId, velocity)
        end
    end
end

return PlayerController