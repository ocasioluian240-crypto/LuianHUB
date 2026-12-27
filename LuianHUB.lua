--[[
	LuianHUB (new UI)  |  LocalScript
	Put in: StarterPlayer > StarterPlayerScripts (in your own place / Studio)
	PC:     RightShift toggles the menu
	Mobile: tap the round "LH" button to open/close the menu
	Tabs:   AIM | TRIGGER | CHARACTER | ESP | VISUAL | SETTINGS
	SETTINGS: Auto Respawn, Auto Loadout
	TRIGGER: Autoshoot clicks by itself when your crosshair is on a player or bot (delay slider 10-450 ms)
	AIM:    toggle Aimbot (it locks on by itself). The dropdown has:
	        FOV circle (optional: limits the lock to the circle), Visual Check, Team Check,
	        Aim spot (Head / Torso), circle size + color
	CHARACTER: WalkSpeed (10-300), Fly (10-100, on-screen up/down buttons), Noclip,
	        RAGEBOT tab - Ragebot (Void spam: sits in the void and randomly pops out next to the target) (teleports to a new random spot around the nearest player (not bots) every frame, always facing their head; turn it off to go back)
	ESP:    2D Box, Skeleton, Name, Distance (each with its own color wheel)
	The menu draws on top of the game's own interface (high DisplayOrder).
	ESP and aimbot work on players AND bots (any NPC model with a Humanoid) within MAX_DISTANCE studs (450).
	On start a small black loading card (LuianHUB logo + snow + progress bar) shows for LOAD_TIME seconds, then the menu opens.
	Set LOGO_ID (in the loading screen section) to your uploaded logo's Image ID.
]]

print("[LuianHUB] version GRAY-2 running")

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local LITE = UIS.TouchEnabled and not UIS.KeyboardEnabled -- phone / tablet: lighter animations
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

-- set to true to test the mobile button / fly buttons with a mouse in Studio
local SHOW_MOBILE_UI_ON_PC = false

local player = Players.LocalPlayer
local showMobileUI = UIS.TouchEnabled or SHOW_MOBILE_UI_ON_PC

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0) -- pitch black
local ROW = Color3.fromRGB(16, 16, 16)
local GRAY = Color3.fromRGB(120, 120, 120)
local INACTIVE = Color3.fromRGB(150, 150, 150)

local WIN_W, WIN_H = 700, 540
local SIDE_W = 160
local TAB_NAMES = { "AIM", "TRIGGER", "RAGEBOT", "CHARACTER", "ESP", "VISUAL", "MISC", "SETTINGS" }
local TAB_H, TAB_GAP = 28, 0
local TAB_W = (WIN_W - 28) / #TAB_NAMES

local visible = true
local loading = true -- true while the loading screen is up (menu can't be toggled yet)
local current = 1 -- selected tab
local snowOn, snowWait = true, (LITE and 0.4 or 0.12)

local MAX_DISTANCE = 450 -- ESP and aimbot ignore players farther than this (studs)

-- every saveable setting registers itself here: cfgItems[key] = { kind, get, set } (used by the Configs section)
local cfgItems = {}

---------------------------------------------------------------- helpers
local function tween(obj, t, props, style, dir)
	TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props):Play()
end
local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o end
local function stroke(o, tr)
	local s = Instance.new("UIStroke") s.Color = WHITE s.Transparency = tr or 0.75 s.Thickness = 1 s.Parent = o
	return s
end
local function label(parent, text, size, font, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Text = text l.TextSize = size l.Font = font or Enum.Font.GothamMedium
	l.TextColor3 = color or WHITE l.Parent = parent
	return l
end

-- shrinks the menu a bit on small phone screens so it always fits
local function fitScale()
	local vs = workspace.CurrentCamera.ViewportSize
	return math.min(1, (vs.Y * 0.9) / WIN_H, (vs.X * 0.95) / WIN_W)
end

---------------------------------------------------------------- gui
local gui = Instance.new("ScreenGui")
gui.Name = "LuianHUB" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true
gui.DisplayOrder = 999        -- draws above the game's own interface
gui.OnTopOfCoreBlur = true    -- stays visible even when Roblox blurs the screen (menus)
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("CanvasGroup")
main.AnchorPoint = Vector2.new(0.5, 0.5) main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(WIN_W, WIN_H) main.BackgroundColor3 = BLACK
main.GroupTransparency = 1 main.Parent = gui
corner(main, 7) stroke(main, 0.75)
local scale = Instance.new("UIScale") scale.Scale = 0.8 scale.Parent = main

do -- background image scope
-- background image (the anime LuianHUB art, faded so the menu stays readable)
-- >>> PASTE THE BACKGROUND IMAGE'S IMAGE ID HERE (upload it to Roblox first) <<<
local BG_IMAGE = "rbxassetid://109810105642825"
local BG_FADE = 0.5 -- 0 = fully visible, 1 = invisible
local bgImage = Instance.new("ImageLabel")
bgImage.Name = "Background"
bgImage.AnchorPoint = Vector2.new(0.5, 0.5) bgImage.Position = UDim2.fromScale(0.5, 0.5)
bgImage.Size = UDim2.fromScale(1, 1) bgImage.BackgroundTransparency = 1
bgImage.Image = BG_IMAGE bgImage.ScaleType = Enum.ScaleType.Crop bgImage.Visible = (BG_IMAGE ~= "rbxassetid://0")
bgImage.ImageTransparency = BG_FADE bgImage.ZIndex = 1 bgImage.Parent = main

-- reports in the Output window (View > Output in Studio, or F9 in game) whether the background loaded
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({ bgImage }, function(id, status)
		if status == Enum.AssetFetchStatus.Success then
			print("[LuianHUB] background loaded OK:", id)
		else
			warn("[LuianHUB] background FAILED to load (" .. tostring(status) .. "): " .. tostring(id)
				.. " -- usually a Decal ID instead of an Image ID, or the image is still in moderation")
		end
	end)
end)
end -- end of background scope

-- snowfall layer (behind everything in the window)
local snow = Instance.new("Frame")
snow.Size = UDim2.fromScale(1, 1) snow.BackgroundTransparency = 1 snow.ZIndex = 1 snow.Parent = main

-- drag handle (top strip of the window)
local dragBar = Instance.new("Frame")
dragBar.Size = UDim2.new(1, 0, 0, 34) dragBar.BackgroundTransparency = 1 dragBar.ZIndex = 2 dragBar.Parent = main

do -- title bar scope
local divider = Instance.new("Frame") -- line under the tab strip
divider.Position = UDim2.fromOffset(14, 66) divider.Size = UDim2.new(1, -28, 0, 1)
divider.BackgroundColor3 = WHITE divider.BackgroundTransparency = 0.82 divider.BorderSizePixel = 0
divider.ZIndex = 2 divider.Parent = main

local title = label(main, "LuianHUB", 17, Enum.Font.GothamBlack)
title.Position = UDim2.fromOffset(14, 7) title.Size = UDim2.fromOffset(96, 24)
title.TextXAlignment = Enum.TextXAlignment.Left title.ZIndex = 4
local titleGrad = Instance.new("UIGradient")
titleGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, WHITE),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 90, 90)),
})
titleGrad.Offset = Vector2.new(-1, 0)
titleGrad.Parent = title
if not LITE then TweenService:Create(titleGrad,
	TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Offset = Vector2.new(1, 0) }):Play() end

local hint = label(main, showMobileUI and "Tap LH to hide" or "RightShift to hide", 11, Enum.Font.Gotham, GRAY)
hint.Position = UDim2.new(0, 14, 1, -24) hint.Size = UDim2.fromOffset(200, 18)
hint.TextXAlignment = Enum.TextXAlignment.Left hint.ZIndex = 4
end -- end of sidebar header scope

-- live stats (bottom of the sidebar)
do
local statsPanel = Instance.new("Frame")
statsPanel.AnchorPoint = Vector2.new(1, 1) statsPanel.Position = UDim2.new(1, -14, 1, -6) statsPanel.Size = UDim2.fromOffset(380, 18)
statsPanel.BackgroundColor3 = ROW statsPanel.BackgroundTransparency = 1 statsPanel.ZIndex = 3 statsPanel.Parent = main
corner(statsPanel, 8)
local statLabels = {}
for i, name in ipairs({ "FPS", "PING", "PLAYERS", "ACTIVE" }) do
	local x = (i - 1) * 95
	local k = label(statsPanel, name, 10, Enum.Font.GothamBold, GRAY)
	k.Position = UDim2.fromOffset(x, 0) k.Size = UDim2.fromOffset(38, 18) k.TextXAlignment = Enum.TextXAlignment.Left k.ZIndex = 4
	local v = label(statsPanel, "-", 12, Enum.Font.GothamBold)
	v.Position = UDim2.fromOffset(x + 38, 0) v.Size = UDim2.fromOffset(54, 18)
	v.TextXAlignment = Enum.TextXAlignment.Left v.ZIndex = 4
	statLabels[name] = v
end
local fpsSmooth = 60
RunService.RenderStepped:Connect(function(dt)
	fpsSmooth += (1 / math.max(dt, 0.001) - fpsSmooth) * 0.05
end)
task.spawn(function()
	while main.Parent do
		if visible then
			statLabels.FPS.Text = tostring(math.floor(fpsSmooth + 0.5))
			local ok, ping = pcall(function() return player:GetNetworkPing() end)
			statLabels.PING.Text = ok and (math.floor(ping * 1000 + 0.5) .. " ms") or "-"
			statLabels.PLAYERS.Text = tostring(#Players:GetPlayers())
			local n = 0
			for _, item in pairs(cfgItems) do
				if item.kind == "bool" and item.get() then n += 1 end
			end
			statLabels.ACTIVE.Text = tostring(n)
		end
		task.wait(0.5)
	end
end)
end -- end of stats scope

-- slowly rotating light along the window border
do
	local ms = main:FindFirstChildOfClass("UIStroke")
	if ms then
		ms.Transparency = 0.45
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(50, 50, 50)),
			ColorSequenceKeypoint.new(1, WHITE),
		})
		g.Parent = ms
		if not LITE then TweenService:Create(g, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play() end
	end
end


-- tabs (a row of text tabs under the title, the selected one is white with a sliding underline)
local tabsFrame = Instance.new("Frame")
tabsFrame.Position = UDim2.fromOffset(14, 36) tabsFrame.Size = UDim2.fromOffset(WIN_W - 28, TAB_H)
tabsFrame.BackgroundTransparency = 1 tabsFrame.ZIndex = 3 tabsFrame.Parent = main

local indicator = Instance.new("Frame")
indicator.Size = UDim2.fromOffset(TAB_W, 2) indicator.Position = UDim2.fromOffset(0, TAB_H - 2)
indicator.BackgroundColor3 = WHITE indicator.BorderSizePixel = 0 indicator.ZIndex = 4 indicator.Parent = tabsFrame

local tabs, tabPads = {}, {}
for i, name in ipairs(TAB_NAMES) do
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset((i - 1) * TAB_W, 0) b.Size = UDim2.fromOffset(TAB_W, TAB_H - 2)
	b.BackgroundTransparency = 1 b.AutoButtonColor = false b.Text = name
	b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = (i == 1) and WHITE or INACTIVE
	b.TextXAlignment = Enum.TextXAlignment.Center b.ZIndex = 3 b.Parent = tabsFrame
	local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 0) pad.Parent = b
	tabs[i], tabPads[i] = b, pad
end

-- a small dot on a tab shows that something on that tab is switched on
do
	local tabDots = {}
	for i, b in ipairs(tabs) do
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(1, 0.5) d.Position = UDim2.new(1, -8, 0.5, 0) d.Size = UDim2.fromOffset(6, 6)
		d.BackgroundColor3 = WHITE d.BackgroundTransparency = 1 d.BorderSizePixel = 0 d.ZIndex = 4 d.Parent = b
		corner(d, 3)
		tabDots[i] = d
	end
	task.spawn(function()
		while gui.Parent do
			if visible then
				local act = {}
				for _, item in pairs(cfgItems) do
					if item.kind == "bool" and item.page and item.get() then act[item.page] = true end
				end
				for i, d in ipairs(tabDots) do
	local want = act[i] and 0 or 1
	if d:GetAttribute("st") ~= want then
		d:SetAttribute("st", want)
		d.BackgroundColor3 = WHITE
		tween(d, 0.25, { BackgroundTransparency = want })
	end
end
			end
			task.wait(0.4)
		end
	end)
end

-- pages area
local pagesFrame = Instance.new("Frame")
pagesFrame.Position = UDim2.fromOffset(14, 76)
pagesFrame.Size = UDim2.fromOffset(WIN_W - 28, WIN_H - 76 - 30)
pagesFrame.BackgroundTransparency = 1 pagesFrame.ZIndex = 2 pagesFrame.Parent = main

local uiPageIndex = 0 -- index of the page being built (lets toggles remember which tab they belong to)
local pages = {}
local pageScrollers = {}
local function makePage(name)
	local page = Instance.new("CanvasGroup")
	page.Size = UDim2.fromScale(1, 1) page.BackgroundTransparency = 1 page.ZIndex = 2
	page.Visible = false page.GroupTransparency = 1 page.Parent = pagesFrame
	local rowsFrame = Instance.new("ScrollingFrame")
	rowsFrame.Position = UDim2.fromOffset(0, 0) rowsFrame.Size = UDim2.fromScale(1, 1)
	rowsFrame.BackgroundTransparency = 1 rowsFrame.BorderSizePixel = 0
	rowsFrame.ScrollBarThickness = 3 rowsFrame.ScrollBarImageColor3 = GRAY rowsFrame.ScrollBarImageTransparency = 0.3
	rowsFrame.CanvasSize = UDim2.new() rowsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rowsFrame.ScrollingDirection = Enum.ScrollingDirection.Y rowsFrame.Parent = page
	local pad = Instance.new("UIPadding") pad.PaddingRight = UDim.new(0, 8) pad.PaddingBottom = UDim.new(0, 8) pad.Parent = rowsFrame
	local l = Instance.new("UIListLayout") l.Padding = UDim.new(0, 8) l.SortOrder = Enum.SortOrder.LayoutOrder l.Parent = rowsFrame

	-- two columns: everything added to the page is moved into the shorter column. A section heading starts a new
	-- group, and the rows after it stay in the same column until the next heading.
	local cols = Instance.new("Frame")
	cols.Name = "Cols" cols.Size = UDim2.new(1, 0, 0, 0) cols.AutomaticSize = Enum.AutomaticSize.Y
	cols.BackgroundTransparency = 1 cols.Parent = rowsFrame
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal cl.Padding = UDim.new(0, 10)
	cl.SortOrder = Enum.SortOrder.LayoutOrder cl.VerticalAlignment = Enum.VerticalAlignment.Top cl.Parent = cols
	local function makeCol(n)
		local c = Instance.new("Frame")
		c.LayoutOrder = n c.Size = UDim2.new(0.5, -5, 0, 0) c.AutomaticSize = Enum.AutomaticSize.Y
		c.BackgroundTransparency = 1 c.Parent = cols
		local ll = Instance.new("UIListLayout") ll.Padding = UDim.new(0, 6) ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = c
		return c
	end
	local colA, colB = makeCol(1), makeCol(2)
	local hA, hB, cur, grouped, order = 0, 0, nil, false, 0
	rowsFrame.ChildAdded:Connect(function(c)
		if c == cols or not c:IsA("GuiObject") then return end
		order += 1
		local isSection = c:GetAttribute("LHSection") == true
		if isSection then grouped = true end
		local pick
		if isSection or not grouped or not cur then
			pick = (hA <= hB) and colA or colB
			if isSection then cur = pick end
		else
			pick = cur
		end
		local h = c.Size.Y.Offset + 6
		if pick == colA then hA += h else hB += h end
		c.LayoutOrder = order
		c.Parent = pick
	end)

	table.insert(pages, page)
	uiPageIndex = #pages
	table.insert(pageScrollers, rowsFrame)
	return rowsFrame
end

---------------------------------------------------------------- toasts (small pop-ups when you switch a feature on or off)
local toastMuted = false -- true while a config is being loaded so it doesn't spam pop-ups
local toast
do
local toastHolder = Instance.new("Frame")
toastHolder.AnchorPoint = Vector2.new(1, 1) toastHolder.Position = UDim2.new(1, -16, 1, -16)
toastHolder.Size = UDim2.fromOffset(300, 240) toastHolder.BackgroundTransparency = 1 toastHolder.ZIndex = 20 toastHolder.Parent = gui
do
	local l = Instance.new("UIListLayout")
	l.VerticalAlignment = Enum.VerticalAlignment.Bottom l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.Padding = UDim.new(0, 6) l.SortOrder = Enum.SortOrder.LayoutOrder l.Parent = toastHolder
end
local toastCount = 0
toast = function(text, on)
	if toastMuted or loading then return end
	toastCount += 1
	local t = Instance.new("CanvasGroup")
	t.LayoutOrder = toastCount t.Size = UDim2.fromOffset(290, 34) t.BackgroundColor3 = BLACK
	t.GroupTransparency = 1 t.ZIndex = 20 t.Parent = toastHolder
	corner(t, 8) stroke(t, 0.6)
	local sc = Instance.new("UIScale") sc.Scale = 0.85 sc.Parent = t
	local dot = Instance.new("Frame")
	dot.Position = UDim2.fromOffset(12, 11) dot.Size = UDim2.fromOffset(10, 10) dot.BorderSizePixel = 0
	dot.BackgroundColor3 = on and WHITE or Color3.fromRGB(70, 70, 70) dot.Parent = t
	corner(dot, 5)
	local l = label(t, text, 12, Enum.Font.GothamMedium)
	l.Position = UDim2.fromOffset(32, 0) l.Size = UDim2.new(1, -40, 1, 0)
	l.TextXAlignment = Enum.TextXAlignment.Left l.TextTruncate = Enum.TextTruncate.AtEnd
	local pb = Instance.new("Frame")
		pb.AnchorPoint = Vector2.new(0, 1) pb.Position = UDim2.new(0, 0, 1, 0) pb.Size = UDim2.new(1, 0, 0, 2)
		pb.BackgroundColor3 = on and WHITE or Color3.fromRGB(70, 70, 70) pb.BorderSizePixel = 0 pb.Parent = t
		tween(pb, 2, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
		tween(t, 0.3, { GroupTransparency = 0 })
		tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	-- keep at most 4 on screen
	local kids = {}
	for _, c in ipairs(toastHolder:GetChildren()) do if c:IsA("CanvasGroup") then table.insert(kids, c) end end
	if #kids > 4 then kids[1]:Destroy() end
	task.delay(2, function()
		if not t.Parent then return end
		tween(t, 0.35, { GroupTransparency = 1 })
		tween(sc, 0.35, { Scale = 0.9 })
		task.wait(0.4)
		t:Destroy()
	end)
end
end -- end of toast scope

---------------------------------------------------------------- components
-- group title: white text with a line that fades out to the right
local function addSection(parent, text)
	local f = Instance.new("Frame")
	f:SetAttribute("LHSection", true)
	f.Size = UDim2.new(1, 0, 0, 26) f.BackgroundTransparency = 1 f.Parent = parent
	local t = label(f, text, 13, Enum.Font.GothamBold)
	t.Position = UDim2.fromOffset(2, 2) t.Size = UDim2.new(1, -2, 0, 18) t.TextXAlignment = Enum.TextXAlignment.Left
	local ln = Instance.new("Frame")
	ln.Position = UDim2.fromOffset(0, 23) ln.Size = UDim2.new(1, 0, 0, 1) ln.BackgroundColor3 = WHITE ln.BorderSizePixel = 0 ln.Parent = f
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = ln
	return f
end

-- asGroup = true makes the row a CanvasGroup so things inside it get clipped (used for dropdowns)
local function newRow(parent, name, height, asGroup)
	local row = Instance.new(asGroup and "CanvasGroup" or "Frame")
	row.Size = UDim2.new(1, 0, 0, height) row.BackgroundColor3 = ROW row.BackgroundTransparency = 0.45
	row.Parent = parent corner(row, 5)
	local rowStroke = stroke(row, 0.88)
	row.MouseEnter:Connect(function()
		tween(row, 0.2, { BackgroundTransparency = 0.3 })
		tween(rowStroke, 0.2, { Transparency = 0.6 })
	end)
	row.MouseLeave:Connect(function()
		tween(row, 0.25, { BackgroundTransparency = 0.45 })
		tween(rowStroke, 0.25, { Transparency = 0.88 })
	end)
	local t = label(row, name, 13) t.Position = UDim2.fromOffset(12, 10) t.Size = UDim2.fromOffset(160, 20)
	t.TextXAlignment = Enum.TextXAlignment.Left
	return row
end

local function addToggle(row, callback, default, key)
	local rl = row:FindFirstChildOfClass("TextLabel")
	local bx = 12
	if rl and rl.Text ~= "" then
		bx = rl.Position.X.Offset
		rl.Position = UDim2.fromOffset(bx + 24, rl.Position.Y.Offset) -- text moves to the right of the checkbox
	end
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.fromOffset(bx, 12) btn.Size = UDim2.fromOffset(16, 16)
	btn.BackgroundColor3 = Color3.fromRGB(34, 34, 34) btn.Text = "" btn.AutoButtonColor = false btn.Parent = row
	corner(btn, 8)
	local btnStroke = stroke(btn, 0.55)
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5) dot.Position = UDim2.fromScale(0.5, 0.5) dot.Size = UDim2.fromOffset(0, 0)
	dot.BackgroundColor3 = BLACK dot.BorderSizePixel = 0 dot.Parent = btn
	corner(dot, 4)
	local on = default or false
	if on then
		btn.BackgroundColor3 = WHITE dot.Size = UDim2.fromOffset(8, 8) btnStroke.Transparency = 0.2
	end
	local function set(v)
		if v == on then return end
		on = v
		tween(btn, 0.2, { BackgroundColor3 = on and WHITE or Color3.fromRGB(34, 34, 34) })
		tween(dot, 0.25, { Size = on and UDim2.fromOffset(8, 8) or UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		tween(btnStroke, 0.2, { Transparency = on and 0.2 or 0.55 })
		callback(on)
		if rl and rl.Text ~= "" then toast(rl.Text .. (on and " on" or " off"), on) end
	end
	btn.MouseButton1Down:Connect(function() tween(btn, 0.08, { Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset(bx + 1.5, 13.5) }) end)
	local function unpress() tween(btn, 0.25, { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(bx, 12) }, Enum.EasingStyle.Back) end
	btn.MouseButton1Up:Connect(unpress)
	btn.MouseLeave:Connect(unpress)
	btn.MouseButton1Click:Connect(function() set(not on) end)
	-- clicking the label toggles it too
	local hitLbl = Instance.new("TextButton")
	hitLbl.BackgroundTransparency = 1 hitLbl.Text = "" hitLbl.Position = UDim2.fromOffset(bx + 20, 4) hitLbl.Size = UDim2.fromOffset(150, 28)
	hitLbl.Parent = row
	hitLbl.Activated:Connect(function() set(not on) end)
	local handle = { kind = "bool", page = uiPageIndex, get = function() return on end, set = set }
	if key then cfgItems[key] = handle end
	return handle
end

local activeDrag -- slider drag (gets the mouse X)
local wheelDrag  -- color wheel drag (gets the input position)
local lastDragState = false
RunService.Heartbeat:Connect(function()
	local dragging = (activeDrag ~= nil) or (wheelDrag ~= nil)
	if dragging == lastDragState then return end
	lastDragState = dragging
	for _, sf in ipairs(pageScrollers) do sf.ScrollingEnabled = not dragging end
end)
local function addSlider(row, min, max, default, callback, noToggle, key)
	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 12, 0, 36) bar.Size = UDim2.new(1, -24, 0, 16)
	bar.BackgroundColor3 = Color3.fromRGB(38, 38, 38) bar.ClipsDescendants = true bar.Parent = row corner(bar, 4)
	local fill = Instance.new("Frame") fill.BackgroundColor3 = Color3.fromRGB(215, 215, 215) fill.BorderSizePixel = 0
	fill.ZIndex = 2 fill.Parent = bar corner(fill, 4)
	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5) knob.Size = UDim2.fromOffset(3, 16) knob.BackgroundColor3 = WHITE
	knob.BorderSizePixel = 0 knob.ZIndex = 3 knob.Parent = bar
	local val = label(bar, tostring(default), 12, Enum.Font.GothamBold, WHITE)
	val.Size = UDim2.fromScale(1, 1) val.TextXAlignment = Enum.TextXAlignment.Center val.ZIndex = 4
	val.TextStrokeTransparency = 0.4 val.TextStrokeColor3 = BLACK

	local value = default
	local function setRel(rel, animate)
		rel = math.clamp(rel, 0, 1)
		local v = math.floor(min + (max - min) * rel + 0.5)
		local p = { Size = UDim2.new(rel, 0, 1, 0) }
		if animate then
			tween(fill, 0.08, p) tween(knob, 0.08, { Position = UDim2.new(rel, 0, 0.5, 0) })
		else
			fill.Size = p.Size knob.Position = UDim2.new(rel, 0, 0.5, 0)
		end
		value = v val.Text = v .. "/" .. max callback(v)
	end
	setRel((default - min) / (max - min))

	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1 hit.Text = "" hit.Position = UDim2.new(0, 0, 0, 34) hit.Size = UDim2.new(1, 0, 0, 26) hit.Parent = row
	local function fromX(x) setRel((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, true) end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			tabs.pointer = i
			activeDrag = fromX fromX(i.Position.X)
				tween(knob, 0.15, { Size = UDim2.fromOffset(5, 16) })
				tween(val, 0.15, { TextSize = 14 })
				task.spawn(function()
					while activeDrag == fromX do task.wait() end
					tween(knob, 0.25, { Size = UDim2.fromOffset(3, 16) })
					tween(val, 0.25, { TextSize = 12 })
				end)
		end
	end)
	local handle = {
		kind = "number",
		get = function() return value end,
		set = function(v) setRel((v - min) / (max - min), true) end,
	}
	if key then cfgItems[key] = handle end
	return handle
