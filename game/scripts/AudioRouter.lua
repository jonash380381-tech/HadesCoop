-- Routes gameplay sounds to the right player and caps per-frame repeats.

---@class AudioRouter
local AudioRouter = {}

AudioRouter.PER_FRAME_CAP = 4

local frameCounts = {}
local currentFrame = 0

function AudioRouter.SetFrame(frameId)
    if frameId ~= currentFrame then
        currentFrame = frameId
        frameCounts = {}
    end
end

function AudioRouter.ResetFrame()
    frameCounts = {}
end

function AudioRouter.Play(name, hero, frameId)
    if frameId ~= nil then
        AudioRouter.SetFrame(frameId)
    end
    if not hero or hero.IsDead then
        return false
    end
    local objectId = hero.ObjectId
    if objectId == nil then
        return false
    end
    local key = tostring(name) .. ":" .. tostring(objectId)
    frameCounts[key] = (frameCounts[key] or 0) + 1
    if frameCounts[key] > AudioRouter.PER_FRAME_CAP then
        if type(DebugPrint) == "function" then
            DebugPrint { Text = "COOP: audio cap dropped " .. tostring(name) }
        end
        return false
    end
    if type(PlaySound) == "function" then
        PlaySound({ Name = name, Id = objectId })
    end
    return true
end

return AudioRouter