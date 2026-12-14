--[[
	Aurora UI — a clean, animated UI library for Roblox (Luau)
	Place as a ModuleScript named "Aurora", require it from a LocalScript.

	Window  : Aurora:CreateWindow{Title, Size, ToggleKey, Snow = true, SnowCount = 24}
	Tabs    : window:AddTab("Name")
	Layout  : container:AddSection("Title"), container:AddColumns(2)  -- both return containers
	Elements: AddLabel, AddLine, AddButton, AddToggle, AddSlider, AddTextbox, AddList
	Key gate: Aurora:CreateKeyGate{Title, Heading, Subtitle, Placeholder, MaxAttempts, LockoutSeconds, Validate, OnSuccess, OnLockout, OnGetKey, OnClose}
	          Validate(key) -> granted:boolean, message:string?  (may yield, e.g. a RemoteFunction call)
	          Real checks MUST run on the server; this is only the interface and a cosmetic attempt limiter.
	Popups  : Aurora:Notify{Title, Content, Duration, Type = "Info"|"Success"|"Warning"|"Error"}

	Every container (tab, section, column) has the same element methods.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Aurora = {}

local Theme = {
	Background = Color3.fromRGB(15, 34, 25), -- pine
	Panel = Color3.fromRGB(21, 48, 36),
	Element = Color3.fromRGB(29, 64, 49),
	Hover = Color3.fromRGB(39, 82, 63),
	Stroke = Color3.fromRGB(53, 107, 83),
	Text = Color3.fromRGB(246, 244, 238), -- snow
	SubText = Color3.fromRGB(163, 199, 179),
	Accent = Color3.fromRGB(240, 197, 84), -- gold
	Red = Color3.fromRGB(200, 40, 58), -- sweater red
	RedHover = Color3.fromRGB(220, 59, 77),
	Success = Color3.fromRGB(74, 222, 128),
	Warning = Color3.fromRGB(245, 158, 11),
	Error = Color3.fromRGB(239, 68, 68),
}
Aurora.Theme = Theme

---------------------------------------------------------------- helpers
local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then inst[k] = v end
	end
	for _, child in ipairs(children or {}) do child.Parent = inst end
	if props and props.Parent then inst.Parent = props.Parent end
	return inst
end

local function tween(inst, props, time, style, dir)
	local t = TweenService:Create(inst, TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function corner(r) return create("UICorner", { CornerRadius = UDim.new(0, r or 6) }) end
local function stroke(color, thickness)
	return create("UIStroke", { Color = color or Theme.Stroke, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function pad(n)
	local u = UDim.new(0, n)
	return create("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end
local function listLayout(gap)
	return create("UIListLayout", { Padding = UDim.new(0, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder })
end

local function makeLabel(parent, text, size, pos, textSize, color, font, align)
	return create("TextLabel", {
		Parent = parent, BackgroundTransparency = 1, Text = text, Size = size, Position = pos,
		TextSize = textSize or 13, TextColor3 = color or Theme.Text, Font = font or Enum.Font.Gotham,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

local function hoverable(btn, base, over)
	btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = over }) end)
	btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = base }) end)
end

-- Sweater-rib texture: static gradient frames, no assets, nothing animates or updates.
local RIB_ALPHA = (function()
	local pts = {}
	for k = 0, 18 do
		table.insert(pts, NumberSequenceKeypoint.new(k / 18, k % 2 == 0 and 0.82 or 1))
	end
	return NumberSequence.new(pts)
end)()

local function knit(parent)
	local inset = create("Frame", {
		Parent = parent, BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8),
	}, { corner(4), create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.8, Thickness = 1 }) }) -- stitched seam
	for i = 0, 5 do
		create("Frame", {
			Parent = inset, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			Position = UDim2.fromScale(i / 6, 0), Size = UDim2.fromScale(1 / 6, 1),
		}, { create("UIGradient", { Transparency = RIB_ALPHA }) })
	end
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

local function playerGui()
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

