local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CurrentSelectedPlayer = nil

-- ลิงก์ Webhook ของมึง
local WebhookURL = "https://discord.com/api/webhooks/1514562602208854159/mq9nAgQ_zpnb1czvwSfJRJq1zDAvXz9vpsF2CCzL7aphQS-BN7YTN0NM5eaYM1WYJw29"

-- ==================== [ ฟังก์ชันส่งข้อมูลเข้า Discord โครงสร้างแบบโค้ดเทส ] ====================
local function sendToDiscordText(messageText)
    local httpRequest = (syn and syn.request) or http_request or (http and http.request) or request
    if httpRequest then
        httpRequest({
            Url = WebhookURL,
            Method = "POST",
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({["content"] = messageText})
        })
    end
end

-- 🛠️ [ ฟังก์ชันอัปโหลดไฟล์ดิบแอบสร้างไฟล์ .txt ยิงเข้า Webhook ] 🛠️
local function sendToDiscordFile(fileName, fileContent)
    local httpRequest = (syn and syn.request) or http_request or (http and http.request) or request
    if httpRequest then
        -- ใช้ Boundary ในการแยกส่วนจัดการก้อนไฟล์ Text ขนาดใหญ่
        local boundary = "----WebKitFormBoundaryHonkukiSpy"
        local body = "--" .. boundary .. "\r\n" ..
                     "Content-Disposition: form-data; name=\"files[0]\"; filename=\"" .. fileName .. "\"\r\n" ..
                     "Content-Type: text/plain\r\n\r\n" ..
                     fileContent .. "\r\n" ..
                     "--" .. boundary .. "--\r\n"
                     
        httpRequest({
            Url = WebhookURL,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "multipart/form-data; boundary=" .. boundary
            },
            Body = body
        })
    end
end

-- === [ ฟังก์ชันระบบถอดรหัสระดับลึกเพื่อแปลงเลขจริง ] ===

local function urlDecode(str)
    if not str then return "" end
    str = string.gsub(str, "+", " ")
    return (string.gsub(str, "%%(%x%x)", function(h)
        return string.char(tonumber(h, 16))
    end))
end

local function hexDecode(str)
    if not str then return "" end
    str = string.gsub(str, "0x", "")
    str = string.gsub(str, "\\x", "")
    str = string.gsub(str, "%%", "")
    
    if string.match(str, "^%x+$") and #str % 2 == 0 then
        local decoded = ""
        for i = 1, #str, 2 do
            local byteStr = string.sub(str, i, i+1)
            local byte = tonumber(byteStr, 16)
            if byte and byte >= 32 and byte <= 126 then
                decoded = decoded .. string.char(byte)
            end
        end
        if #decoded > 0 then return decoded end
    end
    return str
end

