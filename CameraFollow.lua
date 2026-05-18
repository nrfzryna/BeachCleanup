local CameraFollow =
{
    Properties =
    {
        Distance =
        {
            default = 4.0
        },

        Height =
        {
            default = 2.0
        },

        MouseSensitivity =
        {
            default = 0.15
        }
    }
}

function CameraFollow:OnActivate()
    self.yaw = 0.0
    self.pitch = -10.0

    self.tickBus = TickBus.Connect(self)
end

function CameraFollow:OnTick(deltaTime, timePoint)

    local parentId = TransformBus.Event.GetParentId(self.entityId)

    if not parentId:IsValid() then
        return
    end

    local parentPos =
        TransformBus.Event.GetWorldTranslation(parentId)

    -- Camera rotation
    local rotZ = Math.DegToRad(self.yaw)
    local rotX = Math.DegToRad(self.pitch)

    local offset =
        Vector3(
            math.sin(rotZ) * self.Properties.Distance,
            -math.cos(rotZ) * self.Properties.Distance,
            self.Properties.Height
        )

    local cameraPos = parentPos + offset

    TransformBus.Event.SetWorldTranslation(
        self.entityId,
        cameraPos
    )

    -- Look at player
    TransformBus.Event.LookAt(
        self.entityId,
        parentPos + Vector3(0,0,1)
    )
end

return CameraFollow