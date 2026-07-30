local workspace_states = {}
local active_resize = nil
local resize_timer

local function stop_resize()
    active_resize = nil
    resize_timer:set_enabled(false)
end

local function begin_resize()
    local window = hl.get_active_window()
    local workspace = hl.get_active_workspace()
    local state = workspace and workspace_states[workspace.id]
    local cursor = hl.get_cursor_pos()

    if not window or window.floating or not state or not state.area or not cursor then
        return
    end

    active_resize = {
        workspace_id = workspace.id,
        state = state,
        cursor = cursor,
        mfact = state.mfact or hl.get_config("master.mfact") or 0.60,
        orientation = hl.get_config("master.orientation") or "right",
    }
    resize_timer:set_enabled(true)
end

resize_timer = hl.timer(function()
    if not active_resize then return end

    local workspace = hl.get_active_workspace()
    if not workspace or workspace.id ~= active_resize.workspace_id
        or (not hl.is_key_down("Super_L") and not hl.is_key_down("Super_R")) then
        stop_resize()
        return
    end

    local cursor = hl.get_cursor_pos()
    if not cursor then return end

    local resize = active_resize
    local area = resize.state.area
    local horizontal = resize.orientation == "left" or resize.orientation == "right"
    local delta = horizontal and (cursor.x - resize.cursor.x) or (cursor.y - resize.cursor.y)
    local span = horizontal and area.w or area.h
    local sign = (resize.orientation == "left" or resize.orientation == "top") and 1 or -1

    resize.state.mfact = math.max(0.05, math.min(0.95, resize.mfact + sign * delta / span))
    hl.dispatch(hl.dsp.layout("focus"))
end, { timeout = 16, type = "repeat" })
resize_timer:set_enabled(false)

