local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local CurrentSelectedPlayer = nil

-- ฟังก์ชันกรองขยะล้าง Junk เจาะจงดึงเฉพาะเลข ID จริงที่อยู่หลัง "=00" เท่านั้น (แก้ดักพวกไอดีหลอกด้านหน้า)
local function getCleanID(soundIdStr)
    if type(soundIdStr) ~= "string" then return "" end
    
    -- ล็อกเป้า: ต้องเจอคำว่า "=00" ในข้อความเท่านั้นถึงจะทำงานต่อ เพื่อป้องกันไอดีหลอกหน้าสุด
    if string.find(soundIdStr, "=00") then
        -- หั่นข้อความ เอาเฉพาะก้อนที่อยู่หลัง "=00" เป็นต้นไป
        local segments = string.split(soundIdStr, "=00")
        local realSection = segments[#segments] -- ดึงเอาก้อนท้ายสุดหลัง =00 ตัวสุดท้ายมาเลย
        
        -- ล้างรหัสแฝง %3 ออกจากก้อนท้าย (ถ้ามี)
        realSection = string.gsub(realSection, "%%3", "")
        
        -- ดึงเอาเฉพาะตัวเลขที่เป็น ID เพลงตัวจริงที่ซ่อนอยู่ท้ายสุด
        local realID = string.match(realSection, "%d+")
        return realID or ""
    end
    
    -- ถ้าไม่มี "=00" แปลว่าเป็นเพลงปกติที่ไม่ได้ใส่ Junk ดักไว้ ก็ดึงตัวเลขตามปกติ
    return string.match(soundIdStr, "%d+") or ""
end

-- ฟังก์ชันสแกนลึกหา Object Sound ในตัวผู้เล่นที่เลือก (คงเงื่อนไขล็อกความยาว 30 วินาทีขึ้นไป)
local function scanPlayerSound(playerName)
    local targetPlayer = Players:FindFirstChild(playerName)
    if not targetPlayer or not targetPlayer.Character then return "" end
    
    -- สแกนหา Object ประเภท Sound ทั้งหมดที่อยู่ในตัวละคร (รวมถึงเครื่องมือที่ถืออยู่ด้วย)
    for _, obj in pairs(targetPlayer.Character:GetDescendants()) do
        if obj:IsA("Sound") and obj.SoundId ~= "" then
            -- ล็อกเงื่อนไข: ต้องเป็นเสียงที่ยาวตั้งแต่ 30 วินาทีขึ้นไปเท่านั้น ห้ามดึงเสียง 1-2 วิเด็ดขาด
            if obj.TimeLength >= 30 then
                local cleanID = getCleanID(obj.SoundId)
                if cleanID ~= "" then
                    return cleanID -- เจอแล้วส่งไอดีออกไปทันที
                end
            end
        end
    end
    
    -- สแกนเผื่อไว้ใน Backpack (กระเป๋าเก็บไอเทมที่ยังไม่ได้ถือ)
    local backpack = targetPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, obj in pairs(backpack:GetDescendants()) do
            if obj:IsA("Sound") and obj.SoundId ~= "" then
                -- ล็อกเงื่อนไขความยาว 30 วินาทีขึ้นไปเช่นกัน
                if obj.TimeLength >= 30 then
                    local cleanID = getCleanID(obj.SoundId)
                    if cleanID ~= "" then
                        return cleanID
                    end
                end
            end
        end
    end
    
    return ""
end

-- ฟังก์ชันคัดลอกลง Clipboard ออโต้
local function copyToClipboard(text)
    local setclip = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if setclip then
        setclip(text)
    end
end

-- ==================== [ หน้าต่าง UI สไตล์คลีน เปิด-ปิดอิสระ ] ====================

if PlayerGui:FindFirstChild("EXD_DeepSoundSpy") then PlayerGui.EXD_DeepSoundSpy:Destroy() end

local ScreenGui = Instance.new("ScreenGui", PlayerGui)
ScreenGui.Name = "EXD_DeepSoundSpy"
ScreenGui.ResetOnSpawn = false

-- ระบบลากย้ายหน้าต่าง (Draggable)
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

-- หน้าต่างหลัก
local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.new(0, 320, 0, 360)
MainFrame.Position = UDim2.new(0.5, -160, 0.5, -180)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainFrame.Visible = true
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)
local mStroke = Instance.new("UIStroke", MainFrame)
mStroke.Color = Color3.fromRGB(60, 60, 60)

-- แถบจับลากด้านบน
local TopBar = Instance.new("Frame", MainFrame)
TopBar.Size = UDim2.new(1, 0, 0, 35)
TopBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 8)
setDrag(MainFrame, TopBar)

