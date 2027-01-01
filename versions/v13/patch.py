from pathlib import Path
p=Path(__file__).parent
s=(p/'baseline_v12.luau').read_text()
def replace(old,new,count=1):
 global s
 if s.count(old)!=count:raise ValueError((old[:80],s.count(old)))
 s=s.replace(old,new)
replace('S0L v12 ·','S0L v13 ·')
replace('    feedTargetIndex = 0,','    feedTargetIndex = 0,\n    feedQuantity = 1,\n    feedPending = nil,')
replace('''    state.actionCount += 1
    local results''','''    state.actionCount += 1
    if remote==feedRF and state.feedPending then state.feedPending.startedAt=os.clock()end
    local results''')
replace('local returnToBreed=not fromFish and Breed and Breed.state.breedOn==true', 'local returnToBreed=not fromFish and Breed and(Breed.state.breedOn==true or Breed.state.feedRunning==true or Breed.state.feedPending~=nil)')
a=s.index('local function runFeedSelected()');b=s.index('----------------------------------------------------------------\n-- 按钮事件',a)
s=s[:a]+(p/'feed_run.luau').read_text()+'\n\n'+s[b:]
replace('local function selectFeedItem(item)\n','local function selectFeedItem(item)\n    if state.feedRunning then setFeedStatus("先停止本轮，再更换物品");return end\n')
# setFeedStatus is declared later, so this earlier UI callback uses its label directly.
replace('if state.feedRunning then setFeedStatus("先停止本轮，再更换物品");return end','if state.feedRunning then feedStatus.Text="喂食: 先停止本轮，再更换物品";return end')
replace('local runFeedBtn = makeBtn(feedPage, "执行喂养", UDim2.new(0, 0, 0, 182)', '''local quantityLabel=makeLabel(feedPage,"每只数量:",UDim2.fromOffset(0,182),UDim2.fromOffset(84,32))
local feedQuantityBox=amountBox:Clone();feedQuantityBox.Name="FeedQuantity";feedQuantityBox.Text="1"
feedQuantityBox.Position=UDim2.fromOffset(90,182);feedQuantityBox.Size=UDim2.new(1,-90,0,32);feedQuantityBox.Parent=feedPage
local runFeedBtn = makeBtn(feedPage, "执行喂养", UDim2.new(0, 0, 0, 226)''')
replace('local stopFeedBtn = makeBtn(feedPage, "停止", UDim2.new(0.5, 2, 0, 182)', 'local stopFeedBtn = makeBtn(feedPage, "停止", UDim2.new(0.5, 2, 0, 226)')
replace('''track(feedTargetBtn.Activated:Connect(function()
    if isStopped() then return end''','''track(feedTargetBtn.Activated:Connect(function()
    if isStopped() then return end
    if state.feedRunning then feedStatus.Text="喂食: 先停止本轮，再更换目标";return end''')
replace('''local data={version=12,phase=Wild.state.phase''','''local data={version=13,phase=Wild.state.phase''')
replace('''eggDelete=Breed.state.sellOn==true,eggInterval=Breed.state.sellInterval,''','''eggDelete=Breed.state.sellOn==true,eggInterval=Breed.state.sellInterval,
  feedBusy=Breed.state.feedRunning==true,feedPending=Breed.state.feedPending~=nil,''')
(p/'IncubationHub_v13.client.luau').write_text(s)
