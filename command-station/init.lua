-- Fris' Command Station
-- Voice command controller for macOS via Hammerspoon
-- https://github.com/anthonfrisby/desktop-controller

local M = {}

-- Configuration
local WINDOW_WIDTH = 440   -- 400 + 40 padding (20 each side)
local WINDOW_HEIGHT = 500  -- Increased for logo

-- Module-level variables
local webview = nil
local commands = {}

-- Get the path to this module's directory
local function getModulePath()
    local info = debug.getinfo(1, "S")
    local path = info.source:match("^@(.*/)")
    return path
end

-- Load commands from JSON file
local function loadStaticCommands()
    local modulePath = getModulePath()
    local configPath = modulePath .. "commands.json"

    local file = io.open(configPath, "r")
    if not file then
        hs.alert.show("Command Station: Could not load commands.json")
        return {}
    end

    local content = file:read("*a")
    file:close()

    local success, config = pcall(hs.json.decode, content)
    if not success or not config then
        hs.alert.show("Command Station: Invalid JSON in commands.json")
        return {}
    end

    local cmds = config.commands or {}
    local enabled = {}
    for _, cmd in ipairs(cmds) do
        if cmd.enabled ~= false then
            table.insert(enabled, cmd)
        end
    end
    return enabled
end

-- Discover applications from filesystem
local function discoverApps()
    local appDirs = {
        "/Applications",
        "/System/Applications",
        "/Applications/Utilities",
        "/System/Applications/Utilities",
        os.getenv("HOME") .. "/Applications"
    }

    local apps = {}
    local seen = {}  -- Track seen app names to avoid duplicates

    for _, dir in ipairs(appDirs) do
        -- Use ls to list .app bundles
        local handle = io.popen('ls -1 "' .. dir .. '" 2>/dev/null | grep "\\.app$"')
        if handle then
            for line in handle:lines() do
                -- Remove .app extension to get app name
                local appName = line:gsub("%.app$", "")
                local appNameLower = appName:lower()

                -- Skip if we've already seen this app (prefer first occurrence)
                if not seen[appNameLower] then
                    seen[appNameLower] = true

                    -- Get app icon
                    local appPath = dir .. "/" .. line
                    local iconDataUri = nil
                    local icon = hs.image.iconForFile(appPath)
                    if icon then
                        icon = icon:size({w = 32, h = 32})
                        iconDataUri = icon:encodeAsURLString()
                    end

                    -- Create command entry
                    table.insert(apps, {
                        phrases = {
                            appNameLower,
                            "open " .. appNameLower,
                            "launch " .. appNameLower
                        },
                        action = {
                            type = "app",
                            value = appName
                        },
                        icon = iconDataUri,
                        _isAutoDiscovered = true
                    })
                end
            end
            handle:close()
        end
    end

    return apps
end

-- Merge static commands with discovered apps (static takes priority)
local function loadCommands()
    local staticCommands = loadStaticCommands()
    local discoveredApps = discoverApps()

    -- Build a set of phrases from static commands for deduplication
    local staticPhrases = {}
    for _, cmd in ipairs(staticCommands) do
        for _, phrase in ipairs(cmd.phrases) do
            staticPhrases[phrase:lower()] = true
        end
    end

    -- Add discovered apps that don't conflict with static commands
    local mergedCommands = {}

    -- Add all static commands first
    for _, cmd in ipairs(staticCommands) do
        table.insert(mergedCommands, cmd)
    end

    -- Add discovered apps, filtering out any that conflict
    for _, app in ipairs(discoveredApps) do
        local dominated = false
        for _, phrase in ipairs(app.phrases) do
            if staticPhrases[phrase:lower()] then
                dominated = true
                break
            end
        end

        if not dominated then
            table.insert(mergedCommands, app)
        end
    end

    return mergedCommands
end

