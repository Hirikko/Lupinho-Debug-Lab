-- testes/layout.lua — 7.5g (API OFICIAL: construtores globais + setters)
local Utils = require "utils"
local M = {}

local current_example = 1
local total_examples = 14
local example_roots = {}
local show_help = true
local active_system = nil

-- helpers de migração (só leitura; não são API pública)
local function set_align(box, dir, a)
    if dir == TOP_TO_BOTTOM then box.alignment.horizontal.set(a)
    else box.alignment.vertical.set(a) end
end
local function set_size(node, w, h)
    node.size.width.set_fixed(w)
    node.size.height.set_fixed(h)
end

-- ============================================================
-- EXEMPLOS BÁSICOS INTERATIVOS (1–7)
-- ============================================================

function create_menu_principal()
    local state = { selected = 1 }

    local function build_tree()
        local r = Box()
        r.set_direction(TOP_TO_BOTTOM)
        r.padding.set_all(8)
        r.gap.set(6)
        set_align(r, TOP_TO_BOTTOM, ALIGN_START)
        r.color.set(8)

        local t = Text("MENU PRINCIPAL")
        t.color.set(7)
        r.add_child(t)

        local opts = { "NOVO JOGO", "CARREGAR", "OPÇÕES", "SAIR" }
        for i, opt in ipairs(opts) do
            local b = Box()
            set_size(b, 120, 24)
            b.color.set((i == state.selected) and 4 or 3)
            b.corner.set_radius(3)
            set_align(b, LEFT_TO_RIGHT, ALIGN_CENTER)

            local txt = Text(opt)
            txt.color.set((i == state.selected) and 0 or 7)
            b.add_child(txt)

            r.add_child(b)
        end
        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if Utils.pressed(UP) then
            state.selected = state.selected - 1
            if state.selected < 1 then state.selected = 4 end
            obj.root = build_tree()
        elseif Utils.pressed(DOWN) then
            state.selected = state.selected + 1
            if state.selected > 4 then state.selected = 1 end
            obj.root = build_tree()
        elseif Utils.pressed(BTN_Z) then
            obj.root = build_tree()
        end
    end

    return obj
end

function create_hud_batalha()
    local hp, mp, time = 100, 50, 99

    local function build_tree()
        local r = Box()
        r.set_direction(LEFT_TO_RIGHT)
        r.padding.set_all(4)
        r.gap.set(8)
        set_align(r, LEFT_TO_RIGHT, ALIGN_CENTER)
        r.color.set(8)

        local hc = Box()
        hc.set_direction(LEFT_TO_RIGHT)
        hc.gap.set(2)
        set_align(hc, LEFT_TO_RIGHT, ALIGN_CENTER)

        local hl = Text("HP:" .. hp)
        hl.color.set(3)
        hc.add_child(hl)

        local hb = Box()
        set_size(hb, math.max(1, hp), 12)
        hb.color.set(3)
        hb.corner.set_radius(2)
        hc.add_child(hb)
        r.add_child(hc)

        local mc = Box()
        mc.set_direction(LEFT_TO_RIGHT)
        mc.gap.set(2)
        set_align(mc, LEFT_TO_RIGHT, ALIGN_CENTER)

        local ml = Text("MP:" .. mp)
        ml.color.set(5)
        mc.add_child(ml)

        local mb = Box()
        set_size(mb, math.max(1, mp), 12)
        mb.color.set(5)
        mb.corner.set_radius(2)
        mc.add_child(mb)
        r.add_child(mc)

        local tm = Text("TIME: " .. time)
        tm.color.set(7)
        r.add_child(tm)

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if frame % 60 == 0 then
            time = time - 1
            if time <= 0 then time = 99 end
        end
        if Utils.pressed(BTN_Z) then hp = math.max(0, hp - 10) end
        if Utils.pressed(BTN_X) then mp = math.max(0, mp - 5) end
        if Utils.pressed(BTN_Q) then
            hp = math.min(100, hp + 10)
            mp = math.min(100, mp + 5)
        end
        obj.root = build_tree()
    end

    return obj
end

function create_grid_personagens()
    local chars = { "HEROI", "MAGO", "GUERREIRO", "LADINO", "CURANDEIRO", "ARQUEIRO" }
    local sel = 1

    local function build_tree()
        local r = Box()
        r.set_direction(TOP_TO_BOTTOM)
        r.padding.set_all(6)
        r.gap.set(4)
        set_align(r, TOP_TO_BOTTOM, ALIGN_CENTER)
        r.color.set(8)

        local t = Text("SELECIONE O PERSONAGEM")
        t.color.set(7)
        r.add_child(t)

        local grid = Box()
        grid.set_direction(TOP_TO_BOTTOM)
        grid.gap.set(4)
        set_align(grid, TOP_TO_BOTTOM, ALIGN_CENTER)
        r.add_child(grid)

        for row = 1, 2 do
            local rr = Box()
            rr.set_direction(LEFT_TO_RIGHT)
            rr.gap.set(4)
            set_align(rr, LEFT_TO_RIGHT, ALIGN_CENTER)
            grid.add_child(rr)

            for col = 1, 3 do
                local idx = (row - 1) * 3 + col
                if idx <= #chars then
                    local slot = Box()
                    set_size(slot, 70, 30)
                    slot.color.set((idx == sel) and 4 or 8)
                    slot.corner.set_radius(3)
                    set_align(slot, LEFT_TO_RIGHT, ALIGN_CENTER)

                    local lbl = Text(chars[idx])
                    lbl.color.set((idx == sel) and 0 or 7)
                    slot.add_child(lbl)

                    rr.add_child(slot)
                end
            end
        end

        local info = Text("Selecionado: " .. chars[sel])
        info.color.set(2)
        r.add_child(info)

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if Utils.pressed(LEFT) then
            sel = sel - 1
            if sel < 1 then sel = 6 end
            obj.root = build_tree()
        elseif Utils.pressed(RIGHT) then
            sel = sel + 1
            if sel > 6 then sel = 1 end
            obj.root = build_tree()
        elseif Utils.pressed(UP) then
            sel = sel - 3
            if sel < 1 then sel = sel + 6 end
            obj.root = build_tree()
        elseif Utils.pressed(DOWN) then
            sel = sel + 3
            if sel > 6 then sel = sel - 6 end
            obj.root = build_tree()
        end
    end

    return obj
