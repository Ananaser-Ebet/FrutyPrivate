-- WindUI 1.6.66, pinned to the same revision as message (3).txt.
-- The adapter preserves Fruty's settings API; the library owns the actual UI.
local WINDUI_COMMIT = "d2c9bac5f96f997418d680d19cb759892542e492"
local ICONS_COMMIT = "46d30c19ba7bc601d6ec794a48dc3a89568b1eec"
local WINDUI_URL = "https://raw.githubusercontent.com/Footagesus/WindUI/" .. WINDUI_COMMIT .. "/dist/main.lua"

local function createScope()
    local scope = {Stopped = false, Connections = {}, Instances = {}, Threads = {}}
    local engineTask, engineInstance = task, Instance
    local function requireActive()
        if scope.Stopped then error("Fruty UI is unloaded", 0) end
    end
    local function invoke(callback, ...)
        if scope.Stopped then return end
        local thread = coroutine.running()
        scope.Threads[thread] = true
        local result = table.pack(pcall(callback, ...))
        scope.Threads[thread] = nil
        if not result[1] then
            if not scope.Stopped then error(result[2], 0) end
            return
        end
        return table.unpack(result, 2, result.n)
    end
    function scope.Connect(signal, callback)
        requireActive()
        local connection = signal:Connect(function(...) return invoke(callback, ...) end)
        scope.Connections[connection] = true
        return connection
    end
    scope.Instance = setmetatable({new = function(...)
        requireActive()
        local object = engineInstance.new(...)
        scope.Instances[object] = true
        return object
    end}, {__index = engineInstance})
    local function schedule(method, seconds, callback, ...)
        requireActive()
        local thread = coroutine.create(function(...) return invoke(callback, ...) end)
        scope.Threads[thread] = true
        local ok, problem
        if seconds == nil then ok, problem = pcall(method, thread, ...)
        else ok, problem = pcall(method, seconds, thread, ...) end
        if not ok then scope.Threads[thread] = nil; error(problem, 0) end
        return thread
    end
    scope.Task = setmetatable({
        spawn = function(callback, ...) return schedule(engineTask.spawn, nil, callback, ...) end,
        defer = function(callback, ...) return schedule(engineTask.defer, nil, callback, ...) end,
        delay = function(seconds, callback, ...) return schedule(engineTask.delay, seconds, callback, ...) end,
        cancel = function(thread) engineTask.cancel(thread); scope.Threads[thread] = nil end,
    }, {__index = engineTask})
    function scope:Destroy()
        if self.Stopped then return end
        self.Stopped = true
        local errors = {}
        local function attempt(callback)
            local ok, problem = pcall(callback)
            if not ok then errors[#errors + 1] = tostring(problem) end
        end
        for connection in pairs(self.Connections) do attempt(function() connection:Disconnect() end) end
        local current = coroutine.running()
        for thread in pairs(self.Threads) do
            if thread ~= current and coroutine.status(thread) == "suspended" then
                attempt(function() engineTask.cancel(thread) end)
            end
        end
        for object in pairs(self.Instances) do attempt(function() object:Destroy() end) end
        table.clear(self.Connections); table.clear(self.Threads); table.clear(self.Instances)
        if #errors > 0 then error(table.concat(errors, "; "), 0) end
    end
    return scope
end

local function prepareSource(source)
    local icons, properties, simple
    source, icons = source:gsub("https://raw%.githubusercontent%.com/Footagesus/Icons/refs/heads/main/",
        "https://raw.githubusercontent.com/Footagesus/Icons/" .. ICONS_COMMIT .. "/")
    source, properties = source:gsub('([%a_][%w_%.]*:GetPropertyChangedSignal"[^"]+"):Connect%(',
        "__FrutyScope.Connect(%1,")
    source, simple = source:gsub("([%a_][%w_%.]*):Connect%(", "__FrutyScope.Connect(%1,")
    if icons ~= 6 or properties ~= 4 or simple ~= 21 or source:find(":Connect%(") then
        error("WINDUI_BUNDLE_LAYOUT_CHANGED", 0)
    end
    return "return function(__FrutyScope)\nlocal Instance = __FrutyScope.Instance\nlocal task = __FrutyScope.Task\n"
        .. source .. "\nend"
end

return function()
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local ui = {Alive = true, Visible = true, Controls = {}, Theme = "Violet", MenuBind = Enum.KeyCode.RightShift,
        ThemeNames = {"Violet", "Graphite", "Glacier", "Ember", "Pearl"}}
    local scope = createScope()
    local library, window
    local syncing = false
    local pages, accentObjects, dropdowns = {}, {}, {}
    local accent = Color3.fromRGB(167, 139, 250)
    local function connect(signal, callback) return scope.Connect(signal, callback) end
    local function new(className, properties, parent)
        local object = scope.Instance.new(className)
        for key, value in pairs(properties) do object[key] = value end
        object.Parent = parent
        return object
    end
    local function callback(fn)
        return function(...)
            if ui.Alive and not syncing then return fn(...) end
        end
    end
    local function register(refresh)
        ui.Controls[#ui.Controls + 1] = refresh
    end
    function ui:Refresh()
        if not self.Alive or syncing then return end
        syncing = true
        local ok, problem = pcall(function() for _, refresh in ipairs(self.Controls) do refresh() end end)
        syncing = false
        if not ok then error(problem, 0) end
    end
    local themeColors = {
        Violet = {"111015", "1D1925", "EFEAF7", "8F859F", "30283F", "19161F", "262031", "352747"},
        Graphite = {"171B22", "202631", "F5F8FC", "A4AFBF", "303A47", "1D232C", "2A3340", "374657"},
        Glacier = {"101B22", "182A33", "EAF8FC", "8CAAB9", "224653", "15242C", "203A46", "295565"},
        Ember = {"211913", "30231A", "FFF0E5", "BD9C86", "4A3426", "291F18", "3C2D22", "563B28"},
        Pearl = {"EBEFF5", "FFFFFF", "1D293A", "637188", "D6E0EC", "F7F9FC", "E2E8F1", "D1DEEF"},
    }
    local function applyTheme()
        local colors = themeColors[ui.Theme]
        library:AddTheme({Name = "Fruty Private", Accent = accent, Primary = accent, Outline = accent,
            Icon = accent, Background = Color3.fromHex(colors[1]), Dialog = Color3.fromHex(colors[2]),
            Text = Color3.fromHex(colors[3]), Placeholder = Color3.fromHex(colors[4]),
            Button = Color3.fromHex(colors[5]), PanelBackground = Color3.fromHex(colors[6]),
            PanelBackgroundTransparency = 0, TabBackgroundHover = Color3.fromHex(colors[7]),
            TabBackgroundHoverTransparency = 0, TabBackgroundActive = Color3.fromHex(colors[8]),
            TabBackgroundActiveTransparency = 0, TabBorder = accent, TabBorderTransparencyActive = 0.65,
            WindowTopbarTitle = Color3.fromHex(colors[3])})
        library:SetTheme("Fruty Private")
        for _, object in ipairs(accentObjects) do if object.Parent then object.TextColor3 = accent end end
    end
    function ui:SetTheme(name)
        if not themeColors[name] then return false end
        self.Theme = name; applyTheme(); return true
    end
    function ui:GetTheme() return self.Theme end
    function ui:SetAccent(color)
        if typeof(color) ~= "Color3" then return false end
        accent = color; applyTheme(); return true
    end
    function ui:GetAccentColor() return accent end
    function ui:SetMenuBind(keyCode) self.MenuBind = keyCode end
    function ui:GetMenuBind() return self.MenuBind end
    function ui:Notify(title, message, failed)
        if self.Alive then
            library:Notify({Title = title, Content = tostring(message), Duration = failed and 6 or 4,
                Icon = failed and "circle-alert" or "info"})
        end
    end
    function ui:SetVisible(value)
        if not self.Alive then return end
        self.Visible = value == true
        if self.Visible then window:Open() else window:Close() end
    end
    function ui:IsPointerOver()
        if not self.Alive or not self.Visible then return false end
        local pointer = Input:GetMouseLocation()
        local function contains(object)
            local position, size = object.AbsolutePosition, object.AbsoluteSize
            return object.Visible and pointer.X >= position.X and pointer.Y >= position.Y
                and pointer.X <= position.X + size.X and pointer.Y <= position.Y + size.Y
        end
        if contains(window.UIElements.Main) then return true end
        for _, dropdown in ipairs(dropdowns) do
            if contains(dropdown.UIElements.MenuCanvas) then return true end
        end
        return false
    end
    function ui:Destroy()
        if not self.Alive then return end
        self.Alive, self.Visible, self.CapturingBind = false, false, nil
        if window then
            window.ToggleKey = nil
            window.IsOpenButtonEnabled, window.Destroyed, window.Closed, window.CanDropdown = false, true, true, false
            window.OnOpenCallback, window.OnCloseCallback, window.OnDestroyCallback = nil, nil, nil
        end
        local ok, problem = pcall(function() scope:Destroy() end)
        if library then
            local creator = library.Creator
            if creator then
                for _, key in ipairs({"Signals", "Objects", "FontObjects", "LocalizationObjects", "ThemeChangeCallbacks"}) do
                    if type(creator[key]) == "table" then table.clear(creator[key]) end
                end
            end
            library.Window, library.CurrentInput = nil, nil
        end
        for _, page in ipairs(pages) do table.clear(page.Elements) end
        if window then table.clear(window.AllElements) end
        table.clear(self.Controls); table.clear(accentObjects); table.clear(dropdowns); table.clear(pages)
        if not ok then error(problem, 0) end
    end

    local ok, problem = pcall(function()
        local source = game:HttpGet(WINDUI_URL)
        if type(source) ~= "string" or source == "" then error("WINDUI_FETCH_FAILED", 0) end
        local compiled, compileError = loadstring(prepareSource(source), "=Fruty-WindUI-1.6.66")
        if not compiled then error(compileError, 0) end
        library = compiled()(scope)
        if type(library) ~= "table" or library.Version ~= "1.6.66" then error("WINDUI_VERSION_MISMATCH", 0) end
        applyTheme()
        window = library:CreateWindow({Title = "Fruty Private", Theme = "Fruty Private",
            Size = UDim2.fromOffset(750, 500), SideBarWidth = 165, Radius = 12,
            Resizable = false, AutoScale = true, Transparent = false, Acrylic = false,
            HideSearchBar = true, ScrollBarEnabled = false, Topbar = {Height = 48, ButtonsType = "Default"},
            OpenButton = {Enabled = false}, User = {Enabled = false, Anonymous = true}})
        if not window then error("WINDUI_WINDOW_FAILED", 0) end
        ui.Window = window
        -- Fruty owns keyboard capture; the upstream ToggleKey handler is unused.
        window:SetToggleKey(nil)
        window:DisableTopbarButtons({"Close", "Fullscreen"})
        window:OnOpen(function() ui.Visible = true end)
        window:OnClose(function()
            ui.Visible, ui.CapturingBind = false, nil
            for _, control in ipairs(dropdowns) do if control.Opened then control:Close() end end
        end)
        window.Destroy = function() ui:Destroy() end
        -- Overlays remain visible when only the menu is minimized.
        ui.Root = new("ScreenGui", {Name = "FrutyPrivateOverlays", IgnoreGuiInset = true,
            ResetOnSpawn = false, DisplayOrder = 79, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, library.ScreenGui.Parent)
        library.ScreenGui.DisplayOrder = 80
        library.DropdownGui.DisplayOrder = 81
        library.TooltipGui.DisplayOrder = 82
        library.NotificationGui.DisplayOrder = 83
        connect(Input.InputBegan, function(event, processed)
            local capture = ui.CapturingBind
            if capture then
                ui.ConsumedInput = event
                local key = event.KeyCode
                if key == Enum.KeyCode.Escape then ui.CapturingBind = nil
                elseif key ~= Enum.KeyCode.Unknown then
                    ui.CapturingBind = nil
                    capture.Write((key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete) and Enum.KeyCode.Unknown or key)
                end
                ui:Refresh()
                return
            end
            if not processed and not Input:GetFocusedTextBox() and event.KeyCode == ui.MenuBind then
                ui:SetVisible(not ui.Visible)
            end
        end)
        connect(Input.WindowFocusReleased, function() ui.CapturingBind = nil; ui:Refresh() end)
    end)
    if not ok then
        local cleaned, cleanupError = pcall(function() ui:Destroy() end)
        error(tostring(problem) .. (cleaned and "" or "; cleanup: " .. tostring(cleanupError)), 0)
    end

    local pageIcons = {Aim = "swords", Weapons = "crosshair", Visuals = "eye", World = "globe",
        Misc = "settings-2", Friends = "users", Configs = "folder-cog", Settings = "sliders-horizontal"}
    function ui:Page(name, customIcon)
        local page = window:Tab({Title = name, Icon = customIcon or pageIcons[name], Border = true,
            ShowTabTitle = false, CustomEmptyPage = {Icon = false, Title = false, Desc = false}})
        pages[#pages + 1] = page
        if #pages == 1 then page:Select() end
        return page
    end
    local function track(page, control)
        if page.FrutySettings then
            table.insert(page.FrutySettings.Controls, control)
            control.ElementFrame.Visible = false
        end
        return control
    end
    -- Settings stay in native, top-level WindUI rows to avoid its nested index bug.
    function ui:BeginSettings(page, caption)
        local group = {Controls = {}, Open = false}
        local button = page:Button({Title = caption, Icon = "settings-2", Desc = "Click to expand",
            Callback = callback(function()
                group.Open = not group.Open
                for _, control in ipairs(group.Controls) do control.ElementFrame.Visible = group.Open end
                group.Button:SetDesc(group.Open and "Click to collapse" or "Click to expand")
            end)})
        group.Button = button
        page.FrutySettings = group
    end
    function ui:EndSettings(page) page.FrutySettings = nil end
    function ui:Heading(page, caption) page:Section({Title = caption, TextSize = 16}) end
    function ui:Bind(page, caption, read, write)
        local control
        local capture = {Write = write}
        control = track(page, page:Button({Title = caption, Icon = "keyboard", Callback = callback(function()
            ui.CapturingBind = capture; ui:Refresh()
        end)}))
        register(function()
            local value = read()
            control:SetDesc(ui.CapturingBind == capture and "Press a key · Escape cancels · Backspace clears"
                or (value and value ~= Enum.KeyCode.Unknown and value.Name or "Not assigned"))
        end)
        ui:Refresh()
        return control
    end
    function ui:Toggle(page, caption, read, write, adjacent, binding, options)
        local control = track(page, page:Toggle({Title = caption, Value = read(), Callback = callback(function(value)
            write(value); ui:Refresh()
        end)}))
        register(function() control:Set(read(), false) end)
        if options and options.Beta then
            local title = control.ToggleFrame.UIElements.Title
            local badge = new("TextButton", {Name = "BetaInfo", Text = "BETA", TextSize = 10,
                Font = Enum.Font.GothamBold, TextColor3 = accent, BackgroundTransparency = 0.85,
                BackgroundColor3 = accent, BorderSizePixel = 0, AutoButtonColor = true,
                Size = UDim2.fromOffset(42, 19), ZIndex = title.ZIndex + 2}, title)
            new("UICorner", {CornerRadius = UDim.new(0, 5)}, badge)
            accentObjects[#accentObjects + 1] = badge
            local function positionBadge()
                title.Size = UDim2.new(1, -50, 0, 0)
                badge.Position = UDim2.new(0, math.min(title.TextBounds.X, title.AbsoluteSize.X) + 8, 0, 0)
            end
            connect(title:GetPropertyChangedSignal("TextBounds"), positionBadge)
            connect(title:GetPropertyChangedSignal("AbsoluteSize"), positionBadge)
            connect(badge.Activated, function() ui:Notify(caption .. " · Beta", options.Beta) end)
            positionBadge()
        end
        if adjacent or binding then
            self:BeginSettings(page, caption .. " settings")
            if adjacent then self:Choice(page, "Target mode", adjacent.Read, adjacent.Write) end
            if binding then self:Bind(page, "Keybind", binding.Read, binding.Write) end
            self:EndSettings(page)
        end
        return control
    end
    function ui:Choice(page, caption, read, advance)
        local control = track(page, page:Button({Title = caption, Desc = tostring(read()), Icon = "chevrons-left-right",
            Callback = callback(function() advance(); ui:Refresh() end)}))
        register(function() control:SetDesc(tostring(read())) end)
        return control
    end
    local numberRanges = {
        ["Silent lead time · s"] = {0, 0.5, 0.005}, ["Aimbot lead time · s"] = {0, 0.5, 0.005},
        ["Smoothing · s"] = {0.04, 1.5, 0.01}, ["Aim speed · deg/s"] = {5, 360, 1},
        ["Curve"] = {0, 0.6, 0.01}, ["FOV radius · px"] = {20, 800, 1},
        ["Max distance · studs"] = {50, 10000, 1}, ["Trigger radius · px"] = {2, 80, 1},
        ["Trigger peek lead · s"] = {0, 0.25, 0.005}, ["Spin speed · deg/s"] = {90, 14400, 30},
        ["Yaw offset · deg"] = {-180, 180, 1}, ["Pitch angle · deg"] = {-75, 75, 1},
        ["Random interval · s"] = {0.05, 5, 0.05}, ["Self chams opacity"] = {0, 1, 0.01},
    }
    function ui:Number(page, caption, read, write, range)
        local control
        range = range or numberRanges[caption]
        if range then
            control = track(page, page:Slider({Title = caption, Step = range[3], Width = 170,
                Value = {Min = range[1], Max = range[2], Default = read()},
                Callback = callback(write)}))
            register(function() control:Set(read()) end)
            return control
        end
        control = track(page, page:Input({Title = caption, Value = tostring(read()), Placeholder = "Number",
            Callback = callback(function(value) write(tonumber(value)) end)}))
        register(function()
            local value = tostring(read())
            if control.Value ~= value then control:Set(value) end
        end)
        return control
    end
    function ui:RGB(page, read, write)
        for index, channel in ipairs({"Red", "Green", "Blue"}) do
            self:Number(page, "Custom accent · " .. channel, function() return read()[index] end,
                function(value) write(index, value) end, {0, 255, 1})
        end
    end
    function ui:Label(page, caption)
        local control = track(page, page:Paragraph({Title = caption}))
        return control.ParagraphFrame.UIElements.Title
    end
    function ui:Action(page, caption, fn, binding)
        local control = track(page, page:Button({Title = caption, Callback = callback(fn)}))
        if binding then self:Bind(page, caption .. " keybind", binding.Read, binding.Write) end
        return control
    end
    function ui:Entry(page, caption, initial)
        local control = track(page, page:Input({Title = caption, Placeholder = caption, Value = initial or ""}))
        -- Return the live TextBox: callers read and clear .Text directly.
        return control.InputFrame.UIElements.Main:FindFirstChildWhichIsA("TextBox", true)
    end
    function ui:Dropdown(page, caption, readItems, changed, formatItem)
        local dropdown = {Value = nil, Expanded = false}
        local control
        local function displayValues(items)
            local values = {}
            for _, item in ipairs(items) do
                values[#values + 1] = {Title = formatItem and formatItem(item) or item, FrutyValue = item}
            end
            return values
        end
        control = track(page, page:Dropdown({Title = caption, Values = {}, AllowNone = true, Multi = false,
            SearchBarEnabled = true, Callback = callback(function(value)
                local selected = type(value) == "table" and value.FrutyValue or nil
                if selected == dropdown.Value then return end
                dropdown.Value = selected
                if changed then changed(dropdown.Value) end
            end)}))
        dropdowns[#dropdowns + 1] = control
        function dropdown:Refresh(preferred, silent)
            local items = readItems()
            local selected = preferred or self.Value
            if not table.find(items, selected) then selected = items[1] end
            local values = displayValues(items)
            self.Value = selected
            -- With Callback=nil the pinned library schedules the callback-free
            -- branch, instead of a closure that reads control.Callback later.
            local savedCallback = control.Callback
            control.Callback = nil
            local refreshed, message = pcall(function()
                control.Value = nil
                for _, value in ipairs(values) do if value.FrutyValue == selected then control.Value = value; break end end
                control.Values = values
                control:Refresh(values)
                control:Display()
            end)
            control.Callback = savedCallback
            if not refreshed then error(message, 0) end
            if changed and not silent and preferred ~= nil then changed(self.Value) end
        end
        connect(control.ElementFrame.InputBegan, function(event)
            if event.UserInputType == Enum.UserInputType.MouseButton1 then
                local refreshed, message = pcall(function() dropdown:Refresh(nil, true) end)
                if not refreshed then ui:Notify(caption, message, true) end
            end
        end)
        return dropdown
    end
    function ui:PlayerDropdown(page, caption, readItems, changed, formatItem)
        local dropdown = self:Dropdown(page, caption, readItems, changed, formatItem)
        local function refresh()
            scope.Task.defer(function()
                if ui.Alive then dropdown:Refresh(nil, true); if changed then changed(dropdown.Value) end end
            end)
        end
        connect(Players.PlayerAdded, refresh); connect(Players.PlayerRemoving, refresh)
        return dropdown
    end
    -- Keep the framework's error reporting visible for UI callback failures.
    window.Debug = true
    return ui
end, "2026.12.14.3-windui"