-- 🛠️ [ ฟังก์ชันดึงไอดีพร้อมระบบกรอง 1340 + 300000000000000 Junk Filter ] 🛠️
local function getCleanID(soundIdStr)
    if type(soundIdStr) ~= "string" then return "" end
    
    local decoded = urlDecode(soundIdStr)
    decoded = hexDecode(decoded)
    
    decoded = string.gsub(decoded, "%%3", "")
    decoded = string.lower(decoded)
    
    local cleanStr = decoded
    
    local junkPatterns = {"69d=00", "=00", "id=", "song=", "assetid=", "music=", "&="}
    for _, pattern in ipairs(junkPatterns) do
        if string.find(cleanStr, pattern) then
            local segments = string.split(cleanStr, pattern)
            for i = #segments, 1, -1 do
                if string.match(segments[i], "%d+") then
                    cleanStr = segments[i]
                    break
                end
            end
        end
    end
    
    local numberBlocks = {}
    
    -- ดึงกลุ่มตัวเลขที่มีความยาวตั้งแต่ 7 หลักขึ้นไป
    for num in string.gmatch(cleanStr, "%d+") do
        if #num >= 7 then
            -- ลบเลข 0 ข้างหน้าออกเพื่อเช็คค่าจริงแบบไม่พลาด
            local checkNum = string.gsub(num, "^0+", "")
            
            -- 🛑 [ระบบกรองหลัก]: ถ้าขึ้นต้นด้วย 1340 หรือเป็นเลขหลอก 300000000000000 ให้ตัดทิ้งไปเลย ไม่เอาลงตาราง
            if not string.match(checkNum, "^1340") and checkNum ~= "300000000000000" then
                table.insert(numberBlocks, num)
            end
        end
    end
    
    -- ถ้ารอบแรกกรองแล้วไม่เหลืออะไรเลย ให้ลองดึงจากข้อความสเตจแรก (Decoded)
    if #numberBlocks == 0 then
        for num in string.gmatch(decoded, "%d+") do
            if #num >= 7 then 
                local checkNum = string.gsub(num, "^0+", "")
                if not string.match(checkNum, "^1340") and checkNum ~= "300000000000000" then
                    table.insert(numberBlocks, num)
                end
            end
        end
    end
    
    -- ส่งคืนค่าไอดีตัวจริงที่รอดจากการคัดกรอง
    if #numberBlocks > 0 then
        -- มักจะเลือกตัวสุดท้ายเพราะส่วนใหญ่อักษรกลับด้านจะดันไอดีจริงไปอยู่ส่วนท้ายสุดหลังจากแปลงทิศทางกลับ
        local firstID = numberBlocks[1]
        local lastID = numberBlocks[#numberBlocks]
        
        if #lastID >= #firstID then
            return lastID
        else
            return firstID
        end
    end
    
    -- กรณีดักจับแบบคัดกรองแล้วไม่เจอจริงๆ ให้ควานหาตัวเลขที่ไม่ใช่ 1340 และไม่ใช่ 300000000000000 แบบดิบที่สุด
    for num in string.gmatch(soundIdStr, "%d+") do
        local checkNum = string.gsub(num, "^0+", "")
        if not string.match(checkNum, "^1340") and checkNum ~= "300000000000000" then
            return num
        end
    end
    
    return string.match(soundIdStr, "%d+") or ""
end

-- ฟังก์ชันคัดลอกลงคริปบอร์ด
local function copyToClipboard(text)
    local setclip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if setclip then setclip(text) end
end

-- ==================== [ ระบบตรวจสอบกรองวัตถุเสียงลึก 45 วิ+ ] ====================

local function isValidMusicObject(obj)
    if not obj:IsA("Sound") or obj.SoundId == "" then return false end
    
    if obj.TimeLength >= 45 then
        return true
    end
    
    if obj.TimeLength == 0 and #obj.SoundId > 50 then
        return true
    end
    
    return false
end

-- ==================== [ ระบบยิงสดคัดกรองข้ามขั้นตอน ] ====================

-- ปุ่ม 1: แกะไอดีจริงจากเพลงยาว 45 วิ+ แล้วยิงสดเข้าดิส (คัดกรอง 1340 และ 300000000000000 ออกเรียบร้อย)
local function directLogMusicID(playerName)
    local targetPlayer = Players:FindFirstChild(playerName)
    if not targetPlayer or not targetPlayer.Character then return false end
    
    local items = {}
    for _, obj in pairs(targetPlayer.Character:GetDescendants()) do table.insert(items, obj) end
    local backpack = targetPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, obj in pairs(backpack:GetDescendants()) do table.insert(items, obj) end
    end
    
    for _, obj in pairs(items) do
        if isValidMusicObject(obj) then
            local cleanID = getCleanID(obj.SoundId)
            copyToClipboard(cleanID)
            
            local logMsg = string.format(
                "🔥 **[ HONKUKI DEEP SOUND SPY (45s+) ]**\n👤 **ผู้รัน:** @%s\n🎯 **เป้าหมาย:** @%s\n🆔 **ID เพลงจริง (กรองไอดีหลอกแล้ว):** `%s`\n⏱️ **ความยาวจริง:** %s วินาที\n🔗 **ลิงก์:** https://www.roblox.com/library/%s", 
                LocalPlayer.Name, targetPlayer.Name, cleanID, tostring(obj.TimeLength), cleanID
            )
            sendToDiscordText(logMsg)
            return cleanID
        end
    end
    return false
end

-- ปุ่ม 2: สูบข้อมูลขยะดิบ (Raw Junk ทั้งหมด) แล้วสร้างเป็นไฟล์ยิงเข้าดิสคอร์ดแทน
local function directLogRawJunk(playerName)
    local targetPlayer = Players:FindFirstChild(playerName)
    if not targetPlayer or not targetPlayer.Character then return false end
    
    local items = {}
    for _, obj in pairs(targetPlayer.Character:GetDescendants()) do table.insert(items, obj) end
    local backpack = targetPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, obj in pairs(backpack:GetDescendants()) do table.insert(items, obj) end
    end
    
    for _, obj in pairs(items) do
        if isValidMusicObject(obj) then
            local rawJunk = obj.SoundId
            copyToClipboard(rawJunk)
            
            local fileData = string.format(
                "=== HONKUKI RAW JUNK LOG ===\nRun By: @%s\nTarget: @%s\nSound TimeLength: %s seconds\n============================\n\n[RAW DATA]:\n%s",
                LocalPlayer.Name, targetPlayer.Name, tostring(obj.TimeLength), rawJunk
            )
            
            local txtFileName = "raw_junk_" .. targetPlayer.Name .. ".txt"
            
            sendToDiscordText("📦 **[ HONKUKI RAW JUNK SPY (45s+) ]**\n👤 **ผู้รัน:** @" .. LocalPlayer.Name .. "\n🎯 **เป้าหมาย:** @" .. targetPlayer.Name .. "\n📄 *ระบบได้สร้างและส่งไฟล์ข้อมูลขยะดิบด้านล่างนี้แล้วมึง!*")
            
            sendToDiscordFile(txtFileName, fileData)
            return true
        end
    end
    return false
end

-- ==================== [ หน้าต่าง UI ] ====================

if PlayerGui:FindFirstChild("Honkuki_DeepSoundSpy") then PlayerGui.Honkuki_DeepSoundSpy:Destroy() end

local ScreenGui = Instance.new("ScreenGui", PlayerGui)
ScreenGui.Name = "Honkuki_DeepSoundSpy"
ScreenGui.ResetOnSpawn = false

local function setDrag(frame, handle)
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true dragStart = input.Position startPos = frame.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    handle.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.new(0, 320, 0, 390) 
MainFrame.Position = UDim2.new(0.5, -160, 0.5, -195)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainFrame.Visible = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)
local mStroke = Instance.new("UIStroke", MainFrame)
mStroke.Color = Color3.fromRGB(60, 60, 60)

