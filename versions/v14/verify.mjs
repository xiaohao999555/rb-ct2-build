import fs from 'node:fs';

const {LuauState}=await import(process.env.LUAU_WEB_MODULE||'luau-web');
const read=f=>fs.readFileSync(new URL(f,import.meta.url),'utf8');
const full=read('IncubationHub_v14.client.luau');const original='local startupStatus=function()end\n'+full.slice(full.indexOf('-- HUB_RUNTIME_BEGIN')+20,full.indexOf('-- HUB_RUNTIME_END')).replace('Bridge.autoCatchArmed=true -- DEFAULT_CATCH_ON','Bridge.autoCatchArmed=false -- TEST_MANUAL_START');
const a=original.indexOf('local Breed=(function('),b=original.indexOf('local Fish=(function(');
const stub=`local Breed={pages={},state={},gui=Instance.new('ScreenGui'),report=function()return 'mock breed'end}
local breedStops=0
for _,n in ipairs({'breed','eggs','feed','about'})do Breed.pages[n]=Instance.new('Frame')end
Breed.stop=function()breedStops+=1 end
Breed.cleanup=function()Breed.gui:Destroy()end
`;
const app=(original.slice(0,a)+stub+original.slice(b)).replace('wait=task.wait,spawn=task.spawn,discoverBall','wait=function(n)return task.wait(n)end,spawn=task.spawn,discoverBall');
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
local modelKeyDowns,modelKeyUps,modelClicks=0,0,0
local onModelKey,onModelClick
local function modelHand(name)
 for _,o in ipairs(character:GetChildren())do
  if o:IsA('Model')then o:Destroy()elseif o:IsA('Tool')then o.Parent=backpack end
 end
 return add(character,'Model',name)
end
local function useModelHands()
 captureTool:Destroy();first.Name='Ball:LeviathanBall'
 onModelKey=function()modelHand('LassoBall')end
 onModelClick=function()modelHand('LassoBall')end
 function UIS:CreateVirtualInput()
  return{SendKey=function(_,down,key)
   if key==Enum.KeyCode.One then
    if down then modelKeyDowns+=1;onModelKey()else modelKeyUps+=1 end
   end
  end,SendMouseButton=function(_,point,key,down)
   if down then modelClicks+=1;onModelClick()end
  end}
 end
