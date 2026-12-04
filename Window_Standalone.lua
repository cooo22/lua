--[[
    Standalone UI Hub Window
    Single-file Roblox Luau ModuleScript.

    Usage:
        local Window = require(path.To.Window)({
            Title = "My Hub",
            SubTitle = "Standalone",
            Size = UDim2.fromOffset(560, 400),
            Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"),
        })

        local Main = Window:AddTab({ Title = "Main" })
        Main:AddLabel("Welcome")
        Main:AddButton({
            Title = "Example button",
            Callback = function() print("Clicked") end,
        })
        Main:AddToggle({
            Title = "Example toggle",
            Default = false,
            Callback = function(value) print(value) end,
        })

    This is a replacement window framework, not a drop-in implementation of
    Fluent's internal Window.lua. It does not require Fluent, Flipper, Creator,
    Acrylic, Assets, Tab, TitleBar, or Dialog modules.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local DEFAULTS = {
    Title = "UI Hub",
    SubTitle = "Standalone interface",
    Size = UDim2.fromOffset(560, 400),
    MinSize = Vector2.new(420, 280),
    Accent = Color3.fromRGB(76, 194, 255),
    Background = Color3.fromRGB(22, 24, 30),
    Surface = Color3.fromRGB(30, 33, 41),
    SurfaceHover = Color3.fromRGB(39, 43, 53),
    Text = Color3.fromRGB(240, 242, 247),
    MutedText = Color3.fromRGB(155, 162, 176),
}

local function make(className, properties, children)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    for _, child in ipairs(children or {}) do
        child.Parent = object
    end
    return object
end

local function corner(parent, radius)
    return make("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
        Parent = parent,
    })
end

local function stroke(parent, color, transparency)
    return make("UIStroke", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = 1,
        Parent = parent,
    })
end

local function tween(object, duration, properties)
    local animation = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        properties
    )
    animation:Play()
    return animation
end

