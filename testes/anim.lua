-- testes/anim.lua
local Utils = require "utils"
local M = {}

local explosion = nil
local frame = 0

function M.reset()
    frame = 0
    local ok, anim = pcall(ui.load_lgf, "sprites/zer0.lgf")
    if ok then explosion = anim
    else explosion = nil end
end

function M.update(input, frame_count)
    ui.cls(0)
    ui.print("ANIMACOES (0.7.5)", 176, 10, 6)
    ui.print("X: VOLTAR", 404, 10, 1)

    if explosion then
        ui.print("LGf CARREGADO: "..explosion.width.."x"..explosion.height, 180, 30, 2)
        ui.print("FRAMES: "..explosion.num_frames, 180, 42, 2)

        local f = (frame_count // 4) % explosion.num_frames
        ui.lgf(explosion, 200, 100, f, 2)

        ui.print("FRAME: "..f, 180, 180, 1)
    else
        ui.print("LGf NAO CARREGADO", 180, 30, 3)
    end

    if Utils.pressed(BTN_X) then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end

    frame = frame_count
end

return M