end
`;
if(full.includes('autoFishingArmed')||full.includes('DEFAULT_FISH_ON'))throw Error('unexpected automatic fishing');
if(full.includes('S0L_health.json')||full.includes('table.insert(s.logs')||full.includes('table.insert(s.results'))throw Error('unexpected persistent telemetry');
const cases=[
['默认Fill固定0.97、Hold0.15及最多十次',`assert(Wild.settings.fill==.97 and Wild.settings.holdSeconds==.15 and Wild.settings.maxAttempts==10);local old=release.InvokeServer;function release:InvokeServer(id,fill)assert(fill==.97);return old(self,id,fill)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.inventoryConfirmed==1)`],
['第五次失败后Drop两次且位于第六次BeginHold之前',`local n=0;local old=release.InvokeServer;function release:InvokeServer(id,fill)n+=1;if n<=5 then table.insert(rpcCalls,{method='Release',id=id});return{Valid=true,Success=false,PetName='KelpheartDragon',Rarity='Divine'}end;return old(self,id,fill)end;local bait=add(services,'Folder','BaitService');local rf=add(bait,'Folder','RF');local drop=add(rf,'RemoteFunction','Drop');local drops=0;function drop:InvokeServer(name)assert(n==5 and name=='CrystalPear'and not Wild.lease.holding);drops+=1;table.insert(rpcCalls,{method='Drop'});return nil end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==6 and drops==2 and Wild.state.inventoryConfirmed==1)`],
['十次失败只有一次双投放且不无限循环',`local n=0;function release:InvokeServer()n+=1;return{Valid=true,Success=false}end;local bait=add(services,'Folder','BaitService');local rf=add(bait,'Folder','RF');local drop=add(rf,'RemoteFunction','Drop');local drops=0;function drop:InvokeServer(name)drops+=1;return nil end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==10 and drops==2 and Wild.state.stats.success==0)`],
['投放接口缺失时仍能继续捕捉',`local n=0;local old=release.InvokeServer;function release:InvokeServer(id,fill)n+=1;if n<=5 then return{Valid=true,Success=false}end;return old(self,id,fill)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==6 and Wild.state.inventoryConfirmed==1)`],
['投放明确拒绝不重复消费而继续捕捉',`local n=0;local old=release.InvokeServer;function release:InvokeServer(id,fill)n+=1;if n<=5 then return{Valid=true,Success=false}end;return old(self,id,fill)end;local bait=add(services,'Folder','BaitService');local rf=add(bait,'Folder','RF');local drop=add(rf,'RemoteFunction','Drop');local drops=0;function drop:InvokeServer()drops+=1;return false,'no bait'end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(drops==1 and Wild.state.inventoryConfirmed==1)`],
['首次Drop中停止不会再发第二次或重启捕捉',`local n=0;function release:InvokeServer()n+=1;return{Valid=true,Success=false}end;local bait=add(services,'Folder','BaitService');local rf=add(bait,'Folder','RF');local drop=add(rf,'RemoteFunction','Drop');local drops=0;function drop:InvokeServer()drops+=1;Coordinator:stopAll('F8');return nil end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(drops==1 and n==5 and not Bridge.link)`],
['仅喂食运行时捕捉结束也会回原围栏站位',`Breed.state.feedRunning=true;local home=root.CFrame;local returned=false;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)returned=true;assert(Wild.state.inventoryConfirmed==1 and Bridge.captureRequested);return prior(cf,honor)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(returned and(root.Position-home.Position).Magnitude<.01 and Breed.state.feedRunning and not Bridge.owner)`],
['等待繁殖请求退出期间不启动第二个捕捉交接',`Breed.state.breedOn=true;Breed.state.actionCount=1;local old=task.wait;local injected=false;local returns=0;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)returns+=1;return prior(cf,honor)end;task.wait=function(n)old(n);if Coordinator.preparing and not injected then injected=true;assert(not Coordinator:startFishing());Wild.controller:pump();Breed.state.actionCount=0 end end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(injected and returns==1 and Wild.state.stats.success==1 and not Coordinator.preparing,'injected='..tostring(injected)..' returns='..returns..' success='..Wild.state.stats.success..' preparing='..tostring(Coordinator.preparing)..' last='..Coordinator.last)`],
['恢复独立鸡蛋页且不替代宠物筛选页',`extraNav.eggs.Activated:Fire();assert(breedPages.eggs.Visible and not breedPages.delete.Visible);extraNav.delete.Activated:Fire();assert(breedPages.delete.Visible and not breedPages.eggs.Visible)`],
['繁殖加捕捉：新UUID确认后返回离开前围栏且保持原暂停状态',`Breed.state.breedOn=true;Breed.state.breedPaused=true;local home=root.CFrame;local returned=false;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)assert(Wild.state.inventoryConfirmed==1 and Bridge.captureRequested and Bridge.owner=='catch');returned=true;return prior(cf,honor)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(returned and(root.Position-home.Position).Magnitude<.01 and Breed.state.breedOn and Breed.state.breedPaused and not Bridge.owner)`],
['捕捉确认前不会提前恢复围栏动作',`Breed.state.breedOn=true;local old=release.InvokeServer;local n=0;function release:InvokeServer(id,fill)n+=1;assert(Bridge.captureRequested and Bridge.owner=='catch');addInventory=n>=2;return old(self,id,fill)end;local returned=0;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)returned+=1;assert(Wild.state.inventoryConfirmed==1);return prior(cf,honor)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==2 and returned==1 and Breed.state.breedOn)`],
['围栏回位期间F8不复活繁殖或继续钓鱼',`Breed.state.breedOn=true;Breed.stop=function()breedStops+=1;Breed.state.breedOn=false end;local prior=Fish.moveStable;Fish.moveStable=function(cf,honor)Coordinator:stopAll('F8');return false,'已停止'end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(not Breed.state.breedOn and not Bridge.link and not Fish.state.busy and not Bridge.owner)`],
['围栏回位失败会停止业务而不是在野外继续繁殖',`Breed.state.breedOn=true;Breed.stop=function()breedStops+=1;Breed.state.breedOn=false end;Fish.moveStable=function()return false,'回位失败'end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(not Breed.state.breedOn and not Bridge.link and breedStops>=1)`],
['捕捉优先于排队鸡蛋出售且独立票据只执行一次',`Breed.state.breedOn=true;local n=0;Bridge.eggTicket={run=function()assert(Wild.state.inventoryConfirmed==1 and not Bridge.captureBusy and Bridge.owner=='eggs');n+=1;return true,'sold'end};link.Activated:Fire();rare.OnClientEvent:Fire(event);Coordinator:tick();Coordinator:tick();assert(n==1 and not Bridge.eggTicket)`],
['闲置时调度鸡蛋票据且保留多返回值',`local t={run=function()return true,'sold',7 end};Bridge.eggTicket=t;Coordinator:tick();assert(t.done and t.started and t.result.n==3 and t.result[3]==7 and not Bridge.owner)`],
['未结算鱼回合不执行鸡蛋传送',`local n=0;Bridge.eggTicket={run=function()n+=1 end};Fish.state.nativeRoundPending=true;Coordinator:tick();assert(n==0 and Bridge.eggTicket)`],
['钓鱼结算边界接入鸡蛋出售并返回后继续钓鱼',`local n=0;Bridge.eggTicket={run=function()assert(not Fish.state.castOutstanding and not Fish.state.nativeRoundPending);n+=1;return true end};nativeOnClick=function(i)if i%3==0 then player:SetAttribute('Stat_FishCaught',player:GetAttribute('Stat_FishCaught')+1)end;if i>=6 then Coordinator:stopAll('done')end end;startFish.Activated:Fire();assert(n==1 and nativeInputs>=6)`],
['全部停止会取消未执行的鸡蛋票据',`local n=0;local t={run=function()n+=1 end};Bridge.eggTicket=t;Coordinator:stopAll('F8');Coordinator:tick();assert(t.done and t.result[1]==false and n==0 and not Bridge.eggTicket)`],
['繁殖运行时拒绝另开钓鱼且保留具体原因',`Breed.state.breedOn=true;assert(not Coordinator:startFishing());assert(Coordinator.fishFailure:find('繁殖',1,true)and Fish.state.busy==false and nativeInputs==0)`],
['输入释放失败的具体提示不被通用消息覆盖',`Fish.state.inputRouter={Release=function()error('release test failure')end};assert(not Coordinator:startFishing());assert(Coordinator.last:find('release test failure',1,true)and Coordinator.fishFailure==Fish.status.Text)`],
['请求未返回的具体提示不被通用消息覆盖',`Fish.lease.pending={method='BuyBait'};assert(not Coordinator:startFishing());assert(Coordinator.fishFailure:find('在途',1,true))`],
['仅有鼠标输入接口时直接回退捕捉按钮',`useModelHands();local create=UIS.CreateVirtualInput;function UIS:CreateVirtualInput()local x=create(self);return{SendMouseButton=x.SendMouseButton}end;assert(Fish.equipCaptureSlot(function()return true end));assert(modelKeyDowns==0 and modelClicks==1 and not Fish.state.captureKeyOwner)`],
['快捷键释放失败时不能继续点击或发送捕捉',`useModelHands();function UIS:CreateVirtualInput()return{SendKey=function(_,down)if not down then error('permission denied')end end,SendMouseButton=function()modelClicks+=1 end}end;assert(not Fish.equipCaptureSlot(function()return true end));assert(Fish.state.captureKeyOwner and modelClicks==0 and #rpcCalls==0)`],
['短暂出现后消失的LassoBall不能当稳定手持',`useModelHands();local wait=task.wait;local removed=false;task.wait=function(n)wait(n);if character:FindFirstChild('LassoBall')and not removed then removed=true;modelHand('Hammer')end end;onModelClick=function()end;assert(not Fish.equipCaptureSlot(function()return true end));assert(not Fish.captureHeld())`],
['真实Model结构：先到宠物附近才切球并发送捕捉',`useModelHands();sample:SetAttribute('Position',vec(100,0,0));model.CFrame=CFrame.new(100,0,0);modelHand('Hammer');onModelKey=function()assert((root.Position-model.CFrame.Position).Magnitude<=8);modelHand('LassoBall')end;local old=begin.InvokeServer;function begin:InvokeServer(id)assert(Fish.captureHeld()and not character:FindFirstChild('Hammer')and not character:FindFirstChild('CrystalRod'));return old(self,id)end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(Wild.state.inventoryConfirmed==1 and modelKeyDowns==1 and modelKeyUps==1 and #rpcCalls==2)`],
['已经手持LassoBall不再次按1或点击收起',`useModelHands();modelHand('LassoBall');assert(Fish.equipCaptureSlot(function()return true end));assert(Fish.equipCaptureSlot(function()return true end));assert(modelKeyDowns==0 and modelClicks==0)`],
['LassoBall与Hammer同时存在不能算已装备完成',`useModelHands();modelHand('LassoBall');add(character,'Model','Hammer');assert(not Fish.captureHeld());onModelKey=function()modelHand('LassoBall')end;assert(Fish.equipCaptureSlot(function()return true end));assert(modelKeyDowns==1)`],
['快捷键被忽略后兼容Ball前缀按钮且不要求同名',`useModelHands();onModelKey=function()end;first.Name='Ball:LeviathanBall';assert(Fish.equipCaptureSlot(function()return true end));assert(modelKeyDowns==1 and modelClicks==1 and Fish.state.captureSlot.name=='LassoBall')`],
['无ToolBar时仍能按第一格并验证实际Model',`useModelHands();holder:Destroy();assert(Fish.equipCaptureSlot(function()return true end));assert(Fish.captureHeld()and modelKeyDowns==1)`],
['Model切换无效果：两条路径都失败则不发捕捉且只提示一次',`useModelHands();onModelKey=function()end;onModelClick=function()end;modelHand('Hammer');link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#rpcCalls==0 and #seriousWarnings==1 and Wild.state.lastOutcome=='equip_failed'and Wild.state.enabled and modelKeyDowns==1 and modelClicks==1)`],
['F8在手持确认期间停止且快捷键已释放',`useModelHands();local wait=task.wait;local stopped=false;task.wait=function(n)wait(n);if modelKeyDowns>0 and not stopped then stopped=true;Coordinator:stopAll('F8')end end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(modelKeyDowns==1 and modelKeyUps==1 and not Fish.state.captureKeyOwner and #rpcCalls==0)`],
['标准Tool不依赖第一格按钮也能原生装备',`first:Destroy();assert(Fish.equipCaptureSlot(function()return true end));assert(captureTool.Parent==character and #rpcCalls==0)`],
['历史采集关闭且严重错误重复限频',`link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#Wild.state.events==0 and #Wild.state.logs==0 and #Wild.state.results==0 and #Fish.state.logs==0 and #Fish.state.golden==0);critical('test','one');critical('test','two');assert(#seriousWarnings==1);clock+=31;critical('test','three');assert(#seriousWarnings==2)`],
['启动保持钓鱼关闭且没有自动启动钓鱼路径',`assert(not Fish.state.busy and nativeInputs==0);clock+=1;tick();assert(not Fish.state.busy and nativeInputs==0)`],

['重复松开不会遗留active锁，下一次点击可继续',`function UIS:CreateVirtualInput()return{SendMouseButton=function(_,p,k,down)if not down then error('VirtualInput::SendMouseButton: duplicate button state.')end end}end;local r=Fish.probeInput();r:SendMouseButton(vec(10,10),nil,true);r:SendMouseButton(vec(10,10),nil,false);assert(not r.active);r:SendMouseButton(vec(10,10),nil,true);r:Release();assert(not r.active)`],
['重复按下在同后端先释放再重按',`local n=0;local held=true;function UIS:CreateVirtualInput()return{SendMouseButton=function(_,p,k,down)n+=1;if down and held then error('duplicate button state')end;held=down end}end;local r=Fish.probeInput();r:SendMouseButton(vec(10,10),nil,true);assert(n==3 and held);r:Release();assert(not held and not r.active)`],
['真实松开权限错误不会被当成功',`local downs=0;function UIS:CreateVirtualInput()return{SendMouseButton=function(_,p,k,down)if down then downs+=1 else error('permission denied')end end}end;local r=Fish.probeInput();r:SendMouseButton(vec(10,10),nil,true);assert(not pcall(function()r:Release()end));assert(not pcall(function()r:SendMouseButton(vec(10,10),nil,true)end)and downs==1)`],
['一万次带重复按键故障的输入保持成对可用',`local held=false;local ups,downs=0,0;local forced=false;function UIS:CreateVirtualInput()return{SendMouseButton=function(_,p,k,down)if down then downs+=1;if downs%31==0 and not forced then held=true;forced=true;error('duplicate button state')end;if held then error('duplicate button state')end;held=true;forced=false;else ups+=1;held=false;if ups%17==0 then error('duplicate button state')end end end}end;local r=Fish.probeInput();for i=1,10000 do r:SendMouseButton(vec(10,10),nil,true);r:SendMouseButton(vec(10,10),nil,false)end;assert(not held and not r.active and Fish.state.inputDiagnostics.recoveries>10)`],
['默认补饵与定时删除开启且首次删除等1800秒',`assert(Fish.state.lowRefillEnabled and Fish.state.autoSell and Fish.state.nextSale>=clock+1790);Coordinator:stopAll('F8');assert(not Fish.state.lowRefillEnabled and not Fish.state.autoSell)`],
['不足100只增加3600一次',`player:SetAttribute('Bait_TreasureBait',99);runTimers();assert(player:GetAttribute('Bait_TreasureBait')==3699);local count=0;for _,c in ipairs(rpcCalls)do if c.method=='BuyBait'then count+=1 end end;assert(count==144);runTimers();local later=0;for _,c in ipairs(rpcCalls)do if c.method=='BuyBait'then later+=1 end end;assert(later==144)`],
['未完成鱼回合不会关闭捕捉而是保留队列',`link.Activated:Fire();Fish.state.nativeRoundPending=true;rare.OnClientEvent:Fire(event);assert(Bridge.link and Wild.state.enabled and #Wild.state.queue==1 and #rpcCalls==0)`],

['Hammer在第一格时拒绝点击',`captureTool.Parent=nil;first.Name='Tool:Hammer';assert(not Fish.equipCaptureSlot(function()return true end));assert(captureTool.Parent==nil and #rpcCalls==0)`],
['第一格误识别Hammer但有唯一真实捕捉球则选捕捉球',`first.Name='Tool:Hammer';local item=add(holder,'Frame','Tool:Capture Device');local b=add(item,'Frame','Background');local button=add(b,'TextButton','Button');button.Position=UDim2.fromOffset(5,700);button.Size=UDim2.fromOffset(50,50);function playerGui:GetGuiObjectsAtPosition()return{button}end;assert(Fish.equipCaptureSlot(function()return true end));assert(captureTool.Parent==character)`],
['单事件拒绝不会无限超过十次BeginHold',`local n=0;function begin:InvokeServer()n+=1;return false,'range'end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(n==10 and Wild.state.stats.success==0)`],
['两小时加速空闲模拟历史和定时器有界',`local before=active;local began=clock;while clock-began<7200 do runTimers()end;assert(health.samples==nil and active==before and #timers<12);cleanup();runTimers();assert(active==0 and #timers==0)`],
['自动开启仅执行启动意图且F8后不反弹',`Bridge.autoCatchArmed=true;tick();assert(Bridge.link and Wild.state.enabled);Coordinator:stopAll('F8');clock+=10;tick();assert(not Bridge.link and not Bridge.autoCatchArmed)`],

['编号第一格缺失不能把第五格鱼竿当捕捉道具',`captureTool.Parent=nil;first:Destroy();local r=add(holder,'Frame','Tool:CrystalRod');r:SetAttribute('Slot',5);local bg=add(r,'Frame','Background');local b=add(bg,'TextButton','Button');b.Position=UDim2.fromOffset(5,700);b.Size=UDim2.fromOffset(50,50);local ok=Fish.equipCaptureSlot(function()return true end);assert(not ok and #rpcCalls==0)`],
['第一格编号重复仍只选择明确捕捉工具',`local r=add(holder,'Frame','Tool:Another');r:SetAttribute('Slot',1);local bg=add(r,'Frame','Background');local b=add(bg,'TextButton','Button');b.Position=UDim2.fromOffset(60,700);b.Size=UDim2.fromOffset(50,50);assert(Fish.equipCaptureSlot(function()return true end))`],
['启动时关键流程标记有明确初始值',`assert(Bridge.manualRequested==false and Bridge.restartCatch==false and Bridge.fishUnsettled==false and Bridge.captureRequested==false and Fish.state.stopVersion==0)`],

['缺失第一格时不发送捕捉请求',`captureTool.Parent=nil;first:Destroy();Wild.settings.maxAttempts=1;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#rpcCalls==0 and Wild.state.stats.success==0)`],
['点第一格但手持未变化不能发送捕捉',`function hum:EquipTool()end;function UIS:CreateVirtualInput()return{SendMouseButton=function()end}end;link.Activated:Fire();rare.OnClientEvent:Fire(event);assert(#rpcCalls==0)`],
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