end

-- swatch + dropdown color wheel for a row (row must be a CanvasGroup: newRow(..., true))
local ESP_CLOSED, ESP_OPEN = 40, 124
local pickers = {}

local function addColorDropdown(row, default, callback, key)
	local hue, sat, val = default:ToHSV()
	local isOpen = false
	local WHEEL, SEGMENTS = 64, 60
	local rad = WHEEL / 2

	local sw = Instance.new("TextButton")
	sw.AnchorPoint = Vector2.new(1, 0) sw.Position = UDim2.new(1, -12, 0, 10) sw.Size = UDim2.fromOffset(20, 20)
	sw.BackgroundColor3 = default sw.Text = "" sw.AutoButtonColor = false sw.Parent = row
	corner(sw, 6) stroke(sw, 0.4)

	local panel = Instance.new("CanvasGroup")
	panel.Position = UDim2.fromOffset(0, 44) panel.Size = UDim2.new(1, 0, 0, 80)
	panel.BackgroundTransparency = 1 panel.GroupTransparency = 1 panel.Parent = row

	local wheelHolder = Instance.new("Frame")
	wheelHolder.Position = UDim2.fromOffset(20, 4) wheelHolder.Size = UDim2.fromOffset(WHEEL, WHEEL)
	wheelHolder.BackgroundTransparency = 1 wheelHolder.Parent = panel
	local wheelGroup = Instance.new("CanvasGroup")
	wheelGroup.Size = UDim2.fromScale(1, 1) wheelGroup.BackgroundTransparency = 1 wheelGroup.Parent = wheelHolder
	corner(wheelGroup, rad)

	for i = 0, SEGMENTS - 1 do
		local ang = (i + 0.5) / SEGMENTS * 360
		local a = math.rad(ang)
		local w = Instance.new("Frame")
		w.AnchorPoint = Vector2.new(0.5, 0.5)
		w.Position = UDim2.fromOffset(rad + math.cos(a) * rad / 2, rad + math.sin(a) * rad / 2)
		w.Size = UDim2.fromOffset(rad + 2, math.ceil(2 * math.pi * rad / SEGMENTS) + 2)
		w.Rotation = ang w.BorderSizePixel = 0 w.BackgroundColor3 = WHITE w.Parent = wheelGroup
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(WHITE, Color3.fromHSV(ang / 360, 1, 1))
		g.Parent = w
	end
	local dimmer = Instance.new("Frame")
	dimmer.Size = UDim2.fromScale(1, 1) dimmer.BackgroundColor3 = BLACK dimmer.BackgroundTransparency = 1
	dimmer.BorderSizePixel = 0 dimmer.ZIndex = 2 dimmer.Parent = wheelGroup

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5) knob.Size = UDim2.fromOffset(10, 10)
	knob.BackgroundColor3 = WHITE knob.ZIndex = 3 knob.Parent = wheelHolder
	corner(knob, 5) stroke(knob, 0).Color = BLACK
	local function placeKnob()
		local a = hue * 2 * math.pi
		knob.Position = UDim2.fromScale(0.5 + math.cos(a) * sat / 2, 0.5 + math.sin(a) * sat / 2)
	end
	placeKnob()

	local hexLbl = label(panel, "#FFFFFF", 12, Enum.Font.Code, GRAY)
	hexLbl.Position = UDim2.fromOffset(112, 58) hexLbl.Size = UDim2.fromOffset(100, 16)
	hexLbl.TextXAlignment = Enum.TextXAlignment.Left

	local function applyColor()
		local c = Color3.fromHSV(hue, sat, val)
		sw.BackgroundColor3 = c
		hexLbl.Text = "#" .. string.upper(c:ToHex())
		dimmer.BackgroundTransparency = val
		callback(c)
	end

	local brightRow = Instance.new("Frame")
	brightRow.Position = UDim2.fromOffset(100, 0) brightRow.Size = UDim2.new(1, -100, 0, 62)
	brightRow.BackgroundTransparency = 1 brightRow.Parent = panel
	local brightLbl = label(brightRow, "Brightness", 12, Enum.Font.Gotham, GRAY)
	brightLbl.Position = UDim2.fromOffset(12, 10) brightLbl.Size = UDim2.fromOffset(100, 20)
	brightLbl.TextXAlignment = Enum.TextXAlignment.Left
	local brightSlider = addSlider(brightRow, 0, 100, math.floor(val * 100 + 0.5), function(v) val = v / 100 applyColor() end, true)

	local function pickWheel(pos)
		local inset = GuiService:GetGuiInset()
		local center = wheelHolder.AbsolutePosition + wheelHolder.AbsoluteSize / 2
		local radius = wheelHolder.AbsoluteSize.X / 2
		local dx, dy = pos.X - center.X, pos.Y + inset.Y - center.Y
		hue = (math.atan2(dy, dx) % (2 * math.pi)) / (2 * math.pi)
		sat = math.min(math.sqrt(dx * dx + dy * dy), radius) / radius
		placeKnob()
		applyColor()
	end
	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1 hit.Text = "" hit.Size = UDim2.fromScale(1, 1) hit.ZIndex = 5 hit.Parent = wheelHolder
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			tabs.pointer = i
			wheelDrag = pickWheel
			pickWheel(i.Position)
		end
	end)

	-- open / close (only one picker open at a time)
	local function setOpen(open)
		if open == isOpen then return end
		if open then for _, p in ipairs(pickers) do p.close() end end
		isOpen = open
		tween(row, 0.35, { Size = UDim2.new(1, 0, 0, open and ESP_OPEN or ESP_CLOSED) })
		if open then
			task.delay(0.12, function() if isOpen then tween(panel, 0.25, { GroupTransparency = 0 }) end end)
		else
			tween(panel, 0.12, { GroupTransparency = 1 })
		end
	end
	table.insert(pickers, { close = function() setOpen(false) end })
	sw.Activated:Connect(function() setOpen(not isOpen) end)

	local handle = {
		kind = "color",
		get = function() return Color3.fromHSV(hue, sat, val) end,
		set = function(c)
			hue, sat, val = c:ToHSV()
			placeKnob()
			brightSlider.set(math.floor(val * 100 + 0.5))
			applyColor()
		end,
	}
	if key then cfgItems[key] = handle end
	return handle
end

---------------------------------------------------------------- features: character
local DEFAULT_WALKSPEED = 16
local wsOn, wsValue = false, 50
local flyOn, flySpeed = false, 60
local noclipOn = false
local flyUp, flyDown = false, false
local bv, bg
local noclipParts = setmetatable({}, { __mode = "k" }) -- parts we switched off, so we can restore them

-- on-screen fly buttons (hold to go up / down), shown while Fly is on
local flyPad = Instance.new("Frame")
flyPad.AnchorPoint = Vector2.new(1, 0.5) flyPad.Position = UDim2.new(1, -24, 0.5, -40)
flyPad.Size = UDim2.fromOffset(54, 120) flyPad.BackgroundTransparency = 1
flyPad.Visible = false flyPad.ZIndex = 10 flyPad.Parent = gui

local function padButton(txt, y, setter)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(0, y) b.Size = UDim2.fromOffset(54, 54)
	b.BackgroundColor3 = BLACK b.Text = txt b.TextColor3 = WHITE
	b.Font = Enum.Font.GothamBlack b.TextSize = 20 b.AutoButtonColor = false
	b.ZIndex = 10 b.Parent = flyPad
	corner(b, 27) stroke(b, 0.4)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			setter(true)
			tween(b, 0.1, { BackgroundColor3 = Color3.fromRGB(70, 70, 70) })
			local conn
			conn = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					setter(false)
					tween(b, 0.15, { BackgroundColor3 = BLACK })
					conn:Disconnect()
				end
			end)
		end
	end)
end
padButton("▲", 0, function(v) flyUp = v end)
padButton("▼", 66, function(v) flyDown = v end)

local function getChar()
	local c = player.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

local function stopFly()
	flyUp, flyDown = false, false
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	local _, hum = getChar()
	if hum then hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
end

local function setNoclip(on)
	noclipOn = on
	if not on then
		for part in pairs(noclipParts) do
			if part.Parent then part.CanCollide = true end
		end
		table.clear(noclipParts)
	end
end

RunService.Heartbeat:Connect(function()
	local _, hum, hrp = getChar()
	if not hum then return end
	if wsOn then hum.WalkSpeed = wsValue end
	if flyOn and hrp then
		if not bv or bv.Parent ~= hrp then
			if bv then bv:Destroy() end if bg then bg:Destroy() end
			bv = Instance.new("BodyVelocity") bv.MaxForce = Vector3.one * 9e9 bv.Velocity = Vector3.zero bv.Parent = hrp
			bg = Instance.new("BodyGyro") bg.MaxTorque = Vector3.one * 9e9 bg.P = 9e4 bg.Parent = hrp
		end
		hum.PlatformStand = true

		-- vertical: only the on-screen up/down buttons
		local vert = 0
		if flyUp then vert += 1 end
		if flyDown then vert -= 1 end

		-- horizontal: joystick, steered by where the camera looks (look up = climb, look down = dive)
		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local move = hum.MoveDirection
		local flatLook = Vector3.new(look.X, 0, look.Z)
		local dir = move
		if move.Magnitude > 0 and flatLook.Magnitude > 0.05 then
			flatLook = flatLook.Unit
			local flatRight = flatLook:Cross(Vector3.yAxis)
			dir = look * move:Dot(flatLook) + flatRight * move:Dot(flatRight)
		end

		bv.Velocity = dir * flySpeed + Vector3.new(0, vert * flySpeed, 0)
		bg.CFrame = cam.CFrame
	end
end)

do
	local list, listAt = {}, 0
	RunService.Stepped:Connect(function()
		if not noclipOn then return end
		local char = player.Character
		if not char then return end
		local now = os.clock()
		if now - listAt > 0.5 then
			listAt = now
			list = {}
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then table.insert(list, p) end
			end
		end
		for _, p in ipairs(list) do
			if p.CanCollide then
				noclipParts[p] = true
				p.CanCollide = false
			end
		end
	end)
end

---------------------------------------------------------------- targets (players + bots/NPCs)
-- every model that has a Humanoid is tracked here; getTargets() sorts them into players and bots
local humModels = {}

local function trackHumanoid(inst)
	if inst:IsA("Humanoid") and inst.Parent and inst.Parent:IsA("Model") then
		humModels[inst.Parent] = true
	end
end
workspace.DescendantAdded:Connect(trackHumanoid)
task.spawn(function()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		n += 1
		if n % 1500 == 0 then task.wait() end
		trackHumanoid(d)
	end
end)

local function findRoot(model, hum)
	local root = model:FindFirstChild("HumanoidRootPart") or hum.RootPart or model.PrimaryPart
		or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("Head")
	if root and root:IsA("BasePart") then return root end
	return nil
end

-- returns a list of { model, hum, root, plr (nil for bots), name } for everything that can be targeted
local targetsCache, targetsAt = {}, 0
local function getTargets()
	local nowT = os.clock()
	if nowT - targetsAt < (LITE and 0.1 or 0.033) then return targetsCache end -- same list for every feature in this frame
	targetsAt = nowT
	local list = {}
	local myChar = player.Character
	for model in pairs(humModels) do
		local hum = model.Parent and model:FindFirstChildOfClass("Humanoid")
		if not hum or not model:IsDescendantOf(workspace) then
			humModels[model] = nil -- gone, forget it
		elseif model ~= myChar then
			local root = findRoot(model, hum)
			if root then
				local plr = Players:GetPlayerFromCharacter(model)
				table.insert(list, { model = model, hum = hum, root = root, plr = plr, name = plr and plr.Name or model.Name })
			end
		end
	end
	targetsCache = list
	return list
end

---------------------------------------------------------------- features: esp (2D box, skeleton, tracers, highlights, name, distance)
local espOn = { box = false, skel = false, name = false, dist = false, tracer = false, hl = false }
local espColor = { box = WHITE, skel = WHITE, name = WHITE, dist = Color3.fromRGB(200, 200, 200), tracer = WHITE, hl = WHITE }
local esp = {}

local espLayer = Instance.new("Frame")
espLayer.Size = UDim2.fromScale(1, 1) espLayer.BackgroundTransparency = 1
espLayer.ZIndex = 0 espLayer.Parent = gui -- behind the menu

local R15_BONES = {
	{"Head","UpperTorso"}, {"UpperTorso","LowerTorso"},
	{"UpperTorso","LeftUpperArm"}, {"LeftUpperArm","LeftLowerArm"}, {"LeftLowerArm","LeftHand"},
	{"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"}, {"RightLowerArm","RightHand"},
	{"LowerTorso","LeftUpperLeg"}, {"LeftUpperLeg","LeftLowerLeg"}, {"LeftLowerLeg","LeftFoot"},
	{"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"}, {"RightLowerLeg","RightFoot"},
}
local R6_BONES = {
	{"Head","Torso"}, {"Torso","Left Arm"}, {"Torso","Right Arm"},
	{"Torso","Left Leg"}, {"Torso","Right Leg"},
}

local function makeEsp(key, nameText)
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1 box.BorderSizePixel = 0 box.Visible = false box.Parent = espLayer
	local boxStroke = stroke(box, 0) boxStroke.Thickness = 1.5

	local nameLbl = label(espLayer, nameText, 12, Enum.Font.GothamBold)
	nameLbl.AnchorPoint = Vector2.new(0.5, 1) nameLbl.Size = UDim2.fromOffset(140, 14)
	nameLbl.TextStrokeTransparency = 0.4 nameLbl.Visible = false

	local distLbl = label(espLayer, "", 11, Enum.Font.GothamMedium)
	distLbl.AnchorPoint = Vector2.new(0.5, 0) distLbl.Size = UDim2.fromOffset(140, 14)
	distLbl.TextStrokeTransparency = 0.4 distLbl.Visible = false

	local bones = {}
	for i = 1, #R15_BONES do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5) f.BackgroundColor3 = WHITE
		f.BorderSizePixel = 0 f.Visible = false f.Parent = espLayer
		bones[i] = f
	end

	local tracer = Instance.new("Frame") -- line from the bottom of the screen to the player's feet
	tracer.AnchorPoint = Vector2.new(0.5, 0.5) tracer.BackgroundColor3 = WHITE
	tracer.BorderSizePixel = 0 tracer.Visible = false tracer.Parent = espLayer

	esp[key] = { box = box, boxStroke = boxStroke, name = nameLbl, dist = distLbl, bones = bones, tracer = tracer }
	return esp[key]
end

local function hideBones(e, from)
	for i = from, #e.bones do e.bones[i].Visible = false end
end
local function hideEsp(e)
	e.box.Visible = false e.name.Visible = false e.dist.Visible = false e.tracer.Visible = false hideBones(e, 1)
end

local function destroyEsp(key)
	local e = esp[key]
	if not e then return end
	e.box:Destroy() e.name:Destroy() e.dist:Destroy() e.tracer:Destroy()
	if e.hl then e.hl:Destroy() end
	for _, b in ipairs(e.bones) do b:Destroy() end
	esp[key] = nil
end

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	local anyOn = espOn.box or espOn.skel or espOn.name or espOn.dist or espOn.tracer
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local origin = myRoot and myRoot.Position or cam.CFrame.Position

	if not (anyOn or espOn.hl) then
		if next(esp) then
			for key in pairs(esp) do destroyEsp(key) end
		end
		return
	end

	local seen = {}
	local made = 0
	for _, t in ipairs(getTargets()) do
		local char, hum, hrp = t.model, t.hum, t.root
		seen[char] = true
		local e = esp[char]
		if not e then
			if made >= 2 then continue end -- spread building over a few frames so turning ESP on does not freeze
			made += 1
			e = makeEsp(char, t.name)
		end

		-- highlight: glows through walls and works even when the player is off screen
		if espOn.hl and hum and hrp and hum.Health > 0 and (hrp.Position - origin).Magnitude <= MAX_DISTANCE then
			if not e.hl or e.hl.Parent ~= char then
				if e.hl then e.hl:Destroy() end
				local h = Instance.new("Highlight")
				h.Name = "LuianESP"
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.FillTransparency = 0.55 h.OutlineTransparency = 0
				h.Adornee = char h.Parent = char
				e.hl = h
			end
			e.hl.FillColor = espColor.hl e.hl.OutlineColor = espColor.hl e.hl.Enabled = true
		elseif e.hl then
			e.hl.Enabled = false
		end

		local center, onScreen
		if anyOn and hum and hrp and hum.Health > 0
			and (hrp.Position - origin).Magnitude <= MAX_DISTANCE then
			center, onScreen = cam:WorldToViewportPoint(hrp.Position)
		end

		if not onScreen then
			if not e.hidden then hideEsp(e) e.hidden = true end
		else
			e.hidden = false
			local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
			local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
			local h = math.abs(bot.Y - top.Y)
			local w = h * 0.6

			-- 2D box
			if espOn.box then
				e.box.Position = UDim2.fromOffset(center.X - w / 2, top.Y)
				e.box.Size = UDim2.fromOffset(w, h)
				e.boxStroke.Color = espColor.box
				e.box.Visible = true
			else
				e.box.Visible = false
			end

			-- tracer
			if espOn.tracer then
				local vs = cam.ViewportSize
				local fx, fy = vs.X / 2, vs.Y
				local dx, dy = center.X - fx, bot.Y - fy
				e.tracer.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
				e.tracer.Position = UDim2.fromOffset(fx + dx / 2, fy + dy / 2)
				e.tracer.Rotation = math.deg(math.atan2(dy, dx))
				e.tracer.BackgroundColor3 = espColor.tracer
				e.tracer.Visible = true
			else
				e.tracer.Visible = false
			end

			-- name (above the head)
			if espOn.name then
				e.name.Position = UDim2.fromOffset(center.X, top.Y - 2)
				e.name.TextColor3 = espColor.name
				e.name.Visible = true
			else
				e.name.Visible = false
			end

			-- distance (below the feet)
			if espOn.dist then
				local d = (hrp.Position - origin).Magnitude
				e.dist.Text = string.format("%d studs", math.floor(d + 0.5))
				e.dist.Position = UDim2.fromOffset(center.X, bot.Y + 2)
				e.dist.TextColor3 = espColor.dist
				e.dist.Visible = true
			else
				e.dist.Visible = false
			end

			-- skeleton
			if espOn.skel then
				local defs = hum.RigType == Enum.HumanoidRigType.R15 and R15_BONES or R6_BONES
				for i, pair in ipairs(defs) do
					local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
					local f = e.bones[i]
					if a and b then
						local pa = cam:WorldToViewportPoint(a.Position)
						local pb = cam:WorldToViewportPoint(b.Position)
						if pa.Z > 0 and pb.Z > 0 then
							local dx, dy = pb.X - pa.X, pb.Y - pa.Y
							f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
							f.Position = UDim2.fromOffset((pa.X + pb.X) / 2, (pa.Y + pb.Y) / 2)
							f.Rotation = math.deg(math.atan2(dy, dx))
							f.BackgroundColor3 = espColor.skel
							f.Visible = true
						else
							f.Visible = false
						end
					else
						f.Visible = false
					end
				end
				hideBones(e, #defs + 1)
			else
				hideBones(e, 1)
			end
		end
	end

	-- remove ESP for anything that no longer exists (left the game, respawned, bot deleted)
	for key in pairs(esp) do
		if not seen[key] then destroyEsp(key) end
	end
end)

---------------------------------------------------------------- features: aimbot (FOV circle)
local aimOn, fovOn = false, false
local FOV_RADIUS = 120 -- pixels (changed by the Circle size slider)
local fovShown, locked = false, false

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5) fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(FOV_RADIUS * 2, FOV_RADIUS * 2) fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false fovCircle.Parent = espLayer
local fovCorner = Instance.new("UICorner") fovCorner.CornerRadius = UDim.new(0.5, 0) fovCorner.Parent = fovCircle
local fovStroke = stroke(fovCircle, 1) fovStroke.Thickness = 1.5
local fovScale = Instance.new("UIScale") fovScale.Parent = fovCircle

