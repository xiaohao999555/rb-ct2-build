import fs from 'node:fs';

const {LuauState}=await import(process.env.LUAU_WEB_MODULE||'luau-web');
const read=f=>fs.readFileSync(new URL(f,import.meta.url),'utf8');
const full=read('IncubationHub_v9.client.luau');const original='local startupStatus=function()end\n'+full.slice(full.indexOf('-- HUB_RUNTIME_BEGIN')+20,full.indexOf('-- HUB_RUNTIME_END')).replace('Bridge.autoCatchArmed=true -- DEFAULT_CATCH_ON','Bridge.autoCatchArmed=false -- TEST_MANUAL_START');
const a=original.indexOf('local Breed=(function('),b=original.indexOf('local Fish=(function(');
const stub=`local Breed={pages={},state={},gui=Instance.new('ScreenGui'),report=function()return 'mock breed'end}
local breedStops=0
for _,n in ipairs({'breed','delete','feed','about'})do Breed.pages[n]=Instance.new('Frame')end
Breed.stop=function()breedStops+=1 end
Breed.cleanup=function()Breed.gui:Destroy()end
`;
const app=original.slice(0,a)+stub+original.slice(b);
const mock=read('app_mock.luau')+`
function workspace:GetServerTimeNow()return 1000+clock end
local addInventory=true
local inventoryName='KelpheartDragon';local inventoryRarity='Divine'
local catchService=add(services,'Folder','CatchService');local rf=add(catchService,'Folder','RF')
local begin=add(rf,'RemoteFunction','BeginHold')
function begin:InvokeServer(id)table.insert(rpcCalls,{method='BeginHold',id=id});return nil end
local release=add(rf,'RemoteFunction','Release')
function release:InvokeServer(id,fill)
 table.insert(rpcCalls,{method='Release',id=id})
 if addInventory and not inventory:FindFirstChild('new-owned-id')then local p=add(inventory,'Configuration','new-owned-id');p:SetAttribute('PetName',inventoryName);p:SetAttribute('Rarity',inventoryRarity)end
 return{Success=true,Valid=true,PetName='KelpheartDragon',Rarity='Divine',Fill=fill}
end
local captureTool=add(backpack,'Tool','Capture Device')
local toolbar=add(playerGui,'ScreenGui','ToolBar');local holder=add(toolbar,'Frame','Holder')
local first=add(holder,'Frame','Tool:Capture Device');first:SetAttribute('Slot',1)
local bg=add(first,'Frame','Background');local firstButton=add(bg,'TextButton','Button')
firstButton.Position=UDim2.fromOffset(5,700);firstButton.Size=UDim2.fromOffset(50,50)
function playerGui:GetGuiObjectsAtPosition(x,y)
 local a,z=firstButton.AbsolutePosition,firstButton.AbsoluteSize
 if x>=a.X and x<a.X+z.X and y>=a.Y and y<a.Y+z.Y then return{firstButton}end;return{}
end
function UIS:CreateVirtualInput()
 return{SendKey=function()end,SendMouseButton=function(_,point,key,down)
 if not down then return end
 local a,z=firstButton.AbsolutePosition,firstButton.AbsoluteSize
 if point.X>=a.X and point.X<a.X+z.X and point.Y>=a.Y and point.Y<a.Y+z.Y then
  for _,o in ipairs(character:GetChildren())do if o:IsA('Tool')then o.Parent=backpack end end
  captureTool.Parent=character
 else
  nativeInputs+=1;if nativeOnClick then nativeOnClick(nativeInputs)elseif nativeInputs%3==0 then player:SetAttribute('Stat_FishCaught',player:GetAttribute('Stat_FishCaught')+1)end
 end
 end}
end
function hum:EquipTool(t)for _,o in ipairs(character:GetChildren())do if o:IsA('Tool')then o.Parent=backpack end end;t.Parent=character end
local event={Place='in the Kelp Forest',Rarity='Divine',PetName='KelpheartDragon'}
`;
const cases=[
['Hammer在第一格时拒绝点击',`first.Name='Tool:Hammer';assert(not Fish.equipCaptureSlot(function()return true end));assert(captureTool.Parent==backpack and #rpcCalls==0)`],
['第一格误识别Hammer但有唯一真实捕捉球则选捕捉球',`first.Name='Tool:Hammer';local item=add(holder,'Frame','Tool:Capture Device');local b=add(item,'Frame','Background');local button=add(b,'TextButton','Button');button.Position=UDim2.fromOffset(5,700);button.Size=UDim2.fromOffset(50,50);function playerGui:GetGuiObjectsAtPosition()return{button}end;assert(Fish.equipCaptureSlot(function()return true end));assert(captureTool.Parent==character)`],
['单事件拒绝不会无限超过五次BeginHold',`local n=0;function begin:InvokeServer()n+=1;return false,'range'end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==5 and Wild.state.stats.success==0)`],
['两小时加速空闲模拟历史和定时器有界',`local before=active;local began=clock;while clock-began<7200 do runTimers()end;assert(#health.samples<=120 and active==before and #timers<12);cleanup();runTimers();assert(active==0 and #timers==0)`],
['自动开启仅执行启动意图且F8后不反弹',`Bridge.autoCatchArmed=true;tick();assert(Bridge.link and Wild.state.enabled);Coordinator:stopAll('F8');clock+=10;tick();assert(not Bridge.link and not Bridge.autoCatchArmed)`],

['编号第一格缺失不能把第五格鱼竿当捕捉道具',`first:Destroy();local r=add(holder,'Frame','Tool:CrystalRod');r:SetAttribute('Slot',5);local bg=add(r,'Frame','Background');local b=add(bg,'TextButton','Button');b.Position=UDim2.fromOffset(5,700);b.Size=UDim2.fromOffset(50,50);local ok=Fish.equipCaptureSlot(function()return true end);assert(not ok and #rpcCalls==0)`],
['第一格编号重复时拒绝猜选',`local r=add(holder,'Frame','Tool:Another');r:SetAttribute('Slot',1);local bg=add(r,'Frame','Background');local b=add(bg,'TextButton','Button');b.Position=UDim2.fromOffset(60,700);b.Size=UDim2.fromOffset(50,50);assert(not Fish.equipCaptureSlot(function()return true end))`],
['启动时关键流程标记有明确初始值',`assert(Bridge.manualRequested==false and Bridge.restartCatch==false and Bridge.fishUnsettled==false and Bridge.captureRequested==false and Fish.state.stopVersion==0)`],

['缺失第一格时不发送捕捉请求',`first:Destroy();Wild.settings.maxAttempts=1;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#rpcCalls==0 and Wild.state.stats.success==0)`],
['点第一格但手持未变化不能发送捕捉',`function UIS:CreateVirtualInput()return{SendMouseButton=function()end}end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#rpcCalls==0)`],
['每次BeginHold之前已确认第一格手持且鱼竿收回',`rod.Parent=character;local old=begin.InvokeServer;function begin:InvokeServer(id)assert(captureTool.Parent==character and rod.Parent==backpack);return old(self,id)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.inventoryConfirmed==1 and Fish.state.captureSlot.name=='Capture Device')`],

['秒单位默认1800且填写30不会变1800',`assert(Fish.state.buySeconds==1800 and Fish.state.sellSeconds==1800);Fish.timerBoxes.buy.Text='30';Fish.timerBoxes.buy.FocusLost:Fire();Fish.timerBoxes.sell.Text='60';Fish.timerBoxes.sell.FocusLost:Fire();assert(Fish.state.buySeconds==30 and Fish.state.sellSeconds==60)`],
['移动目标近距离修正不会每步再等数秒',`sample:SetAttribute('Position',vec(40,0,0));model.CFrame=CFrame.new(40,0,0);local w=task.wait;local captures=0;task.wait=function(n)w(n);if n<=.13 and #rpcCalls==0 then model.CFrame=CFrame.new(model.CFrame.Position.X+1,0,0)end end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.inventoryConfirmed==1)`],
['目标失访不取消后续监听',`sample:Destroy();link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0 and Bridge.link and Wild.state.enabled)`],
['鱼竿和捕捉工具实际换手后恢复钓鱼',`local ball=add(backpack,'Tool','Leviathan Ball');function hum:EquipTool(t)for _,o in ipairs(character:GetChildren())do if o:IsA('Tool')then o.Parent=backpack end end;t.Parent=character end;local old=begin.InvokeServer;function begin:InvokeServer(id)assert(captureTool.Parent==character and rod.Parent==backpack);return old(self,id)end;link.Activated:Fire();nativeOnClick=function(n)if n==1 then rare.OnClientEvent:Fire(event)end;if n%3==0 then player:SetAttribute('Stat_FishCaught',player:GetAttribute('Stat_FishCaught')+1)end;if n>=6 then assert(rod.Parent==character and captureTool.Parent==backpack);Coordinator:stopAll('done')end end;startFish.Activated:Fire();assert(nativeInputs>=6 and Wild.state.inventoryConfirmed==1)`],

['全部停止后无需解锁可以重开捕捉',`Wild.lease.review=true;Wild.lease.holding='old';Coordinator:stopAll('stop');link.Activated:Fire();assert(Wild.state.enabled and not Wild.lease.review and not Wild.lease.holding)`],
['在途请求时先记录开启意图，返回后自动开',`Wild.lease.pending={};link.Activated:Fire();assert(Bridge.restartCatch and Bridge.link);Wild.lease.pending=nil;Coordinator:tick();assert(Wild.state.enabled and not Bridge.restartCatch)`],
['远处移动目标持续重定位后靠近再捕捉',`sample:SetAttribute('Position',vec(100,0,0));model.CFrame=CFrame.new(100,0,0);local old=begin.InvokeServer;function begin:InvokeServer(id)assert((root.Position-model.CFrame.Position).Magnitude<=8);return old(self,id)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==1)`],
['第一次成功未到账，重新靠近再捕捉到账',`local old=release.InvokeServer;local n=0;function release:InvokeServer(id,fill)n+=1;addInventory=n>=2;return old(self,id,fill)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==2 and Wild.state.inventoryConfirmed==1 and Wild.state.stats.success==1)`],
['BeginHold第一次范围拒绝后会重新尝试',`local n=0;local old=begin.InvokeServer;function begin:InvokeServer(id)n+=1;if n==1 then return false,'too far'end;return old(self,id)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==2 and Wild.state.stats.success==1)`],

['删除默认三品质且调用SellPets，不调用鸡蛋接口',`localPet('10000000-0000-0000-0000-000000000011','Common',false);localPet('10000000-0000-0000-0000-000000000012','Rare',false);localPet('10000000-0000-0000-0000-000000000013','Epic',false);localPet('10000000-0000-0000-0000-000000000014','Legendary',false);localPet('10000000-0000-0000-0000-000000000015','Godly',false);local t=clock;Fish.launch('sell');assert(#inventory:GetChildren()==2 and clock-t>=4);assert(rpcCalls[1].method=='SellPets'and #rpcCalls[1].args[1]==3)`],
['Legend和Mythic兼容实际Legendary和Mythical字段',`Fish.state.rarities={Legend=true,Mythic=true};localPet('10000000-0000-0000-0000-000000000011','Legendary',false);localPet('10000000-0000-0000-0000-000000000012','Mythical',false);localPet('10000000-0000-0000-0000-000000000013','Divine',false);Fish.launch('sell');assert(#inventory:GetChildren()==1 and #rpcCalls[1].args[1]==2)`],
['已放置与收藏保护仍有效',`localPet('10000000-0000-0000-0000-000000000011','Common',true);local f=localPet('10000000-0000-0000-0000-000000000012','Rare',false);f:SetAttribute('Favorite',true);Fish.launch('sell');assert(#inventory:GetChildren()==2 and #rpcCalls==0)`],
['第三页复用唯一宠物删除面板没有数量输入',`extraNav.delete.Activated:Fire();assert(breedPages.delete==Fish.pages.sale and breedPages.delete.Visible);for _,v in ipairs(Fish.pages.sale:GetChildren())do assert(not(v:IsA('TextLabel')and v.Text=='数量:'))end`],
['维护等待途中出现目标，捕捉先完成再允许维护',`link.Activated:Fire();local old=task.wait;local fired=false;task.wait=function(n)old(n);if not fired then fired=true;rare.OnClientEvent:Fire(event)end end;local t=clock;assert(Bridge.maintenanceGate());assert(Wild.state.inventoryConfirmed==1 and clock-t>=4)`],
['维护延迟能被F8停止',`local old=task.wait;local once=false;task.wait=function(n)old(n);if not once then once=true;Coordinator:stopAll('F8')end end;assert(not Bridge.maintenanceGate());assert(#rpcCalls==0)`],

['当前球模式不填LassoBall仍发同UUID捕捉并验证新增背包',`link.Activated:Fire();assert(Wild.settings.toolName=='');rare.OnClientEvent:Fire(event);assert(#rpcCalls==2 and Wild.state.stats.success==1 and Wild.state.inventoryConfirmed==1 and Wild.state.inventoryProof.id=='new-owned-id')`],
['成功回包无新增背包不计成功',`addInventory=false;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0 and Wild.state.inventoryProof.reason)`],
['原来已有同名宠物不能当本次新增',`local p=add(inventory,'Configuration','old-id');p:SetAttribute('PetName','KelpheartDragon');p:SetAttribute('Rarity','Divine');addInventory=false;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0)`],
['新增其他品质不算捕获目标',`inventoryRarity='Rare';link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0 and #Wild.state.inventoryProof.observed==1)`],
['新增其他宠物不算捕获目标',`inventoryName='OtherPet';link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0)`],
['确认新增后才返回原钓点并继续点击',`local atReturn=false;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)if Wild.state.stats.success>0 then assert(Wild.state.inventoryConfirmed==1);atReturn=true end;return prior(cf,honor)end;link.Activated:Fire();nativeOnClick=function(n)if n==1 then rare.OnClientEvent:Fire(event)end;if n%3==0 then player:SetAttribute('Stat_FishCaught',player:GetAttribute('Stat_FishCaught')+1)end;if n>=6 then Coordinator:stopAll('done')end end;startFish.Activated:Fire();assert(atReturn and nativeInputs>=6 and Wild.state.inventoryConfirmed==1)`],
['捕捉未找到目标不会引用历史成功',`Wild.lease.last={ok=true,returns={Success=true}};sample:Destroy();link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.stats.success==0 and #rpcCalls==0)`],
['左侧第三行自动删除，孵化和传送页可切换',`assert(extraNav.delete.Position.Y.Offset==(touchLayout and 88 or 68));extraNav.breed.Activated:Fire();assert(breedPages.breed.Visible);extraNav.delete.Activated:Fire();assert(breedPages.delete.Visible);extraNav.teleport.Activated:Fire();assert(teleportPage.Visible)`],
['八岛手动传送无固定前置延迟且停止业务',`local start=clock;islandButtons.Abyss.Activated:Fire();assert(math.abs(root.Position.Y+2072.761474609375)<.1 and clock-start<2 and breedStops>=1 and not Bridge.owner)`],
['手动传送稳定检测途中F8停止后续动作',`local old=root.CFrame;local w=task.wait;local stopped=false;task.wait=function(n)w(n);if Bridge.owner=='manual'and not stopped then stopped=true;Coordinator:stopAll('F8')end end;islandButtons.Volcano.Activated:Fire();assert(not Bridge.owner and not Bridge.manualRequested)`],
['远程收集开关独立，不发传送请求',`local cf=root.CFrame;collect.Activated:Fire();assert(not Bridge.collectEnabled);collect.Activated:Fire();assert(Bridge.collectEnabled and root.CFrame==cf)`],
['全局停止会停止孵化删除喂食业务',`Coordinator:stopAll('stop');assert(breedStops==1 and not Bridge.link)`],
['报告和最小化保留',`mini.Activated:Fire();assert(minimized and not content.Visible);mini.Activated:Fire();copy.Activated:Fire();assert(clipboard and shared.S0LFieldHubGetReport())`],
];
const vm=await LuauState.createAsync();let n=0;
try{
 vm.loadstring(full,'complete breed+fish+wild compile',true);console.log('PASS 完整孵化/删除/收集/捕捉/钓鱼/传送单文件编译');n++;
 for(const[name,body]of cases){await vm.loadstring(mock+'\nreturn(function()\n'+app+'\n'+body+'\ncleanup();assert(active==0);local c=#rpcCalls;runTimers();assert(#rpcCalls==c)\nend)()',name,true)();console.log('PASS '+name);n++}
}finally{vm.destroy()}
console.log(`${n} checks passed. Breed page shell mocked for integration tests; full migrated source compiled. No live Roblox.`);