end

function create_inventario_itens()
    local items = {
        { name = "ESPADA", desc = "ATK +15" },
        { name = "ESCUDO", desc = "DEF +10" },
        { name = "POCAO", desc = "HP +20" },
        { name = "CHAVE", desc = "$ +50" },
        { name = "MAPA", desc = "Revela area" },
        { name = "GEMA", desc = "XP +100" },
        { name = "COROA", desc = "Status real" },
        { name = "ELIXIR", desc = "Revive" },
        { name = "TALISMA", desc = "Sorte +5" }
    }
    local sel = 1

    local function build_tree()
        local r = Box()
        r.set_direction(LEFT_TO_RIGHT)
        r.padding.set_all(6)
        r.gap.set(8)
        set_align(r, LEFT_TO_RIGHT, ALIGN_START)
        r.color.set(8)

        local ig = Box()
        ig.set_direction(TOP_TO_BOTTOM)
        ig.gap.set(3)
        set_align(ig, TOP_TO_BOTTOM, ALIGN_START)

        for row = 1, 3 do
            local rr = Box()
            rr.set_direction(LEFT_TO_RIGHT)
            rr.gap.set(3)
            set_align(rr, LEFT_TO_RIGHT, ALIGN_START)
            ig.add_child(rr)

            for col = 1, 3 do
                local idx = (row - 1) * 3 + col
                if idx <= #items then
                    local slot = Box()
                    set_size(slot, 40, 40)
                    slot.color.set((idx == sel) and 4 or 8)
                    slot.corner.set_radius(2)
                    set_align(slot, LEFT_TO_RIGHT, ALIGN_CENTER)

                    local lbl = Text(items[idx].name:sub(1, 4))
                    lbl.color.set((idx == sel) and 0 or 7)
                    slot.add_child(lbl)

                    rr.add_child(slot)
                end
            end
        end
        r.add_child(ig)

        local det = Box()
        det.set_direction(TOP_TO_BOTTOM)
        det.gap.set(4)
        set_align(det, TOP_TO_BOTTOM, ALIGN_START)
        set_size(det, 100, 120)
        det.color.set(8)

        local dt = Text("DETALHES")
        dt.color.set(7)
        det.add_child(dt)

        local dn = Text(items[sel].name)
        dn.color.set(3)
        det.add_child(dn)

        local dd = Text(items[sel].desc)
        dd.color.set(1)
        det.add_child(dd)

        r.add_child(det)

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if Utils.pressed(LEFT) then
            sel = sel - 1
            if sel < 1 then sel = 9 end
            obj.root = build_tree()
        elseif Utils.pressed(RIGHT) then
            sel = sel + 1
            if sel > 9 then sel = 1 end
            obj.root = build_tree()
        elseif Utils.pressed(UP) then
            sel = sel - 3
            if sel < 1 then sel = sel + 9 end
            obj.root = build_tree()
        elseif Utils.pressed(DOWN) then
            sel = sel + 3
            if sel > 9 then sel = sel - 9 end
            obj.root = build_tree()
        end
    end

    return obj
end

function create_tela_opcoes()
    local settings = {
        som = true,
        musica = false,
        brilho = 75,
        idioma = 1,
        controle = 1
    }
    local cursor = 1

    local function get_value_str(key)
        if key == "som" then return settings.som and "ON" or "OFF" end
        if key == "musica" then return settings.musica and "ON" or "OFF" end
        if key == "brilho" then return tostring(settings.brilho) .. "%" end
        if key == "idioma" then return settings.idioma == 1 and "PT-BR" or "EN-US" end
        if key == "controle" then return settings.controle == 1 and "GAMEPAD" or "TECLADO" end
        return "?"
    end

    local function toggle_or_adjust(key)
        if key == "som" then settings.som = not settings.som end
        if key == "musica" then settings.musica = not settings.musica end
        if key == "brilho" then settings.brilho = (settings.brilho >= 100) and 0 or settings.brilho + 25 end
        if key == "idioma" then settings.idioma = (settings.idioma == 1) and 2 or 1 end
        if key == "controle" then settings.controle = (settings.controle == 1) and 2 or 1 end
    end

    local function build_tree()
        local r = Box()
        r.set_direction(TOP_TO_BOTTOM)
        r.padding.set_all(8)
        r.gap.set(6)
        set_align(r, TOP_TO_BOTTOM, ALIGN_START)
        r.color.set(8)

        local t = Text("OPCOES DO SISTEMA")
        t.color.set(7)
        r.add_child(t)

        local keys = { "som", "musica", "brilho", "idioma", "controle" }
        local labels = { "SOM", "MUSICA", "BRILHO", "IDIOMA", "CONTROLE" }

        for i, k in ipairs(keys) do
            local row = Box()
            row.set_direction(LEFT_TO_RIGHT)
            row.gap.set(8)
            set_align(row, LEFT_TO_RIGHT, ALIGN_START)
            set_size(row, 160, 20)
            row.color.set((i == cursor) and 4 or 8)

            local nm = Text(labels[i] .. ":")
            nm.color.set((i == cursor) and 0 or 1)
            row.add_child(nm)

            local vb = Box()
            set_size(vb, 60, 16)
            vb.color.set(5)
            vb.corner.set_radius(2)
            set_align(vb, LEFT_TO_RIGHT, ALIGN_CENTER)

            local vt = Text(get_value_str(k))
            vt.color.set(0)
            vb.add_child(vt)

            row.add_child(vb)
            r.add_child(row)
        end

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if Utils.pressed(UP) then
            cursor = cursor - 1
            if cursor < 1 then cursor = 5 end
            obj.root = build_tree()
        elseif Utils.pressed(DOWN) then
            cursor = cursor + 1
            if cursor > 5 then cursor = 1 end
            obj.root = build_tree()
        elseif Utils.pressed(BTN_Z) then
            local keys = { "som", "musica", "brilho", "idioma", "controle" }
            toggle_or_adjust(keys[cursor])
            obj.root = build_tree()
        end
    end

    return obj
