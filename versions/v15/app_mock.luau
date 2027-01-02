-- 仅用于模拟回归，不要在Xeno中执行。
local clock=0
local os={time=function()return math.floor(clock)end,clock=function()return clock end,date=function()return '00:00:00'end}
local active=0
local instances={}
local function signal()
 local s={list={}}
 function s:Connect(fn)
  local c={Connected=true,fn=fn};active+=1
  function c:Disconnect()if self.Connected then self.Connected=false;active-=1 end end
  table.insert(self.list,c);return c
 end
 function s:Fire(...)
  for _,c in ipairs(table.clone(self.list)) do if c.Connected then c.fn(...)end end
 end
 return s
end
local function vec(x,y,z)
 return setmetatable({X=x,Y=y,Z=z},{__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,(a.Z or 0)+(b.Z or 0))end,__div=function(a,b)return vec(a.X/b,a.Y/b,(a.Z or 0)/b)end,__sub=function(a,b)
  local x,y,z=a.X-b.X,a.Y-b.Y,(a.Z or 0)-(b.Z or 0)
  return {X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)}
 end})
end
local CFrame={new=function(...)
 local a={...};if #a==1 and type(a[1])=='table' and a[1].X then a={a[1].X,a[1].Y,a[1].Z,1,0,0,0,1,0,0,0,1}end;if #a==0 then a={0,0,0,1,0,0,0,1,0,0,0,1}end
 local cf={Position=vec(a[1],a[2],a[3])}
 function cf:GetComponents()return table.unpack(a)end
 return cf
end}
local Vector2={zero=vec(0,0),new=vec}
local UDim2={new=function(a,b,c,d)return{X={Scale=a or 0,Offset=b or 0},Y={Scale=c or 0,Offset=d or 0}}end}
UDim2.fromOffset=function(x,y)return UDim2.new(0,x,0,y)end
local Color3={new=function(...)return{...}end,fromRGB=function(...)return{...}end}
local Enum={ScreenInsets={CoreUISafeInsets='CoreUISafeInsets'},Font={Gotham='Gotham',Code='Code'},TextXAlignment={Left='Left'},AutomaticSize={Y='Y'},
 UserInputType={MouseButton1='M1',MouseMovement='MM',Touch='Touch'},KeyCode={F={Name='F'},E={Name='E'},B={Name='B'}}}
local timers={}
local queued={}
local task={spawn=function(fn)table.insert(queued,fn)end,defer=function(fn)table.insert(queued,fn)end,wait=function(n)clock+=n or .01 end,
 delay=function(n,fn)local t={at=clock+n,fn=fn};table.insert(timers,t);return t end,
 cancel=function(t)t.cancelled=true end}
local function runTimers()
 local list=table.clone(timers);table.clear(timers)
 for _,t in ipairs(list)do if not t.cancelled then clock=math.max(clock,t.at);t.fn()end end
end
local viewport=vec(390,780)
local function parentScale(obj)
 local factor=1;local p=obj.Parent
 while p do
  for _,child in ipairs(p:GetChildren())do if child.ClassName=='UIScale' then factor*=child.Scale or 1 end end
  p=p.Parent
 end
 return factor
end
local absSize,absPosition
absSize=function(obj)
 if not obj.Parent or obj.ClassName=='ScreenGui' or obj.ClassName=='PlayerGui' then return viewport end
 local p=absSize(obj.Parent);local z=obj.Size;local scale=parentScale(obj)
 local own=1
 for _,child in ipairs(obj:GetChildren())do if child.ClassName=='UIScale' then own*=child.Scale or 1 end end
 return vec((p.X*z.X.Scale+z.X.Offset*scale)*own,(p.Y*z.Y.Scale+z.Y.Offset*scale)*own)
end
absPosition=function(obj)
 if not obj.Parent or obj.ClassName=='ScreenGui' or obj.ClassName=='PlayerGui' then return vec(0,0)end
 local p=absPosition(obj.Parent);local size=absSize(obj.Parent);local z=obj.Position;local scale=parentScale(obj)
 local scroll=obj.Parent.ClassName=='ScrollingFrame' and obj.Parent.CanvasPosition or vec(0,0)
 return vec(p.X+size.X*z.X.Scale+z.X.Offset*scale-scroll.X*scale,p.Y+size.Y*z.Y.Scale+z.Y.Offset*scale-scroll.Y*scale)
