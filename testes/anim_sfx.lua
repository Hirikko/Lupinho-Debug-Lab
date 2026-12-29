-- testes/anim_sfx.lua
local Utils = require "utils"
local M = {}

local explosion = nil
local frame = 0

function M.reset()
    frame = 0
    local ok, anim = pcall(ui.load_lgf, "sprites/zero copy.lgf")
    if ok then explosion = anim
    else explosion = nil end
end

function M.update(input, frame_count)
    ui.cls(0)
    ui.print("ANIMACOES E SFX (0.7.5)", 176, 10, 6)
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

    ui.print("SFX: play/stop/is_playing", 180, 200, 6)
    ui.print("B: TOCAR jump.lfx", 180, 214, 1)
    ui.print("A: TOCAR roll.lfx", 180, 228, 1)

    if Utils.pressed(BTN_X) then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end

    if Utils.pressed(BTN_Z) then
        if type(sfx) == "table" and sfx.play then
            sfx.play("music/fx/jump.lfx")
        end
    end

    if Utils.pressed(BTN_E) then
        if type(sfx) == "table" and sfx.play then
            sfx.play("music/fx/roll.lfx")
        end
    end

    frame = frame_count
end

return M
