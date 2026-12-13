-- Anime Pixel Legends: Dashboard + Auto Summon x50 + Discord แจ้ง Mythic ขึ้นไป
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local KEYWORDS = {"roll", "summon", "gacha", "hatch", "draw", "pull", "egg", "spin", "banner"}
local BLACKLIST = {"libmp"}
local WHITE = Color3.new(1, 1, 1)

local S = {
    Webhook = getgenv().APL_Webhook or "",
    Delay = 0.05,
    MaxRounds = 0,           -- 0 = ไม่จำกัด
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

-- ===== GUI =====
local guiParent
pcall(function() guiParent = (gethui and gethui()) or game:GetService("CoreGui") end)
guiParent = guiParent or LP:WaitForChild("PlayerGui")
local old = guiParent:FindFirstChild("APL_Dashboard")
if old then old:Destroy() end

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local gui = mk("ScreenGui", {Name = "APL_Dashboard", ResetOnSpawn = false}, guiParent)
local main = mk("Frame", {
    Size = UDim2.new(0, 300, 0, 330), Position = UDim2.new(0, 10, 0, 50),
    BackgroundColor3 = Color3.fromRGB(25, 25, 35), BorderSizePixel = 0,
}, gui)
local title = mk("TextButton", {
    Size = UDim2.new(1, -34, 0, 28), BackgroundColor3 = Color3.fromRGB(60, 40, 120),
    Text = "Anime Pixel Legends • Dashboard", TextColor3 = WHITE, TextSize = 13,
    AutoButtonColor = false, BorderSizePixel = 0,
}, main)
local minBtn = mk("TextButton", {
    Size = UDim2.new(0, 34, 0, 28), Position = UDim2.new(1, -34, 0, 0),
    BackgroundColor3 = Color3.fromRGB(90, 60, 160), Text = "–", TextColor3 = WHITE,
    TextSize = 18, BorderSizePixel = 0,
}, main)
local body = mk("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -28), Position = UDim2.new(0, 0, 0, 28),
    BackgroundTransparency = 1, BorderSizePixel = 0,
    CanvasSize = UDim2.new(0, 0, 0, 480), ScrollBarThickness = 4,
}, main)

-- ลากย้ายหน้าต่าง
local dragging, dragStart, startPos
title.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging, dragStart, startPos = true, i.Position, main.Position
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
        local d = i.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, 300, 0, 28) or UDim2.new(0, 300, 0, 330)
    minBtn.Text = minimized and "+" or "–"
end)

-- สถิติ
local stats = mk("TextLabel", {
    Position = UDim2.new(0, 8, 0, 6), Size = UDim2.new(1, -16, 0, 92),
    BackgroundColor3 = Color3.fromRGB(35, 35, 50), TextColor3 = WHITE, TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Text = "", BorderSizePixel = 0,
}, body)

local startBtn = mk("TextButton", {
    Position = UDim2.new(0, 8, 0, 104), Size = UDim2.new(1, -16, 0, 34),
    BackgroundColor3 = Color3.fromRGB(40, 150, 70), Text = "▶ เริ่มสุ่ม",
    TextColor3 = WHITE, TextSize = 16, BorderSizePixel = 0,
}, body)

local hookBox = mk("TextBox", {
    Position = UDim2.new(0, 8, 0, 146), Size = UDim2.new(1, -16, 0, 30),
    BackgroundColor3 = Color3.fromRGB(45, 45, 60), TextColor3 = WHITE, TextSize = 12,
    PlaceholderText = "วางลิงก์ Discord webhook ตรงนี้", Text = S.Webhook,
    ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
}, body)
local saveBtn = mk("TextButton", {
    Position = UDim2.new(0, 8, 0, 182), Size = UDim2.new(1, -16, 0, 30),
    BackgroundColor3 = Color3.fromRGB(70, 90, 200), Text = "💾 บันทึก + ทดสอบ Discord",
    TextColor3 = WHITE, TextSize = 14, BorderSizePixel = 0,
}, body)