end
local methods={}
local function make(class,name)
 local data={ClassName=class,Name=name or class,attrs={},children={},Parent=nil,Text='',CanvasPosition=Vector2.zero,
 ChildAdded=signal(),ChildRemoved=signal(),AttributeChanged=signal(),CharacterAdded=signal(),Destroying=signal(),
 MouseButton1Click=signal(),Activated=signal(),InputBegan=signal(),FocusLost=signal(),props={},Position=UDim2.new(),Size=UDim2.new(),AnchorPoint=Vector2.zero,TextSize=11}
 local obj
 obj=setmetatable({}, {
  __index=function(_,k)if k=='AbsoluteSize' then return absSize(obj)end;if k=='AbsolutePosition' then return absPosition(obj)end;if methods[k]then return methods[k]end;if k=='Position' and data.CFrame then return data.CFrame.Position end;return data[k]end,
  __newindex=function(self,k,v)
   if k=='Parent' then
    local old=data.Parent;if old==v then return end
    if old then for i,c in ipairs(old.children)do if c==self then table.remove(old.children,i);break end end end
    data.Parent=v
    if old then old.ChildRemoved:Fire(self)end
    if v then table.insert(v.children,self);v.ChildAdded:Fire(self)end
   else local old=data[k];data[k]=v;if old~=v and data.props[k] then data.props[k]:Fire()end end
  end})
 table.insert(instances,obj);return obj
end
function methods:IsA(kind)
 return kind==self.ClassName or (kind=='GuiObject' and (self.ClassName=='Frame' or self.ClassName=='TextLabel' or self.ClassName=='TextButton' or self.ClassName=='ImageButton' or self.ClassName=='TextBox' or self.ClassName=='ScrollingFrame')) or (kind=='GuiButton' and (self.ClassName=='TextButton' or self.ClassName=='ImageButton')) or (kind=='LayerCollector' and self.ClassName=='ScreenGui') or (kind=='ValueBase' and self.ClassName=='StringValue') or(kind=='BasePart' and self.ClassName=='Part')
end
function methods:GetChildren()return table.clone(self.children)end
function methods:FindFirstChild(name)for _,c in ipairs(self.children)do if c.Name==name then return c end end end
function methods:FindFirstChildOfClass(kind)for _,c in ipairs(self.children)do if c:IsA(kind)then return c end end end
function methods:WaitForChild(name)return assert(self:FindFirstChild(name),'missing child '..name)end
function methods:GetAttributes()return self.attrs end
function methods:GetAttribute(key)return self.attrs[key]end
function methods:SetAttribute(key,value)self.attrs[key]=value;self.AttributeChanged:Fire(key)end
function methods:GetFullName()return self.Parent and (self.Parent:GetFullName()..'.'..self.Name)or self.Name end
function methods:IsDescendantOf(parent)local cur=self.Parent;while cur do if cur==parent then return true end;cur=cur.Parent end;return false end
function methods:CaptureFocus()end
function methods:Destroy()
 if self.destroyed or self.destroying then return end
 self.destroying=true;self.Destroying:Fire()
 for _,c in ipairs(self:GetChildren())do c:Destroy()end
 self.Parent=nil;self.destroyed=true