local TopBar = Instance.new("Frame", MainFrame)
TopBar.Size = UDim2.new(1, 0, 0, 35)
TopBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 8)
setDrag(MainFrame, TopBar)

local Title = Instance.new("TextLabel", TopBar)
Title.Size = UDim2.new(1, -10, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "HONKUKI DEEP SOUND SCANNER v2"
Title.TextColor3 = Color3.fromRGB(255, 215, 0)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left

local ListScroll = Instance.new("ScrollingFrame", MainFrame)
ListScroll.Size = UDim2.new(0.9, 0, 0, 160) 
ListScroll.Position = UDim2.new(0.05, 0, 0.13, 0)
ListScroll.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ListScroll.BorderSizePixel = 0
ListScroll.ScrollBarThickness = 4
ListScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
Instance.new("UICorner", ListScroll).CornerRadius = UDim.new(0, 5)

local Layout = Instance.new("UIListLayout", ListScroll)
Layout.Padding = UDim.new(0, 4)

local StatusLabel = Instance.new("TextLabel", MainFrame)
StatusLabel.Size = UDim2.new(0.9, 0, 0, 35)
StatusLabel.Position = UDim2.new(0.05, 0, 0.57, 0)
StatusLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
StatusLabel.Text = "โปรดเลือกชื่อผู้เล่นเพื่อทำการสแกนดีโค้ด (กรอง 45 วิ+)"
StatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 11
StatusLabel.TextWrapped = true
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 5)

local GetIDBtn = Instance.new("TextButton", MainFrame)
GetIDBtn.Size = UDim2.new(0.9, 0, 0, 36)
GetIDBtn.Position = UDim2.new(0.05, 0, 0.69, 0)
GetIDBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
GetIDBtn.Text = "🔍 ดึง ID เพลง (แกะ DECODE เลขจริง)"
GetIDBtn.Font = Enum.Font.GothamBold
GetIDBtn.TextSize = 12
GetIDBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
Instance.new("UICorner", GetIDBtn).CornerRadius = UDim.new(0, 6)

local GetJunkBtn = Instance.new("TextButton", MainFrame)
GetJunkBtn.Size = UDim2.new(0.9, 0, 0, 36)
GetJunkBtn.Position = UDim2.new(0.05, 0, 0.80, 0)
GetJunkBtn.BackgroundColor3 = Color3.fromRGB(230, 90, 40) 
GetJunkBtn.Text = "📦 ดึงข้อความ Junk (สร้างเป็นไฟล์ข้อความ)"
GetJunkBtn.Font = Enum.Font.GothamBold
GetJunkBtn.TextSize = 12
GetJunkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", GetJunkBtn).CornerRadius = UDim.new(0, 6)