return function(config)
    config = config or {}
    local theme = {}
    for key, value in pairs(DEFAULTS) do
        theme[key] = config[key] ~= nil and config[key] or value
    end

    local playerGui = config.Parent
    if not playerGui then
        if not LocalPlayer then
            error("Standalone UI Hub must be required from a client context.")
        end
        playerGui = LocalPlayer:WaitForChild("PlayerGui")
    end

    local screenGui = make("ScreenGui", {
        Name = "StandaloneUIHub_" .. HttpService:GenerateGUID(false):sub(1, 8),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = playerGui,
    })

    local window = {
        Minimized = false,
        Tabs = {},
        Connections = {},
        _destroyed = false,
    }

    local root = make("Frame", {
        Name = "Window",
        Size = theme.Size,
        Position = UDim2.new(0.5, -theme.Size.X.Offset / 2, 0.5, -theme.Size.Y.Offset / 2),
        BackgroundColor3 = theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = screenGui,
    })
    corner(root, 12)
    stroke(root, Color3.fromRGB(75, 82, 98), 0.45)
    window.Root = root

    local topbar = make("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        Parent = root,
    })
    corner(topbar, 12)

    -- Covers the lower rounded corners of the topbar.
    make("Frame", {
        Size = UDim2.new(1, 0, 0, 12),
        Position = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        Parent = topbar,
    })

    local title = make("TextLabel", {
        Name = "Title",
        Position = UDim2.fromOffset(18, 8),
        Size = UDim2.new(1, -110, 0, 23),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = tostring(theme.Title),
        TextColor3 = theme.Text,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = topbar,
    })

    local subtitle = make("TextLabel", {
        Name = "SubTitle",
        Position = UDim2.fromOffset(18, 31),
        Size = UDim2.new(1, -110, 0, 17),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = tostring(theme.SubTitle),
        TextColor3 = theme.MutedText,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = topbar,
    })

    local minimizeButton = make("TextButton", {
        Name = "Minimize",
        Size = UDim2.fromOffset(32, 30),
        Position = UDim2.new(1, -46, 0, 14),
        BackgroundColor3 = theme.SurfaceHover,
        BorderSizePixel = 0,
        Text = "—",
        TextColor3 = theme.Text,
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
        Parent = topbar,
    })
    corner(minimizeButton, 8)

    local sidebar = make("Frame", {
        Name = "Sidebar",
        Position = UDim2.fromOffset(12, 70),
        Size = UDim2.new(0, 142, 1, -82),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        Parent = root,
    })
    corner(sidebar, 9)

    local tabList = make("ScrollingFrame", {
        Name = "TabList",
        Size = UDim2.new(1, -12, 1, -12),
        Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Parent = sidebar,
    })
    make("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = tabList,
    })

    local content = make("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(166, 70),
        Size = UDim2.new(1, -178, 1, -82),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = root,
    })

    local floating = make("TextButton", {
        Name = "FloatingRestoreButton",
        Size = UDim2.fromOffset(48, 48),
        Position = UDim2.new(0, 22, 0.5, -24),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel = 0,
        Text = "≡",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 27,
        Font = Enum.Font.GothamBold,
        Visible = false,
        ZIndex = 20,
        Parent = screenGui,
    })
    corner(floating, 24)
    stroke(floating, Color3.new(1, 1, 1), 0.75)

    local function addConnection(connection)
        table.insert(window.Connections, connection)
        return connection
    end

    local function setMinimized(value)
        if window._destroyed then return end
        window.Minimized = value
        root.Visible = not value
        floating.Visible = value
    end

    function window:Minimize()
        setMinimized(not self.Minimized)
    end

    function window:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, connection in ipairs(self.Connections) do
            pcall(function() connection:Disconnect() end)
        end
        screenGui:Destroy()
    end

    function window:SelectTab(index)
        local selected = self.Tabs[index]
        if not selected then return end
        for i, tab in ipairs(self.Tabs) do
            tab.Page.Visible = (i == index)
            tween(tab.Button, 0.12, {
                BackgroundColor3 = i == index and theme.SurfaceHover or theme.Surface,
                TextColor3 = i == index and theme.Text or theme.MutedText,
            })
            if tab.Indicator then
                tab.Indicator.Visible = i == index
            end
        end
        self.SelectedTab = index
    end

    local function createControlButton(parent, text, callback)
        local button = make("TextButton", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = theme.Surface,
            BorderSizePixel = 0,
            Text = text,
            TextColor3 = theme.Text,
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            Parent = parent,
        })
        corner(button, 8)
        make("UIPadding", {
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            Parent = button,
        })
        addConnection(button.MouseEnter:Connect(function()
            tween(button, 0.12, { BackgroundColor3 = theme.SurfaceHover })
        end))
        addConnection(button.MouseLeave:Connect(function()
            tween(button, 0.12, { BackgroundColor3 = theme.Surface })
        end))
        addConnection(button.Activated:Connect(function()
            if callback then
                task.spawn(callback)
            end
        end))
        return button
    end

    function window:AddTab(tabConfig)
        tabConfig = tabConfig or {}
        local index = #self.Tabs + 1
        local tabButton = make("TextButton", {
            Name = "Tab_" .. index,
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = theme.Surface,
            BorderSizePixel = 0,
            Text = tostring(tabConfig.Title or ("Tab " .. index)),
            TextColor3 = theme.MutedText,
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            LayoutOrder = index,
            Parent = tabList,
        })
        corner(tabButton, 7)
        make("UIPadding", {
            PaddingLeft = UDim.new(0, 12),
            Parent = tabButton,
        })

        local indicator = make("Frame", {
            Size = UDim2.new(0, 3, 0, 20),
            Position = UDim2.new(0, 0, 0.5, -10),
            BackgroundColor3 = theme.Accent,
            BorderSizePixel = 0,
            Visible = false,
            Parent = tabButton,
        })
        corner(indicator, 2)

        local page = make("ScrollingFrame", {
            Name = "Page_" .. index,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = theme.Accent,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            Parent = content,
        })
        make("UIListLayout", {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = page,
        })
        make("UIPadding", {
            PaddingTop = UDim.new(0, 2),
            PaddingRight = UDim.new(0, 5),
            PaddingBottom = UDim.new(0, 5),
            Parent = page,
        })

        local tab = { Button = tabButton, Page = page, Indicator = indicator }
        table.insert(self.Tabs, tab)
        addConnection(tabButton.Activated:Connect(function()
            self:SelectTab(index)
        end))

        function tab:AddLabel(text)
            local label = make("TextLabel", {
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundTransparency = 1,
                Text = tostring(text or ""),
                TextColor3 = theme.MutedText,
                TextSize = 12,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                Parent = page,
            })
            return label
        end

        function tab:AddButton(options)
            options = options or {}
            return createControlButton(page, tostring(options.Title or "Button"), options.Callback)
        end

        function tab:AddToggle(options)
            options = options or {}
            local state = options.Default == true
            local button = createControlButton(page, "", nil)
            local function refresh()
                button.Text = tostring(options.Title or "Toggle") .. (state and "     [ON]" or "     [OFF]")
                button.TextColor3 = state and theme.Accent or theme.Text
            end
            refresh()
            addConnection(button.Activated:Connect(function()
                state = not state
                refresh()
                if options.Callback then
                    task.spawn(options.Callback, state)
                end
            end))
            return {
                SetValue = function(_, value)
                    state = value == true
                    refresh()
                    if options.Callback then task.spawn(options.Callback, state) end
                end,
                GetValue = function() return state end,
            }
        end

        function tab:AddTextBox(options)
            options = options or {}
            local holder = make("Frame", {
                Size = UDim2.new(1, 0, 0, 42),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0,
                Parent = page,
            })
            corner(holder, 8)
            local input = make("TextBox", {
                Size = UDim2.new(1, -20, 1, 0),
                Position = UDim2.fromOffset(10, 0),
                BackgroundTransparency = 1,
                ClearTextOnFocus = false,
                PlaceholderText = tostring(options.Placeholder or options.Title or "Enter text..."),
                PlaceholderColor3 = theme.MutedText,
                Text = tostring(options.Default or ""),
                TextColor3 = theme.Text,
                TextSize = 12,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = holder,
            })
            addConnection(input.FocusLost:Connect(function(enterPressed)
                if options.Callback then
                    task.spawn(options.Callback, input.Text, enterPressed)
                end
            end))
            return input
        end

        function tab:AddSlider(options)
            options = options or {}
            local minimum = tonumber(options.Min) or 0
            local maximum = tonumber(options.Max) or 100
            if maximum <= minimum then maximum = minimum + 1 end
            local value = math.clamp(tonumber(options.Default) or minimum, minimum, maximum)
            local holder = make("Frame", {
                Size = UDim2.new(1, 0, 0, 54),
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0,
                Parent = page,
            })
            corner(holder, 8)
            local label = make("TextLabel", {
                Position = UDim2.fromOffset(11, 5),
                Size = UDim2.new(1, -22, 0, 20),
                BackgroundTransparency = 1,
                TextColor3 = theme.Text,
                TextSize = 12,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = holder,
            })
            local bar = make("Frame", {
                Position = UDim2.new(0, 11, 0, 34),
                Size = UDim2.new(1, -22, 0, 7),
                BackgroundColor3 = theme.Background,
                BorderSizePixel = 0,
                Parent = holder,
            })
            corner(bar, 4)
            local fill = make("Frame", {
                Size = UDim2.new(0, 0, 1, 0),
                BackgroundColor3 = theme.Accent,
                BorderSizePixel = 0,
                Parent = bar,
            })
            corner(fill, 4)
            local hit = make("TextButton", {
                Size = UDim2.new(1, 0, 0, 22),
                Position = UDim2.new(0, 0, 0.5, -11),
                BackgroundTransparency = 1,
                Text = "",
                Parent = bar,
            })
            local function setValue(newValue, callCallback)
                value = math.clamp(newValue, minimum, maximum)
                local alpha = (value - minimum) / (maximum - minimum)
                fill.Size = UDim2.new(alpha, 0, 1, 0)
                label.Text = tostring(options.Title or "Slider") .. ": " .. tostring(value)
                if callCallback and options.Callback then
                    task.spawn(options.Callback, value)
                end
            end
            local function updateFromInput(input)
                local alpha = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                setValue(minimum + (maximum - minimum) * alpha, true)
            end
            local sliding = false
            addConnection(hit.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    sliding = true
                    updateFromInput(input)
                end
            end))
            addConnection(UserInputService.InputChanged:Connect(function(input)
                if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    updateFromInput(input)
                end
            end))
            addConnection(UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    sliding = false
                end
            end))
            setValue(value, false)
            return { SetValue = function(_, v) setValue(tonumber(v) or minimum, true) end, GetValue = function() return value end }
        end

        if index == 1 then
            self:SelectTab(1)
        end
        return tab
    end

    function window:Dialog(options)
        options = options or {}
        local overlay = make("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.4,
            BorderSizePixel = 0,
            ZIndex = 30,
            Parent = root,
        })
        local dialog = make("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 150),
            BackgroundColor3 = theme.Surface,
            BorderSizePixel = 0,
            ZIndex = 31,
            Parent = overlay,
        })
        corner(dialog, 10)
        stroke(dialog, Color3.fromRGB(90, 98, 115), 0.35)
        make("TextLabel", {
            Position = UDim2.fromOffset(16, 12),
            Size = UDim2.new(1, -32, 0, 24),
            BackgroundTransparency = 1,
            Text = tostring(options.Title or "Notice"),
            TextColor3 = theme.Text,
            TextSize = 15,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 32,
            Parent = dialog,
        })
        make("TextLabel", {
            Position = UDim2.fromOffset(16, 42),
            Size = UDim2.new(1, -32, 0, 52),
            BackgroundTransparency = 1,
            Text = tostring(options.Content or ""),
            TextColor3 = theme.MutedText,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 32,
            Parent = dialog,
        })
        local close = make("TextButton", {
            Position = UDim2.new(1, -96, 1, -42),
            Size = UDim2.fromOffset(80, 28),
            BackgroundColor3 = theme.Accent,
            BorderSizePixel = 0,
            Text = "OK",
            TextColor3 = Color3.new(1, 1, 1),
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            ZIndex = 32,
            Parent = dialog,
        })
        corner(close, 7)
        addConnection(close.Activated:Connect(function()
            overlay:Destroy()
            if options.Callback then task.spawn(options.Callback) end
        end))
        return overlay
    end

    -- Window dragging.
    local dragging = false
    local dragInput, dragStart, startPosition
    addConnection(topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = root.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    addConnection(topbar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))
    addConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            root.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end))

    -- Bottom-right resize grip.
    local resizeGrip = make("TextButton", {
        Name = "ResizeGrip",
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(1, -22, 1, -22),
        BackgroundTransparency = 1,
        Text = "◢",
        TextColor3 = theme.MutedText,
        TextSize = 14,
        Font = Enum.Font.Gotham,
        Parent = root,
    })
    local resizing, resizeStart, initialSize = false, nil, nil
    addConnection(resizeGrip.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            resizeStart = input.Position
            initialSize = root.AbsoluteSize
        end
    end))
    addConnection(UserInputService.InputChanged:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - resizeStart
            local width = math.max(theme.MinSize.X, initialSize.X + delta.X)
            local height = math.max(theme.MinSize.Y, initialSize.Y + delta.Y)
            root.Size = UDim2.fromOffset(width, height)
        end
    end))
    addConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = false
        end
    end))

    addConnection(minimizeButton.Activated:Connect(function()
        setMinimized(true)
    end))
    addConnection(floating.Activated:Connect(function()
        if not window._destroyed then setMinimized(false) end
    end))

    return window
end
