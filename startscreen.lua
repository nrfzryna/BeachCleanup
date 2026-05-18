local StartScreen = {
    Properties = {
        PlayerEntity = { default = EntityId(), description = "Drag Player entity here" },
    }
}

function StartScreen:OnActivate()
    self.canvasEntityId = nil
    self.gameStarted    = false

    self.tickHandler = TickBus.Connect(self)

    -- Listen for space key
    self.startHandler = InputEventNotificationBus.Connect(
        self, InputEventNotificationId("game_start"))

    Debug.Log("[StartScreen] Activated")
end

function StartScreen:OnTick(dt, time)
    if self.canvasEntityId ~= nil then return end

    local c = UiCanvasRefBus.Event.GetCanvas(self.entityId)
    if c == nil or not c:IsValid() then
        c = UiCanvasAssetRefBus.Event.GetCanvas(self.entityId)
    end

    if c ~= nil and c:IsValid() then
        self.canvasEntityId = c
        Debug.Log("[StartScreen] Canvas acquired")

        -- Hook up the Start button click
        local buttonElem = UiCanvasBus.Event.FindElementByName(self.canvasEntityId, "StartButton")
        if buttonElem ~= nil and buttonElem:IsValid() then
            self.buttonHandler = UiButtonNotificationBus.Connect(self, buttonElem)
            Debug.Log("[StartScreen] Start button connected")
        else
            Debug.Log("[StartScreen] StartButton element not found")
        end

        self.tickHandler:Disconnect()
        self.tickHandler = nil
    end
end

function StartScreen:OnDeactivate()
    if self.tickHandler    then self.tickHandler:Disconnect()    end
    if self.startHandler   then self.startHandler:Disconnect()   end
    if self.buttonHandler  then self.buttonHandler:Disconnect()  end
end

function StartScreen:StartGame()
    if self.gameStarted then return end
    self.gameStarted = true

    Debug.Log("[StartScreen] Game starting!")

    -- Hide the start screen canvas
    if self.canvasEntityId ~= nil then
        UiCanvasManagerBus.Broadcast.UnloadCanvas(self.canvasEntityId)
        self.canvasEntityId = nil
    end

    -- Tell PlayerController to enable movement
    local pid = self.Properties.PlayerEntity
    GameplayNotificationBus.Event.OnEventBegin(
        GameplayNotificationId(pid, "GameStarted", "float"), 1.0)

    Debug.Log("[StartScreen] GameStarted event sent")
end

-- Space key pressed
function StartScreen:OnPressed(value)
    local id   = InputEventNotificationBus.GetCurrentBusId()
    local name = id.actionNameCrc
    if name == Crc32("game_start") then
        self:StartGame()
    end
end

function StartScreen:OnHeld(value)
end

function StartScreen:OnReleased(value)
end

-- Button clicked
function StartScreen:OnButtonClick(entityId)
    self:StartGame()
end

return StartScreen