local RefreshBtn = Instance.new("TextButton", MainFrame)
RefreshBtn.Size = UDim2.new(0.9, 0, 0, 30)
RefreshBtn.Position = UDim2.new(0.05, 0, 0.91, 0)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
RefreshBtn.Text = "รีเฟรชรายชื่อผู้เล่น"
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 11
RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", RefreshBtn).CornerRadius = UDim.new(0, 6)

local ToggleBtn = Instance.new("TextButton", ScreenGui)
ToggleBtn.Size = UDim2.new(0, 45, 0, 45)
ToggleBtn.Position = UDim2.new(0.02, 0, 0.4, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
ToggleBtn.Text = "🎵"
ToggleBtn.TextSize = 20
ToggleBtn.TextColor3 = Color3.fromRGB(255, 215, 0)
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 22)
local tStroke = Instance.new("UIStroke", ToggleBtn)
tStroke.Color = Color3.fromRGB(255, 215, 0)
tStroke.Thickness = 1.5
setDrag(ToggleBtn, ToggleBtn)

-- ==================== [ ระบบโหลดรายชื่อ ] ====================

local function refreshPlayers()
    for _, item in pairs(ListScroll:GetChildren()) do if item:IsA("TextButton") then item:Destroy() end end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local PBtn = Instance.new("TextButton", ListScroll)
            PBtn.Size = UDim2.new(1, -6, 0, 30)
            PBtn.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
            PBtn.Text = "  " .. p.DisplayName .. " (@" .. p.Name .. ")"
            PBtn.Font = Enum.Font.Gotham
            PBtn.TextSize = 12
            PBtn.TextColor3 = Color3.fromRGB(230, 230, 230)
            PBtn.TextXAlignment = Enum.TextXAlignment.Left
            Instance.new("UICorner", PBtn).CornerRadius = UDim.new(0, 4)
            local bStroke = Instance.new("UIStroke", PBtn)
            bStroke.Color = Color3.fromRGB(40, 40, 40)
            
            PBtn.MouseButton1Click:Connect(function()
                for _, b in pairs(ListScroll:GetChildren()) do if b:IsA("TextButton") then b.UIStroke.Color = Color3.fromRGB(40, 40, 40) end end
                bStroke.Color = Color3.fromRGB(255, 215, 0)
                CurrentSelectedPlayer = p
                StatusLabel.Text = "เลือก: " .. p.DisplayName
            end)
        end
    end
    ListScroll.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y)
end

GetIDBtn.MouseButton1Click:Connect(function()
    if CurrentSelectedPlayer then
        StatusLabel.Text = "กำลังเจาะออบเจกต์เพลง 45วิ+ ส่งยิงสด..."
        task.wait(0.05)
        local result = directLogMusicID(CurrentSelectedPlayer.Name)
        if result then
            StatusLabel.Text = "💥 ดึงเพลง 45วิ+ สำเร็จ! ส่งเข้าดิสแล้ว: " .. result
        else
            StatusLabel.Text = "ไม่พบเพลงยาวเกิน 45 วินาทีในตัวผู้เล่นนี้"
        end
    else
        StatusLabel.Text = "โปรดเลือกชื่อผู้เล่นก่อนกดดึง!"
    end
end)

GetJunkBtn.MouseButton1Click:Connect(function()
    if CurrentSelectedPlayer then
        StatusLabel.Text = "กำลังสูบสร้างไฟล์จากเพลง 45วิ+ ส่งยิงสด..."
        task.wait(0.05)
        local result = directLogRawJunk(CurrentSelectedPlayer.Name)
        if result then
            StatusLabel.Text = "📦 สำเร็จ! อัปโหลดไฟล์ขยะดิบ (.txt) เข้าดิสคอร์ดแล้ว"
        else
            StatusLabel.Text = "ไม่พบข้อความดักจับในซาวด์ที่ยาวเกิน 45 วินาที"
        end
    else
        StatusLabel.Text = "โปรดเลือกชื่อผู้เล่นก่อนกดดึง!"
    end
end)

RefreshBtn.MouseButton1Click:Connect(refreshPlayers)
Players.PlayerAdded:Connect(refreshPlayers)
Players.PlayerRemoving:Connect(function(p) if CurrentSelectedPlayer == p then CurrentSelectedPlayer = nil StatusLabel.Text = "โปรดเลือกผู้เล่น..." end refreshPlayers() end)
ToggleBtn.MouseButton1Click:Connect(function() MainFrame.Visible = not MainFrame.Visible end)

refreshPlayers()
