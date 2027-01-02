# FieldHub v15

## AFK 自动后端

触屏且无键盘的设备优先尝试VirtualUser，桌面优先VirtualInput F13；按接口实际调用结果回退到其他可用方案，包括VirtualInputManager。成功后缓存后端。监听LocalPlayer.Idled，同时保留600至720秒定时补充；捕捉、鼠标发送和未结束请求期间等待，持续钓鱼在结算边界补做AFK。输入始终配对释放，不使用左键触发装备或捕捉。

如果Idled数值在发送后仍持续增长，暂时排除该后端并尝试其他接口；这是效果观察启发式，不是防掉线保证。全部不可用时保留AFK开关并限频重试，状态说明当前后端或不可用原因。关后再开AFK可请求一次检测。VirtualUser本身不能作为所有设备通用保证；安卓后台挂起、系统杀进程和断网不由Lua脚本解决。

## 捕捉意图与工作器分离

自动捕捉总开关保持开启；接口暂不可用、角色变化、回位失败、单次任务错误只暂停工作器，不自动关闭意图。可恢复条件满足时每5秒检查重启。请求仍在途、Hold或结果待核对时保留证据，不自动清除、不重发，也不冒充仍在捕捉。

暂停时仍可接收新的播报，队列保持原有上限。F8、停止全部、手动关捕捉、关闭或手动传送仍按用户操作停止。严重移动/请求异常可能停止繁殖、钓鱼等业务，防止在错误位置发请求；捕捉意图保留。当前状态区分总开关和工作器等待原因，不恢复历史日志。

## SPAWN 附加监听

随自动捕捉启用，沿用Divine、Godly、Secret、Exclusive品质选择。只读取Workspace.WildPets直接子项，明确Zone=SPAWN/Spawn或Spawn Island才视为出生岛。新增对象即时检查，每2秒最多2000条补扫以接收晚同步属性；没有每个宠物一条的常驻属性连接，也不扫描整个Workspace。

必须有真实UUID、名称、品质和可用位置；位置未同步时等待补扫，不先消耗捕捉次数。生成内部带TargetId的任务接入原队列，不伪造RareSpawned。目标选择按UUID匹配，避免同名同品质歧义；与播报、队列、当前目标及成功记录去重。失败达到本轮上限的同一记录不靠补扫无限重新入队；新UUID或用户重新开启捕捉可以重新检测。清理和根目录替换会释放旧监听。

SPAWN数据未复制到客户端、区域字段不明确时无法保证发现；不会把未知区域当作出生岛，也没有猜新的岛屿坐标。其他岛屿播报监听保留。

## 保留与验证

Fill默认0.97、Hold0.15秒、最多10次，第5次明确捕捉失败后同一任务双投CrystalPear，均保留。鸡蛋删除、品质出售、喂食数量及原回位逻辑保留。动态围栏地板范围判断仍未实现，不能据本次更新宣称已有地理围栏。

python patch.py从baseline_v14及afk_auto.luau、spawn_watch.luau构建。npm install后npm test；也可设置LUAU_WEB_MODULE指向已安装luau-web/src/index.js。

137项编译与模拟检查通过：108项完整编译/整合模拟、12项原鸡蛋事务/锁、17项喂食与采点。包括移动端/桌面后端回退、重复按键释放、Idled反馈、钓鱼结算AFK、捕捉意图恢复、未知请求不重放、SPAWN无播报捕捉、延迟位置、过滤、UUID去重及资源清理。未连接Roblox/Delta实机，不是长期挂机验收。

主loader不变；versions/v14保留旧版。

API参考：https://create.roblox.com/docs/reference/engine/classes/Player#Idled 与 https://create.roblox.com/docs/reference/engine/classes/VirtualUser 。