-- the circle only shows (and the aimbot only works) while Aimbot AND FOV circle are both on
local function refreshFov()
	local show = aimOn and fovOn
	if show == fovShown then return end
	fovShown = show
	if show then
		fovCircle.Visible = true
		fovScale.Scale = 0.6
		fovStroke.Transparency = 1
		tween(fovScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(fovStroke, 0.3, { Transparency = locked and 0 or 0.35 })
	else
		tween(fovScale, 0.25, { Scale = 0.7 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tween(fovStroke, 0.25, { Transparency = 1 })
		task.delay(0.28, function() if not fovShown then fovCircle.Visible = false end end)
	end
end

local visCheckOn = true   -- Wall Check: the Aimbot only locks onto players you can see, and the Ragebot only uses spots with a clear line to the head
local scanColorsNow
local teamCheckOn = true -- Team Check: never lock onto (or shoot) your own team, only the opposite team

-- Reads which team a player is on. It looks at, in this order: Roblox Teams / team color, attributes and values
-- (Team, TeamName, TeamId, Side, Faction, Squad...) on the player, leaderstats, character and humanoid, and finally
-- whether the character sits in its own team folder (workspace.Purple / workspace.Yellow).
-- Returns a comparable key and a readable name, or nil when the game gives no team info for that player.
local colorCache = {}
local HUE_NAMES = { [0] = "red", "orange", "yellow", "lime", "green", "mint", "cyan", "sky", "blue", "purple", "magenta", "pink" }
do
	local function hueOf(c)
		local h, sat, v = c:ToHSV()
		if sat < 0.35 or v < 0.25 then return nil end
		return math.floor(h * 12 + 0.5) % 12
	end
	local function guiHue(g)
		if not g:IsA("GuiObject") then return nil end
		if g.BackgroundTransparency < 0.9 then
			local k = hueOf(g.BackgroundColor3)
			if k then return k end
		end
		local st = g:FindFirstChildOfClass("UIStroke")
		if st and st.Transparency < 0.9 then
			local k = hueOf(st.Color)
			if k then return k end
		end
		if (g:IsA("ImageLabel") or g:IsA("ImageButton")) and g.ImageTransparency < 0.9 then
			local k = hueOf(g.ImageColor3)
			if k then return k end
		end
		return nil
	end
	local function inOurGui(o)
		return o:IsDescendantOf(gui) or o:FindFirstAncestor("LuianHUBLoader") ~= nil
	end
	local function charHue(plr)
		local char = plr.Character
		if not char then return nil end
		for _, d in ipairs(char:GetChildren()) do
			if d:IsA("Highlight") and d.Name ~= "LuianESP" then
				return hueOf(d.OutlineColor) or hueOf(d.FillColor)
			end
		end
		local head = char:FindFirstChild("Head")
		if head then
			for _, d in ipairs(head:GetChildren()) do
				if d:IsA("BillboardGui") then
					for _, g in ipairs(d:GetDescendants()) do
						local k = guiHue(g)
						if not k and (g:IsA("TextLabel") or g:IsA("TextButton")) then k = hueOf(g.TextColor3) end
						if k then return k end
					end
				end
			end
		end
		return nil
	end
	local function scan()
		local byText = {}
		local n = 0
		for _, top in ipairs(player.PlayerGui:GetChildren()) do
			if top ~= gui and top.Name ~= "LuianHUBLoader" and top.Name ~= "LuianCrosshair" then
				for _, o in ipairs(top:GetDescendants()) do
					n += 1
					if n % 400 == 0 then task.wait() end
					if o:IsA("TextLabel") and o.Text ~= "" and #o.Text < 40 then
						local key = string.lower(o.Text)
						byText[key] = byText[key] or o
					end
				end
			end
		end
		local out = {}
		for _, pl in ipairs(Players:GetPlayers()) do
			local k = charHue(pl)
			if not k then
				local l = byText[string.lower(pl.Name)] or byText[string.lower(pl.DisplayName)]
				if l then
					local node = l
					for _ = 1, 7 do
						if not node or node == player.PlayerGui then break end
						k = guiHue(node)
						if k then break end
						node = node.Parent
					end
					if not k then k = hueOf(l.TextColor3) end
				end
			end
			out[pl] = k
		end
		colorCache = out
	end
	task.spawn(function()
		while gui.Parent do
			if teamCheckOn then pcall(scan) end
			task.wait(3)
		end
	end)
	scanColorsNow = function() pcall(scan) end
end

local function teamInfo(plr)
	local TEAM_NAMES = { "Team", "TeamName", "TeamColor", "TeamColour", "TeamId", "TeamID", "TeamNumber", "Side", "Faction", "Squad" }
	-- same team color = same team (Roblox Teams and plain TeamColor games both set TeamColor)
	if not plr.Neutral then
		return "color:" .. tostring(plr.TeamColor), (plr.Team and plr.Team.Name or tostring(plr.TeamColor))
	end
	if plr.Team then return "team:" .. plr.Team.Name, plr.Team.Name end
	local char = plr.Character
	local places = { plr, plr:FindFirstChild("leaderstats"), char, char and char:FindFirstChildOfClass("Humanoid") }
	for i = 1, 4 do
		local src = places[i]
		if src then
			for _, n in ipairs(TEAM_NAMES) do
				local a = src:GetAttribute(n)
				if a ~= nil then return "attr:" .. tostring(a), tostring(a) end
				local v = src:FindFirstChild(n)
				if v and v:IsA("ValueBase") then
					local val = v.Value
					if typeof(val) == "Instance" then val = val.Name end
					if val ~= nil and tostring(val) ~= "" then return "val:" .. tostring(val), tostring(val) end
				end
			end
		end
	end
	local hue = colorCache[plr]
	if hue then return "hue:" .. hue, "the " .. HUE_NAMES[hue] .. " team" end
	local par = char and char.Parent
	if par and par ~= workspace and (par:IsA("Folder") or par:IsA("Model")) then
		return "folder:" .. par:GetFullName(), par.Name
	end
	return nil
end

local manualTeam = {} -- userId -> true: players you marked as teammates in Settings > Teams
local teamCache = {}  -- player -> true when they count as your teammate (rebuilt 4 times a second)
local function refreshTeams()
	local mine = teamInfo(player)
	local keys, others, same = {}, 0, 0
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= player then
			others += 1
			local k = teamInfo(pl)
			keys[pl] = k
			if mine and k == mine then same += 1 end
		end
	end
	-- the folder guess is the weakest signal: if it says EVERYONE is on your team, it is not reading teams
	local trust = mine ~= nil and not ((mine:sub(1, 7) == "folder:" or mine:sub(1, 4) == "hue:") and others >= 2 and same == others)
	local cache = {}
	for pl, k in pairs(keys) do
		cache[pl] = (manualTeam[pl.UserId] == true) or (trust and k ~= nil and k == mine)
	end
	teamCache = cache
end
task.spawn(function()
	while gui.Parent do
		if teamCheckOn or visible then pcall(refreshTeams) end
		task.wait(0.5)
	end
end)
local function announceTeam()
	task.spawn(function()
		if scanColorsNow then scanColorsNow() end
		refreshTeams()
		local key, name = teamInfo(player)
		local n = 0
		for _, v in pairs(teamCache) do if v then n += 1 end end
		if key then toast(string.format("You are on %s - %d teammate%s", name, n, n == 1 and "" or "s"), true)
		else toast("No team colour found - mark mates in Settings", false) end
	end)
end
-- true if plr is on your team (auto-detected or marked by you)
local function isTeammate(plr)
	if plr == player then return true end
	return manualTeam[plr.UserId] == true or teamCache[plr] == true
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
rayParams.RespectCanCollide = true -- non-solid stuff (hats, decor) doesn't block the check

local aimSpot = "Head" -- "Head" or "Torso" (changed by the Aim spot buttons)
local rageOn, voidOn = false, false -- Ragebot / Void spam switches (used by the aimbot code above them)
local aimFaceBody = false -- Turn body to target (AIM tab)
local aimSmooth = 0   -- 0 = instant lock, 100 = smoothest (changed by the Smoothness slider)

-- the body part the aimbot locks onto
local function getAimPart(char, hrp)
	if aimSpot == "Head" then
		return char:FindFirstChild("Head") or hrp
	end
	return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or hrp -- R15 / R6
end

-- true if nothing solid is between the camera and the part
local visCache = setmetatable({}, { __mode = "k" })
local function isVisible(char, part, origin)
	local now = os.clock()
	local c = visCache[char]
	if c and c.part == part and now - c.t < (LITE and 0.15 or 0.08) then return c.v end
	local result = workspace:Raycast(origin, part.Position - origin, rayParams)
	local v = not result or result.Instance:IsDescendantOf(char)
	visCache[char] = { t = now, v = v, part = part }
	return v
end

-- runs just after the default camera script, so the camera snaps to the target every frame
-- Aimbot ON = it locks. The FOV circle is optional: with it on, only targets inside the circle count;
-- with it off, the player closest to your crosshair anywhere on screen (within MAX_DISTANCE) is locked.
-- Anti katana: while another player (not a teammate, within range) has a katana out, the Aimbot, Silent aim and
-- Ragebot are switched off. They come back by themselves as soon as nobody has a katana out any more.
local antiKatana = { on = false, active = false, who = nil }
do
	local function hasKatana(plr)
		local char = plr.Character
		if not char then return false end
		for _, c in ipairs(char:GetChildren()) do
			if c:IsA("Tool") and string.find(string.lower(c.Name), "katana", 1, true) then return true end
		end
		return false
	end
	RunService.Heartbeat:Connect(function()
		local found
		if antiKatana.on then
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= player and hasKatana(pl) and not (teamCheckOn and isTeammate(pl)) then
					local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if not (myRoot and r) or (r.Position - myRoot.Position).Magnitude <= MAX_DISTANCE then
						found = pl
						break
					end
				end
			end
		end
		local was = antiKatana.active
		antiKatana.active = found ~= nil
		antiKatana.who = found and found.Name or nil
		if found and not was then toast(found.Name .. " has a katana - aim paused", false) end
		if was and not found then toast("Katana put away - aim back on", true) end
	end)
end

RunService:BindToRenderStep("LuianAimAssist", Enum.RenderPriority.Last.Value - 10, function(dt)
	if not aimOn or antiKatana.active then
		locked = false
		return
	end
	local useFov = fovOn
	local cam = workspace.CurrentCamera
	local vs = cam.ViewportSize
	local screenCenter = Vector2.new(vs.X / 2, vs.Y / 2)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local origin = myRoot and myRoot.Position or cam.CFrame.Position

	if visCheckOn then
		rayParams.FilterDescendantsInstances = { player.Character }
	end

	local best, bestDist
	for _, t in ipairs(getTargets()) do
		local plr = t.plr -- nil for bots (Team Check only applies to players)
		if not (plr and teamCheckOn and isTeammate(plr)) then
			local char, hum, hrp = t.model, t.hum, t.root
			if hum and hrp and hum.Health > 0 and (hrp.Position - origin).Magnitude <= MAX_DISTANCE then
				local aimPart = getAimPart(char, hrp)
				local p, onScreen = cam:WorldToViewportPoint(aimPart.Position)
				if onScreen then
					local d = (Vector2.new(p.X, p.Y) - screenCenter).Magnitude
					if (not useFov or d <= FOV_RADIUS) and (not bestDist or d < bestDist) then
						if not visCheckOn or isVisible(char, aimPart, cam.CFrame.Position) then
							best, bestDist = aimPart, d
						end
					end
				end
			end
		end
	end

	local isLocked = best ~= nil
	if isLocked ~= locked then
		locked = isLocked
		if fovShown then -- the circle brightens while locked (only if it is showing)
			tween(fovStroke, 0.12, { Transparency = locked and 0 or 0.35 })
		end
	end
	if best then
		local goal = CFrame.lookAt(cam.CFrame.Position, best.Position)
		if aimSmooth <= 0 then
			cam.CFrame = goal -- instant lock: the whole view turns to the target
			cam.Focus = CFrame.new(best.Position)
		else
			-- higher smoothness = slower turn (frame-rate independent)
			local speed = 0.6 + 39.4 * (1 - aimSmooth / 100) ^ 2
			cam.CFrame = cam.CFrame:Lerp(goal, 1 - math.exp(-speed * dt))
		end
		-- optional: the character turns to face the target too (not while the Ragebot is moving you around)
		if aimFaceBody and myRoot and not (rageOn or voidOn) then
			myRoot.CFrame = CFrame.lookAt(myRoot.Position, Vector3.new(best.Position.X, myRoot.Position.Y, best.Position.Z))
		end
	end
end)

---------------------------------------------------------------- features: silent aim + wall bang (changes where your shots go)
local silent = { on = false, fovOn = true, radius = 128, spot = "Head", wall = false, target = nil, pos = nil,
	holding = false, hrp = nil, cam = nil, camPos = nil, supported = false }
do
	-- second FOV circle, only for silent aim (it follows the mouse, or stays in the middle when the mouse is locked)
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5) circle.Size = UDim2.fromOffset(silent.radius * 2, silent.radius * 2)
	circle.Position = UDim2.fromScale(0.5, 0.5) circle.BackgroundTransparency = 1 circle.Visible = false circle.Parent = espLayer
	local cc = Instance.new("UICorner") cc.CornerRadius = UDim.new(0.5, 0) cc.Parent = circle
	local cs = stroke(circle, 0.35) cs.Thickness = 1.5
	local csc = Instance.new("UIScale") csc.Parent = circle
	silent.stroke = cs
	local shown = false
	function silent.refresh()
		local show = silent.on and silent.fovOn
		if show == shown then return end
		shown = show
		if show then
			circle.Visible = true csc.Scale = 0.6
			tween(csc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			tween(csc, 0.25, { Scale = 0.7 })
			task.delay(0.28, function() if not shown then circle.Visible = false end end)
		end
	end
	function silent.setRadius(v)
		silent.radius = v
		circle.Size = UDim2.fromOffset(v * 2, v * 2)
	end

	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Include

	local function silentPart(model, hrp)
		if silent.spot == "Head" then return model:FindFirstChild("Head") or hrp end
		return model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or hrp
	end

	-- every frame: which player / bot is inside the circle, and where is the spot to hit
	RunService.RenderStepped:Connect(function()
		local char = player.Character
		local cam = workspace.CurrentCamera
		silent.cam = cam
		silent.camPos = cam.CFrame.Position
		silent.hrp = char and char:FindFirstChild("HumanoidRootPart")
		silent.holding = char ~= nil and char:FindFirstChildOfClass("Tool") ~= nil
		if not (silent.on or silent.wall) then silent.target, silent.pos = nil, nil return end

		local targets = getTargets()
		if silent.wall then -- wall bang: rays only ever hit characters, never walls
			local list = {}
			for _, t in ipairs(targets) do table.insert(list, t.model) end
			wallParams.FilterDescendantsInstances = list
		end
		if not silent.on or antiKatana.active then silent.target, silent.pos = nil, nil return end

		local vs = cam.ViewportSize
		local center
		if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter or UIS.TouchEnabled then
			center = Vector2.new(vs.X / 2, vs.Y / 2)
		else
			center = UIS:GetMouseLocation()
		end
		circle.Position = UDim2.fromOffset(center.X, center.Y)
		if visCheckOn and not silent.wall then rayParams.FilterDescendantsInstances = { char } end

		local best, bestD
		for _, t in ipairs(targets) do
			local plr = t.plr
			if not (plr and teamCheckOn and isTeammate(plr)) and t.hum and t.hum.Health > 0
				and not t.model:FindFirstChildOfClass("ForceField")
				and (t.root.Position - silent.camPos).Magnitude <= MAX_DISTANCE then
				local pt = silentPart(t.model, t.root)
				local sp, onScreen = cam:WorldToViewportPoint(pt.Position)
				if onScreen then
					local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					if (not silent.fovOn or d <= silent.radius) and (not bestD or d < bestD)
						and (silent.wall or not visCheckOn or isVisible(t.model, pt, silent.camPos)) then
						best, bestD = pt, d
					end
				end
			end
		end
		silent.target = best
		silent.pos = best and best.Position or nil
		cs.Transparency = best and 0 or 0.35
	end)

	-- does this ray look like it comes from my gun (near my camera or near my character)?
	local function fromGun(origin)
		if not silent.holding then return false end
		if silent.camPos and (origin - silent.camPos).Magnitude < 6 then return true end
		local hrp = silent.hrp
		return hrp ~= nil and (origin - hrp.Position).Magnitude < 25
	end
	local function aimedDir(origin, dirMag)
		local to = silent.pos - origin
		return to.Unit * math.max(dirMag, to.Magnitude + 5)
	end

	-- the hooks need an executor (hookmetamethod and friends); in a normal LocalScript they are skipped
	local canHook = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
		and type(checkcaller) == "function" and type(newcclosure) == "function"
	if canHook then
		local ok = pcall(function()
			local mouse = player:GetMouse()
			local oldIndex, oldNamecall
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if silent.on and silent.pos and silent.holding and self == mouse and not checkcaller() then
					if key == "Hit" then return CFrame.new(silent.pos) end
					if key == "Target" then return silent.target end
					if key == "UnitRay" then return Ray.new(silent.camPos, (silent.pos - silent.camPos).Unit) end
				end
				return oldIndex(self, key)
			end))
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				local m = getnamecallmethod()
				if not (silent.holding and (silent.on or silent.wall)) or checkcaller() then return oldNamecall(self, ...) end
				local aim = silent.on and silent.pos
				if self == workspace then
					if m == "Raycast" then
						local origin, dir, params = ...
						if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and fromGun(origin) then
							if aim then dir = aimedDir(origin, dir.Magnitude) end
							if silent.wall then params = wallParams end
							return oldNamecall(self, origin, dir, params)
						end
					elseif m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist" then
						local ray = ...
						if typeof(ray) == "Ray" and fromGun(ray.Origin) then
							if aim then ray = Ray.new(ray.Origin, aimedDir(ray.Origin, ray.Direction.Magnitude)) end
							if silent.wall and type(setnamecallmethod) == "function" then
								setnamecallmethod("FindPartOnRayWithWhitelist")
								return oldNamecall(self, ray, wallParams.FilterDescendantsInstances)
							end
							return oldNamecall(self, ray, select(2, ...))
						end
					end
				elseif aim and self == silent.cam and (m == "ViewportPointToRay" or m == "ScreenPointToRay") then
					local ray = oldNamecall(self, ...)
					return Ray.new(ray.Origin, (silent.pos - ray.Origin).Unit * ray.Direction.Magnitude)
				end
				return oldNamecall(self, ...)
			end))
		end)
		silent.supported = ok
	end

	-- bullets that are real parts (named bullet / projectile / rocket ...): turn the collision off (wall bang)
	-- and point them at the target (silent aim) the moment they appear next to you
	workspace.DescendantAdded:Connect(function(o)
		if not (silent.on or silent.wall) or not o:IsA("BasePart") or not silent.holding then return end
		local n = string.lower(o.Name)
		if not (string.find(n, "bullet") or string.find(n, "projectile") or string.find(n, "rocket")
			or string.find(n, "missile") or string.find(n, "pellet") or string.find(n, "arrow")) then return end
		task.defer(function()
			if not o.Parent then return end
			local hrp = silent.hrp
			if not hrp or (o.Position - hrp.Position).Magnitude > 30 then return end
			if silent.wall then pcall(function() o.CanCollide = false end) end
			if silent.on and silent.pos then
				local speed = o.AssemblyLinearVelocity.Magnitude
				if speed > 5 then
					pcall(function()
						o.CFrame = CFrame.lookAt(o.Position, silent.pos)
						o.AssemblyLinearVelocity = (silent.pos - o.Position).Unit * speed
					end)
				end
			end
		end)
	end)
end

---------------------------------------------------------------- features: ragebot (teleports to a new random spot around the target every frame, always facing their head)
rageOn = false
voidOn = false -- Void spam: sit in the void and randomly pop out next to the target
local VOID_CHANCE = 0.25 -- chance per frame to pop out next to the target (the rest of the frames are spent in the void)
local RAGE_DISTANCE = 5 -- studs: how close to the target each random spot is (slider in the RAGEBOT tab)
local RAGE_AIM_CAMERA = true                   -- keep the camera locked on the target's head
local rageHome                                 -- CFrame of where you were before the ragebot took over
local rageAtTarget = false
local rageNext = 0                             -- (kept for the toggle code)
local rageTarget                               -- { model, hum, root, plr } currently being chased
local rageCfg = { lead = 0.06, rate = 60, hp = false, pri = "Nearest", lastDir = nil, hopAt = 0, desync = true, homeCF = nil, homeVel = nil,
	auto = true, ping = 0.05, equip = true, equipAt = 0, behind = true }   -- wall = only use spots with a clear line to the head, lead = prediction in seconds
local rageParams = RaycastParams.new()
rageParams.FilterType = Enum.RaycastFilterType.Exclude
rageParams.IgnoreWater = true

-- current ping in seconds, refreshed twice a second (used by Auto prediction)
task.spawn(function()
	local ok, item = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"] end)
	while gui.Parent do
		if ok and item then
			local okV, v = pcall(function() return item:GetValue() end)
			if okV and type(v) == "number" then rageCfg.ping = math.clamp(v / 1000, 0, 0.3) end
		end
		task.wait(0.5)
	end
end)

-- where the target's head will be a moment from now (so shots land on moving players)
local function rageAimPoint(t)
	local part = getAimPart(t.model, t.root) -- Head or Torso, from the Aim spot setting in the AIM tab
	local lead = rageCfg.auto and (rageCfg.ping * 0.5 + 0.03) or rageCfg.lead -- auto: half the round trip plus a frame
	return part.Position + t.root.AssemblyLinearVelocity * lead
end

local function rageStillValid(t)
	if not t.plr then return false end -- skip bots/NPCs, real players only
	if not t.model.Parent or not t.root.Parent or t.hum.Health <= 0 then return false end
	if t.model:FindFirstChildOfClass("ForceField") then return false end
	if t.plr and teamCheckOn and isTeammate(t.plr) then return false end
	return true
end

local function rageReturn(myHrp)
	if rageAtTarget and rageHome and myHrp then
		myHrp.CFrame = (rageCfg.desync and rageCfg.homeCF) or rageHome
		myHrp.AssemblyLinearVelocity = Vector3.zero
		myHrp.AssemblyAngularVelocity = Vector3.zero
	end
	rageAtTarget = false
	rageTarget = nil
	rageCfg.homeCF = nil
end