end

function create_mapa_nivel()
    local map_data = {
        { 0, 0, 1, 1, 1, 0, 0, 0 },
        { 0, 1, 1, 0, 1, 1, 0, 0 },
        { 1, 1, 0, 0, 0, 1, 1, 0 },
        { 1, 0, 0, 2, 0, 0, 1, 1 },
        { 0, 0, 0, 0, 0, 0, 0, 1 },
        { 0, 0, 0, 0, 0, 0, 0, 0 }
    }
    local px, py = 3, 3

    local function can_move(nx, ny)
        if nx < 1 or nx > 8 or ny < 1 or ny > 6 then return false end
        return map_data[ny][nx] ~= 4
    end

    local function build_tree()
        local r = Box()
        r.set_direction(TOP_TO_BOTTOM)
        r.padding.set_all(4)
        r.gap.set(2)
        set_align(r, TOP_TO_BOTTOM, ALIGN_CENTER)
        r.color.set(8)

        local t = Text("MAPA DO NIVEL 1-1")
        t.color.set(7)
        r.add_child(t)

        local mg = Box()
        mg.set_direction(TOP_TO_BOTTOM)
        mg.gap.set(1)
        set_align(mg, TOP_TO_BOTTOM, ALIGN_CENTER)
        r.add_child(mg)

        for y = 1, 6 do
            local row = Box()
            row.set_direction(LEFT_TO_RIGHT)
            row.gap.set(1)
            set_align(row, LEFT_TO_RIGHT, ALIGN_CENTER)
            mg.add_child(row)

            for x = 1, 8 do
                local tile = Box()
                set_size(tile, 12, 12)

                local val = map_data[y][x]
                if x == px and y == py then
                    tile.color.set(5)
                elseif val == 1 then
                    tile.color.set(3)
                else
                    tile.color.set(8)
                end

                tile.corner.set_radius(1)
                row.add_child(tile)
            end
        end

        local leg = Text("Setas movem o quadrado vermelho")
        leg.color.set(1)
        r.add_child(leg)

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        local moved = false
        if Utils.pressed(UP) and can_move(px, py-1) then py = py - 1; moved = true end
        if Utils.pressed(DOWN) and can_move(px, py+1) then py = py + 1; moved = true end
        if Utils.pressed(LEFT) and can_move(px-1, py) then px = px - 1; moved = true end
        if Utils.pressed(RIGHT) and can_move(px-1+1, py) then px = px + 1; moved = true end
        if moved then obj.root = build_tree() end
    end

    return obj
end

function create_chat_mensagem()
    local msgs = {
        { sender = "PLAYER", text = "Ola! Como vai?", color = 3 },
        { sender = "NPC", text = "Estou bem!", color = 5 },
        { sender = "PLAYER", text = "Preciso de ajuda.", color = 3 },
        { sender = "NPC", text = "Claro! O que precisa?", color = 5 }
    }
    local visible = 2

    local function build_tree()
        local r = Box()
        r.set_direction(TOP_TO_BOTTOM)
        r.padding.set_all(6)
        r.gap.set(4)
        set_align(r, TOP_TO_BOTTOM, ALIGN_START)
        r.color.set(8)

        local t = Text("CHAT")
        t.color.set(7)
        r.add_child(t)

        for i = 1, visible do
            if msgs[i] then
                local m = msgs[i]
                local bub = Box()
                bub.set_direction(LEFT_TO_RIGHT)
                bub.gap.set(4)
                set_align(bub, LEFT_TO_RIGHT, ALIGN_START)
                bub.color.set(m.color)
                bub.corner.set_radius(4)
                bub.padding.set_all(2)

                local snd = Text(m.sender .. ":")
                snd.color.set(0)
                bub.add_child(snd)

                local cnt = Custom(function(x, y, w, h)
                    ui.print(m.text, x + 2, y + 2, 0)
                end)
                set_size(cnt, 100, 16)
                bub.add_child(cnt)

                r.add_child(bub)
            end
        end

        local hint = Text("Z para revelar mais mensagens")
        hint.color.set(1)
        r.add_child(hint)

        return r
    end

    local obj = { root = build_tree() }

    obj.update = function(self, frame)
        if Utils.pressed(BTN_Z) then
            visible = visible + 1
            if visible > #msgs then visible = 1 end
            obj.root = build_tree()
        end
    end

    return obj
end

-- ============================================================
-- EXEMPLOS AVANÇADOS (8–14)
-- ============================================================

