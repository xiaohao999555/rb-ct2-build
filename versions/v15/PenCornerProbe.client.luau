-- Standalone client position capture. No remotes, teleporting or file writes.
if type(shared.S0LPenCornerProbeCleanup)=="function"then pcall(shared.S0LPenCornerProbeCleanup)end
local player=game:GetService("Players").LocalPlayer
local http=game:GetService("HttpService")
local gui=Instance.new("ScreenGui");gui.Name="S0LPenCornerProbe";gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild("PlayerGui")
local panel=Instance.new("Frame");panel.Size=UDim2.fromOffset(320,270);panel.Position=UDim2.fromOffset(12,92)
panel.BackgroundColor3=Color3.fromRGB(20,27,36);panel.Parent=gui
local scale=Instance.new("UIScale");scale.Parent=panel
local connections={};local points={};local closed=false
local function control(kind,text,x,y,w,h)
 local o=Instance.new(kind);o.Text=text;o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
 o.Font=Enum.Font.Gotham;o.TextSize=14;o.TextColor3=Color3.fromRGB(235,242,246)
 o.BackgroundColor3=Color3.fromRGB(43,64,78);o.BorderSizePixel=0;o.TextWrapped=true;o.Parent=panel
 if kind=="TextLabel"then o.BackgroundTransparency=1 end
 return o
end
control("TextLabel","S0L · 围栏四角采点",10,4,260,30)
local close=control("TextButton","×",278,4,32,30)
control("TextLabel","先暂停自动化，走到四个角落分别记录。",10,38,300,38)
local status=control("TextLabel","已记录 0/4",10,78,300,30)
local record=control("TextButton","记录当前位置",10,112,300,44)
local undo=control("TextButton","撤回上一点",10,164,146,44)
local reset=control("TextButton","重新采点",164,164,146,44)
local copy=control("TextButton","复制四个角点",10,216,300,44)
local output=control("TextBox","",10,268,300,100);output.Visible=false;output.ClearTextOnFocus=false;output.TextSize=11
local function fit()
 local camera=workspace.CurrentCamera;local v=camera and camera.ViewportSize or Vector2.new(800,600)
 scale.Scale=math.min(1,(v.X-24)/320,(v.Y-100)/(output.Visible and 378 or 270))
 scale.Scale=math.max(.2,scale.Scale)
 panel.Size=UDim2.fromOffset(320,output.Visible and 378 or 270)
end
local function validCorners(corners)
 if #corners~=4 then return false,"请先记录四个角点"end
 local cx,cz=0,0
 for _,p in ipairs(corners)do cx+=p.x/4;cz+=p.z/4 end
 local ordered=table.clone(corners)
 table.sort(ordered,function(a,b)return math.atan2(a.z-cz,a.x-cx)<math.atan2(b.z-cz,b.x-cx)end)
 local sign
 for i=1,4 do
  local a,b,c=ordered[i],ordered[i%4+1],ordered[(i+1)%4+1]
  local cross=(b.x-a.x)*(c.z-b.z)-(b.z-a.z)*(c.x-b.x)
  if math.abs(cross)<.05 then return false,"角点接近一条线，请重新采点"end
  local current=cross>0
  if sign~=nil and current~=sign then return false,"四点不是围栏的四个外角，请重新采点"end
  sign=current
 end
 return true,ordered
end
local function refresh()
 status.Text=string.format("已记录 %d/4",#points)
 record.Text=#points==4 and"四点已齐，请复制"or("记录角点 "..(#points+1))
 output.Visible=false;fit()
end
local function cleanup()
 if closed then return end;closed=true
 for _,c in ipairs(connections)do c:Disconnect()end
 if shared.S0LPenCornerProbeCleanup==cleanup then shared.S0LPenCornerProbeCleanup=nil end
 if gui.Parent then gui:Destroy()end
end
local function track(signal,fn)table.insert(connections,signal:Connect(fn))end
track(record.Activated,function()
 if #points>=4 then return end
 local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 then status.Text="角色尚未就绪";return end
 local v=root.Position
 for _,p in ipairs(points)do
  if(v.X-p.x)^2+(v.Z-p.z)^2<1 then status.Text="与已有角点太近，请走到下一个角落";return end
 end
 table.insert(points,{x=v.X,y=v.Y,z=v.Z})
 refresh()
end)
track(undo.Activated,function()if #points>0 then table.remove(points)end;refresh()end)
track(reset.Activated,function()table.clear(points);refresh()end)
track(copy.Activated,function()
 local ok,ordered=validCorners(points)
 if not ok then status.Text=ordered;return end
 local text=http:JSONEncode({version=1,placeId=game.PlaceId,corners=ordered})
 if type(setclipboard)=="function"and pcall(setclipboard,text)then
  status.Text="已复制四个角点，请粘贴到聊天"
 else
  output.Text=text;output.Visible=true;fit()
  status.Text="剪贴板不可用，请从下方文本框复制"
  print("[S0L][围栏四角] "..text)
 end
end)
track(close.Activated,cleanup);track(gui.Destroying,cleanup)
if workspace.CurrentCamera then track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),fit)end
shared.S0LPenCornerProbeCleanup=cleanup
refresh()