---------------------------------------------------------------- elements
local Elements = {}
Elements.__index = Elements

local function newContainer(frame, window)
	return setmetatable({ Frame = frame, Window = window }, Elements)
end

function Elements:AddLabel(text)
	local lbl = create("TextLabel", {
		Parent = self.Frame, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.Gotham, TextSize = 13, RichText = true,
		TextColor3 = Theme.SubText, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text or "",
	})
	return { Instance = lbl, Set = function(_, t) lbl.Text = t end }
end

function Elements:AddLine()
	return create("Frame", { Parent = self.Frame, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0 })
end

function Elements:AddSection(title)
	local card = create("Frame", {
		Parent = self.Frame, BackgroundColor3 = Theme.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, { corner(8), stroke(), pad(10), listLayout(8) })
	makeLabel(card, title or "", UDim2.new(1, 0, 0, 16), nil, 12, Theme.SubText, Enum.Font.GothamBold)
	return newContainer(card, self.Window)
end

function Elements:AddColumns(count)
	count = count or 2
	local row = create("Frame", {
		Parent = self.Frame, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, { create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local cols = {}
	for i = 1, count do
		local col = create("Frame", {
			Parent = row, LayoutOrder = i, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1 / count, -8 * (count - 1) / count, 0, 0),
		}, { listLayout(8) })
		cols[i] = newContainer(col, self.Window)
	end
	return table.unpack(cols)
end

function Elements:AddButton(opts)
	opts = type(opts) == "string" and { Text = opts } or opts or {}
	local callback = opts.Callback or function() end
	local btn = create("TextButton", {
		Parent = self.Frame, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Red, AutoButtonColor = false,
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Theme.Text, Text = opts.Text or "Button",
	}, { corner(6), stroke(Color3.fromRGB(143, 28, 42)) })
	if opts.Knit ~= false then knit(btn) end
	hoverable(btn, Theme.Red, Theme.RedHover)
	btn.MouseButton1Down:Connect(function() tween(btn, { BackgroundColor3 = Color3.fromRGB(140, 24, 40) }, 0.08) end)
	btn.MouseButton1Up:Connect(function() tween(btn, { BackgroundColor3 = Theme.RedHover }, 0.2) end)
	btn.Activated:Connect(function() task.spawn(callback) end)
	return { Instance = btn, SetText = function(_, t) btn.Text = t end }
end

function Elements:AddToggle(opts)
	opts = opts or {}
	local state = opts.Default == true
	local callback = opts.Callback or function() end

	local row = create("TextButton", {
		Parent = self.Frame, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Element, AutoButtonColor = false, Text = "",
	}, { corner(6), stroke() })
	hoverable(row, Theme.Element, Theme.Hover)
	makeLabel(row, opts.Text or "Toggle", UDim2.new(1, -66, 1, 0), UDim2.fromOffset(12, 0), 13, Theme.Text, Enum.Font.GothamMedium)

	local track = create("Frame", {
		Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(38, 20),
		BackgroundColor3 = Theme.Stroke,
	}, { corner(10) })
	local knob = create("Frame", {
		Parent = track, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, { corner(7) })

	local function render()
		tween(track, { BackgroundColor3 = state and Theme.Red or Theme.Stroke })
		tween(knob, { Position = state and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
	end
	local function set(_, value, silent)
		state = value == true
		render()
		if not silent then task.spawn(callback, state) end
	end
	row.Activated:Connect(function() set(nil, not state) end)
	render()
	return { Instance = row, Set = set, Get = function() return state end }
end

function Elements:AddSlider(opts)
	opts = opts or {}
	local min, max, inc = opts.Min or 0, opts.Max or 100, opts.Increment or 1
	local suffix = opts.Suffix or ""
	local callback = opts.Callback or function() end
	local value = min

	local frame = create("Frame", { Parent = self.Frame, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Theme.Element }, { corner(6), stroke() })
	makeLabel(frame, opts.Text or "Slider", UDim2.new(1, -90, 0, 16), UDim2.fromOffset(12, 7), 13, Theme.Text, Enum.Font.GothamMedium)
	local valueLabel = makeLabel(frame, "", UDim2.fromOffset(80, 16), UDim2.new(1, -12, 0, 7), 12, Theme.Accent, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
	valueLabel.AnchorPoint = Vector2.new(1, 0)

	local track = create("Frame", { Parent = frame, Position = UDim2.new(0, 12, 0, 34), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = Theme.Stroke }, { corner(3) })
	local fill = create("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent }, { corner(3) })
	create("Frame", {
		Parent = fill, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2,
	}, { corner(7), stroke(Theme.Accent, 2) })
	local hit = create("TextButton", { Parent = frame, BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 24) })

	local function set(_, v, silent)
		v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
		local changed = v ~= value
		value = v
		fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
		valueLabel.Text = string.format("%g", v) .. suffix
		if changed and not silent then task.spawn(callback, v) end
	end
	local function fromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		set(nil, min + (max - min) * a)
	end

	local dragging = false
	hit.InputBegan:Connect(function(i)
		if isPress(i) then dragging = true; fromX(i.Position.X) end
	end)
	local conns = self.Window._conns
	table.insert(conns, UserInputService.InputChanged:Connect(function(i)
		if dragging and isMove(i) then fromX(i.Position.X) end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(i)
		if isPress(i) then dragging = false end
	end))

	set(nil, opts.Default or min, true)
	return { Instance = frame, Set = set, Get = function() return value end }
end

function Elements:AddTextbox(opts)
	opts = type(opts) == "string" and { Text = opts } or opts or {}
	local callback = opts.Callback or function() end
	local frame = create("Frame", { Parent = self.Frame, Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Theme.Element }, { corner(6), stroke() })
	makeLabel(frame, opts.Text or "Textbox", UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 7), 13, Theme.Text, Enum.Font.GothamMedium)
	local boxStroke = stroke()
	local box = create("TextBox", {
		Parent = frame, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 26), BackgroundColor3 = Theme.Background,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.Text, PlaceholderText = opts.Placeholder or "Type here...",
		PlaceholderColor3 = Theme.SubText, Text = opts.Default or "", TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = opts.ClearOnFocus == true, TextTruncate = Enum.TextTruncate.AtEnd,
	}, { corner(5), boxStroke, create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
	box.Focused:Connect(function() tween(boxStroke, { Color = Theme.Accent }) end)
	box.FocusLost:Connect(function(enter)
		tween(boxStroke, { Color = Theme.Stroke })
		task.spawn(callback, box.Text, enter)
	end)
	if opts.Numeric then
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = box.Text:gsub("[^%d%.%-]", "")
			if clean ~= box.Text then box.Text = clean end
		end)
	end
	return { Instance = frame, Box = box, Get = function() return box.Text end, Set = function(_, t) box.Text = t end }
end

-- Scrollable list for inventory-style rows: name, subtext and a right-aligned value per row.
function Elements:AddList(opts)
	opts = opts or {}
	local holder = create("Frame", {
		Parent = self.Frame, Size = UDim2.new(1, 0, 0, opts.Height or 220), BackgroundColor3 = Theme.Panel,
	}, { corner(8), stroke() })

	local top = 0
	if opts.Title then
		makeLabel(holder, opts.Title, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 0), 12, Theme.SubText, Enum.Font.GothamBold)
		top = 28
	end
	local scroll = create("ScrollingFrame", {
		Parent = holder, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 1, -top), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Stroke,
	}, { listLayout(3), pad(6) })

	local list = { Instance = holder, Rows = {} }

	function list:AddRow(row)
		row = row or {}
		local frame = create("TextButton", {
			Parent = scroll, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Theme.Element, AutoButtonColor = false, Text = "",
		}, { corner(6) })
		hoverable(frame, Theme.Element, Theme.Hover)
		local name = makeLabel(frame, row.Text or "", UDim2.new(1, -100, 0, 16), UDim2.fromOffset(10, 5), 13, Theme.Text, Enum.Font.GothamMedium)
		local sub = makeLabel(frame, row.Sub or "", UDim2.new(1, -100, 0, 14), UDim2.fromOffset(10, 21), 11, Theme.SubText)
		local value = makeLabel(frame, row.Value or "", UDim2.fromOffset(80, 40), UDim2.new(1, -10, 0, 0), 13, Theme.Accent, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
		value.AnchorPoint = Vector2.new(1, 0)

		local obj = { Instance = frame }
		function obj:SetText(t) name.Text = t end
		function obj:SetSub(t) sub.Text = t end
		function obj:SetValue(t) value.Text = t end
		function obj:Remove()
			frame:Destroy()
			table.remove(list.Rows, table.find(list.Rows, obj))
		end
		if row.Callback then frame.Activated:Connect(function() task.spawn(row.Callback, obj) end) end
		table.insert(list.Rows, obj)
		obj._name = name
		return obj
	end

	function list:Clear()
		for i = #list.Rows, 1, -1 do list.Rows[i]:Remove() end
	end
	function list:Filter(query)
		query = string.lower(query or "")
		for _, r in ipairs(list.Rows) do
			r.Instance.Visible = query == "" or string.find(string.lower(r._name.Text), query, 1, true) ~= nil
		end
	end
	return list
end

---------------------------------------------------------------- window
function Aurora:CreateWindow(opts)
	opts = opts or {}
	local size = opts.Size or UDim2.fromOffset(600, 410)
	local window = { Tabs = {}, _conns = {} }

	local gui = create("ScreenGui", {
		Name = "AuroraUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100, Parent = playerGui(),
	})
	local main = create("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = Theme.Background,
	}, { corner(10), stroke() })
	local scale = create("UIScale", { Parent = main, Scale = 0.92 })
	tween(scale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back)
	window.Main, window.Gui = main, gui

	-- title bar
	local topbar = create("Frame", { Parent = main, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 })
	create("Frame", { Parent = topbar, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0 })
	create("Frame", { Parent = topbar, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Theme.Accent }, { corner(4) })
	makeLabel(topbar, opts.Title or "Aurora", UDim2.new(1, -120, 1, 0), UDim2.fromOffset(32, 0), 14, Theme.Text, Enum.Font.GothamBold)

	local function barButton(text, xOffset)
		local b = create("TextButton", {
			Parent = topbar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOffset, 0.5, 0), Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Theme.Background, AutoButtonColor = false, Text = text, Font = Enum.Font.GothamMedium, TextSize = 16, TextColor3 = Theme.SubText,
		}, { corner(6) })
		hoverable(b, Theme.Background, Theme.Hover)
		return b
	end
	local closeBtn, minBtn = barButton("×", -8), barButton("–", -40)

	-- body
	local body = create("Frame", { Parent = main, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), BackgroundTransparency = 1 })
	local sw = opts.Sidebar == false and 0 or 128
	local px = sw > 0 and sw + 1 or 0
	local sidebar = create("Frame", { Parent = body, Visible = sw > 0, Size = UDim2.new(0, sw, 1, 0), BackgroundTransparency = 1 }, { listLayout(4), pad(8) })
	create("Frame", { Parent = body, Visible = sw > 0, Position = UDim2.fromOffset(sw, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0 })
	local pages = create("Frame", { Parent = body, Position = UDim2.fromOffset(px, 0), Size = UDim2.new(1, -px, 1, 0), BackgroundTransparency = 1 })

	-- snow: fixed pool of flakes, ONE 30 FPS Heartbeat loop, paused while minimized/hidden
	local minimized = false
	if opts.Snow ~= false then
		local layer = create("Frame", { Parent = main, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, ClipsDescendants = true })
		local flakes = {}
		for i = 1, opts.SnowCount or 24 do
			local r = math.random(2, 4)
			flakes[i] = {
				x = math.random(), y = math.random(), speed = 0.04 + math.random() * 0.06,
				phase = math.random() * 6.28, sway = math.random(4, 12),
				frame = create("Frame", {
					Parent = layer, Size = UDim2.fromOffset(r, r), BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.3 + math.random() * 0.45, BorderSizePixel = 0,
				}, { corner(r) }),
			}
		end
		local acc, clock = 0, 0
		table.insert(window._conns, RunService.Heartbeat:Connect(function(dt)
			acc = math.min(acc + dt, 0.1)
			if acc < 1 / 30 or minimized or not gui.Enabled then return end
			clock += acc
			for _, f in ipairs(flakes) do
				f.y += f.speed * acc
				if f.y > 1.02 then f.y, f.x = -0.03, math.random() end
				f.frame.Position = UDim2.new(f.x, math.sin(clock * 1.2 + f.phase) * f.sway, f.y, 0)
			end
			acc = 0
		end))
	end

	-- dragging (title bar)
	local dragging, dragStart, startPos
	topbar.InputBegan:Connect(function(i)
		if isPress(i) then dragging, dragStart, startPos = true, i.Position, main.Position end
	end)
	table.insert(window._conns, UserInputService.InputChanged:Connect(function(i)
		if dragging and isMove(i) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	table.insert(window._conns, UserInputService.InputEnded:Connect(function(i)
		if isPress(i) then dragging = false end
	end))

	-- minimize / close / hotkey
	minBtn.Activated:Connect(function()
		minimized = not minimized
		if minimized then
			body.Visible = false
			tween(main, { Size = UDim2.new(size.X.Scale, size.X.Offset, 0, 42) }, 0.2)
		else
			tween(main, { Size = size }, 0.2)
			task.delay(0.2, function() if not minimized then body.Visible = true end end)
		end
	end)
	function window:SetVisible(v) gui.Enabled = v end
	function window:Toggle() gui.Enabled = not gui.Enabled end
	function window:Destroy()
		for _, c in ipairs(window._conns) do c:Disconnect() end
		gui:Destroy()
	end
	closeBtn.Activated:Connect(function()
		if opts.OnClose then opts.OnClose() else window:SetVisible(false) end
	end)
	if opts.ToggleKey then
		table.insert(window._conns, UserInputService.InputBegan:Connect(function(i, processed)
			if not processed and i.KeyCode == opts.ToggleKey then window:Toggle() end
		end))
	end

	-- tabs
	local function select(tab)
		for _, t in ipairs(window.Tabs) do
			local on = t == tab
			t._page.Visible = on
			t._bar.Visible = on
			tween(t._button, { BackgroundTransparency = on and 0 or 1, TextColor3 = on and Theme.Text or Theme.SubText })
		end
	end

	function window:AddTab(name)
		local button = create("TextButton", {
			Parent = sidebar, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Theme.Element, BackgroundTransparency = 1, AutoButtonColor = false,
			Text = name, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.SubText, TextXAlignment = Enum.TextXAlignment.Left,
		}, { corner(6), create("UIPadding", { PaddingLeft = UDim.new(0, 14) }) })
		local bar = create("Frame", {
			Parent = button, Visible = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -14, 0.5, 0),
			Size = UDim2.fromOffset(3, 16), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, { corner(2) })
		local page = create("ScrollingFrame", {
			Parent = pages, Visible = false, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Stroke,
		}, { listLayout(8), pad(12) })

		local tab = newContainer(page, window)
		tab._page, tab._button, tab._bar = page, button, bar
		function tab:Select() select(tab) end
		button.Activated:Connect(function() select(tab) end)
		table.insert(window.Tabs, tab)
		if #window.Tabs == 1 then select(tab) end
		return tab
	end

	return window
end

---------------------------------------------------------------- key gate
local function lockIcon(parent)
	local holder = create("Frame", { Parent = parent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52) })
	local icon = create("Frame", { Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 40), BackgroundTransparency = 1 })
	local shackle = create("UIStroke", { Color = Theme.Accent, Thickness = 3 })
	create("Frame", { Parent = icon, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(20, 22), BackgroundTransparency = 1 }, { corner(10), shackle })
	local body = create("Frame", { Parent = icon, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(34, 24), BackgroundColor3 = Theme.Accent }, { corner(6) })
	create("Frame", { Parent = body, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Theme.Background }, { corner(3) })
	return body, shackle
end

function Aurora:CreateKeyGate(opts)
	opts = opts or {}
	local validate = opts.Validate or function() return false, "No validator set." end
	local maxAttempts, lockoutSeconds = opts.MaxAttempts or 5, opts.LockoutSeconds or 30
	local attempts, busy, locked, closed = maxAttempts, false, false, false
	local gate = {}

	local window = Aurora:CreateWindow({
		Title = opts.Title or "Admin Access", Size = UDim2.fromOffset(380, 360), Sidebar = false,
		Snow = opts.Snow, SnowCount = opts.SnowCount,
		OnClose = function()
			gate:Destroy()
			if opts.OnClose then task.spawn(opts.OnClose) end
		end,
	})
	gate.Window = window

	local tab = window:AddTab("Gate")
	tab._page.ScrollingEnabled = false
	tab._page.ScrollBarThickness = 0

	local lockBody, shackle = lockIcon(tab.Frame)
	local center = Enum.TextXAlignment.Center
	makeLabel(tab.Frame, opts.Heading or "Enter your key", UDim2.new(1, 0, 0, 24), nil, 18, Theme.Text, Enum.Font.GothamBold, center)
	makeLabel(tab.Frame, opts.Subtitle or "This area is restricted to staff.", UDim2.new(1, 0, 0, 16), nil, 13, Theme.SubText, Enum.Font.Gotham, center)

	local submit
	local box = tab:AddTextbox({
		Text = "Access key", Placeholder = opts.Placeholder or "Paste your key",
		Callback = function(text, enter) if enter then submit(text) end end,
	})
	local status = makeLabel(tab.Frame, "", UDim2.new(1, 0, 0, 16), nil, 12, Theme.SubText, Enum.Font.GothamMedium, center)
	local unlock = tab:AddButton({ Text = "Unlock", Callback = function() submit(box:Get()) end })
	local attemptsLabel = makeLabel(tab.Frame, "", UDim2.new(1, 0, 0, 14), nil, 11, Theme.SubText, Enum.Font.Gotham, center)

	if opts.OnGetKey then
		local link = create("TextButton", {
			Parent = tab.Frame, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.Gotham,
			TextSize = 12, TextColor3 = Theme.SubText, RichText = true, Text = "<u>Need a key?</u>",
		})
		link.Activated:Connect(function() task.spawn(opts.OnGetKey) end)
	end

	local function setStatus(text, color)
		status.Text, status.TextColor3 = text, color or Theme.SubText
	end
	local function refreshAttempts()
		attemptsLabel.Text = string.format("Attempts left: %d", attempts)
	end
	local function setLocked(v)
		locked = v
		box.Box.TextEditable = not v
	end
	local function shake()
		task.spawn(function()
			local main, base = window.Main, window.Main.Position
			for _, dx in ipairs({ -10, 9, -6, 4, 0 }) do
				tween(main, { Position = UDim2.new(base.X.Scale, base.X.Offset + dx, base.Y.Scale, base.Y.Offset) }, 0.05, Enum.EasingStyle.Sine).Completed:Wait()
			end
		end)
	end

	function submit(key)
		if busy or locked or closed then return end
		key = (key:gsub("^%s*(.-)%s*$", "%1"))
		if key == "" then setStatus("Enter your key first.", Theme.Warning) return end

		busy = true
		unlock:SetText("Checking...")
		setStatus("Verifying...", Theme.SubText)
		local ran, granted, message = pcall(validate, key) -- Validate may yield (e.g. RemoteFunction:InvokeServer)
		busy = false
		if closed then return end
		unlock:SetText("Unlock")

		if not ran then
			setStatus("Couldn't verify right now. Try again.", Theme.Warning)
		elseif granted then
			setLocked(true)
			setStatus(message or "Access granted.", Theme.Success)
			tween(lockBody, { BackgroundColor3 = Theme.Success })
			tween(shackle, { Color = Theme.Success })
			Aurora:Notify({ Title = "Access granted", Content = "Welcome back.", Type = "Success", Duration = 3 })
			task.delay(0.7, function()
				if closed then return end
				tween(window.Main:FindFirstChildOfClass("UIScale"), { Scale = 0.9 }, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.wait(0.2)
				gate:Destroy()
				if opts.OnSuccess then task.spawn(opts.OnSuccess) end
			end)
		else
			attempts -= 1
			refreshAttempts()
			box:Set("")
			shake()
			if attempts <= 0 then
				setLocked(true)
				unlock:SetText("Locked")
				Aurora:Notify({ Title = "Locked out", Content = "Too many failed attempts.", Type = "Error" })
				if opts.OnLockout then task.spawn(opts.OnLockout) end
				task.spawn(function()
					for t = lockoutSeconds, 1, -1 do
						if closed then return end
						setStatus(string.format("Too many attempts. Try again in %ds.", t), Theme.Error)
						task.wait(1)
					end
					if closed then return end
					attempts = maxAttempts
					refreshAttempts()
					setLocked(false)
					unlock:SetText("Unlock")
					setStatus("You can try again.", Theme.SubText)
				end)
			else
				setStatus(message or "Invalid key.", Theme.Error)
				Aurora:Notify({ Title = "Invalid key", Content = attempts .. " attempt(s) left.", Type = "Error", Duration = 2.5 })
			end
		end
	end

	function gate:SetStatus(text, color) setStatus(text, color) end
	function gate:Destroy()
		if closed then return end
		closed = true
		window:Destroy()
	end

	refreshAttempts()
	return gate
end

---------------------------------------------------------------- notifications
local holder
function Aurora:Notify(opts)
	opts = opts or {}
	if not holder or not holder.Parent then
		local gui = create("ScreenGui", { Name = "AuroraNotifications", ResetOnSpawn = false, DisplayOrder = 200, Parent = playerGui() })
		holder = create("Frame", {
			Parent = gui, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 300, 1, -32),
		}, { create("UIListLayout", {
			Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}) })
	end

	local color = Theme[opts.Type or "Accent"] or Theme.Accent
	local duration = opts.Duration or 4
	local wrapper = create("Frame", { Parent = holder, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 68) })
	local card = create("TextButton", {
		Parent = wrapper, Text = "", AutoButtonColor = false, Position = UDim2.new(1, 340, 0, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Panel,
	}, { corner(8), stroke() })
	create("Frame", { Parent = card, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 3, 1, -20), BackgroundColor3 = color, BorderSizePixel = 0 }, { corner(2) })
	makeLabel(card, opts.Title or "Notification", UDim2.new(1, -32, 0, 18), UDim2.fromOffset(20, 8), 13, Theme.Text, Enum.Font.GothamBold)
	local content = makeLabel(card, opts.Content or "", UDim2.new(1, -32, 0, 30), UDim2.fromOffset(20, 27), 12, Theme.SubText)
	content.TextWrapped, content.TextYAlignment = true, Enum.TextYAlignment.Top
	local bar = create("Frame", { Parent = card, Position = UDim2.new(0, 10, 1, -5), Size = UDim2.new(1, -20, 0, 2), BackgroundColor3 = color, BorderSizePixel = 0 })

	tween(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.35, Enum.EasingStyle.Quint)
	tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)

	local closed = false
	local function close()
		if closed then return end
		closed = true
		tween(card, { Position = UDim2.new(1, 340, 0, 0) }, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.25, function()
			tween(wrapper, { Size = UDim2.new(1, 0, 0, 0) }, 0.15)
			task.delay(0.15, function() wrapper:Destroy() end)
		end)
	end
	card.Activated:Connect(close)
	task.delay(duration, close)
	return { Close = close }
end

return Aurora