RunService.Heartbeat:Connect(function()
	if antiKatana.active and (rageOn or voidOn) then
		if rageAtTarget then
			local _, _, h = getChar()
			rageReturn(h) -- back to where you were, then stay off until the katana is gone
		end
		return
	end
	if not (rageOn or voidOn) then return end
	local myChar, myHum, myHrp = getChar()
	if not myHrp or not myHum or myHum.Health <= 0 then rageAtTarget = false rageTarget = nil return end

	-- target died / left / became a teammate: drop it and pick the next one in this same frame
	if rageTarget and not rageStillValid(rageTarget) then
		rageTarget = nil
		rageCfg.hopAt = 0 -- hop onto the next player right away
	end

	if not rageTarget then
		local origin = myHrp.Position
		local best, bestScore
		for _, t in ipairs(getTargets()) do
			if rageStillValid(t) then
				local d = (t.root.Position - origin).Magnitude
				if d <= MAX_DISTANCE then
					-- Nearest: closest player. Lowest HP: weakest player (closest wins a tie)
					local score
					if rageCfg.pri == "Crosshair" then
						local cam = workspace.CurrentCamera
						local to = (t.root.Position - cam.CFrame.Position).Unit
						score = -cam.CFrame.LookVector:Dot(to) * 1000 + d * 0.01
					else
						score = rageCfg.hp and (t.hum.Health * 1000 + d) or d
					end
					if not bestScore or score < bestScore then best, bestScore = t, score end
				end
			end
		end
		if not best then
			if rageAtTarget then rageReturn(myHrp) end -- nobody left: back to where you were
			return
		end
		rageTarget = best
		local chosen = best
		best.hum.Died:Once(function() if rageTarget == chosen then rageTarget = nil end end) -- notices a kill instantly
	end

	if not rageAtTarget then
		rageHome = myHrp.CFrame
		rageAtTarget = true
	end

	local now = os.clock()
	-- no gun in your hands: equip the first tool from your backpack (checked twice a second)
	if rageCfg.equip and now - rageCfg.equipAt > 0.5 and not myChar:FindFirstChildOfClass("Tool") then
		rageCfg.equipAt = now
		local bp = player:FindFirstChildOfClass("Backpack")
		local tool = bp and bp:FindFirstChildOfClass("Tool")
		if tool then pcall(function() myHum:EquipTool(tool) end) end
	end
	-- desync: remember where you really are. You are put back there before the next frame is drawn, so on your
	-- screen you never move, while the position that gets sent out (and your gun) is at the target
	if rageCfg.desync then
		rageCfg.homeCF = myHrp.CFrame
		rageCfg.homeVel = myHrp.AssemblyLinearVelocity
	end
	local tPos = rageTarget.root.Position
	local aim = rageAimPoint(rageTarget)

	-- Void spam: you sit in the void and only pop out next to the target on a hop
	local hopNow = rageCfg.desync or now >= rageCfg.hopAt
	if voidOn and (not hopNow or math.random() >= VOID_CHANCE) then
		local voidY = math.max(workspace.FallenPartsDestroyHeight + 50, -3000) -- stays above the kill height
		myHrp.CFrame = CFrame.lookAt(Vector3.new(tPos.X, voidY, tPos.Z), aim)
		myHrp.AssemblyLinearVelocity = Vector3.zero
		myHrp.AssemblyAngularVelocity = Vector3.zero
		return
	end

	-- between hops you stay where you landed (and don't drift)
	if not hopNow then
		myHrp.AssemblyLinearVelocity = Vector3.zero
		return
	end
	rageCfg.hopAt = now + 1 / rageCfg.rate

	-- blink to a random spot in 3D around the target: above, below, beside, diagonal. Every hop is a new random
	-- direction that points somewhere different from the last one (so it never circles), at a random distance.
	-- Spots under the floor are skipped, and with Wall check on so are spots without a clear line to the head.
	rageParams.FilterDescendantsInstances = { myChar, rageTarget.model }
	local ground = workspace:Raycast(tPos, Vector3.new(0, -80, 0), rageParams)
	local floorY = ground and ground.Position.Y or -math.huge
	local pos, dir
	for attempt = 1, 12 do
		local roll = math.random()
		local el
		if roll < 0.30 then el = 0.5 + math.random() * 1.0
		elseif roll < 0.45 then el = -(0.4 + math.random() * 0.9)
		else el = (math.random() - 0.5) * 0.7 end
		local az = math.random() * math.pi * 2
		if rageCfg.behind and math.random() < 0.4 then
			-- 4 hops in 10 land behind the target, where they are not looking
			local look = rageTarget.root.CFrame.LookVector
			az = math.atan2(-look.Z, -look.X) + (math.random() - 0.5) * 1.6
		end
		local d = Vector3.new(math.cos(az) * math.cos(el), math.sin(el), math.sin(az) * math.cos(el))
		local last = rageCfg.lastDir
		if not last or d:Dot(last) < 0.45 or attempt >= 10 then
			local r = RAGE_DISTANCE * (0.6 + math.random() * 0.8)
			local cand = tPos + d * r
			if cand.Y > floorY + 3 or attempt >= 11 then
				pos, dir = cand, d
				if not visCheckOn then break end
				local eye = cand + Vector3.new(0, 1.5, 0)
				if not workspace:Raycast(eye, aim - eye, rageParams) then break end
			end
		end
	end
	if not pos then pos = tPos + Vector3.new(0, RAGE_DISTANCE, 0) dir = Vector3.yAxis end
	rageCfg.lastDir = dir
	myHrp.CFrame = CFrame.lookAt(pos, aim)
	myHrp.AssemblyLinearVelocity = Vector3.zero
	myHrp.AssemblyAngularVelocity = Vector3.zero
end)

-- desync: put your character back at its real spot before the camera and the screen are updated
RunService:BindToRenderStep("LuianRageHome", Enum.RenderPriority.First.Value, function()
	local cf = rageCfg.homeCF
	if not cf then return end
	local _, _, hrp = getChar()
	if hrp then
		hrp.CFrame = cf
		hrp.AssemblyLinearVelocity = rageCfg.homeVel or Vector3.zero
	end
	if not (rageOn or voidOn) or not rageAtTarget then rageCfg.homeCF = nil end
end)

-- camera stays on the target (runs after the default camera and the aimbot)
RunService:BindToRenderStep("LuianRageAim", Enum.RenderPriority.Camera.Value + 2, function()
	if not ((rageOn or voidOn) and RAGE_AIM_CAMERA and rageAtTarget and rageTarget) then return end
	local cam = workspace.CurrentCamera
	cam.CFrame = CFrame.lookAt(cam.CFrame.Position, rageAimPoint(rageTarget))
end)

---------------------------------------------------------------- features: autoshoot (triggerbot)
local triggerOn = false
local triggerDelay = 0.05 -- seconds the crosshair must stay on a target before each click (slider: 10-450 ms)

local triggerParams = RaycastParams.new()
triggerParams.FilterType = Enum.RaycastFilterType.Exclude
triggerParams.IgnoreWater = true

-- true if the real mouse cursor is over a button / text box (game UI or this menu)
local function mouseOverButton()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return false end
	local pos = UIS:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	for _, y in ipairs({ pos.Y, pos.Y - inset.Y }) do
		for _, obj in ipairs(pg:GetGuiObjectsAtPosition(pos.X, y)) do
			if obj:IsA("GuiButton") or obj:IsA("TextBox") then return true end
		end
	end
	return false
end

-- left click. FIX: a real mouse click (mouse1click) lands wherever the cursor is, which is how it used to
-- click random buttons on screen. It is now only used when the mouse is locked to the screen center
-- (first person / shift lock, cursor hidden) and never over a button. Otherwise the held tool is activated,
-- which sends no mouse input at all.
local function triggerClick(forceTool)
	if UIS:GetFocusedTextBox() then return end
	if not forceTool and type(mouse1click) == "function" and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and not mouseOverButton() then
		pcall(mouse1click)
		return
	end
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then tool:Activate() end
end

-- the player / bot under the crosshair (or nil)
local function targetUnderCrosshair(forceCenter)
	local cam = workspace.CurrentCamera
	local pos
	if forceCenter or UIS.MouseBehavior == Enum.MouseBehavior.LockCenter or UIS.TouchEnabled then
		local vs = cam.ViewportSize
		pos = Vector2.new(vs.X / 2, vs.Y / 2)
	else
		pos = UIS:GetMouseLocation()
	end
	triggerParams.FilterDescendantsInstances = { player.Character }
	local ray = cam:ViewportPointToRay(pos.X, pos.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction.Unit * MAX_DISTANCE, triggerParams)
	if not hit then return nil end

	local model = hit.Instance
	while model and model ~= workspace and not humModels[model] do
		model = model.Parent
	end
	if not model or model == workspace then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local plr = Players:GetPlayerFromCharacter(model)
	if plr and teamCheckOn and isTeammate(plr) then return nil end
	return model
end

local triggerSince
RunService.Heartbeat:Connect(function()
	if not triggerOn or visible or loading then triggerSince = nil return end -- paused while the menu is open
	if targetUnderCrosshair() then
		local now = os.clock()
		if not triggerSince then triggerSince = now end
		if now - triggerSince >= triggerDelay then
			triggerClick()
			triggerSince = now -- keeps clicking every <delay> while you stay on the target
		end
	else
		triggerSince = nil
	end
end)

-- ragebot built-in autoshoot: while the Ragebot / Void spam is active, left click every 25 ms
-- whenever the crosshair is on a player (Heartbeat runs once per frame, so the real gap is rounded up to a frame)
local RAGE_SHOOT_DELAY = 0.025
local rageShotAt = 0
RunService.Heartbeat:Connect(function()
	if not (rageOn or voidOn) or not rageAtTarget or visible or loading then return end
	local now = os.clock()
	if now - rageShotAt < RAGE_SHOOT_DELAY then return end
	if rageCfg.desync then
		-- the shot leaves from the target's spot, so a wall between your screen position and them does not matter
		if rageTarget and rageTarget.plr then
			triggerClick(true)
			rageShotAt = now
		end
		return
	end
	local model = targetUnderCrosshair(true) -- the ragebot keeps the camera on the target, so use the screen center
	if model and Players:GetPlayerFromCharacter(model) then
		triggerClick()
		rageShotAt = now
	end
end)

---------------------------------------------------------------- pages
do -- (AIM page scoped so its locals do not count toward the 200-local limit)
-- AIM (Aimbot toggle with an "FOV circle" dropdown: toggle + visual check + team check + size + color)
local aimRows = makePage("AIM")
addSection(aimRows, "Aimbot")
addToggle(newRow(aimRows, "Aimbot", 40), function(on)
	aimOn = on
	refreshFov()
end, false, "aimbot")

local ar2 = newRow(aimRows, "Team check", 40)
addToggle(ar2, function(on)
	teamCheckOn = on
	if on and not toastMuted then task.delay(0.35, announceTeam) end
	local r = cfgItems.rageTeamCheck -- keep the RAGEBOT tab's switch in step
	if r and r.get() ~= on then toastMuted = true r.set(on) toastMuted = false end
end, true, "teamCheck")
local teamNote = label(newRow(aimRows, "", 24), "", 11, Enum.Font.Gotham, GRAY)
teamNote.Position = UDim2.fromOffset(12, 4) teamNote.Size = UDim2.new(1, -24, 0, 16)
teamNote.TextXAlignment = Enum.TextXAlignment.Left teamNote.TextTruncate = Enum.TextTruncate.AtEnd
task.spawn(function()
	while gui.Parent do
		if visible then
			local key, name = teamInfo(player)
			local n = 0
			for _, v in pairs(teamCache) do if v then n += 1 end end
			if not key and n == 0 then
				teamNote.Text = "No team found (see Settings)"
			else
				teamNote.Text = string.format("You: %s (%d teammate%s)", name or "?", n, n == 1 and "" or "s")
			end
		end
		task.wait(1)
	end
end)

addToggle(newRow(aimRows, "Wall check", 40), function(on) visCheckOn = on end, true, "visCheck")
addToggle(newRow(aimRows, "Anti katana", 40), function(on) antiKatana.on = on end, false, "antiKatana")
local katanaNote = label(newRow(aimRows, "", 36), "Pauses Aimbot, Silent aim and Ragebot while another player has a katana out.", 11, Enum.Font.Gotham, GRAY)
katanaNote.Position = UDim2.fromOffset(12, 4) katanaNote.Size = UDim2.new(1, -24, 1, -8)
katanaNote.TextWrapped = true katanaNote.TextXAlignment = Enum.TextXAlignment.Left katanaNote.TextYAlignment = Enum.TextYAlignment.Top

-- Aim spot (where the aimbot locks: Head or Torso)
local spotRow = newRow(aimRows, "Aim spot", 40)
local spotBtns = {}
local function setSpot(name)
	aimSpot = name
	for n, b in pairs(spotBtns) do
		local sel = (n == name)
		tween(b, 0.2, { BackgroundColor3 = sel and WHITE or Color3.fromRGB(40, 40, 40), TextColor3 = sel and BLACK or INACTIVE })
	end
end
local function spotButton(name, xOff)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0) b.Position = UDim2.new(1, xOff, 0, 9) b.Size = UDim2.fromOffset(58, 22)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) b.AutoButtonColor = false b.Text = name
	b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = INACTIVE b.Parent = spotRow
	corner(b, 5) stroke(b, 0.6)
	b.Activated:Connect(function() setSpot(name) end)
	spotBtns[name] = b
end
spotButton("Torso", -12)
spotButton("Head", -76)
setSpot("Head")
cfgItems.aimSpot = {
	kind = "string",
	get = function() return aimSpot end,
	set = function(n) if spotBtns[n] then setSpot(n) end end,
}

addToggle(newRow(aimRows, "Turn body to target", 40), function(on) aimFaceBody = on end, false, "aimFaceBody")

-- smoothness (0 = instant lock, 100 = smoothest)
addSlider(newRow(aimRows, "Smoothness", 62), 0, 100, 0, function(v) aimSmooth = v end, true, "aimSmooth")

addSection(aimRows, "FOV circle")
addToggle(newRow(aimRows, "FOV circle", 40), function(on) fovOn = on refreshFov() end, false, "fovCircle")
addSlider(newRow(aimRows, "Circle size", 62), 10, 150, FOV_RADIUS, function(v)
	FOV_RADIUS = v
	fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
end, true, "fovSize")
local fovColorRow = newRow(aimRows, "Circle color", ESP_CLOSED, true)
addColorDropdown(fovColorRow, WHITE, function(c) fovStroke.Color = c end, "fovColor")

addSection(aimRows, "Silent aim")
addToggle(newRow(aimRows, "Silent aim", 40), function(on)
	silent.on = on
	silent.refresh()
	if on and not silent.supported then toast("Silent aim needs an executor (hook functions)", false) end
end, false, "silentAim")
local silentSpotRow = newRow(aimRows, "Silent spot", 40)
local silentBtns = {}
local function setSilentSpot(name)
	silent.spot = name
	for n, b in pairs(silentBtns) do
		local sel = (n == name)
		tween(b, 0.2, { BackgroundColor3 = sel and WHITE or Color3.fromRGB(40, 40, 40), TextColor3 = sel and BLACK or INACTIVE })
	end
end
for i, n in ipairs({ "Head", "Torso" }) do
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0) b.Position = UDim2.new(1, -12 - (2 - i) * 64, 0, 9) b.Size = UDim2.fromOffset(58, 22)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) b.AutoButtonColor = false b.Text = n
	b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = INACTIVE b.Parent = silentSpotRow
	corner(b, 5) stroke(b, 0.6)
	b.Activated:Connect(function() setSilentSpot(n) end)
	silentBtns[n] = b
end
setSilentSpot("Head")
cfgItems.silentSpot = {
	kind = "string",
	get = function() return silent.spot end,
	set = function(n) if silentBtns[n] then setSilentSpot(n) end end,
}
addToggle(newRow(aimRows, "Silent FOV circle", 40), function(on) silent.fovOn = on silent.refresh() end, true, "silentFov")
addSlider(newRow(aimRows, "Silent FOV size", 62), 10, 500, 128, function(v) silent.setRadius(v) end, true, "silentFovSize")
addColorDropdown(newRow(aimRows, "Silent FOV color", ESP_CLOSED, true), WHITE, function(c) silent.stroke.Color = c end, "silentFovColor")

end -- end of AIM page scope

do -- (TRIGGER/RAGEBOT/CHARACTER/ESP pages scoped so its locals do not count toward the 200-local limit)
-- TRIGGER
local trigRows = makePage("TRIGGER")
addSection(trigRows, "Autoshoot")
local tr1 = newRow(trigRows, "Autoshoot", 40)
addToggle(tr1, function(on)
	triggerOn = on
	triggerSince = nil
end, false, "trigger")
local tr2 = newRow(trigRows, "Delay (ms)", 62)
addSlider(tr2, 10, 450, 50, function(v) triggerDelay = v / 1000 end, true, "triggerDelay")

-- RAGEBOT
local rageRows = makePage("RAGEBOT")
addSection(rageRows, "Ragebot")
local rr1 = newRow(rageRows, "Ragebot", 40)
addToggle(rr1, function(on)
	rageOn = on
	if not (rageOn or voidOn) then
		local _, _, h = getChar()
		rageReturn(h) -- if we're mid-flick, go back to the last location
		rageNext = 0
	end
end, false, "ragebot")
local rr3 = newRow(rageRows, "Void spam", 40)
addToggle(rr3, function(on)
	voidOn = on
	if not (rageOn or voidOn) then
		local _, _, h = getChar()
		rageReturn(h) -- back to where you were before the void spam took over
		rageNext = 0
	end
end, false, "voidSpam")
addToggle(newRow(rageRows, "Stay in place (desync)", 40), function(on)
	rageCfg.desync = on
	if not on then rageCfg.homeCF = nil end
end, true, "rageDesync")
addToggle(newRow(rageRows, "Auto equip gun", 40), function(on) rageCfg.equip = on end, true, "rageEquip")
addToggle(newRow(rageRows, "Prefer behind target", 40), function(on) rageCfg.behind = on end, true, "rageBehind")
addSlider(newRow(rageRows, "Shoot delay (ms)", 62), 0, 100, 25, function(v) RAGE_SHOOT_DELAY = v / 1000 end, true, "rageShootDelay")
addSection(rageRows, "Teleport")
local rr2 = newRow(rageRows, "Distance (studs)", 62)
addSlider(rr2, 1, 30, RAGE_DISTANCE, function(v) RAGE_DISTANCE = v end, true, "rageDistance")
local rrRate = newRow(rageRows, "Teleports per second", 62)
addSlider(rrRate, 5, 120, 60, function(v) rageCfg.rate = v end, true, "rageRate")
addSection(rageRows, "Targeting")
local rrPri = newRow(rageRows, "Target", 40)
local priBtns = {}
local function setPriority(name)
	rageCfg.hp = (name == "Lowest HP")
	rageCfg.pri = name
	for n, b in pairs(priBtns) do
		local sel = (n == name)
		tween(b, 0.2, { BackgroundColor3 = sel and WHITE or Color3.fromRGB(40, 40, 40), TextColor3 = sel and BLACK or INACTIVE })
	end
end
for i, n in ipairs({ "Nearest", "Lowest HP", "Crosshair" }) do
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0) b.Position = UDim2.new(1, -12 - (3 - i) * 74, 0, 9) b.Size = UDim2.fromOffset(68, 22)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) b.AutoButtonColor = false b.Text = n
	b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = INACTIVE b.Parent = rrPri
	corner(b, 6) stroke(b, 0.6)
	b.Activated:Connect(function() setPriority(n) end)
	priBtns[n] = b
end
setPriority("Nearest")
cfgItems.ragePriority = {
	kind = "string",
	get = function() return rageCfg.pri or (rageCfg.hp and "Lowest HP" or "Nearest") end,
	set = function(n) if priBtns[n] then setPriority(n) end end,
}
addToggle(newRow(rageRows, "Auto prediction (ping)", 40), function(on) rageCfg.auto = on end, true, "rageAutoPred")
local rrLead = newRow(rageRows, "Manual prediction (ms)", 62)
addSlider(rrLead, 0, 200, 60, function(v) rageCfg.lead = v / 1000 end, true, "ragePrediction")
local rr4 = newRow(rageRows, "Team check", 40)
addToggle(rr4, function(on)
	teamCheckOn = on
	if on and not toastMuted then task.delay(0.35, announceTeam) end
	local a = cfgItems.teamCheck -- keep the Aimbot dropdown's switch in step
	if a and a.get() ~= on then toastMuted = true a.set(on) toastMuted = false end
end, true, "rageTeamCheck")

-- CHARACTER
local charRows = makePage("CHARACTER")
addSection(charRows, "Movement")
local rc1 = newRow(charRows, "WalkSpeed", 62)
addToggle(rc1, function(on)
	wsOn = on
	if not on then local _, h = getChar() if h then h.WalkSpeed = DEFAULT_WALKSPEED end end
end, false, "walkSpeedOn")
addSlider(rc1, 10, 300, wsValue, function(v) wsValue = v end, false, "walkSpeed")
local rc2 = newRow(charRows, "Fly", 62)
addToggle(rc2, function(on)
	flyOn = on
	flyPad.Visible = on
	if not on then stopFly() end
end, false, "fly")
addSlider(rc2, 10, 100, flySpeed, function(v) flySpeed = v end, false, "flySpeed")
local rc3 = newRow(charRows, "Noclip", 40)
addToggle(rc3, setNoclip, false, "noclip")


-- ESP
local espRows = makePage("ESP")
local function espRow(name, key)
	local r = newRow(espRows, name, ESP_CLOSED, true)
	addColorDropdown(r, espColor[key], function(c) espColor[key] = c end, "esp_" .. key .. "_color")
	addToggle(r, function(on) espOn[key] = on end, false, "esp_" .. key)
end
addSection(espRows, "Boxes and lines")
espRow("2D Box", "box")
espRow("Skeleton", "skel")
espRow("Tracers", "tracer")
addSection(espRows, "Labels")
espRow("Name", "name")
espRow("Distance", "dist")
addSection(espRows, "Glow")
espRow("Highlights", "hl")

end -- end of TRIGGER/RAGEBOT/CHARACTER/ESP pages scope

