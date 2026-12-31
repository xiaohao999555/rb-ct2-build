-- S0L public GitHub loader. No token and no private feedback.
local pg=game:GetService('Players').LocalPlayer:WaitForChild('PlayerGui')
local old=pg:FindFirstChild('S0LLoader');if old then old:Destroy()end
local gui=Instance.new('ScreenGui');gui.Name='S0LLoader';gui.ResetOnSpawn=false;gui.DisplayOrder=10000;gui.Parent=pg
local box=Instance.new('TextBox');box.Size=UDim2.new(.9,0,0,110);box.Position=UDim2.new(.05,0,0,12)
box.TextWrapped=true;box.MultiLine=true;box.ClearTextOnFocus=false;box.TextSize=14
box.BackgroundColor3=Color3.fromRGB(24,34,48);box.TextColor3=Color3.new(1,1,1);box.Text='S0L · 正在从GitHub加载…';box.Parent=gui
local ok,why=pcall(function()
 local ref='main' -- Set this to an existing commit SHA to pin/roll back.
 local body=game:HttpGet('https://raw.githubusercontent.com/xiaohao999555/rb-ct2-build/'..ref..'/src/IncubationHub.client.luau')
 assert(type(body)=='string'and #body>100 and #body<2000000,'下载内容不完整')
 local chunk,compileError=loadstring(body,'@S0L-GitHub')
 assert(chunk,compileError)
 gui.Enabled=false
 chunk()
 gui:Destroy()
end)
if not ok then
 gui.Enabled=true
 box.Text='S0L加载失败：\n'..tostring(why)
 box.TextEditable=true
end