function create_jogo_da_velha()
    local state = {
        board = { {"","",""}, {"","",""}, {"","",""} },
        player_turn = "X",
        winner = nil,
        cursor_row = 1,
        cursor_col = 1
    }

    local function check_winner()
        for i = 1, 3 do
            if state.board[i][1] ~= "" and
               state.board[i][1] == state.board[i][2] and
               state.board[i][2] == state.board[i][3] then
                return state.board[i][1]
            end
        end
        for j = 1, 3 do
            if state.board[1][j] ~= "" and
               state.board[1][j] == state.board[2][j] and
               state.board[2][j] == state.board[3][j] then
                return state.board[1][j]
            end
        end
        if state.board[1][1] ~= "" and
           state.board[1][1] == state.board[2][2] and
           state.board[2][2] == state.board[3][3] then
            return state.board[1][1]
        end
        if state.board[1][3] ~= "" and
           state.board[1][3] == state.board[2][2] and
           state.board[2][2] == state.board[3][1] then
            return state.board[1][3]
        end
        local full = true
        for i = 1, 3 do
            for j = 1, 3 do
                if state.board[i][j] == "" then full = false end
            end
        end
        if full then return "EMPATE" end
        return nil
    end

    local function make_cell(i, j)
        local cell = Box()
        set_size(cell, 30, 30)
        cell.color.set((i == state.cursor_row and j == state.cursor_col) and 4 or 8)
        cell.corner.set_radius(2)
        set_align(cell, LEFT_TO_RIGHT, ALIGN_CENTER)

        local mark = state.board[i][j]
        if mark ~= "" then
            local txt = Text(mark)
            txt.color.set((mark == "X") and 3 or 5)
            cell.add_child(txt)
        end

        return cell
    end

    local function build_board()
        local board = Box()
        board.set_direction(TOP_TO_BOTTOM)
        board.gap.set(2)
        set_align(board, TOP_TO_BOTTOM, ALIGN_CENTER)

        for i = 1, 3 do
            local row = Box()
            row.set_direction(LEFT_TO_RIGHT)
            row.gap.set(2)
            set_align(row, LEFT_TO_RIGHT, ALIGN_CENTER)

            for j = 1, 3 do
                row.add_child(make_cell(i, j))
            end

            board.add_child(row)
        end

        return board
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(8)
        root.gap.set(6)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("JOGO DA VELHA")
        title.color.set(7)
        root.add_child(title)

        local status_text = state.winner and
            ("VENCEDOR: " .. state.winner) or
            ("TURNO: " .. state.player_turn)
        local status = Text(status_text)
        status.color.set((state.winner and state.winner ~= "EMPATE") and 4 or 1)
        root.add_child(status)

        root.add_child(build_board())

        local reset_btn = Box()
        set_size(reset_btn, 80, 20)
        reset_btn.color.set(3)
        reset_btn.corner.set_radius(3)
        set_align(reset_btn, LEFT_TO_RIGHT, ALIGN_CENTER)

        local reset_txt = Text("RESET (Q)")
        reset_txt.color.set(0)
        reset_btn.add_child(reset_txt)

        root.add_child(reset_btn)

        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            if Utils.pressed(BTN_Z) then
                if state.winner then
                    state.board = { {"","",""}, {"","",""}, {"","",""} }
                    state.player_turn = "X"
                    state.winner = nil
                    self.root = build_root()
                else
                    if state.board[state.cursor_row][state.cursor_col] == "" then
                        state.board[state.cursor_row][state.cursor_col] = state.player_turn
                        state.winner = check_winner()
                        if not state.winner then
                            state.player_turn = (state.player_turn == "X") and "O" or "X"
                        end
                        self.root = build_root()
                    end
                end
            elseif Utils.pressed(UP) then
                state.cursor_row = state.cursor_row - 1
                if state.cursor_row < 1 then state.cursor_row = 3 end
                self.root = build_root()
            elseif Utils.pressed(DOWN) then
                state.cursor_row = state.cursor_row + 1
                if state.cursor_row > 3 then state.cursor_row = 1 end
                self.root = build_root()
            elseif Utils.pressed(LEFT) then
                state.cursor_col = state.cursor_col - 1
                if state.cursor_col < 1 then state.cursor_col = 3 end
                self.root = build_root()
            elseif Utils.pressed(RIGHT) then
                state.cursor_col = state.cursor_col + 1
                if state.cursor_col > 3 then state.cursor_col = 1 end
                self.root = build_root()
            elseif Utils.pressed(BTN_Q) then
                state.board = { {"","",""}, {"","",""}, {"","",""} }
                state.player_turn = "X"
                state.winner = nil
                self.root = build_root()
            end
        end
    }
end

function create_memoria()
    local symbols = {"A","B","C","D","E","F","G","H"}
    local cards = {}
    local attempts = 0
    local cursor = 1
    local first, second = nil, nil
    local lock_timer = 0

    local deck = {}
    for i = 1, 8 do table.insert(deck, symbols[i]); table.insert(deck, symbols[i]) end
    for i = #deck, 2, -1 do
        local j = math.random(i); deck[i], deck[j] = deck[j], deck[i]
    end
    for i = 1, 16 do cards[i] = { symbol = deck[i], revealed = false, matched = false } end

    local function rebuild_needed() return true end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(6)
        root.gap.set(4)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("MEMORIA")
        title.color.set(7)
        root.add_child(title)

        local info = Text("tentativas: " .. attempts .. "  (setas+Z)")
        info.color.set(1)
        root.add_child(info)

        local grid = Box()
        grid.set_direction(TOP_TO_BOTTOM)
        grid.gap.set(2)
        set_align(grid, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.add_child(grid)

        for r = 1, 4 do
            local row = Box()
            row.set_direction(LEFT_TO_RIGHT)
            row.gap.set(2)
            set_align(row, LEFT_TO_RIGHT, ALIGN_CENTER)
            grid.add_child(row)
            for c = 1, 4 do
                local idx = (r-1)*4 + c
                local card = cards[idx]
                local cell = Box()
                set_size(cell, 26, 26)
                cell.corner.set_radius(2)
                set_align(cell, LEFT_TO_RIGHT, ALIGN_CENTER)

                if idx == cursor then
                    cell.color.set(7)          -- cursor bem visivel
                elseif card.matched then
                    cell.color.set(4)
                elseif card.revealed then
                    cell.color.set(5)
                else
                    cell.color.set(3)
                end

                local show = card.matched or card.revealed
                local sym = Text(show and card.symbol or "?")
                sym.color.set((idx == cursor or show) and 0 or 1)
                cell.add_child(sym)
                row.add_child(cell)
            end
        end
        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            local dirty = false
            if lock_timer > 0 then
                lock_timer = lock_timer - 1
                if lock_timer == 0 then
                    if first then cards[first].revealed = false end
                    if second then cards[second].revealed = false end
                    first, second = nil, nil
                    dirty = true
                end
            elseif Utils.pressed(UP) then
                cursor = cursor - 4; if cursor < 1 then cursor = cursor + 16 end; dirty = true
            elseif Utils.pressed(DOWN) then
                cursor = cursor + 4; if cursor > 16 then cursor = cursor - 16 end; dirty = true
            elseif Utils.pressed(LEFT) then
                cursor = cursor - 1; if cursor < 1 then cursor = 16 end; dirty = true
            elseif Utils.pressed(RIGHT) then
                cursor = cursor + 1; if cursor > 16 then cursor = 1 end; dirty = true
            elseif Utils.pressed(BTN_Z) then
                local card = cards[cursor]
                if not card.matched and not card.revealed then
                    if first == nil then
                        card.revealed = true; first = cursor; dirty = true
                    elseif second == nil and cursor ~= first then
                        card.revealed = true; second = cursor
                        attempts = attempts + 1
                        if cards[first].symbol == cards[second].symbol then
                            cards[first].matched = true; cards[second].matched = true
                            first, second = nil, nil
                        else
                            lock_timer = 45
                        end
                        dirty = true
                    end
                end
            end

            local all = true
            for i = 1, 16 do if not cards[i].matched then all = false break end end
            if all then
                for i = 1, 16 do cards[i].revealed = false; cards[i].matched = false end
                attempts, first, second, lock_timer = 0, nil, nil, 0
                dirty = true
            end

            if dirty then self.root = build_root() end
        end
    }