-- SETTINGS
do -- VISUAL tab (scoped so these locals do not count toward the 200-local limit)
	local rows = makePage("VISUAL")
	addSection(rows, "World")
	local Lighting = game:GetService("Lighting")

	-- gray sky: swaps in the FPSBoost skybox, and puts the game's own sky back when turned off
	local sky, oldSkies = nil, {}
	local function FPSBoostSkybox()
		local s = Instance.new("Sky")
		s.Name = "FPSBoost"
		s.StarCount = 3000
		local tex = "rbxassetid://11457548274"
		s.SkyboxUp = tex
		s.SkyboxDn = tex
		s.SkyboxLf = tex
		s.SkyboxRt = tex
		s.SkyboxFt = tex
		s.SkyboxBk = tex
		s.MoonTextureId = "rbxassetid://6444320592"
		s.SunTextureId = "rbxassetid://8281961896"
		s.SunAngularSize = 0
		s.MoonAngularSize = 0
		s.Parent = Lighting
		return s
	end
	addToggle(newRow(rows, "Gray sky", 40), function(on)
		if sky then sky:Destroy() sky = nil end
		for _, o in ipairs(oldSkies) do pcall(function() o.Parent = Lighting end) end
		table.clear(oldSkies)
		if on then
			for _, o in ipairs(Lighting:GetChildren()) do
				if o:IsA("Sky") then
					table.insert(oldSkies, o)
					o.Parent = nil
				end
			end
			sky = FPSBoostSkybox()
		end
	end, false, "graySky")

	-- no textures
	local saved, conn = {}, nil
	local function set(o, prop, value)
		table.insert(saved, { o, prop, o[prop] })
		o[prop] = value
	end
	local function strip(o)
		if o:IsA("BasePart") and not o:IsA("Terrain") then
			set(o, "Material", Enum.Material.SmoothPlastic)
			if o:IsA("MeshPart") then set(o, "TextureID", "") end
		elseif o:IsA("Decal") then -- also covers Texture
			set(o, "Transparency", 1)
		elseif o:IsA("SpecialMesh") then
			set(o, "TextureId", "")
		elseif o:IsA("SurfaceAppearance") then
			set(o, "Parent", nil)
		end
	end
	addSection(rows, "Performance")
	addToggle(newRow(rows, "No textures", 40), function(on)
		if on then
			local mc = cfgItems.minecraft
			if mc and mc.get() then toastMuted = true mc.set(false) toastMuted = false end
			task.spawn(function()
				local n = 0
				for _, o in ipairs(workspace:GetDescendants()) do
					n += 1
					if n % 1500 == 0 then task.wait() end
					strip(o)
				end
			end)
			conn = workspace.DescendantAdded:Connect(function(o) task.defer(strip, o) end)
		else
			if conn then conn:Disconnect() conn = nil end
			local list = saved
			saved = {}
			task.spawn(function()
				for i, sv in ipairs(list) do
					if i % 1500 == 0 then task.wait() end
					pcall(function() sv[1][sv[2]] = sv[3] end)
				end
			end)
		end
	end, false, "noTextures")

	addSection(rows, "Look")
	-- blurry textures: lowers the texture detail (the graphics quality level), so surfaces turn soft and smeared.
	-- The screen itself is NOT blurred, the picture stays sharp. Level 1 = a little soft, 10 = as blurry as it gets.
	local blurAmount, blurOn, prevQuality, prevMesh = 7, false, nil, nil
	local function applyBlur()
		local ok, r = pcall(function() return settings().Rendering end)
		if not ok or not r then return end
		if blurOn then
			if prevQuality == nil then
				pcall(function() prevQuality = r.QualityLevel end)
				pcall(function() prevMesh = r.MeshPartDetailLevel end)
			end
			pcall(function() r.QualityLevel = Enum.QualityLevel:FromValue(math.clamp(11 - blurAmount, 1, 10)) end)
			pcall(function() r.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level04 end)
		elseif prevQuality ~= nil then
			pcall(function() r.QualityLevel = prevQuality end)
			pcall(function() if prevMesh then r.MeshPartDetailLevel = prevMesh end end)
			prevQuality, prevMesh = nil, nil
		end
	end
	addToggle(newRow(rows, "Blurry textures", 40), function(on)
		blurOn = on
		applyBlur()
	end, false, "blurry")
	addSlider(newRow(rows, "Blur level", 62), 1, 10, 7, function(v)
		blurAmount = v
		if blurOn then applyBlur() end
	end, true, "blurAmount")

	-- stretch res: squashes the picture vertically so everything looks wider, like a stretched 4:3 screen.
	-- It is applied last each frame, after the aimbot, so the aimbot still keeps the target in the middle.
	local stretchOn, stretchAmount = false, 0.75
	RunService:BindToRenderStep("LuianStretch", Enum.RenderPriority.Last.Value, function()
		if not stretchOn then return end
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, stretchAmount, 0, 0, 0, 1)
	end)
	addToggle(newRow(rows, "Stretch res", 40), function(on) stretchOn = on end, false, "stretchRes")
	addSlider(newRow(rows, "Stretch amount (%)", 62), 40, 100, 75, function(v) stretchAmount = v / 100 end, true, "stretchAmount")

	-- minecraft textures: every block gets a blocky game material picked from its color (green = grass, gray = stone,
	-- brown = planks, yellow = sand, red = brick). Players and bots are left alone. Turning it off puts everything back.
	local mcSaved, mcConn = {}, nil
	local function inCharacter(o)
		local m = o:FindFirstAncestorOfClass("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then return true end
			m = m:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local function mcMaterial(c)
		local h, sat, v = c:ToHSV()
		if sat < 0.2 then return v > 0.85 and Enum.Material.Concrete or Enum.Material.Cobblestone end
		if h >= 0.2 and h <= 0.46 then return Enum.Material.Grass end
		if h < 0.04 or h > 0.92 then return Enum.Material.Brick end
		if h < 0.13 then return v < 0.65 and Enum.Material.WoodPlanks or Enum.Material.Sand end
		if h < 0.2 then return Enum.Material.Sand end
		return Enum.Material.Cobblestone
	end
	local function mcApply(o)
		if o:IsA("BasePart") and not o:IsA("Terrain") and not inCharacter(o) then
			table.insert(mcSaved, { o, "Material", o.Material })
			o.Material = mcMaterial(o.Color)
		end
	end
	addToggle(newRow(rows, "Minecraft textures", 40), function(on)
		if on then
			local nt = cfgItems.noTextures -- the two looks would fight over materials
			if nt and nt.get() then toastMuted = true nt.set(false) toastMuted = false end
			task.spawn(function()
				local n = 0
				for _, o in ipairs(workspace:GetDescendants()) do
					n += 1
					if n % 1500 == 0 then task.wait() end
					mcApply(o)
				end
			end)
			mcConn = workspace.DescendantAdded:Connect(function(o) task.defer(mcApply, o) end)
		else
			if mcConn then mcConn:Disconnect() mcConn = nil end
			local list = mcSaved
			mcSaved = {}
			task.spawn(function()
				for i, sv in ipairs(list) do
					if i % 1500 == 0 then task.wait() end
					pcall(function() sv[1][sv[2]] = sv[3] end)
				end
			end)
		end
	end, false, "minecraft")
end

---------------------------------------------------------------- MISC tab: crosshair + developer admin (explorer)
do
	local rows = makePage("MISC")

	-------- crosshair: a crosshair in the middle of the screen that works as your cursor
	local xh = { on = false, size = 10, thick = 2, gap = 4, dot = false, lock = true, color = WHITE }
	local xhGui = Instance.new("ScreenGui")
	xhGui.Name = "LuianCrosshair" xhGui.ResetOnSpawn = false xhGui.IgnoreGuiInset = true xhGui.DisplayOrder = 998
	xhGui.Enabled = false xhGui.Parent = player:WaitForChild("PlayerGui")
	local xhCenter = Instance.new("Frame")
	xhCenter.AnchorPoint = Vector2.new(0.5, 0.5) xhCenter.Position = UDim2.fromScale(0.5, 0.5)
	xhCenter.Size = UDim2.fromOffset(0, 0) xhCenter.BackgroundTransparency = 1 xhCenter.Parent = xhGui
	local xhBits = {}
	for i, a in ipairs({ Vector2.new(1, 0.5), Vector2.new(0, 0.5), Vector2.new(0.5, 1), Vector2.new(0.5, 0), Vector2.new(0.5, 0.5) }) do
		local f = Instance.new("Frame")
		f.AnchorPoint = a f.BorderSizePixel = 0 f.BackgroundColor3 = WHITE f.Parent = xhCenter
		local st = Instance.new("UIStroke") st.Color = BLACK st.Thickness = 1 st.Transparency = 0.2 st.Parent = f
		xhBits[i] = f
	end
	local function layoutXh()
		local sz, t, g = xh.size, xh.thick, xh.gap
		xhBits[1].Position = UDim2.fromOffset(-g, 0) xhBits[1].Size = UDim2.fromOffset(sz, t)
		xhBits[2].Position = UDim2.fromOffset(g, 0) xhBits[2].Size = UDim2.fromOffset(sz, t)
		xhBits[3].Position = UDim2.fromOffset(0, -g) xhBits[3].Size = UDim2.fromOffset(t, sz)
		xhBits[4].Position = UDim2.fromOffset(0, g) xhBits[4].Size = UDim2.fromOffset(t, sz)
		xhBits[5].Position = UDim2.fromOffset(0, 0) xhBits[5].Size = UDim2.fromOffset(t + 1, t + 1)
		xhBits[5].Visible = xh.dot
		for _, f in ipairs(xhBits) do f.BackgroundColor3 = xh.color end
	end
	layoutXh()

	-- while the crosshair is on and the menu is closed, the mouse is locked to the middle of the screen
	do
		local locked, prevBehavior = false, Enum.MouseBehavior.Default
		RunService.RenderStepped:Connect(function()
			local want = xh.on and xh.lock and not visible and not loading and not UIS:GetFocusedTextBox()
			if want then
				if not locked then
					locked = true
					prevBehavior = UIS.MouseBehavior
				end
				if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end
				UIS.MouseIconEnabled = false
			elseif locked then
				locked = false
				UIS.MouseBehavior = prevBehavior
				UIS.MouseIconEnabled = true
			end
		end)
	end

	addSection(rows, "Crosshair")
	addToggle(newRow(rows, "Crosshair", 40), function(on) xh.on = on xhGui.Enabled = on end, false, "crosshair")
	addToggle(newRow(rows, "Lock mouse to center", 40), function(on) xh.lock = on end, true, "xhLock")
	addToggle(newRow(rows, "Center dot", 40), function(on) xh.dot = on layoutXh() end, false, "xhDot")
	addSlider(newRow(rows, "Size", 62), 2, 40, 10, function(v) xh.size = v layoutXh() end, true, "xhSize")
	addSlider(newRow(rows, "Thickness", 62), 1, 8, 2, function(v) xh.thick = v layoutXh() end, true, "xhThick")
	addSlider(newRow(rows, "Gap", 62), 0, 24, 4, function(v) xh.gap = v layoutXh() end, true, "xhGap")
	addColorDropdown(newRow(rows, "Color", ESP_CLOSED, true), WHITE, function(c) xh.color = c layoutXh() end, "xhColor")

	-------- developer admin: an explorer window to browse the game's files
	addSection(rows, "Wall bang")
	addToggle(newRow(rows, "Wall bang", 40), function(on)
		silent.wall = on
		if on and not silent.supported then toast("Wall bang needs an executor (hook functions)", false) end
	end, false, "wallbang")
	local wbNote = label(newRow(rows, "", 46), "Your shots pass through walls and only hit players and bots. Works with guns that fire rays or bullet parts.", 11, Enum.Font.Gotham, GRAY)
	wbNote.Position = UDim2.fromOffset(12, 6) wbNote.Size = UDim2.new(1, -24, 1, -12)
	wbNote.TextWrapped = true wbNote.TextXAlignment = Enum.TextXAlignment.Left wbNote.TextYAlignment = Enum.TextYAlignment.Top

	addSection(rows, "Developer admin")
	local daRow = newRow(rows, "Developer admin", 40)
	local daNote = label(newRow(rows, "", 58), "Opens an explorer: browse the folders, models, scripts and values your client can see, with their properties.", 11, Enum.Font.Gotham, GRAY)
	daNote.Position = UDim2.fromOffset(12, 6) daNote.Size = UDim2.new(1, -24, 1, -12)
	daNote.TextWrapped = true daNote.TextXAlignment = Enum.TextXAlignment.Left daNote.TextYAlignment = Enum.TextYAlignment.Top

	local dv = {} -- explorer pieces live in a table so they do not eat into the 200-local limit
	dv.open = {}
	dv.selected = nil
	dv.token = 0

	dv.win = Instance.new("Frame")
	dv.win.Name = "DevAdmin" dv.win.AnchorPoint = Vector2.new(0.5, 0.5) dv.win.Position = UDim2.fromScale(0.5, 0.5)
	dv.win.Size = UDim2.fromOffset(540, 380) dv.win.BackgroundColor3 = BLACK dv.win.Visible = false dv.win.ZIndex = 30 dv.win.Parent = gui
	corner(dv.win, 7) stroke(dv.win, 0.5)
	dv.scale = Instance.new("UIScale") dv.scale.Parent = dv.win

	dv.bar = Instance.new("Frame")
	dv.bar.Size = UDim2.new(1, 0, 0, 30) dv.bar.BackgroundTransparency = 1 dv.bar.Parent = dv.win
	local dTitle = label(dv.bar, "Developer admin", 14, Enum.Font.GothamBold)
	dTitle.Position = UDim2.fromOffset(12, 5) dTitle.Size = UDim2.fromOffset(200, 20) dTitle.TextXAlignment = Enum.TextXAlignment.Left
	local dSub = label(dv.bar, "explorer", 11, Enum.Font.Gotham, GRAY)
	dSub.Position = UDim2.fromOffset(122, 8) dSub.Size = UDim2.fromOffset(100, 16) dSub.TextXAlignment = Enum.TextXAlignment.Left
	local dClose = Instance.new("TextButton")
	dClose.AnchorPoint = Vector2.new(1, 0) dClose.Position = UDim2.new(1, -8, 0, 4) dClose.Size = UDim2.fromOffset(22, 22)
	dClose.BackgroundColor3 = Color3.fromRGB(30, 30, 30) dClose.Text = "X" dClose.Font = Enum.Font.GothamBlack dClose.TextSize = 11
	dClose.TextColor3 = GRAY dClose.AutoButtonColor = false dClose.Parent = dv.bar
	corner(dClose, 5)
	dClose.MouseEnter:Connect(function() tween(dClose, 0.15, { BackgroundColor3 = WHITE, TextColor3 = BLACK }) end)
	dClose.MouseLeave:Connect(function() tween(dClose, 0.2, { BackgroundColor3 = Color3.fromRGB(30, 30, 30), TextColor3 = GRAY }) end)

	-- search box
	dv.search = Instance.new("TextBox")
	dv.search.Position = UDim2.fromOffset(8, 34) dv.search.Size = UDim2.fromOffset(250, 24)
	dv.search.BackgroundColor3 = Color3.fromRGB(26, 26, 26) dv.search.TextColor3 = WHITE dv.search.PlaceholderText = "Search by name..."
	dv.search.PlaceholderColor3 = GRAY dv.search.Text = "" dv.search.Font = Enum.Font.Gotham dv.search.TextSize = 12
	dv.search.ClearTextOnFocus = false dv.search.TextXAlignment = Enum.TextXAlignment.Left dv.search.Parent = dv.win
	corner(dv.search, 5) stroke(dv.search, 0.7)
	local sp = Instance.new("UIPadding") sp.PaddingLeft = UDim.new(0, 8) sp.Parent = dv.search

	local function panel(x, w)
		local f = Instance.new("ScrollingFrame")
		f.Position = UDim2.fromOffset(x, 64) f.Size = w f.BackgroundColor3 = Color3.fromRGB(10, 10, 10) f.BorderSizePixel = 0
		f.ScrollBarThickness = 3 f.ScrollBarImageColor3 = GRAY f.CanvasSize = UDim2.new() f.AutomaticCanvasSize = Enum.AutomaticSize.Y
		f.Parent = dv.win
		corner(f, 5) stroke(f, 0.85)
		return f
	end
	dv.tree = panel(8, UDim2.new(0, 250, 1, -72))
	dv.info = panel(266, UDim2.new(1, -274, 1, -72))
	do
		local tl = Instance.new("UIListLayout") tl.SortOrder = Enum.SortOrder.LayoutOrder tl.Parent = dv.tree
		local ip = Instance.new("UIPadding")
		ip.PaddingLeft = UDim.new(0, 8) ip.PaddingTop = UDim.new(0, 6) ip.PaddingRight = UDim.new(0, 8) ip.Parent = dv.info
	end
	dv.text = label(dv.info, "Select something on the left.", 11, Enum.Font.Code, Color3.fromRGB(210, 210, 210))
	dv.text.Size = UDim2.new(1, 0, 0, 0) dv.text.AutomaticSize = Enum.AutomaticSize.Y dv.text.TextWrapped = true
	dv.text.TextXAlignment = Enum.TextXAlignment.Left dv.text.TextYAlignment = Enum.TextYAlignment.Top

	local function esc(t) return (tostring(t):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local PROPS = { "Position", "Size", "Anchored", "CanCollide", "Transparency", "Material", "Color", "Value", "Text", "Visible",
		"Enabled", "Disabled", "SoundId", "Volume", "Health", "MaxHealth", "WalkSpeed", "MeshId", "TextureID", "Image", "AssetId" }

	function dv.describe(inst)
		local L = { "Name:     " .. inst.Name, "Class:    " .. inst.ClassName, "Path:     " .. inst:GetFullName() }
		local okK, kids = pcall(inst.GetChildren, inst)
		table.insert(L, "Children: " .. (okK and #kids or "?"))
		table.insert(L, "")
		for _, pn in ipairs(PROPS) do
			local ok, v = pcall(function() return inst[pn] end)
			if ok and v ~= nil and typeof(v) ~= "function" then
				table.insert(L, string.format("%-13s %s", pn, tostring(v)))
			end
		end
		local attrs = inst:GetAttributes()
		if next(attrs) then
			table.insert(L, "")
			table.insert(L, "Attributes")
			for k, v in pairs(attrs) do table.insert(L, "  " .. k .. " = " .. tostring(v)) end
		end
		if inst:IsA("LuaSourceContainer") then
			table.insert(L, "")
			table.insert(L, "This is a script. Press Source to try to read it.")
		end
		return table.concat(L, "\n")
	end

	-- tree rows
	local MAXROWS = 500
	function dv.refresh(results)
		for _, c in ipairs(dv.tree:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local count = 0
		local function addNode(inst, depth)
			count += 1
			local okK, kids = pcall(inst.GetChildren, inst)
			local hasKids = okK and #kids > 0
			local b = Instance.new("TextButton")
			b.LayoutOrder = count b.Size = UDim2.new(1, 0, 0, 20) b.AutoButtonColor = false b.RichText = true
			b.BackgroundColor3 = Color3.fromRGB(55, 55, 55) b.BackgroundTransparency = (inst == dv.selected) and 0 or 1
			b.Font = Enum.Font.Gotham b.TextSize = 12 b.TextColor3 = WHITE b.TextXAlignment = Enum.TextXAlignment.Left
			b.Text = (hasKids and (dv.open[inst] and "v  " or ">  ") or "    ") .. esc(inst.Name)
				.. '  <font color="#777777">' .. inst.ClassName .. "</font>"
			b.Parent = dv.tree
			local pd = Instance.new("UIPadding") pd.PaddingLeft = UDim.new(0, 4 + (results and 0 or depth * 12)) pd.Parent = b
			b.Activated:Connect(function()
				dv.selected = inst
				if hasKids and not results then dv.open[inst] = not dv.open[inst] end
				dv.text.Text = dv.describe(inst)
				dv.refresh(results)
			end)
			return kids, hasKids
		end
		local function walk(inst, depth)
			if count >= MAXROWS then return end
			local kids, hasKids = addNode(inst, depth)
			if hasKids and dv.open[inst] then
				table.sort(kids, function(a, b) return a.Name:lower() < b.Name:lower() end)
				for _, k in ipairs(kids) do
					if count >= MAXROWS then break end
					walk(k, depth + 1)
				end
			end
		end
		if results then
			for _, inst in ipairs(results) do
				if count >= MAXROWS then break end
				addNode(inst, 0)
			end
		else
			local roots = game:GetChildren()
			table.sort(roots, function(a, b) return a.Name:lower() < b.Name:lower() end)
			for _, r in ipairs(roots) do walk(r, 0) end
		end
		if count >= MAXROWS then
			local more = label(dv.tree, "  list cut at " .. MAXROWS .. " rows - use the search box", 11, Enum.Font.Gotham, GRAY)
			more.LayoutOrder = count + 1 more.Size = UDim2.new(1, 0, 0, 20) more.TextXAlignment = Enum.TextXAlignment.Left
		end
	end

	-- search (runs after you stop typing)
	local function runSearch()
		local q = string.lower(dv.search.Text)
		dv.token += 1
		local my = dv.token
		if q == "" then dv.refresh(nil) return end
		task.spawn(function()
			local found, n = {}, 0
			local ok, all = pcall(function() return game:GetDescendants() end)
			if not ok then return end
			for _, d in ipairs(all) do
				n += 1
				if n % 4000 == 0 then
					task.wait()
					if dv.token ~= my then return end
				end
				if #found < MAXROWS and string.find(string.lower(d.Name), q, 1, true) then table.insert(found, d) end
			end
			if dv.token == my then dv.refresh(found) end
		end)
	end
	dv.search:GetPropertyChangedSignal("Text"):Connect(function()
		local my = dv.token + 1
		dv.token = my
		task.delay(0.4, function()
			if dv.token == my then runSearch() end
		end)
	end)

	-- buttons: copy path / print / source
	local function dBtn(text, x)
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(x, 34) b.Size = UDim2.fromOffset(78, 24) b.BackgroundColor3 = Color3.fromRGB(36, 36, 36)
		b.AutoButtonColor = false b.Text = text b.Font = Enum.Font.GothamBold b.TextSize = 11 b.TextColor3 = WHITE b.Parent = dv.win
		corner(b, 5) stroke(b, 0.7)
		b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = Color3.fromRGB(60, 60, 60) }) end)
		b.MouseLeave:Connect(function() tween(b, 0.2, { BackgroundColor3 = Color3.fromRGB(36, 36, 36) }) end)
		return b
	end
	dBtn("Copy path", 266).Activated:Connect(function()
		if not dv.selected then return end
		local path = dv.selected:GetFullName()
		local clip = setclipboard or toclipboard
		if clip then
			pcall(clip, path)
			toast("Path copied", true)
		else
			print("[LuianHUB] " .. path)
			toast("No clipboard here - path printed to Output", false)
		end
	end)
	dBtn("Print", 350).Activated:Connect(function()
		if not dv.selected then return end
		print("[LuianHUB] " .. dv.selected:GetFullName() .. "\n" .. dv.describe(dv.selected))
		toast("Printed to Output", true)
	end)
	dBtn("Source", 434).Activated:Connect(function()
		local inst = dv.selected
		if not inst then return end
		if not inst:IsA("LuaSourceContainer") then dv.text.Text = "Select a script first." return end
		local dec = decompile
		if not dec then
			dv.text.Text = "Reading script code needs an executor with a decompile function. Server scripts are never sent to your client."
			return
		end
		local ok, src = pcall(dec, inst)
		if not ok or type(src) ~= "string" or src == "" then
			dv.text.Text = "Could not read this script (server scripts are not available to the client)."
			return
		end
		if #src > 9000 then src = string.sub(src, 1, 9000) .. "\n-- cut: " .. (#src - 9000) .. " more characters" end
		dv.text.Text = inst:GetFullName() .. "\n\n" .. src
	end)

		-------- console: logs what the game sends and receives (remotes) and lists the scripts it can read
	do
		for _, c in ipairs(dv.win:GetChildren()) do
			if c:IsA("GuiObject") and c ~= dv.bar then c.Name = "EX" end -- explorer pieces (hidden in console mode)
		end
		dSub.Visible = false

		dv.entries, dv.paused, dv.started, dv.nextId, dv.budget, dv.mode = {}, false, false, 0, 40, "ex"
		dv.t0 = os.clock()
		dv.filter = ""

		local function ser(v, d)
			local t = typeof(v)
			if t == "string" then
				local str = v
				if #str > 80 then str = string.sub(str, 1, 80) .. "..." end
				return '"' .. str .. '"'
			elseif t == "table" then
				if d >= 2 then return "{...}" end
				local parts, n = {}, 0
				for k, x in pairs(v) do
					n += 1
					if n > 8 then table.insert(parts, "...") break end
					table.insert(parts, (type(k) == "number" and "" or tostring(k) .. "=") .. ser(x, d + 1))
				end
				return "{" .. table.concat(parts, ", ") .. "}"
			elseif t == "Instance" then
				return v.ClassName .. ":" .. v.Name
			end
			return tostring(v)
		end
		local function preview(args)
			local parts = {}
			for i = 1, args.n do
				local ok, str = pcall(ser, args[i], 0)
				table.insert(parts, ok and str or "?")
			end
			local joined = table.concat(parts, ", ")
			if #joined > 90 then joined = string.sub(joined, 1, 90) .. "..." end
			return joined
		end

		-- mode switch (Explorer / Console) in the title bar
		local function modeBtn(text, x)
			local b = Instance.new("TextButton")
			b.Position = UDim2.fromOffset(x, 5) b.Size = UDim2.fromOffset(62, 20) b.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
			b.AutoButtonColor = false b.Text = text b.Font = Enum.Font.GothamBold b.TextSize = 11 b.TextColor3 = GRAY b.Parent = dv.bar
			corner(b, 5)
			return b
		end
		dv.mEx, dv.mCon = modeBtn("Explorer", 150), modeBtn("Console", 216)

		-- console widgets
		local function cBtn(text, x, w)
			local b = Instance.new("TextButton")
			b.Name = "CON" b.Visible = false
			b.Position = UDim2.fromOffset(x, 34) b.Size = UDim2.fromOffset(w, 24) b.BackgroundColor3 = Color3.fromRGB(36, 36, 36)
			b.AutoButtonColor = false b.Text = text b.Font = Enum.Font.GothamBold b.TextSize = 11 b.TextColor3 = WHITE b.Parent = dv.win
			corner(b, 5) stroke(b, 0.7)
			b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = Color3.fromRGB(60, 60, 60) }) end)
			b.MouseLeave:Connect(function() tween(b, 0.2, { BackgroundColor3 = Color3.fromRGB(36, 36, 36) }) end)
			return b
		end
		dv.fbox = Instance.new("TextBox")
		dv.fbox.Name = "CON" dv.fbox.Visible = false
		dv.fbox.Position = UDim2.fromOffset(8, 34) dv.fbox.Size = UDim2.fromOffset(132, 24)
		dv.fbox.BackgroundColor3 = Color3.fromRGB(26, 26, 26) dv.fbox.TextColor3 = WHITE dv.fbox.PlaceholderText = "Filter..."
		dv.fbox.PlaceholderColor3 = GRAY dv.fbox.Text = "" dv.fbox.Font = Enum.Font.Gotham dv.fbox.TextSize = 12
		dv.fbox.ClearTextOnFocus = false dv.fbox.TextXAlignment = Enum.TextXAlignment.Left dv.fbox.Parent = dv.win
		corner(dv.fbox, 5) stroke(dv.fbox, 0.7)
		local fp = Instance.new("UIPadding") fp.PaddingLeft = UDim.new(0, 8) fp.Parent = dv.fbox
		local bPause = cBtn("Pause", 146, 56)
		local bClear = cBtn("Clear", 206, 56)
		local bCopy = cBtn("Copy all", 266, 62)
		local bSrc = cBtn("Source", 332, 56)
		local bScripts = cBtn("Scripts", 392, 60)
		dv.hookNote = label(dv.win, "", 10, Enum.Font.Gotham, GRAY)
		dv.hookNote.Name = "CON" dv.hookNote.Visible = false dv.hookNote.Position = UDim2.fromOffset(456, 34)
		dv.hookNote.Size = UDim2.fromOffset(76, 24) dv.hookNote.TextXAlignment = Enum.TextXAlignment.Left dv.hookNote.TextWrapped = true

		dv.conList = panel(8, UDim2.new(0, 300, 1, -72))
		dv.conList.Name = "CON" dv.conList.Visible = false
		dv.conInfo = panel(316, UDim2.new(1, -324, 1, -72))
		dv.conInfo.Name = "CON" dv.conInfo.Visible = false
		do
			local ll = Instance.new("UIListLayout") ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = dv.conList
			local ip2 = Instance.new("UIPadding")
			ip2.PaddingLeft = UDim.new(0, 8) ip2.PaddingTop = UDim.new(0, 6) ip2.PaddingRight = UDim.new(0, 8) ip2.Parent = dv.conInfo
		end
		dv.conText = label(dv.conInfo, "Calls the game makes to the server (and what it gets back) show up here. Click a line for details.", 11, Enum.Font.Code, Color3.fromRGB(210, 210, 210))
		dv.conText.Size = UDim2.new(1, 0, 0, 0) dv.conText.AutomaticSize = Enum.AutomaticSize.Y dv.conText.TextWrapped = true
		dv.conText.TextXAlignment = Enum.TextXAlignment.Left dv.conText.TextYAlignment = Enum.TextYAlignment.Top

		function dv.setMode(m)
			dv.mode = m
			for _, c in ipairs(dv.win:GetChildren()) do
				if c.Name == "EX" then c.Visible = (m == "ex") elseif c.Name == "CON" then c.Visible = (m == "con") end
			end
			tween(dv.mEx, 0.2, { BackgroundColor3 = m == "ex" and WHITE or Color3.fromRGB(30, 30, 30), TextColor3 = m == "ex" and BLACK or GRAY })
			tween(dv.mCon, 0.2, { BackgroundColor3 = m == "con" and WHITE or Color3.fromRGB(30, 30, 30), TextColor3 = m == "con" and BLACK or GRAY })
			if m == "con" then dv.startLogging() end
		end
		dv.mEx.Activated:Connect(function() dv.setMode("ex") end)
		dv.mCon.Activated:Connect(function() dv.setMode("con") end)

		-- reading a script (needs an executor with decompile)
		local function readSource(scr)
			if not scr then return "No script known for this entry." end
			if typeof(scr) ~= "Instance" then return "Script: " .. tostring(scr) end
			if not scr:IsA("LuaSourceContainer") then return scr:GetFullName() end
			local dec = decompile
			if not dec then return scr:GetFullName() .. "\n\nReading script code needs an executor with a decompile function." end
			local ok, src = pcall(dec, scr)
			if not ok or type(src) ~= "string" or src == "" then
				return scr:GetFullName() .. "\n\nCould not read this script (server scripts are never sent to your client)."
			end
			if #src > 9000 then src = string.sub(src, 1, 9000) .. "\n-- cut: " .. (#src - 9000) .. " more characters" end
			return scr:GetFullName() .. "\n\n" .. src
		end

		local function matches(e)
			return dv.filter == "" or string.find(e.plain, dv.filter, 1, true) ~= nil
		end
		function dv.select(e)
			dv.selE = e
			for _, x in ipairs(dv.entries) do
				if x.row then x.row.BackgroundTransparency = (x == e) and 0 or 1 end
			end
			dv.conText.Text = e.detail()
		end
		-- adds one line to the console
		function dv.add(kind, name, plain, detail, scr, dim)
			dv.nextId += 1
			local e = { id = dv.nextId, plain = string.lower(plain), detail = detail, script = scr }
			local list = dv.conList
			local atBottom = list.CanvasPosition.Y + list.AbsoluteWindowSize.Y >= list.AbsoluteCanvasSize.Y - 30
			local b = Instance.new("TextButton")
			b.LayoutOrder = e.id b.Size = UDim2.new(1, 0, 0, 18) b.AutoButtonColor = false b.RichText = true
			b.BackgroundColor3 = Color3.fromRGB(55, 55, 55) b.BackgroundTransparency = 1
			b.Font = Enum.Font.Code b.TextSize = 11 b.TextColor3 = dim and GRAY or WHITE b.TextXAlignment = Enum.TextXAlignment.Left
			b.TextTruncate = Enum.TextTruncate.AtEnd
			b.Text = string.format('<font color="#777777">%6.2f</font>  <b>%s</b>  %s', os.clock() - dv.t0, kind, esc(name) .. "  " .. esc(plain))
			b.Visible = matches(e)
			b.Parent = list
			local pd = Instance.new("UIPadding") pd.PaddingLeft = UDim.new(0, 5) pd.Parent = b
			b.Activated:Connect(function() dv.select(e) end)
			e.row = b
			table.insert(dv.entries, e)
			if #dv.entries > 400 then
				local old = table.remove(dv.entries, 1)
				if old.row then old.row:Destroy() end
			end
			if atBottom then
				task.defer(function() list.CanvasPosition = Vector2.new(0, list.AbsoluteCanvasSize.Y) end)
			end
			return e
		end
		-- a remote call (outgoing FireServer / InvokeServer, or incoming OnClientEvent)
		function dv.log(kind, remote, args, caller)
			if dv.paused then return end
			if dv.budget <= 0 then return end
			dv.budget -= 1
			local ok, name = pcall(function() return remote.Name end)
			name = ok and name or "?"
			local prev = preview(args)
			dv.add(kind, name, prev, function()
				local L = { "Time:    " .. string.format("%.2f", os.clock() - dv.t0), "Type:    " .. kind }
				pcall(function()
					table.insert(L, "Remote:  " .. remote:GetFullName())
					table.insert(L, "Class:   " .. remote.ClassName)
				end)
				table.insert(L, "Caller:  " .. ((typeof(caller) == "Instance") and caller:GetFullName() or "unknown"))
				table.insert(L, "")
				table.insert(L, "Arguments (" .. args.n .. ")")
				for i = 1, args.n do
					local okS, str = pcall(ser, args[i], 0)
					table.insert(L, "  [" .. i .. "] " .. (okS and str or "?") .. "   (" .. typeof(args[i]) .. ")")
				end
				if typeof(caller) == "Instance" then
					table.insert(L, "")
					table.insert(L, "Press Source to read the script that sent this.")
				end
				return table.concat(L, "\n")
			end, caller, kind == "OnClientEvent")
		end

		function dv.startLogging()
			if dv.started then return end
			dv.started = true
			local hooked = false
			if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
				and type(checkcaller) == "function" and type(newcclosure) == "function" then
				hooked = pcall(function()
					local oldNC
					oldNC = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
						local m = getnamecallmethod()
						if (m == "FireServer" or m == "InvokeServer") and not dv.paused and not checkcaller() then
							local ok, cn = pcall(function() return self.ClassName end)
							if ok and (cn == "RemoteEvent" or cn == "RemoteFunction") then
								local args = table.pack(...)
								local cs = type(getcallingscript) == "function" and getcallingscript() or nil
								task.defer(dv.log, m, self, args, cs)
								if type(setnamecallmethod) == "function" then setnamecallmethod(m) end
							end
						end
						return oldNC(self, ...)
					end))
				end)
			end
			dv.hookNote.Text = hooked and "sent + received" or "received only (no hook)"
			RunService.Heartbeat:Connect(function() dv.budget = 40 end) -- at most 40 new lines per frame
			local function watch(r)
				if r.ClassName == "RemoteEvent" then
					r.OnClientEvent:Connect(function(...)
						if not dv.paused then dv.log("OnClientEvent", r, table.pack(...), nil) end
					end)
				end
			end
			task.spawn(function()
				local n = 0
				for _, d in ipairs(game:GetDescendants()) do
					n += 1
					if n % 2000 == 0 then task.wait() end
					pcall(watch, d)
				end
			end)
			game.DescendantAdded:Connect(function(d) pcall(watch, d) end)
			dv.add("info", "console started", hooked and "outgoing and incoming remotes are logged" or "this environment cannot hook outgoing calls, only incoming ones are logged", function()
				return "Remote calls are logged here: what your client sends to the server (FireServer / InvokeServer) and what the server sends back (OnClientEvent).\n\nPress Scripts to list the scripts your client can read."
			end, nil, true)
		end

		dv.fbox:GetPropertyChangedSignal("Text"):Connect(function()
			dv.filter = string.lower(dv.fbox.Text)
			for _, e in ipairs(dv.entries) do
				if e.row then e.row.Visible = matches(e) end
			end
		end)
		bPause.Activated:Connect(function()
			dv.paused = not dv.paused
			bPause.Text = dv.paused and "Resume" or "Pause"
			bPause.TextColor3 = dv.paused and Color3.fromRGB(255, 255, 255) or WHITE
		end)
		bClear.Activated:Connect(function()
			for _, e in ipairs(dv.entries) do if e.row then e.row:Destroy() end end
			table.clear(dv.entries)
			dv.selE = nil
			dv.conText.Text = "Cleared."
		end)
		bCopy.Activated:Connect(function()
			local L = {}
			for _, e in ipairs(dv.entries) do table.insert(L, e.plain) end
			local clip = setclipboard or toclipboard
			if clip then pcall(clip, table.concat(L, "\n")) toast("Console copied", true)
			else print(table.concat(L, "\n")) toast("No clipboard here - printed to Output", false) end
		end)
		bSrc.Activated:Connect(function()
			local e = dv.selE
			if not e then dv.conText.Text = "Click a line first." return end
			dv.conText.Text = readSource(e.script)
		end)
		-- lists every script the client can see; click one to read it
		bScripts.Activated:Connect(function()
			task.spawn(function()
				local list = {}
				if type(getscripts) == "function" then
					local ok, r = pcall(getscripts)
					if ok and type(r) == "table" then list = r end
				end
				if #list == 0 then
					local n = 0
					for _, d in ipairs(game:GetDescendants()) do
						n += 1
						if n % 3000 == 0 then task.wait() end
						if d:IsA("LocalScript") or d:IsA("ModuleScript") then table.insert(list, d) end
					end
				end
				dv.add("info", "scripts", #list .. " scripts found", function() return #list .. " scripts the client can read. Click one below, then press Source to read it." end, nil, true)
				for i, scr in ipairs(list) do
					if i > 300 then break end
					local okN, path = pcall(function() return scr:GetFullName() end)
					path = okN and path or tostring(scr)
					local cls = (typeof(scr) == "Instance") and scr.ClassName or "script"
					dv.add("script", cls, path, function() return readSource(scr) end, scr, false)
				end
			end)
		end)
	end

	-- window: open / close with a small pop, drag by the title bar
	addToggle(daRow, function(on)
		if on then
			dv.win.Visible = true
			dv.scale.Scale = 0.92
			tween(dv.scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			dv.refresh(nil)
			dv.setMode(dv.mode)
		else
			dv.win.Visible = false
		end
	end, false, "devAdmin")
	dClose.Activated:Connect(function() cfgItems.devAdmin.set(false) end)
	do
		local drag, dStart, dPos
		dv.bar.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				drag, dStart, dPos = true, i.Position, dv.win.Position
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - dStart
				dv.win.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset + d.X, dPos.Y.Scale, dPos.Y.Offset + d.Y)
			end
		end)
		UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
		end)
	end
