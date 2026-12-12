local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

return function()
    local ui = {Connections = {}, Controls = {}, Alive = true, Visible = true}
    local colors = {
        Background = Color3.fromRGB(19, 21, 25), Surface = Color3.fromRGB(27, 30, 35),
        Hover = Color3.fromRGB(35, 40, 46), Border = Color3.fromRGB(44, 49, 57),
        Text = Color3.fromRGB(228, 231, 234), Muted = Color3.fromRGB(139, 148, 158),
        Accent = Color3.fromRGB(141, 183, 166), Danger = Color3.fromRGB(215, 143, 143),
    }
    local tweens, pages, tabs, indicators = {}, {}, {}, {}
    local activePage, dragInput, dragStart, windowStart
    local function create(className, properties, parent)
        local instance = Instance.new(className)
        for property, value in pairs(properties) do instance[property] = value end
        instance.Parent = parent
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
        return create("TextLabel", {BackgroundTransparency = 1, Text = caption, TextSize = size or 13,
            Font = Enum.Font.GothamMedium, TextColor3 = muted and colors.Muted or colors.Text,
            TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 1, 0)}, parent)
    end
    local function button(parent, caption, stateful)
        local control = create("TextButton", {BackgroundColor3 = colors.Surface, BorderSizePixel = 0,
            Text = caption, TextSize = 12, Font = Enum.Font.GothamMedium, TextColor3 = colors.Text,
            AutoButtonColor = false}, parent)
        corner(control)
        if not stateful then
            connect(control.MouseEnter, function() animate(control, {BackgroundColor3 = colors.Hover}) end)
            connect(control.MouseLeave, function() animate(control, {BackgroundColor3 = colors.Surface}) end)
        end
        return control
    end
    ui.Root = create("ScreenGui", {Name = "FrutyPrivate", IgnoreGuiInset = true, ResetOnSpawn = false,
        DisplayOrder = 80, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, Players.LocalPlayer:WaitForChild("PlayerGui"))
    local window = create("CanvasGroup", {Size = UDim2.fromOffset(600, 540), Position = UDim2.fromOffset(36, 100),
        BackgroundColor3 = colors.Background, BorderSizePixel = 0, GroupTransparency = 1}, ui.Root)
    corner(window, 12)
    create("UIStroke", {Color = colors.Border, Thickness = 1}, window)
    local scale = create("UIScale", {Scale = 1}, window)
    local function fit()
        local camera = workspace.CurrentCamera
        if camera then scale.Scale = math.min(1, math.max(0.3, math.min((camera.ViewportSize.X - 24) / 600, (camera.ViewportSize.Y - 24) / 540))) end
    end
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
    local header = create("Frame", {Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Active = true}, window)
    local title = text(header, "Fruty Private", 19)
    title.Font = Enum.Font.GothamBold
    title.Position, title.Size = UDim2.fromOffset(22, 19), UDim2.fromOffset(300, 25)
    create("Frame", {Position = UDim2.fromOffset(18, 61), Size = UDim2.new(1, -36, 0, 1),
        BackgroundColor3 = colors.Border, BorderSizePixel = 0}, window)
    local hide = button(header, "−")
    hide.Position, hide.Size = UDim2.new(1, -49, 0, 18), UDim2.fromOffset(28, 28)
    local nav = create("Frame", {Position = UDim2.fromOffset(14, 72), Size = UDim2.new(0, 126, 1, -88), BackgroundTransparency = 1}, window)
    create("Frame", {Position = UDim2.fromOffset(145, 80), Size = UDim2.new(0, 1, 1, -102),
        BackgroundColor3 = colors.Border, BackgroundTransparency = 0.4, BorderSizePixel = 0}, window)
    create("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, nav)
    local body = create("Frame", {Position = UDim2.fromOffset(156, 72), Size = UDim2.new(1, -174, 1, -90), BackgroundTransparency = 1}, window)
    function ui:SetVisible(visible)
        self.Visible = visible
        window.Visible = visible
        if visible then window.GroupTransparency = 0.2; animate(window, {GroupTransparency = 0}) end
    end
    function ui:IsPointerOver()
        if not self.Visible then return false end
        local pointer, position, size = Input:GetMouseLocation(), window.AbsolutePosition, window.AbsoluteSize
        return pointer.X >= position.X and pointer.Y >= position.Y and pointer.X <= position.X + size.X and pointer.Y <= position.Y + size.Y
    end
    connect(hide.Activated, function() ui:SetVisible(false) end)
    connect(Input.InputBegan, function(event)
        if event.KeyCode == Enum.KeyCode.RightShift and not Input:GetFocusedTextBox() then ui:SetVisible(not ui.Visible) end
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
    local function selectPage(name)
        activePage = name
        for pageName, page in pairs(pages) do
            page.Visible = pageName == name
            tabs[pageName].TextColor3 = pageName == name and colors.Accent or colors.Muted
            indicators[pageName].Visible = pageName == name
        end
        pages[name].Position = UDim2.fromOffset(6, 0)
        animate(pages[name], {Position = UDim2.fromOffset(0, 0)})
    end
    function ui:Page(name)
        local page = create("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = colors.Border,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, body)
        create("UIPadding", {PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4)}, page)
        create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        local tab = button(nav, name)
        tab.Size = UDim2.new(1, 0, 0, 35)
        tab.LayoutOrder = #nav:GetChildren()
        indicators[name] = create("Frame", {Size = UDim2.fromOffset(2, 16), Position = UDim2.new(0, 0, 0.5, -8),
            BackgroundColor3 = colors.Accent, BorderSizePixel = 0, Visible = false}, tab)
        pages[name], tabs[name] = page, tab
        connect(tab.Activated, function() selectPage(name) end)
        if not activePage then selectPage(name) end
        return page
    end
    local function row(page, caption)
        local frame = create("Frame", {Size = UDim2.new(1, 0, 0, 43), BackgroundColor3 = colors.Surface, BorderSizePixel = 0,
            LayoutOrder = #page:GetChildren()}, page)
        corner(frame, 8)
        create("UIStroke", {Color = colors.Border, Transparency = 0.65, Thickness = 1}, frame)
        local label = text(frame, caption)
        label.Position, label.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -148, 1, 0)
        return frame
    end
    local function register(refresh)
        table.insert(ui.Controls, refresh)
        refresh()
    end
    function ui:Toggle(page, caption, read, write, adjacent)
        local frame = row(page, caption)
        local hitbox = create("TextButton", {Size = UDim2.new(1, adjacent and -136 or -54, 1, 0),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, frame)
        local track = button(frame, "", true)
        track.ZIndex = 2
        track.Size, track.Position = UDim2.fromOffset(34, 20), UDim2.new(1, -46, 0.5, -10)
        corner(track, 10)
        local dot = create("Frame", {Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, BackgroundColor3 = colors.Text}, track)
        corner(dot, 7)
        local function refresh()
            local enabled = read()
            animate(track, {BackgroundColor3 = enabled and Color3.fromRGB(49, 70, 63) or colors.Background})
            animate(dot, {Position = UDim2.fromOffset(enabled and 17 or 3, 3), BackgroundColor3 = enabled and colors.Accent or colors.Muted})
        end
        connect(track.Activated, function() write(not read()); refresh() end)
        connect(hitbox.Activated, function() write(not read()); refresh() end)
        connect(track.MouseEnter, refresh)
        connect(track.MouseLeave, refresh)
        register(refresh)
        if adjacent then
            local mode = button(frame, "")
            mode.Size, mode.Position = UDim2.fromOffset(76, 26), UDim2.new(1, -130, 0.5, -13)
            local function refreshMode() mode.Text = adjacent.Read() end
            connect(mode.Activated, function() adjacent.Write(); refreshMode() end)
            register(refreshMode)
        end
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
    function ui:Action(page, caption, action)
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
    function ui:Dropdown(page, placeholder, readItems, changed)
        local dropdown = {Value = nil}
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
        function dropdown:Refresh(preferred)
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
            caption.Text = self.Value or placeholder
            caption.TextColor3 = self.Value and colors.Text or colors.Muted
            for index, name in ipairs(items) do
                local item = create("TextButton", {Size = UDim2.new(1, -5, 0, 28), BackgroundColor3 = colors.Surface,
                    BorderSizePixel = 0, AutoButtonColor = true, Text = name, TextSize = 12, Font = Enum.Font.GothamMedium,
                    TextColor3 = name == self.Value and colors.Accent or colors.Text, LayoutOrder = index}, list)
                corner(item, 5)
                item.Activated:Connect(function()
                    self.Value = name
                    caption.Text, caption.TextColor3 = name, colors.Text
                    for _, sibling in ipairs(list:GetChildren()) do
                        if sibling:IsA("TextButton") then sibling.TextColor3 = sibling == item and colors.Accent or colors.Text end
                    end
                    expanded = false
                    resize()
                    if changed then changed(name) end
                end)
            end
            if #items == 0 then
                local empty = text(list, "Нет сохранённых конфигов", 12, true)
                empty.Size = UDim2.new(1, 0, 0, 28)
            end
            resize()
            if changed then changed(self.Value) end
        end
        connect(control.Activated, function()
            if not expanded then
                local success = pcall(function() dropdown:Refresh() end)
                if not success then return end
            end
            expanded = not expanded
            resize()
        end)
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
    animate(window, {GroupTransparency = 0})
    return ui
end, "2026.12.12.5"