hl.layout.register("master_spotlight", {
    recalculate = function(ctx)
        local targets = {}
        for _, target in ipairs(ctx.targets) do
            if target.window and not target.window.floating then
                table.insert(targets, target)
            end
        end

        local n = #targets
        if n == 0 then return end

        local ws_id = 0
        local active_ws = hl.get_active_workspace()
        if active_ws then
            ws_id = active_ws.id
        end
        for _, target in ipairs(targets) do
            if target.window and target.window.workspace then
                ws_id = target.window.workspace.id
                break
            end
        end

        if not workspace_states[ws_id] then
            workspace_states[ws_id] = {
                expanded = true,
                last_slave_addr = nil,
                master_addr = nil,
                last_compositor_order = nil,
            }
        end
        local state = workspace_states[ws_id]
        state.area = {
            x = ctx.area.x,
            y = ctx.area.y,
            w = ctx.area.w,
            h = ctx.area.h,
        }

        local current_order = {}
        for _, target in ipairs(targets) do
            if target.window then
                table.insert(current_order, target.window.address)
            end
        end

        local is_swap = false
        if state.last_compositor_order and #current_order == #state.last_compositor_order then
            for i = 1, #current_order do
                if current_order[i] ~= state.last_compositor_order[i] then
                    is_swap = true
                    break
                end
            end
        end
        if is_swap then
            state.master_addr = nil
        end
        state.last_compositor_order = current_order

        if state.master_addr then
            local master_idx = nil
            for i, target in ipairs(targets) do
                if target.window and target.window.address == state.master_addr then
                    master_idx = i
                    break
                end
            end
            if master_idx and master_idx ~= 1 then
                local tmp = targets[1]
                targets[1] = targets[master_idx]
                targets[master_idx] = tmp
            end
        end

        if n == 1 then
            targets[1]:place(ctx.area)
            return
        end

        local mfact = state.mfact or hl.get_config("master.mfact") or 0.60
        local orientation = hl.get_config("master.orientation") or "right"

        local master_box, slave_box = {}, {}
        if orientation == "left" then
            local mw = math.floor(ctx.area.w * mfact)
            local sw = ctx.area.w - mw
            master_box = { x = ctx.area.x, y = ctx.area.y, w = mw, h = ctx.area.h }
            slave_box = { x = ctx.area.x + mw, y = ctx.area.y, w = sw, h = ctx.area.h }
        elseif orientation == "right" then
            local mw = math.floor(ctx.area.w * mfact)
            local sw = ctx.area.w - mw
            master_box = { x = ctx.area.x + sw, y = ctx.area.y, w = mw, h = ctx.area.h }
            slave_box = { x = ctx.area.x, y = ctx.area.y, w = sw, h = ctx.area.h }
        elseif orientation == "top" then
            local mh = math.floor(ctx.area.h * mfact)
            local sh = ctx.area.h - mh
            master_box = { x = ctx.area.x, y = ctx.area.y, w = ctx.area.w, h = mh }
            slave_box = { x = ctx.area.x, y = ctx.area.y + mh, w = ctx.area.w, h = sh }
        else
            local mh = math.floor(ctx.area.h * mfact)
            local sh = ctx.area.h - mh
            master_box = { x = ctx.area.x, y = ctx.area.y + sh, w = ctx.area.w, h = mh }
            slave_box = { x = ctx.area.x, y = ctx.area.y, w = ctx.area.w, h = sh }
        end

        targets[1]:place(master_box)

        if state.expanded then
            local active_win = hl.get_active_window()
            local active_addr = active_win and active_win.address
            local active_slave_target = nil

            for i = 2, n do
                local target = targets[i]
                if target.window and target.window.address == active_addr then
                    active_slave_target = target
                    state.last_slave_addr = active_addr
                    break
                end
            end

            if not active_slave_target and state.last_slave_addr then
                for i = 2, n do
                    local target = targets[i]
                    if target.window and target.window.address == state.last_slave_addr then
                        active_slave_target = target
                        break
                    end
                end
            end

            if not active_slave_target then
                active_slave_target = targets[2]
                if active_slave_target and active_slave_target.window then
                    state.last_slave_addr = active_slave_target.window.address
                end
            end

            for i = 2, n do
                local target = targets[i]
                if target == active_slave_target then
                    target:place(slave_box)
                else
                    target:place({ x = -9999, y = -9999, w = 100, h = 100 })
                end
            end
        else
            local num_slaves = n - 1
            if orientation == "top" or orientation == "bottom" then
                local sw_i = math.floor(slave_box.w / num_slaves)
                for i = 2, n do
                    local target = targets[i]
                    local cur_w = sw_i
                    if i == n then
                        cur_w = slave_box.w - (num_slaves - 1) * sw_i
                    end
                    target:place({
                        x = slave_box.x + (i - 2) * sw_i,
                        y = slave_box.y,
                        w = cur_w,
                        h = slave_box.h,
                    })
                end
            else
                local sh_i = math.floor(slave_box.h / num_slaves)
                for i = 2, n do
                    local target = targets[i]
                    local cur_h = sh_i
                    if i == n then
                        cur_h = slave_box.h - (num_slaves - 1) * sh_i
                    end
                    target:place({
                        x = slave_box.x,
                        y = slave_box.y + (i - 2) * sh_i,
                        w = slave_box.w,
                        h = cur_h,
                    })
                end
            end
        end
    end,

    layout_msg = function(ctx, msg)
        local targets = {}
        for _, target in ipairs(ctx.targets) do
            if target.window and not target.window.floating then
                table.insert(targets, target)
            end
        end
        local n = #targets
        if n == 0 then return end

        local ws_id = 0
        local active_ws = hl.get_active_workspace()
        if active_ws then
            ws_id = active_ws.id
        end
        for _, target in ipairs(targets) do
            if target.window and target.window.workspace then
                ws_id = target.window.workspace.id
                break
            end
        end

        if not workspace_states[ws_id] then
            workspace_states[ws_id] = {
                expanded = true,
                last_slave_addr = nil,
                master_addr = nil,
                last_compositor_order = nil,
            }
        end
        local state = workspace_states[ws_id]

        if msg == "toggle" then
            state.expanded = not state.expanded
            return true
        elseif msg == "expand" then
            state.expanded = true
            return true
        elseif msg == "restore" then
            state.expanded = false
            return true
        elseif string.match(msg, "^mfact%s") or msg == "mfact" then
            local val_str = string.match(msg, "^mfact%s+(.+)$")
            if val_str then
                local val = tonumber(val_str)
                if val then
                    local is_relative = string.match(val_str, "^[+-]")
                    local current_mfact = state.mfact or hl.get_config("master.mfact") or 0.60
                    if is_relative then
                        state.mfact = math.max(0.05, math.min(0.95, current_mfact + val))
                    else
                        state.mfact = math.max(0.05, math.min(0.95, val))
                    end
                end
            end
            return true
        elseif msg == "swapwithmaster" or string.match(msg, "^swapwithmaster") then
            if n <= 1 then return true end

            local current_master_target = targets[1]
            if state.master_addr then
                for _, target in ipairs(targets) do
                    if target.window and target.window.address == state.master_addr then
                        current_master_target = target
                        break
                    end
                end
            end

            local active_win = hl.get_active_window()
            if not active_win then return true end

            if current_master_target.window and active_win.address == current_master_target.window.address then
                local slave_target = nil
                if state.last_slave_addr then
                    for i = 2, n do
                        local target = targets[i]
                        if target.window and target.window.address == state.last_slave_addr and target ~= current_master_target then
                            slave_target = target
                            break
                        end
                    end
                end
                if not slave_target then
                    for i = 1, n do
                        local target = targets[i]
                        if target ~= current_master_target then
                            slave_target = target
                            break
                        end
                    end
                end
                if slave_target and slave_target.window then
                    state.master_addr = slave_target.window.address
                end
            else
                state.master_addr = active_win.address
            end
            return true
        end

        return true
    end,
})

hl.on("window.active", function()
    hl.dispatch(hl.dsp.layout("focus"))
end)

return {
    begin_resize = begin_resize,
    end_resize = stop_resize,
}
