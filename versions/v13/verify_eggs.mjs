import fs from 'node:fs';
const {LuauState}=await import(process.env.LUAU_WEB_MODULE||'luau-web');
const read=n=>fs.readFileSync(new URL(n,import.meta.url),'utf8');
const full=read('IncubationHub_v13.client.luau');
function section(start,end){const a=full.indexOf(start),b=full.indexOf(end,a+start.length);if(a<0||b<0)throw Error(start);return full.slice(a,b)}
const controls=section('local sellStatus = makeLabel(breedPage','----------------------------------------------------------------\n-- 页 2：喂食');
const waits=section('local function waitInterruptible','----------------------------------------------------------------\n-- 状态刷新');
const transaction=section('local function invokePetAction','----------------------------------------------------------------\n-- 繁殖逻辑');
const loop=section('local function autoSellOnce(amount,cancelled)','----------------------------------------------------------------\n-- 喂食');
const button=section('track(sellBtn.Activated:Connect(function()','track(runFeedBtn.Activated:');
const setup=read('app_mock.luau')+`
local state={sellAmount=100,sellInterval=1800,actionCount=0,sellOn=false,breedPaused=false,sellCancelled=false}
local screenGui=Instance.new('ScreenGui');local breedPage=Instance.new('Frame');breedPage.Parent=screenGui
local function makeLabel(parent,text,pos,size)local x=Instance.new('TextLabel');x.Text=text;x.Position=pos;x.Size=size;x.Parent=parent;return x end
local function makeBtn(parent,text,pos,size)local x=makeLabel(parent,text,pos,size);return x end
local function track(c)return c end
local DEFAULT_SELL_AMOUNT=100
local EGG_ITEM_NAME='MythicalEgg'
local SELL_POS=Vector3.new(13.515789985656738,5.230930805206299,-0.9725987911224365)
local SELL_RETRY=3;local SELL_TELEPORT_WAIT=1.5;local SELL_RETRY_WAIT=1.2;local SELL_RETURN_SYNC_WAIT=2
local stopped=false
local function isStopped()return stopped end
local function clipped(x)return tostring(x)end
local function recordEvent()end
local function critical(key,message)warn(key..': '..message)end
local function updateButtons()end
local sellMessage
local function setSellStatus(s)sellMessage=s end
local petSource={ready=true,validate=function()return true end}
local breedRF=services:FindFirstChild('BreedingService'):FindFirstChild('RF'):FindFirstChild('Breed')
local feedRF=services:FindFirstChild('PenPetService'):FindFirstChild('RF'):FindFirstChild('Feed')
local sellEggsRF=services:FindFirstChild('SellService'):FindFirstChild('RF'):FindFirstChild('SellEggs')
function sellEggsRF:InvokeServer(args)table.insert(rpcCalls,{method='SellEggs',args=args});return true,'done'end
local Bridge={fishBusy=function()return false end,settle=function(alive)task.wait(.1);return alive()end}
`;
const cases=[
 ['原鸡蛋请求与数量保留，成功后回位及释放锁',`local saved=root.CFrame;local ok=autoSellOnceImpl(7,function()return false end);assert(ok and #rpcCalls==1 and rpcCalls[1].method=='SellEggs'and rpcCalls[1].args.MythicalEgg==7);assert((root.Position-saved.Position).Magnitude<.01 and not state.teleporting and not state.sellBusy and not shared.__AutomationSellOwner and hum.WalkSpeed==16)`],
 ['服务端库存拒绝不重复出售，仍返回原位置',`function sellEggsRF:InvokeServer(args)table.insert(rpcCalls,args);return false,'not enough eggs'end;local saved=root.CFrame;assert(not autoSellOnceImpl(7,function()return false end));assert(#rpcCalls==1 and(root.Position-saved.Position).Magnitude<.01)`],
 ['只有明确距离拒绝才允许重试',`local n=0;function sellEggsRF:InvokeServer(args)n+=1;if n==1 then return false,'visit the sell merchant'end;return true end;assert(autoSellOnceImpl(7,function()return false end));assert(n==2)`],
 ['调用异常不重发，保留核对保护并回位',`local n=0;function sellEggsRF:InvokeServer()n+=1;error('network error')end;local saved=root.CFrame;assert(not autoSellOnceImpl(7,function()return false end));assert(n==1 and shared.__AutomationSellReview and(root.Position-saved.Position).Magnitude<.01)`],
 ['请求无返回时不重复发送，保留在途保护',`task.spawn=function()end;assert(not autoSellOnceImpl(7,function()return false end));assert(shared.__AutomationSellPending and shared.__AutomationSellReview and #rpcCalls==0 and not shared.__AutomationSellOwner)`],
 ['删鸡蛋移动前取消不会发送请求',`assert(not autoSellOnceImpl(7,function()return true end));assert(#rpcCalls==0 and not state.teleporting and not shared.__AutomationSellOwner)`],
 ['输入按秒解析且分钟换算正确',`assert(state.sellInterval==1800 and parsePositiveInteger('5',604800)==5);assert(formatInterval(5)==''and formatInterval(90)=='= 1 分 30 秒'and formatInterval(1800)=='= 30 分钟');assert(not parsePositiveInteger('0',604800)and not parsePositiveInteger('1.5',604800))`],
 ['恢复原按钮绑定，读取数量与秒数，开关可以停止',`local jobs={};task.spawn=function(fn)table.insert(jobs,fn)end;amountBox.Text='7';intervalBox.Text='90';sellBtn.Activated:Fire();assert(state.sellOn and state.sellAmount==7 and state.sellInterval==90 and #jobs==1 and intervalHint.Text=='= 1 分 30 秒');sellBtn.Activated:Fire();assert(not state.sellOn and state.sellCancelled)`],
 ['原循环把秒数原样交给等待器，票据完成后进入下一间隔',`state.sellAmount=7;state.sellInterval=5;local called=false;task.wait=function(n)clock+=n or .01;if Bridge.eggTicket and not called then called=true;local t=Bridge.eggTicket;t.result=table.pack(t.run());t.done=true;Bridge.eggTicket=nil end end;waitInterruptible=function(seconds)assert(seconds==5);return false end;runSellLoop();assert(called and #rpcCalls==1 and not state.sellRunning)`],
 ['繁殖发送前等待捕捉锁，解除后才发请求',`Bridge.captureRequested=true;Bridge.owner='catch';local n=0;function breedRF:InvokeServer()assert(not Bridge.captureRequested and not Bridge.owner);n+=1;return true end;local wait=task.wait;task.wait=function(t)wait(t);Bridge.captureRequested=false;Bridge.owner=nil end;assert(invokePetAction(breedRF,'a','b'));assert(n==1 and state.actionCount==0)`],
 ['钓鱼或维护忙时繁殖发送前等待',`local busy=true;Bridge.fishBusy=function()return busy end;local n=0;function breedRF:InvokeServer()assert(not busy);n+=1;return true end;local wait=task.wait;task.wait=function(t)wait(t);busy=false end;assert(invokePetAction(breedRF,'a','b'));assert(n==1)`],
 ['等待捕捉期间停止繁殖不会补发旧请求',`Bridge.captureRequested=true;local wait=task.wait;task.wait=function(n)wait(n);state.breedCancelled=true end;local n=0;function breedRF:InvokeServer()n+=1 end;assert(not pcall(function()invokePetAction(breedRF,'a','b')end));assert(n==0 and state.actionCount==0)`],
];
const vm=await LuauState.createAsync();let count=0;
try{
 for(const[name,body]of cases){await vm.loadstring(setup+'\n'+controls+'\n'+waits+'\n'+transaction+'\n'+loop+'\n'+button+'\n'+body,name,true)();console.log('PASS '+name);count++}
 console.log(`${count} original egg-sale UI/transaction and breeding-gate mock checks passed. No live Roblox.`);
}finally{vm.destroy()}
