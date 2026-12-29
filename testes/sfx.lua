-- testes/sfx_test.lua
local Utils = require "utils"
local M = {}

local current_sfx = "sfx/jump"
local sfx_list = {
    "sfx/jump",
    "sfx/roll",
    "sfx/dash",
    "sfx/fmsyn",
    "sfx/bitnoise",
    "sfx/breaker",
    "sfx/rasp",
    "sfx/saw",
    "sfx/square",
    "sfx/tan",
    "sfx/voice",
    "sfx/whistle",
    "sfx/white"
}
local sfx_index = 1
local last_status = ""

function M.reset()
    current_sfx = "sfx/jump"
    sfx_index = 1
    last_status = ""
end

function M.update(input, frame)
    ui.cls(0)
    ui.print("SFX TEST (0.7.5e)", 176, 10, 6)
    Utils.panel(174, 30, 292, 200, 0, 6)

    ui.print("Efeito atual:", 180, 40, 2)
    ui.print(current_sfx, 180, 56, 7)

    ui.print("", 180, 72, 1)
    ui.print("Controles:", 180, 88, 6)
    ui.print("  CIMA/BAIXO: navegar lista", 180, 104, 1)
    ui.print("  A (BTN_Z): tocar efeito", 180, 120, 1)
    ui.print("  B (BTN_X): parar todos", 180, 136, 1)
    ui.print("  Y (BTN_Q): volume -0.1", 180, 152, 1)
    ui.print("  X (BTN_E): volume +0.1", 180, 168, 1)

    ui.print("", 180, 184, 1)
    ui.print("Status: " .. last_status, 180, 200, 3)

    ui.print("BAIXO+B: VOLTAR", 180, 240, 1)

    -- Navegação
    if Utils.pressed(UP) then
        sfx_index = sfx_index - 1
        if sfx_index < 1 then sfx_index = #sfx_list end
        current_sfx = sfx_list[sfx_index]
    end

    if Utils.pressed(DOWN) then
        sfx_index = sfx_index + 1
        if sfx_index > #sfx_list then sfx_index = 1 end
        current_sfx = sfx_list[sfx_index]
    end

    -- Tocar SFX
    if Utils.pressed(BTN_Z) then
        if type(sfx) == "table" and sfx.play then
            local ok = sfx.play(current_sfx)
            if ok then
                last_status = "OK: " .. current_sfx
            else
                last_status = "ERRO ao tocar"
            end
        else
            last_status = "sfx.play nao disponivel"
        end
    end

    -- Parar todos
    if Utils.pressed(BTN_X) and not Utils.held(DOWN) then
        if type(sfx) == "table" and sfx.stop_all then
            sfx.stop_all()
            last_status = "Todos os SFX parados"
        end
    end

    -- Volume
    if Utils.pressed(BTN_Q) then
        if type(sfx) == "table" and sfx.volume then
            local vol = 0.5
            sfx.volume(vol)
            last_status = "Volume: 50%"
        end
    end

    if Utils.pressed(BTN_E) then
        if type(sfx) == "table" and sfx.volume then
            local vol = 1.0
            sfx.volume(vol)
            last_status = "Volume: 100%"
        end
    end

    -- Sair
    if Utils.pressed(BTN_X) and Utils.held(DOWN) then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end
end

return M