end

function create_snake()
    local snake = {{x=5,y=5},{x=4,y=5},{x=3,y=5}}
    local food = {x=10,y=5}
    local direction = "right"
    local score = 0
    local game_over = false
    local GRID_W = 15
    local GRID_H = 10

    local function random_food()
        while true do
            food.x = math.random(GRID_W)
            food.y = math.random(GRID_H)
            local on_snake = false
            for _, seg in ipairs(snake) do
                if seg.x == food.x and seg.y == food.y then
                    on_snake = true
                    break
                end
            end
            if not on_snake then break end
        end
    end

    local function move_snake()
        local head = snake[1]
        local new_head = {x=head.x, y=head.y}

        if direction == "up" then new_head.y = new_head.y - 1
        elseif direction == "down" then new_head.y = new_head.y + 1
        elseif direction == "left" then new_head.x = new_head.x - 1
        elseif direction == "right" then new_head.x = new_head.x + 1
        end

        if new_head.x < 1 then new_head.x = GRID_W end
        if new_head.x > GRID_W then new_head.x = 1 end
        if new_head.y < 1 then new_head.y = GRID_H end
        if new_head.y > GRID_H then new_head.y = 1 end

        for _, seg in ipairs(snake) do
            if seg.x == new_head.x and seg.y == new_head.y then
                game_over = true
                return
            end
        end

        table.insert(snake, 1, new_head)

        if new_head.x == food.x and new_head.y == food.y then
            score = score + 1
            random_food()
        else
            table.remove(snake)
        end
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(4)
        root.gap.set(4)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("COBRINHA")
        title.color.set(7)
        root.add_child(title)

        local info = Text("score: " .. score .. (game_over and " GAME OVER!" or ""))
        info.color.set(game_over and 3 or 1)
        root.add_child(info)

        local grid = Box()
        grid.set_direction(TOP_TO_BOTTOM)
        grid.gap.set(1)
        set_align(grid, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.add_child(grid)

        for y = 1, GRID_H do
            local row = Box()
            row.set_direction(LEFT_TO_RIGHT)
            row.gap.set(1)
            set_align(row, LEFT_TO_RIGHT, ALIGN_CENTER)
            grid.add_child(row)

            for x = 1, GRID_W do
                local cell = Box()
                set_size(cell, 8, 8)
                cell.corner.set_radius(1)

                local is_snake = false
                for _, seg in ipairs(snake) do
                    if seg.x == x and seg.y == y then
                        is_snake = true
                        break
                    end
                end

                if is_snake then
                    cell.color.set(4)
                elseif x == food.x and y == food.y then
                    cell.color.set(3)
                else
                    cell.color.set(8)
                end

                row.add_child(cell)
            end
        end

        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            if not game_over then
                if Utils.pressed(UP) and direction ~= "down" then direction = "up"
                elseif Utils.pressed(DOWN) and direction ~= "up" then direction = "down"
                elseif Utils.pressed(LEFT) and direction ~= "right" then direction = "left"
                elseif Utils.pressed(RIGHT) and direction ~= "left" then direction = "right"
                end

                if frame % 10 == 0 then
                    move_snake()
                    self.root = build_root()
                end
            else
                if Utils.pressed(BTN_Z) then
                    snake = {{x=5,y=5},{x=4,y=5},{x=3,y=5}}
                    food = {x=10,y=5}
                    direction = "right"
                    score = 0
                    game_over = false
                    self.root = build_root()
                end
            end
        end
    }
end

