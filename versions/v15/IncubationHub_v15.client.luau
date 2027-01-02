-- S0L Android bootstrap: visible before service initialization, no console required.
local startupGui,startupText
local function startupStatus(message,failed)
 pcall(function()
  if not startupGui then
   local player=game:GetService('Players').LocalPlayer
   local pg=player and player:FindFirstChild('PlayerGui')
   if not pg then return end
   local old=pg:FindFirstChild('S0LStartup');if old then old:Destroy()end
   startupGui=Instance.new('ScreenGui');startupGui.Name='S0LStartup';startupGui.ResetOnSpawn=false;startupGui.DisplayOrder=10000;startupGui.Parent=pg
   startupText=Instance.new('TextBox');startupText.Name='Status';startupText.MultiLine=true;startupText.TextWrapped=true;startupText.TextSize=14
   startupText.ClearTextOnFocus=false;startupText.TextEditable=false;startupText.Size=UDim2.new(.9,0,0,110);startupText.Position=UDim2.new(.05,0,0,12)
   startupText.BackgroundColor3=Color3.fromRGB(24,34,48);startupText.TextColor3=Color3.new(1,1,1);startupText.Parent=startupGui
  end
  startupText.Text=message
  if failed then startupText.TextEditable=true end
 end)
end
startupStatus('S0L v15 · 正在启动，请稍候…')