end

local setRows = makePage("SETTINGS")
addSection(setRows, "Interface")
local rs3 = newRow(setRows, "Menu key", 40)
local keyLbl = label(rs3, showMobileUI and "LH button" or "RightShift", 13, Enum.Font.Gotham, GRAY)
keyLbl.AnchorPoint = Vector2.new(1, 0) keyLbl.Position = UDim2.new(1, -12, 0, 10)
keyLbl.Size = UDim2.fromOffset(120, 20) keyLbl.TextXAlignment = Enum.TextXAlignment.Right

---------------------------------------------------------------- device spoofer (client side only)
do
	local PROFILES = {
		PC = {
			TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, GamepadEnabled = false,
			LastInputType = Enum.UserInputType.Keyboard, platform = Enum.Platform.Windows, tenFoot = false,
		},
		Mobile = {
			TouchEnabled = true, KeyboardEnabled = false, MouseEnabled = false, GamepadEnabled = false,
			LastInputType = Enum.UserInputType.Touch, platform = Enum.Platform.IOS, tenFoot = false,
		},
		Controller = {
			TouchEnabled = false, KeyboardEnabled = false, MouseEnabled = false, GamepadEnabled = true,
			LastInputType = Enum.UserInputType.Gamepad1, platform = Enum.Platform.XBoxOne, tenFoot = false,
		},
	}
	local ORDER = { "Controller", "PC", "Mobile" }
	local spoof = nil -- nil = off (real device)

	-- Needs hooking functions that only some script environments provide. A normal Roblox LocalScript
	-- cannot change what UserInputService reports, so there the buttons just say "not supported".
	local supported = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
		and type(checkcaller) == "function" and type(newcclosure) == "function"

	if supported then
		local oldIndex, oldNamecall
		oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
			if spoof and not checkcaller() and self == UIS and type(key) == "string" then
				local v = PROFILES[spoof][key]
				if v ~= nil then return v end
			end
			return oldIndex(self, key)
		end))
		oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			if spoof and not checkcaller() then
				local m = getnamecallmethod()
				if self == UIS then
					if m == "GetPlatform" then return PROFILES[spoof].platform end
					if m == "GetLastInputType" then return PROFILES[spoof].LastInputType end
				elseif self == GuiService and m == "IsTenFootInterface" then
					return PROFILES[spoof].tenFoot
				end
			end
			return oldNamecall(self, ...)
		end))
	end

	addSection(setRows, "Spoofing")
	local dr = newRow(setRows, "Device spoofer", 62)
	local note = label(dr, supported and "Off" or "Not supported here", 11, Enum.Font.Gotham, GRAY)
	note.AnchorPoint = Vector2.new(1, 0) note.Position = UDim2.new(1, -12, 0, 11) note.Size = UDim2.fromOffset(180, 16)
	note.TextXAlignment = Enum.TextXAlignment.Right

	local holder = Instance.new("Frame")
	holder.Position = UDim2.fromOffset(12, 32) holder.Size = UDim2.new(1, -24, 0, 24)
	holder.BackgroundTransparency = 1 holder.Parent = dr
	local hl = Instance.new("UIListLayout")
	hl.FillDirection = Enum.FillDirection.Horizontal hl.Padding = UDim.new(0, 6) hl.Parent = holder

	local btns = {}
	local function setSpoof(name)
		if name ~= nil and not PROFILES[name] then name = nil end
		spoof = name
		for n, b in pairs(btns) do
			local sel = (n == name)
			tween(b, 0.2, { BackgroundColor3 = sel and WHITE or Color3.fromRGB(40, 40, 40), TextColor3 = sel and BLACK or INACTIVE })
		end
		if supported then note.Text = name and ("Spoofing: " .. name) or "Off" end
	end
	for _, n in ipairs(ORDER) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / 3, -4, 1, 0) b.AutoButtonColor = false b.Text = n
		b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = INACTIVE
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) b.Parent = holder
		corner(b, 6) stroke(b, 0.6)
		b.Activated:Connect(function()
			if not supported then return end
			setSpoof(spoof == n and nil or n) -- click the selected one again to turn it off
		end)
		btns[n] = b
	end

	cfgItems.deviceSpoof = {
		kind = "string",
		get = function() return spoof or "" end,
		set = function(n) if supported then setSpoof(n ~= "" and n or nil) end end,
	}
end

---------------------------------------------------------------- auto respawn + auto loadout
do
	addSection(setRows, "Automation")
	local row = newRow(setRows, "Auto Respawn", 40)
	local note = label(row, "", 11, Enum.Font.Gotham, GRAY)
	note.Position = UDim2.fromOffset(120, 12) note.Size = UDim2.new(1, -180, 0, 16)
	note.TextXAlignment = Enum.TextXAlignment.Right

	local playerGui = player:WaitForChild("PlayerGui")
	local enabled = false
	local buttons = setmetatable({}, { __mode = "k" }) -- every button in the game's UI
	local lastClick = setmetatable({}, { __mode = "k" })

	local function track(o)
		if o:IsA("GuiButton") and not o:IsDescendantOf(gui) then buttons[o] = true end
	end
	playerGui.DescendantAdded:Connect(track)
	for _, o in ipairs(playerGui:GetDescendants()) do track(o) end

	local function norm(t) return (t:gsub("<[^>]->", ""):lower():gsub("[%s%p]", "")) end
	-- exact name, so "Respawn (R$ 25)" or "Shotgun Skin" is never clicked
	local function isText(o, word)
		return (o:IsA("TextButton") or o:IsA("TextLabel")) and norm(o.Text) == word
	end

	local function onScreen(o)
		if o.AbsoluteSize.X <= 0 or o.AbsoluteSize.Y <= 0 then return false end
		local vs = workspace.CurrentCamera.ViewportSize
		local c = o.AbsolutePosition + o.AbsoluteSize / 2
		if c.X < 0 or c.Y < -60 or c.X > vs.X or c.Y > vs.Y then return false end
		while o and o ~= playerGui do
			if o:IsA("GuiObject") and not o.Visible then return false end
			if o:IsA("CanvasGroup") and o.GroupTransparency >= 0.95 then return false end
			if o:IsA("LayerCollector") then return o:IsA("ScreenGui") and o.Enabled end
			o = o.Parent
		end
		return false
	end

	local function says(btn, word)
		if isText(btn, word) then return onScreen(btn) end
		for _, d in ipairs(btn:GetDescendants()) do -- image buttons with a text label inside
			if isText(d, word) and onScreen(d) then return onScreen(btn) end
		end
		return false
	end

	local function click(b)
		if type(firesignal) == "function" then
			for _, name in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
				pcall(function() firesignal(b[name]) end)
			end
			return true
		end
		return (pcall(function()
			local vim = game:GetService("VirtualInputManager")
			local pos = b.AbsolutePosition + b.AbsoluteSize / 2
			local screen = b:FindFirstAncestorOfClass("ScreenGui")
			if screen and not screen.IgnoreGuiInset then pos += GuiService:GetGuiInset() end
			vim:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
			vim:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
		end))
	end

	local function press(btn)
		task.spawn(function()
			if not click(btn) then note.Text = "Not supported here" end
		end)
	end

	-- auto loadout ---------------------------------------------------------
	local SLOTS = { "Primary", "Secondary", "Melee", "Utility" }
	local WEAPONS = { -- add names between the braces to get them in that slot's list
		Primary = { "Assault Rifle", "Bow", "Burst Rifle", "Crossbow", "Distortion", "Energy Rifle",
			"Flamethrower", "Grenade Launcher", "Gunblade", "Minigun", "Paintball Gun", "Permafrost",
			"RPG", "Shotgun", "Sniper", "Wildcat" },
		Secondary = { "Handgun", "Spray", "Shorty", "Uzi", "Revolver", "Warper", "Energy Pistols",
			"Exogun", "Slingshot", "Flare Gun", "Daggers" },
		Melee = { "Battle Axe", "Chainsaw", "Fists", "Glast Shard", "Katana", "Knife", "Maul",
			"Riot Shield", "Scythe", "Spear", "Trowel" },
		Utility = { "Grenade", "Jump Pad", "Smoke Grenade", "Flashbang", "Molotov", "War Horn", "Satchel",
			"Freeze Ray", "Subspace Tripmine", "Medkit", "Warpstone", "Grappler", "Holodome" },
	}
	local CLOSED, OPEN = 40, 318
	local DARK = Color3.fromRGB(40, 40, 40)
	local loadoutOn, current = false, "Primary"
	local chosen = { Primary = "", Secondary = "", Melee = "", Utility = "" }
	local done = setmetatable({}, { __mode = "k" }) -- buttons already clicked while they stay on screen

	local lr = newRow(setRows, "Auto Loadout", CLOSED, true)
	local body = Instance.new("CanvasGroup")
	body.Position = UDim2.fromOffset(0, 40) body.Size = UDim2.new(1, 0, 0, OPEN - CLOSED)
	body.BackgroundTransparency = 1 body.GroupTransparency = 1 body.Visible = false body.Parent = lr

	local function button(parent, text)
		local t = Instance.new("TextButton")
		t.AutoButtonColor = false t.Text = text t.Font = Enum.Font.GothamBold t.TextSize = 11
		t.TextColor3 = WHITE t.BackgroundColor3 = DARK t.TextTruncate = Enum.TextTruncate.AtEnd
		t.Parent = parent corner(t, 6) stroke(t, 0.6)
		return t
	end

	local input = Instance.new("TextBox")
	input.Position = UDim2.fromOffset(12, 80) input.Size = UDim2.new(1, -24, 0, 28)
	input.BackgroundColor3 = Color3.fromRGB(24, 24, 24) input.Text = "" input.ClearTextOnFocus = false
	input.PlaceholderColor3 = GRAY input.TextColor3 = WHITE input.Font = Enum.Font.GothamMedium
	input.TextSize = 12 input.Parent = body
	corner(input, 6) stroke(input, 0.8)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 114) list.Size = UDim2.new(1, -24, 0, 154)
	list.BackgroundColor3 = Color3.fromRGB(10, 10, 10) list.BorderSizePixel = 0
	list.ScrollBarThickness = 3 list.ScrollBarImageColor3 = GRAY
	list.CanvasSize = UDim2.new() list.AutomaticCanvasSize = Enum.AutomaticSize.Y list.Parent = body
	corner(list, 6) stroke(list, 0.85)
	local ll = Instance.new("UIListLayout") ll.Padding = UDim.new(0, 2) ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = list

	local boxes = {}
	local function refresh()
		for slot, box in pairs(boxes) do
			local sel = slot == current
			box.Text = slot .. ": " .. (chosen[slot] ~= "" and chosen[slot] or "None")
			box.BackgroundColor3 = sel and WHITE or DARK
			box.TextColor3 = sel and BLACK or WHITE
		end
		input.PlaceholderText = "Type a " .. current .. " weapon, then press Enter"
		input.Text = chosen[current]
		for _, o in ipairs(list:GetChildren()) do
			if o:IsA("TextButton") then o:Destroy() end
		end
		for n, name in ipairs(WEAPONS[current]) do
			local item = button(list, name)
			item.Size = UDim2.new(1, -6, 0, 24) item.LayoutOrder = n
			if name == chosen[current] then item.BackgroundColor3 = WHITE item.TextColor3 = BLACK end
			item.Activated:Connect(function()
				chosen[current] = chosen[current] == name and "" or name -- click again to clear
				table.clear(done)
				refresh()
			end)
		end
	end

	for n, slot in ipairs(SLOTS) do
		local col, line = (n - 1) % 2, math.floor((n - 1) / 2)
		local box = button(body, slot)
		box.Position = UDim2.new(col * 0.5, col == 0 and 12 or 3, 0, line * 36 + 4)
		box.Size = UDim2.new(0.5, -15, 0, 30)
		boxes[slot] = box
		box.Activated:Connect(function() current = slot refresh() end)
		cfgItems["loadout_" .. slot] = {
			kind = "string",
			get = function() return chosen[slot] end,
			set = function(v) chosen[slot] = v table.clear(done) refresh() end,
		}
	end
	input.FocusLost:Connect(function()
		chosen[current] = input.Text:match("^%s*(.-)%s*$")
		table.clear(done)
		refresh()
	end)
	refresh()

	addToggle(lr, function(on)
		loadoutOn = on
		table.clear(done)
		if on then body.Visible = true end
		tween(lr, 0.45, { Size = UDim2.new(1, 0, 0, on and OPEN or CLOSED) })
		tween(body, on and 0.4 or 0.15, { GroupTransparency = on and 0 or 1 })
		if not on then task.delay(0.45, function() if not loadoutOn then body.Visible = false end end) end
	end, false, "autoLoadout")

	RunService.Heartbeat:Connect(function()
		if not (enabled or loadoutOn) then return end
		for btn in pairs(buttons) do
			if btn:IsDescendantOf(playerGui) then
				if enabled and os.clock() - (lastClick[btn] or 0) > 0.5 and says(btn, "respawn") then
					lastClick[btn] = os.clock()
					press(btn)
				end
				if loadoutOn then
					local match = false
					for _, slot in ipairs(SLOTS) do
						if chosen[slot] ~= "" and says(btn, norm(chosen[slot])) then match = true break end
					end
					if match and not done[btn] then press(btn) end
					done[btn] = match or nil -- click once each time it appears
				end
			end
		end
	end)

	addToggle(row, function(on)
		enabled = on
		note.Text = ""
	end, false, "autoRespawn")