function create_plinko()
    -- Playfield LOCAL + pinos organizados por linha (poda espacial).
    local W, H = 180, 170
    local PEG_TOP, ROW_SP, ROWS = 20, 18, 6
    local BALL_R, MAX_BALLS = 3, 4
    local gravity, bounce = 0.25, 0.55

    local balls = {}
    local buckets = {0,0,0,0,0,0,0,0,0}
    local peg_rows = {}
    for r = 1, ROWS do
        local list = {}
        local y = PEG_TOP + (r-1)*ROW_SP
        if r % 2 == 1 then
            for c = 0, 7 do table.insert(list, { x = 20 + c*20, y = y }) end
        else
            for c = 0, 8 do table.insert(list, { x = 10 + c*20, y = y }) end
        end
        table.insert(peg_rows, list)
    end

    local function spawn_ball()
        if #balls >= MAX_BALLS then return end
        table.insert(balls, {
            x = 20 + math.random(140),
            y = 6,
            vx = (math.random() - 0.5) * 1.2,
            vy = 0,
            age = 0,
            color = math.random(1, 7)
        })
    end

    local function update_physics()
        for i = #balls, 1, -1 do
            local b = balls[i]
            b.age = b.age + 1
            b.vy = b.vy + gravity
            b.x = b.x + b.vx
            b.y = b.y + b.vy

            -- paredes com vies p/ dentro (evita grudar na borda)
            if b.x - BALL_R < 0 then
                b.x = BALL_R
                b.vx = math.abs(b.vx) * bounce + 0.2
            elseif b.x + BALL_R > W then
                b.x = W - BALL_R
                b.vx = -math.abs(b.vx) * bounce - 0.2
            end

            -- poda: so as 3 linhas de pinos perto da bola
            local r0 = math.floor((b.y - PEG_TOP) / ROW_SP)
            for r = r0 - 1, r0 + 1 do
                local list = peg_rows[r]
                if list then
                    for _, peg in ipairs(list) do
                        local dx = b.x - peg.x
                        if dx > -8 and dx < 8 then
                            local dy = b.y - peg.y
                            if dy > -8 and dy < 8 then
                                local d2 = dx*dx + dy*dy
                                local rr = BALL_R + 2
                                if d2 < rr*rr and d2 > 0.0001 then
                                    local dist = math.sqrt(d2)
                                    local nx, ny = dx/dist, dy/dist
                                    local dot = b.vx*nx + b.vy*ny
                                    b.vx = (b.vx - 2*dot*nx) * bounce
                                    b.vy = (b.vy - 2*dot*ny) * bounce
                                    b.x = peg.x + nx*rr
                                    b.y = peg.y + ny*rr
                                end
                            end
                        end
                    end
                end
            end

            -- anti-stuck: velocidade minima
            if (b.vx*b.vx + b.vy*b.vy) < 0.01 then
                b.vx = b.vx + (math.random() - 0.5) * 0.6
                b.vy = b.vy + 0.2
            end

            -- baldes ou expira (bola presa nao fica para sempre)
            if b.y > H - 14 then
                local idx = math.floor(b.x / 20) + 1
                if idx < 1 then idx = 1 end
                if idx > 9 then idx = 9 end
                buckets[idx] = buckets[idx] + 1
                table.remove(balls, i)
            elseif b.age > 900 then
                table.remove(balls, i)
            end
        end
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(4)
        root.gap.set(4)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("CAI-BOLA")
        title.color.set(7)
        root.add_child(title)

        local instructions = Text("Z solta bola (max 4)")
        instructions.color.set(1)
        root.add_child(instructions)

        local game_area = Custom(function(x, y, w, h)
            for _, list in ipairs(peg_rows) do
                for _, peg in ipairs(list) do
                    ui.rectfill(x+peg.x-1, y+peg.y-1, x+peg.x+1, y+peg.y+1, 5)
                end
            end
            for _, b in ipairs(balls) do
                ui.rectfill(x+b.x-BALL_R, y+b.y-BALL_R, x+b.x+BALL_R, y+b.y+BALL_R, b.color)
            end
            for i = 1, 9 do
                local bx = (i-1)*20
                ui.rectfill(x+bx+2, y+H-12, x+bx+18, y+H-2, 8)
                ui.rect(x+bx+2, y+H-12, x+bx+18, y+H-2, 3)
                if buckets[i] > 0 then
                    ui.print(tostring(buckets[i]), x+bx+8, y+H-11, 7)
                end
            end
        end)
        set_size(game_area, W, H)
        root.add_child(game_area)

        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            if Utils.pressed(BTN_Z) then spawn_ball() end
            update_physics()
        end
    }
end

function create_breakout()
    -- Playfield LOCAL: tudo em [0,W]x[0,H]; o Custom desenha em (x+local).
    local W, H = 200, 140
    local paddle = { x = (W - 40) / 2, width = 40 }
    local ball = { x = W/2, y = H - 20, vx = 1.6, vy = -1.6, radius = 3 }
    local bricks = {}
    local score, lives, game_over = 0, 3, false

    local BW, BH, BGAP = 22, 10, 2
    local startX = (W - (8*BW + 7*BGAP)) / 2
    for row = 1, 4 do
        for col = 1, 8 do
            table.insert(bricks, {
                x = startX + (col-1)*(BW+BGAP),
                y = 8 + (row-1)*(BH+2),
                width = BW, height = BH,
                color = row, alive = true
            })
        end
    end

    local function reset_ball()
        ball.x = paddle.x + paddle.width/2
        ball.y = H - 20
        ball.vx = (math.random() - 0.5) * 3
        ball.vy = -1.8
    end

    local function update_game()
        if game_over then return end

        if Utils.held(LEFT)  then paddle.x = paddle.x - 3 end
        if Utils.held(RIGHT) then paddle.x = paddle.x + 3 end
        if paddle.x < 0 then paddle.x = 0 end
        if paddle.x > W - paddle.width then paddle.x = W - paddle.width end

        ball.x = ball.x + ball.vx
        ball.y = ball.y + ball.vy

        if ball.x - ball.radius < 0 then ball.x = ball.radius; ball.vx = -ball.vx
        elseif ball.x + ball.radius > W then ball.x = W - ball.radius; ball.vx = -ball.vx end
        if ball.y - ball.radius < 0 then ball.y = ball.radius; ball.vy = -ball.vy end

        if ball.y > H then
            lives = lives - 1
            if lives <= 0 then game_over = true else reset_ball() end
            return
        end

        local py = H - 8
        if ball.vy > 0 and ball.y + ball.radius >= py and ball.y + ball.radius <= py + 6 and
           ball.x >= paddle.x and ball.x <= paddle.x + paddle.width then
            ball.vy = -math.abs(ball.vy)
            ball.vx = ((ball.x - paddle.x) / paddle.width - 0.5) * 3.2
        end

        for _, br in ipairs(bricks) do
            if br.alive then
                if ball.x + ball.radius > br.x and ball.x - ball.radius < br.x + br.width and
                   ball.y + ball.radius > br.y and ball.y - ball.radius < br.y + br.height then
                    br.alive = false
                    ball.vy = -ball.vy
                    score = score + 10
                    local all_dead = true
                    for _, b2 in ipairs(bricks) do if b2.alive then all_dead = false break end end
                    if all_dead then game_over = true end
                    break
                end
            end
        end
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(4)
        root.gap.set(4)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("QUEBRA-TIJOLOS")
        title.color.set(7)
        root.add_child(title)

        local info = Custom(function(x, y, w, h)
            ui.print("score:" .. score .. " vidas:" .. lives .. (game_over and " GAME OVER" or ""),
                     x, y, game_over and 3 or 1)
        end)
        set_size(info, 200, 12)
        root.add_child(info)

        local game_area = Custom(function(x, y, w, h)
            for _, br in ipairs(bricks) do
                if br.alive then
                    ui.rectfill(x+br.x, y+br.y, x+br.x+br.width, y+br.y+br.height, br.color)
                end
            end
            ui.circfill(x+ball.x, y+ball.y, ball.radius, 7)
            ui.rectfill(x+paddle.x, y+H-8, x+paddle.x+paddle.width, y+H-2, 5)
            if game_over then
                ui.print("Z reiniciar", x + W/2 - 30, y + H/2, 3)
            end
        end)
        set_size(game_area, W, H)
        root.add_child(game_area)

        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            if game_over then
                if Utils.pressed(BTN_Z) then
                    paddle.x = (W - 40) / 2
                    score, lives, game_over = 0, 3, false
                    for _, b in ipairs(bricks) do b.alive = true end
                    reset_ball()
                end
            else
                update_game()
            end
        end
    }
