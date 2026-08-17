local ElixirUI = {}

local cloneref = cloneref or function(x) return x end
local UserInputService = cloneref(game:GetService("UserInputService"))
local Players = cloneref(game:GetService("Players"))

local THEME = {
    Accent = Color3.fromHex("#7c3aed"),
    AccentLight = Color3.fromHex("#a78bfa"),
    Background = Color3.fromHex("#0a0a12"),
    Panel = Color3.fromHex("#12121f"),
    Stroke = Color3.fromHex("#2e1065"),
    Text = Color3.fromHex("#ede9fe"),
    Muted = Color3.fromHex("#9ca3af"),
    ToggleOff = Color3.fromHex("#374151"),
    ToggleOn = Color3.fromHex("#7c3aed"),
}

local function getGuiParent(custom)
    if custom then return custom end
    if gethui then
        return cloneref(gethui())
    end
    if get_hidden_gui then
        return cloneref(get_hidden_gui())
    end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or THEME.Stroke
    s.Thickness = thickness or 1
    s.Transparency = 0.35
    s.Parent = parent
    return s
end

local function label(parent, props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamMedium
    l.TextColor3 = props.color or THEME.Text
    l.TextSize = props.size or 14
    l.TextXAlignment = props.align or Enum.TextAlignment.Left
    l.Text = props.text or ""
    l.Size = props.sizeDim or UDim2.new(1, 0, 0, 18)
    l.Position = props.pos or UDim2.new()
    l.Parent = parent
    return l
end

local notifyGui

function ElixirUI.Notify(opts)
    opts = opts or {}
    if not notifyGui or not notifyGui.Parent then
        notifyGui = Instance.new("ScreenGui")
        notifyGui.Name = "ElixirUINotify"
        notifyGui.ResetOnSpawn = false
        notifyGui.IgnoreGuiInset = true
        notifyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        notifyGui.DisplayOrder = 100
        notifyGui.Parent = getGuiParent()

        local holder = Instance.new("Frame")
        holder.Name = "Holder"
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.new(0, 280, 1, -20)
        holder.Position = UDim2.new(1, -300, 0, 10)
        holder.Parent = notifyGui

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 8)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.VerticalAlignment = Enum.VerticalAlignment.Top
        listLayout.Parent = holder
    end

    local holder = notifyGui:FindFirstChild("Holder")
    if not holder then return end

    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(1, 0, 0, 0)
    toast.AutomaticSize = Enum.AutomaticSize.Y
    toast.BackgroundColor3 = THEME.Panel
    toast.BorderSizePixel = 0
    toast.Parent = holder
    corner(toast, 8)
    stroke(toast)

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.Parent = toast

    local toastLayout = Instance.new("UIListLayout")
    toastLayout.Padding = UDim.new(0, 4)
    toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    toastLayout.Parent = toast

    label(toast, {
        text = opts.Title or "Elixir",
        size = 14,
        color = THEME.AccentLight,
        sizeDim = UDim2.new(1, 0, 0, 18),
    })

    if opts.Content and opts.Content ~= "" then
        local body = label(toast, {
            text = opts.Content,
            size = 12,
            color = THEME.Muted,
            sizeDim = UDim2.new(1, 0, 0, 0),
        })
        body.TextWrapped = true
        body.AutomaticSize = Enum.AutomaticSize.Y
    end

    task.delay(opts.Duration or 3, function()
        pcall(function() toast:Destroy() end)
    end)
end

local function snapStep(v, minV, maxV, step)
    local n = math.floor((v - minV) / step + 0.5)
    return math.clamp(minV + n * step, minV, maxV)
end

local function formatStep(value, step)
    if step >= 1 then
        return tostring(math.floor(value + 0.5))
    end
    local decimals = math.max(0, -math.floor(math.log10(step)))
    return string.format("%." .. decimals .. "f", value)
end

local function buildMiniSlider(parent, props)
    local track = Instance.new("TextButton")
    track.Size = props.size or UDim2.new(1, 0, 0, 6)
    track.Position = props.pos or UDim2.new()
    track.BackgroundColor3 = THEME.ToggleOff
    track.Text = ""
    track.AutoButtonColor = false
    track.ZIndex = props.z or 1
    track.Parent = parent
    corner(track, 999)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = props.color or THEME.Accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.ZIndex = props.z or 1
    fill.Parent = track
    corner(fill, 999)

    local dragging = false
    local minV, maxV, step = props.min or 0, props.max or 255, props.step or 1
    local value = props.default or minV

    local function apply(v)
        value = snapStep(v, minV, maxV, step)
        fill.Size = UDim2.new((value - minV) / math.max(maxV - minV, 0.001), 0, 1, 0)
        if props.onChange then props.onChange(value) end
    end

    local function updateFromMouse()
        local mouseX = UserInputService:GetMouseLocation().X
        local rel = math.clamp((mouseX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        apply(minV + (maxV - minV) * rel)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromMouse()
        end
    end)
    track.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromMouse()
        end
    end)

    apply(value)