end

---------------------------------------------------------------- teams (mark teammates by hand + print what the game says about teams)
do
	addSection(setRows, "Teams")
	local tr = newRow(setRows, "Teammates", 206)
	local hintLbl = label(tr, "Tap a player to mark them", 11, Enum.Font.Gotham, GRAY)
	hintLbl.AnchorPoint = Vector2.new(1, 0) hintLbl.Position = UDim2.new(1, -12, 0, 12) hintLbl.Size = UDim2.fromOffset(180, 16)
	hintLbl.TextXAlignment = Enum.TextXAlignment.Right

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 36) list.Size = UDim2.new(1, -24, 0, 120)
	list.BackgroundColor3 = Color3.fromRGB(10, 10, 10) list.BorderSizePixel = 0
	list.ScrollBarThickness = 3 list.ScrollBarImageColor3 = GRAY
	list.CanvasSize = UDim2.new() list.AutomaticCanvasSize = Enum.AutomaticSize.Y list.Parent = tr
	corner(list, 6) stroke(list, 0.85)
	local ll = Instance.new("UIListLayout") ll.Padding = UDim.new(0, 2) ll.SortOrder = Enum.SortOrder.LayoutOrder ll.Parent = list
	local lp = Instance.new("UIPadding")
	lp.PaddingTop = UDim.new(0, 4) lp.PaddingBottom = UDim.new(0, 4) lp.PaddingLeft = UDim.new(0, 4) lp.PaddingRight = UDim.new(0, 4) lp.Parent = list

	local function rebuild()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
		end
		local n = 0
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= player then
				n += 1
				local manual = manualTeam[pl.UserId] == true
				local auto = teamCache[pl] == true and not manual
				local b = Instance.new("TextButton")
				b.LayoutOrder = n b.Size = UDim2.new(1, 0, 0, 24) b.AutoButtonColor = false
				b.BackgroundColor3 = manual and WHITE or (auto and Color3.fromRGB(60, 60, 60) or Color3.fromRGB(28, 28, 28))
				b.Text = pl.Name b.Font = Enum.Font.GothamMedium b.TextSize = 12
				b.TextColor3 = manual and BLACK or WHITE b.TextXAlignment = Enum.TextXAlignment.Left b.Parent = list
				corner(b, 5)
				local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 8) pad.Parent = b
				if manual or auto then
					local tag = label(b, manual and "TEAMMATE" or "AUTO", 10, Enum.Font.GothamBlack, manual and BLACK or GRAY)
					tag.AnchorPoint = Vector2.new(1, 0.5) tag.Position = UDim2.new(1, -6, 0.5, 0)
					tag.Size = UDim2.fromOffset(70, 14) tag.TextXAlignment = Enum.TextXAlignment.Right
				end
				b.Activated:Connect(function()
					manualTeam[pl.UserId] = (not manual) or nil
					refreshTeams()
					rebuild()
				end)
			end
		end
		if n == 0 then
			local e = label(list, "No other players", 12, Enum.Font.Gotham, GRAY)
			e.Size = UDim2.new(1, 0, 0, 24)
		end
	end
	rebuild()
	task.spawn(function()
		while gui.Parent do
			if visible then rebuild() end
			task.wait(1.5)
		end
	end)

	local function smallBtn(text, x, w)
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, x, 0, 166) b.Size = UDim2.new(w, -16, 0, 28)
		b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) b.AutoButtonColor = false b.Text = text
		b.Font = Enum.Font.GothamBold b.TextSize = 12 b.TextColor3 = WHITE b.Parent = tr
		corner(b, 6) stroke(b, 0.6)
		return b
	end
	local clearBtn = smallBtn("Clear marks", 12, 0.5)
	local dumpBtn = smallBtn("Print team info", 0, 0.5)
	dumpBtn.Position = UDim2.new(0.5, 4, 0, 166)
	clearBtn.Activated:Connect(function()
		table.clear(manualTeam)
		refreshTeams()
		rebuild()
	end)

	-- prints everything the game exposes about teams to the Output window (View > Output in Studio, or F9 in game)
	dumpBtn.Activated:Connect(function()
		print("[LuianHUB] ---- team info ----")
		for _, t in ipairs(game:GetService("Teams"):GetChildren()) do
			print("[LuianHUB] Team object:", t.Name, tostring(t.TeamColor))
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			local lines = { pl.Name .. (pl == player and " (you)" or "") }
			table.insert(lines, "Team=" .. tostring(pl.Team) .. " TeamColor=" .. tostring(pl.TeamColor) .. " Neutral=" .. tostring(pl.Neutral))
			local char = pl.Character
			table.insert(lines, "char parent=" .. ((char and char.Parent) and char.Parent:GetFullName() or "none"))
			local function sources(inst, tag)
				if not inst then return end
				for k, v in pairs(inst:GetAttributes()) do table.insert(lines, tag .. " attr " .. k .. "=" .. tostring(v)) end
				for _, c in ipairs(inst:GetChildren()) do
					if c:IsA("ValueBase") then table.insert(lines, tag .. " value " .. c.Name .. "=" .. tostring(c.Value)) end
				end
			end
			sources(pl, "player")
			sources(pl:FindFirstChild("leaderstats"), "leaderstats")
			sources(char, "character")
			if char then
				sources(char:FindFirstChildOfClass("Humanoid"), "humanoid")
				for _, d in ipairs(char:GetChildren()) do
					if d:IsA("Highlight") and d.Name ~= "LuianESP" then
						table.insert(lines, "highlight fill=" .. tostring(d.FillColor) .. " outline=" .. tostring(d.OutlineColor))
					end
				end
			end
			local key = teamInfo(pl)
			table.insert(lines, "detected=" .. tostring(key) .. " teammate=" .. tostring(isTeammate(pl)))
			print("[LuianHUB] " .. table.concat(lines, " | "))
		end
	end)
end

---------------------------------------------------------------- weapon: instant reload + rapid fire (client side)
do
	local instantReload, rapidFire = false, false

	local function has(name, list)
		name = name:lower()
		for _, w in ipairs(list) do
			if name:find(w, 1, true) then return true end
		end
		return false
	end
	-- names the script looks for (games name these values differently, so it matches by words)
	local AMMO_WORDS = { "ammo", "clip", "mag", "bullet", "round" }
	local NOT_CURRENT = { "max", "capacity", "size", "total", "reserve", "stored", "spare", "extra", "start", "default", "magnitude" }
	local MAX_WORDS = { "max", "capacity", "clipsize", "magsize", "magazinesize", "size" }
	local NOT_MAX = { "reserve", "stored", "spare", "total", "extra", "magnitude" }
	local RATE_WORDS = { "firerate", "fire_rate", "cooldown", "delay", "interval", "rpm", "rof", "firetime", "shoottime", "shootspeed", "debounce", "attackspeed", "attackrate", "rate" }
	local DELAY_WORDS = { "delay", "cooldown", "interval", "firetime", "shoottime", "debounce", "wait" }
	local NOT_RATE = { "reload", "equip", "recoil", "spread", "damage", "range", "ammo", "clip", "mag", "walk", "regen", "heal" }
	local MODULE_WORDS = { "setting", "config", "stat", "data", "info", "gun", "weapon", "ammo" }

	-- every number the held tool exposes: Number/Int values, attributes, and (setting-like) ModuleScript tables
	local function scanTool(tool)
		local out = {}
		local function add(id, name, get, set)
			table.insert(out, { id = id, name = name, get = get, set = set })
		end
		local function scanTable(t, id, depth, seen)
			if depth > 2 or seen[t] then return end
			seen[t] = true
			for k, v in pairs(t) do
				if type(k) == "string" then
					if type(v) == "number" then
						add(id .. "." .. k, k, function() return rawget(t, k) end, function(x) rawset(t, k, x) end)
					elseif type(v) == "table" then
						scanTable(v, id .. "." .. k, depth + 1, seen)
					end
				end
			end
		end
		local list = tool:GetDescendants()
		table.insert(list, tool)
		for _, inst in ipairs(list) do
			local base = inst:GetFullName()
			if inst:IsA("NumberValue") or inst:IsA("IntValue") then
				add(base, inst.Name, function() return inst.Value end, function(x) inst.Value = x end)
			end
			for an, av in pairs(inst:GetAttributes()) do
				if type(av) == "number" then
					add(base .. "@" .. an, an, function() return inst:GetAttribute(an) end, function(x) inst:SetAttribute(an, x) end)
				end
			end
			if inst:IsA("ModuleScript") and has(inst.Name, MODULE_WORDS) then
				local ok, res = pcall(require, inst)
				if ok and type(res) == "table" then pcall(scanTable, res, base, 0, {}) end
			end
		end
		return out
	end

	local toolNow, handles, ammoH, maxH, rateH = nil, {}, nil, nil, {}
	local origRate, maxSeen = {}, {}

	local function classify()
		ammoH, maxH, rateH = nil, nil, {}
		local best = 0
		for _, h in ipairs(handles) do
			local n = h.name
			if has(n, AMMO_WORDS) then
				if not has(n, NOT_CURRENT) then
					local score = 1
					if n:lower() == "ammo" then score += 2 end
					if has(n, { "current", "cur" }) then score += 2 end
					if score > best then best, ammoH = score, h end
				elseif has(n, MAX_WORDS) and not has(n, NOT_MAX) and not maxH then
					maxH = h
				end
			end
			if has(n, RATE_WORDS) and not has(n, NOT_RATE) then table.insert(rateH, h) end
		end
	end

	local function restoreRates()
		for _, e in pairs(origRate) do pcall(e.h.set, e.v) end
		origRate = {}
	end

	-- the value that makes the gun fire (almost) without a pause
	local function rateTarget(name, orig)
		if has(name, { "rpm", "rof" }) or (not has(name, DELAY_WORDS) and orig >= 1) then
			return math.max(orig * 100, 100000) -- rounds per minute / second: bigger = faster
		end
		return 0.001 -- delay in seconds: smaller = faster
	end

	-- ui
	addSection(setRows, "Weapon")
	local function noteLabel(row)
		local n = label(row, "No gun held", 11, Enum.Font.Gotham, GRAY)
		n.AnchorPoint = Vector2.new(1, 0) n.Position = UDim2.new(1, -62, 0, 12) n.Size = UDim2.fromOffset(150, 16)
		n.TextXAlignment = Enum.TextXAlignment.Right n.TextTruncate = Enum.TextTruncate.AtEnd
		return n
	end
	local irRow = newRow(setRows, "Instant reload", 40)
	local ammoNote = noteLabel(irRow)
	addToggle(irRow, function(on) instantReload = on end, false, "instantReload")
	local rfRow = newRow(setRows, "Rapid fire", 40)
	local rateNote = noteLabel(rfRow)
	addToggle(rfRow, function(on)
		rapidFire = on
		if not on then restoreRates() end
	end, false, "rapidFire")

	local lastScan = 0
	task.spawn(function()
		while gui.Parent do
			local char = player.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool ~= toolNow then
				restoreRates()
				toolNow, handles, ammoH, maxH, rateH, maxSeen = tool, {}, nil, nil, {}, {}
				lastScan = 0
			end
			if tool and os.clock() - lastScan > 3 then
				lastScan = os.clock()
				handles = scanTool(tool)
				classify()
			end

			if not tool then
				ammoNote.Text, rateNote.Text = "No gun held", "No gun held"
			else
				-- ammo: read it, remember the biggest value seen, refill when empty
				if ammoH then
					local ok, cur = pcall(ammoH.get)
					if ok and type(cur) == "number" then
						local full
						if maxH then
							local ok2, m = pcall(maxH.get)
							if ok2 and type(m) == "number" and m > 0 then full = m end
						end
						maxSeen[ammoH.id] = math.max(maxSeen[ammoH.id] or 0, cur, full or 0)
						local target = full or maxSeen[ammoH.id]
						if instantReload and cur <= 0 and target > 0 then pcall(ammoH.set, target) end
						ammoNote.Text = string.format("%s: %d/%d", tool.Name, cur, target)
					end
				else
					ammoNote.Text = tool.Name .. ": ammo not found"
				end
				-- fire rate: keep the cooldown values at ~0 while Rapid fire is on
				if #rateH == 0 then
					rateNote.Text = tool.Name .. ": rate not found"
				else
					rateNote.Text = string.format("%s: %d value%s", tool.Name, #rateH, #rateH == 1 and "" or "s")
					if rapidFire then
						for _, h in ipairs(rateH) do
							local ok, cur = pcall(h.get)
							if ok and type(cur) == "number" then
								if not origRate[h.id] then origRate[h.id] = { h = h, v = cur } end
								local want = rateTarget(h.name, origRate[h.id].v)
								if cur ~= want then pcall(h.set, want) end
							end
						end
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

---------------------------------------------------------------- configs (save / load / save as autoload / list)
do
	local HttpService = game:GetService("HttpService")
	local FOLDER = "LuianHUB"
	local AUTO_FILE = FOLDER .. "/_autoload.txt"
	local EXPECT = { bool = "boolean", number = "number", color = "string", string = "string" }

	-- Files are only used if this environment provides file functions (writefile / readfile / ...).
	-- In a plain Roblox LocalScript there is no disk access, so configs then live in memory until you leave the game.
	local disk = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
		and type(listfiles) == "function" and type(makefolder) == "function" and type(isfolder) == "function"
	local memory, memoryAuto = {}, nil
	if disk then
		pcall(function() if not isfolder(FOLDER) then makefolder(FOLDER) end end)
	end

	local function cleanName(n)
		n = tostring(n or ""):gsub("[^%w _%-]", "")
		n = n:gsub("^%s+", ""):gsub("%s+$", "")
		return n:sub(1, 24)
	end

	-- every registered setting -> JSON text
	local function snapshot()
		local data = {}
		for key, item in pairs(cfgItems) do
			local v = item.get()
			if item.kind == "color" then v = v:ToHex() end
			data[key] = v
		end
		return HttpService:JSONEncode(data)
	end

	-- JSON text -> sets every registered setting (UI + feature) that the config contains
	local function applyConfig(json)
		local ok, data = pcall(function() return HttpService:JSONDecode(json) end)
		if not ok or type(data) ~= "table" then return false end
		for key, item in pairs(cfgItems) do
			local v = data[key]
			if v ~= nil and type(v) == EXPECT[item.kind] then
				if item.kind == "color" then
					local okc, c = pcall(Color3.fromHex, v)
					v = okc and c or nil
				end
				if v ~= nil then toastMuted = true pcall(item.set, v) toastMuted = false end
			end
		end
		return true
	end

	local function readIf(path)
		local ok, res = pcall(function()
			if isfile(path) then return readfile(path) end
			return nil
		end)
		if ok then return res end
		return nil
	end

	local function listConfigs()
		local names = {}
		if disk then
			local ok, files = pcall(listfiles, FOLDER)
			if ok and type(files) == "table" then
				for _, f in ipairs(files) do
					local n = tostring(f):match("([^/\\]+)%.json$")
					if n then table.insert(names, n) end
				end
			end
		else
			for n in pairs(memory) do table.insert(names, n) end
		end
		table.sort(names, function(a, b) return a:lower() < b:lower() end)
		return names
	end

	local function readConfig(n)
		if disk then return readIf(FOLDER .. "/" .. n .. ".json") end
		return memory[n]
	end

	local function writeConfig(n, json)
		if disk then return (pcall(writefile, FOLDER .. "/" .. n .. ".json", json)) end
		memory[n] = json
		return true
	end

	local function deleteConfig(n)
		if disk then
			if type(delfile) ~= "function" then return false end
			return (pcall(delfile, FOLDER .. "/" .. n .. ".json"))
		end
		memory[n] = nil
		return true
	end

	local function getAuto()
		local a
		if disk then a = readIf(AUTO_FILE) else a = memoryAuto end
		if a then a = cleanName(a) end
		if a == "" then a = nil end
		return a
	end

	local function setAuto(n)
		if disk then pcall(writefile, AUTO_FILE, n or "") else memoryAuto = n end
	end

	-- ui: one card in the Settings page
	addSection(setRows, "Profiles")
	local cr = newRow(setRows, "Configs", 200)
	local baseNote = disk and "Saved as files" or "Session only (no file access)"
	local status = label(cr, baseNote, 11, Enum.Font.Gotham, GRAY)
	status.AnchorPoint = Vector2.new(1, 0) status.Position = UDim2.new(1, -12, 0, 11) status.Size = UDim2.fromOffset(220, 16)
	status.TextXAlignment = Enum.TextXAlignment.Right
	local statusToken = 0
	local function say(text)
		statusToken += 1
		local mine = statusToken
		status.Text = text
		task.delay(3, function() if statusToken == mine then status.Text = baseNote end end)
	end

	local function makeBtn(text, pos, size, primary)
		local b = Instance.new("TextButton")
		b.Position = pos b.Size = size b.AutoButtonColor = false b.Text = text
		b.Font = Enum.Font.GothamBold b.TextSize = 12
		b.BackgroundColor3 = primary and WHITE or Color3.fromRGB(40, 40, 40)
		b.TextColor3 = primary and BLACK or WHITE b.Parent = cr
		corner(b, 6)
		if not primary then stroke(b, 0.6) end
		local base = b.BackgroundColor3
		b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundColor3 = base:Lerp(WHITE, 0.15) }) end)
		b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundColor3 = base }) end)
		return b
	end

	local box = Instance.new("TextBox")
	box.Position = UDim2.fromOffset(12, 36) box.Size = UDim2.new(1, -104, 0, 28)
	box.BackgroundColor3 = Color3.fromRGB(24, 24, 24) box.Text = "" box.PlaceholderText = "Config name"
	box.PlaceholderColor3 = GRAY box.TextColor3 = WHITE box.Font = Enum.Font.GothamMedium box.TextSize = 13
	box.ClearTextOnFocus = false box.TextXAlignment = Enum.TextXAlignment.Left box.Parent = cr
	corner(box, 6) stroke(box, 0.8)
	local boxPad = Instance.new("UIPadding") boxPad.PaddingLeft = UDim.new(0, 8) boxPad.Parent = box

	local saveBtn = makeBtn("Save", UDim2.new(1, -84, 0, 36), UDim2.fromOffset(72, 28), true)
	local loadBtn = makeBtn("Load", UDim2.fromOffset(12, 168), UDim2.new(0.3, -10, 0, 28), false)
	local delBtn = makeBtn("Delete", UDim2.new(0.3, 4, 0, 168), UDim2.new(0.25, -8, 0, 28), false)
	local autoBtn = makeBtn("Save as autoload", UDim2.new(0.55, 0, 0, 168), UDim2.new(0.45, -12, 0, 28), false)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 72) list.Size = UDim2.new(1, -24, 0, 88)
	list.BackgroundColor3 = Color3.fromRGB(10, 10, 10) list.BorderSizePixel = 0
	list.ScrollBarThickness = 3 list.ScrollBarImageColor3 = GRAY
	list.CanvasSize = UDim2.new() list.AutomaticCanvasSize = Enum.AutomaticSize.Y list.Parent = cr
	corner(list, 6) stroke(list, 0.85)
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 2) listLayout.SortOrder = Enum.SortOrder.LayoutOrder listLayout.Parent = list
	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 4) listPad.PaddingBottom = UDim.new(0, 4)
	listPad.PaddingLeft = UDim.new(0, 4) listPad.PaddingRight = UDim.new(0, 4) listPad.Parent = list

	local selected = nil
	local refreshList

	local function targetName()
		local n = cleanName(box.Text)
		if n == "" then n = selected or "" end
		return n
	end

	local function refreshAutoBtn()
		local n = targetName()
		autoBtn.Text = (n ~= "" and n == getAuto()) and "Remove autoload" or "Save as autoload"
	end

	refreshList = function()
		for _, c in ipairs(list:GetChildren()) do
			if not (c:IsA("UIListLayout") or c:IsA("UIPadding")) then c:Destroy() end
		end
		local auto = getAuto()
		local names = listConfigs()
		if #names == 0 then
			local empty = label(list, "No saved configs yet", 12, Enum.Font.Gotham, GRAY)
			empty.Size = UDim2.new(1, 0, 0, 24)
			return
		end
		for i, n in ipairs(names) do
			local sel = (n == selected)
			local b = Instance.new("TextButton")
			b.LayoutOrder = i b.Size = UDim2.new(1, 0, 0, 24) b.AutoButtonColor = false
			b.BackgroundColor3 = sel and WHITE or Color3.fromRGB(28, 28, 28)
			b.Text = n b.Font = Enum.Font.GothamMedium b.TextSize = 12
			b.TextColor3 = sel and BLACK or WHITE b.TextXAlignment = Enum.TextXAlignment.Left
			b.Parent = list corner(b, 5)
			local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 8) pad.Parent = b
			if n == auto then
				local tag = label(b, "AUTO", 10, Enum.Font.GothamBlack, sel and BLACK or GRAY)
				tag.AnchorPoint = Vector2.new(1, 0.5) tag.Position = UDim2.new(1, -6, 0.5, 0)
				tag.Size = UDim2.fromOffset(40, 14) tag.TextXAlignment = Enum.TextXAlignment.Right
			end
			b.Activated:Connect(function()
				selected = n
				box.Text = n
				refreshList()
				refreshAutoBtn()
			end)
		end
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if selected and box.Text ~= selected then
			selected = nil
			refreshList()
		end
		refreshAutoBtn()
	end)

	saveBtn.Activated:Connect(function()
		local n = cleanName(box.Text)
		if n == "" then say("Type a name first") return end
		if writeConfig(n, snapshot()) then
			selected = n
			box.Text = n
			refreshList() refreshAutoBtn()
			say("Saved '" .. n .. "'")
		else
			say("Couldn't save")
		end
	end)

	loadBtn.Activated:Connect(function()
		local n = targetName()
		if n == "" then say("Pick a config first") return end
		local json = readConfig(n)
		if not json then say("'" .. n .. "' not found") return end
		if applyConfig(json) then say("Loaded '" .. n .. "'") else say("Config is corrupted") end
	end)

	autoBtn.Activated:Connect(function()
		local n = targetName()
		if n == "" then say("Type a name first") return end
		if n == getAuto() then
			setAuto(nil)
			say("Autoload removed")
		else
			if not writeConfig(n, snapshot()) then say("Couldn't save") return end
			setAuto(n)
			selected = n
			box.Text = n
			say("Autoload: " .. n)
		end
		refreshList() refreshAutoBtn()
	end)

	-- delete: click once to arm (button says "Sure?"), click again within 3 seconds to delete the selected config
	local delArmed, delToken = nil, 0
	delBtn.Activated:Connect(function()
		local n = targetName()
		if n == "" then say("Pick a config first") return end
		if not readConfig(n) then say("'" .. n .. "' not found") return end
		if delArmed ~= n then
			delArmed = n
			delToken += 1
			local mine = delToken
			delBtn.Text = "Sure?"
			say("Click Delete again to confirm")
			task.delay(3, function()
				if delToken == mine then delArmed = nil delBtn.Text = "Delete" end
			end)
			return
		end
		delArmed = nil
		delToken += 1
		delBtn.Text = "Delete"
		if not deleteConfig(n) then
			say(disk and type(delfile) ~= "function" and "Delete not supported here" or "Couldn't delete")
			return
		end
		if getAuto() == n then setAuto(nil) end
		selected = nil
		box.Text = ""
		refreshList() refreshAutoBtn()
		say("Deleted '" .. n .. "'")
	end)

	refreshList()
	refreshAutoBtn()

	-- autoload: apply the chosen config right at startup
	local auto = getAuto()
	if auto then
		local json = readConfig(auto)
		if json and applyConfig(json) then
			selected = auto
			box.Text = auto
			refreshList() refreshAutoBtn()
			say("Autoloaded '" .. auto .. "'")
		end
	end