end
function methods:GetPivot()return self.CFrame or CFrame.new()end
local function add(parent,class,name)local c=make(class,name);c.Parent=parent;return c end
local Instance={new=function(class)return make(class)end}
local workspace=make('Workspace','Workspace')
local player=make('Player','Tester');player.UserId=1
local playerGui=add(player,'PlayerGui','PlayerGui')
function playerGui:GetGuiObjectsAtPosition()return{}end
player:SetAttribute('Rod_CrystalRod',true);player:SetAttribute('RodUp_CrystalRod_Luck',5)
local backpack=add(player,'Backpack','Backpack')
local character=add(workspace,'Model','Tester');player.Character=character
local root=add(character,'Part','HumanoidRootPart');root.CFrame=CFrame.new()
local hum=add(character,'Humanoid','Humanoid');hum.Health=100
function hum:EquipTool(tool)tool.Parent=character end
local rod=add(backpack,'Tool','Crystal Rod')
local inventory=add(player,'Folder','Inventory')
local bait=add(player,'Configuration','FishingData');bait:SetAttribute('EquippedBait','Treasure Bait')
local Players={LocalPlayer=player}
local RS=make('ReplicatedStorage','ReplicatedStorage')
local packages=add(RS,'Folder','Packages')
local index=add(packages,'Folder','_Index')
local knitPackage=add(index,'Folder','sleitnick_knit@1.7.0')
local knit=add(knitPackage,'Folder','knit')
local services=add(knit,'Folder','Services')
local fishing=add(services,'Folder','FishingService')
local rf=add(fishing,'Folder','RF')
local unknown=add(rf,'RemoteFunction','UnknownFishingAction')
local calls=0
function unknown:InvokeServer()calls+=1;error('must not invoke unknown RPC')end
local re=add(fishing,'Folder','RE')
local resultEvent=add(re,'RemoteEvent','ObservedResult');resultEvent.OnClientEvent=signal()
local UIS={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),GetFocusedTextBox=function()return nil end}
local PPS={PromptShown=signal(),PromptHidden=signal()}
local HttpService={JSONEncode=function()return '{}'end,JSONDecode=function()return{}end}
local game={PlaceId=123,GetService=function(_,name)
 return assert(({Players=Players,ReplicatedStorage=RS,UserInputService=UIS,ProximityPromptService=PPS,HttpService=HttpService})[name],name)
end}
local clipboard
local function setclipboard(value)clipboard=value end
local firstScriptCleanup=0
local shared={__Automation3x3Cleanup=function()firstScriptCleanup+=1 end}
local function click(text)
 for i=#instances,1,-1 do
  local b=instances[i]
  if b.ClassName=='TextButton' and not b.destroyed and b.Text==text then b.Activated:Fire();return b end
 end
 error('button missing '..text)
end

-- 主脚本UI需要的额外引擎接口。
local UDim={new=function(a,b)return{Scale=a,Offset=b}end}
UDim2.fromScale=function(x,y)return UDim2.new(x,0,y,0)end
Enum.Font.GothamBold='GothamBold';Enum.TextXAlignment.Right='Right'
Enum.TextYAlignment={Top='Top'};Enum.ScrollingDirection={Y='Y'}
Enum.ScreenInsets={CoreUISafeInsets='CoreUISafeInsets'}
Enum.KeyCode.F13='F13'
local Vector3={new=vec}
function methods:GetPropertyChangedSignal(key)
 if not self.props[key]then self.props[key]=signal()end
 return self.props[key]
end
function methods:Clone()
 local result=make(self.ClassName,self.Name)
 for _,key in ipairs({'Size','Position','Text','TextSize','Font','BackgroundColor3','ClearTextOnFocus','TextColor3'})do result[key]=self[key]end
 for _,child in ipairs(self:GetChildren())do local copy=child:Clone();copy.Parent=result end
 return result
end
function methods:ReleaseFocus()end
for _,name in ipairs({'BreedingService','SellService','PenPetService'})do
 local service=add(services,'Folder',name);local branch=add(service,'Folder','RF')
 local remote=add(branch,'RemoteFunction',({BreedingService='Breed',SellService='SellEggs',PenPetService='Feed'})[name])
 function remote:InvokeServer()calls+=1;return true end
end
local focused=nil
UIS.TouchEnabled=true;UIS.KeyboardEnabled=false
UIS.OnScreenKeyboardVisible=false;UIS.OnScreenKeyboardPosition=vec(0,780)
UIS.TextBoxFocused=signal();UIS.TextBoxFocusReleased=signal()
function UIS:GetPropertyChangedSignal(key)
 self.props=self.props or{};self.props[key]=self.props[key]or signal();return self.props[key]
end
function UIS:GetFocusedTextBox()return focused end

game.PlaceId=107425294201013
hum.WalkSpeed=16
player:SetAttribute('SelectedBait','TreasureBait')
player:SetAttribute('Bait_TreasureBait',100)
player:SetAttribute('Bait_FrostBait',0)
player:SetAttribute('Bait_MagmaBait',0)
player:SetAttribute('Bait_GoldenBait',0)
player:SetAttribute('Fish_GoldenChest',2)
local rpcCalls={}
local remoteMode=nil
local onCatch=nil
local savedCharacterCF=root.CFrame
local actualRF=fishing:FindFirstChild('RF')
for _,method in ipairs({'Cast','Catch','SelectBait','BuyBait'})do
 local remote=add(actualRF,'RemoteFunction',method)
 function remote:InvokeServer(...)
  local args=table.pack(...);table.insert(rpcCalls,{method=method,args=args})
  if method=='SelectBait'then player:SetAttribute('SelectedBait',args[1]);return nil end
  if method=='BuyBait'then assert(args[2]==2);player:SetAttribute('Bait_'..args[1],player:GetAttribute('Bait_'..args[1])+25);return nil end
  if method=='Cast'then if remoteMode=='reject'then return false,'too far'end;return nil end
  if method=='Catch'then
   if onCatch then onCatch()end
   return {Kg=3.28,Rarity='Epic',First=false,Coins=444,Perfect=true,Name='CrystalSalmon',PetId='5099699d-4071-413d-ab58-62f0eae20a57',Record=false,Kind='Fish',Best=10.81,Size='Normal'}
  end
 end