end

local function buildColorpicker(frame, cfg)
    cfg = cfg or {}
    local channels = {
        r = math.floor((cfg.Default or Color3.new(1, 1, 1)).R * 255 + 0.5),
        g = math.floor((cfg.Default or Color3.new(1, 1, 1)).G * 255 + 0.5),
        b = math.floor((cfg.Default or Color3.new(1, 1, 1)).B * 255 + 0.5),
    }

    label(frame, {
        text = cfg.Title or "Color",
        sizeDim = UDim2.new(1, -52, 0, 18),
        pos = UDim2.new(0, 12, 0, 8),
    })

    local swatch = Instance.new("Frame")
    swatch.Size = UDim2.new(0, 32, 0, 22)
    swatch.Position = UDim2.new(1, -44, 0, 8)
    swatch.BorderSizePixel = 0
    swatch.Parent = frame
    corner(swatch, 6)
    stroke(swatch)

    local function applyColor()
        local c = Color3.fromRGB(channels.r, channels.g, channels.b)
        swatch.BackgroundColor3 = c
        if cfg.Callback then pcall(cfg.Callback, c) end
    end

    buildMiniSlider(frame, {
        pos = UDim2.new(0, 12, 0, 34),
        size = UDim2.new(1, -24, 0, 6),
        min = 0, max = 255, step = 1, default = channels.r,
        color = Color3.fromRGB(255, 80, 80),
        onChange = function(v) channels.r = v; applyColor() end,
    })
    buildMiniSlider(frame, {
        pos = UDim2.new(0, 12, 0, 50),
        size = UDim2.new(1, -24, 0, 6),
        min = 0, max = 255, step = 1, default = channels.g,
        color = Color3.fromRGB(80, 255, 80),
        onChange = function(v) channels.g = v; applyColor() end,
    })
    buildMiniSlider(frame, {
        pos = UDim2.new(0, 12, 0, 66),
        size = UDim2.new(1, -24, 0, 6),
        min = 0, max = 255, step = 1, default = channels.b,
        color = Color3.fromRGB(80, 120, 255),
        onChange = function(v) channels.b = v; applyColor() end,
    })

    applyColor()
end

local function makeDraggable(frame, handle)
    local dragging = false
    local startMousePos, startFramePos

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startMousePos = UserInputService:GetMouseLocation()
            startFramePos = frame.Position
        end
    end)

    local function stopDrag(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end

    handle.InputEnded:Connect(stopDrag)
    UserInputService.InputEnded:Connect(stopDrag)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local current = UserInputService:GetMouseLocation()
            local delta = current - startMousePos
            frame.Position = UDim2.new(
                startFramePos.X.Scale,
                startFramePos.X.Offset + delta.X,
                startFramePos.Y.Scale,
                startFramePos.Y.Offset + delta.Y
            )
        end
    end)
end

