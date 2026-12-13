-- Dentiny | Anime Pixel Legends: Dashboard + Auto Summon x50 + Discord แจ้ง Mythic ขึ้นไป
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local BRAND = "DENTINY"
local GAME_NAME = "ANIME PIXEL LEGENDS"

local KEYWORDS = {"roll", "summon", "gacha", "hatch", "draw", "pull", "egg", "spin", "banner"}
local BLACKLIST = {"libmp"}

local S = {
    Webhook = getgenv().APL_Webhook or "",
    Delay = 0.05,
    MaxRounds = 0, -- 0 = ไม่จำกัด
    Running = false,
    Learn = false,
    Rounds = 0,
    Hits = 0,
    StartTime = 0,
    Elapsed = 0,
    Rarities = {mythic = true, secret = true, exclusive = true},
    Remote = nil, Method = nil, Args = nil,
    LastNotify = 0,
}

-- ===== สี =====
local C = {
    White = Color3.new(1, 1, 1),
    Card = Color3.fromRGB(40, 34, 68),
    Field = Color3.fromRGB(22, 19, 40),
    Purple = Color3.fromRGB(139, 92, 246),
    Pink = Color3.fromRGB(236, 72, 153),
    Gold = Color3.fromRGB(251, 191, 36),
    Green = Color3.fromRGB(34, 197, 94),
    Red = Color3.fromRGB(239, 68, 68),
    Muted = Color3.fromRGB(160, 155, 190),
    Text = Color3.fromRGB(240, 238, 250),
}

