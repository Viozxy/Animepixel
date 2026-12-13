-- Anime Pixel Legends: Auto Summon x50 + Discord แจ้ง Mythic ขึ้นไป
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local CONFIG = {
    WebhookUrl = "ใส่ลิงก์ webhook ตรงนี้",
    SummonRemote = "ชื่อRemoteสุ่ม",   -- ดูจาก Remote Spy
    UseInvoke = true,                  -- true = InvokeServer, false = FireServer
    SummonArgs = function() return 50 end, -- แก้ให้ตรงกับที่ Remote Spy เห็น
    Delay = 0.05,                      -- ยิ่งน้อยยิ่งไว (ถ้าโดนเตะให้เพิ่ม)
    Rarities = {"mythic", "secret", "exclusive"}, -- Mythic ขึ้นไป
}

getgenv().AutoSummon = true -- ตั้งเป็น false เพื่อหยุด

local function httpRequest(data)
    local fn = request or http_request or (syn and syn.request)
    if fn then return fn(data) end
end

local function findRemote(name)
    for _, v in ipairs(RS:GetDescendants()) do
        if v.Name == name and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) then
            return v
        end
    end
end

-- แปลงผลลัพธ์ (table ซ้อนกัน) เป็นข้อความรายการเดียว
local function flatten(v, out, depth)
    out = out or {}
    depth = depth or 0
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

local function sendWebhook(text)
    httpRequest({
        Url = CONFIG.WebhookUrl,
        Method = "POST",
        Headers = {["Content-Type"] = "application/json"},
        Body = HttpService:JSONEncode({
            embeds = {{
                title = "🎉 ได้ตัวละครหายาก!",
                description = text,
                color = 16711680,
                footer = {text = "Player: " .. Players.LocalPlayer.Name},
            }},
        }),
    })
end

local function checkResult(result)
    local parts = flatten(result)
    local joined = table.concat(parts, " | ")
    local lower = joined:lower()
    for _, r in ipairs(CONFIG.Rarities) do
        if lower:find(r, 1, true) then
            sendWebhook("เจอ **" .. r:upper() .. "**\n```" .. joined:sub(1, 900) .. "```")
            return
        end
    end
end

local remote = findRemote(CONFIG.SummonRemote)
assert(remote, "หา Remote ไม่เจอ: " .. CONFIG.SummonRemote)

-- กรณีเกมส่งผลสุ่มกลับมาทาง OnClientEvent
if remote:IsA("RemoteEvent") then
    remote.OnClientEvent:Connect(function(...)
        checkResult({...})
    end)
end

task.spawn(function()
    while getgenv().AutoSummon do
        local ok, res = pcall(function()
            if CONFIG.UseInvoke and remote:IsA("RemoteFunction") then
                return remote:InvokeServer(CONFIG.SummonArgs())
            else
                remote:FireServer(CONFIG.SummonArgs())
            end
        end)
        if ok and res then checkResult(res) end
        task.wait(CONFIG.Delay)
    end
end)