function ElixirUI.CreateWindow(opts)
    opts = opts or {}
    local guiParent = getGuiParent(opts.Parent)
    local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
    local visible = false

    local gui = Instance.new("ScreenGui")
    gui.Name = "ElixirUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = guiParent

    local openBtn = Instance.new("TextButton")
    openBtn.Name = "OpenButton"
    openBtn.Size = UDim2.new(0, 52, 0, 52)
    openBtn.Position = UDim2.new(0, 16, 0.5, -26)
    openBtn.BackgroundColor3 = THEME.Accent
    openBtn.Text = "E"
    openBtn.TextColor3 = Color3.new(1, 1, 1)
    openBtn.Font = Enum.Font.GothamBold
    openBtn.TextSize = 22
    openBtn.AutoButtonColor = false
    openBtn.Parent = gui
    corner(openBtn, 999)
    stroke(openBtn, THEME.AccentLight, 2)
    makeDraggable(openBtn, openBtn)

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = opts.Size or UDim2.fromOffset(520, 460)
    main.BackgroundColor3 = THEME.Background
    main.BorderSizePixel = 0
    main.Visible = false
    main.Parent = gui
    corner(main, 12)
    stroke(main, THEME.Stroke, 1.5)

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 46)
    header.BackgroundColor3 = THEME.Panel
    header.BorderSizePixel = 0
    header.Parent = main
    corner(header, 12)

    local headerFix = Instance.new("Frame")
    headerFix.Size = UDim2.new(1, 0, 0, 12)
    headerFix.Position = UDim2.new(0, 0, 1, -12)
    headerFix.BackgroundColor3 = THEME.Panel
    headerFix.BorderSizePixel = 0
    headerFix.Parent = header

    label(header, { text = opts.Title or "Elixir", size = 16, sizeDim = UDim2.new(1, -80, 1, 0), pos = UDim2.new(0, 14, 0, 0) })

    if opts.Tag then
        local tag = Instance.new("TextLabel")
        tag.Size = UDim2.new(0, 52, 0, 22)
        tag.Position = UDim2.new(1, -62, 0.5, -11)
        tag.BackgroundColor3 = THEME.Accent
        tag.Text = tostring(opts.Tag)
        tag.TextColor3 = Color3.new(1, 1, 1)
        tag.Font = Enum.Font.GothamBold
        tag.TextSize = 11
        tag.Parent = header
        corner(tag, 6)
    end

    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.BackgroundTransparency = 1
    tabBar.Position = UDim2.new(0, 10, 0, 52)
    tabBar.Size = UDim2.new(1, -20, 0, 34)
    tabBar.Parent = main

    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 6)
    tabLayout.Parent = tabBar

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    body.Position = UDim2.new(0, 0, 0, 92)
    body.Size = UDim2.new(1, 0, 1, -92)
    body.Parent = main

    local tabs = {}
    local tabButtons = {}
    local activeTab = nil

    local function setVisible(state)
        visible = state
        main.Visible = state
    end

    local function selectTab(tabObj)
        activeTab = tabObj
        for _, t in ipairs(tabs) do
            t.scroll.Visible = t == tabObj
            local btn = tabButtons[t]
            btn.BackgroundColor3 = (t == tabObj) and THEME.Accent or THEME.Panel
            btn.TextColor3 = (t == tabObj) and Color3.new(1, 1, 1) or THEME.Muted
        end
    end

    local window = {
        Gui = gui,
        Main = main,
        SetVisible = setVisible,
        Tab = function(_, info)
            info = info or {}
            local tabBtn = Instance.new("TextButton")
            tabBtn.AutoButtonColor = false
            tabBtn.Size = UDim2.new(0, 100, 1, 0)
            tabBtn.BackgroundColor3 = THEME.Panel
            tabBtn.Text = info.Title or "Tab"
            tabBtn.Font = Enum.Font.GothamSemibold
            tabBtn.TextSize = 13
            tabBtn.TextColor3 = THEME.Muted
            tabBtn.Parent = tabBar
            corner(tabBtn, 8)

            local scroll = Instance.new("ScrollingFrame")
            scroll.Name = info.Title or "Tab"
            scroll.BackgroundTransparency = 1
            scroll.BorderSizePixel = 0
            scroll.Size = UDim2.new(1, -20, 1, -10)
            scroll.Position = UDim2.new(0, 10, 0, 0)
            scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
            scroll.ScrollBarThickness = 4
            scroll.ScrollBarImageColor3 = THEME.Accent
            scroll.Visible = false
            scroll.Parent = body

            local content = Instance.new("Frame")
            content.Name = "Content"
            content.BackgroundTransparency = 1
            content.Size = UDim2.new(1, -8, 0, 0)
            content.AutomaticSize = Enum.AutomaticSize.Y
            content.Parent = scroll

            local contentLayout = Instance.new("UIListLayout")
            contentLayout.Padding = UDim.new(0, 8)
            contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
            contentLayout.Parent = content

            contentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                scroll.CanvasSize = UDim2.new(0, 0, 0, contentLayout.AbsoluteContentSize.Y + 8)
            end)

            local tabObj = { scroll = scroll, content = content, layout = contentLayout }
            table.insert(tabs, tabObj)
            tabButtons[tabObj] = tabBtn

            tabBtn.MouseButton1Click:Connect(function()
                selectTab(tabObj)
            end)

            if not activeTab then
                selectTab(tabObj)
            end

            local order = 0
            local function nextOrder()
                order += 1
                return order
            end

            return {
                Section = function(_, sec)
                    sec = sec or {}
                    local holder = Instance.new("Frame")
                    holder.BackgroundTransparency = 1
                    holder.Size = UDim2.new(1, 0, 0, 0)
                    holder.AutomaticSize = Enum.AutomaticSize.Y
                    holder.LayoutOrder = nextOrder()
                    holder.Parent = content

                    local secLayout = Instance.new("UIListLayout")
                    secLayout.Padding = UDim.new(0, 6)
                    secLayout.SortOrder = Enum.SortOrder.LayoutOrder
                    secLayout.Parent = holder

                    label(holder, {
                        text = sec.Title or "Section",
                        size = 13,
                        color = THEME.AccentLight,
                        sizeDim = UDim2.new(1, 0, 0, 16),
                        align = Enum.TextAlignment.Left,
                    })

                    local function row(height)
                        local f = Instance.new("Frame")
                        f.BackgroundColor3 = THEME.Panel
                        f.BorderSizePixel = 0
                        f.Size = UDim2.new(1, 0, 0, height or 44)
                        f.LayoutOrder = nextOrder()
                        f.Parent = holder
                        corner(f, 8)
                        return f
                    end

                    return {
                        Toggle = function(_, cfg)
                            cfg = cfg or {}
                            local value = cfg.Value == true
                            local frame = row(cfg.Desc and 56 or 44)

                            label(frame, {
                                text = cfg.Title or "Toggle",
                                sizeDim = UDim2.new(1, -70, 0, cfg.Desc and 18 or 44),
                                pos = UDim2.new(0, 12, 0, cfg.Desc and 8 or 0),
                            })
                            if cfg.Desc then
                                label(frame, {
                                    text = cfg.Desc,
                                    size = 12,
                                    color = THEME.Muted,
                                    sizeDim = UDim2.new(1, -70, 0, 14),
                                    pos = UDim2.new(0, 12, 0, 28),
                                })
                            end

                            local switch = Instance.new("TextButton")
                            switch.Size = UDim2.new(0, 44, 0, 24)
                            switch.Position = UDim2.new(1, -56, 0.5, -12)
                            switch.BackgroundColor3 = value and THEME.ToggleOn or THEME.ToggleOff
                            switch.Text = ""
                            switch.AutoButtonColor = false
                            switch.Parent = frame
                            corner(switch, 999)

                            local knob = Instance.new("Frame")
                            knob.Size = UDim2.new(0, 18, 0, 18)
                            knob.Position = value and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
                            knob.BackgroundColor3 = Color3.new(1, 1, 1)
                            knob.Parent = switch
                            corner(knob, 999)

                            local function setValue(v)
                                value = v == true
                                switch.BackgroundColor3 = value and THEME.ToggleOn or THEME.ToggleOff
                                knob.Position = value and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
                                if cfg.Callback then pcall(cfg.Callback, value) end
                            end

                            switch.MouseButton1Click:Connect(function()
                                setValue(not value)
                            end)
                        end,

                        Slider = function(_, cfg)
                            cfg = cfg or {}
                            local minV = cfg.Value and cfg.Value.Min or 0
                            local maxV = cfg.Value and cfg.Value.Max or 100
                            local step = cfg.Step or 1
                            local value = cfg.Value and cfg.Value.Default or minV

                            local frame = row(54)
                            local titleLbl = label(frame, {
                                text = (cfg.Title or "Slider") .. ": " .. tostring(value),
                                sizeDim = UDim2.new(1, -20, 0, 18),
                                pos = UDim2.new(0, 12, 0, 8),
                            })

                            local track = Instance.new("TextButton")
                            track.Size = UDim2.new(1, -24, 0, 8)
                            track.Position = UDim2.new(0, 12, 1, -18)
                            track.BackgroundColor3 = THEME.ToggleOff
                            track.Text = ""
                            track.AutoButtonColor = false
                            track.Parent = frame
                            corner(track, 999)

                            local fill = Instance.new("Frame")
                            fill.BackgroundColor3 = THEME.Accent
                            fill.BorderSizePixel = 0
                            fill.Size = UDim2.new(0, 0, 1, 0)
                            fill.Parent = track
                            corner(fill, 999)

                            local function applyValue(v)
                                value = snapStep(v, minV, maxV, step)
                                local alpha = (value - minV) / math.max(maxV - minV, 0.001)
                                fill.Size = UDim2.new(alpha, 0, 1, 0)
                                titleLbl.Text = (cfg.Title or "Slider") .. ": " .. formatStep(value, step)
                                if cfg.Callback then pcall(cfg.Callback, value) end
                            end

                            local dragging = false
                            local function updateFromMouse()
                                local mouseX = UserInputService:GetMouseLocation().X
                                local rel = math.clamp((mouseX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                                applyValue(minV + (maxV - minV) * rel)
                            end

                            track.InputBegan:Connect(function(input)
                                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                                    dragging = true
                                    updateFromMouse()
                                end
                            end)
                            track.InputEnded:Connect(function(input)
                                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                                    dragging = false
                                end
                            end)
                            UserInputService.InputChanged:Connect(function(input)
                                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                                    updateFromMouse()
                                end
                            end)

                            applyValue(value)
                        end,

                        Dropdown = function(_, cfg)
                            cfg = cfg or {}
                            local values = cfg.Values or {}
                            local value = cfg.Value or values[1]

                            local frame = row(44)
                            label(frame, {
                                text = cfg.Title or "Dropdown",
                                sizeDim = UDim2.new(0.5, 0, 1, 0),
                                pos = UDim2.new(0, 12, 0, 0),
                            })

                            local btn = Instance.new("TextButton")
                            btn.Size = UDim2.new(0, 140, 0, 28)
                            btn.Position = UDim2.new(1, -152, 0.5, -14)
                            btn.BackgroundColor3 = THEME.ToggleOff
                            btn.Text = tostring(value)
                            btn.TextColor3 = THEME.Text
                            btn.Font = Enum.Font.GothamMedium
                            btn.TextSize = 13
                            btn.AutoButtonColor = false
                            btn.Parent = frame
                            corner(btn, 6)

                            local open = false
                            local list

                            local function setValue(v)
                                value = v
                                btn.Text = tostring(v)
                                if list then list:Destroy(); list = nil end
                                open = false
                                if cfg.Callback then pcall(cfg.Callback, v) end
                            end

                            btn.MouseButton1Click:Connect(function()
                                if open and list then list:Destroy(); list = nil; open = false; return end
                                open = true
                                list = Instance.new("Frame")
                                list.Size = UDim2.new(0, 140, 0, #values * 28)
                                list.Position = UDim2.new(1, -152, 1, 4)
                                list.BackgroundColor3 = THEME.Panel
                                list.BorderSizePixel = 0
                                list.ZIndex = 20
                                list.Parent = frame
                                corner(list, 6)
                                stroke(list)

                                local ll = Instance.new("UIListLayout")
                                ll.Parent = list

                                for _, v in ipairs(values) do
                                    local opt = Instance.new("TextButton")
                                    opt.Size = UDim2.new(1, 0, 0, 28)
                                    opt.BackgroundTransparency = 1
                                    opt.Text = tostring(v)
                                    opt.TextColor3 = THEME.Text
                                    opt.Font = Enum.Font.GothamMedium
                                    opt.TextSize = 13
                                    opt.ZIndex = 21
                                    opt.Parent = list
                                    opt.MouseButton1Click:Connect(function()
                                        setValue(v)
                                    end)
                                end
                            end)
                        end,

                        Button = function(_, cfg)
                            cfg = cfg or {}
                            local btn = Instance.new("TextButton")
                            btn.Size = UDim2.new(1, 0, 0, 38)
                            btn.BackgroundColor3 = THEME.Accent
                            btn.Text = cfg.Title or "Button"
                            btn.TextColor3 = Color3.new(1, 1, 1)
                            btn.Font = Enum.Font.GothamSemibold
                            btn.TextSize = 14
                            btn.AutoButtonColor = false
                            btn.LayoutOrder = nextOrder()
                            btn.Parent = holder
                            corner(btn, 8)
                            btn.MouseButton1Click:Connect(function()
                                if cfg.Callback then pcall(cfg.Callback) end
                            end)
                        end,

                        Colorpicker = function(_, cfg)
                            local frame = row(88)
                            buildColorpicker(frame, cfg)
                        end,
                    }
                end,

                Colorpicker = function(_, cfg)
                    local frame = Instance.new("Frame")
                    frame.BackgroundColor3 = THEME.Panel
                    frame.BorderSizePixel = 0
                    frame.Size = UDim2.new(1, 0, 0, 88)
                    frame.LayoutOrder = nextOrder()
                    frame.Parent = content
                    corner(frame, 8)
                    buildColorpicker(frame, cfg)
                end,
            }
        end,
    }

    openBtn.MouseButton1Click:Connect(function()
        setVisible(not visible)
    end)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == toggleKey then
            setVisible(not visible)
        end
    end)

    makeDraggable(main, header)

    return window
end

return ElixirUI