end

-- socials (edit the links in SOCIALS below; the box is read-only text you can select and copy)
do
	local SOCIALS = {
		{ "Discord", "https://discord.gg/5EwVK4X3H" },
		{ "TikTok",  "https://www.tiktok.com/@luianhubofficial" },
	}
	local copyFn = setclipboard or toclipboard or (syn and syn.write_clipboard)

	addSection(setRows, "Community")
	local sr = newRow(setRows, "Socials", 36 + #SOCIALS * 30)
	local note = label(sr, "", 11, Enum.Font.Gotham, GRAY)
	note.AnchorPoint = Vector2.new(1, 0) note.Position = UDim2.new(1, -12, 0, 11) note.Size = UDim2.fromOffset(200, 16)
	note.TextXAlignment = Enum.TextXAlignment.Right
	local noteToken = 0
	local function say(t)
		noteToken += 1
		local mine = noteToken
		note.Text = t
		task.delay(2.5, function() if noteToken == mine then note.Text = "" end end)
	end

	for i, entry in ipairs(SOCIALS) do
		local y = 34 + (i - 1) * 30
		local name = label(sr, entry[1], 12, Enum.Font.GothamBold)
		name.Position = UDim2.fromOffset(12, y) name.Size = UDim2.fromOffset(60, 24) name.TextXAlignment = Enum.TextXAlignment.Left

		local linkBox = Instance.new("TextBox")
		linkBox.Position = UDim2.fromOffset(76, y) linkBox.Size = UDim2.new(1, -76 - 70, 0, 24)
		linkBox.BackgroundColor3 = Color3.fromRGB(24, 24, 24) linkBox.Text = entry[2]
		linkBox.TextColor3 = Color3.fromRGB(200, 200, 200) linkBox.Font = Enum.Font.Code linkBox.TextSize = 11
		linkBox.TextXAlignment = Enum.TextXAlignment.Left linkBox.ClearTextOnFocus = false
		linkBox.TextEditable = false linkBox.TextTruncate = Enum.TextTruncate.AtEnd linkBox.Parent = sr
		corner(linkBox, 6) stroke(linkBox, 0.8)
		local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 6) pad.Parent = linkBox

		local copy = Instance.new("TextButton")
		copy.AnchorPoint = Vector2.new(1, 0) copy.Position = UDim2.new(1, -12, 0, y) copy.Size = UDim2.fromOffset(54, 24)
		copy.BackgroundColor3 = Color3.fromRGB(40, 40, 40) copy.AutoButtonColor = false copy.Text = "Copy"
		copy.Font = Enum.Font.GothamBold copy.TextSize = 12 copy.TextColor3 = WHITE copy.Parent = sr
		corner(copy, 6) stroke(copy, 0.6)
		copy.Activated:Connect(function()
			if copyFn and pcall(copyFn, entry[2]) then
				say("Copied " .. entry[1])
			else
				linkBox:CaptureFocus() -- no clipboard access: select the text and copy it yourself
				say("Select the link and copy it")
			end
		end)
	end
end

pages[1].Visible = true

---------------------------------------------------------------- tab switching
local function selectTab(i)
	if i == current then return end
	local oldIdx, old, new = current, pages[current], pages[i]
	current = i

	tween(indicator, 0.35, { Position = UDim2.fromOffset((i - 1) * TAB_W, TAB_H - 2) }, Enum.EasingStyle.Quint)
	for j, t in ipairs(tabs) do
		tween(t, 0.25, { TextColor3 = (j == i) and WHITE or INACTIVE })
	end
	tween(tabPads[i], 0.2, { PaddingLeft = UDim.new(0, 0) })

	for _, pk in ipairs(pickers) do pk.close() end
	pageScrollers[i].CanvasPosition = Vector2.zero
	do
		local n = 0
		local rowsList = {}
		local colsF = pageScrollers[i]:FindFirstChild("Cols")
		if colsF then
			for _, c in ipairs(colsF:GetChildren()) do
				for _, r in ipairs(c:GetChildren()) do table.insert(rowsList, r) end
			end
		end
		for _, r in ipairs(rowsList) do
			if r:IsA("GuiObject") and math.abs(r.BackgroundTransparency - 0.45) < 0.01 then
				n += 1
				r.BackgroundTransparency = 1
				task.delay(math.min(n, 12) * 0.03, function() tween(r, 0.35, { BackgroundTransparency = 0.45 }) end)
			end
		end
	end
	-- old page slides out, new page slides in
	tween(old, 0.2, { GroupTransparency = 1, Position = UDim2.fromOffset(-16, 0) })
	task.delay(0.22, function()
		if current ~= oldIdx then old.Visible = false end
	end)
	new.Visible = true
	local line = new:FindFirstChild("Underline")
	if line then
		line.Size = UDim2.fromOffset(0, 2)
		tween(line, 0.6, { Size = UDim2.fromOffset(36, 2) })
	end
	new.Position = UDim2.fromOffset(16, 0)
	new.GroupTransparency = 1
	tween(new, 0.4, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
end

for i, b in ipairs(tabs) do
	local press = Instance.new("UIScale") press.Parent = b
	b.Activated:Connect(function()
		press.Scale = 0.92
		tween(press, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		selectTab(i)
	end)
	b.MouseEnter:Connect(function()
		if current ~= i then
			tween(b, 0.2, { TextColor3 = WHITE })
			tween(tabPads[i], 0.2, { PaddingLeft = UDim.new(0, 0) })
		end
	end)
	b.MouseLeave:Connect(function()
		if current ~= i then
			tween(b, 0.2, { TextColor3 = INACTIVE })
			tween(tabPads[i], 0.2, { PaddingLeft = UDim.new(0, 0) })
		end
	end)
end

---------------------------------------------------------------- input / drag
local dragging, dragStart, startPos
dragBar.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		tabs.pointer = i
		dragging, dragStart, startPos = true, i.Position, main.Position
	end
end)
UIS.InputChanged:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if i.UserInputType == Enum.UserInputType.Touch and i ~= tabs.pointer then return end
	if dragging then
		local d = i.Position - dragStart
		local vs = workspace.CurrentCamera.ViewportSize
			local nx = math.clamp(startPos.X.Offset + d.X, -vs.X / 2 + 90, vs.X / 2 - 90)
			local ny = math.clamp(startPos.Y.Offset + d.Y, -vs.Y / 2 + 40, vs.Y / 2 - 40)
			main.Position = UDim2.new(startPos.X.Scale, nx, startPos.Y.Scale, ny)
	end
	if activeDrag then activeDrag(i.Position.X) end
	if wheelDrag then wheelDrag(i.Position) end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if i.UserInputType == Enum.UserInputType.Touch and i ~= tabs.pointer then return end
		dragging, activeDrag, wheelDrag = false, nil, nil
		local vs, c = workspace.CurrentCamera.ViewportSize, main.AbsolutePosition + main.AbsoluteSize / 2
		local dx = math.clamp(c.X, 60, vs.X - 60) - c.X
		local dy = math.clamp(c.Y, 60, vs.Y - 60) - c.Y
		if dx ~= 0 or dy ~= 0 then
			tween(main, 0.3, { Position = main.Position + UDim2.fromOffset(dx, dy) })
		end
	end
end)

---------------------------------------------------------------- mobile toggle button
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "LHToggle"
toggleBtn.AnchorPoint = Vector2.new(0.5, 0.5) toggleBtn.Position = UDim2.new(0, 38, 0.5, 0)
toggleBtn.Size = UDim2.fromOffset(46, 46) toggleBtn.BackgroundColor3 = BLACK
toggleBtn.Text = "LH" toggleBtn.TextColor3 = WHITE toggleBtn.Font = Enum.Font.GothamBlack toggleBtn.TextSize = 16
toggleBtn.AutoButtonColor = false toggleBtn.ZIndex = 10
toggleBtn.Visible = showMobileUI toggleBtn.Parent = gui
corner(toggleBtn, 23)
local toggleStroke = stroke(toggleBtn, 0.5) toggleStroke.Thickness = 1.5
local btnScale = Instance.new("UIScale") btnScale.Parent = toggleBtn

---------------------------------------------------------------- open / close animation
local function setVisible(v)
	visible = v
	tween(toggleStroke, 0.3, { Transparency = v and 0 or 0.5 })
	if v then
		if not main.Visible then
			main.GroupTransparency = 1
		end
		main.Visible = true
		scale.Scale = fitScale() * 0.8
		tween(scale, 0.55, { Scale = fitScale() }, Enum.EasingStyle.Back)
		tween(main, 0.3, { GroupTransparency = 0 })

		-- tab names fade in one after another
		for i, t in ipairs(tabs) do
			t.TextTransparency = 1
			task.delay(0.06 * i, function()
				if visible then tween(t, 0.4, { TextTransparency = 0 }) end
			end)
		end
		-- current page rises in
		local p = pages[current]
		p.Position = UDim2.fromOffset(0, 14)
		p.GroupTransparency = 1
		task.delay(0.15, function()
			if visible then tween(p, 0.45, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }) end
		end)
	else
		dragging, activeDrag, wheelDrag = false, nil, nil
		tween(scale, 0.25, { Scale = fitScale() * 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tween(main, 0.25, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.28, function() if not visible then main.Visible = false end end)
	end
end

do
	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0) closeBtn.Position = UDim2.new(1, -10, 0, 6) closeBtn.Size = UDim2.fromOffset(24, 24)
	closeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30) closeBtn.BackgroundTransparency = 0.3 closeBtn.AutoButtonColor = false
	closeBtn.Text = "X" closeBtn.Font = Enum.Font.GothamBlack closeBtn.TextSize = 12 closeBtn.TextColor3 = GRAY
	closeBtn.ZIndex = 6 closeBtn.Parent = main
	corner(closeBtn, 5)
	closeBtn.MouseEnter:Connect(function()
		tween(closeBtn, 0.15, { BackgroundColor3 = WHITE, BackgroundTransparency = 0, TextColor3 = BLACK })
	end)
	closeBtn.MouseLeave:Connect(function()
		tween(closeBtn, 0.2, { BackgroundColor3 = Color3.fromRGB(30, 30, 30), BackgroundTransparency = 0.3, TextColor3 = GRAY })
	end)
	closeBtn.Activated:Connect(function() setVisible(false) end)
	local dot = Instance.new("Frame")
	dot.Position = UDim2.fromOffset(114, 16) dot.Size = UDim2.fromOffset(7, 7) dot.BackgroundColor3 = WHITE
	dot.BorderSizePixel = 0 dot.ZIndex = 5 dot.Parent = main
	corner(dot, 4)
	if not LITE then TweenService:Create(dot, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.8 }):Play() end
end

toggleBtn.Activated:Connect(function()
	if loading then return end
	-- little press bounce on the button
	tween(btnScale, 0.08, { Scale = 0.85 })
	task.delay(0.08, function() tween(btnScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
	setVisible(not visible)
end)

UIS.InputBegan:Connect(function(i, gp)
	if not gp and not loading and i.KeyCode == Enum.KeyCode.RightShift then setVisible(not visible) end
end)

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if visible then tween(scale, 0.2, { Scale = fitScale() }) end
end)

---------------------------------------------------------------- loading screen
do -- (scoped so the loading-screen locals do not count toward Lua's 200-local limit)
local LOAD_TIME = 3 -- seconds before the menu opens

-- >>> PASTE YOUR LOGO'S IMAGE ID HERE (the number after rbxassetid://) <<<
-- Upload the LuianHUB logo as an Image in Roblox (Creator Hub / Asset Manager), then paste the ID.
local LOGO_ID = "rbxassetid://122034740264518"

main.Visible = false
visible = false

local loader = Instance.new("ScreenGui")
loader.Name = "LuianHUBLoader" loader.ResetOnSpawn = false loader.IgnoreGuiInset = true
loader.DisplayOrder = 1000 loader.OnTopOfCoreBlur = true
loader.Parent = player:WaitForChild("PlayerGui")

-- small centered card (CanvasGroup clips the snow and logo to the rounded corners)
local loadBg = Instance.new("CanvasGroup")
loadBg.AnchorPoint = Vector2.new(0.5, 0.5) loadBg.Position = UDim2.fromScale(0.5, 0.5)
loadBg.Size = UDim2.fromOffset(420, 240) loadBg.BackgroundColor3 = BLACK loadBg.BorderSizePixel = 0
loadBg.Parent = loader
corner(loadBg, 14) stroke(loadBg, 0.75)
local loadScale = Instance.new("UIScale") loadScale.Scale = 0.85 loadScale.Parent = loadBg
local function loaderFit()
	return math.min(1, (workspace.CurrentCamera.ViewportSize.X * 0.92) / 420)
end
tween(loadScale, 0.5, { Scale = loaderFit() }, Enum.EasingStyle.Back)

-- LuianHUB logo (wide 3:1 image, so the box is 3x wider than tall; Fit keeps it undistorted)
local loadLogo = Instance.new("ImageLabel")
loadLogo.Name = "Logo"
loadLogo.AnchorPoint = Vector2.new(0.5, 0.5) loadLogo.Position = UDim2.new(0.5, 0, 0, 100)
loadLogo.Size = UDim2.fromOffset(372, 124) loadLogo.BackgroundTransparency = 1
loadLogo.Image = LOGO_ID loadLogo.ScaleType = Enum.ScaleType.Fit
loadLogo.ImageTransparency = 1 loadLogo.ZIndex = 1 loadLogo.Parent = loadBg
tween(loadLogo, 0.6, { ImageTransparency = 0 }, Enum.EasingStyle.Quad) -- fades in with the card

-- text fallback, shown only if the logo image fails to load
local logoFallback = label(loadBg, "LuianHUB", 38, Enum.Font.GothamBlack)
logoFallback.AnchorPoint = Vector2.new(0.5, 0.5) logoFallback.Position = UDim2.new(0.5, 0, 0, 100)
logoFallback.Size = UDim2.fromOffset(372, 60) logoFallback.ZIndex = 1 logoFallback.Visible = false

-- checks the logo and reports in the Output window (View > Output in Studio, or F9 in game)
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({ loadLogo }, function(id, status)
		if status == Enum.AssetFetchStatus.Success then
			print("[LuianHUB] logo loaded OK:", id)
		else
			warn("[LuianHUB] logo FAILED to load (" .. tostring(status) .. "): " .. tostring(id)
				.. " -- usually a Decal ID instead of an Image ID, or the image is still in moderation")
			loadLogo.Visible = false
			logoFallback.Visible = true
		end
	end)
end)

local loadSnow = Instance.new("Frame") -- snow falls over the logo
loadSnow.Size = UDim2.fromScale(1, 1) loadSnow.BackgroundTransparency = 1 loadSnow.ZIndex = 2 loadSnow.Parent = loadBg

local loadTitle = label(loadBg, "Loading", 12, Enum.Font.GothamBold, GRAY)
loadTitle.AnchorPoint = Vector2.new(0.5, 1) loadTitle.Position = UDim2.new(0.5, 0, 1, -42)
loadTitle.Size = UDim2.fromOffset(200, 16) loadTitle.ZIndex = 3

local loadTrack = Instance.new("Frame")
loadTrack.AnchorPoint = Vector2.new(0.5, 1) loadTrack.Position = UDim2.new(0.5, 0, 1, -30)
loadTrack.Size = UDim2.new(0.72, 0, 0, 5) loadTrack.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
loadTrack.BorderSizePixel = 0 loadTrack.ZIndex = 3 loadTrack.Parent = loadBg
corner(loadTrack, 3)
local loadFill = Instance.new("Frame")
loadFill.Size = UDim2.fromScale(0, 1) loadFill.BackgroundColor3 = WHITE loadFill.BorderSizePixel = 0
loadFill.ZIndex = 4 loadFill.Parent = loadTrack
corner(loadFill, 3)

local loadPct = label(loadBg, "0%", 12, Enum.Font.GothamBold, GRAY)
loadPct.AnchorPoint = Vector2.new(0.5, 1) loadPct.Position = UDim2.new(0.5, 0, 1, -8)
loadPct.Size = UDim2.fromOffset(100, 16) loadPct.ZIndex = 3

-- snowdrop animation (same effect as before, now inside the card)
task.spawn(function()
	local rng = Random.new()
	while loadBg.Parent do
		local s = rng:NextInteger(2, 6)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(s, s) f.BackgroundColor3 = WHITE f.BorderSizePixel = 0
		f.BackgroundTransparency = rng:NextNumber(0.15, 0.7) f.ZIndex = 2
		local x = rng:NextNumber()
		f.Position = UDim2.new(x, 0, 0, -10) f.Parent = loadSnow corner(f, s)
		local tw = TweenService:Create(f, TweenInfo.new(rng:NextNumber(3, 6), Enum.EasingStyle.Linear),
			{ Position = UDim2.new(x + rng:NextNumber(-0.06, 0.06), 0, 1, 10) })
		tw.Completed:Once(function() f:Destroy() end)
		tw:Play()
		task.wait(LITE and 0.15 or 0.04)
	end
end)

-- progress bar + animated dots, then fade out and open the menu
task.spawn(function()
	local start = os.clock()
	while true do
		local t = math.clamp((os.clock() - start) / LOAD_TIME, 0, 1)
		local p = t * t * (3 - 2 * t) -- smooth start and end
		loadFill.Size = UDim2.fromScale(p, 1)
		loadPct.Text = math.floor(p * 100 + 0.5) .. "%"
		loadTitle.Text = "Loading" .. string.rep(".", math.floor((os.clock() - start) * 3) % 4)
		if t >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	loading = false
	setVisible(true) -- menu rises in while the card fades away
	tween(loadBg, 0.6, { GroupTransparency = 1 }, Enum.EasingStyle.Quad)
	tween(loadScale, 0.6, { Scale = loaderFit() * 1.05 }, Enum.EasingStyle.Quad)
	task.wait(0.7)
	loader:Destroy()
end)

end -- end of loading screen scope

---------------------------------------------------------------- snowfall
task.spawn(function()
	local rng = Random.new()
	while gui.Parent do
		if visible and snowOn then
			local s = rng:NextInteger(2, 5)
			local f = Instance.new("Frame")
			f.Size = UDim2.fromOffset(s, s) f.BackgroundColor3 = WHITE f.BorderSizePixel = 0
			f.BackgroundTransparency = rng:NextNumber(0.2, 0.7)
			local x = rng:NextNumber()
			f.Position = UDim2.new(x, 0, 0, -8) f.Parent = snow corner(f, s)
			local tw = TweenService:Create(f, TweenInfo.new(rng:NextNumber(4, 8), Enum.EasingStyle.Linear),
				{ Position = UDim2.new(x + rng:NextNumber(-0.08, 0.08), 0, 1, 8) })
			tw.Completed:Once(function() f:Destroy() end)
			tw:Play()
		end
		task.wait(snowWait)
	end
end)
