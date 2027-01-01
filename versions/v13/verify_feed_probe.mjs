import fs from 'node:fs';
const {LuauState}=await import(process.env.LUAU_WEB_MODULE||'luau-web');
const read=n=>fs.readFileSync(new URL(n,import.meta.url),'utf8');
const full=read('IncubationHub_v13.client.luau'),probe=read('PenCornerProbe.client.luau');
function section(a,b){const i=full.indexOf(a),j=full.indexOf(b,i+a.length);if(i<0||j<0)throw Error(a);return full.slice(i,j)}
const waits=section('local function waitInterruptible','----------------------------------------------------------------\n-- 状态刷新');
const action=section('local function invokePetAction','local function autoSellOnceImpl');
const feed=section('local function runFeedSelected()','----------------------------------------------------------------\n-- 按钮事件');
const setup=read('app_mock.luau')+`
local state={pets={{uuid='a'},{uuid='b'}},feedTargetIndex=0,selectedItem={item='Apple',label='Apple'},actionCount=0}
local knitServices=services
local feedRF=services:FindFirstChild('PenPetService'):FindFirstChild('RF'):FindFirstChild('Feed')
local breedRF=services:FindFirstChild('BreedingService'):FindFirstChild('RF'):FindFirstChild('Breed')
local feedQuantityBox=Instance.new('TextBox');feedQuantityBox.Text='3'
local petSource={ready=true,validate=function()return true end}
local Bridge={fishBusy=function()return false end}
local function isStopped()return false end
local function updateButtons()end
local function critical(k,s)warn(k..s)end
local function clipped(x)return tostring(x)end
local status
local function setFeedStatus(s)status=s end
local function parsePositiveInteger(x,max)local n=tonumber(x);if n and n>=1 and n%1==0 and n<=max then return n end end
local FEED_DELAY=1
local feedCalls={}
function feedRF:InvokeServer(id,item)table.insert(feedCalls,{id=id,item=item});return true end
`;
const cases=[
 ['每只数量3对两只宠物发送6次既有参数',`runFeedSelected();assert(#feedCalls==6 and not state.feedRunning and not state.feedPending);for i,c in ipairs(feedCalls)do assert(c.item=='Apple'and c.id==(i<=3 and'a'or'b'))end`],
 ['指定宠物只喂该UUID',`state.feedTargetIndex=2;runFeedSelected();assert(#feedCalls==3);for _,c in ipairs(feedCalls)do assert(c.id=='b')end`],
 ['无效目标索引不会退回全部喂食',`state.feedTargetIndex=3;runFeedSelected();assert(#feedCalls==0 and status:find('重新选择',1,true))`],
 ['无效数量不发送请求',`feedQuantityBox.Text='1.5';runFeedSelected();assert(#feedCalls==0 and status:find('正整数',1,true))`],
 ['接口缺失明确提示而非静默失败',`feedRF:Destroy();feedRF=nil;runFeedSelected();assert(#feedCalls==0 and status:find('缺少',1,true))`],
 ['调用异常保留真实原因并清理运行标记',`function feedRF:InvokeServer()error('actual failure')end;runFeedSelected();assert(not state.feedRunning and not state.feedPending and status:find('actual failure',1,true))`],
 ['返回nil不冒充成功或继续连发',`local n=0;function feedRF:InvokeServer()n+=1;return nil end;runFeedSelected();assert(n==1 and status:find('未明确成功',1,true)and not state.feedRunning)`],
 ['服务端拒绝保留原因并停止本轮',`local n=0;function feedRF:InvokeServer()n+=1;return false,'not enough food'end;runFeedSelected();assert(n==1 and status:find('not enough food',1,true))`],
 ['宠物中途离开围栏会在下次发送前停止',`local valid=true;petSource.validate=function()return valid,'left pen'end;function feedRF:InvokeServer(id,item)table.insert(feedCalls,{id=id});valid=false;return true end;runFeedSelected();assert(#feedCalls==1 and status:find('left pen',1,true))`],
 ['请求15秒未返回后保留在途锁，晚返回不重发',`local pending;task.spawn=function(fn)pending=coroutine.create(fn);assert(coroutine.resume(pending))end;function feedRF:InvokeServer(id,item)table.insert(feedCalls,{id=id});coroutine.yield();return true end;runFeedSelected();assert(#feedCalls==1 and state.feedPending and state.actionCount==1 and not state.feedRunning);runFeedSelected();assert(#feedCalls==1);assert(coroutine.resume(pending));assert(not state.feedPending and state.actionCount==0 and #feedCalls==1)`],
 ['捕捉等待超过15秒不当作已发送请求超时',`local pending;local old=task.wait;task.spawn=function(fn)Bridge.captureRequested=true;pending=coroutine.create(fn);assert(coroutine.resume(pending))end;task.wait=function(n)if coroutine.isyieldable()and pending and coroutine.running()==pending then coroutine.yield()else old(n);if clock>20 then Bridge.captureRequested=false;if coroutine.status(pending)=='suspended'then assert(coroutine.resume(pending))end end end end;feedQuantityBox.Text='1';state.feedTargetIndex=1;runFeedSelected();assert(#feedCalls==1 and not state.feedPending and not state.feedRunning)`],
 ['停止等待中的喂食不补发旧请求',`Bridge.captureRequested=true;local old=task.wait;task.wait=function(n)old(n);state.feedCancelled=true end;runFeedSelected();assert(#feedCalls==0 and state.actionCount==0 and not state.feedRunning)`],
];
const probeCases=[
 ['采四角并导出坐标，不调用任何游戏RPC',`local payload;function HttpService:JSONEncode(v)payload=v;return 'COORDS'end;for _,p in ipairs({{0,0},{10,0},{10,10},{0,10}})do root.CFrame=CFrame.new(p[1],3,p[2]);record.Activated:Fire()end;copy.Activated:Fire();assert(payload.placeId==game.PlaceId and #payload.corners==4 and clipboard=='COORDS'and #rpcCalls==0);cleanup();assert(active==0)`],
 ['采点过近拒绝，撤回及重置可用',`record.Activated:Fire();record.Activated:Fire();assert(#points==1);undo.Activated:Fire();assert(#points==0);record.Activated:Fire();reset.Activated:Fire();assert(#points==0);cleanup();assert(active==0)`],
 ['四个共线点不能导出为围栏',`for i=1,4 do root.CFrame=CFrame.new(i*4,3,0);record.Activated:Fire()end;copy.Activated:Fire();assert(not clipboard and status.Text:find('一条线',1,true));cleanup();assert(active==0)`],
 ['无剪贴板时保留可复制文本框',`setclipboard=nil;for _,p in ipairs({{0,0},{10,0},{10,10},{0,10}})do root.CFrame=CFrame.new(p[1],3,p[2]);record.Activated:Fire()end;copy.Activated:Fire();assert(output.Visible and output.Text~='');cleanup();assert(active==0)`],
 ['旋转围栏四角任意顺序也能排序验证',`local ok,p=validCorners({{x=0,z=10},{x=10,z=0},{x=0,z=-10},{x=-10,z=0}});assert(ok and #p==4);cleanup();assert(active==0)`],
];
const vm=await LuauState.createAsync();let count=0;
try{
 vm.loadstring(full,'full v13 compile',true);vm.loadstring(probe,'probe compile',true);
 for(const[n,b]of cases){await vm.loadstring(setup+'\n'+waits+'\n'+action+'\n'+feed+'\n'+b,n,true)();console.log('PASS '+n);count++}
 for(const[n,b]of probeCases){await vm.loadstring(read('app_mock.luau')+'\n'+probe+'\n'+b,n,true)();console.log('PASS '+n);count++}
 console.log(`${count} feeding and corner-probe checks passed. Mock execution; no live Roblox.`);
}finally{vm.destroy()}