end
local seller=services:FindFirstChild('SellService'):FindFirstChild('RF')
local sell=add(seller,'RemoteFunction','SellPets')
function sell:InvokeServer(ids)
 table.insert(rpcCalls,{method='SellPets',args=table.pack(ids)})
 if remoteMode=='rejectSell' then return false,'visit the sell merchant' end
 for _,id in ipairs(ids)do local item=inventory:FindFirstChild(id);if item then item:Destroy()end end
 return true
end
local function localPet(id,rarity,placed)
 local obj=add(inventory,'Configuration',id)
 obj:SetAttribute('PetName','CrystalSalmon');obj:SetAttribute('Rarity',rarity);obj:SetAttribute('Placed',placed==true)
 return obj
end
task.spawn=function(fn)fn()end

-- v3 fixture additions: candidate shore and native input are explicitly simulated.
Enum.RaycastFilterType={Exclude='Exclude'};Enum.Material={Water='Water',Grass='Grass'}
local RaycastParams={new=function()return{}end}
root.Size=vec(2,2,1);hum.HipHeight=2
local terrain=make('Terrain','Terrain')
workspace.StreamingEnabled=false
local rayMode='shore'
local rayCount=0
function workspace:Raycast(origin,direction,params)
 rayCount+=1
 if direction.Y>0 or rayMode=='missing'then return nil end
 return {Material=rayMode=='water'and Enum.Material.Water or Enum.Material.Grass,
 Position=vec(origin.X,0,origin.Z),Normal=vec(0,1,0),Instance=terrain}
end
local camera={ViewportSize=vec(390,780)};workspace.CurrentCamera=camera
player:SetAttribute('Stat_FishCaught',0)
local nativeInputs=0
local nativeOnClick=nil
function UIS:CreateVirtualInput()
 return{SendMouseButton=function(_,position,key,down)
  if down then nativeInputs+=1;if nativeOnClick then nativeOnClick(nativeInputs)elseif nativeInputs%3==0 then player:SetAttribute('Stat_FishCaught',player:GetAttribute('Stat_FishCaught')+1)end end
 end,SendKey=function()end}
end
function UIS:IsMouseButtonPressed()return false end

function CFrame.lookAt(position,target)return CFrame.new(position)end

Enum.KeyCode.F8='F8'

local function typeof(value)
 if type(value)=='table'then
  if value.ClassName then return 'Instance'end
  if value.GetComponents and value.Position then return 'CFrame'end
  if type(value.X)=='number'and type(value.Y)=='number'and type(value.Z)=='number'then return 'Vector3'end
 end
 return type(value)
end
function camera:GetPropertyChangedSignal()return signal()end
local wildService=add(services,'Folder','WildPetService')
local wildRE=add(wildService,'Folder','RE')
local rare=add(wildRE,'RemoteEvent','RareSpawned');rare.OnClientEvent=signal()
local wild=add(workspace,'Folder','WildPets')
local visuals=add(workspace,'Folder','WildPetVisuals')
local sample=add(wild,'Configuration','10000000-0000-0000-0000-000000000001')
sample:SetAttribute('PetName','KelpheartDragon');sample:SetAttribute('Rarity','Divine')
sample:SetAttribute('Position',vec(10,5,20))
local model=add(visuals,'Model',sample.Name);model.CFrame=CFrame.new(10,5,20)
local physical=add(model,'Part','Root');physical.CFrame=CFrame.new(10,5,20);model.PrimaryPart=physical

Enum.KeyCode.One='One'
local seriousWarnings={}
local function warn(message)table.insert(seriousWarnings,message)end

player.Idled=signal()