end

function create_flappy()
    local bird = {x=200, y=150, vy=0}
    local pipes = {}
    local score = 0
    local game_over = false
    local gravity = 0.35
    local flap_strength = -4.5   -- pulo mais curto e controlavel

    local function spawn_pipe()
        local gap_y = math.random(80, 180)
        table.insert(pipes, {
            x = 340,
            gap_y = gap_y,
            gap_height = 60,
            passed = false
        })
    end

    local function update_game()
        if game_over then return end

        bird.vy = bird.vy + gravity
        bird.y = bird.y + bird.vy

        if bird.y < 60 or bird.y > 240 then
            game_over = true
        end

        for i = #pipes, 1, -1 do
            pipes[i].x = pipes[i].x - 2

            if pipes[i].x < 160 then
                table.remove(pipes, i)
            else
                if not pipes[i].passed and pipes[i].x + 20 < bird.x then
                    pipes[i].passed = true
                    score = score + 1
                end

                if bird.x + 8 > pipes[i].x and bird.x - 8 < pipes[i].x + 20 then
                    if bird.y - 8 < pipes[i].gap_y or bird.y + 8 > pipes[i].gap_y + pipes[i].gap_height then
                        game_over = true
                    end
                end
            end
        end

        if #pipes == 0 or pipes[#pipes].x < 200 then   -- ~140px entre canos
            spawn_pipe()
        end
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(4)
        root.gap.set(4)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)

        local title = Text("PASSARINHO")
        title.color.set(7)
        root.add_child(title)

        local info = Custom(function(x, y, w, h)
            ui.print("score: " .. score .. (game_over and " GAME OVER" or ""),
                     x, y, game_over and 3 or 1)
        end)
        set_size(info, 220, 12)
        root.add_child(info)

        local game_area = Custom(function(x, y, w, h)
            for _, pipe in ipairs(pipes) do
                ui.rectfill(pipe.x, 60, pipe.x+20, pipe.gap_y, 4)
                ui.rect(pipe.x, 60, pipe.x+20, pipe.gap_y, 0)
                ui.rectfill(pipe.x, pipe.gap_y+pipe.gap_height, pipe.x+20, 260, 4)
                ui.rect(pipe.x, pipe.gap_y+pipe.gap_height, pipe.x+20, 260, 0)
            end
            ui.circfill(bird.x, bird.y, 8, 6)
            ui.circfill(bird.x-2, bird.y-2, 2, 0)
            if game_over then
                ui.print("Z para reiniciar", 220, 200, 3)
            else
                ui.print("Z para voar", 220, 200, 1)
            end
        end)
        set_size(game_area, 180, 200)
        root.add_child(game_area)

        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            if game_over then
                if Utils.pressed(BTN_Z) then
                    bird = {x=200, y=150, vy=0}
                    pipes = {}
                    score = 0
                    game_over = false
                end
            else
                if Utils.pressed(BTN_Z) then
                    bird.vy = flap_strength
                end
                update_game()
            end
        end
    }
end

