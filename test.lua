local provider, timer
local cursor = { x = 100, y = 100 }
local workspace = { id = 1 }
local active_window = { address = "master", floating = false, workspace = workspace }

hl = {
    layout = {
        register = function(name, value)
            assert(name == "master_spotlight")
            provider = value
        end,
    },
    timer = function(callback)
        timer = {
            callback = callback,
            enabled = true,
            set_enabled = function(self, value) self.enabled = value end,
        }
        return timer
    end,
    on = function() end,
    dispatch = function() end,
    dsp = { layout = function() return {} end },
    get_active_window = function() return active_window end,
    get_active_workspace = function() return workspace end,
    get_cursor_pos = function() return cursor end,
    get_config = function(key)
        if key == "master.mfact" then return 0.60 end
        if key == "master.orientation" then return "right" end
    end,
    is_key_down = function(key) return key == "Super_L" end,
}

local spotlight = require("master-spotlight")
local targets = {
    {
        window = active_window,
        place = function(self, box) self.box = box end,
    },
    {
        window = { address = "slave", floating = false, workspace = workspace },
        place = function(self, box) self.box = box end,
    },
}
local ctx = {
    targets = targets,
    area = { x = 0, y = 0, w = 1000, h = 800 },
}

provider.recalculate(ctx)
assert(targets[1].box.w == 600)

spotlight.begin_resize()
cursor = { x = 200, y = 100 }
timer.callback()
provider.recalculate(ctx)
assert(targets[1].box.w == 500)

spotlight.end_resize()
assert(not timer.enabled)

print("master spotlight smoke test: ok")