local startupOK,startupError=pcall(function()
if game.PlaceId~=107425294201013 then error("当前不是目标游戏，未初始化")end
-- HUB_RUNTIME_BEGIN
-- S0L Field Hub v1: preserved Fishing v3.4 + user-tested WildCatch v1.
if type(shared.__S0LFieldHubCleanup)=="function"then pcall(shared.__S0LFieldHubCleanup)end
-- Business states are extensible records shared across integration adapters.
type RuntimeState = { [string]: any }
type SourceBinding = {kind:string,root:Instance,connections:{RBXScriptConnection},records:{[Instance]:{RBXScriptConnection}}}
type HubBridge = {
 unified:boolean, owner:string?, epoch:number, closed:boolean, link:boolean, captureBusy:boolean,
 collectEnabled:boolean, collectLast: {ok:boolean,reply:any,at:number}?,
 fishUnsettled:boolean, fishUnsettledStat:number?, captureToolName:string?,
 runtimeReady:boolean, manualRequested:boolean, restartCatch:boolean, captureRequested:boolean,autoCatchArmed:boolean,autoCatchNext:number,fishFinished:((string,boolean?)->())?,
 rootFrame:Frame?, eggTicket:any?,
 catchPending:()->boolean, settle:((()->boolean)->boolean),
 pause:((number,number,()->boolean)->boolean), boundary:(()->(boolean,string?)),
 blockFish:((string?)->string?), fishBusy:(()->boolean), maintenanceGate:(()->boolean)
}
local Bridge: HubBridge={unified=true,owner=nil,epoch=0,closed=false,link=false,captureBusy=false,
 collectEnabled=true,collectLast=nil,fishUnsettled=false,fishUnsettledStat=nil,captureToolName=nil,
 runtimeReady=false,manualRequested=false,restartCatch=false,captureRequested=false,autoCatchArmed=false,autoCatchNext=0,fishFinished=nil,rootFrame=nil,eggTicket=nil,
 catchPending=function()return false end,settle=function(alive)return alive()end,
 pause=function(_,_,alive)return alive()end,boundary=function()return true,nil end,
 blockFish=function()return nil end,fishBusy=function()return false end,maintenanceGate=function()return true end}
-- Serious errors only: bounded categories, no history or file persistence.
local criticalAt={}
local function critical(key,message)
 local now=os.clock()
 if criticalAt[key]and now-criticalAt[key]<30 then return end
 criticalAt[key]=now
 warn("[S0L]["..key.."] "..tostring(message):sub(1,300))
end
if type(shared.S0LEquipProbeStop)=="function"then pcall(shared.S0LEquipProbeStop)end
Bridge.catchPending=function()return false end

Bridge.collectEnabled=true
Bridge.settle=function(alive)
 local deadline=os.clock()+math.random(20,50)/10
 repeat if Bridge.closed or not alive()then return false end;task.wait(.05)until os.clock()>=deadline
 return not Bridge.closed and alive()
end

Bridge.pause=function(lo,hi,alive)
 local deadline=os.clock()+math.random(lo*10,hi*10)/10
 repeat if Bridge.closed or not alive()then return false end;task.wait(.05)until os.clock()>=deadline
 return not Bridge.closed and alive()
end

startupStatus("S0L · 初始化孵化模块…")
local Breed=(function(Bridge: HubBridge)
-- S0L v3.2：直接绑定本玩家围栏数据；移除测试出售；默认无F9输出；有界事件与UI资源。
-- StarterPlayer > StarterPlayerScripts 下新建 LocalScript；输入模拟能力按运行环境检测。

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- MOBILE_CORE_BEGIN
-- 手机只改变交互层；业务RPC和数据校验保持同一路线。
local Mobile: RuntimeState={enabled=false,scale=1,draggedIcon=false,pages={}}
function Mobile.detect(touch,keyboard,override)
    if type(override)=="boolean" then return override end
    return touch==true and keyboard~=true
end
Mobile.enabled=false
function Mobile.measure(width,height)
    width,height=math.max(1,width),math.max(1,height)
    local scale=math.min(1.25,math.max(.1,(width-16)/360))
    local logicalHeight=math.max(1,math.min(760,(height-16)/scale))
    return scale,360,logicalHeight
end
function Mobile.clampPosition(x,y,width,height,viewWidth,viewHeight)
    return math.clamp(x,0,math.max(0,viewWidth-width)),math.clamp(y,0,math.max(0,viewHeight-height))
end
function Mobile.dropdownBounds(ax,ay,aw,ah,width,height,count,maxHeight)
    local rowHeight=44
    local w=math.min(math.max(220,aw),math.max(1,width-16))
    local below=math.max(0,height-ay-ah-8)
    local above=math.max(0,ay-8)
    local down=below>=math.min(count*rowHeight+4,maxHeight or 264) or below>=above
    local available=down and below or above
    local h=math.min(count*rowHeight+4,maxHeight or 264,available)
    local x=math.clamp(ax,8,math.max(8,width-w-8))
    return x,down and (ay+ah+2) or (ay-h-2),w,h,rowHeight
end
-- MOBILE_CORE_END

local function waitChild(parent, name)
    local child = parent:WaitForChild(name, 15)
    assert(child, "缺少依赖: " .. parent:GetFullName() .. "." .. name)
    return child
end
local knitServices = waitChild(waitChild(waitChild(waitChild(
    waitChild(ReplicatedStorage, "Packages"), "_Index"),
    "sleitnick_knit@1.7.0"), "knit"), "Services")
local breedRF = (function()local s=knitServices:FindFirstChild("BreedingService");local r=s and s:FindFirstChild("RF");return r and r:FindFirstChild("Breed")end)()
local sellEggsRF = (function()local s=knitServices:FindFirstChild("SellService");local r=s and s:FindFirstChild("RF");return r and r:FindFirstChild("SellEggs")end)()
local feedRF = (function()local s=knitServices:FindFirstChild("PenPetService");local r=s and s:FindFirstChild("RF");return r and r:FindFirstChild("Feed")end)()

----------------------------------------------------------------
-- 清理旧面板
----------------------------------------------------------------

for _,key in ipairs({"__S0LUUIDProbeCleanup","__S0LUUIDSchemaCleanup"}) do
    if type(shared[key])=="function" then pcall(shared[key]) end
end

if shared.__Automation3x3Cleanup then
    pcall(shared.__Automation3x3Cleanup, "reload")
    shared.__Automation3x3Cleanup = nil
end

for _, name in ipairs({
    "AutomationPanel", "AutomationPanel2", "BreedingPanel",
    "FeedPanel", "UnifiedPanel", "Automation3x3Panel"
}) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

----------------------------------------------------------------
-- 配置
----------------------------------------------------------------

local WEBHOOK_URL = ""
local TARGET_RESULT = "MythicalEgg"
local SELL_INTERVAL = 1800
local DEFAULT_SELL_AMOUNT = 100
local EGG_ITEM_NAME = "MythicalEgg"
local FEED_DELAY = 1

local SELL_POS = Vector3.new(13.515789985656738, 5.230930805206299, -0.9725987911224365)
local SELL_TELEPORT_WAIT = 1.5
local SELL_RETRY = 3
local SELL_RETRY_WAIT = 1.2
local SELL_RETURN_SYNC_WAIT = 2.0

local FEED_ITEMS = {
    { label = "HeartCharm", item = "HeartCharm", times = 1 },
    { label = "SwiftCharm", item = "SwiftCharm", times = 1 },
    { label = "LuckyCharm", item = "LuckyCharm", times = 1 },
    { label = "Acorn",      item = "Acorn",      times = 1 },
    { label = "Apple",      item = "Apple",      times = 1 },
    { label = "Ash Fig",    item = "Ash Fig",    times = 1 },
    { label = "Banana",     item = "Banana",     times = 1 },
    { label = "Berry",      item = "Berry",      times = 1 },
    { label = "Coconut",    item = "Coconut",    times = 1 },
}

----------------------------------------------------------------
-- 状态
----------------------------------------------------------------

shared.PenPetMapV2 = { byUUID = {}, byName = {} }

local state: RuntimeState = {
    destroyed = false,
    activeTab = "breed",
    startTime = os.time(),

    pets = {},
    petA = nil,
    petB = nil,

    breedMode = "random",
    nameA = nil,
    nameB = nil,
    lockedPairs = nil,
    breedRevision = 0,
    lockVersion = 0,
    petReady = {},


    breedOn = false,
    breedPaused = false,
    breedCancelled = false,
    breedRunning = false,

    sellOn = false,
    sellCancelled = false,
    sellRunning = false,
    sellAmount = DEFAULT_SELL_AMOUNT,
    sellInterval = SELL_INTERVAL,
    sellBusy = false,
    sellReturnFailed = false,
    actionCount = 0,
    afkOn = false,
    afkGeneration = 0,
    afkBusy = false,
    afkMode = Mobile.enabled and "Auto" or "F13",
    saleRestore = nil,
    teleporting = false,

    feedRunning = false,
    feedCancelled = false,
    feedTargetIndex = 0,
    feedQuantity = 1,
    feedPending = nil,
    selectedItem = nil,
}

local connections = {}
local screenGui
local updateButtons
local petSource

local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function isStopped()
    return state.destroyed or not screenGui or not screenGui.Parent
end

-- LOG_BEGIN
local recentEvents={}
local eventHead,eventCount=0,0
local function clipped(value,limit)
    local text=tostring(value)
    if #text<=limit then return text end
    text=text:sub(1,limit)
    while #text>0 and not utf8.len(text) do text=text:sub(1,-2) end
    return text.."…"
end
local function recordEvent(kind,message)
 if kind=="异常"then critical("breed-error",message)end
end
local function eventReport()
    local lines={"版本v3.2；布局="..(Mobile.enabled and "触屏" or "电脑").."；AFK="..tostring(state.afkMode)}
    if petSource then table.insert(lines,petSource:getDiagnostics()) end
    table.insert(lines,"历史日志采集已关闭")
    for i=1,eventCount do
        local index=(eventHead-eventCount+i-1)%20+1
        table.insert(lines,recentEvents[index])
    end
    return table.concat(lines,"\n")
end
-- LOG_END

----------------------------------------------------------------
-- 工具
----------------------------------------------------------------

local uuidPat = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"
local function isUUID(s)
    return type(s) == "string" and #s == 36 and s:match(uuidPat) ~= nil
end

local function uniquePetNames()
    local set, list = {}, {}
    for _, e in ipairs(state.pets) do
        if not set[e.name] then
            set[e.name] = true
            table.insert(list, e.name)
        end
    end
    table.sort(list)
    return list
end

local function replaceLockedPairs(pairs_)
    state.lockedPairs=pairs_
    state.breedRevision=(state.breedRevision or 0)+1
    if pairs_ and #pairs_>0 then state.lockVersion=(state.lockVersion or 0)+1 end
end
local function setBreedMode(mode)
    if state.breedMode~=mode then
        state.breedMode=mode
        replaceLockedPairs(nil)
    end
end

local function rebuildPetsFromMap()
    local oldA = state.petA and state.petA.uuid
    local oldB = state.petB and state.petB.uuid
    local oldFeedIndex=state.feedTargetIndex
    local oldFeed=oldFeedIndex>0 and state.pets[oldFeedIndex] and state.pets[oldFeedIndex].uuid
    local list = {}
    local map = shared.PenPetMapV2

    if map and map.byUUID and next(map.byUUID) ~= nil then
        for uuid, entry in pairs(map.byUUID) do
            local name = type(entry) == "table" and entry.name or tostring(entry)
            table.insert(list, { uuid = uuid, name = name })
        end
    end

    table.sort(list, function(a, b)
        if a.name == b.name then return a.uuid < b.uuid end
        return a.name < b.name
    end)

    local seen = {}
    for _, e in ipairs(list) do
        seen[e.name] = (seen[e.name] or 0) + 1
        e.display = string.format("%s #%d", e.name, seen[e.name])
    end

    state.pets = list

    local function findByUUID(u)
        if not u then return nil end
        for _, e in ipairs(list) do
            if e.uuid == u then return e end
        end
        return nil
    end

    state.petA = findByUUID(oldA) or list[1]
    state.petB = findByUUID(oldB) or list[2]

    if oldFeed then
        state.feedTargetIndex=-1
        for i,e in ipairs(list) do if e.uuid==oldFeed then state.feedTargetIndex=i; break end end
    elseif oldFeedIndex<0 then state.feedTargetIndex=-1 end
    for uuid in pairs(state.petReady) do
        if not map.byUUID[uuid] then state.petReady[uuid]=nil end
    end
    replaceLockedPairs(nil)

    local names = uniquePetNames()
    if #names > 0 then
        if not state.nameA or not table.find(names, state.nameA) then
            state.nameA = names[1]
        end
        if not state.nameB or not table.find(names, state.nameB) then
            state.nameB = names[math.min(2, #names)]
        end
    else
        state.nameA, state.nameB = nil, nil
    end
end

rebuildPetsFromMap()

----------------------------------------------------------------
-- 锁定配对生成
----------------------------------------------------------------

local function pairSignature(pairs_)
    local keys={}
    for _,pair in ipairs(pairs_ or {}) do
        local a,b=pair.a,pair.b
        if a>b then a,b=b,a end
        table.insert(keys,a.."|"..b)
    end
    table.sort(keys)
    return table.concat(keys,";")
end

local function generateLockedPairs(forceDifferent)
    local previous=pairSignature(state.lockedPairs)
    local names = uniquePetNames()
    if #names == 0 then
        replaceLockedPairs(nil)
        return 0, "无宠物名称"
    end

    local na = state.nameA or names[1]
    local nb = state.nameB or names[math.min(2, #names)]
    state.nameA, state.nameB = na, nb

    local listA, listB = {}, {}
    for _, e in ipairs(state.pets) do
        if e.name == na then table.insert(listA, e.uuid) end
        if e.name == nb then table.insert(listB, e.uuid) end
    end

    for i = #listA, 2, -1 do
        local j = math.random(1, i)
        listA[i], listA[j] = listA[j], listA[i]
    end
    for i = #listB, 2, -1 do
        local j = math.random(1, i)
        listB[i], listB[j] = listB[j], listB[i]
    end

    local pairs_ = {}
    if na == nb then
        for i = 1, #listA - 1, 2 do
            table.insert(pairs_, { a = listA[i], b = listA[i + 1] })
        end
    else
        local n = math.min(#listA, #listB)
        for i = 1, n do
            table.insert(pairs_, { a = listA[i], b = listB[i] })
        end
    end

    if forceDifferent and #pairs_>0 and pairSignature(pairs_)==previous then
        if #pairs_>=2 then
            pairs_[1].b,pairs_[2].b=pairs_[2].b,pairs_[1].b
        else
            local pair=pairs_[1]
            local changed=false
            for _,uuid in ipairs(listB) do
                if uuid~=pair.a and uuid~=pair.b then pair.b=uuid; changed=true; break end
            end
            if not changed then
                for _,uuid in ipairs(listA) do
                    if uuid~=pair.a and uuid~=pair.b then pair.a=uuid; break end
                end
            end
        end
    end
    local unchanged=#pairs_>0 and previous~="" and pairSignature(pairs_)==previous
    replaceLockedPairs(pairs_)
    local msg=string.format("%s x %s 锁定 %d 组 (#%d)",na,nb,#pairs_,state.lockVersion or 0)
    if forceDifferent and unchanged then msg=msg.."；仅一种可行组合，UUID不变" end
    recordEvent("配对",msg)
    return #pairs_,msg
end

----------------------------------------------------------------
-- 扫描围栏
----------------------------------------------------------------

-- DIRECT_SOURCE_BEGIN
-- 只绑定报告中确认的三个直接容器；不读取游戏GUI、不发送扫描请求。
local function newDirectPetSource(options)
    local self: RuntimeState={ready=false,closed=false,revision=0,timer=nil,flushing=false,
        snapshot={byUUID={},byName={}},cooldowns={},bindings={},globalConnections={},signature=nil,
        status="等待同步容器"}
    local ownerId=options.player.UserId
    local invalidate,flush
    local function disconnect(list)
        for _,connection in ipairs(list) do connection:Disconnect() end
        table.clear(list)
    end
    local function stamp(value)
        local n=tonumber(value)
        if not n or n~=n or n==math.huge or n<0 then return 0 end
        return n>0 and math.ceil(n)+3 or 0
    end
    local function sameOwner(value) return tonumber(value)==ownerId end
    local function roots()
        return options.player:FindFirstChild("Inventory"),
            options.workspace:FindFirstChild("PlacedPets"),options.workspace:FindFirstChild("Pens")
    end
    local function inspect(uuid,inventory,placed,pens)
        if not inventory or not placed or not pens then return nil,"等待数据容器" end
        if not isUUID(uuid) then return nil,"不是宠物UUID" end
        local inv=inventory:FindFirstChild(uuid)
        if not inv or not inv:IsA("Configuration") then return nil,"不在本玩家背包" end
        if inv:GetAttribute("Placed")~=true then return nil,"尚未放置" end
        local name=inv:GetAttribute("PetName")
        if type(name)~="string" or name=="" then return nil,"缺少PetName" end
        local object=placed:FindFirstChild(uuid)
        if not object or not object:IsA("Configuration") then return nil,"放置数据尚未同步" end
        if not sameOwner(object:GetAttribute("OwnerId")) then return nil,"放置归属不符" end
        if object:GetAttribute("PetName")~=name then return nil,"宠物名称尚未同步" end
        local penName=object:GetAttribute("Pen")
        local pen=type(penName)=="string" and pens:FindFirstChild(penName)
        if not pen or not pen:IsA("Model") or not sameOwner(pen:GetAttribute("OwnerId")) then
            return nil,"围栏归属尚未确认"
        end
        return {uuid=uuid,name=name,pen=penName},nil,
            math.max(stamp(inv:GetAttribute("BreedReady")),stamp(object:GetAttribute("BreedReady")))
    end
    local function updateCooldown(uuid)
        local entry=self.snapshot.byUUID[uuid]
        if not entry then return end
        local inventory,placed,pens=roots()
        local current,_,ready=inspect(uuid,inventory,placed,pens)
        if current then self.cooldowns[uuid]=ready else invalidate() end
    end
    local function unbindRecord(binding: SourceBinding,obj: Instance)
        local list=binding.records[obj]
        if list then disconnect(list); binding.records[obj]=nil end
    end
    local function bindRecord(binding: SourceBinding,obj: Instance)
        if self.closed or binding.records[obj] or obj.Parent~=binding.root then return end
        local kind: string=binding.kind
        if kind=="pens" then
            if not obj:IsA("Model") then return end
        elseif not obj:IsA("Configuration") then return end
        local rememberedName=obj.Name
        local list={}
        binding.records[obj]=list
        local onAttribute
        if kind=="pens"then
            onAttribute=function(attribute)
                if not self.closed and attribute=="OwnerId"then invalidate()end
            end
        elseif kind=="inventory"then
            onAttribute=function(attribute)
                if self.closed then return end
                if attribute=="BreedReady"then updateCooldown(obj.Name)
                elseif attribute=="Placed"or attribute=="PetName"then invalidate()end
            end
        else
            onAttribute=function(attribute)
                if self.closed then return end
                if attribute=="BreedReady"then updateCooldown(obj.Name)
                elseif attribute=="OwnerId"or attribute=="Pen"or attribute=="PetName"then invalidate()end
            end
        end
        table.insert(list,obj.AttributeChanged:Connect(onAttribute))
        table.insert(list,obj:GetPropertyChangedSignal("Name"):Connect(function()
            if obj.Name~=rememberedName then rememberedName=obj.Name; invalidate() end
        end))
    end
    local function dropBinding(binding: SourceBinding)
        disconnect(binding.connections)
        for obj in pairs(binding.records) do unbindRecord(binding,obj) end
    end
    local function syncBinding(kind: string,root: Instance?)
        if self.closed then return end
        local old=self.bindings[kind]
        if old and old.root==root then return end
        if old then dropBinding(old); self.bindings[kind]=nil end
        if not root then return end
        local binding: SourceBinding={kind=kind,root=root,connections={},records={}}
        self.bindings[kind]=binding
        table.insert(binding.connections,root.ChildAdded:Connect(function(obj)
            bindRecord(binding,obj); invalidate()
        end))
        table.insert(binding.connections,root.ChildRemoved:Connect(function(obj)
            unbindRecord(binding,obj); invalidate()
        end))
        local slice=os.clock()
        for i,obj in ipairs(root:GetChildren()) do
            if self.closed then return end
            bindRecord(binding,obj)
            if i%48==0 or os.clock()-slice>=.002 then task.wait(); slice=os.clock() end
        end
    end
    flush=function()
        if self.closed or self.flushing then return end
        self.flushing=true
        local revision=self.revision
        local ok,err=pcall(function()
            local inventory,placed,pens=roots()
            syncBinding("inventory",inventory)
            syncBinding("placed",placed)
            syncBinding("pens",pens)
            if self.closed then return end
            local map={byUUID={},byName={}}
            local cooldowns={}
            local ids={}
            local skipped={}
            local ownedPens={}
            if pens then
                for _,pen in ipairs(pens:GetChildren()) do
                    if pen:IsA("Model") and sameOwner(pen:GetAttribute("OwnerId")) then
                        table.insert(ownedPens,pen.Name)
                    end
                end
            end
            if inventory and placed and pens then
                local slice=os.clock()
                for i,obj in ipairs(inventory:GetChildren()) do
                    if self.closed then return end
                    if obj:IsA("Configuration") and isUUID(obj.Name) then
                        local entry,why,ready=inspect(obj.Name,inventory,placed,pens)
                        if entry then
                            map.byUUID[entry.uuid]=entry
                            map.byName[entry.name]=map.byName[entry.name] or {}
                            table.insert(map.byName[entry.name],entry.uuid)
                            cooldowns[entry.uuid]=ready
                            table.insert(ids,entry.uuid)
                        else
                            skipped[why]=(skipped[why] or 0)+1
                        end
                    end
                    if i%48==0 or os.clock()-slice>=.002 then task.wait(); slice=os.clock() end
                end
            end
            if self.closed or self.revision~=revision then return end
            table.sort(ids); table.sort(ownedPens)
            local signatureParts={}
            for _,uuid in ipairs(ids) do
                local e=map.byUUID[uuid]
                table.insert(signatureParts,uuid.."\0"..e.name.."\0"..e.pen)
            end
            local ready=inventory~=nil and placed~=nil and pens~=nil
            local status
            if not ready then status="等待 Inventory / PlacedPets / Pens 同步"
            elseif #ownedPens==0 then status="未确认本玩家围栏，暂不使用任何宠物UUID"
            else status=string.format("本玩家围栏 %s；可用宠物 %d 只",table.concat(ownedPens,","),#ids) end
            self.ready=ready
            self.status=status
            self.snapshot=map
            self.cooldowns=cooldowns
            self.skipped=skipped
            self.ownedPens=ownedPens
            local signature=tostring(ready).."|"..table.concat(signatureParts,"\n")
            local changed=self.signature~=signature
            self.signature=signature
            options.publish(map,status,changed,ready)
        end)
        self.flushing=false
        if self.closed then return end
        if not ok then
            self.ready=false
            self.status="数据读取异常: "..tostring(err)
            if options.onError then options.onError(self.status) end
        end
        if self.revision~=revision then invalidate() end
    end
    invalidate=function()
        if self.closed then return end
        self.revision+=1
        self.ready=false
        if self.timer or self.flushing then return end
        self.timer=task.delay(.2,function()
            self.timer=nil
            flush()
        end)
    end
    function self:refresh() invalidate() end
    function self:validate(uuid)
        if self.closed or not self.ready then return false,"围栏数据正在同步" end
        local inventory,placed,pens=roots()
        local entry,why=inspect(uuid,inventory,placed,pens)
        return entry~=nil,why
    end
    function self:getReadyAt(uuid) return self.cooldowns[uuid] or 0 end
    function self:getDiagnostics()
        local lines={self.status,"数据源: LocalPlayer.Inventory + Workspace.PlacedPets + Workspace.Pens"}
        local keys={}
        for why in pairs(self.skipped or {}) do table.insert(keys,why) end
        table.sort(keys)
        for _,why in ipairs(keys) do table.insert(lines,why..": "..self.skipped[why]) end
        local n=#self.globalConnections
        for _,binding in pairs(self.bindings) do
            n+=#binding.connections
            for _,list in pairs(binding.records) do n+=#list end
        end
        table.insert(lines,"当前数据监听连接: "..n)
        return table.concat(lines,"\n")
    end
    function self:destroy()
        if self.closed then return end
        self.closed=true; self.ready=false
        if self.timer then pcall(task.cancel,self.timer); self.timer=nil end
        disconnect(self.globalConnections)
        for kind,binding in pairs(self.bindings) do dropBinding(binding); self.bindings[kind]=nil end
        self.snapshot={byUUID={},byName={}}
        table.clear(self.cooldowns)
    end
    table.insert(self.globalConnections,options.player.ChildAdded:Connect(function(obj)
        if obj.Name=="Inventory" then invalidate() end
    end))
    table.insert(self.globalConnections,options.player.ChildRemoved:Connect(function(obj)
        if obj.Name=="Inventory" then invalidate() end
    end))
    table.insert(self.globalConnections,options.workspace.ChildAdded:Connect(function(obj)
        if obj.Name=="PlacedPets" or obj.Name=="Pens" then invalidate() end
    end))
    table.insert(self.globalConnections,options.workspace.ChildRemoved:Connect(function(obj)
        if obj.Name=="PlacedPets" or obj.Name=="Pens" then invalidate() end
    end))
    invalidate()
    return self
end
-- DIRECT_SOURCE_END

local inputBackend = nil
local inputBackendName = nil
local function getInputBackend()
    if inputBackend then return inputBackend, inputBackendName end
    local ok, value = pcall(function() return UserInputService:CreateVirtualInput() end)
    if ok and value then
        inputBackend, inputBackendName = value, "VirtualInput"
        return inputBackend, inputBackendName
    end
    -- 此服务非普通 LocalScript 接口；只有运行环境允许时才使用。
    ok, value = pcall(function()
        local service = game:GetService("VirtualInputManager")
        assert(type(service.SendKeyEvent) == "function", "不支持 SendKeyEvent")
        return service
    end)
    if ok then
        inputBackend, inputBackendName = value, "VirtualInputManager"
        return inputBackend, inputBackendName
    end
    return nil, "当前环境不支持输入模拟"
end

----------------------------------------------------------------
-- UI 基础
----------------------------------------------------------------

screenGui = Instance.new("ScreenGui")
screenGui.Name = "Automation3x3Panel"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui
if Mobile.enabled then
    pcall(function()screenGui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
    Mobile.host=Instance.new("Frame")
    Mobile.host.Name="TouchSafeArea";Mobile.host.Size=UDim2.fromScale(1,1)
    Mobile.host.BackgroundTransparency=1;Mobile.host.Parent=screenGui
end

local root = Instance.new("Frame")
root.Size = UDim2.new(0, 430, 0, 395)
root.Position = UDim2.new(0, 280, 0.5, -197)
root.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
root.BorderSizePixel = 0
root.Active = true
root.ClipsDescendants = false
root.Parent = Mobile.host or screenGui

local rootCorner = Instance.new("UICorner")
rootCorner.CornerRadius = UDim.new(0, 8)
rootCorner.Parent = root

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 28)
titleBar.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
titleBar.BorderSizePixel = 0
titleBar.Active = true
titleBar.Parent = root

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -150, 1, 0)
titleLabel.Position = UDim2.new(0, 10, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Automation 3x3 · v3.2"
titleLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

local uptimeTitle = Instance.new("TextLabel")
uptimeTitle.Size = UDim2.new(0, 85, 1, 0)
uptimeTitle.Position = UDim2.new(1, -115, 0, 0)
uptimeTitle.BackgroundTransparency = 1
uptimeTitle.Text = "运行 00:00"
uptimeTitle.TextColor3 = Color3.fromRGB(160, 200, 170)
uptimeTitle.Font = Enum.Font.Gotham
uptimeTitle.TextSize = 11
uptimeTitle.TextXAlignment = Enum.TextXAlignment.Right
uptimeTitle.Parent = titleBar

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 24, 0, 20)
minimizeBtn.Position = UDim2.new(1, -52, 0.5, -10)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 68)
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Text = "–"
minimizeBtn.TextColor3 = Color3.fromRGB(230, 230, 230)
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 14
minimizeBtn.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 20)
closeBtn.Position = UDim2.new(1, -26, 0.5, -10)
closeBtn.BackgroundColor3 = Color3.fromRGB(160, 50, 50)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = titleBar

local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -28)
body.Position = UDim2.new(0, 0, 0, 28)
body.BackgroundTransparency = 1
body.ClipsDescendants = false
body.Parent = root

local leftPane = Instance.new("Frame")
leftPane.Size = UDim2.new(1 / 3, -6, 1, -8)
leftPane.Position = UDim2.new(0, 6, 0, 4)
leftPane.BackgroundColor3 = Color3.fromRGB(36, 36, 42)
leftPane.BorderSizePixel = 0
leftPane.Parent = body

local leftCorner = Instance.new("UICorner")
leftCorner.CornerRadius = UDim.new(0, 6)
leftCorner.Parent = leftPane

local breedTabBtn = Instance.new("TextButton")
breedTabBtn.Size = UDim2.new(1, -10, 0, 34)
breedTabBtn.Position = UDim2.new(0, 5, 0, 8)
breedTabBtn.Text = "繁殖"
breedTabBtn.Font = Enum.Font.GothamBold
breedTabBtn.TextSize = 13
breedTabBtn.AutoButtonColor = false
breedTabBtn.Parent = leftPane

local feedTabBtn = Instance.new("TextButton")
feedTabBtn.Size = UDim2.new(1, -10, 0, 34)
feedTabBtn.Position = UDim2.new(0, 5, 0, 48)
feedTabBtn.Text = "喂食"
feedTabBtn.Font = Enum.Font.GothamBold
feedTabBtn.TextSize = 13
feedTabBtn.AutoButtonColor = false
feedTabBtn.Parent = leftPane

local aboutTabBtn = Instance.new("TextButton")
aboutTabBtn.Size = UDim2.new(1, -10, 0, 34)
aboutTabBtn.Position = UDim2.new(0, 5, 0, 88)
aboutTabBtn.Text = "关于"
aboutTabBtn.Font = Enum.Font.GothamBold
aboutTabBtn.TextSize = 13
aboutTabBtn.AutoButtonColor = false
aboutTabBtn.Parent = leftPane

local rightPane = Instance.new("Frame")
rightPane.Size = UDim2.new(2 / 3, -6, 1, -8)
rightPane.Position = UDim2.new(1 / 3, 0, 0, 4)
rightPane.BackgroundColor3 = Color3.fromRGB(33, 33, 38)
rightPane.BorderSizePixel = 0
rightPane.ClipsDescendants = false
rightPane.Parent = body

local rightCorner = Instance.new("UICorner")
rightCorner.CornerRadius = UDim.new(0, 6)
rightCorner.Parent = rightPane

local function makeLabel(parent, text, pos, size)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(210, 210, 215)
    l.Font = Enum.Font.Gotham
    l.TextSize = 11
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Position = pos
    l.Size = size
    l.Parent = parent
    return l
end

local function makeBtn(parent, text, pos, size, color)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = color or Color3.fromRGB(65, 65, 75)
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Color3.fromRGB(240, 240, 240)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.AutoButtonColor = false
    b.Position = pos
    b.Size = size
    b.Parent = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = b
    return b
end

----------------------------------------------------------------
-- 下拉菜单
----------------------------------------------------------------

-- DROPDOWN_BEGIN
local openDropdownList=nil
local dropdownConnections={}
local function closeDropdown()
    for _,conn in ipairs(dropdownConnections) do conn:Disconnect() end
    table.clear(dropdownConnections)
    if openDropdownList then openDropdownList:Destroy(); openDropdownList=nil end
end
local function showDropdown(anchor,items,renderText,onSelect,maxHeight)
    closeDropdown()
    if not items or #items==0 then return end
    local rowHeight=Mobile.enabled and 44 or 22
    local height=math.min(#items*rowHeight+4,maxHeight or (Mobile.enabled and 264 or 160))
    local bounds
    if Mobile.enabled then
        local p,size=anchor.AbsolutePosition,anchor.AbsoluteSize
        local origin,view=Mobile.host.AbsolutePosition,Mobile.host.AbsoluteSize
        bounds={Mobile.dropdownBounds(p.X-origin.X,p.Y-origin.Y,size.X,size.Y,view.X,view.Y,#items,maxHeight)}
        height=bounds[4]
        if height<24 then return end
    end
    local list=Instance.new("ScrollingFrame")
    list.Name="DropdownList"
    list.Parent=Mobile.enabled and Mobile.host or anchor.Parent
    list.Size=UDim2.new(0,math.max(170,anchor.Size.X.Offset),0,height)
    list.Position=UDim2.new(anchor.Position.X.Scale,anchor.Position.X.Offset,
        anchor.Position.Y.Scale,anchor.Position.Y.Offset+anchor.Size.Y.Offset+2)
    if bounds then
        list.Size=UDim2.fromOffset(bounds[3],height)
        list.Position=UDim2.fromOffset(bounds[1],bounds[2])
    end
    list.BackgroundColor3=Color3.fromRGB(38,38,45)
    list.BorderSizePixel=0; list.ZIndex=100; list.ScrollBarThickness=Mobile.enabled and 8 or 4
    list.CanvasSize=UDim2.new(0,0,0,#items*rowHeight+4)
    list.Active=true; list.ClipsDescendants=true
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,5); corner.Parent=list
    local rows={}
    for _=1,math.min(#items,math.ceil(height/rowHeight)+2) do
        local row={index=0,button=Instance.new("TextButton")}
        local opt=row.button
        opt.Size=UDim2.new(1,-6,0,rowHeight-2)
        opt.BackgroundColor3=Color3.fromRGB(52,52,62)
        opt.BorderSizePixel=0; opt.TextColor3=Color3.fromRGB(230,230,235)
        opt.Font=Enum.Font.Gotham; opt.TextSize=Mobile.enabled and 14 or 11
        opt.TextXAlignment=Enum.TextXAlignment.Left; opt.ZIndex=101
        opt.Parent=list
        table.insert(rows,row)
        if Mobile.enabled then
            table.insert(dropdownConnections,opt.InputBegan:Connect(function(input)
                if input.UserInputType==Enum.UserInputType.Touch then
                    row.pressIndex=row.index;row.pressPosition=input.Position
                end
            end))
        end
        table.insert(dropdownConnections,opt.Activated:Connect(function(input)
            if input and input.UserInputType==Enum.UserInputType.Touch then
                if row.pressIndex~=row.index or not row.pressPosition then return end
                local delta=input.Position-row.pressPosition
                if delta.Magnitude>12 then return end
            end
            if isStopped() then return end
            local selected=items[row.index]
            if not selected then return end
            closeDropdown()
            onSelect(selected)
        end))
    end
    local function render()
        local first=math.floor(list.CanvasPosition.Y/rowHeight)+1
        for offset,row in ipairs(rows) do
            local index=first+offset-1
            row.index=index
            row.button.Visible=index<=#items
            if index<=#items then
                row.button.Position=UDim2.new(0,3,0,(index-1)*rowHeight+2)
                row.button.Text=renderText(items[index])
            end
        end
    end
    table.insert(dropdownConnections,list:GetPropertyChangedSignal("CanvasPosition"):Connect(render))
    openDropdownList=list
    render()
end
-- DROPDOWN_END

track(UserInputService.InputBegan:Connect(function(input, gp)
    if gp or not openDropdownList then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end

    local pos = input.Position
    local ok, objs = pcall(function()
        return playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y)
    end)
    if not ok or not objs then
        closeDropdown()
        return
    end
    for _, o in ipairs(objs) do
        if o == openDropdownList or o:IsDescendantOf(openDropdownList) then
            return
        end
    end
    closeDropdown()
end))

----------------------------------------------------------------
-- 页 1：繁殖
----------------------------------------------------------------

local breedPage = Instance.new("Frame")
breedPage.Size = UDim2.new(1, -10, 1, -8)
breedPage.Position = UDim2.new(0, 5, 0, 4)
breedPage.BackgroundTransparency = 1
breedPage.ClipsDescendants = false
breedPage.Parent = rightPane

local petABtn = makeBtn(breedPage, "PET:A: 未选择 ▼", UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(55, 95, 65))
local petBBtn = makeBtn(breedPage, "PET:B: 未选择 ▼", UDim2.new(0.5, 2, 0, 0), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(55, 95, 65))

local manualModeBtn = makeBtn(breedPage, "指定A+B", UDim2.new(0, 0, 0, 28), UDim2.new(0.25, -3, 0, 22), Color3.fromRGB(70, 70, 85))
local randomModeBtn = makeBtn(breedPage, "随机", UDim2.new(0.25, 0, 0, 28), UDim2.new(0.25, -3, 0, 22), Color3.fromRGB(70, 80, 105))
local sameNameModeBtn = makeBtn(breedPage, "同名", UDim2.new(0.5, 3, 0, 28), UDim2.new(0.25, -3, 0, 22), Color3.fromRGB(75, 90, 70))
local groupModeBtn = makeBtn(breedPage, "A名+B名", UDim2.new(0.75, 6, 0, 28), UDim2.new(0.25, -3, 0, 22), Color3.fromRGB(105, 80, 60))

local groupABtn = makeBtn(breedPage, "名A: - ▼", UDim2.new(0, 0, 0, 54), UDim2.new(0.5, -2, 0, 22), Color3.fromRGB(75, 60, 95))
local groupBBtn = makeBtn(breedPage, "名B: - ▼", UDim2.new(0.5, 2, 0, 54), UDim2.new(0.5, -2, 0, 22), Color3.fromRGB(75, 60, 95))

local relockBtn = makeBtn(breedPage, "重置锁定配对", UDim2.new(0, 0, 0, 80), UDim2.new(0.5, -2, 0, 22), Color3.fromRGB(85, 70, 50))
local scan10Btn = makeBtn(breedPage, "刷新围栏数据", UDim2.new(0.5, 2, 0, 80), UDim2.new(0.5, -2, 0, 22), Color3.fromRGB(95, 80, 45))

local lockInfoLabel = makeLabel(breedPage, "锁定配对: 无 (切到 A名+B名 后生成)", UDim2.new(0, 0, 0, 105), UDim2.new(1, 0, 0, 15))

local breedStatus = makeLabel(breedPage, "繁殖: 关", UDim2.new(0, 0, 0, 123), UDim2.new(1, 0, 0, 16))
local breedBtn = makeBtn(breedPage, "繁殖循环: 关", UDim2.new(0, 0, 0, 141), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(60, 150, 85))
local breedPauseBtn = makeBtn(breedPage, "暂停", UDim2.new(0.5, 2, 0, 141), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(65, 65, 75))

local sellStatus = makeLabel(breedPage, "出售: 关", UDim2.new(0, 0, 0, 170), UDim2.new(1, 0, 0, 16))
local sellBtn = makeBtn(breedPage, "出售循环: 关", UDim2.new(0, 0, 0, 188), UDim2.new(1, 0, 0, 24), Color3.fromRGB(60, 105, 175))

local amountLabel = makeLabel(breedPage, "数量:", UDim2.new(0, 0, 0, 218), UDim2.new(0, 40, 0, 22))
local amountBox = Instance.new("TextBox")
amountBox.Size = UDim2.new(1, -44, 0, 22)
amountBox.Position = UDim2.new(0, 42, 0, 218)
amountBox.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
amountBox.BorderSizePixel = 0
amountBox.Text = tostring(DEFAULT_SELL_AMOUNT)
amountBox.TextColor3 = Color3.fromRGB(245, 245, 245)
amountBox.Font = Enum.Font.Gotham
amountBox.TextSize = 12
amountBox.ClearTextOnFocus = false
amountBox.Parent = breedPage
local amtCorner = Instance.new("UICorner")
amtCorner.CornerRadius = UDim.new(0, 5)
amtCorner.Parent = amountBox

local intervalLabel = makeLabel(breedPage, "间隔秒:", UDim2.new(0, 0, 0, 248), UDim2.new(0, 50, 0, 22))
local intervalBox = amountBox:Clone()
intervalBox.Name = "SellIntervalSeconds"
intervalBox.Size = UDim2.new(0.5, -42, 0, 22)
intervalBox.Position = UDim2.new(0, 52, 0, 248)
intervalBox.Text = tostring(state.sellInterval)
intervalBox.Parent = breedPage
local intervalHint = makeLabel(breedPage, "", UDim2.new(0.5, 14, 0, 248), UDim2.new(0.5, -14, 0, 22))

local function parsePositiveInteger(text, maximum)
    local n = tonumber(text)
    if not n or n ~= n or n == math.huge or n < 1 or n > maximum or n % 1 ~= 0 then
        return nil
    end
    return n
end
local function formatInterval(seconds)
    if seconds < 60 then return "" end
    local minutes, remainder = math.floor(seconds / 60), seconds % 60
    return remainder == 0 and ("= " .. minutes .. " 分钟")
        or string.format("= %d 分 %d 秒", minutes, remainder)
end
intervalHint.Text = formatInterval(state.sellInterval)

----------------------------------------------------------------
-- 页 2：喂食
----------------------------------------------------------------

local feedPage = Instance.new("Frame")
feedPage.Size = UDim2.new(1, -10, 1, -8)
feedPage.Position = UDim2.new(0, 5, 0, 4)
feedPage.BackgroundTransparency = 1
feedPage.ClipsDescendants = false
feedPage.Visible = false
feedPage.Parent = rightPane

local feedTargetBtn = makeBtn(feedPage, "目标: 全部宠物 ▼", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 24), Color3.fromRGB(70, 70, 85))
local feedItemBtn = makeBtn(feedPage, "物品: 请选择 ▼", UDim2.new(0, 0, 0, 28), UDim2.new(1, 0, 0, 24), Color3.fromRGB(80, 75, 105))
local feedStatus = makeLabel(feedPage, "喂食: 就绪", UDim2.new(0, 0, 0, 56), UDim2.new(1, 0, 0, 16))

local grid = Instance.new("Frame")
grid.Size = UDim2.new(1, 0, 0, 102)
grid.Position = UDim2.new(0, 0, 0, 74)
grid.BackgroundTransparency = 1
grid.Parent = feedPage

local itemButtons = {}

local function selectFeedItem(item)
    if state.feedRunning then feedStatus.Text="喂食: 先停止本轮，再更换物品";return end
    state.selectedItem = item
    if feedItemBtn.Parent then
        feedItemBtn.Text = "物品: " .. item.label .. " ▼"
    end
    for j, b in ipairs(itemButtons) do
        b.BackgroundColor3 = (FEED_ITEMS[j] == item)
            and Color3.fromRGB(100, 130, 90)
            or Color3.fromRGB(55, 55, 65)
    end
    if feedStatus.Parent then
        feedStatus.Text = "喂食: 已选 " .. item.label
    end
end

for i, item in ipairs(FEED_ITEMS) do
    local col = (i - 1) % 3
    local row = math.floor((i - 1) / 3)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1 / 3, -4, 0, 30)
    b.Position = UDim2.new(col / 3, 2, 0, row * 34)
    b.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    b.BorderSizePixel = 0
    b.Text = item.label
    b.TextColor3 = Color3.fromRGB(235, 235, 235)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.AutoButtonColor = false
    b.Parent = grid
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = b
    itemButtons[i] = b

    track(b.Activated:Connect(function()
        if isStopped() then return end
        selectFeedItem(item)
    end))
end

local quantityLabel=makeLabel(feedPage,"每只数量:",UDim2.fromOffset(0,182),UDim2.fromOffset(84,32))
local feedQuantityBox=amountBox:Clone();feedQuantityBox.Name="FeedQuantity";feedQuantityBox.Text="1"
feedQuantityBox.Position=UDim2.fromOffset(90,182);feedQuantityBox.Size=UDim2.new(1,-90,0,32);feedQuantityBox.Parent=feedPage
local runFeedBtn = makeBtn(feedPage, "执行喂养", UDim2.new(0, 0, 0, 226), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(145, 85, 155))
local stopFeedBtn = makeBtn(feedPage, "停止", UDim2.new(0.5, 2, 0, 226), UDim2.new(0.5, -2, 0, 24), Color3.fromRGB(95, 95, 105))

----------------------------------------------------------------
-- 页 3：关于
----------------------------------------------------------------

local aboutPage = Instance.new("Frame")
aboutPage.Size = UDim2.new(1, -10, 1, -8)
aboutPage.Position = UDim2.new(0, 5, 0, 4)
aboutPage.BackgroundTransparency = 1
aboutPage.Visible = false
aboutPage.Parent = rightPane

local uptimeBig = makeLabel(aboutPage, "运行时间: 0小时 0分钟", UDim2.new(0, 0, 0, 10), UDim2.new(1, 0, 0, 20))
local petCountLabel = makeLabel(aboutPage, "已映射宠物: 0", UDim2.new(0, 0, 0, 34), UDim2.new(1, 0, 0, 18))
local coolingLabel = makeLabel(aboutPage, "冷却中宠物: 0", UDim2.new(0, 0, 0, 56), UDim2.new(1, 0, 0, 18))
local scanBtnAbout = makeBtn(aboutPage, "刷新本玩家围栏数据", UDim2.new(0, 0, 0, 82), UDim2.new(1, 0, 0, 26), Color3.fromRGB(70, 105, 80))
local clearCdBtn = makeBtn(aboutPage, "清空本地冷却", UDim2.new(0, 0, 0, 112), UDim2.new(1, 0, 0, 24), Color3.fromRGB(100, 70, 70))
local scanResultLabel = makeLabel(aboutPage, "数据源: 等待同步", UDim2.new(0, 0, 0, 142), UDim2.new(1, 0, 0, 34))
local infoLabel = makeLabel(aboutPage, "直接同步本玩家围栏；无需打开 Manage Pets。\n严重错误显示在执行器；AFK 效果待实测。", UDim2.new(0, 0, 0, 178), UDim2.new(1, -4, 0, 32))
infoLabel.TextWrapped = true
infoLabel.TextColor3 = Color3.fromRGB(160, 160, 170)

-- 第三个标签页（关于）底部：AFK。脚本启动完成后自动开启并试发一次。
local afkBtn = makeBtn(aboutPage, "AFK: 关", UDim2.new(0, 0, 0, 214), UDim2.new(0.5, -2, 0, 24))
local afkModeBtn = makeBtn(aboutPage, "方式: "..state.afkMode, UDim2.new(0.5, 2, 0, 214), UDim2.new(0.5, -2, 0, 24))
local afkStatus = makeLabel(aboutPage, "AFK: 未启用", UDim2.new(0, 0, 0, 242), UDim2.new(1, 0, 0, 34))
afkStatus.TextWrapped = true
local reviewSellBtn = makeBtn(aboutPage, "核对库存后解除出售保护", UDim2.new(0, 0, 0, 280), UDim2.new(1, 0, 0, 24))

local detailsBtn=makeBtn(aboutPage,"查看当前状态",UDim2.new(0,0,0,310),UDim2.new(1,0,0,24))
local detailsPanel=Instance.new("Frame")
detailsPanel.Size=UDim2.new(0,430,0,300)
detailsPanel.Position=UDim2.new(.5,-215,.5,-150)
detailsPanel.BackgroundColor3=Color3.fromRGB(25,28,34)
detailsPanel.Visible=false; detailsPanel.ZIndex=200; detailsPanel.Parent=Mobile.host or screenGui
local detailScroll=Instance.new("ScrollingFrame")
detailScroll.Position=UDim2.fromOffset(8,8); detailScroll.Size=UDim2.new(1,-16,1,-48)
detailScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
 detailScroll.CanvasSize=UDim2.new(); detailScroll.ScrollBarThickness=4
 detailScroll.ZIndex=201; detailScroll.Parent=detailsPanel
local detailText=Instance.new("TextBox")
detailText.Size=UDim2.new(1,-8,0,0); detailText.AutomaticSize=Enum.AutomaticSize.Y
 detailText.MultiLine=true; detailText.TextEditable=false; detailText.ClearTextOnFocus=false
 detailText.TextWrapped=true; detailText.BackgroundTransparency=1
 detailText.TextColor3=Color3.fromRGB(230,230,235); detailText.TextSize=12
 detailText.Font=Enum.Font.Code; detailText.TextXAlignment=Enum.TextXAlignment.Left
 detailText.TextYAlignment=Enum.TextYAlignment.Top; detailText.ZIndex=202
 detailText.Text=""; detailText.Parent=detailScroll
local copyDetails=makeBtn(detailsPanel,"复制",UDim2.new(0,8,1,-32),UDim2.new(.5,-12,0,24))
local closeDetails=makeBtn(detailsPanel,"关闭",UDim2.new(.5,4,1,-32),UDim2.new(.5,-12,0,24))
copyDetails.ZIndex=202; closeDetails.ZIndex=202
track(detailsBtn.Activated:Connect(function()
    detailText.Text=eventReport(); detailsPanel.Visible=true
end))
track(closeDetails.Activated:Connect(function() detailsPanel.Visible=false; detailText:ReleaseFocus() end))
track(copyDetails.Activated:Connect(function()
    detailText.Text=eventReport()
    if type(setclipboard)=="function" and pcall(setclipboard,detailText.Text) then return end
    if Mobile.enabled then detailText.TextEditable=true end
    detailText:CaptureFocus(); detailText.CursorPosition=#detailText.Text+1; detailText.SelectionStart=1
end))

----------------------------------------------------------------
-- 最小化/缩放
----------------------------------------------------------------

local resizeHandle = Instance.new("TextButton")
resizeHandle.Size = UDim2.new(0, 14, 0, 14)
resizeHandle.Position = UDim2.new(1, -16, 1, -16)
resizeHandle.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
resizeHandle.BorderSizePixel = 0
resizeHandle.Text = "◢"
resizeHandle.TextColor3 = Color3.fromRGB(200, 200, 200)
resizeHandle.Font = Enum.Font.Gotham
resizeHandle.TextSize = 10
resizeHandle.Parent = root

local iconButton = Instance.new("TextButton")
iconButton.Size = UDim2.new(0, 50, 0, 50)
iconButton.Position = UDim2.new(0, 280, 0.5, -25)
iconButton.BackgroundColor3 = Color3.fromRGB(60, 150, 85)
iconButton.BorderSizePixel = 0
iconButton.Text = "3"
iconButton.TextColor3 = Color3.fromRGB(255, 255, 255)
iconButton.Font = Enum.Font.GothamBold
iconButton.TextSize = 20
iconButton.Visible = false
iconButton.Parent = Mobile.host or screenGui
local iconCorner = Instance.new("UICorner")
iconCorner.CornerRadius = UDim.new(1, 0)
iconCorner.Parent = iconButton

-- Legacy mobile-only layout removed: unified responsive UI owns layout.


----------------------------------------------------------------
-- 清理
----------------------------------------------------------------

local cleaning = false
local function cleanup(reason)
    if cleaning then return end
    cleaning = true

    state.destroyed = true
    state.breedCancelled = true
    state.breedPaused = false
    state.breedOn = false
    state.sellCancelled = true
    state.sellOn = false
    state.feedCancelled = true
    state.afkOn = false
    state.afkGeneration += 1
    if state.saleRestore then pcall(state.saleRestore) end

    closeDropdown()
    if petSource then petSource:destroy(); petSource=nil end
    table.clear(recentEvents)

    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(connections)

    if screenGui then pcall(function() screenGui:Destroy() end) end
    if shared.__Automation3x3Cleanup == cleanup then
        shared.__Automation3x3Cleanup = nil
    end
end

shared.__Automation3x3Cleanup = cleanup
track(screenGui.Destroying:Connect(function() cleanup("destroy") end))

----------------------------------------------------------------
-- 拖动/缩放/最小化
----------------------------------------------------------------

-- DRAG_BEGIN
local function makeDraggable(handle,target)
    local dragging,dragStart,startPos,pointer=false,nil,nil,nil
    track(handle.InputBegan:Connect(function(input)
        if not dragging and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
            if target==iconButton then Mobile.draggedIcon=false end
            dragging=true; dragStart=input.Position; startPos=target.Position; pointer=input
        end
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and ((pointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)
            or (input.UserInputType==Enum.UserInputType.Touch and input==pointer)) then
            local d=input.Position-dragStart
            if target==iconButton and d.Magnitude>10 then Mobile.draggedIcon=true end
            local x,y=startPos.X.Offset+d.X,startPos.Y.Offset+d.Y
            if Mobile.enabled then
                local view=Mobile.host.AbsoluteSize
                local size=target.AbsoluteSize
                x,y=Mobile.clampPosition(x,y,size.X,size.Y,view.X,view.Y)
            end
            target.Position=UDim2.new(startPos.X.Scale,x,startPos.Y.Scale,y)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input==pointer then dragging=false; pointer=nil end
    end))
end
local function makeResizable(handle,target)
    local resizing,resizeStart,startSize,pointer=false,nil,nil,nil
    track(handle.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            resizing=true; resizeStart=input.Position; startSize=target.Size; pointer=input
        end
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if resizing and (input.UserInputType==Enum.UserInputType.MouseMovement
            or (input.UserInputType==Enum.UserInputType.Touch and input==pointer)) then
            local d=input.Position-resizeStart
            if Mobile.enabled then return end
            target.Size=UDim2.new(startSize.X.Scale,math.clamp(startSize.X.Offset+d.X,430,680),
                startSize.Y.Scale,math.clamp(startSize.Y.Offset+d.Y,395,560))
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input==pointer or input.UserInputType==Enum.UserInputType.MouseButton1 then resizing=false; pointer=nil end
    end))
end
-- DRAG_END

makeDraggable(titleBar, root)
makeDraggable(iconButton, iconButton)
makeResizable(resizeHandle, root)

local savedSize = root.Size
track(minimizeBtn.Activated:Connect(function()
    if isStopped() then return end
    closeDropdown()
    savedSize = root.Size
    iconButton.Position = root.Position
    root.Visible = false
    iconButton.Visible = true
end))
track(iconButton.Activated:Connect(function()
    if Mobile.draggedIcon then Mobile.draggedIcon=false;return end
    if isStopped() then return end
    root.Position = iconButton.Position
    root.Size = savedSize
    iconButton.Visible = false
    root.Visible = true
    if Mobile.enabled then Mobile.fit() end
end))
track(closeBtn.Activated:Connect(function() cleanup("close") end))

----------------------------------------------------------------
-- 等待工具
----------------------------------------------------------------

local function waitInterruptible(seconds, isCancelled, isPaused, onTick)
    local elapsed = 0
    local lastTick = -1
    while elapsed < seconds do
        if isStopped() then return false end
        if isCancelled and isCancelled() then return false end
        if isPaused and isPaused() then
            task.wait(0.2)
        else
            task.wait(0.2)
            elapsed = elapsed + 0.2
            if onTick then
                local remain = math.floor(seconds - elapsed)
                if remain ~= lastTick then
                    lastTick = remain
                    onTick(remain)
                end
            end
        end
    end
    return true
end

local function waitUntil(t, isCancelled, isPaused)
    while os.time() < t do
        if isStopped() then return false end
        if isCancelled and isCancelled() then return false end
        if isPaused and isPaused() then task.wait(0.2) else task.wait(0.5) end
    end
    return true
end

local function waitTeleportLock(isCancelled)
    while state.teleporting or Bridge.captureRequested or Bridge.owner~=nil or Bridge.fishBusy()or (petSource and not petSource.ready) do
        if isStopped() then return false end
        if isCancelled and isCancelled() then return false end
        task.wait(0.1)
    end
    return true
end

----------------------------------------------------------------
-- 状态刷新
----------------------------------------------------------------

local function sendWebhook(payload)
    if WEBHOOK_URL == "" then return end
    task.spawn(function()
        pcall(function()
            HttpService:PostAsync(WEBHOOK_URL, HttpService:JSONEncode(payload),
                Enum.HttpContentType.ApplicationJson)
        end)
    end)
end

local function notifyUnexpected(req, result)
    sendWebhook({
        content = "⚠️ 繁殖产物异常",
        embeds = {{
            title = "Unexpected Breed Result",
            color = 15158332,
            fields = {
                { name = "A", value = req.a, inline = false },
                { name = "B", value = req.b, inline = false },
                { name = "Result", value = tostring(result and result.Result or "nil"), inline = true },
            },
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        }},
    })
end

local function setBreedStatus(t) if breedStatus.Parent then breedStatus.Text = "繁殖: " .. t end end
local function setSellStatus(t) if sellStatus.Parent then sellStatus.Text = "出售: " .. t end end
local function setFeedStatus(t) if feedStatus.Parent then feedStatus.Text = "喂食: " .. t end end

local function countCooling()
    local now,n=os.time(),0
    for _,pet in ipairs(state.pets) do
        local ready=math.max(state.petReady[pet.uuid] or 0,petSource and petSource:getReadyAt(pet.uuid) or 0)
        if ready>now then n+=1 end
    end
    return n
end

updateButtons = function()
    if isStopped() then return end
    breedBtn.Text = state.breedOn and "繁殖循环: 开" or "繁殖循环: 关"
    breedBtn.BackgroundColor3 = state.breedOn and Color3.fromRGB(160, 60, 60) or Color3.fromRGB(60, 150, 85)
    breedPauseBtn.Text = state.breedPaused and "继续" or "暂停"
    breedPauseBtn.BackgroundColor3 = state.breedPaused and Color3.fromRGB(125, 100, 40) or Color3.fromRGB(65, 65, 75)
    sellBtn.Text = state.sellOn and "自动删鸡蛋：开" or "自动删鸡蛋：关"
    sellBtn.BackgroundColor3 = state.sellOn and Color3.fromRGB(160, 60, 60) or Color3.fromRGB(60, 105, 175)
    stopFeedBtn.Active = state.feedRunning
    stopFeedBtn.BackgroundColor3 = state.feedRunning and Color3.fromRGB(160, 60, 60) or Color3.fromRGB(95, 95, 105)
end

----------------------------------------------------------------
-- 标签页/下拉/模式
----------------------------------------------------------------

local function updateModeButtons()
    manualModeBtn.BackgroundColor3 = state.breedMode == "manual" and Color3.fromRGB(90, 120, 90) or Color3.fromRGB(70, 70, 85)
    randomModeBtn.BackgroundColor3 = state.breedMode == "random" and Color3.fromRGB(80, 105, 150) or Color3.fromRGB(70, 80, 105)
    sameNameModeBtn.BackgroundColor3 = state.breedMode == "sameName" and Color3.fromRGB(95, 120, 85) or Color3.fromRGB(75, 90, 70)
    groupModeBtn.BackgroundColor3 = state.breedMode == "nameGroup" and Color3.fromRGB(140, 100, 60) or Color3.fromRGB(105, 80, 60)
end

local function updatePetLabels()
    petABtn.Text = "PET:A: " .. (state.petA and state.petA.display or "未选择") .. " ▼"
    petBBtn.Text = "PET:B: " .. (state.petB and state.petB.display or "未选择") .. " ▼"
    groupABtn.Text = "名A: " .. (state.nameA or "-") .. " ▼"
    groupBBtn.Text = "名B: " .. (state.nameB or "-") .. " ▼"

    if state.lockedPairs and #state.lockedPairs > 0 then
        lockInfoLabel.Text = string.format("锁定 #%d: %d 组 (%s x %s)",
            state.lockVersion or 0,#state.lockedPairs,tostring(state.nameA),tostring(state.nameB))
    else
        lockInfoLabel.Text = "锁定配对: 无 (切 A名+B名 后生成)"
    end

    local targetLabel = "全部宠物 (" .. #state.pets .. ")"
    if state.feedTargetIndex > 0 and state.pets[state.feedTargetIndex] then
        targetLabel = state.pets[state.feedTargetIndex].display
    elseif state.feedTargetIndex<0 then targetLabel="原目标已离开围栏，请重选" end
    feedTargetBtn.Text = "目标: " .. targetLabel .. " ▼"
    petCountLabel.Text = "已映射宠物: " .. #state.pets
end

local function switchTab(tab)
    state.activeTab = tab
    closeDropdown()
    breedPage.Visible = (tab == "breed")
    feedPage.Visible = (tab == "feed")
    aboutPage.Visible = (tab == "about")

    breedTabBtn.BackgroundColor3 = (tab == "breed") and Color3.fromRGB(60, 150, 85) or Color3.fromRGB(55, 55, 65)
    feedTabBtn.BackgroundColor3 = (tab == "feed") and Color3.fromRGB(145, 85, 155) or Color3.fromRGB(55, 55, 65)
    aboutTabBtn.BackgroundColor3 = (tab == "about") and Color3.fromRGB(70, 95, 135) or Color3.fromRGB(55, 55, 65)
end

track(breedTabBtn.Activated:Connect(function() if not isStopped() then switchTab("breed") end end))
track(feedTabBtn.Activated:Connect(function() if not isStopped() then switchTab("feed") end end))
track(aboutTabBtn.Activated:Connect(function() if not isStopped() then switchTab("about") end end))

local function startManualScan()
    if isStopped() or not petSource then return end
    petSource:refresh()
    scanResultLabel.Text="数据源: 正在刷新本玩家围栏"
end

track(scan10Btn.Activated:Connect(function()
    if isStopped() then return end
    startManualScan()
end))

track(scanBtnAbout.Activated:Connect(function()
    if isStopped() then return end
    startManualScan()
end))

track(petABtn.Activated:Connect(function()
    if isStopped() then return end
    if #state.pets == 0 then setBreedStatus("请刷新围栏数据"); return end
    showDropdown(petABtn, state.pets, function(e) return e.display end, function(e)
        state.petA = e
        updatePetLabels()
    end)
end))

track(petBBtn.Activated:Connect(function()
    if isStopped() then return end
    if #state.pets == 0 then setBreedStatus("请刷新围栏数据"); return end
    showDropdown(petBBtn, state.pets, function(e) return e.display end, function(e)
        state.petB = e
        updatePetLabels()
    end)
end))

track(groupABtn.Activated:Connect(function()
    if isStopped() then return end
    local names = uniquePetNames()
    if #names == 0 then setBreedStatus("无宠物名称，请先扫描围栏"); return end
    showDropdown(groupABtn, names, function(n) return n end, function(n)
        state.nameA = n
        replaceLockedPairs(nil)
        updatePetLabels()
    end)
end))

track(groupBBtn.Activated:Connect(function()
    if isStopped() then return end
    local names = uniquePetNames()
    if #names == 0 then setBreedStatus("无宠物名称，请先扫描围栏"); return end
    showDropdown(groupBBtn, names, function(n) return n end, function(n)
        state.nameB = n
        replaceLockedPairs(nil)
        updatePetLabels()
    end)
end))

track(manualModeBtn.Activated:Connect(function()
    if isStopped() then return end
    setBreedMode("manual")
    updateModeButtons()
    setBreedStatus("指定 A+B 模式")
end))

track(randomModeBtn.Activated:Connect(function()
    if isStopped() then return end
    setBreedMode("random")
    updateModeButtons()
    setBreedStatus("随机配对模式")
end))

track(sameNameModeBtn.Activated:Connect(function()
    if isStopped() then return end
    setBreedMode("sameName")
    updateModeButtons()
    setBreedStatus("同名配对模式")
end))

track(groupModeBtn.Activated:Connect(function()
    if isStopped() then return end
    setBreedMode("nameGroup")
    if not state.lockedPairs then
        local n, msg = generateLockedPairs()
        if n > 0 then
            setBreedStatus("A名+B名 已锁定: " .. msg)
        else
            setBreedStatus("A名+B名: " .. tostring(msg))
        end
    else
        setBreedStatus("A名+B名 使用已锁定顺序")
    end
    updateModeButtons()
    updatePetLabels()
end))

-- RESET_LOCK_BEGIN
local function resetLockedPairs()
    if isStopped() then return end
    if not petSource or not petSource.ready then
        setBreedStatus("围栏数据正在同步，暂不能重置")
        return
    end
    setBreedMode("nameGroup")
    local n,msg=generateLockedPairs(true)
    updateModeButtons()
    if n>0 then
        relockBtn.Text="重置配对 #"..tostring(state.lockVersion)
        setBreedStatus("已重置: "..msg)
    else
        setBreedStatus("无法锁定: "..tostring(msg))
    end
    updatePetLabels()
end
track(relockBtn.Activated:Connect(resetLockedPairs))
-- RESET_LOCK_END

track(feedTargetBtn.Activated:Connect(function()
    if isStopped() then return end
    if state.feedRunning then feedStatus.Text="喂食: 先停止本轮，再更换目标";return end
    if #state.pets == 0 then setFeedStatus("请刷新围栏数据"); return end
    local items = { { idx = 0, label = "全部宠物 (" .. #state.pets .. ")" } }
    for i, e in ipairs(state.pets) do
        table.insert(items, { idx = i, label = e.display })
    end
    showDropdown(feedTargetBtn, items, function(it) return it.label end, function(it)
        state.feedTargetIndex = it.idx
        updatePetLabels()
    end)
end))

track(feedItemBtn.Activated:Connect(function()
    if isStopped() then return end
    showDropdown(feedItemBtn, FEED_ITEMS, function(it) return it.label end, function(it)
        selectFeedItem(it)
    end)
end))

----------------------------------------------------------------
-- 传送出售（带重试、停留、回位确认）
----------------------------------------------------------------

-- 其他动作计数：出售先占锁，再等待已发出的繁殖/喂食调用结束。
local function invokePetAction(remote, ...)
    local args = table.pack(...)
    if not waitTeleportLock(function()
        return (remote==breedRF and state.breedCancelled)or(remote==feedRF and state.feedCancelled)
    end)then error("动作已停止，未发请求",0)end
    if not petSource then error("宠物数据源尚未就绪",0) end
    local count=remote==breedRF and 2 or 1
    for i=1,count do
        local valid,why=petSource:validate(args[i])
        if not valid then error("宠物数据无效: "..tostring(why),0) end
    end
    state.actionCount += 1
    if remote==feedRF and state.feedPending then state.feedPending.startedAt=os.clock()end
    local results = table.pack(pcall(function()
        return remote:InvokeServer(table.unpack(args, 1, args.n))
    end))
    state.actionCount -= 1
    if not results[1] then error(results[2], 0) end
    return table.unpack(results, 2, results.n)
end

local function autoSellOnceImpl(amount, cancelled)
    if state.sellBusy or shared.__AutomationSellPending or shared.__AutomationSellOwner then return false, "已有出售请求处理中" end
    if shared.__AutomationSellReview then return false, "上次结果不确定，请核对库存后解除出售保护" end
    if not parsePositiveInteger(tostring(amount), 1000000000) then return false, "数量须为正整数" end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return false, "角色不存在或已死亡" end
    -- 首次 yield 前取得互斥锁。
    state.sellBusy, state.teleporting = true, true
    local owner = {}
    shared.__AutomationSellOwner = owner
    local savedCFrame, savedWalk = hrp.CFrame, hum.WalkSpeed
    local sold, outcome, returned = false, "未发送出售请求", false
    local function alive()
        return player.Character == char and hrp.Parent ~= nil and hum.Health > 0
    end
    local function stopRequested()
        return isStopped() or not alive() or (cancelled and cancelled())
    end
    local function restoreImmediate()
        if player.Character == char and hrp.Parent then hrp.CFrame = savedCFrame end
        if hum.Parent then hum.WalkSpeed = savedWalk end
    end
    state.saleRestore = restoreImmediate
    local function positionStable(target, radius, stableFor, timeout, honorCancel)
        local deadline, since = os.clock() + timeout, nil
        while os.clock() < deadline do
            if not alive() or (honorCancel and stopRequested()) then return false end
            if (hrp.Position - target).Magnitude <= radius then
                since = since or os.clock()
                if os.clock() - since >= stableFor then return true end
            else
                since = nil
            end
            task.wait(0.1)
        end
        return false
    end
    local ok, err = pcall(function()
        local drainDeadline = os.clock() + 10
        while state.actionCount > 0 do
            if stopRequested() then outcome = "已取消"; return end
            if os.clock() > drainDeadline then outcome = "繁殖/喂食请求未结束，未传送"; return end
            task.wait(0.1)
        end
        if stopRequested() then outcome = "已取消"; return end
        hum.WalkSpeed = 0
        for attempt = 1, SELL_RETRY do
            if stopRequested() then outcome = "已取消"; return end
            if not Bridge.settle(function()return not stopRequested()end)then error("删除传送前停止")end
            hrp.CFrame = CFrame.new(SELL_POS)
            if not Bridge.settle(function()return not stopRequested()end)then error("删除传送后停止")end
            if not positionStable(SELL_POS, 10, SELL_TELEPORT_WAIT, 6, true) then
                outcome = "商人附近位置未稳定或已取消"
                return
            end
            if stopRequested() then outcome = "已取消"; return end
            local ticket = { done = false }
            shared.__AutomationSellPending = ticket
            task.spawn(function()
                local response = table.pack(pcall(function()
                    return sellEggsRF:InvokeServer({ [EGG_ITEM_NAME] = amount })
                end))
                ticket.response, ticket.done = response, true
                if shared.__AutomationSellPending == ticket then
                    shared.__AutomationSellPending = nil
                end
                recordEvent("出售响应", "调用="..tostring(response[1]).."；结果="..tostring(response[2]).."；"..clipped(response[3],160))
            end)
            local deadline = os.clock() + 15
            while not ticket.done and os.clock() < deadline and not isStopped() and alive() do
                task.wait(0.1)
            end
            if not ticket.done then
                -- InvokeServer 超时无法撤回；禁止重发，避免重复出售。
                shared.__AutomationSellReview = true
                outcome = "出售响应未确认，已停止重发；请核对库存"
                return
            end
            local r = ticket.response
            if r[1] and r[2] == true then
                sold = true
                outcome = "服务器确认出售: " .. tostring(r[3] or true)
                return
            end
            if not r[1] or r[2] ~= false then
                shared.__AutomationSellReview = true
                outcome = "出售结果不确定，禁止重发: " .. tostring(r[2])
                return
            end
            outcome = "服务器拒绝: " .. tostring(r[3] or false)
            -- 只对已知的距离拒绝重试，不对库存不足等错误盲目重试。
            if type(r[3]) ~= "string" or not r[3]:lower():find("visit the sell merchant", 1, true) then
                return
            end
            if attempt < SELL_RETRY then task.wait(SELL_RETRY_WAIT) end
        end
    end)
    if not ok then outcome = "出售异常: " .. tostring(err) end
    -- 无论异常、取消或拒绝，都尝试恢复。服务器成功才允许完整成功状态。
    local restoreOk, restoreErr = pcall(function()
        if not alive() then return end
        for _ = 1, 3 do
            if not stopRequested()then Bridge.settle(function()return not stopRequested()end)end
            hrp.CFrame = savedCFrame
            if not stopRequested()then Bridge.settle(function()return not stopRequested()end)end
            if positionStable(savedCFrame.Position, 8, SELL_RETURN_SYNC_WAIT, 5, false) then
                returned = true
                break
            end
        end
    end)
    if hum.Parent then pcall(function() hum.WalkSpeed = savedWalk end) end
    state.saleRestore = nil
    state.sellBusy, state.teleporting = false, false
    if shared.__AutomationSellOwner == owner then shared.__AutomationSellOwner = nil end
    if not restoreOk then outcome = outcome .. "; 回位异常: " .. tostring(restoreErr) end
    if not returned then
        state.sellReturnFailed = true
        state.breedPaused = true
        state.feedCancelled = true
        state.sellCancelled = true
        state.sellOn = false
        outcome = outcome .. "; 回位未确认，出售已停，繁殖已暂停"
    else
        state.sellReturnFailed = false
        outcome = outcome .. "; 客户端回位已稳定"
    end
    if shared.__AutomationSellReview then
        state.sellCancelled, state.sellOn = true, false
    end
    if shared.__AutomationSellReview or not returned then critical("egg-sale",outcome)end
    recordEvent("出售", "成交="..tostring(sold).."；回位="..tostring(returned).."；"..outcome)
    if not isStopped() then updateButtons() end
    return sold and returned, outcome
end

----------------------------------------------------------------
-- 繁殖逻辑（发请求前再次检查传送锁）
----------------------------------------------------------------

local function getReadyAt(uuid)
    return math.max(state.petReady[uuid] or 0,petSource and petSource:getReadyAt(uuid) or 0)
end

local function updatePairCooldown(req, r1, r2)
    if r1 == true and type(r2) == "table" then
        local readyA = tonumber(r2.ReadyA) or 0
        local readyB = tonumber(r2.ReadyB) or 0
        state.petReady[req.a] = readyA > 0 and (math.ceil(readyA) + 3) or (os.time() + 3)
        state.petReady[req.b] = readyB > 0 and (math.ceil(readyB) + 3) or (os.time() + 3)
    elseif r1 == false and type(r2) == "string" then
        local lower = r2:lower()
        if lower:find("cooldown", 1, true) or lower:find("wait", 1, true) then
            state.petReady[req.a] = os.time() + 60
            state.petReady[req.b] = os.time() + 60
        else
            state.petReady[req.a] = os.time() + 30
            state.petReady[req.b] = os.time() + 30
        end
    else
        state.petReady[req.a] = os.time() + 30
        state.petReady[req.b] = os.time() + 30
    end
end

local function buildAvailablePairs()
    local now = os.time()
    local pairs_ = {}
    local earliest = nil

    if state.breedMode == "manual" then
        if state.petA and state.petB and state.petA.uuid ~= state.petB.uuid then
            local readyAt = math.max(getReadyAt(state.petA.uuid), getReadyAt(state.petB.uuid))
            if readyAt <= now then
                table.insert(pairs_, { a = state.petA.uuid, b = state.petB.uuid })
            else
                earliest = readyAt
            end
        end
        return pairs_, earliest
    end

    local groups = {}
    if state.breedMode == "sameName" then
        for _, e in ipairs(state.pets) do
            groups[e.name] = groups[e.name] or {}
            table.insert(groups[e.name], e.uuid)
        end
    else
        local all = {}
        for _, e in ipairs(state.pets) do table.insert(all, e.uuid) end
        groups["all"] = all
    end

    for _, list in pairs(groups) do
        local readyList = {}
        for _, uuid in ipairs(list) do
            local r = getReadyAt(uuid)
            if r <= now then
                table.insert(readyList, uuid)
            else
                if not earliest or r < earliest then earliest = r end
            end
        end
        for i = #readyList, 2, -1 do
            local j = math.random(1, i)
            readyList[i], readyList[j] = readyList[j], readyList[i]
        end
        for i = 1, #readyList - 1, 2 do
            table.insert(pairs_, { a = readyList[i], b = readyList[i + 1] })
        end
    end

    return pairs_, earliest
end

local function runBreedLoop()
    if state.breedRunning then return end
    if not petSource or not petSource.ready then state.breedOn=false; setBreedStatus("围栏数据正在同步"); updateButtons(); return end
    if #state.pets == 0 then
        setBreedStatus("宠物列表为空，请等待围栏数据同步")
        state.breedOn = false
        updateButtons()
        return
    end

    state.breedRunning = true
    state.breedCancelled = false
    state.breedPaused = false

    while not isStopped() and not state.breedCancelled do
        while state.breedPaused and not isStopped() and not state.breedCancelled do
            task.wait(0.2)
        end
        if isStopped() or state.breedCancelled then break end
        if not waitTeleportLock(function() return state.breedCancelled end) then break end

        if state.breedMode == "nameGroup" then
            if not state.lockedPairs or #state.lockedPairs == 0 then
                local n, msg = generateLockedPairs()
                setBreedStatus("锁定中: " .. tostring(msg))
                if n==0 then
                    local revision=state.breedRevision or 0
                    if not waitInterruptible(3,
                        function() return state.breedCancelled or state.breedMode~="nameGroup"
                            or (state.breedRevision or 0)~=revision end,
                        function() return state.breedPaused end) then
                        if isStopped() or state.breedCancelled then break else continue end
                    end
                end
            end

            if state.lockedPairs and #state.lockedPairs > 0 then
                local lockedPairs=state.lockedPairs
                local revision=state.breedRevision or 0
                local function passCancelled()
                    return state.breedCancelled or state.breedMode~="nameGroup"
                        or (state.breedRevision or 0)~=revision or state.lockedPairs~=lockedPairs
                end
                for i, req in ipairs(lockedPairs) do
                    if isStopped() or passCancelled() then break end
                    while state.breedPaused and not isStopped() and not passCancelled() do
                        task.wait(0.2)
                    end
                    if isStopped() or passCancelled() then break end
                    if not waitTeleportLock(passCancelled) then break end

                    local readyAt = math.max(getReadyAt(req.a), getReadyAt(req.b))
                    local now = os.time()
                    if readyAt > now then
                        setBreedStatus(string.format("锁定 #%d/%d 等冷却 %d 秒",
                            i, #lockedPairs, readyAt - now))
                        if not waitUntil(readyAt,
                            passCancelled,
                            function() return state.breedPaused end) then break end
                    end

                    if not waitInterruptible(math.random(1, 3),
                        passCancelled,
                        function() return state.breedPaused end) then break end

                    -- 等待期间如果出售开始，这里再等锁结束，避免在商人处发 Breed
                    if not waitTeleportLock(passCancelled) then break end

                    if isStopped() or passCancelled() then break end
                    setBreedStatus(string.format("锁定发送 #%d/%d", i, #lockedPairs))
                    local ok, r1, r2 = pcall(function()
                        return invokePetAction(breedRF, req.a, req.b)
                    end)

                    updatePairCooldown(req, ok and r1 or false, ok and r2 or nil)

                    if not ok then
                        setBreedStatus("#" .. i .. " 异常")
                    elseif r1 == true and type(r2) == "table" then
                        if r2.Result ~= TARGET_RESULT then
                            notifyUnexpected(req, r2)
                            setBreedStatus(string.format("#%d 异常: %s", i, tostring(r2.Result)))
                        else
                            setBreedStatus(string.format("#%d 成功", i))
                        end
                    elseif r1 == false and type(r2) == "string" then
                        local lower = r2:lower()
                        if lower:find("walk to your pen", 1, true) then
                            setBreedStatus("玩家不在围栏")
                        elseif lower:find("both pets", 1, true) then
                            setBreedStatus("宠物不在围栏或UUID无效")
                        elseif lower:find("cooldown", 1, true) or lower:find("wait", 1, true) then
                            setBreedStatus("#" .. i .. " 冷却中")
                        else
                            setBreedStatus(string.format("#%d 被拒: %s", i, tostring(r2)))
                        end
                    else
                        setBreedStatus("#" .. i .. " 未知返回")
                    end

                    if coolingLabel and coolingLabel.Parent then
                        coolingLabel.Text = "冷却中宠物: " .. countCooling()
                    end
                end
            end
        else
            local revision=state.breedRevision or 0
            local mode=state.breedMode
            local function passCancelled()
                return state.breedCancelled or state.breedMode~=mode
                    or (state.breedRevision or 0)~=revision
            end
            local pairs_, earliest = buildAvailablePairs()

            if #pairs_ == 0 then
                if earliest and earliest > os.time() then
                    setBreedStatus(string.format("全部冷却，等 %d 秒", earliest - os.time()))
                    if not waitUntil(earliest,
                        passCancelled,
                        function() return state.breedPaused end) then
                        if isStopped() or state.breedCancelled then break else continue end
                    end
                else
                    setBreedStatus("没有可配对宠物")
                    if not waitInterruptible(2,
                        passCancelled,
                        function() return state.breedPaused end) then
                        if isStopped() or state.breedCancelled then break else continue end
                    end
                end
            else
                for i, req in ipairs(pairs_) do
                    if isStopped() or passCancelled() then break end
                    while state.breedPaused and not isStopped() and not passCancelled() do
                        task.wait(0.2)
                    end
                    if isStopped() or passCancelled() then break end
                    if not waitTeleportLock(passCancelled) then break end

                    if not waitInterruptible(math.random(1, 3),
                        passCancelled,
                        function() return state.breedPaused end) then break end

                    -- 再次检查传送锁
                    if not waitTeleportLock(passCancelled) then break end

                    if isStopped() or passCancelled() then break end
                    setBreedStatus(string.format("发送 #%d/%d", i, #pairs_))
                    local ok, r1, r2 = pcall(function()
                        return invokePetAction(breedRF, req.a, req.b)
                    end)

                    updatePairCooldown(req, ok and r1 or false, ok and r2 or nil)

                    if not ok then
                        setBreedStatus("#" .. i .. " 异常")
                    elseif r1 == true and type(r2) == "table" then
                        if r2.Result ~= TARGET_RESULT then
                            notifyUnexpected(req, r2)
                            setBreedStatus(string.format("#%d 异常: %s", i, tostring(r2.Result)))
                        else
                            setBreedStatus(string.format("#%d 成功", i))
                        end
                    elseif r1 == false and type(r2) == "string" then
                        local lower = r2:lower()
                        if lower:find("walk to your pen", 1, true) then
                            setBreedStatus("玩家不在围栏")
                        elseif lower:find("both pets", 1, true) then
                            setBreedStatus("宠物不在围栏或UUID无效")
                        elseif lower:find("cooldown", 1, true) or lower:find("wait", 1, true) then
                            setBreedStatus("#" .. i .. " 冷却中")
                        else
                            setBreedStatus(string.format("#%d 被拒: %s", i, tostring(r2)))
                        end
                    else
                        setBreedStatus("#" .. i .. " 未知返回")
                    end

                    if coolingLabel and coolingLabel.Parent then
                        coolingLabel.Text = "冷却中宠物: " .. countCooling()
                    end
                end
            end
        end
    end

    state.breedRunning = false
    state.breedOn = false
    state.breedPaused = false
    if not isStopped() then setBreedStatus("关"); updateButtons() end
end

local function autoSellOnce(amount,cancelled)
    local ticket={cancelled=cancelled,run=function()return autoSellOnceImpl(amount,cancelled)end}
    Bridge.eggTicket=ticket
    while not ticket.done do
        if Bridge.closed or isStopped()or cancelled()then
            if Bridge.eggTicket==ticket then Bridge.eggTicket=nil end
            return false,"自动删除已停止"
        end
        task.wait(.1)
    end
    return table.unpack(ticket.result,1,ticket.result.n)
end
local function runSellLoop()
    if state.sellRunning then return end
    state.sellRunning = true
    state.sellCancelled = false

    while not isStopped() and not state.sellCancelled do
        local amount = state.sellAmount
        if amount > 0 then
            setSellStatus("传送卖 " .. amount .. "...")
            local ok, msg = autoSellOnce(amount, function() return state.sellCancelled end)
            if ok then setSellStatus("已售: " .. tostring(msg))
            else recordEvent("出售失败",msg); setSellStatus("失败: " .. tostring(msg)) end
        end
        if state.sellCancelled then break end
        if not waitInterruptible(state.sellInterval,
            function() return state.sellCancelled end,
            nil,
            function(remain)
                setSellStatus(string.format("%d 秒后出售", math.max(0, remain)))
            end) then break end
    end

    state.sellRunning = false
    state.sellOn = false
    if not isStopped() then
        if not state.sellReturnFailed and not shared.__AutomationSellReview then setSellStatus("关") end
        updateButtons()
    end
end

----------------------------------------------------------------
-- 喂食
----------------------------------------------------------------

local function runFeedSelected()
    if state.feedRunning then return end
    if state.feedPending then setFeedStatus("上一喂食请求仍在途，未重发");return end
    local item=state.selectedItem
    if not item then setFeedStatus("请先选择物品");return end
    local quantity=parsePositiveInteger(feedQuantityBox.Text,1000000000)
    if not quantity then setFeedStatus("每只数量须为正整数");return end
    if not feedRF or not feedRF.Parent then
        local service=knitServices:FindFirstChild("PenPetService")
        local rf=service and service:FindFirstChild("RF")
        feedRF=rf and rf:FindFirstChild("Feed")
    end
    if not feedRF or not feedRF:IsA("RemoteFunction")then setFeedStatus("缺少PenPetService.RF.Feed，未发送");return end
    if state.feedTargetIndex<0 or(state.feedTargetIndex>0 and not state.pets[state.feedTargetIndex])then
        setFeedStatus("原目标已离开围栏，请重新选择");return
    end
    if #state.pets==0 then setFeedStatus("宠物列表为空，请等待围栏数据同步");return end
    local targets={}
    if state.feedTargetIndex>0 then
        targets[1]=state.pets[state.feedTargetIndex].uuid
    else
        for _,pet in ipairs(state.pets)do table.insert(targets,pet.uuid)end
    end
    local itemId,label=item.item,item.label
    state.feedQuantity=quantity;state.feedRunning=true;state.feedCancelled=false
    updateButtons()
    local sent,confirmed=0,0
    local message
    local ok,err=pcall(function()
        for index,id in ipairs(targets)do
            for n=1,quantity do
                if isStopped()or state.feedCancelled then return end
                if not waitTeleportLock(function()return state.feedCancelled end)then return end
                if isStopped()or state.feedCancelled then return end
                if not petSource then message="宠物数据源尚未就绪";return end
                local valid,why=petSource:validate(id)
                if not valid then message="宠物已离开本玩家围栏："..tostring(why);return end
                setFeedStatus(string.format("%s · 宠物%d/%d · 每只%d/%d",label,index,#targets,n,quantity))
                local ticket={done=false}
                state.feedPending=ticket
                sent+=1
                task.spawn(function()
                    ticket.result=table.pack(pcall(function()return invokePetAction(feedRF,id,itemId)end))
                    ticket.done=true
                    if state.feedPending==ticket then state.feedPending=nil end
                end)
                while not ticket.done do
                    if isStopped()or state.feedCancelled then return end
                    if ticket.startedAt and os.clock()-ticket.startedAt>=15 then
                        message="喂食15秒未返回；停止后续发送，等待在途请求结束"
                        critical("feed-timeout",message);return
                    end
                    task.wait(.05)
                end
                if isStopped()or state.feedCancelled then return end
                local r=ticket.result
                if not r[1]then
                    message="喂食调用异常："..clipped(r[2],180)
                    critical("feed-error",message);return
                end
                if r[2]~=true then
                    message="喂食未明确成功："..clipped(r[3]or r[2],180).."；已停止本轮"
                    return
                end
                confirmed+=1
                if not waitInterruptible(FEED_DELAY,function()return state.feedCancelled end)then return end
            end
        end
    end)
    if not ok then message="喂食流程异常："..clipped(err,180);critical("feed-error",message)end
    state.feedRunning=false
    if message or state.feedPending then state.feedCancelled=true end
    if not isStopped()then
        setFeedStatus(message or(state.feedCancelled and("已停止；确认"..confirmed.."/尝试"..sent)or("完成；确认"..confirmed.."/尝试"..sent)))
        updateButtons()
    end
end


----------------------------------------------------------------
-- 按钮事件
----------------------------------------------------------------

track(breedBtn.Activated:Connect(function()
    if isStopped() then return end
    if state.breedOn then
        state.breedCancelled = true
        state.breedPaused = false
        state.breedOn = false
        updateButtons()
    else
        if state.breedRunning then return end
        if Bridge.fishBusy()or Bridge.owner~=nil or Bridge.manualRequested or Bridge.captureRequested then
            setBreedStatus("等待钓鱼/移动任务结束后再开启繁殖");return
        end
        state.breedOn = true
        state.breedPaused = false
        updateButtons()
        task.spawn(runBreedLoop)
    end
end))

track(breedPauseBtn.Activated:Connect(function()
    if isStopped() or not state.breedOn then return end
    state.breedPaused = not state.breedPaused
    updateButtons()
end))

track(sellBtn.Activated:Connect(function()
    if isStopped() then return end
    if state.sellOn then
        state.sellCancelled = true
        state.sellOn = false
        updateButtons()
    else
        if state.sellRunning or state.sellBusy then return end
        local amount = parsePositiveInteger(amountBox.Text, 1000000000)
        local interval = parsePositiveInteger(intervalBox.Text, 604800)
        if not amount or not interval then setSellStatus("数量/间隔须为正整数；间隔最大604800秒"); return end
        state.sellAmount, state.sellInterval = amount, interval
        intervalHint.Text = formatInterval(interval)
        state.sellOn = true
        updateButtons()
        task.spawn(runSellLoop)
    end
end))

track(runFeedBtn.Activated:Connect(function()
    if isStopped() then return end
    task.spawn(runFeedSelected)
end))

track(stopFeedBtn.Activated:Connect(function()
    if isStopped() or not state.feedRunning then return end
    state.feedCancelled = true
    setFeedStatus("正在停止...")
end))

track(amountBox.FocusLost:Connect(function()
    if isStopped() then return end
    local n = parsePositiveInteger(amountBox.Text, 1000000000)
    if n then state.sellAmount = n else setSellStatus("数量须为正整数") end
    amountBox.Text = tostring(state.sellAmount)
end))

track(clearCdBtn.Activated:Connect(function()
    if isStopped() then return end
    table.clear(state.petReady)
    if coolingLabel and coolingLabel.Parent then coolingLabel.Text="冷却中宠物: "..countCooling() end
    setBreedStatus("已清空本地退避；服务器冷却仍生效")
end))

----------------------------------------------------------------
-- 运行时间
----------------------------------------------------------------

task.spawn(function()
    while not isStopped() do
        local elapsed = os.time() - state.startTime
        local h = math.floor(elapsed / 3600)
        local m = math.floor((elapsed % 3600) / 60)
        if uptimeTitle.Parent then
            uptimeTitle.Text = string.format("运行 %02d:%02d", h, m)
        end
        if uptimeBig.Parent then
            uptimeBig.Text = string.format("运行时间: %d小时 %d分钟", h, m)
        end
        if coolingLabel and coolingLabel.Parent then
            coolingLabel.Text = "冷却中宠物: " .. countCooling()
        end
        task.wait(5)
    end
end)

switchTab("breed")
updateModeButtons()
updatePetLabels()
updateButtons()
-- 修改间隔在下一轮等待时生效；关闭/重开会立即使用新间隔。
track(intervalBox.FocusLost:Connect(function()
    local value = parsePositiveInteger(intervalBox.Text, 604800)
    if value then
        state.sellInterval = value
        intervalHint.Text = formatInterval(value)
    else
        setSellStatus("间隔须为1至604800的整数秒")
    end
    intervalBox.Text = tostring(state.sellInterval)
end))

track(reviewSellBtn.Activated:Connect(function()
    if shared.__AutomationSellPending or shared.__AutomationSellOwner then
        setSellStatus("请求仍未返回，不能解除保护")
        return
    end
    shared.__AutomationSellReview = nil
    setSellStatus("已解除保护；请确认库存后再开启出售")
end))

local function sendAfkPulse()
    local function virtualUserPulse()
        local ok,err=pcall(function()
            local vu=game:GetService("VirtualUser")
            vu:CaptureController();vu:ClickButton2(Vector2.new(0,0))
        end)
        return ok,ok and "VirtualUser 输入已发送，防掉线效果待验收" or tostring(err)
    end
    local function keyboardPulse()
        local backend,kind=getInputBackend()
        if not backend then return false,kind end
        local pressed=false
        local function send(down)
            if kind=="VirtualInput" then backend:SendKey(down,Enum.KeyCode.F13,false)
            else backend:SendKeyEvent(down,Enum.KeyCode.F13,false,game) end
        end
        local ok,err=pcall(function()pressed=true;send(true);task.wait(.05);send(false);pressed=false end)
        if pressed then pcall(send,false) end
        return ok,ok and (kind..": F13 已发送，防掉线效果待验收") or tostring(err)
    end
    if state.afkMode=="VirtualUser" then return virtualUserPulse() end
    if state.afkMode=="Auto" then
        local ok,first=virtualUserPulse()
        if ok then return true,first end
        local fallback,message=keyboardPulse()
        return fallback,fallback and ("Auto回退："..message) or ("VirtualUser: "..tostring(first).."；F13: "..tostring(message))
    end
    return keyboardPulse()
end

local function setAfkEnabled(enabled)
    state.afkOn = enabled
    state.afkGeneration += 1
    local generation = state.afkGeneration
    afkBtn.Text = enabled and "AFK: 开" or "AFK: 关"
    if not enabled then afkStatus.Text = "AFK: 已关闭"; return end
    task.spawn(function()
        while state.afkBusy and not isStopped() do task.wait(0.1) end
        while state.afkOn and generation == state.afkGeneration and not isStopped() do
            if UserInputService:GetFocusedTextBox() then
                task.wait(1)
            else
                state.afkBusy = true
                local ok, message = sendAfkPulse()
                state.afkBusy = false
                if isStopped() or generation ~= state.afkGeneration then return end
                afkStatus.Text = "AFK: " .. tostring(message)
                recordEvent("AFK",tostring(ok).."；"..message)
                if not ok then
                    state.afkOn = false
                    afkBtn.Text = "AFK: 不可用"
                    return
                end
                local deadline = os.clock() + math.random(600, 1080)
                while os.clock() < deadline and state.afkOn
                    and generation == state.afkGeneration and not isStopped() do task.wait(0.5) end
            end
        end
    end)
end
track(afkBtn.Activated:Connect(function() setAfkEnabled(not state.afkOn) end))
track(afkModeBtn.Activated:Connect(function()
    local wasOn = state.afkOn
    setAfkEnabled(false)
    if Mobile.enabled then
        state.afkMode=state.afkMode=="Auto" and "VirtualUser" or (state.afkMode=="VirtualUser" and "F13" or "Auto")
    else
        state.afkMode=state.afkMode=="F13" and "VirtualUser" or "F13"
    end
    afkModeBtn.Text = "方式: " .. state.afkMode
    if wasOn then setAfkEnabled(false) end
end))

-- 启动时只绑定三个直接数据源。新增/移除/归属变化会合并刷新，无常驻全量扫描。
petSource=newDirectPetSource({
    player=player,workspace=workspace,
    publish=function(map,message,changed,ready)
        if isStopped() then return end
        if changed then
            closeDropdown()
            shared.PenPetMapV2=map
            rebuildPetsFromMap()
            updatePetLabels()
            recordEvent("围栏数据",message)
        end
        scanResultLabel.Text="数据源: "..message
        scanResultLabel.TextWrapped=true
        if not ready and not state.breedRunning then setBreedStatus("等待围栏数据同步") end
    end,
    onError=function(message)
        if not isStopped() then scanResultLabel.Text=message; recordEvent("数据源错误",message) end
    end,
})

-- AFK_DEFAULT_START
setAfkEnabled(true)


-- 放在现有 S0L breed 完整脚本末尾；不是独立执行脚本。
-- COLLECT_ALL_BEGIN
-- 使用 breed 已有 knitServices、screenGui、state、isStopped、recordEvent。
do
    if type(shared.__S0LBreedCollectCleanup) == "function" then
        pcall(shared.__S0LBreedCollectCleanup)
    end

    local stopped, timer, destroyConnection = false, nil, nil
    local stopCollect
    stopCollect = function()
        if stopped then return end
        stopped = true
        if timer then pcall(task.cancel, timer); timer = nil end
        if destroyConnection then destroyConnection:Disconnect(); destroyConnection = nil end
        if shared.__S0LBreedCollectCleanup == stopCollect then
            shared.__S0LBreedCollectCleanup = nil
        end
    end
    shared.__S0LBreedCollectCleanup = stopCollect

    local function tick()
        timer = nil
        if stopped or isStopped() then stopCollect(); return end

        if Bridge.collectEnabled~=false and not state.teleporting
            and not shared.__AutomationSellOwner
            and not shared.__AutomationSellPending
            and not shared.__S0LBreedCollectPending
        then
            local service = knitServices:FindFirstChild("PenPetService")
            local rf = service and service:FindFirstChild("RF")
            local remote = rf and rf:FindFirstChild("CollectAll")
            if remote and remote:IsA("RemoteFunction") then
                local ticket = {}
                shared.__S0LBreedCollectPending = ticket
                task.spawn(function()
                    local result = table.pack(pcall(function()
                        if stopped or isStopped() then return end
                        return remote:InvokeServer()
                    end))
                    if shared.__S0LBreedCollectPending == ticket then
                        shared.__S0LBreedCollectPending = nil
                    end
                    if stopped or isStopped() then return end
                    Bridge.collectLast={ok=result[1],reply=result[2],at=os.clock()}
                    if not result[1] then
                        recordEvent("自动收集", "调用异常: " .. tostring(result[2]))
                    elseif result[2] == false then
                        recordEvent("自动收集", "服务器拒绝: " .. tostring(result[3]))
                    end
                end)
            else
                recordEvent("自动收集", "等待 PenPetService.RF.CollectAll 同步")
            end
        end

        if not stopped and not isStopped() then timer = task.delay(10, tick) end
    end

    -- 独立管理此监听：breed 清理已有监听后 Destroy，仍能及时停止收集。
    destroyConnection = screenGui.Destroying:Connect(stopCollect)
    timer = task.delay(10, tick)
end
-- COLLECT_ALL_END

screenGui.Enabled=false
setAfkEnabled(false)
afkBtn.Visible=false;afkModeBtn.Visible=false;afkStatus.Visible=false
local deletePage=Instance.new("Frame");deletePage.Name="EggSale";deletePage.BackgroundTransparency=1
deletePage.Size=UDim2.fromScale(1,1)
amountBox.Name="EggSaleAmount"
sellBtn.Name="ToggleEggSale";sellBtn.Text="自动删鸡蛋：关"
intervalLabel.Text="间隔秒:"
 local eggNote=makeLabel(deletePage,"繁殖鸡蛋出售；宠物品质筛选在“删宠物”页。",UDim2.fromOffset(0,112),UDim2.new(1,0,0,38))
for _,o in ipairs({sellStatus,sellBtn,amountLabel,amountBox,intervalLabel,intervalBox,intervalHint})do
 o.Parent=deletePage;o.Position=UDim2.new(o.Position.X.Scale,o.Position.X.Offset,0,o.Position.Y.Offset-170)
end
local function stopBusiness()
 state.breedOn=false;state.breedCancelled=true;state.breedPaused=false
 state.sellOn=false;state.sellCancelled=true;state.feedCancelled=true
end
return {gui=screenGui,pages={breed=breedPage,eggs=deletePage,feed=feedPage,about=aboutPage},
 state=state,cleanup=cleanup,stop=stopBusiness,report=eventReport}

end)(Bridge)
startupStatus("S0L · 初始化钓鱼模块…")
local Fish=(function(Bridge: HubBridge)
-- S0L 孵化中心 v7 · 秒定时与低库存补充：仅使用Boss提供的请求签名；不伪造奖励或清空客户端库存。
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")

-- RPC_CORE_BEGIN
local Core={}
Core.baits={"FrostBait","MagmaBait","TreasureBait","GoldenBait"}
Core.points={{-13.60081958770752,-3.5,-293.96420288085938},{807.1451416015625,-1.3000001907348633,76.7728271484375}}
Core.methods={Cast=true,Catch=true,SelectBait=true,BuyBait=true,SellPets=true}
function Core.finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
function Core.integer(n,low,high)return Core.finite(n) and n%1==0 and n>=low and n<=high end
function Core.clip(value,n)
    local s=tostring(value)
    if #s<=n then return s end
    s=s:sub(1,n);while #s>0 and not utf8.len(s) do s=s:sub(1,-2) end
    return s.."[截断]"
end
function Core.describe(value,depth,seen,budget)
    depth,seen,budget=depth or 0,seen or {},budget or {nodes=0,bytes=0}
    if budget.nodes>=128 or budget.bytes>=6000 then return "[总量截断]" end
    budget.nodes+=1
    if type(value)~="table" then
        local text=Core.clip(value,300);budget.bytes+=#text;return text
    end
    if seen[value] then return "[循环]" end
    if depth>=4 then return "[深度截断]" end
    seen[value]=true
    local result={};local count=0
    for k,v in pairs(value) do
        count+=1;if count>28 then table.insert(result,"[字段截断]");break end
        table.insert(result,Core.clip(k,60).."="..Core.describe(v,depth+1,seen,budget))
    end
    seen[value]=nil
    return "{"..table.concat(result,", ").."}"
end
function Core.validConfig(c)
    if type(c)~="table" or c.rod~="CrystalRod" then return false,"鱼竿ID无效" end
    if not table.find(Core.baits,c.bait) then return false,"鱼饵ID无效" end
    if type(c.point)~="table" or #c.point~=3 then return false,"目标坐标无效" end
    for i=1,3 do local v=c.point[i];if not Core.finite(v) or math.abs(v)>1000000 then return false,"目标坐标无效" end end
    if not Core.finite(c.delay) or c.delay<.5 or c.delay>120 then return false,"等待秒数须为0.5–120" end
    if not Core.integer(c.batches,1,9007199254740991) then return false,"每种购买批数须为正整数" end
    if not Core.integer(c.goldTarget,0,100000) then return false,"黄金目标须为0–100000整数" end
    if not Core.finite(c.sellInterval) or c.sellInterval<=0 then return false,"出售间隔须大于0" end
    return true
end
function Core.rejected(reply)
    return reply and reply[1]==false
end
function Core.reward(reply)
    if not reply then return nil end
    for i=1,math.min(reply.n or #reply,8) do
        local v=reply[i]
        if type(v)=="table" and type(v.Name)=="string" and (v.Kind=="Fish" or v.Kind=="Treasure") then return v end
    end
end
function Core.newGateway(env,lease)
    local gateway={}
    function gateway:invoke(method,args,cancelled)
        if not Core.methods[method] then return nil,"接口不在签名清单" end
        if lease.pending then return nil,"上一请求仍在途，不发送新请求" end
        if lease.review then return nil,"需先核对上次结果并解除保护" end
        if cancelled() then return nil,"已停止，未发送" end
        local ticket={method=method,done=false}
        lease.pending=ticket
        if env.pending then env.pending(ticket) end
        env.spawn(function()
            local ok,result=pcall(function()return table.pack(env.call(method,args))end)
            ticket.ok,ticket.result,ticket.done=ok,result,true
            if lease.pending==ticket then lease.pending=nil end
            if env.finished then env.finished(ticket) end
            lease.last={method=method,ok=ok,response=Core.describe(result),late=ticket.abandoned==true}
            if ticket.abandoned then lease.review=true end
        end)
        local deadline=env.now()+15
        while not ticket.done do
            if cancelled() or env.now()>=deadline then
                ticket.abandoned=true;lease.review=true
                if env.uncertain then env.uncertain(method) end
                return nil,"请求仍在途或超时；未重发，等待返回并核对库存"
            end
            env.wait(.05)
        end
        if not ticket.ok then
            lease.review=true
            if env.uncertain then env.uncertain(method) end
            return nil,"调用异常，结果待核对："..tostring(ticket.result)
        end
        return ticket.result
    end
    return gateway
end
function Core.purchase(env,c,remaining,lowOnly)
    local ids={}
    for _,id in ipairs(Core.baits) do
        if c.buy[id] then
            local stock=env.attr("Bait_"..id)
            if not lowOnly or (Core.finite(stock) and stock<=(c.threshold or 5)) then table.insert(ids,id) end
        end
    end
    if #ids==0 then
        if lowOnly then return true end
        return false,"未选择购买鱼饵"
    end
    local signature=table.concat(ids,",")..":"..tostring(c.batches)
    local q=env.purchaseQueue and env.purchaseQueue(signature,ids,c.batches,lowOnly) or nil
    if not q then q={signature=signature,ids=ids,batches=c.batches,kindIndex=1,batchIndex=1,sent=0,total=#ids*c.batches,byId={},pacing=.45,attempts=0,kind=lowOnly and "refill" or "manual"} end
    local function publish()
        if env.purchaseStats then env.purchaseStats(q) end
    end
    local function paused(reason,uncertain)
        q.status="paused";q.reason=reason;q.uncertain=uncertain==true;publish()
        return false,reason.."；已返回请求="..q.sent.."/"..q.total
    end
    if q.uncertain then return paused("上次请求结果不明，请先核对库存；不会自动重发该项",true) end
    q.status="running";q.reason=nil;q.retries=0;publish()
    while q.kindIndex<=#q.ids do
        local id=q.ids[q.kindIndex]
        if q.batchIndex>q.batches then
            local stock=env.attr("Bait_"..id)
            local info=q.byId[id]
            if info and Core.finite(info.before) and Core.finite(stock) then info.observedDelta=stock-info.before end
            q.kindIndex+=1;q.batchIndex=1
        else
            if env.cancelled() then return paused("已停止剩余购买队列") end
            q.byId[id]=q.byId[id] or {sent=0,before=env.attr("Bait_"..id)}
            if env.purchaseProgress then env.purchaseProgress(id,q.batchIndex,q.batches,q) end
            q.attempts+=1
            local reply,why=env.invoke("BuyBait",table.pack(id,2))
            if not reply then return paused(why or "购买请求未确认",true) end
            env.log("购买返回",id.." #"..q.batchIndex.."；"..Core.describe(reply))
            if Core.rejected(reply) then
                local reason=Core.describe(reply):lower()
                local throttled=reason:find("too fast",1,true) or reason:find("rate limit",1,true)
                    or reason:find("cooldown",1,true) or reason:find("slow down",1,true)
                    or reason:find("频繁",1,true) or reason:find("冷却",1,true)
                q.retries=(q.retries or 0)+1
                if throttled and q.retries<=5 then
                    q.pacing=math.min(3,math.max(.8,q.pacing*1.6))
                    q.reason="明确限流拒绝，等待后重试当前X25"
                    env.log("购买限流",q.reason.."；等待="..q.pacing)
                    publish()
                    if env.purchaseProgress then env.purchaseProgress(id,q.batchIndex,q.batches,q) end
                    if not env.waitChecked(q.pacing) then return paused("已停止限流等待") end
                else return paused("服务器拒绝购买："..Core.describe(reply)) end
            else
                q.retries=0;q.reason=nil
                q.sent+=1;q.byId[id].sent+=1;q.byId[id].expectedUnits=q.byId[id].sent*25
                q.batchIndex+=1;publish()
                if q.sent<q.total and not env.waitChecked(q.pacing) then return paused("已停止剩余购买队列") end
            end
        end
    end
    q.status="done";q.reason=nil;publish()
    env.log("购买队列","完成返回="..q.sent.."次；预期每次X25；实际到账以游戏为准")
    return true
end

function Core.prepare(env,c,remaining)
    if env.ready then local ok,why=env.ready();if not ok then return false,why end end
    if c.autoBuy and not c.timedMaintenance then
        local ok,why
        if env.purchase then ok,why=env.purchase(c,remaining,true) else ok,why=Core.purchase(env,c,remaining,true) end
        if not ok then return false,why end
    end
    if env.attr("SelectedBait")~=c.bait then
        local reply,why=env.invoke("SelectBait",table.pack(c.bait))
        if not reply then return false,why end
        if Core.rejected(reply) then return false,"服务器拒绝选饵："..Core.describe(reply) end
        local selected=false
        for _=1,4 do
            if env.attr("SelectedBait")==c.bait then selected=true;break end
            if not env.waitChecked(.1) then return false,"选饵已停止" end
        end
        if not selected then env.log("选饵观测","选择请求已返回，SelectedBait尚未同步；后续由服务器校验") end
    end
    local amount=env.attr("Bait_"..c.bait)
    if Core.finite(amount) and amount<=0 then env.log("库存提示","本地显示鱼饵为0；不作客户端硬阻断，实际使用由服务器处理") end
    return true
end
function Core.cycle(env,c,remaining)
    local prepared,why=Core.prepare(env,c,remaining)
    if not prepared then return false,why end
    local beforeGold=env.attr("Fish_GoldenChest")
    if c.goldTarget>0 and not Core.finite(beforeGold) then return false,"黄金目标需要Fish_GoldenChest字段，未抛竿" end
    local reply,why=env.invoke("Cast",table.pack(c.rod,env.vector(c.point)))
    if not reply then return false,why end
    env.log("Cast返回",Core.describe(reply))
    if Core.rejected(reply) then return false,"服务器拒绝Cast："..Core.describe(reply) end
    env.outstanding(true)
    if not env.waitChecked(c.delay) then env.review();return false,"已停止；已抛竿回合需手动完成或核对" end
    reply,why=env.invoke("Catch",table.pack(true,true))
    if not reply then return false,why end
    env.result(reply)
    local reward=Core.reward(reply)
    if not reward then
        env.review()
        return false,"Catch返回未确认结算，不重复Catch："..Core.describe(reply)
    end
    env.outstanding(false)
    if not env.waitChecked(.65) then return true,{reward=reward,reply=reply,gold=0,stopped=true} end
    local current=env.attr("Fish_GoldenChest")
    local gain=Core.finite(beforeGold) and Core.finite(current) and math.max(0,current-beforeGold) or nil
    return true,{reward=reward,reply=reply,gold=gain}
end
function Core.canonicalRarity(value)
    if type(value)~="string" then return nil end
    return ({common="Common",rare="Rare",epic="Epic",legend="Legend",legendary="Legend",mythic="Mythic",mythical="Mythic"})[value:lower()]
end
function Core.sellable(entry)
    if type(entry)~="table" or entry.class~="Configuration" or type(entry.uuid)~="string" then return false end
    if not entry.uuid:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") then return false end
    local a=entry.attributes
    if type(a)~="table" or a.Placed~=false or type(a.PetName)~="string" or a.PetName=="" then return false end
    if not Core.canonicalRarity(a.Rarity) then return false end
    for key,value in pairs(a) do
        local k=tostring(key):lower()
        if (k:find("lock",1,true) or k:find("favor",1,true) or k:find("favour",1,true)) and (value==true or value==1 or value=="true") then return false end
    end
    return true
end
function Core.saleBatch(entries,allowed,maximum)
    local ids,seen={},{}
    for _,entry in ipairs(entries) do
        if Core.sellable(entry) and allowed[Core.canonicalRarity(entry.attributes.Rarity)] and not seen[entry.uuid] then
            seen[entry.uuid]=true;table.insert(ids,entry.uuid)
        end
    end
    table.sort(ids)
    while #ids>maximum do table.remove(ids) end
    return ids
end
function Core.sell(env,allowed)
    local token=env.inventoryToken()
    if not token then return false,"Inventory未同步，未出售" end
    local ids=Core.saleBatch(env.entries(),allowed,env.saleBatchSize or 10)
    if #ids==0 then return true,0 end
    local fresh={}
    for _,id in ipairs(ids) do
        local entry=env.entry(id)
        if entry and Core.sellable(entry) and allowed[Core.canonicalRarity(entry.attributes.Rarity)] then table.insert(fresh,id) end
    end
    if #fresh==0 then return true,0 end
    if env.inventoryToken()~=token then return false,"提交前Inventory已替换，未出售" end
    local reply,why=env.invoke("SellPets",table.pack(fresh))
    if not reply then return false,why end
    env.log("SellPets返回",Core.describe(reply))
    if Core.rejected(reply) then return false,"服务器拒绝SellPets："..Core.describe(reply) end
    local stableMissing=0
    for _=1,30 do
        if env.inventoryToken()~=token then env.review();return false,"Inventory容器变化，不能确认出售" end
        local remaining=0
        for _,id in ipairs(fresh) do if env.entry(id) then remaining+=1 end end
        if remaining==0 then stableMissing+=1 else stableMissing=0 end
        if stableMissing>=6 then return true,#fresh end
        if not env.waitChecked(.1) then env.review();return false,"出售后停止；请核对UUID库存" end
    end
    env.review();return false,"部分或全部UUID仍存在，不重发出售，需核对"
end
function Core.routeIndex(completed,start,every,rotate)
    if not rotate then return start end
    return ((start-1+math.floor(completed/every))%2)+1
end
function Core.validRemotePath(path)
    if type(path)~="string" then return false end
    return path:match("^[%a_][%w_]*%.RF%.[%a_][%w_]*$")~=nil
end
function Core.needsPurchase(env,c,remaining,lowOnly)
    for _,id in ipairs(Core.baits) do
        if c.buy[id] then
            local stock=env.attr("Bait_"..id)
            if not lowOnly or (Core.finite(stock) and stock<=(c.threshold or 5)) then return true end
        end
    end
    return false
end
-- NATIVE_ROUND_BEGIN
function Core.nativeRound(env,c,remaining)
    local prepared,why=Core.prepare(env,c,remaining)
    if not prepared then return false,why end
    local fish=env.attr("Stat_FishCaught")
    local gold=env.attr("Fish_GoldenChest")
    if not Core.integer(fish,0,1000000000000) then return false,"缺少Stat_FishCaught，未发送点击" end
    if c.goldTarget>0 and not Core.finite(gold) then return false,"缺少黄金计数，未发送点击" end
    local began,detail=env.nativeBegin()
    if not began then return false,detail end
    local noProgressAt=env.now()
    local clicks=0
    local pauseNoticed=false
    local nextInput=env.now()
    while true do
        local valid,message=env.nativeValid()
        if not valid then
            if clicks>0 then (env.nativeReview or env.review)() end
            return false,message
        end
        if env.now()-noProgressAt>40 then
            if clicks>0 then (env.nativeReview or env.review)()else env.outstanding(false)end;return false,"40秒没有新增渔获，输入可能未被安卓客户端接受；请查看执行器错误"
        end
        local current=env.attr("Stat_FishCaught")
        if not Core.integer(current,0,1000000000000) or current<fish then
            if clicks>0 then (env.nativeReview or env.review)() end
            return false,"渔获计数缺失或回退，已停止"
        end
        if current>fish then
            env.outstanding(false)
            env.waitChecked(.15)
            local currentGold=env.attr("Fish_GoldenChest")
            local gain=Core.finite(gold) and Core.finite(currentGold) and math.max(0,currentGold-gold) or nil
            return true,{delta=current-fish,label="新增渔获（客户端计数）",gold=gain,clicks=clicks}
        end
        if env.cancelled() then break end
        if Bridge.captureRequested and not pauseNoticed then
            pauseNoticed=true
            if not Bridge.pause(2,5,function()return not env.cancelled()end)then break end
            continue -- Re-read the catch counter before sending another click.
        end
        if env.now()>=nextInput then
            local inputAt=env.now()
            local ok,reason,retry=env.nativeClick()
            if ok then clicks+=1;env.outstanding(true)
            elseif not retry then
                if clicks>0 then (env.nativeReview or env.review)()else env.outstanding(false)end
                return false,"输入失败："..tostring(reason)
            end
            local rate=env.nativeRate and env.nativeRate() or c.rate
            nextInput=math.max(inputAt+1/rate,env.now())
        end
        env.wait(.01)
    end
    if clicks>0 then (env.nativeReview or env.review)() end
    return false,"已停止输入；已经开始的游戏回合无法撤回"
end
function Core.shoreCandidate(hit,waterY)
    return hit and hit.water~=true and Core.finite(hit.y) and hit.y>waterY+.25
        and hit.y<waterY+22 and Core.finite(hit.normalY) and hit.normalY>=.7
end
-- NATIVE_ROUND_END

-- Only visible, hit-tested controls block native game input. Transparent hosts are not controls.
function Core.guiBlocks(info)
    if not info.visible or not info.inside then return false end
    if info.ownPanel then return true end
    return info.button==true or info.textbox==true
end
function Core.minutesSeconds(value)
    local minutes=tonumber(value)
    if not Core.finite(minutes) or minutes<=0 or not Core.finite(minutes*60) then return nil end
    return minutes
end
function Core.timerDue(enabled,deadline,now)
    return enabled==true and Core.finite(deadline) and now>=deadline
end
function Core.countdown(enabled,deadline,now)
    if not enabled then return "关" end
    local seconds=math.max(0,math.ceil((deadline or now)-now))
    if seconds==0 then return "到期待执行" end
    return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
-- RPC_CORE_END

if type(shared.__S0LFishingWorkbenchCleanup)=="function" then pcall(shared.__S0LFishingWorkbenchCleanup) end
if type(shared.__S0LFishingRPCV2Cleanup)=="function" then pcall(shared.__S0LFishingRPCV2Cleanup) end
local lease=shared.__S0LFishingRPCV2Lease or {review=false}
if lease.review and not lease.pending and (lease.last==nil or (lease.last.method=="SelectBait" and lease.last.ok==true and not lease.last.late)) and not shared.__AutomationSellReview then lease.review=false end
shared.__S0LFishingRPCV2Lease=lease
local state: RuntimeState={closed=false,busy=false,stop=false,castOutstanding=false,logs={},returns={},golden={},connections={},
    stopVersion=0,rodCheckAt=0,nextBuy=nil,nextSale=nil,afkOwner=nil,
    buy={TreasureBait=true},bait="TreasureBait",autoBuy=false,autoSell=true,merchant=true,
    pointIndex=1,pointTargets={table.clone(Core.points[1]),table.clone(Core.points[2])},
    rotate=false,moveToPoint=true,shopTravel=true,mode="native",nativeClicks=0,page="fish",stands={} ,afkOn=true,afkNext=os.clock()+math.random(600,1080),
    rarities={Common=true,Rare=true,Epic=true},phase="未运行",catches=0,gold=0}
state.stands[1]=CFrame.new(-12.425924301147461,0.22484132647514344,-282.439208984375,-0.13369691371917725,2.6187890744822086e-10,0.9910222887992859,4.296073274900891e-9,1,3.153236838304707e-10,-0.9910222887992859,4.2996619598056899e-9,-0.13369691371917725)
state.shopPoint=CFrame.new(11.445798873901368,6.264840602874756,-247.3775177001953,0.9492021799087524,-5.058422014592168e-10,0.31466689705848696,4.0625949826456067e-10,1,3.820542771038049e-10,-0.31466689705848696,-2.3481033784023e-10,0.9492021799087524)
state.buySeconds=1800;state.sellSeconds=1800;state.lowRefillEnabled=true;state.lowArmed={};state.nextSale=os.clock()+state.sellSeconds
local progress
local function track(c)table.insert(state.connections,c);return c end
local function log(kind,text)
 if kind=="异常"or(kind=="任务暂停"and tostring(text):find("输入",1,true))then critical("fish-error",text)end
end
local function child(parent,name)return parent and parent:FindFirstChild(name)end
local findPurchaseRemote
local function resolveRemote(method)
    local package=child(child(child(RS,"Packages"),"_Index"),"sleitnick_knit@1.7.0")
    local services=child(child(package,"knit"),"Services")
    if method=="BuyBait" then
        local path=state.purchasePath or "FishingService.RF.BuyBait"
        if not Core.validRemotePath(path) then return nil end
        local service,remote=path:match("^([%w_]+)%.RF%.([%w_]+)$")
        local selected=child(child(child(services,service),"RF"),remote)
        if selected and selected:IsA("RemoteFunction") then return selected end
        return findPurchaseRemote and findPurchaseRemote(path) or nil
    end
    return child(child(child(services,method=="SellPets" and "SellService" or "FishingService"),"RF"),method)
end
local function cancelled()
    if state.closed or state.stop then return true end
    if state.busy and state.sessionCharacter then
        if player.Character~=state.sessionCharacter then return true end
        local hum=state.sessionCharacter:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 then return true end
    end
    return false
end
local function review()lease.review=true end
local function nativeReview()
    state.nativeRoundPending=true;state.castOutstanding=false
    log("原生回合","后续输入已停；游戏中已经开始的回合无法撤回")
end
local function waitChecked(seconds)
    local deadline=os.clock()+seconds
    while os.clock()<deadline do if cancelled() then return false end;task.wait(math.min(.05,deadline-os.clock())) end
    return not cancelled()
end
local gateway=Core.newGateway({now=os.clock,wait=task.wait,spawn=task.spawn,
    call=function(method,args)
        local remote=resolveRemote(method)
        assert(remote and remote:IsA("RemoteFunction"),"缺少RemoteFunction："..method)
        return remote:InvokeServer(table.unpack(args,1,args.n))
    end,
    pending=function(ticket)if ticket.method=="SellPets" then shared.__AutomationSellPending=ticket end end,
    finished=function(ticket)
        if shared.__AutomationSellPending==ticket then shared.__AutomationSellPending=nil end
        if ticket.abandoned then log("迟到返回",ticket.method.."；"..Core.describe(ticket.result)) end
    end,
    uncertain=function(method)if method=="SellPets" then shared.__AutomationSellReview=true end end,
},lease)
local function invoke(method,args)
    if progress then
        local labels={BuyBait="购买鱼饵",SelectBait="切换鱼饵",Cast="抛竿",Catch="收竿结算",SellPets="提交宠物出售"}
        progress((labels[method] or method).."…")
    end
    log("请求",method.." "..Core.describe(args))
    local remote=resolveRemote(method)
    if not remote or not remote:IsA("RemoteFunction") then
        return nil,"未找到实际RemoteFunction："..method.."；没有发送请求，请查看设置中的接口检查"
    end
    log("实际接口",remote:GetFullName())
    return gateway:invoke(method,args,cancelled)
end
local inventory=player:FindFirstChild("Inventory")
local function entry(id)
    local current=player:FindFirstChild("Inventory")
    local obj=current and current:FindFirstChild(id)
    if not obj then return nil end
    return {uuid=obj.Name,class=obj.ClassName,attributes=obj:GetAttributes()}
end
local function entries()
    inventory=player:FindFirstChild("Inventory")
    local result={}
    if inventory then
        for i,obj in ipairs(inventory:GetChildren()) do
            if state.closed then return {} end
            table.insert(result,{uuid=obj.Name,class=obj.ClassName,attributes=obj:GetAttributes()})
            if i%64==0 then task.wait() end
        end
    end
    return result
end
local purchaseTransaction
local equipUsingHotbar
local function actor()
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health<=0 then return nil end
    return char,root,hum
end
local function rodEvidence(char)
    for _,obj in ipairs(char:GetChildren()) do
        if obj.Name:gsub("[%s_%-]",""):lower()=="crystalrod"
            and (obj:IsA("Tool") or (obj:IsA("Model") and obj:GetAttribute("Rod")==true)) then return true end
    end
    return false
end
local function ensureRod()
    if shared.__AutomationSellOwner or shared.__AutomationSellPending then return false,"其他出售仍在处理中，暂停钓鱼" end
    local char,_,hum=actor()
    if not char then return false,"角色不可用，未抛竿" end
    if rodEvidence(char) then return true end
    local backpack=player:FindFirstChildOfClass("Backpack")
    local candidate
    if backpack then
        for _,obj in ipairs(backpack:GetChildren()) do
            if obj:IsA("Tool") and obj.Name:gsub("[%s_%-]",""):lower()=="crystalrod" then
                if candidate then return false,"多个同名鱼竿，请手动装备CrystalRod" end
                candidate=obj
            end
        end
    end
    if candidate then
        local ok=pcall(function()hum:EquipTool(candidate)end)
        if ok and waitChecked(.15) and player.Character==char and rodEvidence(char) then return true end
    end
    if equipUsingHotbar then
        local ok,why=equipUsingHotbar()
        if ok then return true end
        return false,why
    end
    return false,"未观察到已装备CrystalRod；请在游戏快捷栏手动装备一次"
end
findPurchaseRemote=function(path)
    if not Core.validRemotePath(path) then return nil end
    local service,method=path:match("^([%w_]+)%.RF%.([%w_]+)$")
    local package=child(child(child(RS,"Packages"),"_Index"),"sleitnick_knit@1.7.0")
    local services=child(child(package,"knit"),"Services")
    local exact=child(child(child(services,service),"RF"),method)
    if exact and exact:IsA("RemoteFunction") then return exact end
    if method~="BuyBait" or not services then return nil end
    local found
    for _,candidate in ipairs(services:GetChildren()) do
        local remote=child(child(candidate,"RF"),"BuyBait")
        if remote and remote:IsA("RemoteFunction") then
            if found then return nil end
            found=remote
        end
    end
    return found
end
local function resolvePurchasePath(path)return findPurchaseRemote(path)end

local function rawMoveStable(target,honorStop)
    local char,root=actor()
    if not char then return false,"角色不可用" end
    if honorStop and cancelled() then return false,"已停止，未移动" end
    root.CFrame=target
    local deadline,since=os.clock()+6,nil
    while os.clock()<deadline do
        local currentChar,currentRoot=actor()
        if currentChar~=char or currentRoot~=root then return false,"角色发生变化" end
        if honorStop and cancelled() then return false,"已停止移动任务" end
        if (root.Position-target.Position).Magnitude<=8 then
            since=since or os.clock()
            if os.clock()-since>=1.5 then return true end
        else since=nil end
        task.wait(.1)
    end
    return false,"客户端目标位置未稳定，可能被回拉"
end
-- The sample Cast vectors are water targets, never character standing positions.
local function moveStable(target,honorStop)
 local function alive()return not Bridge.closed and(not honorStop or not cancelled())end
 local _,r=actor();if r and(r.Position-target.Position).Magnitude<=8 then return true end
 if not Bridge.settle(alive)then return false,"移动前已停止"end
 local ok,why=rawMoveStable(target,honorStop)
 if not ok then return false,why end
 if not Bridge.settle(alive)then return false,"移动后已停止"end
 return true
end
local function resolveShore(c,index)
    if c.stands[index] then return c.stands[index] end
    if state.stands[index] then c.stands[index]=state.stands[index];return c.stands[index] end
    if progress then progress("正在检测点"..index.."的岸边…") end
    local p=c.points[index]
    local target=Vector3.new(p[1],p[2],p[3])
    local char,root,hum=actor()
    if not char then return nil,"角色不可用" end
    -- Streaming is a bounded hint; a missing ray hit never counts as a valid shore.
    pcall(function()
        if workspace.StreamingEnabled then player:RequestStreamAroundAsync(target,2) end
    end)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={char}
    params.IgnoreWater=false
    local count=0
    for _,radius in ipairs({4,8,12,18,26}) do
        for direction=0,7 do
            if cancelled() then return nil,"已停止岸边检测" end
            local angle=direction*math.pi/4
            local origin=Vector3.new(p[1]+math.cos(angle)*radius,p[2]+48,p[3]+math.sin(angle)*radius)
            local result=workspace:Raycast(origin,Vector3.new(0,-86,0),params)
            count+=1
            if result then
                local hit={water=result.Material==Enum.Material.Water,y=result.Position.Y,normalY=result.Normal.Y}
                if Core.shoreCandidate(hit,p[2]) then
                    local collidable=result.Instance and (result.Instance:IsA("Terrain") or (result.Instance:IsA("BasePart") and result.Instance.CanCollide==true and result.Instance.Anchored==true))
                    local headroom=workspace:Raycast(result.Position+Vector3.new(0,.3,0),Vector3.new(0,5.5,0),params)
                    if collidable and not headroom then
                        local height=(hum.HipHeight or 2)+(root.Size and root.Size.Y/2 or 1)
                        local position=result.Position+Vector3.new(0,height+.2,0)
                        local stand=CFrame.lookAt(position,Vector3.new(p[1],position.Y,p[3]))
                        state.stands[index]=stand;c.stands[index]=stand
                        log("岸边检测","点"..index.."找到候选落脚点；尚需实机确认可钓鱼")
                        return stand
                    end
                end
            end
            if count%8==0 then task.wait() end
        end
    end
    return nil,"点"..index.."附近未检测到可落脚岸边；到岸边后在设置保存该点站位"
end
local function moveFishingPoint(c,index)
    if shared.__AutomationSellOwner or shared.__AutomationSellPending then return false,"其他出售仍在处理中，未移动或钓鱼" end
    if state.castOutstanding or lease.pending then return false,"上一回合/请求未完成，不能换点" end
    local target,why=resolveShore(c,index)
    if not target then return false,why end
    local char,root=actor()
    if not char then return false,"角色不可用" end
    local saved=root.CFrame
    if progress then progress("正在传送到钓鱼点 "..index.."…") end
    if (root.Position-target.Position).Magnitude>4 then
        local ok,message=moveStable(target,true)
        if not ok then
            if player.Character==char and root.Parent then pcall(function()moveStable(saved,false)end) end
            return false,message
        end
    end
    state.nativeDestination=target
    log("钓鱼位置","点"..index.."客户端已到位；不是服务器坐标回执")
    return true
end

local env: RuntimeState={saleBatchSize=50,nativeReview=nativeReview,ready=ensureRod,attr=function(key)return player:GetAttribute(key)end,invoke=invoke,log=log,review=review,
    cancelled=cancelled,waitChecked=waitChecked,vector=function(p)return Vector3.new(p[1],p[2],p[3])end,
    outstanding=function(value)state.castOutstanding=value;if not value then state.nativeRoundPending=false end end,entries=entries,entry=entry,
    inventoryToken=function()return player:FindFirstChild("Inventory")end,
    result=function()end}

env.purchaseQueue=function(signature,ids,batches,lowOnly)
    local previous=state.purchaseQueue
    local queueKind=state.purchaseContext or (lowOnly and "refill" or "manual")
    if queueKind=="manual" and not lowOnly and previous and previous.kind=="manual" and previous.signature==signature and previous.status=="paused" then
        return previous
    end
    local q={signature=signature,ids=table.clone(ids),batches=batches,kindIndex=1,batchIndex=1,sent=0,total=#ids*batches,byId={},pacing=.45,attempts=0,kind=queueKind}
    state.purchaseQueue=q;return q
end
env.purchaseStats=function(stats)state.purchaseStats=stats end
env.purchaseProgress=function(id,index,total,q)
    if progress then
        if q and q.reason then progress("购买限流，等待"..q.pacing.."秒后重试；已返回="..q.sent.."/"..q.total)
        else progress("购买 "..id.."：第"..index.."/"..total.."次 ×25（10批=250份）") end
    end
end
env.purchase=function(c,remaining,lowOnly)return purchaseTransaction(c,remaining,lowOnly)end
local gui=Instance.new("ScreenGui");gui.Name="S0LFishingRPCV2";gui.ResetOnSpawn=false;gui.Parent=playerGui
pcall(function()gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
local host=Instance.new("Frame");host.Size=UDim2.fromScale(1,1);host.BackgroundTransparency=1;host.Parent=gui
local frame=Instance.new("Frame");frame.BackgroundColor3=Color3.fromRGB(14,20,31);frame.Active=true;frame.Parent=host
local function text(parent,value,y,h)
    local o=Instance.new("TextLabel");o.BackgroundTransparency=1;o.Text=value;o.TextColor3=Color3.new(1,1,1)
    o.Font=Enum.Font.Gotham;o.TextSize=14;o.TextWrapped=true;o.TextXAlignment=Enum.TextXAlignment.Left
    o.Position=UDim2.fromOffset(10,y);o.Size=UDim2.new(1,-20,0,h or 28);o.Parent=parent;return o
end
local function button(parent,value,x,y,w)
    local o=Instance.new("TextButton");o.Text=value;o.Font=Enum.Font.Gotham;o.TextSize=13;o.TextWrapped=true
    o.BackgroundColor3=Color3.fromRGB(30,42,57);o.TextColor3=Color3.new(1,1,1)
    o.Position=UDim2.new(x,6,0,y);o.Size=UDim2.new(w,-12,0,40);o.Parent=parent;return o
end
local function box(parent,value,x,y,w)
    local o=Instance.new("TextBox");o.Text=value;o.ClearTextOnFocus=false;o.TextSize=14
    o.BackgroundColor3=Color3.fromRGB(20,29,42);o.TextColor3=Color3.new(1,1,1)
    o.Position=UDim2.new(x,6,0,y);o.Size=UDim2.new(w,-12,0,36);o.Parent=parent;return o
end
local function round(obj,radius)
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,radius or 10);corner.Parent=obj
end
local title=text(frame,"S0L  /  FISHING",0,44);title.Size=UDim2.new(1,-148,0,44);title.Active=true
local version=text(frame,"03.4 · F8 停止",38,18);version.TextSize=10;version.TextColor3=Color3.fromRGB(132,152,170)
local settingsBtn=button(frame,"设置",.65,4,.15)
local mini=button(frame,"－",.8,4,.1);local close=button(frame,"×",.9,4,.1)
local dockStop=button(frame,"停止",0,6,1);dockStop.Size=UDim2.fromOffset(62,36);dockStop.Position=UDim2.fromOffset(66,6)
dockStop.BackgroundColor3=Color3.fromRGB(100,51,62);dockStop.Visible=false
mini.Size=UDim2.fromOffset(36,36);mini.Position=UDim2.new(1,-82,0,6)
close.Size=UDim2.fromOffset(36,36);close.Position=UDim2.new(1,-42,0,6)
settingsBtn.Size=UDim2.fromOffset(52,36);settingsBtn.Position=UDim2.new(1,-140,0,6)
local tabbar=Instance.new("Frame");tabbar.Position=UDim2.fromOffset(8,60);tabbar.Size=UDim2.new(1,-16,0,40)
tabbar.BackgroundTransparency=1;tabbar.Parent=frame
local tabs={}
for i,name in ipairs({"钓鱼","补给","出售"}) do tabs[i]=button(tabbar,name,(i-1)/3,0,1/3) end
local scroll=Instance.new("Frame");scroll.BackgroundTransparency=1;scroll.Position=UDim2.fromOffset(8,108)
scroll.Size=UDim2.new(1,-16,1,-180);scroll.Parent=frame
local pages={}
for _,key in ipairs({"fish","supply","sale","settings"}) do
    local p=Instance.new("ScrollingFrame");p.BackgroundTransparency=1;p.BorderSizePixel=0
    p.Size=UDim2.fromScale(1,1);p.CanvasSize=UDim2.fromOffset(0,key=="settings" and 1010 or (key=="supply" and 358 or 330))
    p.ScrollBarThickness=3;p.Visible=key=="fish";p.Parent=scroll;pages[key]=p
end
local fish=pages.fish
text(fish,"钓鱼地点",0,24)
local point1=button(fish,"钓鱼点 1",0,30,1/3);local point2=button(fish,"钓鱼点 2",1/3,30,1/3)
local routeBtn=button(fish,"轮换",2/3,30,1/3)
local metrics=text(fish,"渔获 0     黄金 0",80,38);metrics.TextSize=22
local baitBtn=button(fish,"鱼饵 · TreasureBait  ▾",0,132,1)
text(fish,"黄金目标 · 0 表示持续钓鱼",180,24)
local goldBox=box(fish,"0",0,210,1/3)
local gotoBtn=button(fish,"前往钓点",1/3,208,1/3)
local one=button(fish,"试钓一轮",2/3,208,1/3)
local start=button(fish,"开始钓鱼",0,264,.65)
local stop=button(fish,"停止 / F8",.65,264,.35)
start.BackgroundColor3=Color3.fromRGB(79,210,173);start.TextColor3=Color3.fromRGB(9,32,29)
local supply=pages.supply
text(supply,"购买鱼饵 · 可多选",0,24)
local buyBtn=button(supply,"已选 TreasureBait  ▾",0,32,1)
text(supply,"重复购买次数 · 10次=250份",86,26)
local batchesBox=box(supply,"1",0,120,.35)
local autoBuyBtn=button(supply,"自动补饵：关",.35,118,.65)
local intervalLabel=text(supply,"补饵间隔（秒）",166,30);intervalLabel.Size=UDim2.new(.65,-12,0,30)
local buyMinutes=box(supply,"1800",.65,166,.35)
local lowRefillBtn=button(supply,"不足100 → 补3600：关",0,212,1)
local stockInfo=text(supply,"库存信息读取中",260,40);stockInfo.TextColor3=Color3.fromRGB(143,166,185)
local buyNow=button(supply,"传送到商店并购买",0,308,1)
local sale=pages.sale
text(sale,"仅出售选中品质的未放置宠物",0,24)
local rarityButtons={}
for i,name in ipairs({"Common","Rare","Epic","Legend","Mythic"})do
 rarityButtons[name]=button(sale,(state.rarities[name]and"✓ "or"□ ")..name,((i-1)%3)/3,32+math.floor((i-1)/3)*44,1/3)
end
local autoSell=button(sale,"自动出售：关",0,90,.6)
local preview=button(sale,"预览数量",.6,90,.4)
text(sale,"出售间隔（秒）",142,24)
local sellInterval=box(sale,"1800",0,172,.4)
text(sale,"固定前往 Sell 商人，完成后回位。\n锁定/收藏仅保护已识别属性。",218,46)
local sellNow=button(sale,"删除所选品质宠物",0,278,1)
local settingsPage=pages.settings
text(settingsPage,"钓鱼方式",0,24)
text(settingsPage,"固定流程：传送后原生钓鱼 · 默认10次/秒",30,40)
text(settingsPage,"点击频率（次/秒） / 每N轮换点",82,26)
local rateBox=box(settingsPage,"10",0,116,.5)
state.liveRate=10
local routeEvery=box(settingsPage,"1",.5,116,.5)
text(settingsPage,"岸边站位 · 第二点自动检测，也可手动覆盖",162,34)
local saveStand1=button(settingsPage,"保存点 1 站位",0,202,.5)
local saveStand2=button(settingsPage,"保存点 2 站位",.5,202,.5)
local shopSave=button(settingsPage,"保存商店站位",0,248,.5)
local positionInfo=button(settingsPage,"查看站位",.5,248,.5)
local equipBtn=button(settingsPage,"装备鱼竿",0,294,.5)
local selectBtn=button(settingsPage,"切换所选鱼饵",.5,294,.5)
local afkBtn=button(settingsPage,"AFK：开",0,340,.5)
local copy=button(settingsPage,"复制诊断",.5,340,.5)
local afkInfo=text(settingsPage,"F13 随机10–18分钟；后台效果待验证。",390,36)
text(settingsPage,"补饵与出售按分钟定时；低库存开关固定补3600。",436,64)
text(settingsPage,"购买接口",516,24)
local pathBox=box(settingsPage,"FishingService.RF.BuyBait",0,546,1)
local checkPath=button(settingsPage,"检查接口",0,592,1)
text(settingsPage,"当前点水面目标 XYZ（岸边站位另存）",640,26)
local xyz={};for i=1,3 do xyz[i]=box(settingsPage,tostring(Core.points[1][i]),(i-1)/3,674,1/3) end
local release=button(settingsPage,"核对后解除异常保护",0,724,1)
local report=Instance.new("TextBox");report.Position=UDim2.fromOffset(6,778);report.Size=UDim2.new(1,-12,0,210)
report.MultiLine=true;report.TextWrapped=true;report.TextEditable=false;report.ClearTextOnFocus=false
report.TextColor3=Color3.fromRGB(170,190,204);report.BackgroundColor3=Color3.fromRGB(20,29,42);report.TextSize=11
report.TextXAlignment=Enum.TextXAlignment.Left;report.TextYAlignment=Enum.TextYAlignment.Top
report.Text="诊断按需生成";report.Parent=settingsPage
local status=text(frame,"就绪 · 先传送，再钓鱼",0,52)
status.Position=UDim2.new(0,14,1,-60);status.Size=UDim2.new(1,-28,0,48)
status.TextSize=12;status.TextColor3=Color3.fromRGB(143,166,185)
round(frame,16);round(dockStop,9)
for _,page in pairs(pages) do
    for _,obj in ipairs(page:GetChildren()) do
        if obj:IsA("GuiButton") or obj:IsA("TextBox") then round(obj,9) end
    end
end
for _,b in ipairs({settingsBtn,mini,close,tabs[1],tabs[2],tabs[3]}) do round(b,9) end
for _,o in ipairs(sale:GetChildren())do
 if o:IsA("GuiObject")and o.Position.Y.Offset>=90 then o.Position=UDim2.new(o.Position.X.Scale,o.Position.X.Offset,0,o.Position.Y.Offset+44)end
end
sale.CanvasSize=UDim2.fromOffset(0,390)
local popup
local popupConnections={}
local function closePopup()
    for _,connection in ipairs(popupConnections) do connection:Disconnect() end
    table.clear(popupConnections)
    if popup then popup:Destroy();popup=nil end
end
local function popupList(anchor,multi)
    closePopup();popup=Instance.new("Frame");popup.BackgroundColor3=Color3.fromRGB(23,36,49);popup.ZIndex=100
    popup.Position=UDim2.new(0,6,0,anchor.Position.Y.Offset+42);popup.Size=UDim2.new(1,-12,0,184);popup.Parent=anchor.Parent
    round(popup,10)
    for i,id in ipairs(Core.baits) do
        local row=button(popup,(multi and (state.buy[id] and "✓ " or "□ ") or "")..id,0,(i-1)*44,1);row.ZIndex=101
        table.insert(popupConnections,row.Activated:Connect(function()
            if state.busy then return end
            if multi then state.buy[id]=not state.buy[id];row.Text=(state.buy[id] and "✓ " or "□ ")..id
            else state.bait=id;baitBtn.Text="鱼饵 · "..id.."  ▾";closePopup() end
        end))
    end
end
local minimized=false
local function fit()
    if state.closed then return end
    local v=host.AbsoluteSize;if v.X<40 or v.Y<90 then return end
    frame.Size=UDim2.fromOffset(math.max(1,math.min(minimized and 220 or 460,v.X-16)),minimized and 54 or math.min(540,v.Y-16))
    if minimized then frame.Position=UDim2.fromOffset(math.max(0,v.X-frame.Size.X.Offset-8),8)
    else frame.Position=UDim2.fromOffset(math.max(0,(v.X-frame.Size.X.Offset)/2),math.max(0,(v.Y-frame.Size.Y.Offset)/2)) end
    title.Text=minimized and "S0L" or "S0L  /  FISHING"
    title.Size=minimized and UDim2.fromOffset(56,44) or UDim2.new(1,-148,0,44)
    settingsBtn.Visible=not minimized;dockStop.Visible=minimized
    version.Visible=not minimized
end
track(host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit));fit()
state.panelRevision=0
local function setMinimized(value,manual)
    if manual then state.panelRevision+=1 end
    if value==minimized then return end
    if value then
        state.expandedPosition=frame.Position
        local focused=UIS:GetFocusedTextBox()
        if focused and focused:IsDescendantOf(gui) then pcall(function()focused:ReleaseFocus()end) end
    end
    minimized=value
    scroll.Visible=not value;tabbar.Visible=not value;status.Visible=not value
    fit()
    if not value and state.expandedPosition then
        local p=state.expandedPosition;local size=host.AbsoluteSize
        frame.Position=UDim2.fromOffset(math.max(0,math.min(size.X-frame.Size.X.Offset,p.X.Offset)),math.max(0,math.min(size.Y-frame.Size.Y.Offset,p.Y.Offset)))
    end
end

progress=function(message)
    state.phase=message
    if not state.closed and status.Text~=message then status.Text=message end
end
local function config(kind)
    local fishJob=kind=="one" or kind=="fish"
    local buying=kind=="buy" or kind=="low" or (fishJob and state.autoBuy)
    local c={timedMaintenance=true,mode="native",rate=tonumber(rateBox.Text),startPoint=state.pointIndex,points={table.clone(state.pointTargets[1]),table.clone(state.pointTargets[2])},
        rotate=state.rotate,every=tonumber(routeEvery.Text),moveToPoint=true,
        stands={state.stands[1],state.stands[2]},shopTravel=true,shopPoint=state.shopPoint,
        threshold=5,purchasePath=pathBox.Text,
        rod="CrystalRod",bait=state.bait,point={},delay=7,goldTarget=tonumber(goldBox.Text),
        batches=kind=="low" and 144 or tonumber(batchesBox.Text),buy=kind=="low" and {[state.bait]=true} or table.clone(state.buy),autoBuy=state.autoBuy,autoSell=state.autoSell,
        merchant=true,sellInterval=Core.minutesSeconds(sellInterval.Text),rarities=table.clone(state.rarities)}
    for i=1,3 do c.point[i]=tonumber(xyz[i].Text) end
    -- Validate fields used by this action; unrelated hidden settings must not block it.
    if not fishJob then c.goldTarget=0;c.delay=7;c.rate=3;c.every=1;c.sellInterval=60 end
    if not buying then c.batches=1;c.purchasePath="FishingService.RF.BuyBait" end
    if not (fishJob and c.autoBuy) then c.threshold=5 end
    if fishJob and c.mode=="native" then c.delay=7 end
    if fishJob and c.mode=="rpc" then c.rate=3 end
    if not (fishJob and c.autoSell) then c.sellInterval=60 end
    if not (fishJob and c.rotate) then c.every=1 end
    if kind=="buy" or kind=="sell" or kind=="low" then c.point=table.clone(Core.points[1]) end
    local ok,why=Core.validConfig(c);if not ok then return nil,why end
    if not Core.integer(c.rate,1,60) then return nil,"点击频率须为1–60整数" end
    if not Core.integer(c.every,1,10000) then return nil,"换点轮数须为1–10000整数" end
    if not Core.integer(c.threshold,0,100000) then return nil,"补饵阈值须为0–100000整数" end
    if not Core.validRemotePath(c.purchasePath) then return nil,"购买路径格式应为Service.RF.Method" end
    if fishJob or kind=="goto" then
        c.points[c.startPoint]=table.clone(c.point)
        state.pointTargets[c.startPoint]=table.clone(c.point)
    end
    return c
end
local function sellTransaction(c)
    if Bridge.maintenanceGate and not Bridge.maintenanceGate()then return false,"出售前已停止"end
    if shared.__AutomationSellOwner or shared.__AutomationSellPending or shared.__AutomationSellReview then return false,"已有出售事务或未核对出售保护" end
    if not player:FindFirstChild("Inventory") then return false,"Inventory未同步，未出售" end
    local planned=Core.saleBatch(entries(),c.rarities,math.huge)
    if #planned==0 then log("宠物筛选","本地Inventory无符合条件条目；请使用预览查看字段");return true,0 end
    local plan={};for _,id in ipairs(planned) do plan[id]=true end
    log("出售计划","初始候选="..#planned.."；50只/请求，先到商人再逐批复查")
    if shared.__AutomationSellOwner or shared.__AutomationSellPending or shared.__AutomationSellReview then return false,"其他出售任务已开始" end
    if Bridge.captureRequested and Bridge.maintenanceGate and not Bridge.maintenanceGate()then return false,"出售扫描后已停止"end
    local token={};shared.__AutomationSellOwner=token
    local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid")
    local saved=root and root.CFrame;local walk=hum and hum.WalkSpeed
    local moved=false
    local function alive()return root and root.Parent and hum and hum.Health>0 and player.Character==char end
    local function stable(target,seconds,honorStop)
        local deadline,since=os.clock()+6,nil
        while os.clock()<deadline do
            if not alive() or (honorStop and cancelled()) then return false end
            if (root.Position-target).Magnitude<=8 then since=since or os.clock();if os.clock()-since>=seconds then return true end else since=nil end
            task.wait(.1)
        end
        return false
    end
    local ok,success,detail=pcall(function()
        if cancelled() then return false,"已停止，未移动或出售" end
        if c.merchant then
            if not alive() then return false,"角色不可用，未出售" end
            if progress then progress("正在前往 Sell 商人…") end
            local destination=CFrame.new(13.515789985656738,5.230930805206299,-0.9725987911224365)
            moved=true;hum.WalkSpeed=0;root.CFrame=destination
            if not stable(destination.Position,1.5,true) then return false,"商人附近位置未稳定，未出售" end
        end
        local saleEnv=table.clone(env)
        saleEnv.entries=function()
            local list={}
            for _,entry in ipairs(entries()) do if plan[entry.uuid] then table.insert(list,entry) end end
            return list
        end
        local removed=0
        while not cancelled() do
            local yes,count=Core.sell(saleEnv,c.rarities)
            if not yes then return false,count end
            if count==0 then return true,removed end
            removed+=count
        end
        return false,"已停止后续出售；已观测移除="..removed
    end)
    if moved then
        local restoreOK,returned=pcall(function()
            if not alive() then return false end
            if progress then progress("出售结束，返回钓鱼位置…") end
            root.CFrame=saved;return stable(saved.Position,2,false)
        end)
        if hum and hum.Parent then pcall(function()hum.WalkSpeed=walk end) end
        log("回位",restoreOK and returned and "客户端位置已稳定；不是服务器坐标回执" or "回位未确认")
        if not restoreOK or not returned then success=false;detail="回位未确认，已停止";review() end
    end
    if shared.__AutomationSellOwner==token then shared.__AutomationSellOwner=nil end
    if not ok then review();return false,"出售异常："..tostring(success) end
    if not success and lease.review then shared.__AutomationSellReview=true end
    return success,detail
end
purchaseTransaction=function(c,remaining,lowOnly)
    if Bridge.maintenanceGate and not Bridge.maintenanceGate()then return false,"补饵前已停止"end
    local travel=c.shopTravel and Core.needsPurchase(env,c,remaining,lowOnly)
    if not travel then return Core.purchase(env,c,remaining,lowOnly) end
    if state.castOutstanding or lease.pending then return false,"回合/请求未完成，不能去商店" end
    if not c.shopPoint then return false,"请先保存鱼饵商店站位" end
    local char,root=actor()
    if not char then return false,"角色不可用，未购买" end
    local saved=root.CFrame
    local ok,result,detail=pcall(function()
        if progress then progress("正在前往鱼饵商店…") end
        local arrived,why=moveStable(c.shopPoint,true)
        if not arrived then return false,why end
        return Core.purchase(env,c,remaining,lowOnly)
    end)
    local restored,returned=pcall(function()
        if player.Character~=char or not root.Parent then return false end
        if progress then progress("补给结束，返回原位置…") end
        return moveStable(saved,false)
    end)
    if not restored or not returned then review();return false,"购买后回位未确认，已停止" end
    log("购买回位","客户端原位置已稳定")
    if not ok then review();return false,"购买异常："..tostring(result) end
    return result,detail
end

-- Try actual calls, not only object construction. The same backend owns down/up.
-- Down/up ownership is transactional. Only duplicate-state errors are normalized.
local function inputBackend()
 if state.inputRouter then return state.inputRouter,"VirtualInput"end
 local candidates={}
 local function add(name,send)table.insert(candidates,{name=name,send=send})end
 local ok,value=pcall(function()return UIS:CreateVirtualInput()end)
 if ok and value then
  pcall(function()value.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets end)
  local input=value
  add("VirtualInput",function(p,down)input:SendMouseButton(p,Enum.UserInputType.MouseButton1,down,0)end)
 end
 local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
 if got and vim then add("VirtualInputManager",function(p,down)
  local inset=game:GetService("GuiService"):GetGuiInset()
  vim:SendMouseButtonEvent(p.X+inset.X,p.Y+inset.Y,0,down,game,0)
 end)end
 state.inputDiagnostics={touch=UIS.TouchEnabled,keyboard=UIS.KeyboardEnabled,available={},errors={},recoveries=0}
 for _,c in ipairs(candidates)do table.insert(state.inputDiagnostics.available,c.name)end
 if #candidates==0 then return nil,"没有可用输入接口"end
 local function duplicate(err)return tostring(err):lower():find("duplicate button state",1,true)~=nil end
 local router={active=nil,point=nil}
 function router:releaseOwned()
  if not self.active then return true end
  local yes,why=pcall(self.active.send,self.point,false)
  if yes or duplicate(why)then
   if not yes then state.inputDiagnostics.recoveries+=1 end
   self.active=nil;self.point=nil;return true
  end
  state.inputDiagnostics.errors[self.active.name]=Core.clip(why,180)
  return false,why
 end
 function router:SendMouseButton(point,_,down)
  if not down then
   local yes,why=self:releaseOwned();if not yes then error(tostring(why))end;return
  end
  if self.active then
   local yes,why=self:releaseOwned()
   if not yes then error("按键释放调用失败："..tostring(why))end
  end
  for _,c in ipairs(candidates)do
   local yes,why=pcall(c.send,point,true)
   if not yes and duplicate(why)then
    -- Recover on this backend. Do not mix a held button with another backend.
    local released,releaseWhy=pcall(c.send,point,false)
    if not released and not duplicate(releaseWhy)then
     self.active=c;self.point=point
     error("按键状态恢复失败："..tostring(releaseWhy))
    end
    state.inputDiagnostics.recoveries+=1
    yes,why=pcall(c.send,point,true)
    if not yes then
     -- Retry did not establish a known down state; finish cleanup before returning.
     self.active=c;self.point=point
     local cleared,clearWhy=self:releaseOwned()
     if not cleared then error(tostring(clearWhy))end
     error("输入状态尚未稳定："..tostring(why))
    end
   end
   if yes then self.active=c;self.point=point;state.inputDiagnostics.selected=c.name;return end
   state.inputDiagnostics.errors[c.name]=Core.clip(why,180)
  end
  error("所有输入接口均调用失败，请查看执行器错误")
 end
 function router:Release()
  local yes,why=self:releaseOwned();if not yes then error(tostring(why))end
 end
 state.inputRouter=router
 return router,"VirtualInput"
end

-- MOUSE_STATE_BEGIN
local function sendLeftClick(position,backend,kind)
    if not backend then return false,"缺少输入后端" end
    if cancelled() then return false,"已停止输入",true end
    if state.mouseSending then return false,"等待上一组输入释放",true end
    if (state.userTouchCount or 0)>0 then return false,"用户触摸操作中，暂停自动输入",true end
    local queried,held=pcall(function()return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)end)
    if queried and held then return false,"等待用户松开鼠标",true end
    local screenPosition=position
    if kind=="VirtualInputManager" then
        local ok,inset=pcall(function()return game:GetService("GuiService"):GetGuiInset()end)
        if not ok then return false,"无法确认GUI偏移" end
        screenPosition=position+inset
    end
    local function duplicate(err)return tostring(err):lower():find("duplicate button state",1,true)~=nil end
    local function send(down)
        if kind=="VirtualInput" then backend:SendMouseButton(position,Enum.UserInputType.MouseButton1,down,0)
        else backend:SendMouseButtonEvent(screenPosition.X,screenPosition.Y,0,down,game,0) end
    end
    state.mouseSending=true
    local owner={send=send,down=false,released=false}
    state.mouseOwner=owner
    local downOK,downError=pcall(send,true)
    if not downOK then
        state.mouseSending=false;if state.mouseOwner==owner then state.mouseOwner=nil end
        if duplicate(downError) then return false,"等待按键状态恢复",true end
        return false,tostring(downError)
    end
    owner.down=true
    if not cancelled() then task.wait(.01) end
    local upOK,upError=true,nil
    if not owner.released then
        owner.released=true;owner.down=false
        upOK,upError=pcall(send,false)
        if not upOK and not duplicate(upError) then pcall(send,false) end
    end
    state.mouseSending=false;if state.mouseOwner==owner then state.mouseOwner=nil end
    if not upOK and not duplicate(upError) then return false,tostring(upError) end
    return true,"已发送原生点击"
end

-- MOUSE_STATE_END


local function visibleAt(obj,point)
    if not obj:IsA("GuiObject") then return false end
    local node=obj
    while node and node~=playerGui do
        if node:IsA("GuiObject") and node.Visible==false then return false end
        if node:IsA("LayerCollector") and node.Enabled==false then return false end
        node=node.Parent
    end
    local p,z=obj.AbsolutePosition,obj.AbsoluteSize
    return p and z and z.X>0 and z.Y>0 and point.X>=p.X and point.X<p.X+z.X and point.Y>=p.Y and point.Y<p.Y+z.Y
end
local function blocksPoint(obj,point)
    local visible=visibleAt(obj,point)
    return Core.guiBlocks({visible=visible,inside=visible,ownPanel=obj==frame or (Bridge.rootFrame~=nil and (obj==Bridge.rootFrame or obj:IsDescendantOf(Bridge.rootFrame))),
        button=obj:IsA("GuiButton"),textbox=obj:IsA("TextBox")})
end
local function objectsAt(point)
    local ok,objects=pcall(function()return playerGui:GetGuiObjectsAtPosition(point.X,point.Y)end)
    if not ok then return nil,"无法读取点击位置的控件信息" end
    return objects
end
equipUsingHotbar=function()
    local holder=child(child(playerGui,"ToolBar"),"Holder")
    local target=child(child(child(holder,"Tool:CrystalRod"),"Background"),"Button")
    if not target or not target:IsA("GuiButton") then return false,"请先在游戏中拿出CrystalRod" end
    local point=target.AbsolutePosition+target.AbsoluteSize/2
    if not visibleAt(target,point) then return false,"鱼竿快捷栏不可见，请手动装备" end
    local objects,why=objectsAt(point)
    if not objects then return false,why end
    local found=false
    for _,obj in ipairs(objects) do
        if obj==target or obj:IsDescendantOf(target) then found=true;break end
        if blocksPoint(obj,point) then return false,"鱼竿按钮上有其他可交互控件，请关闭该窗口或手动装备" end
    end
    if not found then return false,"未命中鱼竿按钮，请在游戏快捷栏手动装备一次" end
    local backend,kind=inputBackend()
    local clicked,message=sendLeftClick(point,backend,kind)
    if not clicked then return false,message end
    local char=player.Character
    for _=1,20 do
        if not waitChecked(.1) or player.Character~=char then return false,"装备期间已停止或角色变化" end
        if rodEvidence(char) then return true end
    end
    return false,"已点击鱼竿按钮，但尚未观察到装备证据"
end
local function chooseGamePoint()
    if UIS:GetFocusedTextBox() then return nil,"请先结束文字输入" end
    local camera=workspace.CurrentCamera
    if not camera then return nil,"缺少相机" end
    local size=camera.ViewportSize
    if size.X<100 or size.Y<100 then return nil,"视口过小" end
    local candidates={}
    if state.clickPoint then table.insert(candidates,state.clickPoint) end
    -- Prefer the game center after auto-folding; only actual controls veto a point.
    for _,fraction in ipairs({{.5,.55},{.5,.45},{.65,.55},{.35,.55},{.8,.5},{.2,.5},{.5,.75},{.5,.25},{.94,.62},{.07,.42},{.5,.12},{.5,.9}}) do
        table.insert(candidates,Vector2.new(math.floor(size.X*fraction[1]),math.floor(size.Y*fraction[2])))
    end
    local reasons={}
    for _,point in ipairs(candidates) do
        if point.X>=0 and point.X<size.X and point.Y>=0 and point.Y<size.Y then
            local objects,why=objectsAt(point)
            if not objects then return nil,why end
            local blocked=false
            for _,obj in ipairs(objects) do
                if blocksPoint(obj,point) then
                    blocked=true
                    if #reasons<2 then table.insert(reasons,obj.Name.." ["..obj.ClassName.."]") end
                    break
                end
            end
            if not blocked then state.clickPoint=point;state.lastBlockers=nil;return point end
        end
    end
    state.clickPoint=nil;state.lastBlockers=table.concat(reasons,", ")
    return nil,"点击位置有按钮或输入框："..state.lastBlockers.."；请关闭背包/商店窗口"
end

env.now=os.clock;env.wait=task.wait
env.nativeRate=function()return state.liveRate or 10 end
env.nativeBegin=function()
    local backend,kind=inputBackend()
    if not backend then return false,kind end
    state.nativeBackend=backend;state.nativeKind=kind
    if progress then progress("点"..tostring(state.activePoint).." · 原生钓鱼中，等待真实渔获") end
    return true
end
env.nativeValid=function()
    local char,root=actor()
    if not char or char~=state.sessionCharacter then return false,"角色已变化" end
    if os.clock()>=(state.rodCheckAt or 0) then
        state.rodCheckAt=os.clock()+.25
        if not rodEvidence(char)then
            local repaired=false
            for _=1,3 do
                if cancelled()then return false,"已停止"end
                local ok=ensureRod();if ok and rodEvidence(char)then repaired=true;break end
                task.wait(.3)
            end
            if not repaired then return false,"鱼竿重新装备未确认，暂停本轮"end
        end
    end
    if state.nativeDestination and (root.Position-state.nativeDestination.Position).Magnitude>12 then return false,"已离开钓鱼点或被回拉" end
    if shared.__AutomationSellOwner or shared.__AutomationSellPending then return false,"其他出售正在进行" end
    return true
end
env.nativeClick=function()
    local point,why=chooseGamePoint()
    if not point then if progress then progress(why) end;return false,why,true end
    local ok,message,retry=sendLeftClick(point,state.nativeBackend,state.nativeKind)
    if ok then
        state.nativeClicks+=1
        state.clickSamples=state.clickSamples or {}
        table.insert(state.clickSamples,os.clock())
        while #state.clickSamples>128 do table.remove(state.clickSamples,1) end
    end
    return ok,message,retry
end

local runDueMaintenance
local function launch(kind)
    state.launchAccepted=false
    if state.closed then return end
    if state.inputRouter then
        local released,why=pcall(function()state.inputRouter:Release()end)
        if not released then status.Text="输入释放未确认："..tostring(why);return end
    end
    if Bridge.blockFish then local why=Bridge.blockFish(kind);if why then status.Text=why;return end end
    if state.busy then status.Text="当前任务进行中；请先停止，再执行另一项操作";return end
    if shared.__AutomationSellOwner or shared.__AutomationSellPending then status.Text="其他出售事务仍在处理中，未启动";return end
    local c,why=config(kind);if not c then status.Text=why;return end
    if game.PlaceId~=107425294201013 then status.Text="PlaceId不匹配，未发请求";return end
    if lease.pending or lease.review then status.Text="上一请求在途或需核对，未发请求";return end
    if kind=="buy" and not resolvePurchasePath(c.purchasePath) then status.Text="购买RemoteFunction不存在："..c.purchasePath.."；可修改购买路径";return end
    if kind=="one" or kind=="fish" then state.liveRate=c.rate end
    state.purchasePath=c.purchasePath;state.sessionCharacter=player.Character
    dockStop.Text="停止";state.nativeRoundPending=false
    state.launchAccepted=true
    state.jobKind=kind;state.lastConfig=c;state.busy=true;state.stop=false;state.queuedPoint=nil;closePopup()
    local panelRevision=state.panelRevision
    local autoFold=not Bridge.unified and (kind=="one" or kind=="fish") and c.mode=="native" and not minimized
    if autoFold then setMinimized(true,false) end
    task.spawn(function()
        local ok,result,detail=pcall(function()
            local remaining={}
            if kind=="maintenance" then return runDueMaintenance() end
            if kind=="buy" then local yes,why=purchaseTransaction(c,remaining,false);return yes,yes and "购买请求计划已完成（库存观测见诊断）" or why end
            if kind=="sell" then local yes,count=sellTransaction(c);return yes,yes and (tostring(count).."个UUID移除已观测") or count end
            if kind=="goto" then
                local yes,message=moveFishingPoint(c,c.startPoint)
                return yes,yes and "已到钓鱼点；尚未开始钓鱼" or message
            end
            state.catches,state.gold=0,0;state.clickSamples={} 
            local startGold=player:GetAttribute("Fish_GoldenChest")
            if c.goldTarget>0 and not Core.finite(startGold) then return false,"缺少黄金计数字段，未启动" end
            local completed,routeStart=0,c.startPoint
            repeat
                if state.queuedPoint then
                    routeStart=state.queuedPoint;completed=0;state.queuedPoint=nil
                end
                if Bridge.boundary then
                    local handed,reason=Bridge.boundary()
                    if not handed then return false,reason end
                end
                local index=Core.routeIndex(completed,routeStart,c.every,c.rotate)
                c.point=table.clone(c.points[index]);state.activePoint=index
                local arrived,message=moveFishingPoint(c,index)
                if not arrived then return false,message end
                log("钓鱼点","点"..index.."；水面目标="..Core.describe(c.point))
                local success,outcome
                if c.mode=="native" then success,outcome=Core.nativeRound(env,c,remaining)
                else success,outcome=Core.cycle(env,c,remaining) end
                if not success then return false,outcome end
                state.catches+=outcome.delta or 1;completed+=1
                local nowGold=player:GetAttribute("Fish_GoldenChest")
                if Core.finite(startGold) and Core.finite(nowGold) then
                    if nowGold<startGold+state.gold then review();return false,"黄金计数回退，停止" end
                    state.gold=nowGold-startGold
                end

                status.Text=string.format("点%d；渔获+%d；黄金字段+%d；%s",index,state.catches,state.gold,outcome.label or outcome.reward.Name)
                log("结算",status.Text)
                if cancelled() or kind=="one" or (c.goldTarget>0 and state.gold>=c.goldTarget) then return true,"本轮/目标完成" end
                if Bridge.boundary then
                    local handed,reason=Bridge.boundary()
                    if not handed then return false,reason end
                end
                local maintained,why=runDueMaintenance()
                if not maintained then return false,why end
            until not waitChecked(.15)
            return true,"已停止后续请求"
        end)
        -- pcall需要保留业务的第二返回值，不让错误原因丢失。
        state.busy=false
        if autoFold and not state.closed and state.panelRevision==panelRevision then setMinimized(false,false) end
        if not ok then review();status.Text="异常："..tostring(result);log("异常",result)
        elseif not state.closed then
            status.Text=(result and "完成：" or "已暂停：")..tostring(detail)
            log(result and "任务完成" or "任务暂停",status.Text)
        end
        if Bridge.fishFinished then Bridge.fishFinished(status.Text,ok and result==true)end
    end)
end
local function lowRefillDue()
    if not state.lowRefillEnabled then return false end
    local id=state.bait
    local stock=player:GetAttribute("Bait_"..id)
    if not Core.finite(stock) or stock<0 then return false end
    if stock>=100 then state.lowArmed[id]=true;return false end
    return state.lowArmed[id]~=false
end
local function maintenanceDue()
    return lowRefillDue()
        or Core.timerDue(state.autoBuy,state.nextBuy,os.clock())
        or Core.timerDue(state.autoSell,state.nextSale,os.clock())
end
local function runMaintenanceImpl()
    if state.maintenanceBusy or state.closed or cancelled() then return true,"维护已停止" end
    state.maintenanceBusy=true
    local function finish(ok,reason)
        state.maintenanceBusy=false;state.purchaseContext=nil
        return ok,reason
    end
    if lowRefillDue() then
        local c,why=config("low")
        if not c then state.lowRefillEnabled=false;return finish(false,why) end
        local id=state.bait;state.lowArmed[id]=false
        state.purchaseContext="low"
        progress(id.."不足100，开始增加3600（144次×25）")
        local ok,detail=purchaseTransaction(c,{},false)
        state.purchaseContext=nil
        if not ok then state.lowRefillEnabled=false;return finish(false,detail) end
        log("低库存补充",id.."：144次X25请求已返回；实际到账见库存")
        if state.autoBuy then state.nextBuy=os.clock()+state.buySeconds end
    end
    if cancelled() then return finish(true,"已停止后续定时任务") end
    if Core.timerDue(state.autoBuy,state.nextBuy,os.clock()) then
        local c,why=config("buy")
        if not c then state.autoBuy=false;return finish(false,why) end
        state.purchaseContext="timed"
        local ok,detail=purchaseTransaction(c,{},false)
        state.purchaseContext=nil
        if not ok then state.autoBuy=false;return finish(false,detail) end
        state.nextBuy=os.clock()+state.buySeconds
        log("定时补饵","本次队列完成；下次间隔="..(state.buySeconds).."秒")
    end
    if cancelled() then return finish(true,"已停止后续定时任务") end
    if Core.timerDue(state.autoSell,state.nextSale,os.clock()) then
        local c,why=config("sell")
        if not c then state.autoSell=false;return finish(false,why) end
        local ok,count=sellTransaction(c)
        if not ok then state.autoSell=false;return finish(false,count) end
        state.nextSale=os.clock()+state.sellSeconds
        log("定时出售",tostring(count).."个移除已观测；下次间隔="..(state.sellSeconds).."秒")
    end
    return finish(true,"定时任务处理完成")
end

runDueMaintenance=function()
    local results=table.pack(pcall(runMaintenanceImpl))
    state.maintenanceBusy=false;state.purchaseContext=nil
    if not results[1] then
        state.autoBuy=false;state.autoSell=false;state.lowRefillEnabled=false
        review();return false,"定时任务异常："..tostring(results[2])
    end
    return table.unpack(results,2,results.n)
end
local function reportText()
 return string.format("v11 · 钓鱼%s · 渔获%d · 补饵%s · 出售%s",
  state.busy and"运行"or"停止",state.catches,tostring(state.lowRefillEnabled),tostring(state.autoSell))
end
local function stopJob()
    if state.inputRouter and state.inputRouter.Release then pcall(function()state.inputRouter:Release()end)end
    state.autoBuy=false;state.autoSell=false;state.lowRefillEnabled=false;state.nextBuy=nil;state.nextSale=nil
    state.stop=true;state.stopVersion=(state.stopVersion or 0)+1
    if state.releaseCaptureKey then
        local released,why=state.releaseCaptureKey()
        if not released then critical("capture-key-release",why)end
    end
    local owner=state.mouseOwner
    if owner and owner.down and not owner.released then
        owner.released=true;owner.down=false
        pcall(owner.send,false)
    end
    if state.castOutstanding then
        if state.lastConfig and state.lastConfig.mode=="native" then nativeReview() else review() end
    end
    dockStop.Text="已停";start.Text=state.busy and "正在结束…" or "开始钓鱼"
    status.Text="已停止后续点击/购买/出售；已发请求不能撤回，必要时正在回位"
end
local function cleanup()
    if state.closed then return end
    stopJob();state.closed=true
    local afkOwner=state.afkOwner
    if afkOwner and afkOwner.down then afkOwner.down=false;pcall(afkOwner.send,false)end
    state.afkOwner=nil
    if state.maintenanceTimer then pcall(task.cancel,state.maintenanceTimer);state.maintenanceTimer=nil end
    if state.uiTimer then pcall(task.cancel,state.uiTimer);state.uiTimer=nil end
    if state.afkTimer then pcall(task.cancel,state.afkTimer);state.afkTimer=nil end
    closePopup();for _,c in ipairs(state.connections) do c:Disconnect() end;table.clear(state.connections)
    if shared.__S0LFishingRPCV2Cleanup==cleanup then shared.__S0LFishingRPCV2Cleanup=nil end
    if gui.Parent then gui:Destroy() end
end
shared.__S0LFishingRPCV2Cleanup=cleanup
track(gui.Destroying:Connect(cleanup));track(close.Activated:Connect(cleanup))
track(mini.Activated:Connect(function()setMinimized(not minimized,true)end))
track(dockStop.Activated:Connect(stopJob))
local touches={}
track(UIS.InputBegan:Connect(function(input)
    if input.KeyCode==Enum.KeyCode.F8 then if not Bridge.unified then stopJob()end;return end
    if input.UserInputType==Enum.UserInputType.Touch and not touches[input] then
        touches[input]=true;state.userTouchCount=(state.userTouchCount or 0)+1
    end
end))
track(UIS.InputEnded:Connect(function(input)
    if touches[input] then touches[input]=nil;state.userTouchCount=math.max(0,(state.userTouchCount or 1)-1) end
end))
for i,b in ipairs({point1,point2}) do track(b.Activated:Connect(function()
    if state.busy then
        if state.jobKind=="fish" then state.queuedPoint=i;status.Text="已排队切换到点"..i.."，本轮结算后生效" end
        return
    end
    local current={};for j=1,3 do current[j]=tonumber(xyz[j].Text) end
    if Core.finite(current[1]) and Core.finite(current[2]) and Core.finite(current[3]) then state.pointTargets[state.pointIndex]=current end
    state.pointIndex=i;state.rotate=false
    for j=1,3 do xyz[j].Text=tostring(state.pointTargets[i][j]) end
    status.Text="已选水面目标点"..i.."；岸边站位="..(state.stands[i] and "已保存" or "未保存")
end)) end
track(baitBtn.Activated:Connect(function()if not state.busy then popupList(baitBtn,false) end end))
track(buyBtn.Activated:Connect(function()if not state.busy then if popup then closePopup() else popupList(buyBtn,true) end end end))
for name,b in pairs(rarityButtons) do track(b.Activated:Connect(function()if not state.busy then state.rarities[name]=not state.rarities[name];b.Text=(state.rarities[name] and "✓ " or "□ ")..name end end)) end
track(one.Activated:Connect(function()launch("one")end));track(start.Activated:Connect(function()launch("fish")end))
track(buyNow.Activated:Connect(function()launch("buy")end));track(sellNow.Activated:Connect(function()launch("sell")end));track(stop.Activated:Connect(stopJob))
track(preview.Activated:Connect(function()
    if state.busy then status.Text="先停止当前任务再预览";return end
    local count={Common=0,Rare=0,Epic=0,Legend=0,Mythic=0};local skips={};local samples={};local checked=0
    for _,e in ipairs(entries()) do
        checked+=1
        local a=e.attributes or {};local r=Core.canonicalRarity(a.Rarity)
        if Core.sellable(e) and state.rarities[r] then
            count[r]+=1
            if #samples<6 then table.insert(samples,e.uuid.." / "..tostring(a.PetName).." / "..r) end
        else
            local why=e.class~="Configuration" and "非Configuration"
                or (type(a.PetName)~="string" or a.PetName=="") and "缺PetName"
                or a.Placed==true and "已放置"
                or a.Placed~=false and "Placed未同步"
                or not r and "其他品质或Rarity缺失"
                or not state.rarities[r] and "品质未勾选"
                or "UUID或锁定收藏检查未通过"
            skips[why]=(skips[why] or 0)+1
        end
    end
    local result="扫描="..checked.."；候选="..Core.describe(count).."；跳过="..Core.describe(skips)
    status.Text=result
    log("宠物预览",result.."；"..table.concat(samples," | "))
end))

track(release.Activated:Connect(function()
    if state.busy or lease.pending or shared.__AutomationSellPending or shared.__AutomationSellOwner then status.Text="请求仍在途，不能解除";return end
    lease.review=false;shared.__AutomationSellReview=nil;state.castOutstanding=false
    if state.purchaseQueue and state.purchaseQueue.uncertain then
        state.purchaseQueue=nil
        status.Text="已核对并结束结果不明的旧计划；请填写实际剩余购买次数";return
    end
    status.Text="已解除；由你确认库存与游戏当前回合已核对"
end))
track(copy.Activated:Connect(function()
    report.Text=reportText()
    if type(setclipboard)=="function" and pcall(setclipboard,report.Text) then status.Text="报告已复制" else report.TextEditable=true;report:CaptureFocus();report.SelectionStart=1;report.CursorPosition=#report.Text+1 end
end))
log("启动","仅已知RPC签名；自动购买/出售默认关；暂无远距离成功与必出黄金的证明")

-- RPC v2.1 extras: explicit per-round routes and bait plan.
track(routeBtn.Activated:Connect(function()
    if state.busy then status.Text="先停止，再修改自动换点设置";return end
    state.rotate=not state.rotate;routeBtn.Text="轮换"
end))
for index,b in ipairs({saveStand1,saveStand2}) do
    track(b.Activated:Connect(function()
        if state.busy then return end
        local _,root=actor()
        if root then state.stands[index]=root.CFrame;status.Text="已保存点"..index.."岸边站位和朝向（本次面板会话）" end
    end))
end
track(shopSave.Activated:Connect(function()
    if state.busy then return end
    local _,root=actor()
    if root then state.shopPoint=root.CFrame;status.Text="已保存鱼饵商店站位和朝向" end
end))
track(checkPath.Activated:Connect(function()
    local remote=resolvePurchasePath(pathBox.Text)
    status.Text=remote and ("已找到RemoteFunction："..remote:GetFullName().."；尚未购买") or "未找到该购买接口，请核对完整路径"
end))
track(positionInfo.Activated:Connect(function()
    local function info(value)
        return value and Core.describe({value:GetComponents()}) or "未保存"
    end
    status.Text="岸边1="..info(state.stands[1]).."；岸边2="..info(state.stands[2]).."；商店="..info(state.shopPoint)
end))
track(equipBtn.Activated:Connect(function()
    if state.busy or state.closed then return end
    state.busy=true;state.stop=false;state.sessionCharacter=player.Character
    local revision=state.panelRevision;local folded=not minimized
    if folded then setMinimized(true,false) end
    task.spawn(function()
        local ok,result,why=pcall(ensureRod)
        state.busy=false
        if folded and not state.closed and state.panelRevision==revision then setMinimized(false,false) end
        if not state.closed then status.Text=ok and (result and "已观察到客户端鱼竿装备证据" or tostring(why)) or tostring(result) end
    end)
end))
track(selectBtn.Activated:Connect(function()
    if state.busy or state.closed or lease.pending or lease.review then return end
    state.busy=true;state.stop=false;state.sessionCharacter=player.Character
    local id=state.bait
    task.spawn(function()
        local ok,why=pcall(function()
            local reply,detail=invoke("SelectBait",table.pack(id))
            if not reply then error(detail,0) end
            if Core.rejected(reply) then error("服务器拒绝选饵："..Core.describe(reply),0) end
            for _=1,40 do
                if player:GetAttribute("SelectedBait")==id then return end
                if not waitChecked(.05) then error("选饵已停止",0) end
            end
            error("SelectedBait未同步确认，请核对",0)
        end)
        state.busy=false
        if not state.closed then status.Text=ok and ("已确认选饵："..id) or tostring(why);log("选饵",status.Text) end
    end)
end))
track(afkBtn.Activated:Connect(function()
    state.afkOn=not state.afkOn;state.afkNext=os.clock()+math.random(600,1080)
    afkBtn.Text=state.afkOn and "AFK：开" or "AFK：关"
end))
-- Capability-based AFK; successful API calls are not proof against disconnection.
state.afkStatus="等待空闲";state.afkBackend=nil;state.afkRetryAt=0;state.afkDue=false
state.afkRejected={}
local function afkDuplicate(value)
 local s=tostring(value):lower()
 return s:find("duplicate key state",1,true)or s:find("duplicate button state",1,true)
end
local function afkCandidates()
 local out={}
 local function keyboard()
  local ok,vi=pcall(function()return UIS:CreateVirtualInput()end)
  if ok and vi then table.insert(out,{name="VirtualInput F13",send=function(down)vi:SendKey(down,Enum.KeyCode.F13,false)end})end
  local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
  if got and vim then table.insert(out,{name="VirtualInputManager F13",send=function(down)vim:SendKeyEvent(down,Enum.KeyCode.F13,false,game)end})end
 end
 local function virtualUser()
  local ok,vu=pcall(function()return game:GetService("VirtualUser")end)
  if ok and vu then table.insert(out,{name="VirtualUser",send=function(down)
   local camera=workspace.CurrentCamera;local cf=camera and camera.CFrame or CFrame.new()
   if down then vu:CaptureController();vu:Button2Down(Vector2.zero,cf)else vu:Button2Up(Vector2.zero,cf)end
  end})end
 end
 if UIS.TouchEnabled and not UIS.KeyboardEnabled then virtualUser();keyboard()else keyboard();virtualUser()end
 return out
end
local function afkStep(atBoundary)
 if state.closed then return end
 if not state.afkOn then
  local owner=state.afkOwner
  if owner and owner.down then
   local ok=pcall(owner.send,false)
   if ok then owner.down=false;state.afkOwner=nil end
  end
  return
 end
 local now=os.clock()
 if now<(state.afkRetryAt or 0)or(not state.afkDue and now<state.afkNext)then return end
 if (state.busy and not atBoundary)or state.mouseSending or lease.pending or Bridge.catchPending()or Bridge.owner or Bridge.manualRequested
  or UIS:GetFocusedTextBox()or(state.userTouchCount or 0)>0 then
  state.afkStatus="等待当前操作结束";return
 end
 local pressed,held=pcall(function()return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)end)
 if pressed and held then state.afkStatus="等待用户松开按键";return end
 local owner=state.afkOwner
 if owner and owner.down then
  local ok=pcall(owner.send,false)
  if not ok then state.afkStatus="等待旧输入释放";state.afkRetryAt=now+60;return end
  owner.down=false;state.afkOwner=nil
 end
 local cached=state.afkBackend
 local candidates=cached and{cached}or afkCandidates()
 for _,backend in ipairs(candidates)do
  if (state.afkRejected[backend.name]or 0)>now then continue end
  local ok,why=pcall(backend.send,true)
  if not ok and afkDuplicate(why)then
   local released,releaseWhy=pcall(backend.send,false)
   if not released and not afkDuplicate(releaseWhy)then
    state.afkOwner={send=backend.send,down=true};state.afkStatus="等待重复输入释放";state.afkRetryAt=now+60;return
   end
   -- Retry on the next scheduler pass after clearing the stale held state.
   state.afkBackend=nil;state.afkDue=true;state.afkRetryAt=now+1;return
  end
  if ok then
   owner={send=backend.send,down=true};state.afkOwner=owner
   local released,releaseWhy=pcall(backend.send,false)
   if not released then
    state.afkStatus="输入释放失败";state.afkRetryAt=now+60
    critical("afk-release",releaseWhy);return
   end
   owner.down=false;state.afkOwner=nil;state.afkBackend=backend
   state.afkStatus="已发送 · "..backend.name;state.afkDue=false;state.afkRetryAt=0
   state.afkLastSent=now;state.afkIdleAtSend=state.afkIdleSeconds
   state.afkNext=now+math.random(600,720);afkInfo.Text=state.afkStatus;return
  end
  state.afkBackend=nil
  if cached then
   for _,fallback in ipairs(afkCandidates())do
    if fallback.name~=cached.name then table.insert(candidates,fallback)end
   end
   cached=nil
  end
 end
 -- Keep the requested switch on; retry capabilities later instead of disabling AFK.
 state.afkStatus="无可用输入后端，稍后重试";state.afkDue=false
 state.afkRetryAt=now+60;state.afkNext=now+60
 afkInfo.Text=state.afkStatus;critical("afk-unavailable",state.afkStatus)
end
local idleOK,idled=pcall(function()return player.Idled end)
if idleOK and idled then track(idled:Connect(function(seconds)
 if not state.closed and state.afkOn then
  local now=os.clock()
  if type(seconds)=="number"then
   if state.afkBackend and state.afkLastSent and state.afkIdleAtSend
    and now-state.afkLastSent>=15 and seconds>state.afkIdleAtSend+10 then
    state.afkRejected[state.afkBackend.name]=now+600
    state.afkBackend=nil;state.afkRetryAt=0;state.afkStatus="空闲计时仍增长，切换后端"
   end
   state.afkIdleSeconds=seconds
  end
  state.afkDue=true
 end
end))end
local function afkTick()
 if state.closed then return end
 afkStep()
 if not state.closed then state.afkTimer=task.delay(1,afkTick)end
end
state.afkTimer=task.delay(1,afkTick)

local function showPage(key)
    closePopup();state.page=key
    for name,page in pairs(pages) do page.Visible=not minimized and name==key end
    for i,name in ipairs({"fish","supply","sale"}) do
        tabs[i].BackgroundColor3=name==key and Color3.fromRGB(45,79,80) or Color3.fromRGB(30,42,57)
    end
end
for i,key in ipairs({"fish","supply","sale"}) do track(tabs[i].Activated:Connect(function()showPage(key)end)) end
track(settingsBtn.Activated:Connect(function()showPage(state.page=="settings" and "fish" or "settings")end))
track(gotoBtn.Activated:Connect(function()launch("goto")end))
local lastUI=""
local function uiTick()
    if state.closed then return end
    local signature=table.concat({state.page,tostring(state.busy),state.bait,tostring(state.pointIndex),tostring(state.rotate),tostring(state.catches),tostring(state.gold),tostring(state.nativeClicks),tostring(state.autoBuy),tostring(state.autoSell),tostring(state.afkOn),tostring(state.lowRefillEnabled)},"|")
    if signature~=lastUI then
        lastUI=signature
        start.Text=state.busy and (state.stop and "正在结束…" or "运行中…") or "开始钓鱼"
        baitBtn.Text="鱼饵 · "..state.bait.."  ▾"
        autoBuyBtn.Text=state.autoBuy and "定时补饵：开" or "定时补饵：关"
        autoSell.Text=state.autoSell and "定时删除：开" or "定时删除：关"
        lowRefillBtn.Text=state.lowRefillEnabled and "不足100 → 补3600：开" or "不足100 → 补3600：关"
        local mint=Color3.fromRGB(45,79,80);local base=Color3.fromRGB(30,42,57)
        point1.BackgroundColor3=not state.rotate and state.pointIndex==1 and mint or base
        point2.BackgroundColor3=not state.rotate and state.pointIndex==2 and mint or base
        routeBtn.BackgroundColor3=state.rotate and mint or base
    end
    local recent=0
    for _,stamp in ipairs(state.clickSamples or {}) do if os.clock()-stamp<=1 then recent+=1 end end
    local metricText=string.format("渔获 %d  黄金 %d  输入 %d次/秒",state.catches,state.gold,recent)
    metrics.TextSize=17
    if metrics.Text~=metricText then metrics.Text=metricText end
    local selected=0;for _,id in ipairs(Core.baits) do if state.buy[id] then selected+=1 end end
    local q=state.purchaseQueue
    local buyText="传送到商店并购买"
    if q and q.kind=="manual" then
        if q.status=="running" then buyText="购买中 "..q.sent.."/"..q.total
        elseif q.status=="paused" and not q.uncertain then buyText="继续购买 "..q.sent.."/"..q.total end
    end
    if buyNow.Text~=buyText then buyNow.Text=buyText end
    local buyLabel="购买已选 "..selected.." 种  ▾"
    if buyBtn.Text~=buyLabel then buyBtn.Text=buyLabel end
    local amount=player:GetAttribute("Bait_"..state.bait)
    local stock=state.bait.." 库存："..(Core.finite(amount) and tostring(amount) or "未同步，低库存补充等待")
        .."\n补饵 "..Core.countdown(state.autoBuy,state.nextBuy,os.clock()).." | 出售 "..Core.countdown(state.autoSell,state.nextSale,os.clock())
    if stockInfo.Text~=stock then stockInfo.Text=stock end
    if not Bridge.unified then state.uiTimer=task.delay(.5,uiTick)end
end
uiTick()
-- Exactly three drag listeners, no new connections per gesture.
local dragging,dragAt,dragOrigin,dragPointer=false,nil,nil,nil
track(title.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        if dragging then return end
        dragging=true;dragAt=input.Position;dragOrigin=frame.Position;dragPointer=input
    end
end))
track(UIS.InputChanged:Connect(function(input)
    if dragging and (input==dragPointer or input.UserInputType==Enum.UserInputType.MouseMovement) then
        local delta=input.Position-dragAt
        local size=host.AbsoluteSize;local panel=frame.AbsoluteSize
        frame.Position=UDim2.fromOffset(math.max(0,math.min(size.X-panel.X,dragOrigin.X.Offset+delta.X)),math.max(0,math.min(size.Y-panel.Y,dragOrigin.Y.Offset+delta.Y)))
    end
end))
track(UIS.InputEnded:Connect(function(input)
    if input==dragPointer or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false;dragPointer=nil end
end))
showPage("fish")
local function applyMinutes(box,key,nextKey)
    local seconds=Core.minutesSeconds(box.Text)
    if not seconds then
        box.Text=tostring(state[key]);status.Text="间隔请填写大于0的秒数，例如30、60、1800";return false
    end
    state[key]=seconds
    local enabled=key=="buySeconds" and state.autoBuy or key=="sellSeconds" and state.autoSell
    if enabled then state[nextKey]=os.clock()+seconds end
    return true
end
track(buyMinutes.FocusLost:Connect(function()applyMinutes(buyMinutes,"buySeconds","nextBuy")end))
track(sellInterval.FocusLost:Connect(function()applyMinutes(sellInterval,"sellSeconds","nextSale")end))
track(autoBuyBtn.Activated:Connect(function()
    if state.busy and state.stop then status.Text="等待当前任务结束后再开启";return end
    if state.autoBuy then state.autoBuy=false;state.nextBuy=nil
    else
        if not applyMinutes(buyMinutes,"buySeconds","nextBuy") then return end
        if not state.busy then state.stop=false end
        state.autoBuy=true;state.nextBuy=os.clock()+state.buySeconds
    end
    autoBuyBtn.Text=state.autoBuy and "定时补饵：开" or "定时补饵：关"
end))
track(autoSell.Activated:Connect(function()
    if state.busy and state.stop then status.Text="等待当前任务结束后再开启";return end
    if state.autoSell then state.autoSell=false;state.nextSale=nil
    else
        if not applyMinutes(sellInterval,"sellSeconds","nextSale") then return end
        if not state.busy then state.stop=false end
        state.autoSell=true;state.nextSale=os.clock()+state.sellSeconds
    end
    autoSell.Text=state.autoSell and "定时删除：开" or "定时删除：关"
end))
track(lowRefillBtn.Activated:Connect(function()
    if state.busy and state.stop then status.Text="等待当前任务结束后再开启";return end
    state.lowRefillEnabled=not state.lowRefillEnabled
    if state.lowRefillEnabled then
        state.lowArmed={}
        if not state.busy then state.stop=false end
    end
    lowRefillBtn.Text=state.lowRefillEnabled and "不足100 → 补3600：开" or "不足100 → 补3600：关"
end))
local function maintenanceTick()
    if state.closed then return end
    if Bridge.runtimeReady and Bridge.owner==nil and Bridge.eggTicket==nil and not Bridge.captureRequested and not state.busy and maintenanceDue() and not lease.pending and not lease.review
        and not shared.__AutomationSellOwner and not shared.__AutomationSellPending then
        launch("maintenance")
    end
    if not state.closed then state.maintenanceTimer=task.delay(.5,maintenanceTick) end
end
state.maintenanceTimer=task.delay(.5,maintenanceTick)

track(rateBox.FocusLost:Connect(function()
    local rate=tonumber(rateBox.Text)
    if not Core.integer(rate,1,60) then rateBox.Text=tostring(state.liveRate or 10);status.Text="点击频率须为1–60整数";return end
    state.liveRate=rate
    status.Text="点击目标已更新为"..rate.."次/秒，后续输入立即采用"
end))

-- Integration surface; tested fishing transactions above are retained.
-- The observed game uses LassoBall/CrystalRod/Hammer Models for hand state.
-- Selecting a ball grade and holding the capture device are separate operations.
local function captureKey(name)return name:gsub("[%s_%-]",""):lower()end
local function badCaptureName(name)
 local k=captureKey(name)
 return k:find("hammer",1,true)or k:match("rod$")or k=="apple"or k=="heart"
end
local function knownCaptureName(name)
 local k=captureKey(name)
 return k:find("ball",1,true)or k:find("lasso",1,true)or k:find("capture",1,true)or k:find("catch",1,true)
end
local function heldCapture(name)
 local char=actor();if not char then return nil end
 for _,o in ipairs(char:GetChildren())do
  if(o:IsA("Tool")or o:IsA("Model"))and badCaptureName(o.Name)then return nil end
 end
 local ball=char:FindFirstChild("LassoBall")
 if ball and(ball:IsA("Model")or ball:IsA("Tool"))then return ball end
 -- Retain support for actual standard Tools, not arbitrary same-named Models.
 local held
 for _,o in ipairs(char:GetChildren())do
  if o:IsA("Tool")and knownCaptureName(o.Name)and(not name or name==""or captureKey(o.Name)==captureKey(name))then
   if held then return nil end;held=o
  end
 end
 return held
end
local function captureHeld(name)return heldCapture(name)~=nil end
local function releaseCaptureKey()
 local owner=state.captureKeyOwner
 if not owner then return true end
 local ok,why=pcall(owner.send,false)
 local duplicate=tostring(why):lower():find("duplicate key state",1,true)or tostring(why):lower():find("duplicate button state",1,true)
 if ok or duplicate then state.captureKeyOwner=nil;return true end
 return false,tostring(why)
end
state.releaseCaptureKey=releaseCaptureKey
local function pressCaptureKey(alive)
 if UIS:GetFocusedTextBox()then return false,"输入框聚焦，未发送快捷键1"end
 if not alive()then return false,"已停止装备"end
 local released,releaseWhy=releaseCaptureKey();if not released then return false,releaseWhy end
 local candidates={}
 local ok,vi=pcall(function()return UIS:CreateVirtualInput()end)
 if ok and vi then
  local readable,method=pcall(function()return vi.SendKey end)
  if readable and type(method)=="function"then table.insert(candidates,function(down)vi:SendKey(down,Enum.KeyCode.One,false)end)end
 end
 local got,vim=pcall(function()return game:GetService("VirtualInputManager")end)
 if got and vim then table.insert(candidates,function(down)vim:SendKeyEvent(down,Enum.KeyCode.One,false,game)end)end
 for _,send in ipairs(candidates)do
  local downOK,downWhy=pcall(send,true)
  if downOK then
   state.captureKeyOwner={send=send}
   -- No yielding while the synthetic key is held; F8 cannot strand it.
   local upOK,why=releaseCaptureKey()
   if not upOK then return false,"快捷键1释放失败："..tostring(why)end
   return true
  end
  local duplicate=tostring(downWhy):lower():find("duplicate key state",1,true)or tostring(downWhy):lower():find("duplicate button state",1,true)
  if duplicate then
   state.captureKeyOwner={send=send}
   local cleaned,why=releaseCaptureKey()
   if not cleaned then return false,"快捷键1状态未释放："..tostring(why)end
  end
 end
 return false,"快捷键1接口不可用"
end
local function captureButton()
 local holder=child(child(playerGui,"ToolBar"),"Holder");if not holder then return nil end
 local options={}
 for index,item in ipairs(holder:GetChildren())do
  if index>48 then break end
  local slot=tonumber(item:GetAttribute("Slot")or item:GetAttribute("SlotIndex"))
  local name=item.Name:match("^[^:]+:(.+)$")or item.Name
  local stack={{o=item,depth=0}};local visited=0;local buttons={}
  while #stack>0 and visited<48 do
   local n=table.remove(stack);visited+=1;local o=n.o
   if o:IsA("GuiButton")then table.insert(buttons,o)end
   if(o:IsA("TextLabel")or o:IsA("TextButton"))and o.Text=="1"then
    local key=o.Name:lower()
    if key:find("slot",1,true)or key:find("key",1,true)or key:find("index",1,true)or key:find("number",1,true)then slot=1 end
   end
   if n.depth<3 then for _,c in ipairs(o:GetChildren())do table.insert(stack,{o=c,depth=n.depth+1})end end
  end
  if not badCaptureName(name)and(knownCaptureName(name)or slot==1)then
   local b=child(child(item,"Background"),"Button")
   if not b or not b:IsA("GuiButton")then b=#buttons==1 and buttons[1]or nil end
   if b then
    local point=b.AbsolutePosition+b.AbsoluteSize/2
    if visibleAt(b,point)then
     local score=captureKey(name)=="lassoball"and 3 or(knownCaptureName(name)and 2 or 1)
     table.insert(options,{button=b,name=name,score=score,slot=slot})
    end
   end
  end
 end
 table.sort(options,function(a,b)return a.score>b.score end)
 if #options==0 or(options[2]and options[2].score==options[1].score)then return nil end
 return options[1]
end
local function clickCaptureButton(choice,alive)
 local b=choice.button;local point=b.AbsolutePosition+b.AbsoluteSize/2
 local objects,why=objectsAt(point);if not objects then return false,why end
 local found=false
 for _,o in ipairs(objects)do
  if o==b or o:IsDescendantOf(b)then found=true;break end
  if blocksPoint(o,point)then return false,"捕捉按钮被其他界面遮挡"end
 end
 if not found then return false,"捕捉按钮未命中"end
 if not alive()then return false,"已停止装备"end
 local backend,kind=inputBackend();if not backend then return false,kind end
 return sendLeftClick(point,backend,kind)
end
local function equipCaptureSlot(alive)
 local char,_,hum=actor();if not char then return false,"角色不可用"end
 local function valid()return alive()and player.Character==char and hum.Health>0 end
 local function confirm(seconds)
  local deadline=os.clock()+seconds;local stable=0;local previous
  repeat
   if not valid()then return false end
   local held=heldCapture()
   if held and held==previous then stable+=1 else stable=held and 1 or 0;previous=held end
   if stable>=3 then
    state.captureSlot=state.captureSlot or{}
    state.captureSlot.name=held.Name;state.captureSlot.class=held.ClassName
    return true
   end
   task.wait(.08)
  until os.clock()>=deadline
  return false
 end
 if not valid()then return false,"已停止装备"end
 if heldCapture()and confirm(.4)then return true end
 local bag=player:FindFirstChildOfClass("Backpack");local tools={}
 if bag then for _,o in ipairs(bag:GetChildren())do
  if o:IsA("Tool")and not badCaptureName(o.Name)and knownCaptureName(o.Name)then table.insert(tools,o)end
 end end
 -- Prefer a mapped standard Tool if the game supplies one. Live Models use slot 1.
 local choice=captureButton();local tool
 for _,o in ipairs(tools)do
  if choice and captureKey(o.Name)==captureKey(choice.name)then tool=o;break end
 end
 if not tool and #tools==1 then tool=tools[1]end
 local lastWhy="未确认角色手持LassoBall"
 local keyTried=false
 for attempt=1,2 do
  if not valid()then return false,"装备期间停止或重生"end
  state.captureSlot={name=tool and tool.Name or"LassoBall",source="装备确认",attempt=attempt}
  if tool and tool.Parent==bag then
   state.captureSlot.source="Humanoid:EquipTool"
   local ok,why=pcall(function()hum:EquipTool(tool)end)
   if not ok then lastWhy=tostring(why)end
  elseif not keyTried then
   keyTried=true;state.captureSlot.source="快捷键1"
   local ok,why=pressCaptureKey(valid);if not ok then lastWhy=why end
  elseif choice then
   state.captureSlot.source="捕捉快捷栏按钮"
   local ok,why=clickCaptureButton(choice,valid);if not ok then lastWhy=why end
  else break end
  if state.captureKeyOwner then return false,lastWhy end
  if confirm(1.2)then return true end
  -- Refresh controls after streaming or a responsive layout change.
  choice=captureButton()
 end
 return false,lastWhy.."；未发送捕捉请求"
end

gui.Enabled=false
return {state=state,lease=lease,gui=gui,pages=pages,cleanup=cleanup,stop=stopJob,launch=launch,
 afkStep=afkStep,probeInput=inputBackend,equipCaptureSlot=equipCaptureSlot,captureHeld=captureHeld,moveDirect=rawMoveStable,report=reportText,refresh=uiTick,actor=actor,moveStable=moveStable,ensureRod=ensureRod,cancelled=cancelled,
 status=status,releaseButton=release,timerBoxes={buy=buyMinutes,sell=sellInterval},
 setPoint=function(i)
  if i~=1 and i~=2 then return false end
  if state.busy then
   if state.jobKind=="fish"then state.queuedPoint=i;return true end;return false
  end
  state.pointIndex=i;state.rotate=false
  for j=1,3 do xyz[j].Text=tostring(state.pointTargets[i][j])end
  return true
 end,
 setBait=function(id)
  if state.busy then return false end
  local valid=false;for _,v in ipairs(Core.baits)do if id==v then valid=true end end
  if not valid then return false end;state.bait=id;return true
 end,
 setRate=function(v)
  if not Core.integer(v,1,60)then return false end
  rateBox.Text=tostring(v);state.liveRate=v;return true
 end,
 toggleLow=function()
  state.lowRefillEnabled=not state.lowRefillEnabled
  if state.lowRefillEnabled then state.lowArmed={};if not state.busy then state.stop=false end end
 end,
 setAFK=function(v)state.afkOn=v;state.afkDue=v;state.afkRetryAt=0;state.afkNext=os.clock()+math.random(600,720);afkBtn.Text=v and"AFK：开"or"AFK：关"end,
 baits=Core.baits,widgets={rate=rateBox,gold=goldBox,xyz=xyz,path=pathBox}}

end)(Bridge)
startupStatus("S0L · 初始化捕捉模块…")
local Wild=(function(Bridge: HubBridge)
-- WILD_CATCH_CORE_BEGIN
local Core={}
Core.rarities={Divine=true,Godly=true,Secret=true,Exclusive=true}
function Core.finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
function Core.clip(v,n)
 local s=tostring(v);if #s<=n then return s end
 s=s:sub(1,n);while #s>0 and not utf8.len(s)do s=s:sub(1,-2)end;return s.."…"
end
function Core.norm(v)return type(v)=="string"and v:lower():gsub("[^%w]","")or""end
function Core.rarity(v)
 if type(v)~="string"then return nil end
 return ({divine="Divine",godly="Godly",secret="Secret",exclusive="Exclusive"})[v:match("^%s*(.-)%s*$"):lower()]
end
function Core.island(place,aliases)
 if type(place)~="string"then return nil end
 local s=place:lower()
 for _,p in ipairs({"in the ","on the ","at the ","inside the ","in ","on ","at "})do
  if s:sub(1,#p)==p then s=s:sub(#p+1);break end
 end
 local k=Core.norm(s);if aliases[k]then return aliases[k]end
 -- A literal short island name followed by Island; no guessed long place names.
 if k:sub(-6)=="island"then return aliases[k:sub(1,-7)]end
end
function Core.xyz(v)
 if type(v)~="table"or #v~=3 then return nil end
 for i=1,3 do if not Core.finite(v[i])or math.abs(v[i])>100000 then return nil end end
 return v
end
function Core.distance(a,b)
 if not Core.xyz(a)or not Core.xyz(b)then return math.huge end
 return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
end
function Core.uuid(s)
 return type(s)=="string"and #s==36 and s:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")~=nil
end
function Core.event(p,enabled,now,aliases)
 if type(p)~="table"then return nil end
 local r=Core.rarity(p.Rarity)
 if not r or not enabled[r]or type(p.PetName)~="string"or #p.PetName==0 or #p.PetName>100 then return nil end
 local place=type(p.Place)=="string"and Core.clip(p.Place,160)or""
 return {PetName=p.PetName,Rarity=r,Place=place,Island=Core.island(place,aliases),created=now,
  TargetId=Core.uuid(p.TargetId)and p.TargetId or nil,
  key=Core.uuid(p.TargetId)and p.TargetId or(p.PetName.."|"..r.."|"..place)}
end
function Core.choose(rows,event,aliases,serverNow)
 local found={};local seen={}
 for _,r in ipairs(rows)do
  local zone=Core.island(r.Zone,aliases)
  local live=not Core.finite(r.Lifetime)or not serverNow or r.Lifetime>serverNow
  if Core.uuid(r.Id)and(not event.TargetId or r.Id==event.TargetId)and r.PetName==event.PetName and Core.rarity(r.Rarity)==event.Rarity and live
    and(not event.Island or not zone or zone==event.Island)and not seen[r.Id]then
   seen[r.Id]=true;r.Island=zone or event.Island;table.insert(found,r)
  end
 end
 if #found>1 then return nil,"同名同品质存在多个UUID，等待进一步身份信息"end
 return found[1],#found==0 and"未找到目标"or nil
end
function Core.beginOutcome(p)
 if p==nil or p==true then return"provisional"end
 if p==false then return"rejected"end
 if type(p)=="table"then
  if p.Valid==false or p.Success==false or p.Impossible==true then return"rejected"end
  if p.Valid==true or p.Success==true then return"provisional"end
 end
 return"unknown"
end
function Core.outcome(p,event)
 if type(p)~="table"then return"unknown"end
 if p.PetName~=nil and p.PetName~=event.PetName then return"mismatch"end
 if p.Rarity~=nil and Core.rarity(p.Rarity)~=event.Rarity then return"mismatch"end
 if p.Valid==false or p.Impossible==true then return"rejected"end
 if p.Success==true then return"success"end
 if p.Success==false and p.Valid==true then return"failed"end
 return"unknown"
end
function Core.controller(env: RuntimeState,config: RuntimeState)
 local s: RuntimeState={enabled=false,busy=false,closed=false,generation=0,phase="已停止",queue={},events={},logs={},results={},seen={},done={},
  stats={received=0,queued=0,success=0,failed=0,skipped=0},target=nil}
 local c={state=s}
 function c:notice(message)
  s.lastNotice=Core.clip(message,180)
  env.changed(s)
 end
 function c:phase(p)s.phase=p;env.changed(s)end
 function c:stop(reason)
  s.enabled=false;s.generation+=1
  if not(env.listening and env.listening())then table.clear(s.queue)end
  if env.lease.holding then env.lease.review=true end
  self:phase(reason or"已停止");self:notice(reason or"已停止；不再发送新请求")
 end
 function c:start()
  if s.closed then return false end
  if s.busy or env.lease.pending then self:notice("上一任务或远程请求仍在结束，暂不能重启");return false end
  if env.lease.review then self:notice("上次请求或Hold结果待核对；核对后再解锁");return false end
  local ok,reason=env.ready();if not ok then self:notice(reason);return false end
  local any=false;for r in pairs(Core.rarities)do if config.rarities[r]then any=true end end
  if not any then self:notice("至少选择一种品质");return false end
  s.generation+=1;s.enabled=true;table.clear(s.seen);self:phase("监听新播报");return true
 end
 function c:alive(g)return not s.closed and s.enabled and s.generation==g end
 function c:wait(seconds,g)
  local untilAt=env.now()+seconds
  repeat
   if not self:alive(g)then return false end
   env.wait(math.min(.05,math.max(0,untilAt-env.now())))
  until env.now()>=untilAt
  return self:alive(g)
 end
 function c:fail(message,halt)
  s.stats.skipped+=1;self:notice(message)
  if halt then self:stop(message)end
  return false
 end
 function c:check(g,event)
  if not self:alive(g)then return false end
  if env.now()-event.created>config.eventTTL then return self:fail("播报任务过期，跳过")end
  if not config.rarities[event.Rarity]then return self:fail("品质已取消，跳过")end
  local ok,reason=env.ready();if not ok then return self:fail(reason,true)end
  return true
 end
 function c:move(position,frame,g,event)
  if not self:check(g,event)or not Core.xyz(position)then return false end
  self:phase("传送并确认位置")
  if env.stream then
   env.stream(position,function()return self:alive(g)end)
   if not self:check(g,event)then return false end
  end
  local ok,reason=env.teleport(position,frame)
  if not ok then return self:fail(reason or"传送失败",true)end
  if not self:wait(.35,g)then return false end
  if Core.distance(env.position(),position)>14 then return self:fail("传送被回拉或未到达，停止本轮",true)end
  return true
 end
 function c:resolve(event,g,seconds)
  local deadline=env.now()+seconds
  repeat
   if not self:check(g,event)then return nil end
   local rows,truncated=env.rows();local target,why=Core.choose(rows,event,config.aliases,env.serverNow())
   if target then
    if truncated then self:notice("扫描被截断，无法确认唯一目标；跳过");return nil end
    return target
   end
   if why~="未找到目标"then self:notice(why);return nil end
   if not self:wait(.4,g)then return nil end
  until env.now()>=deadline
  return nil
 end
 function c:record(method,id,result)

  env.changed(s)
 end
 function c:rpc(method,args,g)
  if not self:alive(g)then return nil end
  local result=env.invoke(method,args,function()return self:alive(g)end)
  self:record(method,args[1],result)
  if result.status~="ok"then
   env.lease.review=true
   critical("capture-rpc",method.." / "..tostring(result.status))
   self:stop("请求未确认："..method.." / "..tostring(result.status).."；不自动重发")
   return nil
  end
  if not self:alive(g)then return nil end
  return result.returns
 end
 function c:run(event,g)
  if not self:check(g,event)then return end
  s.target=event;s.unconfirmed=(s.unconfirmed or 0)+1
  local snapshot=env.snapshotInventory()
  if not snapshot or not snapshot.container then self:fail("背包尚未加载，稍后重新开启捕捉");return end
  local lastResponse=nil
  local target=nil
  local failedCaptures,baited={},{}
  local function finish(response)
   if not response or response.Success~=true then return false end
   local yes,proof=env.confirmInventory(event,snapshot,response,function()return self:alive(g)end)
   s.inventoryProof=proof
   if not yes then return false end
   s.unconfirmed=math.max(0,(s.unconfirmed or 1)-1)
   s.inventoryConfirmed=(s.inventoryConfirmed or 0)+1;s.stats.success+=1
   if target then s.done[target.Id]=env.now()end
   self:notice("背包到账，标记完成："..event.PetName.." / "..tostring(proof.id))
   return true
  end
  local attempt=0
  while self:alive(g)and env.now()-event.created<config.eventTTL and attempt<math.min(10,config.maxAttempts)do
   attempt+=1
   s.totalAttempts=(s.totalAttempts or 0)+1
   if not self:check(g,event)then return end
   s.searchPass=attempt
   if lastResponse and finish(lastResponse)then return end
   self:phase("重新搜索 · "..event.PetName.." · "..attempt.."/"..config.maxAttempts)
   target=target and env.get(target.Id)or nil
   if target and(target.PetName~=event.PetName or Core.rarity(target.Rarity)~=event.Rarity)then target=nil end
   if not target then target=self:resolve(event,g,attempt==1 and .8 or config.searchSeconds)end
   if not self:alive(g)then return end
   if not target then
    local anchor=event.Island and config.anchors[event.Island]
    if anchor then
     if not self:move(anchor.Position,anchor.CFrame,g,event)then return end
     target=self:resolve(event,g,config.searchSeconds)
    end
   end
   if target then
    if s.done[target.Id]then self:notice("该UUID此前已到账，不重复捕捉");return end
    local expired=Core.finite(target.Lifetime)and env.serverNow()and target.Lifetime<=env.serverNow()
    local zone=Core.island(target.Zone,config.aliases)
    if expired then s.lastOutcome="expired";self:notice("目标已过期，不重复发包");return end
    if zone and event.Island and zone~=event.Island then target=nil end
   end
   if target then
    s.activeTargetId=target.Id
    s.lastTarget=env.sanitize(target)
    local equipped,equipWhy
    local close=false
    local staged=false
    for correction=1,12 do
     if not self:check(g,event)then return end
     local fresh=env.get(target.Id)
     if not fresh or fresh.PetName~=event.PetName or Core.rarity(fresh.Rarity)~=event.Rarity then break end
     local point,source=env.petPosition(fresh)
     if not Core.xyz(point)then break end
     local precise=source=="UUID物理模型"or source=="显式ID物理模型"or source=="附近唯一同名物理模型候选"
     -- Refresh the target waypoint each time. Stale roaming origins aren't used as proof of proximity.
     if not precise and attempt%2==0 and Core.xyz(fresh.Target)then point=fresh.Target;source="Target搜索落点"end
     s.lastLocation={id=target.Id,row=env.sanitize(fresh),point=point,source=source,at=env.now(),pass=attempt,correction=correction}
     if Core.distance(env.position(),point)<=8 then close=true;break end
     local offset=correction%2==0 and -1.5 or 1.5
     local movedOK,moveWhy
     if not staged and Core.distance(env.position(),point)>160 then
      staged=true
      movedOK,moveWhy=self:move({point[1]+offset,point[2]+1.5,point[3]},nil,g,event)
     else
      movedOK,moveWhy=env.fastMove({point[1]+offset,point[2]+1.5,point[3]})
     end
     if not movedOK then self:notice(moveWhy or"修正位置失败");break end
     if not self:wait(.12,g)then return end
     local moved=env.get(target.Id)
     if not moved then break end
     local updated=env.petPosition(moved)
     if not precise and attempt%2==0 and Core.xyz(moved.Target)then updated=moved.Target end
     if Core.distance(env.position(),updated)<=8 then close=true;break end
    end
    if close then
     equipped,equipWhy=env.equip(config.toolName)
     if not self:alive(g)then return end
     if not equipped then
      s.lastOutcome="equip_failed"
      critical("capture-equip",equipWhy or"到位后未确认LassoBall手持，未发捕捉请求")
      self:notice("捕捉工具未就绪；本目标结束，继续监听")
      return
     else
      self:phase("靠近完成 · BeginHold · "..attempt)
      local began=self:rpc("BeginHold",{target.Id},g)
      if not began then return end
      local outcome=Core.beginOutcome(began[1])
      if outcome=="provisional"then
       env.lease.holding=target.Id
       if not self:wait(config.holdSeconds,g)then return end
       -- Complete the known Hold/Release pair for this UUID, then inspect its result.
       local released=self:rpc("Release",{target.Id,config.fill},g)
       if not released then return end
       env.lease.holding=nil
       local reply=released[1];local result=Core.outcome(reply,event)
       if result=="success"then
        lastResponse=reply
        if finish(reply)then return end
        self:notice("回包成功但未见背包到账，扩大范围继续搜索")
       elseif result=="failed"or result=="rejected"then
        s.stats.failed+=1;self:notice("本次未捕获，刷新位置后重试")
        failedCaptures[target.Id]=(failedCaptures[target.Id]or 0)+1
        if failedCaptures[target.Id]>=5 and not baited[target.Id]then
         baited[target.Id]=true -- At most one two-request plan per target/event.
         if env.baitAvailable()then
          self:phase("连续5次未捕获 · 投放CrystalPear")
          for drop=1,2 do
           if not self:check(g,event)then return end
           local fresh=env.get(target.Id)
           if not fresh or(Core.finite(fresh.Lifetime)and env.serverNow()and fresh.Lifetime<=env.serverNow())then break end
           local response=self:rpc("Drop",{"CrystalPear"},g)
           if not response then return end -- Unknown/in-flight result is never replayed.
           if response[1]==false then self:notice("CrystalPear投放被拒绝，继续捕捉");break end
           if not self:wait(.4,g)then return end
          end
         else self:notice("CrystalPear投放接口未同步，继续捕捉")end
        end
       else
        self:notice("返回结构未确认，保留回包并结束本轮；停止后可重新开启")
        return
       end
      elseif outcome=="rejected"then self:notice("BeginHold拒绝，重新靠近目标")
      else self:notice("BeginHold结构未知，停止本轮避免叠加Hold");return end
     end
    else self:notice("目标移动或未靠近到8以内，扩大搜索重试")end
   else self:notice("当前范围未发现有效目标，继续岛屿搜索")end
   if not self:wait(config.retrySeconds,g)then return end
  end
  s.lastOutcome=attempt>=math.min(10,config.maxAttempts)and"attempt_limit"or"search_expired"
  self:notice("本次搜索期限结束，目标未完成；保持监听，不计成功")
 end

 function c:pump()
  if s.busy or not s.enabled or s.closed then return end
  s.busy=true;local g=s.generation
  env.spawn(function()
   while self:alive(g)and #s.queue>0 do
    if env.lease.review then self:stop("上次捕捉待核对，停止队列");break end
    local e=table.remove(s.queue,1)
    local ok,err=pcall(function()self:run(e,g)end)
    if not ok then critical("capture-error",err);env.lease.review=env.lease.holding~=nil or env.lease.review;self:stop("任务错误："..Core.clip(err,180));break end
    s.target=nil;env.changed(s)
   end
   s.busy=false;s.target=nil;s.activeTargetId=nil
   if self:alive(g)then self:phase("监听新播报")end
   env.changed(s)
  end)
 end
 function c:onEvent(payload)
  if s.closed then return end
  local e=Core.event(payload,config.rarities,env.now(),config.aliases);if not e then return end
  s.stats.received+=1

  if not s.enabled and not(env.listening and env.listening())then env.changed(s);return end
  if s.seen[e.key]and env.now()-s.seen[e.key]<10 then return end
  if #s.queue>=6 then self:notice("队列已满6条，忽略新任务");return end
  s.seen[e.key]=env.now()
  local seenCount=0;local oldestKey,oldestAt
  for key,at in pairs(s.seen)do
   seenCount+=1;if not oldestAt or at<oldestAt then oldestKey,oldestAt=key,at end
  end
  if seenCount>64 then s.seen[oldestKey]=nil end
  for key,at in pairs(s.seen)do if env.now()-at>config.eventTTL then s.seen[key]=nil end end
  local n=0;for id,at in pairs(s.done)do if env.now()-at>180 then s.done[id]=nil else n+=1 end end
  if n>128 then table.clear(s.done)end
  table.insert(s.queue,e);s.stats.queued+=1;self:notice("排队 "..e.Rarity.." / "..e.PetName.." / "..e.Place)
  self:pump();return true
 end
 function c:destroy()
  self:stop("面板已关闭");s.closed=true
 end
 return c
end
-- WILD_CATCH_CORE_END

-- Configuration is editable here; UI changes apply to later attempts.
local Settings: RuntimeState={toolName="",fill=.97,holdSeconds=.15,maxAttempts=10,retrySeconds=2,eventTTL=180,searchSeconds=12,catchDistance=20,
 rarities={Divine=true,Godly=true,Secret=true,Exclusive=true},aliases={
  spawn="Spawn",spawnisland="Spawn",leviathan="Leviathan",reef="Reef",kelp="Kelp",ruins="Ruins",caves="Caves",abyss="Abyss",glacier="Glacier",volcano="Volcano",
  midnightcaves="Caves",kelpforest="Kelp",volcanoisland="Volcano",sunlitreef="Reef",theabyss="Abyss"}}
Settings.anchors={
 Volcano={Position={-1239.7723388671875,12.096319198608398,-8.285083770751953},CFrame={-1239.7723388671875,12.096319198608398,-8.285083770751953,-0.3173896074295044,-2.2032957680551135e-9,-0.9482952356338501,-6.799169227633683e-8,1,2.0433045477830092e-8,0.9482952356338501,7.09614340621556e-8,-0.3173896074295044}},
 Glacier={Position={765.340087890625,3.096320152282715,-70.81095886230469},CFrame={765.340087890625,3.096320152282715,-70.81095886230469,-0.46538668870925903,9.759909858075844e-8,-0.8851074576377869,2.7025446769357586e-8,1,9.605818718227965e-8,0.8851074576377869,2.0783776477628635e-8,-0.46538668870925903}},
 Abyss={Position={52.521724700927734,-2072.761474609375,2413.08203125},CFrame={52.521724700927734,-2072.761474609375,2413.08203125,0.8167998194694519,-0.00028199091320857406,0.5769211053848267,0.00026259079459123313,0.9999999403953552,0.00011701216863002628,-0.5769211649894714,0.00005591867011389695,0.8167998194694519}},
 Caves={Position={88.3584976196289,-1517.8087158203125,2512.073974609375},CFrame={88.3584976196289,-1517.8087158203125,2512.073974609375,0.9486672282218933,0.00029369955882430077,-0.31627583503723145,-0.0005801132647320628,0.9999995231628418,-0.0008114278898574412,0.316275417804718,0.0009532508556731045,0.9486669301986694}},
 Leviathan={Position={-163.58547973632812,3.0963196754455566,2324.160888671875},CFrame={-163.58547973632812,3.0963196754455566,2324.160888671875,0.2766851782798767,-4.691717947480356e-8,-0.9609606266021729,3.826530914352588e-8,1,-3.780564483690796e-8,0.9609606266021729,-2.631119322415998e-8,0.2766851782798767}},
 Ruins={Position={8.730682373046875,-1023.7064819335938,2403.64892578125},CFrame={8.730682373046875,-1023.7064819335938,2403.64892578125,-0.593684732913971,-0.000448580423835665,-0.804697573184967,-0.0009850525530055165,0.9999995231628418,0.00016929399862419814,0.8046970963478088,0.0008931767079047859,-0.5936849117279053}},
 Reef={Position={-42.13485336303711,-210.15655517578125,2324.736572265625},CFrame={-42.13485336303711,-210.15655517578125,2324.736572265625,0.9968703389167786,-0.0008503547287546098,0.07904963195323944,0.0008893217309378088,0.9999995231628418,-0.00045773983583785594,-0.07904919981956482,0.000526607793290168,0.9968705773353577}},
 Kelp={Position={134.3493194580078,-591.8834838867188,2381.580078125},CFrame={134.3493194580078,-591.8834838867188,2381.580078125,0.5054526329040527,-0.00023571042402181774,-0.8628543019294739,-0.000719984236638993,0.9999995231628418,-0.0006949356757104397,0.8628540635108948,0.0009724985575303435,0.5054522156715393}},
}

local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local PLACE_ID=107425294201013
if type(shared.__S0LWildCatchCleanup)=="function"then pcall(shared.__S0LWildCatchCleanup)end
if type(shared.__S0LWildProbeCleanup)=="function"then pcall(shared.__S0LWildProbeCleanup)end
local lease=shared.__S0LWildCatchLease or {review=false}
shared.__S0LWildCatchLease=lease
local closed=false
local connections={}
local eventConnection,eventRemote,timer,controller,render
local boundStatus="等待接口同步"
local pinnedCharacter=nil
local afkEnabled=false
local nextAFK=os.clock()+math.random(600,1080)
local afkStatus="F13待测试"
local gui,frame,body,statusLabel,countsLabel,logLabel,startButton,afkButton,paramsButton,parameterPanel
local parameterBoxes={}
local rarityButtons={}
local function track(c)table.insert(connections,c);return c end
local function child(p,name)return p and p:FindFirstChild(name)end
local function service(name)
 local p=child(child(child(RS,"Packages"),"_Index"),"sleitnick_knit@1.7.0")
 return child(child(child(p,"knit"),"Services"),name)
end
local function remote(name)
 return child(child(service(name=="Drop"and"BaitService"or"CatchService"),"RF"),name)
end
local function actor()
 local char=player.Character;local hum=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or not hum or hum.Health<=0 then return nil end
 return root,char
end
local function vector(v)
 if typeof(v)=="CFrame"then v=v.Position end
 if typeof(v)~="Vector3"then return nil end
 return Core.xyz({v.X,v.Y,v.Z})
end
local function position()
 local root=actor();return root and vector(root.Position)or nil
end
local function serverNow()
 local ok,n=pcall(function()return workspace:GetServerTimeNow()end)
 return ok and Core.finite(n)and n or nil
end
local function safe(value,depth,seen)
 depth=depth or 0;seen=seen or{}
 if type(value)=="nil"or type(value)=="boolean"then return value end
 if type(value)=="string"then return Core.clip(value,500)end
 if type(value)=="number"then return Core.finite(value)and value or tostring(value)end
 if typeof(value)=="Vector3"or typeof(value)=="CFrame"then return vector(value)end
 if type(value)~="table"then return Core.clip(value,160)end
 if depth>=5 or seen[value]then return"[嵌套/循环截断]"end
 seen[value]=true;local out={};local count=0
 for k,v in pairs(value)do
  count+=1;if count>50 then out._truncated=true;break end
  out[tostring(k)]=safe(v,depth+1,seen)
 end
 seen[value]=nil;return out
end
local function row(obj)
 local a=obj:GetAttributes()
 return {Id=obj.Name,PetName=a.PetName,Rarity=a.Rarity,Zone=a.Zone,Lifetime=a.Lifetime,
  Origin=vector(a.Origin),Target=vector(a.Target),Position=vector(a.Position),
  MoveStart=a.MoveStart,MoveDuration=a.MoveDuration,State=a.State}
end
local function rows()
 local root=workspace:FindFirstChild("WildPets");if not root then return{},false end
 local out={};local truncated=false;local began=os.clock()
 for i,obj in ipairs(root:GetChildren())do
  if i>2000 or os.clock()-began>2 then truncated=true;break end
  -- Cheap rarity check prevents common rows from filling the result budget.
  local r=Core.rarity(obj:GetAttribute("Rarity"))
  if r and Settings.rarities[r]then
   if #out>=128 then truncated=true;break end
   table.insert(out,row(obj))
  end
  if i%100==0 then task.wait()end
 end
 return out,truncated
end
local function get(id)
 local root=workspace:FindFirstChild("WildPets");local obj=root and root:FindFirstChild(id)
 return obj and row(obj)or nil
end
local function physicalPosition(obj)
 if obj:IsA("BasePart")then return vector(obj.Position)end
 if obj:IsA("Model")then
  local part=obj.PrimaryPart
  if not part then
   for i,c in ipairs(obj:GetChildren())do if i>32 then break end;if c:IsA("BasePart")then part=c;break end end
  end
  if part then local ok,cf=pcall(function()return obj:GetPivot()end);if ok then return vector(cf)end end
 end
end
local function petPosition(r)
 local visuals=workspace:FindFirstChild("WildPetVisuals")
 if visuals then
  local obj=visuals:FindFirstChild(r.Id)
  if obj then local p=physicalPosition(obj);if p then return p,"UUID物理模型"end end
  for i,m in ipairs(visuals:GetChildren())do
   if i>400 then break end
   local a=m:GetAttributes()
   if a.WildPetId==r.Id or a.PetId==r.Id or a.UUID==r.Id or a.SpawnId==r.Id or a.Id==r.Id then
    local p=physicalPosition(m);if p then return p,"显式ID物理模型"end
   end
  end
 end
 if Core.xyz(r.Position)then return r.Position,"Configuration.Position候选字段"end
 if Core.xyz(r.Origin)then return r.Origin,"Origin搜索点（并非当前物理坐标）"end
 return nil,"缺少位置"
end
local function ready()
 if game.PlaceId~=PLACE_ID then return false,"PlaceId不符，未执行"end
 local root,char=actor();if not root then return false,"角色未就绪或已死亡"end
 if pinnedCharacter and pinnedCharacter~=char then return false,"角色已重生，需重新启动"end
 for _,name in ipairs({"BeginHold","Release"})do
  local r=remote(name);if not r or not r:IsA("RemoteFunction")then return false,"等待CatchService.RF."..name end
 end
 if not Bridge.unified and(not eventRemote or not eventConnection)then return false,"等待RareSpawned监听"end
 if (not Bridge.unified or controller.state.busy) and (shared.__AutomationSellOwner or shared.__AutomationSellPending)then return false,"其他出售事务正在进行，请先停止"end
 if not Bridge.unified and shared.__S0LFishingRPCV2Lease and shared.__S0LFishingRPCV2Lease.pending then return false,"钓鱼请求仍在途，请先停止钓鱼"end
 return true
end
local function rawTeleport(p,components)
 if not Core.xyz(p)then return false,"无效坐标"end
 local root=actor();if not root then return false,"角色未就绪"end
 local ok,err=pcall(function()
  if components and #components==12 then root.CFrame=CFrame.new(table.unpack(components))
  else root.CFrame=CFrame.new(p[1],p[2],p[3])end
  root.AssemblyLinearVelocity=Vector3.new(0,0,0)
  root.AssemblyAngularVelocity=Vector3.new(0,0,0)
 end)
 return ok,not ok and Core.clip(err,180)or nil
end
local function teleport(p,components)
 local generation=controller.state.generation
 local function alive()return controller:alive(generation)end
 if not Bridge.settle(alive)then return false,"移动前停止"end
 local ok,why=rawTeleport(p,components)
 if not ok then return false,why end
 if not Bridge.settle(alive)then return false,"移动后停止"end
 return true
end
local function invoke(method,args,alive)
 if lease.pending then return {status="busy",error="已有请求在途"}end
 local r=remote(method)
 if not r or not r:IsA("RemoteFunction")then return {status="missing",error="接口未同步"}end
 local ticket={method=method,id=args[1],sentAt=os.clock(),done=false}
 lease.pending=ticket
 task.spawn(function()
  local ok,result=pcall(function()return table.pack(r:InvokeServer(table.unpack(args)))end)
  ticket.done=true;ticket.ok=ok;ticket.returns=ok and result or nil;ticket.error=not ok and Core.clip(result,300)or nil
  ticket.completedAt=os.clock()
  -- Keep identity and packed multi-return values even after timeout/close/reload.
  lease.last={method=method,id=args[1],ok=ok,returns=safe(ticket.returns),error=ticket.error,
   sentAt=ticket.sentAt,completedAt=ticket.completedAt,late=ticket.abandoned==true}
  if lease.pending==ticket then lease.pending=nil end
  if ticket.abandoned then
   lease.review=true
   if method=="BeginHold"and ok then lease.holding=args[1]end
  end
  if render then render()end
 end)
 local deadline=os.clock()+10
 while not ticket.done do
  if not alive()then ticket.abandoned=true;lease.review=true;return {status="stopped"}end
  if os.clock()>=deadline then ticket.abandoned=true;lease.review=true;return {status="timeout"}end
  task.wait(.05)
 end
 if not alive()then lease.review=true;return {status="stopped",returns=ticket.returns}end
 if not ticket.ok then return {status="error",error=ticket.error}end
 return {status="ok",returns=ticket.returns}
end
local streamTicket=nil
local function stream(p,alive)
 if workspace.StreamingEnabled~=true or streamTicket then return end
 local t={done=false};streamTicket=t
 task.spawn(function()
  pcall(function()player:RequestStreamAroundAsync(Vector3.new(p[1],p[2],p[3]),2)end)
  t.done=true;if streamTicket==t then streamTicket=nil end
 end)
 local deadline=os.clock()+2.5
 while not t.done and os.clock()<deadline and alive()do task.wait(.05)end
end
local function equip(name)
 if type(name)~="string"or name==""then return true end
 local _,char=actor();if not char then return false,"角色未就绪"end
 local tool=char:FindFirstChild(name)
 local backpack=player:FindFirstChild("Backpack")
 tool=tool or(backpack and backpack:FindFirstChild(name))
 if not tool or not tool:IsA("Tool")then return false,"找不到指定Tool："..Core.clip(name,80)end
 local ok,why=pcall(function()char:FindFirstChildOfClass("Humanoid"):EquipTool(tool)end)
 return ok,not ok and Core.clip(why,120)or nil
end
local env: RuntimeState={fastMove=rawTeleport,now=os.clock,wait=task.wait,spawn=task.spawn,serverNow=serverNow,position=position,teleport=teleport,stream=stream,
 rows=rows,get=get,petPosition=petPosition,ready=ready,equip=equip,invoke=invoke,lease=lease,sanitize=safe,
 changed=function()if render then render()end end}
controller=Core.controller(env,Settings)
-- Compact UI: no full-screen overlay, tab stack, or per-frame object scans.
gui=Instance.new("ScreenGui");gui.Name="S0LWildCatch";gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild("PlayerGui")
frame=Instance.new("Frame");frame.Size=UDim2.fromOffset(440,412);frame.Position=UDim2.fromOffset(20,80)
frame.BackgroundColor3=Color3.fromRGB(20,27,37);frame.Parent=gui
local function text(parent,name,content,x,y,w,h,class)
 local o=Instance.new(class or"TextLabel");o.Name=name;o.Text=content;o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
 o.BackgroundColor3=Color3.fromRGB(35,46,61);o.TextColor3=Color3.fromRGB(231,239,247);o.TextSize=13;o.Font=Enum.Font.Gotham
 o.TextWrapped=true;o.Parent=parent;return o
end
local title=text(frame,"Title","S0L · 野生宠物捕捉",12,6,300,30);title.BackgroundTransparency=1
local minimize=text(frame,"Minimize","—",350,6,36,30,"TextButton")
local closeButton=text(frame,"Close","×",394,6,34,30,"TextButton")
body=Instance.new("ScrollingFrame");body.Name="Body";body.Position=UDim2.fromOffset(8,42);body.Size=UDim2.new(1,-16,1,-50)
body.CanvasSize=UDim2.fromOffset(0,346);body.ScrollBarThickness=3;body.BackgroundTransparency=1;body.Parent=frame
startButton=text(body,"Start","开始监听",4,2,204,34,"TextButton")
afkButton=text(body,"AFK","AFK：开",216,2,204,34,"TextButton")
for i,r in ipairs({"Divine","Godly","Secret","Exclusive"})do rarityButtons[r]=text(body,"Rarity_"..r,"✓ "..r,4+(i-1)*106,46,98,30,"TextButton")end
statusLabel=text(body,"Status","请先停止钓鱼/出售等其他移动脚本",4,86,416,52);statusLabel.TextXAlignment=Enum.TextXAlignment.Left
countsLabel=text(body,"Counts","",4,144,416,30)
paramsButton=text(body,"Parameters","参数 ▸",4,182,106,30,"TextButton")
local reportButton=text(body,"Report","复制报告",118,182,138,30,"TextButton")
local unlockButton=text(body,"Unlock","核对后解锁",264,182,156,30,"TextButton")
logLabel=text(body,"Logs","等待新播报",4,222,416,116);logLabel.TextSize=11;logLabel.TextXAlignment=Enum.TextXAlignment.Left
parameterPanel=Instance.new("Frame");parameterPanel.Name="ParametersPanel";parameterPanel.BackgroundTransparency=1
parameterPanel.Position=UDim2.fromOffset(0,350);parameterPanel.Size=UDim2.fromOffset(424,190);parameterPanel.Visible=false;parameterPanel.Parent=body
for i,spec in ipairs({{"fill","Release Fill",0,1},{"holdSeconds","Hold秒",.05,5},{"maxAttempts","最多尝试",1,10}})do
 local key,label=spec[1],spec[2];local x=4+(i-1)*142
 text(parameterPanel,key.."Label",label,x,0,132,24)
 local box=text(parameterPanel,key,tostring(Settings[key]),x,28,132,30,"TextBox");box.ClearTextOnFocus=false
 parameterBoxes[key]=box
 track(box.FocusLost:Connect(function()
  local value=tonumber(box.Text)
  if not Core.finite(value)or value<spec[3]or value>spec[4]or(key=="maxAttempts"and value%1~=0)then
   box.Text=tostring(Settings[key]);controller:notice("参数超出范围，已恢复");return
  end
  Settings[key]=value;box.Text=tostring(value);controller:notice("已设置 "..label.."="..value.."；当前已开始的Hold使用快照")
 end))
end
text(parameterPanel,"ToolLabel","捕捉Tool名",4,66,116,30)
local toolBox=text(parameterPanel,"ToolName",Settings.toolName,128,66,292,30,"TextBox");toolBox.ClearTextOnFocus=false
track(toolBox.FocusLost:Connect(function()
 Settings.toolName=toolBox.Text:match("^%s*(.-)%s*$")
 controller:notice(Settings.toolName==""and"使用当前已装备工具"or("后续捕捉自动装备："..Core.clip(Settings.toolName,80)))
end))
text(parameterPanel,"ParameterNote","Tool留空使用当前装备，请先装备捕捉球。Fill与Hold时长关系未验证。F8停止，×关闭。",4,106,416,70).TextSize=11
local parametersOpen=false
local minimized=false
local function fit()
 local camera=workspace.CurrentCamera;local view=camera and camera.ViewportSize or Vector2.new(900,700)
 local scale=frame:FindFirstChild("FitScale")
 if not scale then scale=Instance.new("UIScale");scale.Name="FitScale";scale.Parent=frame end
 scale.Scale=math.max(.4,math.min(1,(view.X-20)/440,(view.Y-30)/412))
 -- Keep newly fitted UI inside the viewport; subsequent manual dragging is allowed.
 frame.Position=UDim2.fromOffset(math.max(0,math.min(frame.Position.X.Offset,view.X-440*scale.Scale)),math.max(0,math.min(frame.Position.Y.Offset,view.Y-412*scale.Scale)))
end
render=function()
 if closed then return end
 if Bridge.unified then return end
 local s=controller.state
 startButton.Text=s.enabled and"停止 / F8"or(s.busy and"正在结束…"or"开始监听")
 afkButton.Text=afkEnabled and"AFK：开"or"AFK：关"
 for r,b in pairs(rarityButtons)do b.Text=(Settings.rarities[r]and"✓ "or"□ ")..r end
 statusLabel.Text=s.phase.."\n"..boundStatus..(lease.pending and" · RPC在途"or"")..(lease.review and" · 待核对"or"")
 countsLabel.Text=string.format("播报 %d · 队列 %d · 成功 %d · 未捕获 %d",s.stats.received,#s.queue,s.stats.success,s.stats.failed)
 local lines={}
 for i=math.max(1,#s.logs-3),#s.logs do table.insert(lines,s.logs[i].text)end
 logLabel.Text=#lines>0 and table.concat(lines,"\n")or"先停止其他移动任务；点击开始后只处理新播报。"
end
local function report()
 local data={version=11,enabled=controller.state.enabled,busy=controller.state.busy,phase=controller.state.phase}
 local ok,result=pcall(function()return Http:JSONEncode(data)end)
 return ok and result or"状态编码失败"
end
shared.S0LWildCatchGetReport=report
track(startButton.Activated:Connect(function()
 if controller.state.enabled then controller:stop("用户停止")
 else pinnedCharacter=player.Character;controller:start()end
end))
for r,b in pairs(rarityButtons)do track(b.Activated:Connect(function()
 if controller.state.enabled then controller:notice("先停止再修改品质，避免Hold中途取消");return end
 Settings.rarities[r]=not Settings.rarities[r];render()
end))end
track(afkButton.Activated:Connect(function()afkEnabled=not afkEnabled;nextAFK=os.clock()+math.random(600,1080);render()end))
track(paramsButton.Activated:Connect(function()
 parametersOpen=not parametersOpen;parameterPanel.Visible=parametersOpen;paramsButton.Text=parametersOpen and"参数 ▾"or"参数 ▸"
 body.CanvasSize=UDim2.fromOffset(0,parametersOpen and 548 or 346)
 if parametersOpen then body.CanvasPosition=Vector2.new(0,160)else body.CanvasPosition=Vector2.new(0,0)end
end))
track(reportButton.Activated:Connect(function()
 local value=report()
 if type(setclipboard)=="function"and pcall(setclipboard,value)then controller:notice("完整报告已复制")
 else controller:notice("剪贴板不可用；用shared.S0LWildCatchGetReport()读取")end
end))
track(unlockButton.Activated:Connect(function()
 if controller.state.enabled or controller.state.busy or lease.pending then controller:notice("任务或RPC仍在进行，不能解锁");return end
 lease.review=false;lease.holding=nil;controller:notice("已按手动核对结果解锁；不会重放旧请求")
end))
track(UIS.InputBegan:Connect(function(input)
 if not Bridge.unified and input.KeyCode==Enum.KeyCode.F8 then controller:stop("F8停止")end
end))
local dragging,dragInput,dragAt,dragOrigin=false,nil,nil,nil
track(title.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  dragging=true;dragInput=input;dragAt=input.Position;dragOrigin=frame.Position
 end
end))
track(UIS.InputChanged:Connect(function(input)
 if dragging and(input==dragInput or input.UserInputType==Enum.UserInputType.MouseMovement)then
  local delta=input.Position-dragAt;frame.Position=UDim2.fromOffset(dragOrigin.X.Offset+delta.X,dragOrigin.Y.Offset+delta.Y)
 end
end))
track(UIS.InputEnded:Connect(function(input)
 if input==dragInput or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false;dragInput=nil end
end))
track(minimize.Activated:Connect(function()
 minimized=not minimized;body.Visible=not minimized;frame.Size=UDim2.fromOffset(440,minimized and 42 or 412);minimize.Text=minimized and"+"or"—"
end))
if workspace.CurrentCamera then track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))end
local function cleanup()
 if closed then return end
 controller:destroy();closed=true
 if timer then pcall(task.cancel,timer)end
 if eventConnection then eventConnection:Disconnect();eventConnection=nil end
 for _,c in ipairs(connections)do c:Disconnect()end;table.clear(connections)
 if shared.S0LWildCatchGetReport==report then shared.S0LWildCatchGetReport=nil end
 if shared.__S0LWildCatchCleanup==cleanup then shared.__S0LWildCatchCleanup=nil end
 if gui.Parent then gui:Destroy()end
end
shared.__S0LWildCatchCleanup=cleanup
track(gui.Destroying:Connect(cleanup));track(closeButton.Activated:Connect(cleanup))
local function pulse()
 if closed then return end
 local nextEvent=child(child(service("WildPetService"),"RE"),"RareSpawned")
 if nextEvent~=eventRemote then
  if eventConnection then eventConnection:Disconnect();eventConnection=nil end
  eventRemote=nextEvent
  if eventRemote and eventRemote:IsA("RemoteEvent")then
   eventConnection=eventRemote.OnClientEvent:Connect(function(payload)controller:onEvent(payload)end)
  end
 end
 boundStatus=(eventConnection and"播报已连接"or"等待播报")..(remote("BeginHold")and remote("Release")and" · 捕捉接口已同步"or" · 等待捕捉接口")
 if controller.state.enabled and (not Bridge.unified or controller.state.busy)then
  local ok,why=ready();if not ok then controller:stop(why)end
 end
 if afkEnabled and os.clock()>=nextAFK then
  nextAFK=os.clock()+math.random(600,1080)
  local ok,err=pcall(function()
   local vim=game:GetService("VirtualInputManager")
   vim:SendKeyEvent(true,Enum.KeyCode.F13,false,game)
   -- No yield between down/up: closing cannot strand a pressed key.
   vim:SendKeyEvent(false,Enum.KeyCode.F13,false,game)
  end)
  afkStatus=ok and"F13已发送（不保证后台或重连）"or"F13不可用"
  if not ok then afkEnabled=false;controller:notice("AFK输入不可用："..Core.clip(err,100))end
 end
 render();timer=task.delay(1,pulse)
end
fit();pulse();render()
controller:notice("默认停止；先暂停其他移动任务并装备捕捉球，再点击开始监听")

gui.Enabled=false
env.listening=function()return Bridge.link end
env.baitAvailable=function()local r=remote("Drop");return r~=nil and r:IsA("RemoteFunction")end
return {controller=controller,state=controller.state,settings=Settings,lease=lease,gui=gui,cleanup=cleanup,
 report=report,env=env,core=Core,
 start=function(automatic)
 if not automatic and not lease.pending and not controller.state.busy then
  lease.review=false;lease.holding=nil;controller.state.unconfirmed=0
 end
 pinnedCharacter=player.Character;return controller:start()
end,
 stop=function(reason)controller:stop(reason)end}

end)(Bridge)
-- HUB_COORDINATOR_BEGIN
local function makeCoordinator(Fish: any,Wild: any,Bridge: HubBridge,env: any)
 local c={last="就绪",returning=false,fishFailure=nil,preparing=false,retryAt=0}
 Bridge.fishBusy=function()return Fish.state.busy end
 local originalPump=Wild.controller.pump
 function c:note(message)self.last=message;env.changed()end
 Bridge.catchPending=function()return Wild.lease.pending~=nil or Bridge.captureBusy end
 Bridge.blockFish=function(kind)
  if Bridge.closed then return"面板已关闭"end
  if Bridge.manualRequested then return"手动传送正在等待旧动作退出"end
  if c.preparing then return"正在等待围栏动作退出，准备捕捉"end
  if Bridge.owner~=nil then return"移动任务进行中："..Bridge.owner end
  if kind=="fish"and Breed and Breed.state.breedOn then return"繁殖运行中；先关闭繁殖，再开启钓鱼"end
  if Wild.lease.pending then return"等待上一捕捉请求返回，稍后可启动"end
 end
 function c:rememberBall()return true end
 function c:setLink(value,automatic)
  if Bridge.closed then return false end
  if not value then
   Bridge.autoCatchArmed=false
   Bridge.link=false;Bridge.restartCatch=false;Bridge.captureRequested=false;Wild.stop("自动捕捉已关闭");self:note("自动捕捉：关");return true
  end
  Bridge.link=true
  self:rememberBall()
  if Wild.lease.pending or Wild.state.busy then
   Bridge.link=true;Bridge.restartCatch=true;self:note("已开启捕捉，等待旧请求退出后重新监听");return true
  end
  if not Wild.start(automatic)then
   self.retryAt=os.clock()+5;self:note("自动捕捉保持开启 · "..(Wild.state.lastNotice or"等待接口、角色或请求恢复"))
   return true
  end
  Bridge.link=true;self:note("自动捕捉：开，匹配后在安全边界交接");return true
 end
 function c:updateSettled()
  if Bridge.fishUnsettled and env.fishStat then
   local now=env.fishStat()
   if type(now)=="number"and type(Bridge.fishUnsettledStat)=="number"and now>Bridge.fishUnsettledStat then
    Bridge.fishUnsettled=false;Fish.state.nativeRoundPending=false;Fish.state.castOutstanding=false
   end
  end
 end
 function c:stopAll(reason)
  if Fish.state.castOutstanding or Fish.state.nativeRoundPending then
   Bridge.fishUnsettled=true;Bridge.fishUnsettledStat=env.fishStat and env.fishStat()or nil
  end
  Bridge.autoCatchArmed=false
  Bridge.epoch+=1;Bridge.link=false;Bridge.restartCatch=false;Bridge.captureRequested=false
  Wild.stop(reason or"已全部停止");Fish.stop();if Breed then Breed.stop()end
  local t=Bridge.eggTicket
  if t and not t.started then t.done=true;t.result=table.pack(false,"全部停止，未执行删鸡蛋");Bridge.eggTicket=nil end
  self:note(reason or"已全部停止；不再自动返回或恢复")
 end
 function c:pauseActions(reason)
  -- Keep capture intent, while stopping unsafe movements/other work.
  Bridge.epoch+=1;Bridge.restartCatch=false;Bridge.captureRequested=false
  Wild.stop(reason);Fish.stop();if Breed then Breed.stop()end
  local t=Bridge.eggTicket
  if t and not t.started then t.done=true;t.result=table.pack(false,reason);Bridge.eggTicket=nil end
  self.retryAt=os.clock()+5;self:note(reason.." · 自动捕捉仍开启，等待恢复")
 end
 function c:startFishing()
  if Bridge.closed then return false end
  local blocked=Bridge.blockFish("fish")
  if blocked then self.fishFailure=blocked;self:note(blocked);return false end
  if Fish.state.busy then self.fishFailure="钓鱼或补给事务仍在进行";self:note(self.fishFailure);return false end
  self.fishFailure=nil
  if Bridge.link then self:rememberBall()end
  Fish.launch("fish")
  if Fish.state.busy then self:note("钓鱼运行中")
  elseif not Fish.state.launchAccepted then self.fishFailure=Fish.status.Text;self:note(self.fishFailure)
  else self:note(Fish.status.Text)end
  return Fish.state.busy
 end
 function c:dispatch(fromFish)
  if Bridge.closed then return false,"已关闭"end
  if not Bridge.link or not Wild.state.enabled or #Wild.state.queue==0 then return true end
  self:updateSettled()
  if Bridge.fishUnsettled then self:note("上次钓鱼回合未确认；先完成该回合再交接捕捉");return true end
  if Bridge.captureBusy or self.preparing then return false,"上一捕捉仍在交接或结束"end
  if Fish.lease.pending or Fish.lease.review then
   self:note("钓鱼请求在途或待核对，暂不交接");return false,self.last
  end
  if Fish.state.castOutstanding or Fish.state.nativeRoundPending then
   Bridge.fishUnsettled=true
   Bridge.fishUnsettledStat=env.fishStat and env.fishStat()or nil
   self:note("等待当前渔获确认，捕捉队列保留，未关闭自动捕捉")
   return true
  end
  Bridge.captureRequested=true
  self.preparing=true
  local gateEpoch=Bridge.epoch;local drainDeadline=os.clock()+10
  while Breed and(Breed.state.teleporting or(Breed.state.actionCount or 0)>0)do
   if Bridge.closed or Bridge.epoch~=gateEpoch then self.preparing=false;Bridge.captureRequested=false;return false,"已停止"end
   if os.clock()>=drainDeadline then
    self.preparing=false;Bridge.captureRequested=false;self:note("繁殖/出售请求尚未退出，保留捕捉队列，未传送")
    return true
   end
   env.wait(.05)
  end
  local char,saved=env.characterFrame()
  if not char or not saved then self.preparing=false;Bridge.captureRequested=false;return false,"角色未就绪"end
  local remembered,why=self:rememberBall()
  if not remembered then
   self.preparing=false;Bridge.captureRequested=false;Wild.stop("未确定捕捉工具，未传送")
   self:note(why);return true
  end
  local epoch=Bridge.epoch
  local returnToBreed=not fromFish and Breed and(Breed.state.breedOn==true or Breed.state.feedRunning==true or Breed.state.feedPending~=nil)
  Bridge.captureBusy=true;self.preparing=false;Bridge.owner="catch"
  Fish.state.stop=false
  self:note(fromFish and"本轮已结算 → 暂停钓鱼并捕捉"or"开始独立捕捉")
  local confirmedBefore=Wild.state.inventoryConfirmed or 0
  local ok,err=pcall(function()
   if not Bridge.pause(2,5,function()return not Bridge.closed and Bridge.epoch==epoch end)then return end
   originalPump(Wild.controller)
   while Wild.state.busy do
    if Bridge.closed or Bridge.epoch~=epoch then return end
    env.wait(.05)
   end
   if Bridge.closed or Bridge.epoch~=epoch then return end
   if (Wild.state.unconfirmed or 0)>0 then
    self:note("本次目标未完成；不计成功，保持后续监听")

    Wild.state.unconfirmed=0
   end
   if Wild.lease.pending or Wild.lease.review or Wild.lease.holding then
    self:pauseActions("捕捉状态待核对，钓鱼未恢复");return
   end
   if not env.sameCharacter(char)then self:pauseActions("角色已变化，钓鱼未恢复");return end
   if fromFish or returnToBreed then
    self.returning=true;self:note(fromFish and"捕捉结束 → 返回原钓鱼站位"or"捕捉结束 → 返回原繁殖围栏站位")
    local returned,reason=env.returnTo(saved)
    if not returned then self:pauseActions(reason or"返回失败，钓鱼未恢复");return end
    if Bridge.closed or Bridge.epoch~=epoch then return end
    if fromFish then
    local equipped,reason=false,nil
    for _=1,3 do
     if Bridge.closed or Bridge.epoch~=epoch then return end
     equipped,reason=Fish.ensureRod();if equipped then break end
     env.wait(.3)
    end
    if not equipped then self:pauseActions(reason or"鱼竿装备失败，未恢复");return end
    if not Bridge.pause(2,5,function()return not Bridge.closed and Bridge.epoch==epoch end)then return end
    self:note("已返回钓点，继续钓鱼")
    else
     if not Bridge.pause(2,5,function()return not Bridge.closed and Bridge.epoch==epoch end)then return end
     self:note(Breed.state.breedOn and not Breed.state.breedCancelled and"已返回围栏，繁殖按原开关继续"or"已返回围栏，繁殖保持关闭")
    end
   else self:note("独立捕捉结束，继续监听")end
   if Bridge.link and not Wild.state.enabled and not Wild.lease.pending and not Wild.lease.review then Wild.start(true)end
  end)
  self.returning=false;Bridge.captureBusy=false;Bridge.captureRequested=false;Bridge.owner=nil
  if not ok then self:pauseActions("联动错误："..tostring(err));return false,self.last end
  if Bridge.closed or Bridge.epoch~=epoch then return false,"已停止，不恢复钓鱼"end
  return true
 end
 Wild.controller.pump=function(self)
  if Bridge.closed or Bridge.manualRequested or not Bridge.link or Bridge.captureBusy or c.preparing then return end
  if Fish.state.busy or Bridge.owner~=nil then
   Bridge.captureRequested=true
   c:note("目标已排队，等待当前钓鱼/补给事务结束")
   return
  end
  env.spawn(function()c:dispatch(false)end)
 end
 Bridge.boundary=function()
  if Bridge.closed or Fish.cancelled()then return false,"已停止"end
  Fish.afkStep(true) -- Fishing stays busy across rounds; service AFK only at this safe boundary.
  local ok,why=c:dispatch(true)
  if not ok then return false,why end
  if not Fish.cancelled()then c:runEgg()end
  return not Fish.cancelled(),"已停止"
 end
 function c:runEgg()
  local t=Bridge.eggTicket;if not t or t.done or t.started or Bridge.owner then return end
  if Bridge.captureBusy or self.preparing or Bridge.captureRequested or Bridge.manualRequested then return end
  if Bridge.link and #Wild.state.queue>0 then return end
  if Fish.state.castOutstanding or Fish.state.nativeRoundPending or Fish.lease.pending or Wild.lease.pending then return end
  if t.cancelled and t.cancelled()then
   t.done=true;t.result=table.pack(false,"删除已停止");Bridge.eggTicket=nil;return
  end
  t.started=true;Bridge.owner="eggs"
  local result=table.pack(pcall(t.run))
  t.result=result[1]and table.pack(table.unpack(result,2,result.n))or table.pack(false,tostring(result[2]))
  t.done=true;if Bridge.eggTicket==t then Bridge.eggTicket=nil end
  Bridge.owner=nil
 end
 Bridge.maintenanceGate=function()
  repeat
   if not Bridge.pause(4,5,function()return not Bridge.closed and not Fish.cancelled()end)then return false end
   if Bridge.link and #Wild.state.queue>0 then
    if not c:dispatch(Fish.state.jobKind=="fish")then return false end
   else return not Fish.cancelled()end
  until Bridge.closed or Fish.cancelled()
  return false
 end
 Bridge.fishFinished=function(message,success)
  if not Bridge.closed then
   if Fish.state.stop or success then c.fishFailure=nil else c.fishFailure=message end
   c:note(message)
  end
 end
 function c:tick()
  if Bridge.closed then return end
  self:updateSettled()

  if Bridge.restartCatch and not Wild.state.busy and not Wild.lease.pending then
   Bridge.restartCatch=false;self:setLink(true,true)
  end
  if Bridge.link and not Wild.state.enabled and not Wild.state.busy and not Bridge.captureBusy and not self.preparing
   and not Wild.lease.pending and os.clock()>=self.retryAt then
   self.retryAt=os.clock()+5
   if Wild.lease.review or Wild.lease.holding then self:note("自动捕捉保持开启 · 请求结果待核对，未重发")
   elseif Wild.start(true)then self:note("自动捕捉已恢复监听")
   else self:note("自动捕捉保持开启 · "..(Wild.state.lastNotice or"等待数据同步"))end
  end
  if Bridge.link and not Fish.state.busy and not Bridge.captureBusy and #Wild.state.queue>0 then
   Wild.controller:pump()
  end
  if not Fish.state.busy then self:runEgg()end
 end
 return c
end
-- HUB_COORDINATOR_END

local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Http=game:GetService("HttpService")
local player=Players.LocalPlayer
local health={captureStarted=nil,stallReported=false}
local redraw
local Coordinator=makeCoordinator(Fish,Wild,Bridge,{changed=function()if redraw then redraw()end end,
 wait=task.wait,spawn=task.spawn,discoverBall=function()return nil end,fishStat=function()return player:GetAttribute("Stat_FishCaught")end,
 characterFrame=function()local char,root=Fish.actor();return char,root and root.CFrame end,
 sameCharacter=function(char)return player.Character==char and Fish.actor()==char end,
 returnTo=function(frame)return Fish.moveStable(frame,true)end})
-- Two root connections plus a bounded catch-up sweep. No workspace-wide scan.
local function makeSpawnWatcher(env)
 local w={root=nil,connections={},observed=setmetatable({},{__mode="k"}),nextScan=0,closed=false,status="等待SPAWN数据"}
 local function clearConnections()
  for _,c in ipairs(w.connections)do c:Disconnect()end;table.clear(w.connections)
 end
 function w:observe(obj)
  if self.closed or not env.enabled()or obj.Parent~=self.root then return end
  if env.island(obj:GetAttribute("Zone"))~="Spawn"then return end
  local rarity=env.rarity(obj:GetAttribute("Rarity"))
  if not rarity or not env.selected(rarity)then self.observed[obj]=nil;return end
  local id,name=obj.Name,obj:GetAttribute("PetName")
  if not env.uuid(id)or type(name)~="string"or name==""then return end
  local lifetime=obj:GetAttribute("Lifetime");local serverNow=env.serverNow()
  if type(lifetime)=="number"and serverNow and lifetime<=serverNow then return end
  local fingerprint=id.."|"..name.."|"..rarity
  if self.observed[obj]==fingerprint or env.known(id,name)then return end
  if env.hasLocation and not env.hasLocation(obj)then return end
  if env.enqueue({TargetId=id,PetName=name,Rarity=rarity,Place="on Spawn Island"})then
   self.observed[obj]=fingerprint
  end
 end
 function w:step()
  if self.closed then return end
  local root=env.root()
  if root~=self.root then
   clearConnections();self.root=root;self.observed=setmetatable({},{__mode="k"});self.nextScan=0
   if root then
    table.insert(self.connections,root.ChildAdded:Connect(function(o)self:observe(o)end))
    table.insert(self.connections,root.ChildRemoved:Connect(function(o)self.observed[o]=nil end))
   end
  end
  if not root then self.status="等待WildPets同步";return end
  local enabled=env.enabled()
  if enabled~=self.wasEnabled then
   self.wasEnabled=enabled;self.observed=setmetatable({},{__mode="k"});self.nextScan=0
  end
  if not enabled then self.status="随自动捕捉关闭";return end
  if env.now()<self.nextScan then return end
  self.nextScan=env.now()+2;local count=0
  for i,obj in ipairs(root:GetChildren())do
   if i>2000 then break end
   if env.island(obj:GetAttribute("Zone"))=="Spawn"then count+=1 end
   self:observe(obj)
  end
  self.status=count>0 and("SPAWN已同步 "..count.." 个条目")or"未发现Zone=SPAWN的同步条目"
 end
 function w:destroy()self.closed=true;clearConnections();self.root=nil;table.clear(self.observed)end
 return w
end

local spawnWatcher=makeSpawnWatcher({root=function()return workspace:FindFirstChild("WildPets")end,
 enabled=function()return Bridge.link and not Bridge.closed end,now=os.clock,
 island=function(v)return Wild.core.island(v,Wild.settings.aliases)end,
 rarity=Wild.core.rarity,uuid=Wild.core.uuid,serverNow=Wild.env.serverNow,
 selected=function(r)return Wild.settings.rarities[r]end,
 hasLocation=function(obj)
  local r=Wild.env.get(obj.Name);if not r then return false end
  local point=Wild.env.petPosition(r);return Wild.core.xyz(point)~=nil
 end,
 known=function(id,name)
  if Wild.state.done[id]or Wild.state.activeTargetId==id then return true end
  for _,e in ipairs(Wild.state.queue)do
   if e.TargetId==id or(e.PetName==name and e.Island=="Spawn")then return true end
  end
  return false
 end,enqueue=function(e)return Wild.controller:onEvent(e)end})

local originalPetPosition=Wild.env.petPosition
Wild.env.petPosition=function(row)
 local base,source=originalPetPosition(row)
 if source=="UUID物理模型"or source=="显式ID物理模型"then return base,source end
 local radius=math.min(128,16*(Wild.state.searchPass or 1))
 local visuals=workspace:FindFirstChild("WildPetVisuals");local candidates={}
 if visuals then for i,obj in ipairs(visuals:GetChildren())do
  if i>800 then break end
  local a=obj:GetAttributes()
  if obj.Name==row.PetName or a.PetName==row.PetName then
   local physical=obj:IsA("BasePart")or(obj:IsA("Model")and(obj.PrimaryPart or obj:FindFirstChildOfClass("BasePart")))
   if physical then
    local ok,cf=pcall(function()return obj:IsA("Model")and obj:GetPivot()or obj.CFrame end)
    if ok then
     local q={cf.Position.X,cf.Position.Y,cf.Position.Z}
     if math.min(Wild.core.distance(q,row.Origin),Wild.core.distance(q,row.Target),Wild.core.distance(q,base))<=radius
      and(not a.Rarity or Wild.core.rarity(a.Rarity)==Wild.core.rarity(row.Rarity))then table.insert(candidates,q)end
    end
   end
  end
 end end
 if #candidates==1 then return candidates[1],"附近唯一同名物理模型候选"end
 return base,source
end
Wild.env.equip=function(_)
 local generation=Wild.state.generation;local epoch=Bridge.epoch
 local function alive()return not Bridge.closed and Bridge.epoch==epoch and Wild.controller:alive(generation)end
 return Fish.equipCaptureSlot(alive)
end
local function inventorySnapshot()
 local container=player:FindFirstChild("Inventory");local ids={}
 if container then for _,v in ipairs(container:GetChildren())do ids[v.Name]=true end end
 return {container=container,ids=ids}
end
Wild.env.snapshotInventory=inventorySnapshot
Wild.env.confirmInventory=function(event,before,response,alive)
 if not before or not before.container then return false,{reason="捕捉前Inventory未加载"}end
 local untilAt=os.clock()+12;local lastId,stable=nil,0;local observed={}
 repeat
  if not alive()then return false,{reason="核对期间停止"}end
  if player:FindFirstChild("Inventory")~=before.container then return false,{reason="Inventory已替换"}end
  local candidates={};observed={}
  for _,obj in ipairs(before.container:GetChildren())do
   if not before.ids[obj.Name]then
    local a=obj:GetAttributes();local name=a.PetName or a.Name
    if #observed<8 then table.insert(observed,{id=obj.Name,PetName=name,Rarity=a.Rarity})end
    if name==event.PetName and Wild.core.rarity(a.Rarity)==event.Rarity then
     if not response.PetId or obj.Name==response.PetId then table.insert(candidates,obj.Name)end
    end
   end
  end
  if #candidates==1 then
   if lastId==candidates[1]then stable+=1 else lastId=candidates[1];stable=1 end
   if stable>=3 then return true,{id=lastId,PetName=event.PetName,Rarity=event.Rarity,confirmedAt=os.clock()}end
  else lastId=nil;stable=0 end
  task.wait(.2)
 until os.clock()>=untilAt
 return false,{reason="12秒内未发现唯一且稳定的新增匹配宠物",observed=observed}
end
local gui=Instance.new("ScreenGui");gui.Name="S0LFieldHub";gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild("PlayerGui")
local frame=Instance.new("Frame");frame.Name="Panel";frame.Size=UDim2.fromOffset(400,338);frame.Position=UDim2.fromOffset(16,72)
frame.BackgroundColor3=Color3.fromRGB(17,23,32);frame.Active=true;frame.Parent=gui
Bridge.rootFrame=frame
local connections={}
local timer
local page="breed"
local drawer=nil
local minimized=false
local function track(c)table.insert(connections,c);return c end
local function round(o,r)
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,r or 8);corner.Parent=o
end
round(frame,12)
local accent=Color3.fromRGB(96,216,177)
local muted=Color3.fromRGB(142,158,178)
local function control(parent,name,value,x,y,w,h,kind)
 local o=Instance.new(kind or"TextLabel");o.Name=name;o.Text=value;o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h)
 o.BackgroundColor3=Color3.fromRGB(30,40,54);o.TextColor3=Color3.fromRGB(227,235,246);o.TextSize=12;o.Font=Enum.Font.Gotham
 o.TextWrapped=true;o.Parent=parent
 if kind=="TextBox"then o.ClearTextOnFocus=false end
 if kind then round(o,7)else o.BackgroundTransparency=1;o.TextXAlignment=Enum.TextXAlignment.Left end
 return o
end
local title=control(frame,"Title","S0L · 孵化中心",12,4,140,30);title.Active=true
local globalStop=control(frame,"StopAll","停止",190,5,54,28,"TextButton")
globalStop.TextColor3=Color3.fromRGB(255,167,163)
local afk=control(frame,"AFK","AFK 开",250,5,68,28,"TextButton")
local mini=control(frame,"Minimize","—",324,5,30,28,"TextButton")
local close=control(frame,"Close","×",360,5,28,28,"TextButton")
local nav=Instance.new("ScrollingFrame");nav.CanvasSize=UDim2.fromOffset(0,272);nav.ScrollBarThickness=2;nav.BorderSizePixel=0;nav.Name="Navigation";nav.BackgroundTransparency=1;nav.Position=UDim2.fromOffset(8,46);nav.Size=UDim2.fromOffset(64,224);nav.Parent=frame
local catchNav=control(nav,"Catch","捕捉",0,0,62,28,"TextButton")
local fishNav=control(nav,"Fishing","钓鱼",0,34,62,28,"TextButton")
local extraNav={}
for i,spec in ipairs({{"delete","删宠物"},{"breed","孵化"},{"eggs","删鸡蛋"},{"feed","喂食"},{"about","关于"},{"teleport","传送"}})do
 extraNav[spec[1]]=control(nav,spec[1],spec[2],0,68+(i-1)*34,62,28,"TextButton")
end
local content=Instance.new("Frame");content.Name="Content";content.BackgroundTransparency=1;content.Position=UDim2.fromOffset(82,44);content.Size=UDim2.fromOffset(306,246);content.Parent=frame
local fishPage=Instance.new("ScrollingFrame");fishPage.Name="FishPage";fishPage.Size=UDim2.fromScale(1,1);fishPage.BackgroundTransparency=1
fishPage.CanvasSize=UDim2.fromOffset(0,284);fishPage.ScrollBarThickness=2;fishPage.Parent=content
local startFish=control(fishPage,"StartFishing","开始钓鱼",0,0,200,32,"TextButton");startFish.BackgroundColor3=accent;startFish.TextColor3=Color3.fromRGB(10,30,25)
local stopFish=control(fishPage,"StopFishing","停止全部",208,0,92,32,"TextButton")
local fishMetrics=control(fishPage,"FishMetrics","",0,36,300,24)
local point1=control(fishPage,"Point1","钓点 1",0,66,146,30,"TextButton")
local point2=control(fishPage,"Point2","钓点 2",154,66,146,30,"TextButton")
local bait=control(fishPage,"Bait","",0,104,300,30,"TextButton")
control(fishPage,"RateLabel","点击频率 / 秒",0,142,180,28)
local rate=control(fishPage,"Rate","10",208,142,92,28,"TextBox")
local low=control(fishPage,"LowBait","不足100 → 补3600：关",0,178,300,30,"TextButton")
control(fishPage,"MoreLabel","更多",0,214,300,18).TextColor3=muted
local supply=control(fishPage,"Supply","补给",0,238,94,30,"TextButton")
local sale=control(fishPage,"Sale","出售",102,238,94,30,"TextButton")
local fishSettings=control(fishPage,"Settings","设置",204,238,96,30,"TextButton")
local baitPopup=Instance.new("Frame");baitPopup.Name="BaitPopup";baitPopup.Position=UDim2.fromOffset(0,138);baitPopup.Size=UDim2.fromOffset(300,124)
baitPopup.BackgroundColor3=Color3.fromRGB(35,50,65);baitPopup.Visible=false;baitPopup.ZIndex=20;baitPopup.Parent=fishPage;round(baitPopup,8)
for i,id in ipairs(Fish.baits)do
 local b=control(baitPopup,"Bait_"..id,id,4,2+(i-1)*30,292,28,"TextButton");b.ZIndex=21
 track(b.Activated:Connect(function()
  if not Fish.state.busy and not Bridge.captureBusy then Fish.setBait(id)end
  baitPopup.Visible=false;if redraw then redraw()end
 end))
end
local catchPage=Instance.new("ScrollingFrame");catchPage.Name="CatchPage";catchPage.Size=UDim2.fromScale(1,1);catchPage.BackgroundTransparency=1
catchPage.CanvasSize=UDim2.fromOffset(0,302);catchPage.ScrollBarThickness=2;catchPage.Visible=false;catchPage.Parent=content
local link=control(catchPage,"Link","自动捕捉：关",0,0,300,34,"TextButton")
local filterButtons={}
for i,r in ipairs({"Divine","Godly","Secret","Exclusive"})do
 local x=(i-1)%2*154;local y=44+math.floor((i-1)/2)*34
 filterButtons[r]=control(catchPage,"Rarity_"..r,"✓ "..r,x,y,146,28,"TextButton")
end
local catchStats=control(catchPage,"CatchStats","",0,116,300,22)
control(catchPage,"ToolLabel","手持：自动装备并验证 LassoBall",0,142,300,20).TextColor3=muted
local tool=control(catchPage,"CaptureTool",Wild.settings.toolName,0,166,300,30,"TextBox")
local catchParameters=control(catchPage,"CatchParameters","捕捉参数",0,204,146,30,"TextButton")
local unlock=control(catchPage,"Unlock","核对后解锁",154,204,146,30,"TextButton")
local catchSummary=control(catchPage,"CatchSummary","",0,242,300,48);catchSummary.TextColor3=muted
local breedPages={}
for name,panel in pairs(Breed.pages)do
 if name=="delete"then panel.Visible=false;continue end
 local host=Instance.new("ScrollingFrame");host.Name="Breed_"..name;host.Size=UDim2.fromScale(1,1);host.BackgroundTransparency=1
 host.CanvasSize=UDim2.fromOffset(0,name=="breed"and 410 or 360);host.ScrollBarThickness=2;host.Visible=false;host.Parent=content
 panel.Parent=host;panel.Position=UDim2.fromOffset(4,4);panel.Size=UDim2.new(1,-8,0,360);panel.Visible=true;breedPages[name]=host
end
breedPages.delete=Fish.pages.sale;Fish.pages.sale.Parent=content;Fish.pages.sale.Position=UDim2.fromOffset(0,0);Fish.pages.sale.Size=UDim2.fromScale(1,1);Fish.pages.sale.Visible=false
local collect=control(Breed.pages.breed,"Collect","远程收集 / 每10秒：开",0,200,280,30,"TextButton")
local collectStatus=control(Breed.pages.breed,"CollectStatus","等待远程收集",0,238,280,54)
local teleportPage=Instance.new("Frame");teleportPage.BackgroundTransparency=1;teleportPage.Size=UDim2.fromScale(1,1);teleportPage.Visible=false;teleportPage.Parent=content
control(teleportPage,"TeleportNote","先停止业务并等待旧动作退出，随后立即传送。",0,0,300,40)
local islandButtons={}
for i,island in ipairs({"Leviathan","Reef","Kelp","Ruins","Caves","Abyss","Glacier","Volcano"})do
 islandButtons[island]=control(teleportPage,island,island,((i-1)%2)*154,48+math.floor((i-1)/2)*40,146,32,"TextButton")
end
local drawerHost=Instance.new("Frame");drawerHost.Name="Drawer";drawerHost.Size=UDim2.fromScale(1,1);drawerHost.BackgroundTransparency=1;drawerHost.Visible=false;drawerHost.Parent=content
local back=control(drawerHost,"Back","‹ 返回",0,0,300,28,"TextButton")
local drawerBody=Instance.new("Frame");drawerBody.Name="DrawerBody";drawerBody.Position=UDim2.fromOffset(0,34);drawerBody.Size=UDim2.new(1,0,1,-34);drawerBody.BackgroundTransparency=1;drawerBody.Parent=drawerHost
-- Reuse the existing bound advanced controls, keeping the default two-page interface small.
for _,key in ipairs({"supply","settings"})do
 local p=Fish.pages[key];p.Parent=drawerBody;p.Position=UDim2.fromOffset(0,0);p.Size=UDim2.fromScale(1,1);p.Visible=false
end
local catchDetails=Instance.new("ScrollingFrame");catchDetails.Name="CatchDetails";catchDetails.Size=UDim2.fromScale(1,1);catchDetails.BackgroundTransparency=1
catchDetails.CanvasSize=UDim2.fromOffset(0,254);catchDetails.ScrollBarThickness=2;catchDetails.Visible=false;catchDetails.Parent=drawerBody
local catchBoxes={}
for i,spec in ipairs({{"fill","Release Fill",0,1},{"holdSeconds","Hold秒",.05,5},{"maxAttempts","最多尝试",1,10}})do
 local key=spec[1];local y=(i-1)*40
 control(catchDetails,key.."Label",spec[2],0,y,190,32)
 local box=control(catchDetails,key,tostring(Wild.settings[key]),208,y,92,32,"TextBox");catchBoxes[key]=box
 track(box.FocusLost:Connect(function()
  local value=tonumber(box.Text)
  if not Wild.core.finite(value)or value<spec[3]or value>spec[4]or(key=="maxAttempts"and value%1~=0)then
   box.Text=tostring(Wild.settings[key]);Coordinator:note("参数超出范围，已恢复");return
  end
  Wild.settings[key]=value;Coordinator:note("捕捉参数已更新")
 end))
end
control(catchDetails,"Note","Fill默认0.97、Hold默认0.15秒；两者与最佳强度的关系尚未验证。",0,126,300,64).TextColor3=muted
local copy=control(frame,"CopyReport","状态",8,298,62,30,"TextButton")
local status=control(frame,"Status","就绪",82,296,306,34);status.TextSize=11;status.TextColor3=muted
local function show()
 baitPopup.Visible=false
 for name,p in pairs(breedPages)do p.Visible=not drawer and page==name end
 teleportPage.Visible=not drawer and page=="teleport"
 fishPage.Visible=not drawer and page=="fish"
 catchPage.Visible=not drawer and page=="catch"
 drawerHost.Visible=drawer~=nil
 for _,key in ipairs({"supply","settings"})do Fish.pages[key].Visible=drawer==key end
 catchDetails.Visible=drawer=="catchSettings"
 catchNav.BackgroundColor3=page=="catch"and Color3.fromRGB(41,77,69)or Color3.fromRGB(30,40,54)
 fishNav.BackgroundColor3=page=="fish"and Color3.fromRGB(41,77,69)or Color3.fromRGB(30,40,54)
end
local function openDrawer(key)drawer=key;show();Fish.refresh()end
local touchLayout=UIS.TouchEnabled==true and UIS.KeyboardEnabled~=true
local panelHeight=touchLayout and 430 or 338
if touchLayout then
 frame.Size=UDim2.fromOffset(400,panelHeight)
 content.Size=UDim2.fromOffset(306,336);nav.Size=UDim2.fromOffset(64,330);nav.CanvasSize=UDim2.fromOffset(0,352)
 catchNav.Size=UDim2.fromOffset(62,36);fishNav.Size=UDim2.fromOffset(62,36);fishNav.Position=UDim2.fromOffset(0,44)
 for i,key in ipairs({"delete","breed","eggs","feed","about","teleport"})do
  extraNav[key].Position=UDim2.fromOffset(0,88+(i-1)*44);extraNav[key].Size=UDim2.fromOffset(62,36)
 end
 copy.Position=UDim2.fromOffset(8,390);status.Position=UDim2.fromOffset(82,388)
end
local function fit()
 local camera=workspace.CurrentCamera;local view=camera and camera.ViewportSize or Vector2.new(800,600)
 local keyboardY=UIS.OnScreenKeyboardPosition
 if UIS.OnScreenKeyboardVisible and keyboardY and keyboardY.Y>100 then view=Vector2.new(view.X,math.min(view.Y,keyboardY.Y-8))end
 local scale=frame:FindFirstChild("FitScale")
 if not scale then scale=Instance.new("UIScale");scale.Name="FitScale";scale.Parent=frame end
 scale.Scale=math.max(.4,math.min(1,(view.X-16)/400,(view.Y-16)/panelHeight))
 local width=(minimized and 244 or 400)*scale.Scale;local height=(minimized and 38 or panelHeight)*scale.Scale
 frame.Position=UDim2.fromOffset(math.max(0,math.min(frame.Position.X.Offset,view.X-width)),math.max(0,math.min(frame.Position.Y.Offset,view.Y-height)))
end
local function minimize()
 minimized=not minimized
 frame.Size=UDim2.fromOffset(minimized and 244 or 400,minimized and 38 or panelHeight)
 nav.Visible=not minimized;content.Visible=not minimized;copy.Visible=not minimized;status.Visible=not minimized;afk.Visible=not minimized
 title.Size=UDim2.fromOffset(minimized and 108 or 140,30)
 globalStop.Position=UDim2.fromOffset(minimized and 114 or 190,5)
 mini.Position=UDim2.fromOffset(minimized and 172 or 324,5);close.Position=UDim2.fromOffset(minimized and 208 or 360,5)
 mini.Text=minimized and"+"or"—";fit()
end
redraw=function()
 if Bridge.closed then return end
 local fish=Fish.state;local wild=Wild.state
 collect.Text=Bridge.collectEnabled and"远程收集 / 每10秒：开"or"远程收集：关"
 local last=Bridge.collectLast
 collectStatus.Text=last and(last.ok and last.reply~=false and"最近请求已返回；收益请核对游戏数值"or"最近收集异常或被服务器拒绝")or"等待远程CollectAll返回"
 for name,b in pairs(extraNav)do b.BackgroundColor3=page==name and Color3.fromRGB(41,77,69)or Color3.fromRGB(30,40,54)end
 startFish.Text=Bridge.captureBusy and"捕捉后继续钓鱼"or(fish.busy and"钓鱼 / 事务运行中"or"开始钓鱼")
 link.Text=Bridge.link and(Wild.state.enabled and"自动捕捉：开 · 含SPAWN"or"自动捕捉：开 · 等待恢复")or"自动捕捉：关"
 afk.Text=fish.afkOn and(fish.afkBackend and"AFK 开"or"AFK 待测")or"AFK 关"
 fishMetrics.Text=string.format("渔获 %d · 黄金 %d · %s",fish.catches,fish.gold,Bridge.captureBusy and"捕捉中"or("目标 "..(fish.liveRate or 10).." 次/秒"))
 bait.Text="鱼饵 · "..fish.bait.."  ▾"
 low.Text=fish.lowRefillEnabled and"不足100 → 补3600：开"or"不足100 → 补3600：关"
 point1.Text=(fish.pointIndex==1 and"● "or"").."钓点 1";point2.Text=(fish.pointIndex==2 and"● "or"").."钓点 2"
 catchStats.Text=string.format("已捕获 %d · 队列 %d",wild.stats.success,#wild.queue)
 for r,b in pairs(filterButtons)do b.Text=(Wild.settings.rarities[r]and"✓ "or"□ ")..r end
 catchSummary.Text=string.format("Fill %s · Hold %ss · 最多%d次\nF8停止全部；×关闭。",Wild.settings.fill,Wild.settings.holdSeconds,Wild.settings.maxAttempts)
 tool.Text="LassoBall · 自动装备验证";tool.TextEditable=false
 local detail=Bridge.captureBusy and Wild.state.phase or(Fish.state.busy and Fish.status.Text or Coordinator.last)
 if Wild.lease.review then detail="上次捕捉未确认（可停止后重开） · "..detail end
 status.Text=detail
 if page=="delete"or(drawer and drawer~="catchSettings")then Fish.refresh()end
end
local function report()
 local data={version=15,phase=Wild.state.phase,catchEnabled=Bridge.link,
  fishBusy=Fish.state.busy,fishStatus=Fish.status.Text,fishFailure=Coordinator.fishFailure,
  blocker=Bridge.blockFish("fish"),owner=Bridge.owner,message=Coordinator.last,
  handConfirmed=Fish.captureHeld(),breed=Breed.state.breedOn==true,
  eggDelete=Breed.state.sellOn==true,eggInterval=Breed.state.sellInterval,
  feedBusy=Breed.state.feedRunning==true,feedPending=Breed.state.feedPending~=nil,
  catchWorker=Wild.state.enabled,catchWait=Wild.state.lastNotice,
  spawn=spawnWatcher.status,afk={enabled=Fish.state.afkOn,status=Fish.state.afkStatus},
  refill=Fish.state.lowRefillEnabled,sell=Fish.state.autoSell}
 local ok,text=pcall(function()return Http:JSONEncode(data)end)
 return ok and text or tostring(text)
end
track(collect.Activated:Connect(function()Bridge.collectEnabled=not Bridge.collectEnabled;redraw()end))
for name,b in pairs(extraNav)do track(b.Activated:Connect(function()page=name;drawer=nil;show();redraw()end))end
for island,b in pairs(islandButtons)do track(b.Activated:Connect(function()
 if Bridge.manualRequested then Coordinator:note("上一手动传送仍在结束");return end
 Coordinator:stopAll("准备手动传送到 "..island)
 Bridge.manualRequested=true
 local epoch=Bridge.epoch
 task.spawn(function()
  local deadline=os.clock()+15
  while (Fish.state.busy or Wild.state.busy or Bridge.captureBusy or Fish.lease.pending or Wild.lease.pending or shared.__AutomationSellPending)and Bridge.epoch==epoch and not Bridge.closed and os.clock()<deadline do task.wait(.05)end
  if Bridge.epoch==epoch and not Bridge.closed then
   if Fish.state.busy or Wild.state.busy or Bridge.captureBusy or Fish.lease.pending or Wild.lease.pending or shared.__AutomationSellPending then
    Coordinator:note("旧动作尚未退出，本次未移动；可以稍后重试")
   else
    Bridge.owner="manual";Fish.state.stop=false
    local a=Wild.settings.anchors[island]
    local ok,why=Fish.moveDirect(CFrame.new(table.unpack(a.CFrame)),true)
    Coordinator:note(ok and("已到 "..island)or tostring(why))
    Bridge.owner=nil
   end
  end
  Bridge.manualRequested=false
 end)
end))end
track(startFish.Activated:Connect(function()Coordinator:startFishing()end))
track(stopFish.Activated:Connect(function()Coordinator:stopAll("手动停止钓鱼及联动")end))
track(globalStop.Activated:Connect(function()Coordinator:stopAll("全部停止 / F8")end))
track(link.Activated:Connect(function()Coordinator:setLink(not Bridge.link);redraw()end))
track(afk.Activated:Connect(function()Fish.setAFK(not Fish.state.afkOn);redraw()end))
track(catchNav.Activated:Connect(function()page="catch";drawer=nil;show();redraw()end))
track(fishNav.Activated:Connect(function()page="fish";drawer=nil;show();redraw()end))
track(back.Activated:Connect(function()drawer=nil;show()end))
track(supply.Activated:Connect(function()openDrawer("supply")end))
track(sale.Activated:Connect(function()page="delete";drawer=nil;show();redraw()end))
track(fishSettings.Activated:Connect(function()openDrawer("settings")end))
track(catchParameters.Activated:Connect(function()openDrawer("catchSettings")end))
track(point1.Activated:Connect(function()Fish.setPoint(1);redraw()end))
track(point2.Activated:Connect(function()Fish.setPoint(2);redraw()end))
track(low.Activated:Connect(function()Fish.toggleLow();redraw()end))
track(bait.Activated:Connect(function()
 if Fish.state.busy or Bridge.captureBusy then Coordinator:note("先停止，再切换鱼饵");return end
 baitPopup.Visible=not baitPopup.Visible
end))
track(rate.FocusLost:Connect(function()
 local n=tonumber(rate.Text)
 if not Fish.setRate(n)then rate.Text=tostring(Fish.state.liveRate or 10);Coordinator:note("频率须为1–60整数")end
 redraw()
end))

for r,b in pairs(filterButtons)do track(b.Activated:Connect(function()
 if Bridge.captureBusy then Coordinator:note("捕捉中暂不修改品质");return end
 Wild.settings.rarities[r]=not Wild.settings.rarities[r];redraw()
end))end
track(unlock.Activated:Connect(function()
 if Bridge.captureBusy or Fish.state.busy or Wild.state.busy or Wild.lease.pending or Fish.lease.pending then Coordinator:note("任务或请求仍在进行，不能解锁");return end
 Wild.lease.review=false;Wild.lease.holding=nil;Wild.state.unconfirmed=0
 Bridge.fishUnsettled=false;Fish.state.nativeRoundPending=false;Fish.state.castOutstanding=false
 Coordinator:note("已按手动核对结果解除捕捉/回合保护，未重发请求")
end))
track(copy.Activated:Connect(function()
 local value=report()
 if type(setclipboard)=="function"and pcall(setclipboard,value)then Coordinator:note("当前状态已复制")
 else Coordinator:note("剪贴板不可用")end
end))
track(mini.Activated:Connect(minimize))
track(UIS.InputBegan:Connect(function(input)if input.KeyCode==Enum.KeyCode.F8 then Coordinator:stopAll("F8全部停止")end end))
local dragging,inputStart,dragStart,positionStart=false,nil,nil,nil
track(title.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
  dragging=true;inputStart=input;dragStart=input.Position;positionStart=frame.Position
 end
end))
track(UIS.InputChanged:Connect(function(input)
 if dragging and(input==inputStart or input.UserInputType==Enum.UserInputType.MouseMovement)then
  local delta=input.Position-dragStart;frame.Position=UDim2.fromOffset(positionStart.X.Offset+delta.X,positionStart.Y.Offset+delta.Y)
 end
end))
track(UIS.InputEnded:Connect(function(input)
 if input==inputStart or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false;inputStart=nil;fit()end
end))
if workspace.CurrentCamera then track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))end
for _,signalName in ipairs({"TextBoxFocused","TextBoxFocusReleased"})do
 local signal=UIS[signalName]
 if signal then track(signal:Connect(function()task.defer(fit)end))end
end
for _,prop in ipairs({"OnScreenKeyboardVisible","OnScreenKeyboardPosition"})do
 local ok,signal=pcall(function()return UIS:GetPropertyChangedSignal(prop)end)
 if ok then track(signal:Connect(fit))end
end
local function cleanup()
 if Bridge.closed then return end
 Coordinator:stopAll("面板已关闭");Bridge.closed=true
 if timer then pcall(task.cancel,timer)end
 for _,c in ipairs(connections)do c:Disconnect()end;table.clear(connections)
 spawnWatcher:destroy();Wild.cleanup();Fish.cleanup();Breed.cleanup("hub close")
 -- Advanced pages are reparented to this GUI and are destroyed here.
 if gui.Parent then gui:Destroy()end
 if shared.__S0LFieldHubCleanup==cleanup then shared.__S0LFieldHubCleanup=nil end
 if shared.S0LFieldHubGetReport==report then shared.S0LFieldHubGetReport=nil end
end
shared.__S0LFieldHubCleanup=cleanup
shared.S0LFieldHubGetReport=report
track(close.Activated:Connect(cleanup));track(gui.Destroying:Connect(cleanup))
local function tick()
 if Bridge.closed then return end
 local now=os.clock()
 if Bridge.autoCatchArmed and now>=Bridge.autoCatchNext and not Bridge.manualRequested then
  Bridge.autoCatchNext=now+5
  if Coordinator:setLink(true,true)then Bridge.autoCatchArmed=false end
 end
 if Bridge.captureBusy then
  health.captureStarted=health.captureStarted or now
  if now-health.captureStarted>240 and not health.stallReported then
   health.stallReported=true
   critical("capture-timeout","捕捉超过240秒，停止后续动作并保留在途请求")
   Wild.stop("捕捉阶段超过240秒，终止后续动作并保留在途请求")
  end
 else health.captureStarted=nil;health.stallReported=false end

 local worked,why=pcall(function()spawnWatcher:step();Coordinator:tick();redraw()end)
 if not worked then critical("hub-tick",why)end
 if not Bridge.closed then timer=task.delay(.5,tick)end
end
Bridge.runtimeReady=true
Bridge.autoCatchArmed=true -- DEFAULT_CATCH_ON
show();fit();tick()

-- HUB_RUNTIME_END
end)
if not startupOK then for _,key in ipairs({"__S0LFieldHubCleanup","__S0LWildCatchCleanup","__S0LFishingRPCV2Cleanup","__Automation3x3Cleanup"})do if type(shared[key])=="function"then pcall(shared[key])end end;startupStatus("S0L启动失败：\n"..tostring(startupError),true)else if startupGui then startupGui:Destroy()end end