local Title = Instance.new("TextLabel", TopBar)
Title.Size = UDim2.new(1, -10, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "EXD DEEP SOUND SCANNER"
Title.TextColor3 = Color3.fromRGB(255, 215, 0)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left

-- ช่องเลื่อนดูชื่อผู้เล่น (ScrollingFrame)
local ListScroll = Instance.new("ScrollingFrame", MainFrame)
ListScroll.Size = UDim2.new(0.9, 0, 0, 180)
ListScroll.Position = UDim2.new(0.05, 0, 0.14, 0)
ListScroll.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ListScroll.BorderSizePixel = 0
ListScroll.ScrollBarThickness = 4
ListScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 215, 0)
Instance.new("UICorner", ListScroll).CornerRadius = UDim.new(0, 5)

local Layout = Instance.new("UIListLayout", ListScroll)
Layout.Padding = UDim.new(0, 4)

-- ช่องบอกสถานะ
local StatusLabel = Instance.new("TextLabel", MainFrame)
StatusLabel.Size = UDim2.new(0.9, 0, 0, 32)
StatusLabel.Position = UDim2.new(0.05, 0, 0.67, 0)
StatusLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
StatusLabel.Text = "โปรดเลือกชื่อผู้เล่นเพื่อสแกนลึก"
StatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 5)

-- ปุ่ม "ดึง ID เพลง" (ยิงสแกน Object สดๆ ตอนกดปุ่ม)
local GetIDBtn = Instance.new("TextButton", MainFrame)
GetIDBtn.Size = UDim2.new(0.43, 0, 0, 38)
GetIDBtn.Position = UDim2.new(0.05, 0, 0.82, 0)
GetIDBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
GetIDBtn.Text = "ดึง ID เพลง"
GetIDBtn.Font = Enum.Font.GothamBold
GetIDBtn.TextSize = 13
GetIDBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
Instance.new("UICorner", GetIDBtn).CornerRadius = UDim.new(0, 6)

-- ปุ่ม "รีเฟรชผู้เล่น"
local RefreshBtn = Instance.new("TextButton", MainFrame)
RefreshBtn.Size = UDim2.new(0.43, 0, 0, 38)
RefreshBtn.Position = UDim2.new(0.52, 0, 0.82, 0)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
RefreshBtn.Text = "รีเฟรชผู้เล่น"
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 13
RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
Instance.new("UICorner", RefreshBtn).CornerRadius = UDim.new(0, 6)

-- ปุ่มเปิด/ปิดสคริปต์ทรงกลม (แยกอิสระ ลากย้ายได้)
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

-- ==================== [ ระบบโหลดรายชื่อและสแกนสด ] ====================

local function refreshPlayers()
    for _, item in pairs(ListScroll:GetChildren()) do
        if item:IsA("TextButton") then item:Destroy() end
    end
    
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
                for _, b in pairs(ListScroll:GetChildren()) do
                    if b:IsA("TextButton") then b.UIStroke.Color = Color3.fromRGB(40, 40, 40) end
                end
                bStroke.Color = Color3.fromRGB(255, 215, 0)
                CurrentSelectedPlayer = p.Name
                StatusLabel.Text = "เลือก: " .. p.DisplayName
            end)
        end
    end
    ListScroll.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y)
end

-- เมื่อคลิกปุ่ม ดึง ID เพลง (สแกนแบบลึกเจาะตรงจุดทันทีพอกด)
GetIDBtn.MouseButton1Click:Connect(function()
    if CurrentSelectedPlayer then
        StatusLabel.Text = "กำลังสแกนหา Object เสียง..."
        task.wait(0.1) -- ให้เวลาระบบประมวลผลแป๊บเดียว
        
        local activeID = scanPlayerSound(CurrentSelectedPlayer)
        if activeID ~= "" then
            copyToClipboard(activeID) -- ส่งเข้าเครื่องมึงทันที!
            StatusLabel.Text = "คัดลอก ID แล้ว: " .. activeID
        else
            StatusLabel.Text = "ไม่พบ Object เพลงที่เปิดอยู่ในตัวคนนี้"
        end
    else
        StatusLabel.Text = "โปรดเลือกชื่อผู้เล่นก่อนกดดึง!"
    end
end)

-- ปุ่มรีเฟรช และ ดักจับคนเข้าออกห้อง
RefreshBtn.MouseButton1Click:Connect(refreshPlayers)
Players.PlayerAdded:Connect(refreshPlayers)
Players.PlayerRemoving:Connect(function(p)
    if CurrentSelectedPlayer == p.Name then CurrentSelectedPlayer = nil StatusLabel.Text = "โปรดเลือกผู้เล่น..." end
    refreshPlayers()
end)

-- ปุ่มเปิด-ปิด UI หน้าต่างหลัก
ToggleBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

-- โหลดรายชื่อทันที
refreshPlayers()
