return function()
    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local ContentProvider = game:GetService("ContentProvider")
    local player = Players.LocalPlayer
    local ui = {Connections = {}, Controls = {}, Alive = true, Visible = true}
    local colors = {
        Background = Color3.fromRGB(19, 21, 25), Surface = Color3.fromRGB(27, 30, 35),
        Hover = Color3.fromRGB(35, 40, 46), Border = Color3.fromRGB(44, 49, 57),
        Text = Color3.fromRGB(228, 231, 234), Muted = Color3.fromRGB(139, 148, 158),
        Accent = Color3.fromRGB(141, 183, 166), Danger = Color3.fromRGB(215, 143, 143),
    }
    local tweens, pages, tabs, indicators, icons, themeBindings = {}, {}, {}, {}, {}, {}
    local tabButtons, tabStrokes = {}, {}
    local activePage, dragInput, dragStart, windowStart
    local selectPage
    local bindTheme
    local function create(className, properties, parent)
        local instance = Instance.new(className)
        for property, value in pairs(properties) do
            instance[property] = value
            if bindTheme and typeof(value) == "Color3" then
                local propertyRoles = {
                    BackgroundColor3 = {"Background", "Surface", "Hover", "Border", "Accent", "Muted", "Danger"},
                    TextColor3 = {"Text", "Muted", "Accent", "Danger"},
                    Color = {"Border", "Accent", "Muted", "Danger"},
                    ImageColor3 = {"Text", "Muted", "Accent", "Danger"},
                }
                for _, role in ipairs(propertyRoles[property] or {}) do
                    if colors[role] == value then bindTheme(instance, property, role); break end
                end
            end
        end
        instance.Parent = parent
        return instance
    end
    bindTheme = function(instance, property, role)
        themeBindings[#themeBindings + 1] = {Instance = instance, Property = property, Role = role}
        return instance
    end
    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        table.insert(ui.Connections, connection)
        return connection
    end
    local function animate(instance, properties)
        if tweens[instance] then tweens[instance]:Cancel() end
        local tween = TweenService:Create(instance, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
        tweens[instance] = tween
        tween:Play()
    end
    local function corner(instance, radius)
        create("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, instance)
    end
    local function text(parent, caption, size, muted)
        local label = create("TextLabel", {BackgroundTransparency = 1, Text = caption, TextSize = size or 13,
            Font = Enum.Font.GothamMedium, TextColor3 = muted and colors.Muted or colors.Text,
            TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 1, 0)}, parent)
        bindTheme(label, "TextColor3", muted and "Muted" or "Text")
        return label
    end
    local function button(parent, caption, stateful)
        local control = create("TextButton", {BackgroundColor3 = colors.Surface, BorderSizePixel = 0,
            Text = caption, TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = colors.Text,
            AutoButtonColor = false}, parent)
        corner(control)
        bindTheme(control, "BackgroundColor3", "Surface")
        bindTheme(control, "TextColor3", "Text")
        if not stateful then
            connect(control.MouseEnter, function() animate(control, {BackgroundColor3 = colors.Hover}) end)
            connect(control.MouseLeave, function() animate(control, {BackgroundColor3 = colors.Surface}) end)
        end
        return control
    end
    ui.Root = create("ScreenGui", {Name = "FrutyPrivate", IgnoreGuiInset = true, ResetOnSpawn = false,
        DisplayOrder = 80, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, Players.LocalPlayer:WaitForChild("PlayerGui"))
    local window = create("Frame", {Name = "Menu", ZIndex = 10,
        Size = UDim2.fromOffset(750, 500), Position = UDim2.fromOffset(36, 80),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, ui.Root)
    corner(window, 12)
    local windowStroke = bindTheme(create("UIStroke", {Color = colors.Border, Thickness = 1}, window), "Color", "Border")
    local windowGradient = create("UIGradient", {Rotation = 28}, window)
    local scale = create("UIScale", {Scale = 1}, window)
    local function fit()
        local camera = workspace.CurrentCamera
        if camera then scale.Scale = math.min(1, math.max(0.3, math.min((camera.ViewportSize.X - 24) / 750, (camera.ViewportSize.Y - 24) / 500))) end
    end
    local themes = {
        Graphite = {Background = Color3.fromRGB(30, 36, 46), Glow = Color3.fromRGB(45, 58, 68), Surface = Color3.fromRGB(43, 51, 63),
            Hover = Color3.fromRGB(58, 70, 83), Border = Color3.fromRGB(88, 105, 120), Text = Color3.fromRGB(245, 248, 252), Muted = Color3.fromRGB(184, 199, 211), Accent = Color3.fromRGB(123, 214, 184), Danger = Color3.fromRGB(255, 153, 165)},
        Violet = {Background = Color3.fromRGB(17, 16, 21), Glow = Color3.fromRGB(43, 36, 55), Surface = Color3.fromRGB(25, 22, 31),
            Hover = Color3.fromRGB(38, 32, 48), Border = Color3.fromRGB(65, 57, 76), Text = Color3.fromRGB(239, 234, 247), Muted = Color3.fromRGB(143, 133, 159), Accent = Color3.fromRGB(167, 139, 250), Danger = Color3.fromRGB(244, 130, 158)},
        Glacier = {Background = Color3.fromRGB(14, 24, 31), Glow = Color3.fromRGB(27, 58, 68), Surface = Color3.fromRGB(23, 37, 44),
            Hover = Color3.fromRGB(33, 54, 62), Border = Color3.fromRGB(43, 69, 77), Text = Color3.fromRGB(226, 242, 244), Muted = Color3.fromRGB(137, 169, 175), Accent = Color3.fromRGB(96, 219, 215), Danger = Color3.fromRGB(239, 132, 143)},
        Ember = {Background = Color3.fromRGB(29, 20, 18), Glow = Color3.fromRGB(73, 42, 31), Surface = Color3.fromRGB(42, 29, 25),
            Hover = Color3.fromRGB(58, 39, 32), Border = Color3.fromRGB(76, 51, 39), Text = Color3.fromRGB(247, 237, 228), Muted = Color3.fromRGB(183, 155, 138), Accent = Color3.fromRGB(255, 176, 108), Danger = Color3.fromRGB(239, 119, 109)},
    }
    themes.Pearl = {Background = Color3.fromRGB(225, 233, 239), Glow = Color3.fromRGB(248, 251, 255),
        Surface = Color3.fromRGB(250, 252, 255), Hover = Color3.fromRGB(207, 221, 231), Border = Color3.fromRGB(151, 171, 187),
        Text = Color3.fromRGB(26, 42, 56), Muted = Color3.fromRGB(70, 91, 109), Accent = Color3.fromRGB(24, 126, 111), Danger = Color3.fromRGB(180, 48, 72)}
    for name, theme in pairs(themes) do
        if name ~= "Pearl" and name ~= "Violet" then
            theme.Text = Color3.fromRGB(250, 251, 255)
            theme.Muted = Color3.fromRGB(208, 215, 226)
        end
    end
    ui.ThemeNames = {"Violet", "Graphite", "Glacier", "Ember", "Pearl"}
    ui.Theme = "Violet"
    function ui:SetTheme(name)
        local selected = themes[name]
        if not selected then return false end
        self.Theme = name
        for role, value in pairs(selected) do if role ~= "Glow" then colors[role] = value end end
        for _, entry in ipairs(themeBindings) do
            if entry.Instance.Parent then entry.Instance[entry.Property] = selected[entry.Role] end
        end
        window.BackgroundColor3 = Color3.new(1, 1, 1)
        windowGradient.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, selected.Glow), ColorSequenceKeypoint.new(1, selected.Background)})
        windowStroke.Color = colors.Border
        for pageName, icon in pairs(icons) do
            local tint = pageName == activePage and colors.Accent or colors.Muted
            if icon:IsA("ImageLabel") then icon.ImageColor3 = tint end
            for _, shape in ipairs(icon:GetDescendants()) do
                if shape:IsA("UIStroke") then shape.Color = tint
                elseif shape:IsA("Frame") and shape.BackgroundTransparency == 0 then shape.BackgroundColor3 = tint
                elseif shape:IsA("ImageLabel") then shape.ImageColor3 = tint end
            end
        end
        if selectPage and activePage then selectPage(activePage) end
        self:Refresh()
        return true
    end
    function ui:GetTheme() return self.Theme end
    function ui:SetAccent(color)
        if typeof(color) ~= "Color3" then return false end
        colors.Accent = color
        for _, entry in ipairs(themeBindings) do
            if entry.Role == "Accent" and entry.Instance.Parent then entry.Instance[entry.Property] = color end
        end
        if selectPage and activePage then selectPage(activePage) end
        self:Refresh()
        return true
    end
    function ui:GetAccentColor() return colors.Accent end
    fit()
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), fit)
    local cameraConnection
    local function watchCamera()
        if cameraConnection then cameraConnection:Disconnect() end
        if workspace.CurrentCamera then cameraConnection = connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit) end
        fit()
    end
    connect(workspace:GetPropertyChangedSignal("CurrentCamera"), watchCamera)
    watchCamera()
    local header = create("Frame", {Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Active = true}, window)
    local title = text(header, "Fruty Private", 17)
    title.Font = Enum.Font.GothamBold
    title.Position, title.Size = UDim2.fromOffset(20, 12), UDim2.fromOffset(300, 24)
    create("Frame", {Position = UDim2.fromOffset(16, 47), Size = UDim2.new(1, -32, 0, 1),
        BackgroundColor3 = colors.Border, BorderSizePixel = 0}, window)
    local hide = button(header, "−")
    hide.Position, hide.Size = UDim2.new(1, -44, 0, 10), UDim2.fromOffset(28, 28)
    local nav = create("ScrollingFrame", {Position = UDim2.fromOffset(14, 60), Size = UDim2.new(0, 151, 1, -140),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 0}, window)
    create("UIPadding", {PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 1),
        PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1)}, nav)
    create("Frame", {Position = UDim2.fromOffset(177, 60), Size = UDim2.new(0, 1, 1, -76),
        BackgroundColor3 = colors.Border, BackgroundTransparency = 0.4, BorderSizePixel = 0}, window)
    create("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, nav)
    local body = create("Frame", {Position = UDim2.fromOffset(192, 60), Size = UDim2.new(1, -208, 1, -76), BackgroundTransparency = 1}, window)
    create("Frame", {Position = UDim2.new(0, 14, 1, -72), Size = UDim2.new(0, 151, 0, 1),
        BackgroundColor3 = colors.Border, BackgroundTransparency = 0.25, BorderSizePixel = 0}, window)
    local profile = create("Frame", {Position = UDim2.new(0, 14, 1, -64), Size = UDim2.new(0, 151, 0, 52),
        BackgroundTransparency = 1}, window)
    local avatarLocal = false
    local avatar = create("ImageLabel", {Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(38, 38),
        BackgroundColor3 = colors.Surface, BorderSizePixel = 0, ImageColor3 = Color3.new(1, 1, 1),
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"}, profile)
    corner(avatar, 19)
    create("UIStroke", {Color = colors.Border, Thickness = 1}, avatar)
    local playerName = text(profile, player.Name, 12)
    playerName.Position, playerName.Size = UDim2.fromOffset(47, 2), UDim2.new(1, -49, 0, 18)
    playerName.TextTruncate = Enum.TextTruncate.AtEnd
    local licence = text(profile, "Licence: Test", 10, true)
    licence.Position, licence.Size = UDim2.fromOffset(47, 23), UDim2.new(1, -49, 0, 16)
    task.spawn(function()
        for attempt = 1, 30 do
            if not ui.Alive or not avatar.Parent or avatarLocal then return end
            local success, image, ready = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
                Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            if not ui.Alive or not avatar.Parent or avatarLocal then return end
            if success and type(image) == "string" and image ~= "" then
                avatar.Image = image
                task.spawn(function()
                    pcall(function() ContentProvider:PreloadAsync({avatar}) end)
                end)
                if ready then return end
            end
            task.wait(math.min(0.5 + attempt * 0.1, 2))
        end
    end)
    task.spawn(function()
        task.wait(3)
        if not ui.Alive or not avatar.Parent or avatar.IsLoaded then return end
        local loadAsset = getcustomasset or getsynasset
        if type(loadAsset) ~= "function" or type(writefile) ~= "function"
            or type(isfolder) ~= "function" or type(makefolder) ~= "function" then return end
        local http = game:GetService("HttpService")
        for attempt = 1, 5 do
            if not ui.Alive or not avatar.Parent then return end
            local success, asset = pcall(function()
                local response = http:JSONDecode(game:HttpGet("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds="
                    .. tostring(player.UserId) .. "&size=150x150&format=Png&isCircular=false"))
                local entry = type(response) == "table" and type(response.data) == "table" and response.data[1]
                if type(entry) ~= "table" or entry.state ~= "Completed" or entry.targetId ~= player.UserId
                    or type(entry.imageUrl) ~= "string" then return nil end
                local host = entry.imageUrl:match("^https://([^/]+)/")
                if not host or not host:match("^[%w%-]+%.rbxcdn%.com$") then return nil end
                local image = game:HttpGet(entry.imageUrl)
                if type(image) ~= "string" or image:sub(1, 8) ~= "\137PNG\r\n\26\n" then return nil end
                if not ui.Alive or not avatar.Parent then return nil end
                if not isfolder("FrutyPrivate") then makefolder("FrutyPrivate") end
                if not isfolder("FrutyPrivate/cache") then makefolder("FrutyPrivate/cache") end
                local path = "FrutyPrivate/cache/avatar-" .. tostring(player.UserId) .. ".png"
                writefile(path, image)
                return loadAsset(path)
            end)
            if not ui.Alive or not avatar.Parent then return end
            if success and type(asset) == "string" and asset ~= "" then
                avatarLocal = true
                avatar.Image = asset
                pcall(function() ContentProvider:PreloadAsync({avatar}) end)
                return
            end
            task.wait(attempt)
        end
    end)
    local notices = create("Frame", {ZIndex = 20, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(1, -40, 0, 252), BackgroundTransparency = 1}, ui.Root)
    create("UISizeConstraint", {MaxSize = Vector2.new(320, 252)}, notices)
    create("UIListLayout", {Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder}, notices)
    local noticeItems, noticeOrder = {}, 0
    local function removeNotice(card)
        for index, item in ipairs(noticeItems) do
            if item == card then table.remove(noticeItems, index); break end
        end
        if tweens[card] then tweens[card]:Cancel(); tweens[card] = nil end
        for _, child in ipairs(card:GetDescendants()) do
            if tweens[child] then tweens[child]:Cancel(); tweens[child] = nil end
        end
        card:Destroy()
    end
    function ui:Notify(titleText, message, failed)
        if not self.Alive then return end
        while #noticeItems >= 3 do removeNotice(noticeItems[1]) end
        noticeOrder = noticeOrder + 1
        local card = create("CanvasGroup", {Size = UDim2.new(1, 0, 0, 76), BackgroundColor3 = colors.Surface,
            BorderSizePixel = 0, GroupTransparency = 1, LayoutOrder = noticeOrder}, notices)
        corner(card, 9)
        local accent = failed and colors.Danger or colors.Accent
        create("Frame", {Size = UDim2.new(0, 3, 1, -20), Position = UDim2.fromOffset(0, 10),
            BorderSizePixel = 0, BackgroundColor3 = accent}, card)
        local heading = text(card, titleText, 13)
        heading.Position, heading.Size = UDim2.fromOffset(14, 10), UDim2.new(1, -48, 0, 18)
        heading.TextColor3 = accent
        local description = text(card, message, 12, true)
        description.Position, description.Size = UDim2.fromOffset(14, 31), UDim2.new(1, -28, 0, 36)
        description.TextWrapped = true
        description.TextYAlignment = Enum.TextYAlignment.Top
        local close = button(card, "×")
        close.Position, close.Size = UDim2.new(1, -30, 0, 5), UDim2.fromOffset(24, 24)
        close.Activated:Connect(function() removeNotice(card) end)
        noticeItems[#noticeItems + 1] = card
        animate(card, {GroupTransparency = 0})
        task.delay(failed and 6 or 4, function()
            if not self.Alive or not card.Parent then return end
            animate(card, {GroupTransparency = 1})
            task.delay(0.2, function()
                if self.Alive and card.Parent then removeNotice(card) end
            end)
        end)
    end
    function ui:SetVisible(visible)
        self.Visible = visible
        window.Visible = visible
    end
    function ui:IsPointerOver()
        if not self.Visible then return false end
        local pointer, position, size = Input:GetMouseLocation(), window.AbsolutePosition, window.AbsoluteSize
        return pointer.X >= position.X and pointer.Y >= position.Y and pointer.X <= position.X + size.X and pointer.Y <= position.Y + size.Y
    end
    connect(hide.Activated, function() ui:SetVisible(false) end)
    ui.MenuBind = Enum.KeyCode.RightShift
    connect(Input.InputBegan, function(event)
        if ui.CapturingBind then
            ui.ConsumedInput = event
            if event.KeyCode == Enum.KeyCode.Escape then
                ui.CapturingBind = nil
                ui:Refresh()
            elseif event.KeyCode == Enum.KeyCode.Backspace or event.KeyCode == Enum.KeyCode.Delete then
                local binding = ui.CapturingBind
                ui.CapturingBind = nil
                binding.write(Enum.KeyCode.Unknown)
                ui:Refresh()
            elseif event.KeyCode ~= Enum.KeyCode.Unknown then
                local binding = ui.CapturingBind
                ui.CapturingBind = nil
                binding.write(event.KeyCode)
                ui:Refresh()
            end
            return
        end
        if event.KeyCode == ui.MenuBind and not Input:GetFocusedTextBox() then ui:SetVisible(not ui.Visible) end
    end)
    connect(header.InputBegan, function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
            dragInput, dragStart, windowStart = event, event.Position, window.Position
        end
    end)
    connect(Input.InputChanged, function(event)
        if dragInput and (event.UserInputType == Enum.UserInputType.MouseMovement or event == dragInput) then
            local delta = event.Position - dragStart
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
            local horizontal, vertical = windowStart.X.Offset + delta.X, windowStart.Y.Offset + delta.Y
            if viewport then
                horizontal = math.clamp(horizontal, 0, math.max(0, viewport.X - window.AbsoluteSize.X))
                vertical = math.clamp(vertical, 0, math.max(0, viewport.Y - window.AbsoluteSize.Y))
            end
            window.Position = UDim2.fromOffset(horizontal, vertical)
        end
    end)
    connect(Input.InputEnded, function(event)
        if event == dragInput or event.UserInputType == Enum.UserInputType.MouseButton1 then dragInput = nil end
    end)
    selectPage = function(name)
        activePage = name
        for pageName, page in pairs(pages) do
            page.Visible = pageName == name
            tabs[pageName].TextColor3 = pageName == name and colors.Text or colors.Muted
            animate(tabButtons[pageName], {BackgroundColor3 = pageName == name and colors.Hover or colors.Surface})
            tabStrokes[pageName].Color = colors.Accent
            animate(tabStrokes[pageName], {Transparency = pageName == name and 0.65 or 1})
            local tint = pageName == name and colors.Accent or colors.Muted
            for _, shape in ipairs(icons[pageName]:GetDescendants()) do
                if shape:IsA("UIStroke") then shape.Color = tint
                elseif shape:IsA("Frame") and shape.BackgroundTransparency == 0 then shape.BackgroundColor3 = tint
                elseif shape:IsA("ImageLabel") then shape.ImageColor3 = tint end
            end
            if icons[pageName]:IsA("ImageLabel") then icons[pageName].ImageColor3 = tint end
            indicators[pageName].Visible = pageName == name
        end
        pages[name].Position = UDim2.fromOffset(6, 0)
        animate(pages[name], {Position = UDim2.fromOffset(0, 0)})
    end
    function ui:Page(name, customIcon)
        local page = create("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = colors.Border,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, body)
        create("UIPadding", {PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4)}, page)
        create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        local tab = button(nav, "", true)
        tabButtons[name] = tab
        tab.Size = UDim2.new(1, 0, 0, 38)
        tabStrokes[name] = create("UIStroke", {Color = colors.Accent, Thickness = 1, Transparency = 1}, tab)
        connect(tab.MouseEnter, function() animate(tab, {BackgroundColor3 = colors.Hover}) end)
        connect(tab.MouseLeave, function() animate(tab, {BackgroundColor3 = activePage == name and colors.Hover or colors.Surface}) end)
        tab.LayoutOrder = #nav:GetChildren()
        local caption = text(tab, name, 13)
        caption.Position, caption.Size = UDim2.fromOffset(39, 0), UDim2.new(1, -43, 1, 0)
        local icon = create("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(24, 24)}, tab)
        icons[name] = icon
        local function line(x, y, width, rotation, height)
            create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(width, height or 2), Rotation = rotation or 0, BorderSizePixel = 0, BackgroundColor3 = colors.Muted}, icon)
        end
        local function outline(x, y, width, height, radius)
            local shape = create("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1}, icon)
            corner(shape, radius or 2)
            create("UIStroke", {Color = colors.Muted, Thickness = 1.7}, shape)
        end
        local function path(points, closed)
            for index = 1, #points - (closed and 0 or 1) do
                local first, last = points[index], points[index % #points + 1]
                local dx, dy = last[1] - first[1], last[2] - first[2]
                line((first[1] + last[1]) / 2, (first[2] + last[2]) / 2,
                    math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx)))
            end
        end
        if customIcon then
            icon:Destroy()
            icon = create("ImageLabel", {Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(24, 24),
                BackgroundTransparency = 1, Image = customIcon, ImageColor3 = colors.Muted}, tab)
            icons[name] = icon
        elseif name == "Aim" then
            outline(5, 5, 14, 14, 7)
            line(12, 4, 6, 90); line(12, 20, 6, 90)
            line(4, 12, 6); line(20, 12, 6)
            local dot = create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(12, 12),
                Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0, BackgroundColor3 = colors.Muted}, icon)
            corner(dot, 2)
        elseif name == "Weapons" then
            path({{3, 6}, {19, 6}, {21, 9}, {19, 12}, {11, 12}, {9, 20}, {5, 20}, {7, 12}, {3, 12}}, true)
            line(16, 9, 7); line(12, 15, 4, 90)
        elseif name == "Visuals" then
            path({{2, 12}, {7, 6}, {17, 6}, {22, 12}, {17, 18}, {7, 18}}, true)
            outline(8, 8, 8, 8, 4); line(12, 12, 2, 0, 2)
        elseif name == "World" then
            path({{12, 2}, {21, 7}, {21, 17}, {12, 22}, {3, 17}, {3, 7}}, true)
            path({{3, 7}, {12, 12}, {21, 7}}); line(12, 17, 10, 90)
        elseif name == "Misc" then
            path({{14, 2}, {4, 14}, {11, 14}, {9, 22}, {21, 9}, {14, 9}}, true)
        elseif name == "Friends" then
            outline(6, 3, 7, 7, 4)
            path({{3, 21}, {3, 17}, {7, 14}, {12, 14}, {15, 17}, {15, 21}})
            path({{16, 4}, {20, 6}, {20, 10}, {17, 12}})
            path({{18, 16}, {21, 18}, {21, 21}})
        elseif name == "Settings" then
            line(7, 5, 8); line(19, 5, 4); outline(12, 2, 4, 6, 2)
            line(4, 12, 2); line(16, 12, 10); outline(6, 9, 4, 6, 2)
            line(7, 19, 8); line(20, 19, 2); outline(12, 16, 5, 6, 2)
        else
            path({{5, 2}, {15, 2}, {20, 7}, {20, 22}, {5, 22}}, true)
            path({{15, 2}, {15, 7}, {20, 7}})
            line(12, 12, 8); line(11, 16, 6)
        end
        indicators[name] = create("Frame", {Size = UDim2.fromOffset(2, 16), Position = UDim2.new(0, 0, 0.5, -8),
            BackgroundColor3 = colors.Accent, BorderSizePixel = 0, Visible = false}, tab)
        pages[name], tabs[name] = page, caption
        connect(tab.Activated, function() selectPage(name) end)
        if not activePage then selectPage(name) end
        return page
    end
    local register
    local function bindControl(parent, read, write, position)
        local control = button(parent, "")
        control.Size, control.Position = UDim2.fromOffset(42, 26), position
        local function refresh()
            local capturing = ui.CapturingBind and ui.CapturingBind.write == write
            local current = read()
            control.Text = capturing and "Press…" or (current and current ~= Enum.KeyCode.Unknown and current.Name or "—")
        end
        connect(control.Activated, function() ui.CapturingBind = {write = write}; refresh() end)
        register(refresh)
        return control
    end
    function ui:Bind(page, captionText, read, write)
        local frame = create("Frame", {Size = UDim2.new(1, 0, 0, 43), BackgroundColor3 = colors.Surface,
            BorderSizePixel = 0, LayoutOrder = #page:GetChildren()}, page)
        corner(frame, 8)
        bindTheme(frame, "BackgroundColor3", "Surface")
        local label = text(frame, captionText, 13)
        label.Position, label.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -66, 1, 0)
        return bindControl(frame, read, write, UDim2.new(1, -52, 0.5, -13))
    end
    function ui:SetMenuBind(keyCode)
        if typeof(keyCode) == "EnumItem" and keyCode.EnumType == Enum.KeyCode then self.MenuBind = keyCode end
    end
    function ui:GetMenuBind() return self.MenuBind end
    function ui:Label(page, captionText)
        local label = create("TextLabel", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1,
            Text = captionText, TextWrapped = true, TextSize = 12, Font = Enum.Font.GothamMedium,
            TextColor3 = colors.Muted, TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = #page:GetChildren()}, page)
        bindTheme(label, "TextColor3", "Muted")
        return label
    end
    local function row(page, caption)
        local frame = create("Frame", {Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = colors.Surface, BorderSizePixel = 0,
            LayoutOrder = #page:GetChildren()}, page)
        corner(frame, 8)
        create("UIStroke", {Color = colors.Border, Transparency = 0.55, Thickness = 1}, frame)
        local label = text(frame, caption)
        label.Position, label.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -148, 1, 0)
        return frame, label
    end
    register = function(refresh)
        table.insert(ui.Controls, refresh)
        refresh()
    end
    function ui:Toggle(page, caption, read, write, adjacent, binding, options)
        local frame, label = row(page, caption)
        local occupied = adjacent and (binding and 180 or 130) or (binding and 98 or 54)
        label.Size = UDim2.new(1, -occupied - 8, 1, 0)
        local hitbox = create("TextButton", {Size = UDim2.new(1, -occupied, 1, 0),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, frame)
        if options and type(options.Beta) == "string" then
            label.Size = UDim2.new(1, -occupied - 74, 1, 0)
            label.TextTruncate = Enum.TextTruncate.AtEnd
            local badge = button(frame, "BETA")
            badge.Name, badge.ZIndex = "BetaInfo", 3
            badge.Size = UDim2.fromOffset(44, 20)
            badge.TextSize, badge.Font = 10, Enum.Font.GothamBold
            bindTheme(badge, "TextColor3", "Accent")
            badge.TextColor3 = colors.Accent
            bindTheme(create("UIStroke", {Color = colors.Accent, Thickness = 1, Transparency = 0.65}, badge), "Color", "Accent")
            local function placeBadge()
                badge.Position = UDim2.new(0, 20 + math.min(label.TextBounds.X, label.AbsoluteSize.X), 0.5, -10)
            end
            connect(label:GetPropertyChangedSignal("TextBounds"), placeBadge)
            connect(label:GetPropertyChangedSignal("AbsoluteSize"), placeBadge)
            connect(badge.Activated, function() self:Notify(caption .. " · Beta", options.Beta) end)
            placeBadge()
        end
        local track = button(frame, "", true)
        track.ZIndex = 2
        track.Size = UDim2.fromOffset(34, 20)
        track.Position = UDim2.new(1, binding and -98 or -46, 0.5, -10)
        corner(track, 10)
        local dot = create("Frame", {Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, BackgroundColor3 = colors.Text}, track)
        corner(dot, 7)
        local function refresh()
            local enabled = read()
            animate(track, {BackgroundColor3 = enabled and colors.Accent:Lerp(colors.Background, 0.3) or colors.Background})
            animate(dot, {Position = UDim2.fromOffset(enabled and 17 or 3, 3), BackgroundColor3 = enabled and colors.Accent or colors.Muted})
        end
        connect(track.Activated, function() write(not read()); refresh() end)
        connect(hitbox.Activated, function() write(not read()); refresh() end)
        connect(track.MouseEnter, refresh)
        connect(track.MouseLeave, refresh)
        register(refresh)
        if adjacent then
            local mode = button(frame, "")
            mode.Size, mode.Position = UDim2.fromOffset(binding and 64 or 76, 26), UDim2.new(1, binding and -180 or -130, 0.5, -13)
            local function refreshMode() mode.Text = adjacent.Read() end
            connect(mode.Activated, function() adjacent.Write(); refreshMode() end)
            register(refreshMode)
        end
        if binding then bindControl(frame, binding.Read, binding.Write, UDim2.new(1, -52, 0.5, -13)) end
    end
    function ui:Choice(page, caption, read, advance)
        local frame = row(page, caption)
        local control = button(frame, "")
        control.Size, control.Position = UDim2.fromOffset(130, 29), UDim2.new(1, -138, 0.5, -14)
        local function refresh() control.Text = tostring(read()) end
        connect(control.Activated, function() advance(); refresh() end)
        register(refresh)
    end
    function ui:Number(page, caption, read, write)
        local frame = row(page, caption)
        local valueBox = create("TextBox", {Size = UDim2.fromOffset(80, 27), Position = UDim2.new(1, -89, 0.5, -13),
            BackgroundColor3 = colors.Background, BorderSizePixel = 0, TextColor3 = colors.Text,
            Font = Enum.Font.GothamMedium, TextSize = 12, ClearTextOnFocus = false}, frame)
        corner(valueBox, 5)
        local function refresh() valueBox.Text = tostring(read()) end
        connect(valueBox.FocusLost, function() write(tonumber(valueBox.Text)); refresh() end)
        register(refresh)
    end
    function ui:RGB(page, read, write)
        local frame = create("Frame", {Size = UDim2.new(1, 0, 0, 43), BackgroundTransparency = 1,
            LayoutOrder = #page:GetChildren()}, page)
        create("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, frame)
        for index, channel in ipairs({"R", "G", "B"}) do
            local cell = create("Frame", {Size = UDim2.new(1 / 3, -16 / 3, 0, 35),
                BackgroundColor3 = colors.Surface, BorderSizePixel = 0, LayoutOrder = index}, frame)
            corner(cell, 7)
            local caption = text(cell, channel, 12, true)
            caption.Position, caption.Size = UDim2.fromOffset(10, 0), UDim2.new(0, 18, 1, 0)
            local box = create("TextBox", {Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0),
                BackgroundTransparency = 1, TextColor3 = colors.Text, Font = Enum.Font.GothamMedium,
                TextSize = 13, ClearTextOnFocus = false}, cell)
            local function refresh()
                if not box:IsFocused() then box.Text = tostring(read()[index]) end
            end
            connect(box.FocusLost, function() write(index, tonumber(box.Text)); refresh() end)
            register(refresh)
        end
        return frame
    end
    function ui:Action(page, caption, action, binding)
        if binding then
            local frame, label = row(page, caption)
            label.Size = UDim2.new(1, -66, 1, 0)
            local hitbox = create("TextButton", {Size = UDim2.new(1, -54, 1, 0), BackgroundTransparency = 1,
                Text = "", AutoButtonColor = false, ZIndex = 2}, frame)
            connect(hitbox.Activated, action)
            bindControl(frame, binding.Read, binding.Write, UDim2.new(1, -52, 0.5, -13))
            return frame
        end
        local control = button(page, caption)
        control.Size, control.LayoutOrder = UDim2.new(1, 0, 0, 36), #page:GetChildren()
        connect(control.Activated, action)
        return control
    end
    function ui:Entry(page, placeholder, initial)
        local entry = create("TextBox", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = colors.Surface,
            BorderSizePixel = 0, Text = initial or "", PlaceholderText = placeholder, TextColor3 = colors.Text,
            PlaceholderColor3 = colors.Muted, ClearTextOnFocus = false, TextSize = 12,
            Font = Enum.Font.GothamMedium, LayoutOrder = #page:GetChildren()}, page)
        corner(entry)
        return entry
    end
    function ui:Dropdown(page, placeholder, readItems, changed, formatItem)
        local dropdown = {Value = nil, Expanded = false}
        local frame = create("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1,
            ClipsDescendants = true, LayoutOrder = #page:GetChildren()}, page)
        local control = button(frame, "")
        control.Size = UDim2.new(1, 0, 0, 38)
        local caption = text(control, placeholder, 12, true)
        caption.Position, caption.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -42, 1, 0)
        local arrow = create("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(12, 12)}, control)
        for index, rotation in ipairs({45, -45}) do
            create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(index == 1 and 3 or 8, 6),
                Size = UDim2.fromOffset(7, 2), Rotation = rotation, BorderSizePixel = 0, BackgroundColor3 = colors.Muted}, arrow)
        end
        local list = create("ScrollingFrame", {Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 160),
            BackgroundColor3 = colors.Background, BorderSizePixel = 0, ScrollBarThickness = 2,
            ScrollBarImageColor3 = colors.Border, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, frame)
        corner(list)
        create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, list)
        local expanded, itemCount = false, 0
        local function resize()
            animate(arrow, {Rotation = expanded and 180 or 0})
            animate(frame, {Size = UDim2.new(1, 0, 0, expanded and 44 + math.min(math.max(itemCount, 1) * 32, 160) or 38)})
        end
        function dropdown:Refresh(preferred, silent)
            local items = readItems()
            for _, child in ipairs(list:GetChildren()) do
                if child:IsA("GuiObject") then
                    if tweens[child] then tweens[child]:Cancel(); tweens[child] = nil end
                    child:Destroy()
                end
            end
            itemCount = #items
            local selected = preferred or self.Value
            local found = false
            for _, name in ipairs(items) do if name == selected then found = true; break end end
            self.Value = found and selected or items[1]
            caption.Text = self.Value and (formatItem and formatItem(self.Value) or self.Value) or placeholder
            caption.TextColor3 = self.Value and colors.Text or colors.Muted
            for index, name in ipairs(items) do
                local item = create("TextButton", {Size = UDim2.new(1, -5, 0, 28), BackgroundColor3 = colors.Surface,
                    BorderSizePixel = 0, AutoButtonColor = true, Text = formatItem and formatItem(name) or name, TextSize = 12, Font = Enum.Font.GothamMedium,
                    TextColor3 = name == self.Value and colors.Accent or colors.Text, LayoutOrder = index}, list)
                corner(item, 5)
                item.Activated:Connect(function()
                    self.Value = name
                    caption.Text, caption.TextColor3 = formatItem and formatItem(name) or name, colors.Text
                    for _, sibling in ipairs(list:GetChildren()) do
                        if sibling:IsA("TextButton") then sibling.TextColor3 = sibling == item and colors.Accent or colors.Text end
                    end
                    expanded = false
                    self.Expanded = false
                    resize()
                    if changed then changed(name) end
                end)
            end
            if #items == 0 then
                local empty = text(list, placeholder .. " — empty", 12, true)
                empty.Size = UDim2.new(1, 0, 0, 28)
            end
            resize()
            if changed and not silent and preferred ~= nil then changed(self.Value) end
        end
        connect(control.Activated, function()
            if not expanded then
                local success = pcall(function() dropdown:Refresh() end)
                if not success then return end
            end
            expanded = not expanded
            dropdown.Expanded = expanded
            resize()
        end)
        return dropdown
    end
    function ui:PlayerDropdown(page, placeholder, readItems, changed, formatItem)
        local dropdown = self:Dropdown(page, placeholder, readItems, changed, formatItem)
        local function refreshPlayers()
            task.defer(function()
                if self.Alive then
                    dropdown:Refresh(nil, true)
                    if changed then changed(dropdown.Value) end
                end
            end)
        end
        connect(Players.PlayerAdded, refreshPlayers)
        connect(Players.PlayerRemoving, refreshPlayers)
        return dropdown
    end
    function ui:Refresh()
        for _, refresh in ipairs(self.Controls) do refresh() end
    end
    function ui:Destroy()
        if not self.Alive then return end
        self.Alive = false
        for _, connection in ipairs(self.Connections) do connection:Disconnect() end
        for _, tween in pairs(tweens) do tween:Cancel() end
        self.Root:Destroy()
        table.clear(self.Controls)
        table.clear(self.Connections)
        table.clear(tweens)
    end
    ui:SetTheme(ui.Theme)
    return ui
end, "2026.12.14.2"