function create_typing()
    local words = {"LUPI","CONSOLE","EMULADOR","RAYLIB","LUA","UNIÃO","WEBASSEMBLY","BRASIL","BANANA","GOLEIRO","OURIÇO","RAPOSO"}
    local idx = 1
    local typed = ""
    local correct, wrong = 0, 0
    local time_left = 30
    local game_over = false
    local started = false          -- portao: so conta/le depois de Z

    local function next_word()
        idx = idx % #words + 1
        typed = ""
    end

    -- remove 1 caractere UTF-8 inteiro (lead + continuations)
    local function utf8_backspace(s)
        if #s == 0 then return s end
        local i = #s
        while i > 1 and s:byte(i) >= 0x80 and s:byte(i) < 0xC0 do i = i - 1 end
        return s:sub(1, i - 1)
    end

    local function build_root()
        local root = Box()
        root.set_direction(TOP_TO_BOTTOM)
        root.padding.set_all(8)
        root.gap.set(8)
        set_align(root, TOP_TO_BOTTOM, ALIGN_CENTER)
        root.color.set(8)
        root.size.width.set_fixed(290)
        root.size.height.set_fixed(190)

        local title = Text("DIGITAÇÃO")
        title.color.set(7)
        root.add_child(title)

        if not started then
            local go = Text("pressione Z para começar")
            go.color.set(6)
            root.add_child(go)
            local h = Text("o timer e o teclado só ligam após Z")
            h.color.set(1)
            root.add_child(h)
            return root
        end

        local timer = Text("tempo: " .. time_left .. "s")
        timer.color.set((time_left <= 10) and 6 or 1)
        root.add_child(timer)

        local word = Text(words[idx])
        word.color.set(5)
        word.line_height.set(16)
        root.add_child(word)

        local typed_t = Text(typed == "" and "_" or typed)
        typed_t.color.set((typed == words[idx]) and 4 or 6)
        typed_t.line_height.set(16)
        root.add_child(typed_t)

        local stats = Text("acertos: " .. correct .. "  erros: " .. wrong)
        stats.color.set(1)
        root.add_child(stats)

        local hint = Text("digite no teclado; Backspace apaga")
        hint.color.set(1)
        root.add_child(hint)

        if game_over then
            local r = Text("FIM DE JOGO!")
            r.color.set(6)
            root.add_child(r)
            local s = Text("pontuacao: " .. correct)
            s.color.set(7)
            root.add_child(s)
        end
        return root
    end

    return {
        root = build_root(),
        update = function(self, frame)
            local dirty = false

            if not started then
                if Utils.pressed(BTN_Z) then
                    started = true
                    while ui.readtext and ui.readtext() do end  -- descarta buffer antigo
                    dirty = true
                end
                if dirty then self.root = build_root() end
                return
            end

            if not game_over then
                if frame % 60 == 0 then
                    time_left = time_left - 1
                    if time_left <= 0 then game_over = true end
                    dirty = true
                end
                local c = ui.readtext and ui.readtext() or nil
                while c do
                    if c == "\8" then
                        typed = utf8_backspace(typed)
                    elseif c ~= "\n" and c ~= "\r" then
                        typed = typed .. c
                        local target = words[idx]
                        if typed == target then
                            correct = correct + 1
                            next_word()
                        elseif #typed > #target or typed ~= target:sub(1, #typed) then
                            wrong = wrong + 1
                        end
                    end
                    dirty = true
                    c = ui.readtext()
                end
            else
                if Utils.pressed(BTN_Z) then
                    idx, typed, correct, wrong = 1, "", 0, 0
                    time_left, game_over, started = 30, false, true
                    dirty = true
                end
            end
            if dirty then self.root = build_root() end
        end
    }
end

-- ============================================================
-- FUNÇÕES AUXILIARES
-- ============================================================

local example_factories = {
    create_menu_principal, create_hud_batalha, create_grid_personagens,
    create_inventario_itens, create_tela_opcoes, create_mapa_nivel,
    create_chat_mensagem, create_jogo_da_velha, create_memoria,
    create_snake, create_plinko, create_breakout, create_flappy, create_typing
}

-- Lazy: constroi SO o exemplo atual, no frame em que ele e exibido.
-- Construir os 14 de uma vez estourava o watchdog (55k instr/frame).
local function get_example(i)
    if not example_roots[i] then
        example_roots[i] = example_factories[i]()
    end
    return example_roots[i]
end

function get_example_description(num)
    local descriptions = {
        [1] = "Menu Principal: ↑↓ selecionar, Z confirmar",
        [2] = "HUD Batalha: Z dano, X mana, Q cura",
        [3] = "Grid Personagens: setas movem seleção",
        [4] = "Inventario Itens: setas navegam, painel lateral mostra detalhes",
        [5] = "Tela Opções: Z/X/Q/E alteram configurações",
        [6] = "Mapa Nivel: setas movem personagem no mapa",
        [7] = "Chat Mensagem: Z revela mais mensagens",
        [8] = "Jogo da Velha: setas movem cursor, Z marca, Q reseta",
        [9] = "Memoria: setas+Z viram cartas, encontre os pares",
        [10] = "Cobrinha: setas controlam, Z reinicia ao perder",
        [11] = "Cai-Bola: Z solta bolas, observe a fisica",
        [12] = "Quebra-Tijolos: ←→ movem a raquete, Z reinicia",
        [13] = "Pula-Pula: Z voa, desvie dos canos",
        [14] = "Digitacao: Z comeca, teclado real, Backspace apaga"
    }
    return descriptions[num] or ""
end

-- ============================================================
-- INTERFACE PRINCIPAL
-- ============================================================

function M.reset()
    current_example = 1
    active_system = nil
    example_roots = {}   -- lazy; nada e construido aqui
end

function M.update(input, frame)
    local was_active = (active_system ~= nil)   -- captura ANTES de zerar
    ui.cls(0)

    ui.print("EXEMPLOS DE LAYOUT (" .. current_example .. "/" .. total_examples .. ")", 170, 4, 6)

    if show_help then
        ui.print(get_example_description(current_example), 170, 18, 2)
        ui.print("ENTER para jogar | ↑↓ trocar | G ajuda", 170, 32, 1)
    else
        ui.print("(G=ajuda)", 170, 18, 1)
    end

    ui.rect(168, 48, 470, 266, 6)

    if active_system then
        active_system:update(frame)
        ui.layout(active_system.root, 170, 54)

        if Utils.pressed(BTN_X) and Utils.held(DOWN) then
            active_system = nil
        end
    else
        local ex = get_example(current_example)
        if ex then ui.layout(ex.root, 170, 54) end

        if Utils.pressed(BTN_Z) then
            active_system = ex
        end
    end

    if Utils.pressed(UP) and not active_system then
        current_example = current_example - 1
        if current_example < 1 then current_example = total_examples end
    end

    if Utils.pressed(DOWN) and not active_system then
        current_example = current_example + 1
        if current_example > total_examples then current_example = 1 end
    end

    if Utils.pressed(BTN_G) then
        show_help = not show_help
    end

    -- 1º DOWN+B sai do jogo p/ o menu de seleção; 2º DOWN+B sai p/ a sala.
    if Utils.pressed(BTN_X) and Utils.held(DOWN) and not was_active then
        LupiDebug.state = LupiDebug.test_return_state or "room"
        LupiDebug.active_test = nil
    end
end

return M
