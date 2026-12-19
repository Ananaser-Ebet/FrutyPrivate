-- WindUI 1.6.66, pinned to the same revision as message (3).txt.
-- The adapter preserves Fruty's settings API; the library owns the actual UI.
local WINDUI_COMMIT = "d2c9bac5f96f997418d680d19cb759892542e492"
local ICONS_COMMIT = "46d30c19ba7bc601d6ec794a48dc3a89568b1eec"
local WINDUI_URL = "https://raw.githubusercontent.com/Footagesus/WindUI/" .. WINDUI_COMMIT .. "/dist/main.lua"

local function createScope()
    local scope = {Stopped = false, Connections = {}, Instances = {}, Threads = {}, Tweens = {}}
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
    function scope:Tween(object, info, properties)
        requireActive()
        local tween = game:GetService("TweenService"):Create(object, info, properties)
        self.Tweens[tween] = true
        tween.Completed:Once(function() self.Tweens[tween] = nil end)
        tween:Play()
        return tween
    end
    scope.Instance = setmetatable({new = function(...)
        requireActive()
        local object = engineInstance.new(...)
        scope.Instances[object] = true
        object.Destroying:Once(function() scope.Instances[object] = nil end)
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
        for tween in pairs(self.Tweens) do attempt(function() tween:Cancel() end) end
        local current = coroutine.running()
        for thread in pairs(self.Threads) do
            if thread ~= current and coroutine.status(thread) == "suspended" then
                attempt(function() engineTask.cancel(thread) end)
            end
        end
        for object in pairs(self.Instances) do attempt(function() object:Destroy() end) end
        table.clear(self.Connections); table.clear(self.Threads); table.clear(self.Instances); table.clear(self.Tweens)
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
    -- Fruty owns the window's initial state; the pinned build's detached auto-open thread races Close().
    local autoOpen
    source, autoOpen = source:gsub("task%.spawn%(function[(][)]%s*aw:Open[(][)]%s*end[)]", "")
    if icons ~= 6 or properties ~= 4 or simple ~= 21 or autoOpen ~= 1 or source:find(":Connect%(") then
        error("WINDUI_BUNDLE_LAYOUT_CHANGED", 0)
    end
    return "return function(__FrutyScope)\nlocal Instance = __FrutyScope.Instance\nlocal task = __FrutyScope.Task\n"
        .. source .. "\nend"
end

return function()
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local ui = {Alive = true, Visible = true, Controls = {}, Theme = "Midnight Rose", MenuBind = Enum.KeyCode.RightShift,
        ThemeNames = {"Midnight Rose", "Violet", "Graphite", "Glacier", "Ember", "Pearl"}}
    local scope = createScope()
    local library, window
    local syncing = false
    local pages, accentObjects, dropdowns, themed = {}, {}, {}, {}
    local activePopup, closePopup
    local accent = Color3.fromRGB(255, 114, 174)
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
        ["Midnight Rose"] = {"13121A", "1E1A26", "F8F6FF", "A69FB8", "3C2A46", "1B1823", "2B2135", "402A4D"},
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
            WindowBackground = ui.Theme == "Midnight Rose" and Color3.new(1, 1, 1) or Color3.fromHex(colors[1]),
            Text = Color3.fromHex(colors[3]), Placeholder = Color3.fromHex(colors[4]),
            Button = Color3.fromHex(colors[5]), PanelBackground = Color3.fromHex(colors[6]),
            PanelBackgroundTransparency = 0, TabBackgroundHover = Color3.fromHex(colors[7]),
            TabBackgroundHoverTransparency = 0, TabBackgroundActive = Color3.fromHex(colors[8]),
            TabBackgroundActiveTransparency = 0, TabBorder = accent, TabBorderTransparencyActive = 0.65,
            WindowTopbarTitle = Color3.fromHex(colors[3])})
        library:SetTheme("Fruty Private")
        for _, object in ipairs(accentObjects) do if object.Parent then object.TextColor3 = accent end end
        for _, refresh in ipairs(themed) do refresh() end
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
    function ui:Icon(name, parent, size)
        if not library or not library.Creator or not window then return nil end
        local ok, image = pcall(library.Creator.Image, name, "FrutyIcon" .. name, 0, window.Folder, "Icon", true)
        if not ok or typeof(image) ~= "Instance" then return nil end
        image.Size, image.Position, image.Parent = UDim2.fromOffset(size, size), UDim2.fromOffset(0, 0), parent
        return image
    end
    function ui:SetVisible(value)
        if not self.Alive then return end
        value = value == true
        if self.Visible == value then return end
        self.Visible = value
        if value then window:Open() else window:Close() end
    end
    function ui:IsPointerOver()
        if not self.Alive then return false end
        if self.Watermark and self.Watermark:IsPointerOver() then return true end
        if not self.Visible then return false end
        local pointer = Input:GetMouseLocation()
        local function contains(object)
            local position, size = object.AbsolutePosition, object.AbsoluteSize
            return object.Visible and pointer.X >= position.X and pointer.Y >= position.Y
                and pointer.X <= position.X + size.X and pointer.Y <= position.Y + size.Y
        end
        if contains(window.UIElements.Main) then return true end
        if activePopup and contains(activePopup.Frame) then return true end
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
        table.clear(themed)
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
            Resizable = false, AutoScale = true, Transparent = false, Acrylic = false, ElementsRadius = 9,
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
            if closePopup then closePopup() end
            for _, control in ipairs(dropdowns) do if control.Opened then control:Close() end end
        end)
        -- Menu starts closed; the bind opens it. Upstream auto-open is stripped in prepareSource.
        window:Close()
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
            if activePopup then
                if event.KeyCode == Enum.KeyCode.Escape then closePopup(); return end
                if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
                    local pointer = Vector2.new(event.Position.X, event.Position.Y)
                    local function inside(object)
                        local p, s = object.AbsolutePosition, object.AbsoluteSize
                        return pointer.X >= p.X and pointer.Y >= p.Y and pointer.X <= p.X + s.X and pointer.Y <= p.Y + s.Y
                    end
                    if not inside(activePopup.Frame) and not inside(activePopup.Anchor) then closePopup() end
                end
            end
            if not processed and not Input:GetFocusedTextBox() and event.KeyCode == ui.MenuBind then
                if window.Closed ~= false then
                    ui.Visible = true
                    window:Open()
                else
                    ui.Visible = false
                    window:Close()
                end
            end
        end)
        connect(Input.WindowFocusReleased, function() ui.CapturingBind = nil; ui:Refresh() end)
    end)
    if not ok then
        local cleaned, cleanupError = pcall(function() ui:Destroy() end)
        error(tostring(problem) .. (cleaned and "" or "; cleanup: " .. tostring(cleanupError)), 0)
    end

    local function colors() return themeColors[ui.Theme] end
    local function theme(fn) themed[#themed + 1] = fn; fn() end
    local function round(object, radius) new("UICorner", {CornerRadius = UDim.new(0, radius)}, object) end
    local function text(parent, caption, size)
        return new("TextLabel", {BackgroundTransparency = 1, Text = caption, TextSize = size or 13,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, BorderSizePixel = 0}, parent)
    end
    local function animate(object, properties)
        scope:Tween(object, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    end
    -- Midnight Rose surface treatment follows the same palette as the floating watermark.
    do
        local surface = window.UIElements.Main.Background
        local wash = new("UIGradient", {Rotation = 24,
            Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(37, 29, 43)),
                ColorSequenceKeypoint.new(0.55, Color3.fromRGB(19, 18, 26)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(29, 25, 40))})}, surface)
        theme(function()
            wash.Enabled = ui.Theme == "Midnight Rose"
        end)
    end
    local popupGui = new("ScreenGui", {Name = "FrutySettings", IgnoreGuiInset = true, ResetOnSpawn = false,
        DisplayOrder = 84, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, library.ScreenGui.Parent)
    closePopup = function()
        if activePopup then activePopup.Frame.Visible = false; activePopup = nil end
    end
    window.TabModule:OnChange(function(index) window.CurrentTab = index; closePopup() end)
    connect(window.UIElements.Main:GetPropertyChangedSignal("AbsolutePosition"), closePopup)
    connect(popupGui:GetPropertyChangedSignal("AbsoluteSize"), closePopup)
    local function popup(anchor, caption, width, height)
        local frame = new("Frame", {Name = "SettingsPopover", Visible = false, BorderSizePixel = 0,
            Size = UDim2.fromOffset(width, height), Active = true}, popupGui)
        round(frame, 12)
        local border = new("UIStroke", {Thickness = 1, Transparency = 0.35}, frame)
        local popupScale = new("UIScale", {Scale = library.UIScale}, frame)
        local title = text(frame, caption, 14)
        title.Position, title.Size = UDim2.fromOffset(16, 0), UDim2.new(1, -58, 0, 46)
        local close = new("TextButton", {Text = "×", TextSize = 22, Font = Enum.Font.Gotham,
            BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -38, 0, 8)}, frame)
        local body = new("ScrollingFrame", {Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(12, 46), Size = UDim2.new(1, -24, 1, -58),
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 2, ScrollingDirection = Enum.ScrollingDirection.Y}, frame)
        new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, body)
        local result = {Frame = frame, Body = body, Anchor = anchor}
        theme(function()
            frame.BackgroundColor3, border.Color = Color3.fromHex(colors()[2]), Color3.fromHex(colors()[5])
            title.TextColor3, close.TextColor3, body.ScrollBarImageColor3 = Color3.fromHex(colors()[3]), Color3.fromHex(colors()[4]), accent
        end)
        connect(close.Activated, closePopup)
        function result:Open()
            if activePopup == self then closePopup(); return end
            closePopup()
            for _, dropdown in ipairs(dropdowns) do if dropdown.Opened then dropdown:Close() end end
            local scale = library.UIScale
            popupScale.Scale = scale
            local viewport = popupGui.AbsoluteSize
            local p, s = anchor.AbsolutePosition, anchor.AbsoluteSize
            local w, h = math.min(width * scale, viewport.X - 16), math.min(height * scale, viewport.Y - 16)
            frame.Size = UDim2.fromOffset(w / scale, h / scale)
            local x = p.X + s.X + 10
            if x + w > viewport.X - 8 then x = p.X - w - 10 end
            frame.Position = UDim2.fromOffset(math.clamp(x, 8, math.max(8, viewport.X - w - 8)),
                math.clamp(p.Y, 8, math.max(8, viewport.Y - h - 8)))
            activePopup, frame.Visible = self, true
            ui:Refresh()
        end
        return result
    end
    -- Reserve a footer below the scrolling navigation, using only supplied identity data.
    window.UIElements.SideBarContainer.Size = UDim2.new(0, 165, 1, -132)
    local footer = new("Frame", {Name = "Identity", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 1, -78), Size = UDim2.fromOffset(145, 64)}, window.UIElements.Main.Main)
    local avatar = text(footer, string.upper(string.sub(Players.LocalPlayer.DisplayName, 1, 1)), 16)
    avatar.TextXAlignment = Enum.TextXAlignment.Center
    avatar.BackgroundTransparency, avatar.Size, avatar.Position = 0, UDim2.fromOffset(30, 30), UDim2.fromOffset(0, 7)
    round(avatar, 10)
    local nickname = text(footer, Players.LocalPlayer.DisplayName, 12)
    nickname.Position, nickname.Size = UDim2.fromOffset(38, 6), UDim2.new(1, -38, 0, 19)
    local username = text(footer, "@" .. Players.LocalPlayer.Name, 10)
    username.Position, username.Size = UDim2.fromOffset(38, 25), UDim2.new(1, -38, 0, 16)
    local license = text(footer, "License: unavailable", 10)
    license.Position, license.Size = UDim2.fromOffset(0, 47), UDim2.new(1, 0, 0, 16)
    function ui:SetLicenseStatus(value) if license.Text ~= value then license.Text = value end end
    theme(function()
        avatar.BackgroundColor3, avatar.TextColor3 = Color3.fromHex(colors()[5]), accent
        nickname.TextColor3 = Color3.fromHex(colors()[3])
        username.TextColor3, license.TextColor3 = Color3.fromHex(colors()[4]), Color3.fromHex(colors()[4])
    end)
    local pageIcons = {Aim = "swords", Weapons = "crosshair", Visuals = "eye", World = "globe",
        Misc = "settings-2", Friends = "users", Configs = "folder-cog", Settings = "sliders-horizontal"}
    function ui:Page(name, customIcon)
        local page = window:Tab({Title = name, Icon = customIcon or pageIcons[name], Border = true,
            ShowTabTitle = false, CustomEmptyPage = {Icon = false, Title = false, Desc = false}})
        pages[#pages + 1] = page
        local select = page.Select
        page.Select = function(self, ...) closePopup(); return select(self, ...) end
        if #pages == 1 then page:Select() end
        return page
    end
    local function track(page, control)
        local frame = control.ElementFrame
        if not control.Surface then
            new("UISizeConstraint", {MinSize = Vector2.new(0, 48)}, frame)
            for _, key in ipairs({"InputFrame", "SliderFrame", "DropdownFrame", "ParagraphFrame"}) do
                local native = control[key]
                if native and native.UIElements.Title then native.UIElements.Title.TextSize = 13 end
            end
        end
        if page.FrutySettings then
            local group = page.FrutySettings
            control.SettingsGroup = group
            table.insert(group.Controls, control)
            control.ElementFrame.Parent = group.Body
            control.ElementFrame.LayoutOrder = #group.Controls
        else
            page.FrutyLast = control
        end
        return control
    end
    local function row(page, caption)
        local control = page:Space()
        local frame = control.ElementFrame
        frame.Name, frame.Size = "FrutyRow", UDim2.new(1, 0, 0, 48)
        local background = new("TextButton", {Name = "Surface", Text = "", AutoButtonColor = false,
            BorderSizePixel = 0, Size = UDim2.fromScale(1, 1)}, frame)
        round(background, 9)
        local edge = new("UIStroke", {Thickness = 1, Transparency = 0.82,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, background)
        new("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(255, 114, 174), Color3.fromRGB(195, 151, 255)),
            Rotation = 18}, edge)
        theme(function() edge.Enabled = ui.Theme == "Midnight Rose" end)
        local title = text(background, caption)
        title.Position, title.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0)
        local actions = new("Frame", {Name = "Actions", BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X}, background)
        local layout = new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, actions)
        connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            title.Size = UDim2.new(1, -40 - layout.AbsoluteContentSize.X / library.UIScale, 1, 0)
        end)
        control.Surface, control.Title, control.Actions, control.Caption = background, title, actions, caption
        theme(function() background.BackgroundColor3 = Color3.fromHex(colors()[6]); title.TextColor3 = Color3.fromHex(colors()[3]) end)
        connect(background.MouseEnter, function() animate(background, {BackgroundColor3 = Color3.fromHex(colors()[7])}) end)
        connect(background.MouseLeave, function() animate(background, {BackgroundColor3 = Color3.fromHex(colors()[6])}) end)
        return track(page, control)
    end
    local function smallButton(control, caption, width, order)
        local button = new("TextButton", {Text = caption, TextSize = 11, Font = Enum.Font.GothamMedium,
            AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.fromOffset(width, 28), LayoutOrder = order}, control.Actions)
        round(button, 7)
        theme(function()
            if not button:GetAttribute("ColorSwatch") then button.BackgroundColor3 = Color3.fromHex(colors()[5]) end
            button.TextColor3 = Color3.fromHex(colors()[3])
        end)
        return button
    end
    local function attachBind(control, read, write)
        local button = smallButton(control, "—", 72, 5)
        local capture = {Write = write}
        connect(button.Activated, function()
            if ui.CapturingBind == capture then ui.CapturingBind = nil else ui.CapturingBind = capture end
            ui:Refresh()
        end)
        register(function()
            local value = read()
            local caption = ui.CapturingBind == capture and "…" or (value and value ~= Enum.KeyCode.Unknown and value.Name or "—")
            if button.Text ~= caption then button.Text = caption end
        end)
        control.BindButton = button
        return button
    end
    local function settingsFor(control, caption)
        if control.Settings then return control.Settings end
        local gear = smallButton(control, "", 28, 30)
        local icon = library.Creator.Image("settings", "FrutySettingsGear", 0, window.Folder, "Icon", true)
        icon.Size, icon.Position, icon.Parent = UDim2.fromOffset(16, 16), UDim2.fromOffset(6, 6), gear
        local group = popup(gear, caption, 390, 370)
        group.Controls = {}
        control.Settings, control.Gear = group, gear
        connect(gear.Activated, function() group:Open() end)
        return group
    end
    function ui:BeginSettings(page, caption, owner)
        local control = owner == false and false or owner or page.FrutyLast
        if owner == false then control = nil end
        if not control or not control.Actions then control = row(page, caption) end
        page.FrutySettings = settingsFor(control, caption)
    end
    function ui:EndSettings(page) page.FrutySettings = nil end
    function ui:Heading(page, caption)
        page.FrutyLast = nil
        page:Section({Title = caption, TextSize = 14})
    end
    function ui:Bind(page, caption, read, write)
        local control = row(page, caption)
        attachBind(control, read, write)
        return control
    end
    function ui:Toggle(page, caption, read, write, adjacent, binding, options)
        local control = row(page, caption)
        local switch = new("TextButton", {Name = "Switch", Text = "", AutoButtonColor = false, BorderSizePixel = 0,
            Size = UDim2.fromOffset(40, 22), LayoutOrder = 10}, control.Actions)
        round(switch, 11)
        local knob = new("Frame", {Name = "Thumb", BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3)}, switch)
        round(knob, 8)
        local previous
        local function refresh(immediate)
            local value = read() == true
            if previous == value and not immediate then return end
            previous = value
            local tint = value and accent or Color3.fromHex(colors()[5])
            local position = UDim2.fromOffset(value and 21 or 3, 3)
            if immediate then switch.BackgroundColor3, knob.Position = tint, position
            else animate(switch, {BackgroundColor3 = tint}); animate(knob, {Position = position}) end
        end
        control.Callback = callback(function(value) write(value); ui:Refresh() end)
        connect(switch.Activated, function() control.Callback(not read()) end)
        connect(control.Surface.Activated, function() control.Callback(not read()) end)
        register(refresh); theme(function() refresh(true) end)
        if options and options.Beta then
            local title = control.Title
            local badge = new("TextButton", {Name = "BetaInfo", Text = "BETA", TextSize = 10,
                Font = Enum.Font.GothamBold, TextColor3 = accent, BackgroundTransparency = 0.85,
                BackgroundColor3 = accent, BorderSizePixel = 0, AutoButtonColor = true,
                Size = UDim2.fromOffset(42, 19), LayoutOrder = 0, ZIndex = title.ZIndex + 2}, control.Actions)
            new("UICorner", {CornerRadius = UDim.new(0, 5)}, badge)
            accentObjects[#accentObjects + 1] = badge
            connect(badge.Activated, function() ui:Notify(caption .. " · Beta", options.Beta) end)
        end
        if binding then attachBind(control, binding.Read, binding.Write) end
        if adjacent then
            local previousGroup = page.FrutySettings
            page.FrutySettings = settingsFor(control, caption .. " settings")
            if adjacent then self:Choice(page, "Target mode", adjacent.Read, adjacent.Write) end
            page.FrutySettings = previousGroup
        end
        return control
    end
    function ui:Choice(page, caption, read, advance)
        local control = row(page, caption)
        local value = smallButton(control, tostring(read()), 132, 10)
        control.Callback = callback(function() advance(); ui:Refresh() end)
        connect(value.Activated, control.Callback); connect(control.Surface.Activated, control.Callback)
        register(function() local caption = tostring(read()); if value.Text ~= caption then value.Text = caption end end)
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
            control = row(page, caption)
            local amount = smallButton(control, "", 48, 10)
            local trackButton = new("TextButton", {Name = "Slider", Text = "", AutoButtonColor = false,
                BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 28), LayoutOrder = 20}, control.Actions)
            local rail = new("Frame", {BorderSizePixel = 0, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 4)}, trackButton)
            round(rail, 2)
            local fill = new("Frame", {BorderSizePixel = 0, Size = UDim2.fromScale(0, 1)}, rail)
            round(fill, 2)
            local thumb = new("Frame", {BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(10, 10)}, fill)
            round(thumb, 5)
            theme(function() rail.BackgroundColor3, fill.BackgroundColor3 = Color3.fromHex(colors()[5]), accent end)
            local previous, dragging, touch
            local function refresh()
                local value = read()
                if value == previous then return end
                previous = value
                amount.Text = string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", "")
                fill.Size = UDim2.fromScale(math.clamp((value - range[1]) / (range[2] - range[1]), 0, 1), 1)
            end
            local function move(position)
                if not dragging or not ui.Visible or (control.SettingsGroup and not control.SettingsGroup.Frame.Visible) then return end
                local ratio = math.clamp((position.X - trackButton.AbsolutePosition.X) / math.max(trackButton.AbsoluteSize.X, 1), 0, 1)
                local value = math.clamp(math.floor((range[1] + ratio * (range[2] - range[1])) / range[3] + 0.5) * range[3], range[1], range[2])
                if value ~= read() then callback(write)(value); refresh() end
            end
            connect(trackButton.InputBegan, function(event)
                if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
                    dragging, touch = true, event.UserInputType == Enum.UserInputType.Touch and event or nil
                    move(event.Position)
                end
            end)
            connect(Input.InputChanged, function(event)
                if event == touch or (not touch and event.UserInputType == Enum.UserInputType.MouseMovement) then move(event.Position) end
            end)
            connect(Input.InputEnded, function(event)
                if event == touch or event.UserInputType == Enum.UserInputType.MouseButton1 then dragging, touch = false, nil end
            end)
            connect(Input.WindowFocusReleased, function() dragging, touch = false, nil end)
            control.Slider, control.ValueButton = trackButton, amount
            register(refresh); refresh()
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
    function ui:Color(page, caption, read, write)
        local control = row(page, caption)
        local swatch = smallButton(control, "", 44, 10)
        swatch:SetAttribute("ColorSwatch", true)
        swatch.BackgroundColor3 = read()
        local panel = popup(swatch, caption, 300, 345)
        local canvas = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 275)}, panel.Body)
        local hue, saturation, value, dragging, touch = 0, 0, 1, nil, nil
        local field = new("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 168), ClipsDescendants = true}, canvas)
        round(field, 8)
        local white = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1)}, field)
        round(white, 8)
        new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, white)
        local black = new("Frame", {BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1)}, field)
        round(black, 8)
        new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, black)
        local marker = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10), ZIndex = 3}, field)
        round(marker, 5); new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2}, marker)
        local spectrum = new("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0,
            BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 14)}, canvas)
        round(spectrum, 7)
        local stops = {}
        for index = 0, 6 do stops[#stops + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1)) end
        new("UIGradient", {Color = ColorSequence.new(stops)}, spectrum)
        local hueMarker = new("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 20), ZIndex = 3}, spectrum)
        round(hueMarker, 2)
        local preview = new("Frame", {BorderSizePixel = 0, Position = UDim2.fromOffset(0, 210), Size = UDim2.fromOffset(30, 28)}, canvas)
        round(preview, 7)
        local hex = text(canvas, "", 12)
        hex.Position, hex.Size = UDim2.fromOffset(40, 210), UDim2.new(1, -40, 0, 28)
        theme(function() hex.TextColor3 = Color3.fromHex(colors()[3]) end)
        local apply = new("TextButton", {Text = "Apply color", TextSize = 12, Font = Enum.Font.GothamMedium,
            BorderSizePixel = 0, Position = UDim2.fromOffset(0, 248), Size = UDim2.new(1, 0, 0, 28)}, canvas)
        round(apply, 7)
        theme(function() apply.BackgroundColor3, apply.TextColor3 = Color3.fromHex(colors()[5]), Color3.fromHex(colors()[3]) end)
        local function update()
            local color = Color3.fromHSV(hue, saturation, value)
            field.BackgroundColor3, preview.BackgroundColor3 = Color3.fromHSV(hue, 1, 1), color
            marker.Position, hueMarker.Position = UDim2.fromScale(saturation, 1 - value), UDim2.fromScale(hue, 0.5)
            hex.Text = "#" .. string.upper(color:ToHex())
        end
        local function move(position)
            if activePopup ~= panel or not dragging then return end
            local target = dragging == "hue" and spectrum or field
            local p, s = target.AbsolutePosition, target.AbsoluteSize
            local x = math.clamp((position.X - p.X) / math.max(s.X, 1), 0, 1)
            if dragging == "hue" then hue = x
            else saturation, value = x, 1 - math.clamp((position.Y - p.Y) / math.max(s.Y, 1), 0, 1) end
            update()
        end
        for _, item in ipairs({{field, "field"}, {spectrum, "hue"}}) do
            connect(item[1].InputBegan, function(event)
                if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
                    dragging, touch = item[2], event.UserInputType == Enum.UserInputType.Touch and event or nil
                    move(event.Position)
                end
            end)
        end
        connect(Input.InputChanged, function(event)
            if event == touch or (not touch and event.UserInputType == Enum.UserInputType.MouseMovement) then move(event.Position) end
        end)
        connect(Input.InputEnded, function(event)
            if event == touch or event.UserInputType == Enum.UserInputType.MouseButton1 then dragging, touch = nil, nil end
        end)
        connect(swatch.Activated, function() dragging, touch = nil, nil; hue, saturation, value = read():ToHSV(); update(); panel:Open() end)
        connect(apply.Activated, function() callback(write)(Color3.fromHSV(hue, saturation, value)); closePopup(); ui:Refresh() end)
        register(function() local color = read(); if swatch.BackgroundColor3 ~= color then swatch.BackgroundColor3 = color end end)
        control.Swatch, control.ColorPanel, control.ApplyColor = swatch, panel, apply
        return control
    end
    function ui:Styles(page, caption, read, write)
        local control = row(page, caption)
        local button = smallButton(control, read(), 132, 10)
        local panel = popup(button, caption, 270, 330)
        for index, name in ipairs(ui.ThemeNames) do
            local sample = new("TextButton", {Text = "    " .. name, TextSize = 13, Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, LayoutOrder = index,
                BackgroundColor3 = Color3.fromHex(themeColors[name][1]), TextColor3 = Color3.fromHex(themeColors[name][3]),
                Size = UDim2.new(1, -4, 0, 44)}, panel.Body)
            round(sample, 8)
            new("UIStroke", {Color = Color3.fromHex(themeColors[name][5]), Thickness = 1}, sample)
            connect(sample.Activated, function() callback(write)(name); closePopup(); ui:Refresh() end)
        end
        connect(button.Activated, function() panel:Open() end)
        register(function() button.Text = read() end)
        return control
    end
    function ui:Label(page, caption)
        local control = track(page, page:Paragraph({Title = caption}))
        return control.ParagraphFrame.UIElements.Title
    end
    function ui:Action(page, caption, fn, binding)
        local control = row(page, caption)
        control.Callback = callback(fn)
        connect(control.Surface.Activated, control.Callback)
        if binding then attachBind(control, binding.Read, binding.Write) end
        return control
    end
    function ui:CompactPlayerRow(page, caption, read, toggle)
        local control = row(page, caption)
        local button = smallButton(control, "", 72, 10)
        local function refresh() button.Text = read() and "FRIEND" or "ADD" end
        connect(button.Activated, function() toggle(); refresh() end)
        connect(control.Surface.InputBegan, function(event)
            if event.UserInputType == Enum.UserInputType.MouseButton3 then toggle(); refresh() end
        end)
        register(refresh)
        refresh()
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
    -- Fixed, always-on branding. Values are measured locally; no user configuration is accepted.
    function ui:CreateWatermark()
        if self.Watermark then return self.Watermark end
        local RGB, white = Color3.fromRGB, Color3.new(1, 1, 1)
        local rose, pink, lavender, purple = RGB(255, 114, 174), RGB(255, 164, 205), RGB(195, 151, 255), RGB(157, 107, 255)
        local muted, ink = RGB(166, 159, 184), RGB(43, 20, 53)
        local function frame(parent, name, x, y, w, h, color, transparency, z)
            return new("Frame", {Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                BackgroundColor3 = color or white, BackgroundTransparency = transparency or 0,
                BorderSizePixel = 0, ZIndex = z or 5}, parent)
        end
        local function stroke(parent, color, transparency, thickness)
            return new("UIStroke", {Color = color, Transparency = transparency or 0, Thickness = thickness or 1,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, parent)
        end
        local function gradient(parent, values, rotation)
            local points = {}
            for index, color in ipairs(values) do
                points[index] = ColorSequenceKeypoint.new((index - 1) / (#values - 1), color)
            end
            return new("UIGradient", {Color = ColorSequence.new(points), Rotation = rotation or 0}, parent)
        end
        local function label(parent, caption, x, y, w, h, size, color, bold)
            local object = text(parent, caption, size)
            object.Position, object.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
            object.TextColor3, object.TextXAlignment, object.ZIndex = color or white, Enum.TextXAlignment.Center, 20
            object.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
            object.TextTruncate = Enum.TextTruncate.None
            return object
        end
        local function path(parent, x1, y1, x2, y2, thickness, color)
            local dx, dy = x2 - x1, y2 - y1
            local object = frame(parent, "Vector", (x1 + x2) / 2, (y1 + y2) / 2,
                math.sqrt(dx * dx + dy * dy) + 1, thickness, color, 0, 15)
            object.AnchorPoint, object.Rotation = Vector2.new(0.5, 0.5), math.deg(math.atan2(dy, dx))
            round(object, 100)
            return object
        end
        local function tween(object, duration, properties)
            return scope:Tween(object, TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), properties)
        end
        local root = frame(ui.Root, "FrutyWatermark", 26, 26, 452, 48, white, 1, 10)
        local scale = new("UIScale", {Scale = 1}, root)
        local panels = {}
        local function glowAlpha(index, hovered)
            return math.clamp(1 - ((hovered and 0.18 or 0.09) - index * (hovered and 0.031 or 0.015)), 0, 1)
        end
        local function panel(name, x, panelWidth, first, last, delay)
            local holder = frame(root, name .. "Holder", x, 0, panelWidth, 48, white, 1, 2)
            local entrance = frame(holder, "Entrance", 0, -150, panelWidth, 48, white, 1, 2)
            local glows = {}
            for index = 1, 5 do
                local shadow = frame(entrance, "Shadow", -index, 3 - index, panelWidth + index * 2, 48 + index * 2, white, 1, 1)
                round(shadow, 13 + index); stroke(shadow, RGB(4, 3, 9), 0.83 + index * 0.029, 1.4)
                local ambient = frame(entrance, "Ambient", -index, -index, panelWidth + index * 2, 48 + index * 2, white, 1, 2)
                round(ambient, 13 + index)
                glows[index] = stroke(ambient, white, glowAlpha(index, false), 1.25)
                gradient(glows[index], {first, last}, 12)
            end
            local main = frame(entrance, name, 0, 0, panelWidth, 48, white, 0, 5)
            main.Active = true
            round(main, 13)
            gradient(main, {RGB(37, 29, 43), RGB(27, 24, 35), RGB(22, 21, 30), RGB(29, 25, 40)}, 18)
            local outline = stroke(main, white, 0.34, 1.15)
            local border = gradient(outline, {first, RGB(124, 85, 130), RGB(72, 63, 91), last, first}, 15)
            local top = frame(main, "TopHighlight", 14, 0, panelWidth - 28, 1, white, 0.08, 6)
            local topGradient = gradient(top, {first, RGB(255, 226, 244), last})
            topGradient.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.25, 0.65), NumberSequenceKeypoint.new(0.5, 0.1),
                NumberSequenceKeypoint.new(0.75, 0.65), NumberSequenceKeypoint.new(1, 1)})
            local bottom = frame(main, "BottomHighlight", 15, 47, panelWidth - 30, 1, white, 0.25, 6)
            local bottomGradient = gradient(bottom, {first, last})
            bottomGradient.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.16), NumberSequenceKeypoint.new(1, 1)})
            local data = {Main = main, Border = border, Top = topGradient, Bottom = bottomGradient}
            local function hover(value)
                tween(outline, 0.35, {Transparency = value and 0.07 or 0.34})
                tween(top, 0.35, {BackgroundTransparency = value and 0 or 0.08})
                for index, glow in ipairs(glows) do tween(glow, 0.4, {Transparency = glowAlpha(index, value)}) end
            end
            connect(main.MouseEnter, function() hover(true) end)
            connect(main.MouseLeave, function() hover(false) end)
            scope.Task.delay(delay, function() tween(entrance, 1.1, {Position = UDim2.fromOffset(0, 0)}) end)
            panels[#panels + 1] = data
            return data
        end
        local brandPanel = panel("Brand", 0, 204, rose, lavender, 0)
        local fpsPanel = panel("Performance", 214, 116, pink, purple, 0.11)
        local pingPanel = panel("Network", 340, 112, lavender, RGB(137, 111, 255), 0.22)
        local brandMain = brandPanel.Main
        local logoAmbient = frame(brandMain, "LogoAmbient", 5, 5, 38, 38, rose, 0.89, 7)
        round(logoAmbient, 12)
        local logo = frame(brandMain, "FP", 7, 7, 34, 34, white, 0, 10)
        round(logo, 10)
        local logoGradient = gradient(logo, {RGB(255, 220, 231), RGB(255, 159, 198), RGB(225, 149, 255), RGB(168, 125, 255)}, 45)
        local logoOutline = stroke(logo, RGB(255, 228, 245), 0.32)
        local symbol = frame(logo, "Monogram", 0, 0, 34, 34, white, 1, 11)
        for _, segment in ipairs({{6, 25, 6, 9}, {6, 9, 14, 9}, {6, 16, 12, 16}, {19, 25, 19, 9},
            {19, 9, 25, 9}, {25, 9, 28, 11}, {28, 11, 28, 15}, {28, 15, 25, 18}, {25, 18, 19, 18}}) do
            path(symbol, segment[1], segment[2], segment[3], segment[4], 3, ink)
        end
        local signature = frame(symbol, "Signature", 25, 23, 3, 3, RGB(106, 51, 137), 0, 16)
        round(signature, 100)
        local shine = frame(logo, "Shimmer", 0, 0, 34, 34, white, 0, 18)
        round(shine, 10)
        local shineGradient = new("UIGradient", {Rotation = 24, Offset = Vector2.new(-1.5, 0),
            Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 1),
                NumberSequenceKeypoint.new(0.5, 0.64), NumberSequenceKeypoint.new(0.65, 1), NumberSequenceKeypoint.new(1, 1)})}, shine)
        local brand = label(brandMain, "Fruty", 48, 0, 62, 48, 22, white, true)
        local brandGradient = gradient(brand, {RGB(255, 246, 250), RGB(255, 193, 222), RGB(238, 183, 255), RGB(209, 171, 255)})
        local divider = frame(brandMain, "Separator", 116, 12, 1, 24, white, 0.72, 10)
        new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, divider)
        local badge = frame(brandMain, "Private", 126, 12, 68, 24, white, 0.84, 10)
        round(badge, 8); gradient(badge, {rose, purple}, 20)
        local badgeStroke = stroke(badge, white, 0.52)
        gradient(badgeStroke, {rose, lavender})
        gradient(label(badge, "PRIVATE", 0, 0, 68, 24, 11, white, true), {RGB(255, 190, 220), RGB(233, 199, 255)})
        local function brandHover(value)
            tween(badge, 0.4, {BackgroundTransparency = value and 0.72 or 0.84})
            tween(logoOutline, 0.4, {Transparency = value and 0.05 or 0.32})
            tween(logoAmbient, 0.4, {BackgroundTransparency = value and 0.76 or 0.89})
        end
        connect(brandMain.MouseEnter, function() brandHover(true) end)
        connect(brandMain.MouseLeave, function() brandHover(false) end)
        local function icon(parent, name, first, last)
            local holder = frame(parent, name, 10, 10, 28, 28, white, 0.88, 9)
            round(holder, 8); gradient(holder, {first, last}, 40)
            local outline = stroke(holder, white, 0.69)
            gradient(outline, {first, last})
            return holder, outline
        end
        local fpsIcon, fpsOutline = icon(fpsPanel.Main, "PerformanceIcon", rose, purple)
        local bars = {}
        for index, height in ipairs({6, 10, 14, 18}) do
            bars[index] = frame(fpsIcon, "Signal" .. index, 5 + (index - 1) * 5, 23 - height, 3, height,
                pink:Lerp(lavender, (index - 1) / 3), 0, 12)
            round(bars[index], 2)
        end
        local fpsValue = label(fpsPanel.Main, "—", 41, 0, 39, 48, 17, RGB(248, 246, 255), true)
        local fpsUnit = label(fpsPanel.Main, "FPS", 80, 1, 28, 48, 11, muted)
        local pingIcon, pingOutline = icon(pingPanel.Main, "NetworkIcon", lavender, purple)
        local wifiParts = {}
        for _, segment in ipairs({{5, 11, 8, 9}, {8, 9, 11, 8}, {11, 8, 14, 7.5}, {14, 7.5, 17, 8},
            {17, 8, 20, 9}, {20, 9, 23, 11}, {8, 15, 11, 13}, {11, 13, 14, 12.5},
            {14, 12.5, 17, 13}, {17, 13, 20, 15}, {11, 18, 14, 17}, {14, 17, 17, 18}}) do
            wifiParts[#wifiParts + 1] = path(pingIcon, segment[1], segment[2], segment[3], segment[4], 2, lavender)
        end
        local wifiDot = frame(pingIcon, "NetworkDot", 12, 20, 4, 4, lavender, 0, 14)
        round(wifiDot, 100)
        wifiParts[#wifiParts + 1] = wifiDot
        local wifiGlow = stroke(wifiDot, lavender, 0.75, 1.5)
        local pingValue = label(pingPanel.Main, "—", 41, 0, 39, 48, 17, RGB(248, 246, 255), true)
        local pingUnit = label(pingPanel.Main, "MS", 79, 1, 24, 48, 11, muted)
        for _, item in ipairs({{fpsPanel, fpsOutline, fpsUnit, pink}, {pingPanel, pingOutline, pingUnit, lavender}}) do
            local function hover(value)
                tween(item[2], 0.35, {Transparency = value and 0.25 or 0.69})
                tween(item[3], 0.35, {TextColor3 = value and item[4] or muted})
            end
            connect(item[1].Main.MouseEnter, function() hover(true) end)
            connect(item[1].Main.MouseLeave, function() hover(false) end)
        end
        local function reflow()
            local viewport = ui.Root.AbsoluteSize
            local targetScale = math.min(1, math.max(0.01, (viewport.X - 30) / 452))
            scale.Scale = targetScale
            root.Position = UDim2.fromOffset(math.min(26, math.max(0, viewport.X - 452 * targetScale - 6)),
                math.min(26, math.max(0, viewport.Y - 48 * targetScale - 6)))
        end
        local mark = {}
        function mark:IsPointerOver()
            if not ui.Alive or not root.Visible then return false end
            local pointer = Input:GetMouseLocation()
            for _, data in ipairs(panels) do
                local p, s = data.Main.AbsolutePosition, data.Main.AbsoluteSize
                if pointer.X >= p.X and pointer.Y >= p.Y and pointer.X <= p.X + s.X and pointer.Y <= p.Y + s.Y then return true end
            end
            return false
        end
        connect(ui.Root:GetPropertyChangedSignal("AbsoluteSize"), reflow)
        local lastPingColor, lastBars
        local function updatePing()
            local success, value = pcall(Players.LocalPlayer.GetNetworkPing, Players.LocalPlayer)
            if not success or type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then pingValue.Text = "—"; return end
            local ping = math.max(0, math.floor(value * 1000 + 0.5))
            pingValue.Text, pingValue.TextSize = tostring(ping), ping >= 1000 and 14 or 17
            local color = ping <= 60 and RGB(130, 237, 196) or ping <= 110 and RGB(193, 160, 255)
                or ping <= 180 and RGB(255, 205, 128) or RGB(255, 116, 151)
            if lastPingColor ~= color then
                lastPingColor = color
                for _, part in ipairs(wifiParts) do tween(part, 0.55, {BackgroundColor3 = color}) end
                tween(wifiGlow, 0.55, {Color = color})
            end
        end
        local elapsed, frames, pingTimer, time, animationTimer, shineTimer = 0, 0, 0, 0, 0, 3.2
        connect(game:GetService("RunService").RenderStepped, function(dt)
            elapsed, frames, pingTimer = elapsed + dt, frames + 1, pingTimer + dt
            if elapsed >= 0.5 then
                local fps = math.floor(frames / elapsed + 0.5)
                fpsValue.Text, fpsValue.TextSize = tostring(fps), fps >= 1000 and 14 or 17
                local activeBars = fps >= 58 and 4 or fps >= 45 and 3 or fps >= 25 and 2 or 1
                if lastBars ~= activeBars then
                    lastBars = activeBars
                    for index, bar in ipairs(bars) do tween(bar, 0.4, {BackgroundTransparency = index <= activeBars and 0 or 0.78}) end
                end
                elapsed, frames = 0, 0
            end
            if pingTimer >= 1 then pingTimer = 0; updatePing() end
            time, animationTimer, shineTimer = time + dt, animationTimer + dt, shineTimer + dt
            if animationTimer >= 1 / 60 then
                animationTimer = 0
                for index, data in ipairs(panels) do
                    local phase = (index - 1) * 1.45
                    data.Border.Rotation = (time * 15 + phase * 42) % 360
                    data.Top.Offset = Vector2.new(math.sin(time * 0.75 + phase) * 0.23, 0)
                    data.Bottom.Offset = Vector2.new(math.sin(time * 0.9 + phase) * 0.28, 0)
                end
                brandGradient.Offset = Vector2.new(math.sin(time * 1.05) * 0.22, 0)
                logoGradient.Rotation = 45 + math.sin(time * 0.7) * 17
                badgeStroke.Transparency = 0.52 + math.sin(time * 1.4) * 0.08
                wifiGlow.Transparency = 0.74 + math.sin(time * 2.6) * 0.14
            end
            if shineTimer >= 5.5 then
                shineTimer, shineGradient.Offset = 0, Vector2.new(-1.5, 0)
                tween(shineGradient, 1.4, {Offset = Vector2.new(1.5, 0)})
            end
        end)
        self.Watermark = mark
        reflow(); updatePing()
        return mark
    end
    -- Keep the framework's error reporting visible for UI callback failures.
    window.Debug = true
    return ui
end, "2026.12.20.1-midnight-rose"