-- ===== ตัวช่วยสร้าง UI =====
local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r) return mk("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function stroke(o, color, t, tr)
    return mk("UIStroke", {Color = color, Thickness = t or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function gradient(o, c0, c1, rot)
    return mk("UIGradient", {Color = ColorSequence.new(c0, c1), Rotation = rot or 0}, o)
end

local guiParent
pcall(function() guiParent = (gethui and gethui()) or game:GetService("CoreGui") end)
guiParent = guiParent or LP:WaitForChild("PlayerGui")
local oldGui = guiParent:FindFirstChild("Dentiny_APL")
if oldGui then oldGui:Destroy() end

local gui = mk("ScreenGui", {Name = "Dentiny_APL", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, guiParent)

-- ===== หน้าต่างหลัก =====
local main = mk("Frame", {
    Size = UDim2.new(0, 320, 0, 440), Position = UDim2.new(0, 10, 0, 50),
    BackgroundColor3 = C.White, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(main, 16)
gradient(main, Color3.fromRGB(34, 27, 66), Color3.fromRGB(14, 12, 28), 90)
stroke(main, C.Purple, 2, 0.15)

-- ส่วนหัว
local header = mk("Frame", {Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Active = true}, main)
local brand = mk("TextLabel", {
    Position = UDim2.new(0, 16, 0, 8), Size = UDim2.new(1, -70, 0, 28),
    BackgroundTransparency = 1, Text = "✦ " .. BRAND, TextColor3 = C.White,
    Font = Enum.Font.GothamBlack, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
gradient(brand, C.Gold, C.Pink, 0)
mk("TextLabel", {
    Position = UDim2.new(0, 16, 0, 36), Size = UDim2.new(1, -70, 0, 16),
    BackgroundTransparency = 1, Text = GAME_NAME, TextColor3 = C.Muted,
    Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local minBtn = mk("TextButton", {
    Position = UDim2.new(1, -46, 0, 14), Size = UDim2.new(0, 32, 0, 32),
    BackgroundColor3 = C.Card, Text = "–", TextColor3 = C.White,
    Font = Enum.Font.GothamBold, TextSize = 20, AutoButtonColor = true,
}, header)
corner(minBtn, 10)
stroke(minBtn, C.Purple, 1, 0.4)
mk("Frame", {
    Position = UDim2.new(0, 12, 1, -1), Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = C.Purple, BackgroundTransparency = 0.6, BorderSizePixel = 0,
}, header)

-- ปุ่มวงกลมตอนย่อ
local mini = mk("TextButton", {
    Size = UDim2.new(0, 48, 0, 48), Position = main.Position, BackgroundColor3 = C.White,
    Text = "D", TextColor3 = C.White, Font = Enum.Font.GothamBlack, TextSize = 24,
    Visible = false,
}, gui)
corner(mini, 24)
gradient(mini, C.Purple, C.Pink, 45)
stroke(mini, C.Gold, 2, 0)

-- ลากย้าย
local function makeDraggable(handle, target, onMove)
    local dragging, dragStart, startPos
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, dragStart, startPos = true, i.Position, target.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            if onMove then onMove() end
        end
    end)
end
makeDraggable(header, main)

minBtn.MouseButton1Click:Connect(function()
    mini.Position = main.Position
    main.Visible = false
    mini.Visible = true
end)
mini.MouseButton1Click:Connect(function()
    main.Position = mini.Position
    mini.Visible = false
    main.Visible = true
end)

-- ===== เนื้อหา =====
local body = mk("ScrollingFrame", {
    Position = UDim2.new(0, 0, 0, 64), Size = UDim2.new(1, 0, 1, -64),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
mk("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, body)
mk("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, body)

local order = 0
local function nextOrder() order = order + 1 return order end

-- สถานะ
local statusPill = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.Card, LayoutOrder = nextOrder(),
}, body)
corner(statusPill, 15)
local dot = mk("Frame", {
    Position = UDim2.new(0, 12, 0.5, -5), Size = UDim2.new(0, 10, 0, 10),
    BackgroundColor3 = C.Muted, BorderSizePixel = 0,
}, statusPill)
corner(dot, 5)
local statusText = mk("TextLabel", {
    Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(1, -40, 1, 0),
    BackgroundTransparency = 1, Text = "หยุดอยู่", TextColor3 = C.Text,
    Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
}, statusPill)

-- การ์ดสถิติ
local grid = mk("Frame", {Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1, LayoutOrder = nextOrder()}, body)
mk("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 56), CellPadding = UDim2.new(0, 8, 0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder}, grid)

local function statCard(caption, accent, idx)
    local f = mk("Frame", {BackgroundColor3 = C.Card, LayoutOrder = idx}, grid)
    corner(f, 12)
    stroke(f, accent, 1, 0.6)
    local v = mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 28),
        BackgroundTransparency = 1, Text = "0", TextColor3 = accent,
        Font = Enum.Font.GothamBold, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    mk("TextLabel", {
        Position = UDim2.new(0, 10, 0, 34), Size = UDim2.new(1, -20, 0, 16),
        BackgroundTransparency = 1, Text = caption, TextColor3 = C.Muted,
        Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    return v
end
local vRounds = statCard("รอบที่สุ่ม (x50)", C.Purple, 1)
local vChars = statCard("ตัวละครประมาณ", C.Gold, 2)
local vHits = statCard("Mythic ขึ้นไป", C.Pink, 3)
local vTime = statCard("เวลารวม", C.Green, 4)

-- ปุ่มเริ่ม/หยุด
local startBtn = mk("TextButton", {
    Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.Green, Text = "▶  เริ่มสุ่ม",
    TextColor3 = C.White, Font = Enum.Font.GothamBold, TextSize = 17, LayoutOrder = nextOrder(),
}, body)
corner(startBtn, 12)
gradient(startBtn, C.White, Color3.fromRGB(180, 180, 180), 90)

local function section(text)
    return mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = text,
        TextColor3 = C.Gold, Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
    }, body)
end

-- Discord
section("DISCORD WEBHOOK")
local hookBox = mk("TextBox", {
    Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Field, TextColor3 = C.Text,
    PlaceholderText = "วางลิงก์ webhook ตรงนี้", PlaceholderColor3 = C.Muted,
    Text = S.Webhook, Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
}, body)
corner(hookBox, 10)
stroke(hookBox, C.Purple, 1, 0.5)
mk("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, hookBox)

local saveBtn = mk("TextButton", {
    Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Purple, Text = "💾  บันทึก + ทดสอบ Discord",
    TextColor3 = C.White, Font = Enum.Font.GothamBold, TextSize = 13, LayoutOrder = nextOrder(),
}, body)
corner(saveBtn, 10)
gradient(saveBtn, C.White, Color3.fromRGB(190, 190, 190), 90)

-- ตั้งค่า
section("ตั้งค่า")
local setRow = mk("Frame", {Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, LayoutOrder = nextOrder()}, body)

local function field(x, w, caption, default, cb)
    mk("TextLabel", {
        Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(w, -4, 0, 16),
        BackgroundTransparency = 1, Text = caption, TextColor3 = C.Muted,
        Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    }, setRow)
    local box = mk("TextBox", {
        Position = UDim2.new(x, 0, 0, 20), Size = UDim2.new(w, -4, 0, 34),
        BackgroundColor3 = C.Field, Text = tostring(default), TextColor3 = C.Text,
        Font = Enum.Font.GothamBold, TextSize = 14, ClearTextOnFocus = false,
    }, setRow)
    corner(box, 10)
    stroke(box, C.Purple, 1, 0.5)
    box.FocusLost:Connect(function() cb(box) end)
end
field(0, 0.5, "หน่วงต่อรอบ (วิ)", S.Delay, function(box)
    local v = tonumber(box.Text)
    if v and v >= 0 then S.Delay = v else box.Text = tostring(S.Delay) end
end)
field(0.5, 0.5, "หยุดหลังกี่รอบ (0=ไม่จำกัด)", S.MaxRounds, function(box)
    local v = tonumber(box.Text)
    if v and v >= 0 then S.MaxRounds = math.floor(v) else box.Text = tostring(S.MaxRounds) end
end)

-- เลือกความหายาก
section("แจ้งเตือนเมื่อได้")
local pillRow = mk("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = nextOrder()}, body)
mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder}, pillRow)
local pillColors = {mythic = C.Pink, secret = C.Gold, exclusive = C.Purple}
for i, name in ipairs({"mythic", "secret", "exclusive"}) do
    local b = mk("TextButton", {
        Size = UDim2.new(1 / 3, -4, 1, 0), BackgroundColor3 = pillColors[name],
        Text = name:upper(), TextColor3 = C.White, Font = Enum.Font.GothamBold,
        TextSize = 11, LayoutOrder = i,
    }, pillRow)
    corner(b, 16)
    b.MouseButton1Click:Connect(function()
        S.Rarities[name] = not S.Rarities[name]
        b.BackgroundColor3 = S.Rarities[name] and pillColors[name] or C.Field
        b.TextColor3 = S.Rarities[name] and C.White or C.Muted
    end)
end

local relearnBtn = mk("TextButton", {
    Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.Card,
    Text = "🔄  จับ Remote ใหม่ (ถ้า Roll ใช้ไม่ได้)", TextColor3 = C.Text,
    Font = Enum.Font.GothamMedium, TextSize = 12, LayoutOrder = nextOrder(),
}, body)
corner(relearnBtn, 10)
stroke(relearnBtn, C.Gold, 1, 0.6)

-- บันทึกเหตุการณ์
section("LOG")
local logLabel = mk("TextLabel", {
    Size = UDim2.new(1, 0, 0, 104), BackgroundColor3 = C.Field, TextColor3 = C.Muted,
    Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = "",
    LayoutOrder = nextOrder(),
}, body)
corner(logLabel, 10)
mk("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, logLabel)

mk("TextLabel", {
    Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
    Text = BRAND .. " • " .. GAME_NAME, TextColor3 = C.Muted,
    Font = Enum.Font.Gotham, TextSize = 10, LayoutOrder = nextOrder(),
}, body)

local logs = {}
local function log(msg)
    table.insert(logs, os.date("%H:%M:%S ") .. msg)
    if #logs > 6 then table.remove(logs, 1) end
    logLabel.Text = table.concat(logs, "\n")
    print("[" .. BRAND .. "] " .. msg)
end

-- ===== Discord =====
local function httpRequest(data)
    local fn = request or http_request or (syn and syn.request)
    if not fn then return nil end
    return fn(data)
end

local function sendWebhook(titleText, desc, color)
    if not S.Webhook:find("^https://") then
        log("ยังไม่ได้ใส่ลิงก์ webhook")
        return false
    end
    local ok, res = pcall(httpRequest, {
        Url = S.Webhook, Method = "POST",
        Headers = {["Content-Type"] = "application/json"},
        Body = HttpService:JSONEncode({embeds = {{
            title = titleText, description = desc, color = color or 16711680,
            footer = {text = BRAND .. " • " .. GAME_NAME .. " • " .. LP.Name},
        }}}),
    })
    local code = ok and res and (res.StatusCode or res.Status)
    local good = ok and res ~= nil and (code == nil or (code >= 200 and code < 300))
    log(good and "Discord ✅ ส่งสำเร็จ" or ("Discord ❌ ส่งไม่สำเร็จ (" .. tostring(code or res) .. ")"))
    return good
end

saveBtn.MouseButton1Click:Connect(function()
    S.Webhook = (hookBox.Text:gsub("%s+", ""))
    task.spawn(function()
        sendWebhook("✅ " .. BRAND .. " | ทดสอบ webhook", "เชื่อมต่อสำเร็จ พร้อมแจ้งเตือน Mythic ขึ้นไป", 5763719)
    end)
end)

local function flatten(v, out, depth)
    out, depth = out or {}, depth or 0
    if depth > 5 then return out end
    if type(v) == "table" then
        for k, x in pairs(v) do
            flatten(k, out, depth + 1)
            flatten(x, out, depth + 1)
        end
    elseif v ~= nil then
        table.insert(out, tostring(v))
    end
    return out
end

local function checkResult(result)
    local joined = table.concat(flatten(result), " | ")
    local lower = joined:lower()
    for name, on in pairs(S.Rarities) do
        if on and lower:find(name, 1, true) then
            S.Hits = S.Hits + 1
            if os.clock() - S.LastNotify >= 1 then
                S.LastNotify = os.clock()
                task.spawn(function()
                    sendWebhook("🎉 " .. BRAND .. " | ได้ตัวละครหายาก!",
                        "เจอ **" .. name:upper() .. "**\n```" .. joined:sub(1, 900) .. "```")
                end)
            end
            return
        end
    end
end

local function watch(inst)
    if inst:IsA("RemoteEvent") then
        pcall(function() inst.OnClientEvent:Connect(function(...) checkResult({...}) end) end)
    end
end
for _, v in ipairs(RS:GetDescendants()) do watch(v) end
RS.DescendantAdded:Connect(watch)

-- ===== เลือก Remote =====
local function setRemote(r, method, args)
    S.Remote, S.Method, S.Args = r, method, args
    log("ใช้ Remote: " .. r.Name .. " (" .. method .. ")")
end

local function findRoll()
    for _, v in ipairs(RS:GetDescendants()) do
        if v.Name == "Roll" and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) then return v end
    end
end

local roll = findRoll()
if roll then
    setRemote(roll, roll:IsA("RemoteFunction") and "InvokeServer" or "FireServer", table.pack(50))
else
    log("ไม่พบ Remote ชื่อ Roll → กด 'จับ Remote ใหม่'")
end

local function handler(self, method, ...)
    if not S.Learn then return end
    if method ~= "FireServer" and method ~= "InvokeServer" then return end
    if checkcaller and checkcaller() then return end
    if typeof(self) ~= "Instance" then return end
    local n = self.Name:lower()
    for _, b in ipairs(BLACKLIST) do if n:find(b, 1, true) then return end end
    for _, k in ipairs(KEYWORDS) do
        if n:find(k, 1, true) then
            S.Learn = false
            local r, m, a = self, method, table.pack(...)
            task.defer(function() setRemote(r, m, a) end)
            return
        end
    end
end

local hooked = false
if hookmetamethod and getnamecallmethod then
    local oldNC
    hooked = pcall(function()
        oldNC = hookmetamethod(game, "__namecall", function(self, ...)
            handler(self, getnamecallmethod(), ...)
            return oldNC(self, ...)
        end)
    end)
end
if not hooked and getrawmetatable and getnamecallmethod then
    hooked = pcall(function()
        local mt = getrawmetatable(game)
        local oldNC = mt.__namecall
        if setreadonly then setreadonly(mt, false) elseif make_writeable then make_writeable(mt) end
        local function h(self, ...)
            handler(self, getnamecallmethod(), ...)
            return oldNC(self, ...)
        end
        mt.__namecall = newcclosure and newcclosure(h) or h
    end)
end

relearnBtn.MouseButton1Click:Connect(function()
    if not hooked then
        log("executor นี้ดักไม่ได้ → ใช้ Roll อัตโนมัติเท่านั้น")
        return
    end
    S.Learn = true
    log("กดสุ่มในเกมหนึ่งครั้ง เพื่อจับ Remote ใหม่")
end)

-- ===== เริ่ม/หยุด =====
local function setRunning(on)
    if on and not S.Remote then
        log("ยังไม่มี Remote → กด 'จับ Remote ใหม่'")
        return
    end
    S.Running = on
    if on then
        S.Rounds, S.StartTime = 0, os.clock()
    else
        S.Elapsed = S.Elapsed + (os.clock() - S.StartTime)
    end
    startBtn.Text = on and "⏹  หยุดสุ่ม" or "▶  เริ่มสุ่ม"
    startBtn.BackgroundColor3 = on and C.Red or C.Green
    dot.BackgroundColor3 = on and C.Green or C.Muted
    statusText.Text = on and "กำลังสุ่มอัตโนมัติ..." or "หยุดอยู่"
    log(on and "เริ่มสุ่มอัตโนมัติ" or "หยุดสุ่มแล้ว")
end
startBtn.MouseButton1Click:Connect(function() setRunning(not S.Running) end)

task.spawn(function()
    while true do
        if S.Running and S.Remote then
            local ok, res = pcall(function()
                if S.Method == "InvokeServer" then
                    return S.Remote:InvokeServer(table.unpack(S.Args, 1, S.Args.n))
                else
                    S.Remote:FireServer(table.unpack(S.Args, 1, S.Args.n))
                end
            end)
            S.Rounds = S.Rounds + 1
            if ok and res then checkResult(res) end
            if S.MaxRounds > 0 and S.Rounds >= S.MaxRounds then
                setRunning(false)
                log("ครบ " .. S.MaxRounds .. " รอบแล้ว")
            end
        end
        task.wait(S.Delay)
    end
end)

-- อัปเดตสถิติ
task.spawn(function()
    while gui.Parent do
        local t = S.Elapsed + (S.Running and (os.clock() - S.StartTime) or 0)
        vRounds.Text = tostring(S.Rounds)
        vChars.Text = tostring(S.Rounds * 50)
        vHits.Text = tostring(S.Hits)
        vTime.Text = string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t % 3600 / 60), math.floor(t % 60))
        task.wait(0.5)
    end
end)

-- Anti-AFK
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

log("พร้อมแล้ว วาง webhook → บันทึก → เริ่มสุ่ม")