-- Execute an action
local function executeAction(action)
    if action.type == "space" then
        local spaces = hs.spaces.spacesForScreen()
        if spaces and spaces[action.value] then
            hs.spaces.gotoSpace(spaces[action.value])
        else
            -- Fallback: use keyboard shortcut Control+N
            hs.eventtap.keyStroke({"ctrl"}, tostring(action.value))
        end

    elseif action.type == "app" then
        hs.application.launchOrFocus(action.value)

    elseif action.type == "lock" then
        hs.caffeinate.lockScreen()

    elseif action.type == "mute_toggle" then
        local device = hs.audiodevice.defaultOutputDevice()
        if device then
            device:setMuted(not device:muted())
        end

    elseif action.type == "volume" then
        local device = hs.audiodevice.defaultOutputDevice()
        if device then
            local current = device:volume() or 50
            local delta = action.value == "up" and 10 or -10
            device:setVolume(math.max(0, math.min(100, current + delta)))
        end

    elseif action.type == "media" then
        if action.value == "play_pause" then
            hs.eventtap.event.newSystemKeyEvent("PLAY", true):post()
            hs.eventtap.event.newSystemKeyEvent("PLAY", false):post()
        elseif action.value == "next" then
            hs.eventtap.event.newSystemKeyEvent("NEXT", true):post()
            hs.eventtap.event.newSystemKeyEvent("NEXT", false):post()
        elseif action.value == "previous" then
            hs.eventtap.event.newSystemKeyEvent("PREVIOUS", true):post()
            hs.eventtap.event.newSystemKeyEvent("PREVIOUS", false):post()
        end

    elseif action.type == "sleep_display" then
        hs.task.new("/usr/bin/pmset", nil, {"displaysleepnow"}):start()
    end
end

-- Hide the webview
local function hideWebview()
    if webview then
        webview:hide()
    end
end

-- Handle messages from the webview
local function handleMessage(msg)
    if not msg or not msg.body then return end

    local body = msg.body

    if body.action == "execute" and body.command then
        hideWebview()
        executeAction(body.command.action)
    elseif body.action == "close" then
        hideWebview()
    end
end

-- Show the webview
local function showWebview()
    if not webview then
        return
    end

    -- Center on screen
    local screen = hs.screen.mainScreen()
    local screenFrame = screen:frame()
    local x = screenFrame.x + (screenFrame.w - WINDOW_WIDTH) / 2
    local y = screenFrame.y + (screenFrame.h - WINDOW_HEIGHT) / 3  -- Upper third

    webview:frame({
        x = x,
        y = y,
        w = WINDOW_WIDTH,
        h = WINDOW_HEIGHT
    })

    webview:show()
    webview:bringToFront(true)

    -- Move window to current space and focus it
    local win = webview:hswindow()
    if win then
        local currentSpace = hs.spaces.focusedSpace()
        if currentSpace then
            hs.spaces.moveWindowToSpace(win, currentSpace)
        end
        win:focus()
    end

    -- Clear input and reinitialize commands, then focus input
    local commandsJson = hs.json.encode(commands)
    hs.timer.doAfter(0.15, function()
        -- Focus window again to be sure
        local w = webview:hswindow()
        if w then
            w:focus()
        end

        webview:evaluateJavaScript(string.format([[
            document.getElementById('command-input').value = '';
            initCommands(%s);
            setTimeout(function() {
                var input = document.getElementById('command-input');
                input.focus();
                input.select();
            }, 50);
        ]], commandsJson))
    end)
end

-- Create the webview
local function createWebview()
    local modulePath = getModulePath()
    local htmlPath = modulePath .. "ui.html"

    -- Read the HTML file
    local file = io.open(htmlPath, "r")
    if not file then
        hs.alert.show("Command Station: Could not load ui.html")
        return
    end
    local html = file:read("*a")
    file:close()

    -- Create user content controller for JS -> Lua communication
    local controller = hs.webview.usercontent.new("hammerspoon")
    controller:setCallback(handleMessage)

    -- Create webview with controller
    webview = hs.webview.new(
        {x = 0, y = 0, w = WINDOW_WIDTH, h = WINDOW_HEIGHT},
        {developerExtrasEnabled = false},
        controller
    )

    webview:windowStyle({"borderless"})
    webview:level(hs.drawing.windowLevels.floating)
    webview:allowTextEntry(true)
    webview:transparent(true)
    webview:html(html)
    webview:allowGestures(false)
    webview:allowNewWindows(false)
    webview:behaviorAsLabels({"moveToActiveSpace"})
    webview:windowTitle("Command Station")
    webview:deleteOnClose(false)
end

-- Initialize the module
local function init()
    -- Load commands
    commands = loadCommands()

    -- Create the webview
    createWebview()

    -- Bind the hotkey (F3)
    hs.hotkey.bind({}, "F3", function()
        if webview and webview:isVisible() then
            hideWebview()
        else
            showWebview()
        end
    end)

    -- Store references
    M.webview = webview
    M.commands = commands
    M.show = showWebview
    M.hide = hideWebview

    -- Count discovered apps vs static commands
    local discoveredCount = 0
    for _, cmd in ipairs(commands) do
        if cmd._isAutoDiscovered then
            discoveredCount = discoveredCount
 + 1
        end
    end
    local staticCount = #commands - discoveredCount

    hs.alert.show(string.format("Command Station: %d commands (%d apps discovered)", #commands, discoveredCount))
end

-- Initialize on load
init()

return M