local function row(y, text, default, cb)
    mk("TextLabel", {
        Position = UDim2.new(0, 8, 0, y), Size = UDim2.new(0.55, -8, 0, 28),
        BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, body)
    local box = mk("TextBox", {
        Position = UDim2.new(0.55, 0, 0, y), Size = UDim2.new(0.45, -8, 0, 28),
        BackgroundColor3 = Color3.fromRGB(45, 45, 60), Text = tostring(default),
        TextColor3 = WHITE, TextSize = 14, ClearTextOnFocus = false, BorderSizePixel = 0,
    }, body)
    box.FocusLost:Connect(function() cb(box) end)
end

row(218, "หน่วงต่อรอบ (วิ)", S.Delay, function(box)
    local v = tonumber(box.Text)
    if v and v >= 0 then S.Delay = v else box.Text = tostring(S.Delay) end
end)
row(250, "หยุดหลังกี่รอบ (0=ไม่จำกัด)", S.MaxRounds, function(box)
    local v = tonumber(box.Text)
    if v and v >= 0 then S.MaxRounds = math.floor(v) else box.Text = tostring(S.MaxRounds) end
end)

for i, name in ipairs({"mythic", "secret", "exclusive"}) do
    local b = mk("TextButton", {
        Position = UDim2.new((i - 1) / 3, 4, 0, 284), Size = UDim2.new(1 / 3, -6, 0, 28),
        BackgroundColor3 = Color3.fromRGB(60, 60, 80), TextColor3 = WHITE, TextSize = 13,
        Text = "✅ " .. name, BorderSizePixel = 0,
    }, body)
    b.MouseButton1Click:Connect(function()
        S.Rarities[name] = not S.Rarities[name]
        b.Text = (S.Rarities[name] and "✅ " or "❌ ") .. name
    end)
end

local relearnBtn = mk("TextButton", {
    Position = UDim2.new(0, 8, 0, 318), Size = UDim2.new(1, -16, 0, 28),
    BackgroundColor3 = Color3.fromRGB(120, 80, 30), Text = "🔄 จับ Remote ใหม่ (ถ้า Roll ใช้ไม่ได้)",
    TextColor3 = WHITE, TextSize = 13, BorderSizePixel = 0,
}, body)

local logLabel = mk("TextLabel", {
    Position = UDim2.new(0, 8, 0, 354), Size = UDim2.new(1, -16, 0, 110),
    BackgroundColor3 = Color3.fromRGB(15, 15, 22), TextColor3 = Color3.fromRGB(200, 200, 220),
    TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true, Text = "", BorderSizePixel = 0,
}, body)

local logs = {}
local function log(msg)
    table.insert(logs, os.date("%H:%M:%S ") .. msg)
    if #logs > 7 then table.remove(logs, 1) end
    logLabel.Text = table.concat(logs, "\n")
    print("[APL] " .. msg)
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
            footer = {text = "Player: " .. LP.Name},
        }}}),
    })
    local code = ok and res and (res.StatusCode or res.Status)
    local good = ok and res ~= nil and (code == nil or (code >= 200 and code < 300))
    log(good and "Discord ✅ ส่งสำเร็จ" or ("Discord ❌ ส่งไม่สำเร็จ (" .. tostring(code or res) .. ")"))
    return good
end

saveBtn.MouseButton1Click:Connect(function()
    S.Webhook = hookBox.Text:gsub("%s+", "")
    task.spawn(function()
        sendWebhook("✅ ทดสอบ Dashboard", "เชื่อมต่อ webhook สำเร็จ พร้อมแจ้งเตือน Mythic ขึ้นไป", 5763719)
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
                    sendWebhook("🎉 ได้ตัวละครหายาก!", "เจอ **" .. name:upper() .. "**\n```" .. joined:sub(1, 900) .. "```")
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

-- โหมดจับ Remote จากการกดในเกม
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
        log("ยังไม่มี Remote → กด 'จับ Remote ใหม่' แล้วกดสุ่มในเกม")
        return
    end
    S.Running = on
    if on then
        S.Rounds, S.StartTime = 0, os.clock()
    else
        S.Elapsed = S.Elapsed + (os.clock() - S.StartTime)
    end
    startBtn.Text = on and "⏹ หยุดสุ่ม" or "▶ เริ่มสุ่ม"
    startBtn.BackgroundColor3 = on and Color3.fromRGB(180, 50, 50) or Color3.fromRGB(40, 150, 70)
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
        stats.Text = string.format(
            " สถานะ: %s\n Remote: %s\n สุ่มรอบนี้: %d รอบ (≈ %d ตัว)\n Mythic ขึ้นไป: %d ครั้ง\n เวลารวม: %02d:%02d",
            S.Running and "▶ กำลังสุ่ม" or "⏸ หยุด",
            S.Remote and S.Remote.Name or "ยังไม่ได้เลือก",
            S.Rounds, S.Rounds * 50, S.Hits, math.floor(t / 60), math.floor(t % 60)
        )
        task.wait(0.5)
    end
end)

-- Anti-AFK
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

log("พร้อมแล้ว วาง webhook → กดบันทึก → กดเริ่มสุ่ม")
