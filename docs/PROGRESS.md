# 开发进度（PROGRESS）

## 第一卷离线实机验收工具（尚未完成实机通关）

测试以单独的 VillageWalk 新档启动。每章通过游戏共用的临时文件、刷新和重命名流程写入编号快照，再交给新实例及当前实例分别读回，检查地图位置、目标、元石、蛊袋、修为和章节。报告目录必须不存在。渲染模式额外检查开场和动作帧变化。截图检查只能发现大范围空白或画面停滞，仍需目检演出和遮挡。

### Windows Sandbox

在已导入资源的 Godot 4.8 项目根目录，使用本机已有的 Godot 可执行文件。以下路径为示例。

```powershell
python tests/prepare_offline_qa.py "C:\Godot\Godot_v4.8-stable_win64.exe"
```

打开输出的 volume.wsb。此配置关闭沙箱网络与剪贴板，只读映射项目副本与引擎，只有新建的 reports 目录可回写。测试不启动编辑器或 GUT 插件，不使用玩家存档。沙箱内如检测到活动网卡，脚本在启动 Godot 前停止。等待 reports/exitcode.txt 出现，再在主机上校验报告。

```powershell
python tests/verify_offline_qa.py "C:\path\to\reports"
```

完整报告需要引擎正常退出、无错误、顺序通过 1–199 章、199 个 JSON 存档、398 张截图以及方白同行标记。若检查失败，先查看 engine.log 中最后的 ROUTE、PASS、FAIL 和错误栈。测试日志和画面只保留在本地。

本次已检查配置生成、报告校验器的正反例、进度模型、地图连通性并复跑现有离线动作模拟。当前主机无法建立断网子容器且未安装 Windows Sandbox，尚未运行此版 Godot 验收。未确认先前外部请求的具体来源。

## 卷一新档逐章路线

- 第 7–23、60–97 章添加 55 个场景脚本，共用卷内操作和美术，按章安排地标、动作及部分专属演出。开窍后走第 7 章，学堂补贴后进入第 24 章，旧事结束接第 60 章，分家后进入第 98 章。原任务链的存档仍从旧入口读取，不强行改写老玩家的进度。
- 第 5 章结束写入第 6 章检查点。第 79 章打开石林，第 80 章由甬道进入石林，完成后经回程石坡返寨。方正先入二转，方源在第 92 章晋升。新线用章节结算同步任务、体魄、年考、分家、修为与补贴。
- tests/volume_walkthrough.gd 从空档实例开始，不设置年考、猎猪或分家进度。按章操作并将内存存档经 JSON 回读，预期 199 个检查点，最后在寨门验证同行状态。此版本尚未执行 Godot 实机测试。
- tests/check_volume_continuity.py 检查 199 个脚本入口、进度模型及三片区域的格点连通性。新增 55 章的移动及交互逻辑另以 Python 近似模拟，每章 4 种步长。上述检查不覆盖引擎脚本加载、渲染、实际存档或完整通关。

## 卷一尾声 196–199

- 依据上传版第 922–941 页，独立编排逆流重生、抛出一代与限时夺蛊、血泉洗窍与冰锋追赶、阴蛊救人及两路离山。第 199 章结束后进度为 200，仍从寨门进入五域图。新档首次领补贴自动接学堂旧事，可从纪事退出。
- 游戏在整章结算后保存。尾声的三蛊归属、资质、剧情境界和同行关系由已完成章号推导，在纪事展示。第 198 章剧情回落一转，探索的修为、蛊袋及装备保持原样。旧存档缺少 finale 时按章号恢复。场景中途退出从本章开头重试。
- tests/check_volume_continuity.py 核对 199 条记录、138 个卷内入口和 JSON 章号模型。尾声按四种步长、正常和受阻两种路线共模拟 32 组。模型不能验证 Godot 存档加载、画面或碰撞。
- tests/volume_walkthrough.gd 加入每章回读、旧档与矛盾状态检查，覆盖第 24–59、98–199 章两个测试起点，尚未在引擎运行。前 6 章另有 opening_playthrough.gd。第 7–23、60–97 章走原任务链。整卷新档连续通关仍待实机验证。

## 青茅山主线 98–195（离线检查，待引擎验收）

- 98 个原地图节点各自加载一个章节脚本。共 315 步，使用 15 种操作及共用绘制、人物、输入和结算代码。27 章覆盖 spectacle 加入专属或分段演出，其他章节由动作和布景组合呈现。沿用村寨资源，没有逐章重绘。
- 按上传版章节页、章首章尾及现有摘要编排，部分转折回查正文。第 186 章修正为水幕天华，区别于第 194 章血幕。时限、站位与交互顺序有游戏化调整。
- 到主线地标按 E，Esc 返回原地重试。最后一步结束后调用原卷内结算，继续沿用第 115、152 章突破及 10 个授蛊字段。第 196–199 章沿用原路径。
- python tests/check_volume_stages.py 核对入口、布局、动作、任务提示。另在本地将状态逻辑近似转成 Python，16、33、40、50 毫秒步长共 392 组完成；未模拟引擎输入、镜头、存档、奖励和地图间寻路。tests/volume_walkthrough.gd 已扩展，尚未运行。旧版节点 PASS 不代表本次场景实机通过。

## 学堂旧事 36–59（离线逻辑检查）

- 按上传版第 151 页起的章节调整旧事地标。第 36–38 章送盒、漠府与人祖寓言，第 39–47 章从驮蟾入寨到雨中送行，第 48–54 章从主动下场到漠北任班头，第 55–59 章从对质到夜路复盘。第 46 章用双月刃取代原第 47 章通用拳战。第 57 章呈现验谎，威压原因在第 59 章回看。
- 这些场景采用共用人物及道具图集，操作时限、站位和交互步骤是改编。回忆不发放永久资源。第 59 章完成后 recall 归零，保留分家后的主线章节。
- 本地 Python 近似模拟 24 个脚本的移动与结算，16、33、40、50 毫秒四种步长均通过，含延迟入场和验谎中断。未执行 Godot 解析、渲染、实机输入和存档测试。volume_walkthrough.gd 已更新预期，仍待引擎运行。
- 原共用节点尚有第 98–195 章 98 处未改。

## 学堂旧事 29–35

- 对照原书第 125–150 页调整任务和场景。第 29 章凝练酒雾，第 30 章依次反击，第 31–32 章从客栈盘问到误认引路，第 33–35 章从宿舍静修到寒晨出拳和月刃追击。位置、时限和动作次数为玩法设计，旧事不影响当前修为。
- 逐章移除第 30、34、35 章旧遭遇，volume_walkthrough.gd 中剩余通用遭遇为 21 场。七章移动和状态逻辑在本地 Python 近似模拟中完成，包括跟丢后接应和追击重置。尚待 Godot 验证渲染、输入、存读档和场景衔接。
- 本批之后仍有 122 个原共用节点待改造（36–59、98–195）。

## 2026-12-31 学堂旧事 24–28（待引擎复测）

- 学堂旧事在原地标按 E 开始独立场景，Esc 退出重试。诱拳还击、两处停步观察、等家老退场、分路拦截、反向绕背取代原到点结算及第 28 章通用遭遇。动作按已有章节摘要设计，未逐页核对原文。
- volume_walkthrough.gd 新增退出、重新进入、移动和通关检查。未执行新版引擎测试，旧 PASS 不适用于这五场。
- python tests/volume_data_check.py 离线检查 7–23、60–97、196–199 的条目、页序、坐标范围、事件引用。不能证明实际可达或可通关。

## 2026-12-31 青茅山分段验收

- Godot 4.8 下 opening_playthrough.gd 跑通第 1–6 章，验证寻路进入家主阁和灵泉、章节状态序列化还原、重演退出及开窍结算。修正第五章水道接缝。
- volume_walkthrough.gd 分段设置学堂旧事和分家后进度。第 24–59、98–195 章共 134 个地图节点有 PASS 日志，覆盖行走、交互及关联遭遇。测试在总计输出前中断，第 196–199 章未确认。
- 第 7–23、60–97 章未在本轮覆盖。以上为引擎自动操作，未验证全卷连续通关或逐章独立演出。

## 2026-12-30 开篇至开窍大典

- 新档从第 1 章开始。第一章穿过三段截击后催动春秋蝉，第二章调查竹窗和铜镜，第三章在院内给方正让路。第 4 章在家主阁点名下阶，第 5、6 章到灵泉后通过希望光点，登岸观看方正走出四十三步。
- WASD 或点击地面移动，E 或底栏交互，Esc 跳过。B 选第 1 至 6 页可重演，不发奖。旧存档没有 opening_chapter 时跳过序章。
- 开篇场景走查入口 `godot --path . --script res://tests/opening_playthrough.gd`。使用临时实例，不写玩家存档。图形模式截图写入 user://opening_1.png 至 opening_6.png。
- 当前只完成接口和路线静态检查。第 1 至 6 章均未在引擎中验证。第 7 至 199 章沿用既有实现。

## 2026-12-30 青茅山纪事与离山路线

- 领取补贴后按 B 浏览第 1 至 199 章纪事。左右翻一章，上下翻十章。在寨外或寨内地表且无狩猎任务时可重走第 24 至 59 章，重走不会覆盖主线进度。点击地名寻路，按 E 处理事件。
- 分家申请完成后从蛊室开始第 98 章。既有存档按原节点续接。后半卷 102 个地点事件含 20 个走位遭遇。避开圆形、条形预警，双圈留在中间。破绽时按 J 或空格。第 199 章结算后在南门按 E 开五域地图。
- 核对章节页码、地点连通性和蛊虫数据引用。新增 GUT 用例待引擎运行。纪事不是逐场演出，早期未重做的桥段仍依赖既有流程和纪事。

## 2026-12-30 分家受阻、江鹤处冲关与小兽潮

冻土交差后由舅父家到家主阁，再经客栈下山到江鹤处。按 E 冲晶膜、接续元石。二转后回南门，经猎营到兽径，等队伍困住猪王，按 E 压牙、收力、藏身，再回阁前申请分家。此处尚未得到家产。

## 2026-12-30 年末决战与角三小组

旧档观擂后重返演武场，E 或 F 登擂。侧移避开月刃，方正催动玉皮后近身按 J 命中两次。退场、落败和中途读档重新登擂。胜后去学堂选角三，再经南门、猎营、兽径、猎营回阁前领一块元石。

## 2026-12-30 年末验窍与观擂

石林腹地调查后出洞，按任务卡依次前往南寨门、宿舍、学堂和演武场。宿舍按 E 使用已有静修和温养，验窍报出实际境界。当前到方正对漠尘唱名，尚未实现正式擂台对战。

## 2026-12-30 花酒遗藏与地下石林

- 年中考核两条结局都能接到白豕圆满。跟随任务卡回宿舍增力，进入红泥秘洞推石，在第二朵地藏花取玉皮蛊。按 H 炼化，过灰石门。
- 空格发月刃引猴，避开红圈，落地后按 J 反击。F 催动玉皮护身。石身碎裂后按 E 拾玉眼，可用于喂蛊。探到腹地后可原路回寨。
- 已接入存档、地图和战斗提示。石猴王、年末考核尚未接入。

## 2026-12-30 白豕映体、借势掀猪与年中考核

- 结束首猎、取肉喂蛊后，点左上任务卡回学堂宿舍。按 E 炼化未收服的白豕蛊，再按 E 映照筋骨。当天练过会先显示歇宿的口粮消耗。两次增力后去学堂听考规，已练过的旧档沿用身体积累。
- 考核中在野猪兽径按 J 引猪，向侧面离开预警线。扑空后贴近按 J 掀翻，或用月刃和小光蛊远攻。击倒后寻路到猎物落点按 E 割牙。原先的取肉任务仍在首猎完成。
- 红圈树屋触发两条返程路线。任务卡引向溪边藏袋，下方按钮引向猪王泥潭。寻路时可以反悔，按 E 取袋或直接绕行后锁定选择。山坡考棚按有效牙数结算，夺魁后还可去家主阁领奖。四处场景画件与任务阶段同步。
- 测试副本用 Windows Godot 4.8、GUT 9.7.1 跑过 tests/core 的 40 组 246 项、21414 次断言。最后重命名草人考核的局部变量后，重跑村落、战斗和年中考核 31 项、647 次断言。测试副本使用分支的村落脚本、素材和相关数据，保留本地部分旧外景资源，未重验五域全部场景。
- 在 Intel Graphics OpenGL 兼容模式下，以 1280 × 720 的游戏视口从模拟首猎完成状态走至族长私赏，检查预警、抓取、任务卡、路线切换和计分等画面。自动驱动移动和交互，测试关闭正式存档。

## 2026-12-30 花酒遗藏与山下狩猎

- 改写古月山寨开窍、领蛊、借酒、草人考核到取白豕蛊的事件提示。取蛊后任务卡和舆图优先标出南寨门。猎营的兽皮图提示直线冲撞，巡守仍可自由前往。
- 在山脚兽径接入负伤野猪的蓄势、直线冲撞、撞中失势和扑空露颈。增加地面范围、倒计时、月刃光效、猎物落点和小光蛊合击。保留取肉只结算一次的规则。
- 先复现站定连按两刃直接过关，再验证横移、攻防窗口、合击扣费、撤退静修、重进预警、倒地位置和取肉。Godot 4.8 本地无窗口运行器执行 14 组 117 项主线测试，共 15443 次断言通过。另在 1280 × 720 OpenGL 兼容模式下用 Mesa llvmpipe 驱动村落实景，分段检查 11 帧。没有在 Windows 实体显卡或全仓 GUT 环境上跑过。本次只处理这一段主线，未扩展其他地图的敌人。

## 2026-12-30 五域外景寻路与调查提示

- 62 处外景共用墨绿金边任务卡。点击任务可寻路，靠近后再次点击可调查。小地图支持直接选点、吸附调查点与桥轴，预览当前线索的路线。出发后实景与小地图同步标出正在行走的路线，转向下一处时隐藏上一处的互动提示。
- 修正点击小地图穿透地面、误点河面清空原路线的问题。右键和手动行走仍可中断自动寻路。
- Godot 4.8 本地无窗口运行器通过 14 组 111 项主线测试，共 15378 次断言。另用 OpenGL 兼容模式和 Mesa llvmpipe 在 1120 × 630 下逐站进入，点击任务卡前往第一点，再点小地图前往第二、三点。62 站均达成三次调查，复拍入口、途中和第二点各一帧。脚本在内存中补足世界层前置进度，按步调用移动和调查，未在 Windows 实体显卡上手动通关。

## 2026-12-30 五域建筑、植被与桥面复绘

- 62 处外景每处增加两幅独立画件，分别表现建筑或地标，以及草木、冰岩等自然景物。27 处双桥场景的 54 个桥位分别用独立桥面，接入原有过河坐标。新增局部光色、枝叶与屋脊投影、碎石路缘、桥下阴影和气海浅蓝色气流。
- 用 Godot 4.8、OpenGL 兼容模式、Mesa llvmpipe 在 1120 × 630 下复拍。每站取入口、三个调查点、两幅新景观，另取 54 个桥头，共 426 帧。调整乱流海域灯塔、双极海峡双峰、白骨山入口和天露绿洲树丛等 10 处后重拍。画面检查采用固定机位，未逐站手动走完任务，也未在 Windows 实体显卡上验证。
- 本地无窗口测试运行器执行 14 组 109 项主线测试，覆盖新图集、基座、桥位唯一性、实际桥面节点和桥心通行。仍保留部分共用的远景、树石、调查物和道具。

## 2026-12-29 五域余下 58 处外景复绘

- 逐站补充 58 幅专属景观和 6 件配景。南疆 6 处、中洲 10 处、北原 9 处、西漠 10 处、东海 10 处，另含界壁、两天、地沟等 13 处世界层外景。月牙湖及黄龙江、碧龙江、赤龙江沿用上轮配置。
- 三叉山补三色峰顶，商家城与枫叶城分别补商铺和深院，天梯山衔接盘山石阶，北部冰原补冰川断面。秋刀原压低突起，万像沙漠补伏兽沙雕，针灸树林补白花人形树与远湖，白鹤海域收平浪纹，冰流海域增加弯曲冰流。修正沙丘、绿洲方形接缝，前景遮挡人物时同步淡出投影。
- Godot 4.8、OpenGL 兼容模式、Mesa llvmpipe，960 × 540。入口、三个调查点和新景观附近各取一帧，共 290 帧。通过本地无窗口运行器执行 14 组 108 项主线测试，新增专属景观编号、图集、基座、地貌、配景与水上画件避桥校验。
- 固定机位检查没有覆盖完整任务流程、全部缩放比例或 Windows 实体显卡。城镇与野外仍共用部分树石、远景和桥面。个别岩壁底边、相邻建筑的衔接仍有打磨空间。

## 2026-12-29 月牙湖与南疆三江

- 月牙湖内湾可行走，内外弧同时用于着色、倒影闪光、碰撞、路径规划与小地图。湖边加入灰白石柱、稀疏林木和草丛。
- 黄龙江增添破帆竹筏，碧龙江调整浅岸和绿波，赤龙江补上灯礁。三江分别设置水流、浪花、岸边冲刷和舟筏吃水位置。
- 增加月牙湖岸线、内湾寻路、存档恢复及其他绿洲水域的回归测试。四处外景各取入口、三个调查点和水边机位，用 Godot 4.8 的 OpenGL 兼容模式复拍。

## 2026-12-29 五域外景实机复查

- Godot 4.8、OpenGL Compatibility、Mesa llvmpipe，960 × 540。同一镜头对 62 站的入口、三个调查点分别定位取景，改前与改后各 248 帧。仅做画面检查，未逐站手动走完任务，也未在 Windows 独显环境验收。
- 四张新图集为每站提供独有主景。修正西漠半透明底、船只落地、入口断路及熔岩条纹，调整三叉山投影与光束、界壁纹理和山寨配景。
- 通过本地无窗口测试运行器执行 14 组 106 项主线测试。补测主景编号唯一、画件尺寸、基座索引及西漠透明度。局部植被与配景仍会复用，个别大画件根部可见接缝。

## 2026-12-29 五域手绘外景

- 为山寨以外的 49 处五域地标和 13 处世界层场景逐站配置主景、近景、远景、调查物、地表和光色。新增五张透明图集与一张地表图集，保留山寨原画。
- 外景沿用山寨手绘人物、步幅、靴底对齐、取景高度与缩放范围。清除环形排山，改用冰面、云石和岩石等过渡材质。
- 新增 test_region_art.gd，逐站检查素材范围、基座数量、镜头和站立、步行动画。无窗口环境下未逐图实机验收。

## 2026-12-29 运道夺蛊、阎帝与封天山

- 巡守仙蛊加入运势差与夺取率预览。新增阎帝，包含魂魄底蕴、护体、阎罗子围攻与鬼手联用。至尊仙体可将仙蛊送入小南疆封天山，在空窍页布阵、过日炼化。保留普通身体的封存流程。
- 新增 test_theft.gd，原巡守用例固定成功随机序列。Godot 4.8 无窗口兼容脚本运行 13 组主线测试共 104 项通过。未运行全仓 GUT，正式贴图及触屏布局未实机复核。
- 阎帝材料与自爱、爱意双核为简化替代。封天山整合于仙窍页，未另建步行地图。

## 2026-12-29 巡守副蛊与大盗鬼手封存

- 八转起巡守战加入可见副蛊及目标提示。大盗鬼手按时机夺取月光蛊或副蛊。仙蛊有脱困倒计时，可用第四栏封存。已持有仙蛊不再掉落。未封存的暂扣状态不写存档。
- 新增 test_patrol_gu.gd，覆盖巡守能力、连续夺蛊、脱困、仙蛊唯一性、封存后读档与炼化、主场景按钮和技能冷却。使用 Godot 4.8 无窗口兼容脚本，尚未实机检查触屏布局。巡守是简化配装，不含完整敌方仙窍。

## 2026-12-29 复合杀招与天道调和

- 杀招表追加万年剑瀑、万蛟、大盗鬼手、万剑鬼蛟。翠流珠按宇炼复合计算承载。养炼、斗法、界壁与传送共用道痕结算，战斗特效按镜头投影绘制。保存索引 31、32 仍分别对应翠流珠与天地游。
- 新增 test_compound.gd。覆盖身体互斥和招式内耗、传送、资源检查、持续攻击、巡守缴获、面板和主线施放。使用 Godot 4.8 无窗口兼容脚本执行主线测试，非完整 GUT 环境。正式素材和触屏表现待验。
- 目前为现有蛊库的简化搭配。大盗鬼手未实现对手完整仙蛊库存，万蛟以持续围攻与替身表示。

## 2026-12-29 主线道痕谱

- 40 个流派、363 种蛊与 33 个杀招接入同一份配置。调查、渡劫、锻体、攻击、持续效果、疗伤、界壁和传送均沿用村落主线。Tab 打开舆图，D 切换道痕谱，点选主修自动存档。
- 新增 test_dao_marks.gd，覆盖配置关联、首次调查、主修切换、成体、同道与异道、实际出招、持续效果、超载与旧档。无窗口测试使用部分替代贴图，正式素材与触屏布局仍需实机复核。
- 尚未区分复合杀招各辅蛊的内部损耗，阵、画、梦、幻、虚道尚无对应主招。旧档不推算既往道痕。

## 2026-12-29 高阶定仙游

- 在养炼详情页原位升炼定仙游。翠流珠、天地游追加在杀招列表末尾，沿用原索引和五域舆图 F 键传送。舆图显示实际杀招名称、仙元、心神与倒计时。
- 新增 test_high_travel.gd，覆盖升炼失败回滚、装备与口粮保留、存档校验、蛊虫饿死、剧情门槛、错阶拒绝、辅蛊中途断粮和舆图抵达。
- 七转定仙游沿用六转喂养周期。尚未独立还原完整道痕或洞天封禁。无窗口测试使用部分替代贴图，需实机检查正式素材。

## 2026-12-28 主线界壁反噬、定仙游与至尊仙体

- 五处界壁均接入已装配蛊虫和杀招。触发震荡、反噬、护身及离壁调息。凡人和至尊仙体豁免，五域合一后不再额外加时。
- 新增六转定仙游的购买、炼化、仙元喂养、三息中断及地标传送。至尊仙胎蛊移出切磋消耗逻辑，改为主线确认成体。两项入口均在五域舆图。
- test_border_arts.gd 覆盖资源不足、成功催动、震荡累积、反噬、恢复、按键和点击、取消传送、成体确认及旧档迁移。用 Godot 4.8 无窗口适配运行器执行相关断言。缺完整 GUT 和正式美术实机验收。
- 目前实现六转单蛊，未扩展七转升炼、翠流珠等高阶传送杀招。界壁外景的通行效果与战斗效果分开。

## 2026-12-28 天地行记

- 新增五处界壁、太古白天与黑天、南疆地沟、地脉深处、五域合一、混淆两天、蓝火天幕和幽天，合计 13 个外景、39 处调查。阶段改变后旧入口关闭，舆图、返乡阻力、外景行速、天色和存档随之更新。
- test_world_layers.gd 检查一至九转、双向通行、阶段切换、旧景关闭与主线往返。本次用 Godot 4.8 无窗口运行器执行相关测试，局部替代贴图。未执行完整 GUT 套件，正式素材下的光幕、地形与触屏仍待实机验收。
- 跨域普通路段通过舆图结算，界壁可单独进入勘察。未做无缝飞行、壁内斗法与仙窍反噬、定仙游或至尊仙体绕行。

## 2026-12-28 中洲、北原、西漠、东海步行探索

- 沿用主线的五域舆图、角色、镜头和存档，新增 40 处站点外景、120 处调查点和 40 组现场选择。四域各有后续地点提示、行记结算和一次性奖励。离场回到本域详图。
- 增加岛岸、绿洲水池、冰雪、沙纹、雾气和熔沟地貌，配合飘雪、流沙、鸟群、火星与水面波纹。复用村落贴图，未单独绘制每站建筑及室内场景。
- test_regional_trails.gd 覆盖四域主线往返、地标页码、阻挡与寻路、现场选择和存档。无窗口测试使用部分替代图，正式素材下的渲染与触屏体验仍待实机验证。

## 2026-12-28 南疆行记

- 青茅山之外的九站接入主线舆图，各有三处交互点。实装步行、点击寻路、缩放、遮挡淡出、过桥、任务接续、进度标记、位置存档与一次性奖励。
- 新增 test_south_trail.gd，覆盖主场景出发、遍历九站、返回青茅山、乱序调查、重复领取、存档恢复与异常落点。无窗口测试使用替代贴图，仍需用正式素材实机检查遮挡与触屏体验。
- 站间使用舆图旅行。其他四域暂未开放步行。

## 2026-12-28 五域地标与地理线索

- 五域各增五处地点，合计 50 个地标、103 条双向路段。详图展示本域十处，右栏两列选点，显示到访记录与 PDF 页码。总图达到 220% 后可点选所有新增地点。
- Godot 4.8 与 GUT 9.7.1 独立地图测试三项通过，3,229 个断言包含全部 2,500 组最短行程、旧档和缩放点击。测试使用替代底图，完整工程回归、实机图文遮挡和域外步行场景仍待完成。

## 2026-12-28 主线五域舆图

- 复用五域舆图原图，补南疆、中洲、北原、西漠、东海详图。Tab、山寨 HUD 和 M 舆图均有入口，支持指针缩放、拖动和点击选路。
- 25 个地标、40 条双向路段。村内用原 AStarGrid2D 寻路至南寨门，远行用 Dijkstra 逐站结算并保存。途中停步或重载只保留最后落脚点。地图内复用主线角色和存档。
- Godot 4.8 无界面测试覆盖最短路、存档、三种窗口尺寸下的缩放选点、出寨往返。六张地图走真实导入，部分旧村落贴图与特效使用测试替身。未完成完整 GUT 和桌面视觉回归，域外各站暂无可步行子场景。

## 2026-12-27 山寨重绘与山下猎径

- 六张 1254×1254 图集替换主角与头像、四类建筑、四类山林景物和地表，新增猎户、营帐、灌木与野猪。其余建筑、杂物与村民沿用原图。V / F7 模型增加膝肘关节、出刃伸掌和跨步屈膝。
- 南门外增加猎户家、猎营和兽径。领取白豕蛊后可在南门接取一次性猎猪任务，猎物退避、真元消耗与喂食均可保存。旧档没有 hunt 时从未接取开始。
- Godot 4.8 无界面导入六张真实图集并跑通场景、存档、战斗和养炼检查。场景用临时纹理代替其余旧图集和月刃特效。未在完整工程执行 GUT，尚需检查桌面实机遮挡、帧率及新旧画风过渡。

## 2026-12-27 古月山寨近景与花酒遗藏

- 村落新增 V / F7 立体近景、F11 全屏、角色动作、地形水纹和舆图路径。桌面请求 1920×1080，沿用 1280×720 逻辑布局，开启 2× MSAA 和村落四张贴图的多级采样。
- 通过考核并领取补贴后，重返竹林、探查石缝、掘土和取蛊。白豕蛊进入原养炼系统。旧档补零，新档记录揭花进度。
- Godot 4.8 无界面独立测试覆盖探索、战斗、养炼、存档及场景交互。测试场景以临时纹理代替 PNG，尚需完整工程的 GUT、真机画面和性能验收。原贴图像素尺寸未变。

## 2026-12-27 元海温养与晶膜冲关

- 内视元海可直接精炼、温养、静修、冲击和续冲。探索精炼支持同转酒虫，静修会在午夜重新检查天元宝莲的供养状态。
- 新增七项 GUT 用例并更新九转晋升路径。云端使用 Godot 4.8 无界面模式独立运行 56 项测试（3287 个断言），另跑 1187 项蛊虫、合炼和杀招检查。未运行全库 GUT 和图形渲染验证。

## 2026-12-27 空窍内视与悬浮蛊虫

- 山寨 H 默认进入元海。以宿主实际库存分组展示蛊虫，点选后沿用养炼、喂养和装配。海面按真元占比变化，提纯余量以金色显示，未开窍隐藏库存。
- 酒虫和月光蛊按图谱绘制轮廓，其余采用柔边图版或字印。部分图版仍可能带底色。仅展示层变化，不改变存档结构或结算。
- Godot 4.8 在 1280×720 实测青铜、赤铁与详情页。新增库存分页及未开窍测试，GUT 190 项通过。

## 2026-12-27 山寨美术校对

- 调整主角显示比例、背光和前景淡化，减弱路面和草地对比，为木栅加上木纹、苔色和横梁。地形碰撞与行走逻辑未改动。
- 养炼详情增加分区和材料间距，长标签自适应。缺图用题名印，非主动蛊禁用装配按钮。独立插画仍待补齐。
- Godot 4.8 兼容渲染 1280×720 复拍家主阁、演武场、凡道万我和力气仙蛊。GUT 189 项通过，未实测其他分辨率。

## 2026-12-27 跨章食性索引与主线联用

- [跨章节核对 247 项](GU_FEEDING_CHAPTERS.md)，245 项命中检索候选，未新增可确认的个体食物或固定喂养周期。
- 362 项库存、60 条炼方路线、31 项杀招或联用。加入气囊分装、全力以赴升炼、凡道万我、力道大手印、蒙尘与暗投，修正飞骨盾、人皮蛊、寸光阴。
- Godot 4.8 无界面 GUT 共 32 脚本、189 项通过，14089 断言。

## 2026-12-27 蛊粮反查、淬体与万我

- [247 项反查](GU_FEEDING_RECHECK.md)未新增确定食谱或固定周期。另补净魂、力气两只仙蛊食物及小吃仙蛊替代喂养。
- 主线库存扩至 358 项，炼方路线 56 条，杀招或联用 27 项。加入身体承载、冰肌玉骨、借力条件和群力收束虚影。
- Godot 无界面 GUT 全量测试 32 个脚本、185 项通过。

## 2026-12-27 跨段饲料复核与山寨联用

- [固定样本 249 项](GU_CONTEXT_REVIEW.md)未增加可证实的专属食谱和固定喂养周期。胆识蛊与言而无信蛊转为特殊存续，其余 247 项仍使用代粮。另补浪迹天涯食性。
- 库存 342 项，炼方 48 条，杀招或联用 23 项。新增春星雨跨日催叶、冰刃风暴改良、目击换位、抽封与铁索联动、大肚蛙存取元石。转数提示只供参考。
- Godot 4.8、GUT 9.7.1 在本地项目副本运行 32 个脚本，178 项测试、13681 次断言通过。未手动检查屏幕显示。

## 2026-12-27 复查 251 项与主线战斗

- [逐项结果](GU_ALIAS_REVIEW.md)新增战骨车轮食性证据，阴阳转生蛊另按近名映射，249 项仍待核。未找到新增的固定喂养天数。
- 321 项库存、37 条炼方、20 项杀招。补战轮修复、狼烟疗狼、星河冲刷、炎瞳定向点燃和江山如故。金杯银盏与推杯换盏补主材，传送物品仍未实现。
- Windows 本地项目副本用 Godot 4.8 与 GUT 9.7.1 运行 32 个测试脚本，171 项通过，共 13375 次断言。未改项目引擎设置，未手动验证画面。

## 2026-12-27 食料复核与主线养炼

- [261 项复核](GU_FEEDING_AUDIT.md)中补 10 项食料依据，251 项待核。另修白玉蛊二十日八两。新增 17 项库存，累计 308 项。效果有页码仍属改编，未核项保留代粮。
- 33 条炼方含四味酒虫逆炼分支（1007、1012 页）、爱生离（331 页）、木魅两级（576 页）。17 项杀招含金虹一击（2579 页）、火海双蛟杀（1533–1534 页）、滚刀肉（1460 页）。
- 山寨探索加入固定通道、宝莲产出、强取中断、木魅增幅与回溯架势。定量伤害、控制时长、缺失辅料折价均为游戏值。
- Godot 4.8 无头临时测试运行器执行 17 个逻辑测试，2145 次断言及另 983 项遍历检查通过。养炼界面通过脚本检查。未跑完整 GUT 与实机画面，未改项目引擎设置。

## 2026-12-27 蛊虫独立效果与养炼

- 291 项库存，276 套行为组合，5 种光系专用逻辑、4 种酒虫、5 种舍利及白虫茧。共 17 条炼方路线和 14 项杀招。
- 增加月影分阶压制、血滴子分裂、豕力成长、封存、储石、石窍和二转升三转消耗品。增加守卫、投射、反击、持续伤害和助战等战斗状态。
- 尚有 261 项食料待核。图名命中不代表能力已确认。地形复原、时光、运道、召唤和高阶能力仍按单场战斗抽象。未做完整游戏画面回归。

## 2026-12-27 山寨养炼与巡守

- 客栈闭关后 H 管理养炼，考核后从地图南门巡守按 E 迎敌。可使用同一套蛊栏、杀招和元海，胜场可用于境界突破。
- 测试覆盖南门交战、真元开支、库存消耗、跨日喂养、药效间隔、寿蛊与封锁真元。后续逐条核实图鉴中共用规则的蛊。

## 2026-12-26 养炼与杀招接入山寨演武

- 新增 H 管理界面和切磋技能栏，覆盖 276 幅图、274 个图鉴品种与 8 种补充蛊。提供 11 份蛊方、11 个组合及一至九转演武进度。详细推演范围见 DECISIONS。
- Godot 4.8 stable 隔离副本，GUT 32 个脚本、156 项测试、12413 条断言通过。实机以鼠标点入蛊方原料，收取并炼化小光蛊，装配月下连斩，进入同窗切磋按 4，确认目标架势和心神均变化。
- 未在 4.7.2、移动端或导出包复测。后续需逐项核准高转蛊、食物和招式，扩展独立表现与渡劫玩法。

## 2026-12-26 演武场 · 三刃考核与同窗切磋

- 在古月山寨实景中增加十米考核、草人自愈、双层青铜元海、静修、元石和酒虫操作。切磋支持敌我移步、直线月刃、近战打断及越界退场。存档版本 2 兼容版本 1。
- Godot 4.8 stable 隔离副本，GUT 31 个脚本、148 项测试、10735 条断言通过。实机验证首刃打空、两次命中颈部、获得十块元石、酒虫凝练、同窗受击、图鉴暂停与退场。见 README 的两张实机截图。
- 只覆盖古月山寨的一转阶段。尚未做同期五人排名、完整伤势、其余蛊虫对战、各转杀招与后续境界。4.7.2、触屏真机和导出包尚待复测。

## 2026-12-26 古月山寨 · 蛊虫图鉴

- 新增 12 张参考图的 275 格原画与 1 项六转补录。按 G 打开，支持分页、题名检索、同名对照、单图放大。酒虫、月光蛊、草人蛊、希望蛊、春秋蝉、留影存声蛊接入山寨地点引导。
- Godot 4.8 stable 隔离副本全量 GUT 通过 30 个脚本、141 项测试、10660 条断言。同步四模式主线后，图鉴按钮位于三个模式入口下方。另以图形窗口实测 G、点击入口、翻页、七转图放大、Esc、检索双条目、客栈寻路和 M 舆图。
- 其余图格只供浏览。图题和卷次未逐项校订，六转整卷待补。锁定版本 4.7.2、触屏设备及导出包尚待复测。

## 2026-12-26 全分支合入 `main` 与四大玩法统一互通

- **远端全分支收束**：以 `git fetch origin` 为准拉齐远端全部 7 个分支，将 `feat/guyue-village-25d`（含 `feat/survivors-pivot`、`feat/render3d-character-walk`、`feat/qingmao-rebirth`）、`feat/quest-route-guide` 与 `feat/render-3d-25d` 全部完整并入 `main`（无特性丢失、`data/quests.json` 保留 `古月山寨` / `白豕蛊` 口径与全部路线指引字段、`lobby_3d` 同时保留 7 项视觉精修与 `SurvivorHeroMotion` 高清守蛊人位移步态/`portrait_fangyuan.png`/`hero_fangyuan_walk_0..3.png`）。
- **四大玩法双向互通**：默认主场景保持 `res://scenes/village/guyue.tscn`，并打通全部入口间的双向切换：
  - [village_hud.gd](../scenes/village/village_hud.gd) / [guyue.gd](../scenes/village/guyue.gd)：右上角舆图框下方与展开舆图底栏均新增「重生剧情 / 试炼·图鉴 / 南疆地图」快捷切换按钮（文案配置在 [guyue.json](../data/guyue.json)），切场前自动保存进度。
  - [qingmao.gd](../scenes/qingmao/qingmao.gd) / [qingmao.json](../data/qingmao.json)：Esc 菜单补充「古月山寨 · 2.5D自由探索」「试炼营地 · 78蛊图鉴」「南疆大地图模拟（含任务寻路）」互通按钮并自动存档。
  - [lobby_info_modals.gd](../scenes/lobby/lobby_info_modals.gd) / [lobby_3d.gd](../scenes/render3d/lobby_3d.gd) / [survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)：右上返回按钮回到默认入口古月山寨，道心石碑设置弹窗支持一键互切 `2.5D 透视 / 2D 俯视`、古月山寨、青茅山重生篇与南疆大地图模拟。
  - [title_overlay.gd](../ui/panels/title_overlay.gd) / [main.gd](../ui/main.gd)：标题页新增古月山寨与青茅山重生篇直达按钮，并按 `render_mode` 偏好进入 2.5D/2D 试炼营地。
- **锁定引擎 4.7.2 全量验证**：
  - 新增跨分支集成测试 [test_mode_hub_integration.gd](../tests/ui/test_mode_hub_integration.gd)（5/5 通过）。
  - 在锁定引擎 **Godot 4.7.2-stable** + **GUT v9.7.1** 下运行全量测试：**29 个脚本、137/137 项测试、9793 条断言全部通过，0 失败、0 警告、0 孤儿节点**（23.17s）。
  - 压测复测：2D 压测（128 敌 + 64 投射物 × 15 帧）耗时 `60.22 ms`；3D 压测（128 敌 + 64 投射物 × 12 帧）耗时 `115.49 ms`（均 `9.62 ms/帧`）。
  - 全部 6 个核心入口场景（默认 `guyue.tscn`、`qingmao.tscn`、`lobby_3d.tscn`、`battle_3d.tscn`、`survivor_lobby.tscn`、`ui/main.tscn`）无头冒烟检查均 exit 0 通过。

## 2026-12-26 古月山寨 · 2.5D 自由探索

- F5 启动 [古月山寨](../scenes/village/guyue.tscn)。新增跟随摄像机、四方向步行、建筑遮挡淡出、碰撞、舆图与自动寻路。地面和溶洞共 16 个地标，可自由走访。
- 开窍、取蛊、购酒、寻虫、炼蛊、草人练习通过地点交互串联。主角位置、已发现地点与任务单独保存。旧版剧情与战斗保留为独立场景。
- Godot 4.8 stable、GUT 9.7.1 运行 27 个脚本，125 项测试、9614 条断言通过。另验证键盘移动、M 打开舆图、点选家主阁、E 入洞及场景重载。测试均在隔离副本完成，项目锁定版本 4.7.2 和触屏真机尚待复测。
- 限制包括住宅和商铺以门外交互为主、角色与建筑为平面立绘、未开放寨外其他山寨及完整后续剧情。

## 2026-12-26 青茅山卷 · 可玩开篇

- 默认主场景改为 [青茅山卷](../scenes/qingmao/qingmao.tscn)。覆盖重生、开窍、争产、寻酒虫、花酒遗藏、春秋蝉苏醒、炼蛊头名和月刃考核。保留原有战斗与旧档。
- 以原作开篇为依据改写。分家、捕虫时机等有六个可撤回的岔路。考核后有单独的四夜养蛊与酒虫凝练挑战。
- 在 Windows 的 Godot 4.8 stable 中运行 GUT，全量 26 个脚本，120 项测试、9478 条断言通过。验证 1280×720 实机画面，另以独立用户目录验证重进秘洞恢复 17 块元石。未变更项目引擎设置，4.7.2 仍待复测。
- 当前采用场景插画和选项推进，未包含自由行走的山寨及月刃考核之后的连续主线。

## 原有模式进度

- **全部 MVP 阶段（阶段 1–10）已完成！**
- 后续可根据平衡模拟报告与手动走查反馈，通过调整 `data/balance.json` 与 `data/*.json` 迭代体验，或替换占位美术。

---

## 已完成内容

### 设计文档与规则（2026-12-23）
- 保存 [AGENTS.md](../AGENTS.md) 并锁定引擎版本为 `4.7.2-stable`。
- 定稿 [GDD.md](GDD.md)（5 项核心问题已拍板）与 [DECISIONS.md](DECISIONS.md)。

### 阶段 1–6（2026-12-23）
- **阶段 1**：Godot 4.7.2 + GUT v9.7.1 项目骨架、`RngService`、四个 `autoload/`、空主界面。
- **阶段 2**：[data_schema.md](data_schema.md)、11 个类型化定义类、`core/data/` 全量校验加载与跨表校验器、10 个 MVP JSON 文件、`DataDB` 与启动错误面板。
- **阶段 3**：`core/sim/`（`GameCalendar`、`SimContext`、`GuInstance`、`GuMaster`、`GuLifecycleService`、`CultivationService`、`DayRunner`）与信号桥接。
- **阶段 4**：`core/modifiers/`（`Modifier`、`StatBlock`、`BuffInstance`、`BuffManager`、`DaoMarkCalculator`）并迁移 `meridian_shock` 减益。
- **阶段 5**：`core/combat/`（`ComboMatcher`、`CombatantState`、`EffectRegistry`、`CombatAI`、`CombatSession`）与结构化确定性日志。
- **阶段 6**：[recipe_service.gd](../core/sim/recipe_service.gd)（已知炼方限制、成功率、部分返还/全毁与自由推演领悟）。

### 阶段 7：NPC 与世界模拟（2026-12-23）
- `core/ai/`：[npc_state.gd](../core/ai/npc_state.gd)、[npc_utility_ai.gd](../core/ai/npc_utility_ai.gd)（效用评分与背叛阈值）、[offscreen_combat.gd](../core/ai/offscreen_combat.gd)（战力平方胜率公式）、[world_ai_system.gd](../core/ai/world_ai_system.gd)。
- `core/sim/`：[world_state.gd](../core/sim/world_state.gd)、[event_service.gd](../core/sim/event_service.gd)、[world_actions.gd](../core/sim/world_actions.gd)。
- 测试：[test_world_and_ai.gd](../tests/core/ai/test_world_and_ai.gd)（3/3 通过，含 60 天同种子确定性验证）。

### 阶段 8：存档与轮回（2026-12-23）
- `core/save/`：[meta_progress.gd](../core/save/meta_progress.gd)、[save_manager.gd](../core/save/save_manager.gd)（`save_version=2`、run/meta 分离、`v1->v2` 迁移、损坏文件防护）、[rebirth_service.gd](../core/save/rebirth_service.gd)（只保留情报、同种子重开）。
- 测试：[test_save_and_rebirth.gd](../tests/core/save/test_save_and_rebirth.gd)（3/3 通过，含读档继续模拟 25 天确定性校验）。

### 阶段 9：占位可玩界面（2026-12-23）
- `ui/`：[ui_texts.gd](../ui/ui_texts.gd)、[node_map_view.gd](../ui/widgets/node_map_view.gd)、[title_overlay.gd](../ui/panels/title_overlay.gd)、[aperture_panel.gd](../ui/panels/aperture_panel.gd)、[character_panel.gd](../ui/panels/character_panel.gd)、[combat_panel.gd](../ui/panels/combat_panel.gd)、[event_dialog.gd](../ui/panels/event_dialog.gd)、[alchemy_panel.gd](../ui/panels/alchemy_panel.gd)、[intel_panel.gd](../ui/panels/intel_panel.gd)、[rebirth_panel.gd](../ui/panels/rebirth_panel.gd)、[main.gd](../ui/main.gd) 与 [main.tscn](../ui/main.tscn)。
- 端到端测试：[test_end_to_end_flow.gd](../tests/ui/test_end_to_end_flow.gd)（1/1 通过，覆盖开局→启灵→行动→死亡→轮回→第二世情报保留）。
- 交付手动验收清单：[manual_test_checklist.md](manual_test_checklist.md)。

### 阶段 10：命令行平衡模拟工具（2026-12-23）
- 新增 [tools/balance_sim.gd](../tools/balance_sim.gd)，支持 `--runs=`、`--seed=`、`--strategy=`（`balanced` / `aggressive` / `cultivator`），导出 `tools/output/balance_runs.csv` 与 `content_usage.csv`。
- 实跑摘要：
  - `balanced`（200 局，seed 1000）：平均存活 901.0 天，一/二/三转达成率 100%，死因全为 `day_limit`（自动脚本尚未主动触发终局战与炼方）。
  - `aggressive`（100 局，seed 2000）：平均存活 785.9 天，二/三转达成率 90%，`ending_village_rule` 5 次、`combat_defeat` 10 次、`day_limit` 85 次。

### 美术氛围升级与界面问题修复（2026-12-23）
- **水墨底图**：新增 [map_bg.png](../assets/art/map_bg.png)（按 `data/locations.json` `map_pos` 对齐山脉、寒溪、石芦寨灯火、赤炭洼余烬、铁竹岭竹林、无名雾冢薄雾与罗盘）与 [title_bg.png](../assets/art/title_bg.png)（月夜远山、竹影与烬/霜/苔灵光）。注：因 `generate_image` 后端无可用算力，当前版本由 Pillow 程序化生成，可随时覆盖替换同名 PNG。
- **统一主题**：新增 [ui_theme.gd](../ui/ui_theme.gd)（深墨金边 `Theme`、100% 不透明按钮样式、带数值文字的绯红命条/青玉元条与 `PanelContainer` 包裹工厂）。
- **修复 3 个截图 UI 问题**：
  1. [node_map_view.gd](../ui/widgets/node_map_view.gd)：等比铺满水墨底图、阴影连线绘在按钮下方、全部节点改用 100% 不透明 `StyleBoxFlat`（不再透线）；显示旅行天数与危险等级。
  2. 当前地点（如「石芦寨」）移除禁用发灰 `modulate`，改为深琥珀底 + 亮金描边 + 底部金晕高亮显示。
  3. [main.gd](../ui/main.gd) 与 [title_overlay.gd](../ui/panels/title_overlay.gd)：标题页接入月夜底图与金边半透菜单卡；顶栏命/元条显示绯红/青玉条及 `当前/上限` 数值；顶栏、右侧栏、底部日志统一包裹在带内边距面板中，消除日志首行裁切。
- 顺带将 [ui_texts.gd](../ui/ui_texts.gd) 副标题更新为「修仙 Roguelite · 石芦寨篇」。

### 石芦寨玩法与剧情改造：阶段 ①+②+③（2026-12-23）
- **阶段 ①（战斗与终局修复）**：
  - [gu_master.gd](../core/sim/gu_master.gd) 新增 `set_essence_capped` / `set_hp_capped`，无 `ctx` 时亦严格钳制上限。
  - [combat_session.gd](../core/combat/combat_session.gd)、[combatant_state.gd](../core/combat/combatant_state.gd)、[combat_ai.gd](../core/combat/combat_ai.gd) 支持 `spar` 非致死切磋、`struggle`（撞肩）0 耗保底、僵局突围与敌方先手自动推进。
  - [event_service.gd](../core/sim/event_service.gd) 成为唯一战斗奖惩与结局结算入口（[main.gd](../ui/main.gd) 与 [balance_sim.gd](../tools/balance_sim.gd) 已去重）；严格校验证据/标记/空槽，雾散改为 `[270, 300)`，总攻全地图结算。
  - [world_actions.gd](../core/sim/world_actions.gd) 修复多日旅行在途误触发当地事件；[combos.json](../data/combos.json) 收紧 `炉渊青生` 为严格 `二转烬+二转霜+苔` 并新增变式 `苔封余焰`（6 合击）。
- **阶段 ②（供给账本与 NPC 存活）**：
  - 新增 [supply_ledger.gd](../core/sim/supply_ledger.gd) 调度 `kiln_return`（D176–201 六批赤炭髓）与 `ridge_nectar`（黑竹岭定期供膏），并记录缺货转购与因果日志；[world_ai_system.gd](../core/ai/world_ai_system.gd) 实现按紧急度喂食、替代食兜底、真实采集/购粮及 `active_ambushes`。
  - [gu_lifecycle_service.gd](../core/sim/gu_lifecycle_service.gd) 新增 `forecast_gu_hunger` 并在 [aperture_panel.gd](../ui/panels/aperture_panel.gd) 展示距饥饿/预计死亡/可续天数。
- **阶段 ③（三层情报与 D135–D205 试玩线）**：
  - [world_state.gd](../core/sim/world_state.gd)、[meta_progress.gd](../core/save/meta_progress.gd)、[save_manager.gd](../core/save/save_manager.gd)、[rebirth_service.gd](../core/save/rebirth_service.gd) 升至 `SAVE_VERSION = 3`（含 `v2 -> v3` 迁移、战斗中禁存、轮回保留出身资质与前世记忆但清空本世证物与承诺）。
  - [items.json](../data/items.json) 新增 `罐底拓样`、`回窑木签`、`护送契`（18 种物品）；[events.json](../data/events.json) 升级 `药庐失窃`、`碎石墟劫商`、`旧友借石` 并新增 `evt_cinder_ridge_check`（山脊听蝉，18 个事件）。
  - [title_overlay.gd](../ui/panels/title_overlay.gd)、[intel_panel.gd](../ui/panels/intel_panel.gd)、[combat_panel.gd](../ui/panels/combat_panel.gd)、[main.gd](../ui/main.gd) 接入 `试玩：D135 药庐线`、三层情报展示、战前「和上世不同的地方」、取证/护送契行动及 0/1/2 份醒元散成功率预览。

### 6 只原创战术蛊、4 张炼方与内测沉睡六转奇蛊「岁灰茧」（2026-12-23）
- **配置扩展**（`4` 流派 / `19` 物品 / `19` 蛊 / `6` 合击 / `8` 炼方）：
  - [paths.json](../data/paths.json) 新增中性隐世流派 `chronicle`（**宙序道**）；[items.json](../data/items.json) 新增 `item_glaze_shard`（**薄釉裂片**）。
  - [gu.json](../data/gu.json) 新增 6 只改造方案原创蛊（听窑蛾、沿辙蚁、拓釉螺、闷炉蠹、寄脉蛭、沉匣蚌）及内测专属沉睡六转奇蛊 `chronicle_dormant_cicada`（**岁灰茧**）；[recipes.json](../data/recipes.json) 新增 4 张升炼炼方；[locations.json](../data/locations.json) 补充听窑蛾、沿辙蚁与薄釉裂片探索掉落。
- **独立「沉睡特殊槽」与安全隔离**：
  - [gu_def.gd](../core/data/defs/gu_def.gd) 与 [data_table_parsers.gd](../core/data/data_table_parsers.gd) 支持 `is_special_dormant`（开启时放开 `rank` 至 `1..9`，凡蛊保持 `1..3`）。
  - [gu_instance.gd](../core/sim/gu_instance.gd)、[gu_master.gd](../core/sim/gu_master.gd)、[gu_lifecycle_service.gd](../core/sim/gu_lifecycle_service.gd)、[combo_matcher.gd](../core/combat/combo_matcher.gd)、[combat_session.gd](../core/combat/combat_session.gd)、[offscreen_combat.gd](../core/ai/offscreen_combat.gd) 全链路隔离 `is_dormant_special`：不占普通 4 格容量、永不饥饿、不污染主修流派与屏幕外战力、禁止炼化/喂食/合击/战斗主动催动。
  - [world_state.gd](../core/sim/world_state.gd)、[rebirth_service.gd](../core/save/rebirth_service.gd)、[game_state.gd](../autoload/game_state.gd) 接入 `beta_mode` 开关与序列化（旧存档缺失字段默认 `false`），注入固定 UID `special_dormant_gu`（不消耗 RNG 与 `uid_counter`），轮回结算时生成岁灰茧苏醒演出文案。
- **界面联动**：[aperture_panel.gd](../ui/panels/aperture_panel.gd) 顶部新增金色「特殊槽 · 沉睡本命」横幅（凡蛊计数独立显示）；[rebirth_panel.gd](../ui/panels/rebirth_panel.gd) 展示苏醒演出；[combat_panel.gd](../ui/panels/combat_panel.gd) 与 [alchemy_panel.gd](../ui/panels/alchemy_panel.gd) 隐藏沉睡奇蛊；[title_overlay.gd](../ui/panels/title_overlay.gd) 设置页新增内测模式勾选开关。

### 14 大流派、62 只可玩凡蛊与 10 只高转图鉴奇蛊（2026-12-23）
- **配置与对照文档**（`14` 流派 / `26` 物品 / `73` 蛊 / `12` 合击 / `20` 炼方）：
  - 新增 [gu_catalog.md](gu_catalog.md) 汇总全部流派、可玩蛊、图鉴蛊、炼方与合击。
  - [paths.json](../data/paths.json) 扩展为 14 条对称语义互斥流派；[items.json](../data/items.json) 新增 7 种流派食料/炼材；[gu.json](../data/gu.json) 新增 44 只 1–3 转可玩凡蛊与 10 只 4–10 转图鉴奇蛊（`is_legend_archive: true`）；[recipes.json](../data/recipes.json) 新增 12 张分支升炼炼方；[combos.json](../data/combos.json) 新增 6 个跨道/特色合击；[locations.json](../data/locations.json) 补充新食料与蛊虫的坊市/探索来源（保留碎石墟焰浆膏库存）。
- **新增通用机制**：
  - 战斗层：[data_validation_helpers.gd](../core/data/data_validation_helpers.gd)、[effect_registry.gd](../core/combat/effect_registry.gd)、[combat_session.gd](../core/combat/combat_session.gd)、[combat_ai.gd](../core/combat/combat_ai.gd) 支持 `life_steal`（嗜血）、`thorn_reflect`（按实伤反震）、`poison`/`bleed`/`seal`/`evasion`/`fortify`/`power_surge` 与无视护盾的剧毒持续伤害。
  - 养成与图鉴层：[gu_def.gd](../core/data/defs/gu_def.gd)、[data_table_parsers.gd](../core/data/data_table_parsers.gd)、[combo_matcher.gd](../core/combat/combo_matcher.gd)、[gu_lifecycle_service.gd](../core/sim/gu_lifecycle_service.gd) 新增 `is_legend_archive`（允许 `rank 1..10` 并全链路隔离）与 `use_consumable_gu()`；[aperture_panel.gd](../ui/panels/aperture_panel.gd) 新增「催用/炼服」按钮；[intel_panel.gd](../ui/panels/intel_panel.gd) 新增「高转奇蛊图鉴」专区。

### 术语规则放开与「空窍 / 春秋蝉」更新（2026-12-23）
- 修订 [AGENTS.md](../AGENTS.md)：允许使用原著专有名词与设定（代码标识与 JSON ID 保持不变）。
- 将玩家可见文本与配置中的 `灵窍` 统一改为 `空窍`、`岁灰茧` 改为 `春秋蝉`。
- [gu_def.gd](../core/data/defs/gu_def.gd)、[data_table_parsers.gd](../core/data/data_table_parsers.gd) 与 [aperture_panel.gd](../ui/panels/aperture_panel.gd) 新增 `special_food_text` 支持，[gu.json](../data/gu.json) 中春秋蝉明确显示：**「食料：光阴长河河水（沉睡自汲，不消耗真元与元石）」**。

### 流派对齐原著「道」体系（17 道）（2026-12-23）
- 保留全部既有 `path_id` 英文键，将 [paths.json](../data/paths.json) 显示名对齐原著：**炎道、冰雪道、木道、宙道、水道、力道、骨道、金道、月道、暗道、毒道、血道、智道、律道**，并新增 **`space`（宇道）**、**`luck`（运道）**、**`heaven`（天道）**（合计 17 道）。
- 将 `天幕水壁` 归回 `水道`、`定界仙游` 归入 `宇道`、`鸿运星囊` 归入 `运道`、`宿命经纬` 归入 `天道`；同步更新 [gu.json](../data/gu.json)、[items.json](../data/items.json)、[combos.json](../data/combos.json)、[events.json](../data/events.json)、[recipes.json](../data/recipes.json)、[aperture_panel.gd](../ui/panels/aperture_panel.gd) 与 [gu_catalog.md](gu_catalog.md)。

### 补齐原著全部 48 大流派与分支关系（2026-12-23）
- [path_def.gd](../core/data/defs/path_def.gd)、[data_table_parsers.gd](../core/data/data_table_parsers.gd) 与 [data_cross_ref_validator.gd](../core/data/data_cross_ref_validator.gd) 新增可选 `parent_path` 字段并做跨表校验。
- [paths.json](../data/paths.json) 完整扩充至 **48 道**（含 **魅情道 → 智道**、**虚道 → 律道**、**禁道 → 律道** 分支关系与 `光道 ↔ 暗道` 互斥）；将 `寒锋剑影` 归入 `剑道`、`玄胎大道茧` 归入 `人道`。
- [character_panel.gd](../ui/panels/character_panel.gd) 改为仅展开已入道或受冲突影响的流派，并汇总折叠其余未入道流派计数；同步更新 [gu_catalog.md](gu_catalog.md)。

### 主角「前世六转血道」重生先知背景预设（2026-12-23）
- 新增数据驱动预设 [reborn_origin.json](../data/reborn_origin.json) 与纯逻辑服务 [origin_service.gd](../core/save/origin_service.gd)：开局注入 **19 张非默认蛊方**（含 `血月残刃`、`四味/七香酿虫`、`离愁剧毒`、`耀月芒`、`白玉甲` 等）、秘地 `无名雾冢`、7 名关键 NPC 底细、11 条主线事件日程、9 条前世记忆卡、`prev_life_boss_gu_ids` 及悟性 `+10`。
- [meta_progress.gd](../core/save/meta_progress.gd) 新增 `origin_title` / `origin_summary` / `prev_life_rank` / `prev_life_path`（向后兼容旧存档）；[game_state.gd](../autoload/game_state.gd) 在 `beta_mode = true` 新开局与 D135 试玩时自动注入，保持 `run_evidence` 为空、初始 1 转、元石不变、RNG 零扰动。
- [intel_panel.gd](../ui/panels/intel_panel.gd) 顶部新增 `【前世跟脚】前世六转血道大修（6 转 · 血道）` 与背景简介；[title_overlay.gd](../ui/panels/title_overlay.gd) 更新内测选项文案。

### 春秋蝉威压瞬炼（六转以下）、五大前世典藏与旧档回填（2026-12-23）
- **威压瞬炼**：[gu_def.gd](../core/data/defs/gu_def.gd)、[data_table_parsers.gd](../core/data/data_table_parsers.gd)、[gu.json](../data/gu.json) 新增 `dormant_refine_max_rank`（`春秋蝉` 设为 `5`）；[gu_lifecycle_service.gd](../core/sim/gu_lifecycle_service.gd) 支持 0 真元、0 反噬、无视转差瞬间炼化六转以下蛊虫并正常发放道痕。
- **五大前世知识典藏 + 旧档自动回填**：[reborn_origin.json](../data/reborn_origin.json) 扩充为 `情报库（凡人期）/ 情报库（五域九天）/ 技术库 / 理论库 / 心性库与盲区` 五章并写入 [meta_progress.gd](../core/save/meta_progress.gd) `knowledge_archive`；[origin_service.gd](../core/save/origin_service.gd) 实现悟性幂等加成；[game_state.gd](../autoload/game_state.gd) 在 `continue_game()` 读取旧 `beta_mode` 存档时自动回填。
- **界面优化与小修复**：[aperture_panel.gd](../ui/panels/aperture_panel.gd) 为 `春秋蝉` 增加独立金框深琥珀卡片并在选中受威压蛊虫时切换按钮为 `威压瞬炼（春秋蝉）`（0 真元亦可点击）；[intel_panel.gd](../ui/panels/intel_panel.gd) 渲染五大知识典藏；[recipe_service.gd](../core/sim/recipe_service.gd) 缺失材料/蛊提示改为中文名称。

### 任务中心（世界任务 1–7 / 角色任务 14 条 / 活动任务模板 2 条）（2026-12-24）
- **配置与逻辑**：
  - 新增 [quests.json](../data/quests.json)（23 条可交互任务）：`world` 主线 7 条（重临五百年前 → 开窍大典 → 花酒遗藏 → 炼化本命与首夺魁首 → 月刃考核与勒索 → 商队赌石与洗白酒虫 → 传承现世与暂避风头）、`character` 角色分支 14 条（方正线、舅父冻土/沈翠线、漠家支脉与高碗/漠尘线、赤城作弊暗线、学堂体制线、贾富/贾金生商队线、江牙/说书祖孙/酒铺亮宝短篇）、`activity` 活动模板 2 条。
  - 新增纯逻辑服务 [quest_service.gd](../core/sim/quest_service.gd)（独立加载校验 `res://data/quests.json`、前置判定、接取/追踪、选项结算及自动续追下一可用任务）；[world_state.gd](../core/sim/world_state.gd) 新增 `quest_state` 字段并支持序列化/反序列化（旧存档缺失字段默认空 `{}`，不升 `save_version`）。
- **界面与并行探索**：
  - 新增 [quest_panel.gd](../ui/panels/quest_panel.gd)（三分类标签页、状态标记与 `★` 追踪标识、详情与交互选项，元石不足自动置灰）；[ui_texts.gd](../ui/ui_texts.gd) 新增 `BTN_QUESTS`。
  - [main.gd](../ui/main.gd) 顶栏接入 `任务` 按钮，右侧栏新增 `★ 当前追踪` 摘要，与大地图自由探索并行、不锁地图；并修复端到端测试检出的 `_tracker_label` 未初始化问题。
- **测试**：新增 [test_quest_service.gd](../tests/core/sim/test_quest_service.gd)（3/3 通过，覆盖全部 23 条引用校验、主线 1–7 与角色分支串联、存档往返与旧档默认兼容）。

### 原著校准整合（27 步丙等 44% / 55% 破转 / 三叉山 / 新增 5 蛊 3 炼方 6 任务）（2026-12-24）
- **数值与先知校准**：
  - [talents.json](../data/talents.json) 中丙等 `aperture_cap_ratio` 校准为 `0.44`（27 步四成四）；[balance.json](../data/balance.json) 中 `rank_break_min_essence_ratio` 校准为 `0.55`（五成五冲关门槛）。
  - [reborn_origin.json](../data/reborn_origin.json) 将 `三王山传承` 修正为 `三叉山（三王传承）`，补入花酒推石五十步、地藏花、王家兽皮图、王大爱别离、天元宝莲九叶与白骨山机关等先知记录。
- **新增配置**（`48` 道 / `27` 物品 / `78` 蛊 / `12` 合击 / `23` 炼方 / `29` 任务）：
  - [items.json](../data/items.json) 新增 `item_golden_honey_wine`（黄金蜂蜜酒）。
  - [gu.json](../data/gu.json) 新增 5 只可玩凡蛊（鳄力蛊、地藏花、清热蛊、驭犬蛊、狗胆蛊），并校准 `聚石宝莲` 的天元宝莲九叶描述；[recipes.json](../data/recipes.json) 新增 `rec_clear_heat`、`rec_hound_tame`、`rec_dog_gall` 3 张蛊方。
  - [quests.json](../data/quests.json) 升级主线 2/3/5 与学堂侍卫破门案，并新增 6 条任务（王家兽皮图、年中考核与王大、年末擂台、舅父家产黄金蜂蜜酒、元泉天元宝莲九叶、三叉山犬王传承轮次），共 **29 条**。
  - 同步更新 [gu_catalog.md](gu_catalog.md) 与 [DECISIONS.md](DECISIONS.md)。

### 地图与界面美术大升级（手绘水墨底图 / 圆形印记节点 / 战斗背景 / 6 枚蛊虫徽章）（2026-12-24）
- **原因**：原 `assets/art/map_bg.png` 与 `title_bg.png` 仍为早期 Pillow 渐变占位图，地图节点仍为深色矩形框。
- **新增 / 替换无水印美术资产**（均已执行 `--import` 生成 `.import` 元数据）：
  - [map_bg.png](../assets/art/map_bg.png)（1280×720）：全新手绘水墨绢本底图（无文字无水印），北有沉渊井天坑、中有石芦寨吊脚楼梯田、西有冷溪滩幽青河流与雾冢远峰、西南黑竹岭竹海、南青苔洼、东废窑坡与赤炭坑赤火、东南碎石墟残坊；[locations.json](../data/locations.json) `map_pos` 已逐点像素对齐。
  - [title_bg.png](../assets/art/title_bg.png)（1280×720）：月夜竹林吊脚楼与梯田灯火标题底图。
  - [combat_bg.png](../assets/art/combat_bg.png)（1280×720）：竹林青石庭院战斗背景。
  - `assets/art/gu_icons/*.png`（6 枚 128×128 金边圆形徽章图标）：孤月刃、青竹酿虫、白豕力、春秋蝉、血月残刃、地藏花。
- **界面重构**：
  - [node_map_view.gd](../ui/widgets/node_map_view.gd)：节点升级为金/青/赤描边圆形印记 + 底部暗色标签胶囊 + 金色虚线商道 + 当前位置同心金晕 + 左下古风罗盘。
  - [combat_panel.gd](../ui/panels/combat_panel.gd) 与 [aperture_panel.gd](../ui/panels/aperture_panel.gd)：接入战斗竹林背景、战报框与自动加载 `gu_icons/<gu_id>.png` 的蛊虫徽章。
  - [main.gd](../ui/main.gd) 与 [ui_texts.gd](../ui/ui_texts.gd)：调高顶栏命/元血条（`26px`）解决截图底边裁字，并将 `灵石回元(1石)` 更新为 `元石回元(1石)`。

### 修复点击无法切换详细地图：双层舆图 + 9 张手绘局部详图（2026-12-24）
- **根因**：此前 [node_map_view.gd](../ui/widgets/node_map_view.gd) 禁用了当前地点与非相邻远端地点的点击，且点击相邻节点只直接触发赶路，没有局部详图视图。
- **数据与美术**（均已完成 `--import` 生成 `.import`）：
  - 新增 9 张手绘水墨局部详图底图（`assets/art/local_maps/*.png`，1152×648，无文字无水印）：石芦寨、青苔洼（含瀑布石缝/地藏花/圆石斜坡/影壁/地狼蛛石茧）、冷溪滩、沉渊井、赤炭坑、黑竹岭、碎石墟、废窑坡、无名雾冢。
  - 新增 [location_details.json](../data/location_details.json)：为全部 9 处地点配置副标题与 4–5 个可点击子地标（位置、印字、标签、原著/设定说明及快捷操作）。
- **界面与交互**：
  - 新增 [local_map_view.gd](../ui/widgets/local_map_view.gd)（顶栏 `‹ 返回总览`、标题副标题、`启程前往（X天）` / `◆ 当前所在` / `需经相邻地点`；可点击圆形地标印记；底部地标详情与快捷操作卡片）。
  - 更新 [node_map_view.gd](../ui/widgets/node_map_view.gd)：开放全部已发现地点印记点击进入局部详图，支持 `Esc` 返回总览，并拆出 `travel_requested` 与 `quick_action_requested` 信号。
  - 更新 [main.gd](../ui/main.gd)：点击印记先切换详图、点击详图内「启程前往」执行赶路，并支持地标快捷跳转任务/炼方/空窍/情报或直接执行采集/探索/闭关/休整/打探/复验窑签；开新局/读档/轮回/返回标题时自动收起详图。
- **测试**：新增 [test_local_map_switch.gd](../tests/ui/test_local_map_switch.gd)（2/2 通过，校验 9 张详图完整性与当前/相邻/远端印记点击切换及返回）。

### 2D 俯视角肉鸽割草转型 Phase 1：数据层、存档 v4、状态机与地名统一（2026-12-25）
- **分支**：`feat/survivors-pivot`（基于 `c4b4ad9`，`main` 未改动，`project.godot` 未改动）。
- **新增纯逻辑与配置**：
  - `core/survivors/`：`enemy_def.gd`、`wave_def.gd`、`chapter_def.gd`、`survivor_data_loader.gd`（跨表引用校验）、`survivor_flow.gd`（10 态场景流转状态机）。
  - `data/enemies.json`（8 种敌人，含普通/精英/首领/靶场木桩）、`data/waves.json`（15 个波次）、`data/chapters.json`（3 章：`第1章·青茅山`、`第2章·白骨山`、`第3章·三王山`）。
- **蛊虫扩展与首批精配**：
  - [gu_def.gd](../core/data/defs/gu_def.gd) 与 [data_table_parsers.gd](../core/data/data_table_parsers.gd) 增加可选字段 `gu_role`、`gallery_tags`、`tier_stats`（1~4 转）及向后兼容回退方法。
  - [gu.json](../data/gu.json) 首批精配 **11 只**蛊（`main` 6 / `support` 2 / `passive` 2 / `special` 1）；`lunar_blade_gu` 显示名由 `孤月刃` 校准为 `月光蛊`（保留 ID）。
- **存档 v4 与全局预留**：
  - [meta_progress.gd](../core/save/meta_progress.gd)、[save_manager.gd](../core/save/save_manager.gd) 与 [world_state.gd](../core/sim/world_state.gd) 升至 `SAVE_VERSION = 4`，支持 `v1 -> v2 -> v3 -> v4` 链式迁移，新增 `unlocked_gu_ids`、`default_main_gu_id`、`meta_stones`、`chapter_progress`、`settings` 及辅助方法。
  - [game_state.gd](../autoload/game_state.gd) 新增 `HERO_NAME = "方源"`、`survivor_flow` 与 `survivor_data`。
- **地名与主题**：
  - 运行时配置、脚本与测试中 `石芦寨` 全部更名为 `古月山寨` / `青茅山古月山寨`（保留 `stone_reed_village` ID）；`data/` 与 `tests/` 中 `孤月刃` 统一更新为 `月光蛊`。
  - [ui_theme.gd](../ui/ui_theme.gd) 调整为国风暗绿/石板金边色调。
- **新增测试**：[test_phase1_survivors_data.gd](../tests/core/survivors/test_phase1_survivors_data.gd)（5/5 通过）。

### 2D 俯视角肉鸽割草转型 Phase 2：可玩最小战斗闭环 MVP（2026-12-25）
- **命名微调**：`crimson_blood_moon` 显示名改为 **`血月蛊`**，`might_white_boar` 显示名改为 **`白豕蛊`**（保留英文 ID，同步更新 `data/`、`docs/gu_catalog.md` 与旧测试注释）。
- **核心纯逻辑（`core/survivors/`）**：
  - [wave_spawner.gd](../core/survivors/wave_spawner.gd)：外环刷怪、`max_alive` 上限控制、波次保底精英、无尽模式循环与血速递增缩放。
  - [survivor_combat_math.gd](../core/survivors/survivor_combat_math.gd)：软性分离斥力、最近目标自动索敌、抗击退缩放、扇形弹道、4 只蛊 1~4 转参数与被动加成汇总。
  - [survivor_progression.gd](../core/survivors/survivor_progression.gd)：经验曲线、升级 **3 选 1** 强化池（`月光蛊` / `霜针虫` / `血月蛊` / `白豕蛊` 1~4 转与满转回血/元石兜底）。
  - [survivor_session.gd](../core/survivors/survivor_session.gd)：气血/真元/无敌帧（0.65s）、击杀与元石统计、武器冷却调度及 `MetaProgress` 结算落盘。
- **场景、对象池与双端 HUD（`scenes/`）**：
  - [object_pool.gd](../scenes/battle/object_pool.gd)：通用节点对象池，预热并复用敌人、投射物、经验珠、白色伤害飘字四类节点。
  - [virtual_joystick.gd](../scenes/widgets/virtual_joystick.gd)（`class_name TouchJoystick`，避让 Godot 4.7 原生 `VirtualJoystick`）：触控/鼠标双端摇杆，兼容 Phase 3 大厅复用。
  - 独立可运行场景 [survivor_battle.tscn](../scenes/battle/survivor_battle.tscn) + [survivor_battle.gd](../scenes/battle/survivor_battle.gd) + [survivor_arena_bg.gd](../scenes/battle/survivor_arena_bg.gd) + [survivor_hud.gd](../scenes/battle/survivor_hud.gd) + 5 个 `_draw()` 实体/特效节点（月刃穿透轨迹、霜针冰缓蓝环、血月旋转月轮/嗜血脉冲/血雾波纹、受击闪白与红血条）。
  - 标题页入口：[title_overlay.gd](../ui/panels/title_overlay.gd) 与 [main.gd](../ui/main.gd) 新增不破坏原模式的「试玩割草模式（青茅山 MVP）」快捷按钮。
- **新增测试**：[test_phase2_survivors_battle.gd](../tests/core/survivors/test_phase2_survivors_battle.gd)（6/6 通过）。

### 2D/2.5D 肉鸽割草转型 Phase 3：营地大厅、试炼之门与试蛊靶场（2026-12-25）
- **Phase 2 优化**：
  - 刷怪外环调整为 **`750 ~ 860 px`**（大于 `1280x720` 半对角线 `734.3 px`），彻底杜绝屏幕内刷怪穿帮。
  - 将暂停/升级 3 选 1/结算弹窗拆分为 [survivor_modals.gd](../scenes/battle/survivor_modals.gd)，靶场面板拆分为 [survivor_range_panel.gd](../scenes/battle/survivor_range_panel.gd)，[survivor_hud.gd](../scenes/battle/survivor_hud.gd) 精简至 269 行。
- **纯逻辑新增（`core/survivors/`）**：
  - [survivor_rules.gd](../core/survivors/survivor_rules.gd)：章节解锁判定、精英倍率缩放（不污染原 `WaveDef`）、无尽开局选蛊校验、通关解锁写入 `MetaProgress` 与视野矩形外检测。
  - [range_dps_tracker.gd](../core/survivors/range_dps_tracker.gd)：近 5 秒滚动 DPS、累计伤害、命中次数与单次最高统计。
- **营地大厅与多模式场景（`scenes/`）**：
  - [survivor_lobby.tscn](../scenes/lobby/survivor_lobby.tscn) + [survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)：2.5D `y_sort_enabled` 斜俯视石板庭院、立面建筑与投影（[lobby_courtyard_bg.gd](../scenes/lobby/lobby_courtyard_bg.gd)、[lobby_facility_node.gd](../scenes/lobby/lobby_facility_node.gd)）、小地图（[lobby_minimap.gd](../scenes/lobby/lobby_minimap.gd)）、`TouchJoystick` + `WASD`/`E`/`空格`/`Enter` 交互、5 大设施（试炼之门、图鉴石碑占位、道心石碑进度/设置、炼蛊台占位、传功长老复用 `npcs.json`）。
  - [mode_select_panel.gd](../scenes/lobby/mode_select_panel.gd)：3 章页签、普通/精英试炼、无尽生存（先弹开局主攻蛊选择）、试蛊靶场入口。
  - [survivor_battle.gd](../scenes/battle/survivor_battle.gd)：接通 `normal` / `elite` / `endless` / `range` 四模式、靶场固定高血量木桩 + 移动练习怪开关 + 实时切蛊/转数/白豕蛊/重置统计、通关解锁蛊虫与结算返回大厅。
  - 标题页快捷按钮升级为 **`进入营地大厅（割草模式）`**（`project.godot` 仍未修改默认入口）。
- **新增测试**：[test_phase3_lobby_and_modes.gd](../tests/core/survivors/test_phase3_lobby_and_modes.gd)（5/5 通过）。

### 2D/2.5D 肉鸽割草转型 Phase 4：完整「蛊虫图鉴」面板与 1~4 转动态演示（2026-12-25）
- **纯逻辑新增**：[gu_codex_filter.gd](../core/survivors/gu_codex_filter.gd)（186 行）支持全部 **78 只蛊**（11 精配 + 67 图鉴预览估算）三维叠加筛选（类型 / 标签 / 21 个实际有蛊流派含数量角标）+ 关键词搜索 + 解锁条件文案 + 默认主攻装配校验 + 演示原型推断。
- **动态演示与图鉴界面**：
  - [gu_tier_preview.gd](../scenes/lobby/gu_tier_preview.gd)（210 行）：纯 `_draw()` 循环演示 `projectile`（扇形弹道/穿透/爆环/伤害数字）、`summon`（灵犬扑咬）、`shield` / `heal` / `passive`（光环脉动）及 `special`（春秋蝉光阴涟漪）。
  - [gu_codex_detail.gd](../scenes/lobby/gu_codex_detail.gd)（232 行）：图标/徽章兜底、流派/定位/精配或预览标识、1~4 转切换与四档速览、`设为默认开局主攻`（持久化 `MetaProgress`）、`前往试蛊靶场测试` 快捷入口。
  - [gu_codex_panel.gd](../scenes/lobby/gu_codex_panel.gd)（316 行）：顶部汇总栏、三维 `HFlowContainer` 筛选芯片、搜索/一键重置、滚动列表（区分 `已装配`/`已解锁`/`锁` 及空状态提示），已接入 [survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)（`图鉴石碑` 触发）。
- **战斗脚本瘦身**：抽离 [range_target_controller.gd](../scenes/battle/range_target_controller.gd)（81 行），`survivor_battle.gd` 由 530 行降至 484 行，并支持从图鉴快捷携 `白豕蛊` 进入靶场。
- **新增测试**：[test_phase4_codex.gd](../tests/core/survivors/test_phase4_codex.gd)（4/4 通过）。

### 2D/2.5D 肉鸽割草转型 Phase 5：视觉精修、程序化音效、默认入口切换与压测（2026-12-25）
- **零外部依赖程序化音效**：新增 [audio_manager.gd](../autoload/audio_manager.gd)（内存合成 11 种 16-bit PCM `AudioStreamWAV`：`ui_click`、`cast_moon`、`cast_ice`、`cast_blood`、`hit`、`crit_hit`、`pickup_xp`、`level_up`、`player_hurt`、`victory`、`defeat`），支持节流防爆音、随机微调音高、静音 `0.0` 与滑块实时试听。
- **视觉与打击感精修**：
  - [survivor_arena_bg.gd](../scenes/battle/survivor_arena_bg.gd)：飘动水墨山雾与微尘层，适配 `expand` 宽屏背景铺满。
  - [battle_player_node.gd](../scenes/battle/battle_player_node.gd) / [battle_enemy_node.gd](../scenes/battle/battle_enemy_node.gd)：椭圆脚底接触投影、行走起伏、敌人朝向微点、强化首领/精英光环与常驻血条、升级金色涟漪。
  - [battle_damage_text_node.gd](../scenes/battle/battle_damage_text_node.gd) / [battle_xp_orb_node.gd](../scenes/battle/battle_xp_orb_node.gd) / [low_hp_vignette.gd](../scenes/battle/low_hp_vignette.gd)：暴击弹出弹性缩放与金黄着色、经验珠磁吸拖尾、低血量（`< 30%`）边缘红脉警示。
  - [survivor_battle.gd](../scenes/battle/survivor_battle.gd)：受击/首领/精英击杀屏幕微震、音效触发与触控摇杆显隐开关。
- **入口切换、触控开关与导出文档**：
  - `project.godot`：`run/main_scene` 切换至 `res://scenes/lobby/survivor_lobby.tscn`，注册 `AudioManager` autoload，`window/stretch/aspect="expand"`。
  - [lobby_info_modals.gd](../scenes/lobby/lobby_info_modals.gd) & [survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)：道心石碑新增 `显示触控虚拟摇杆` 开关（默认 `true`）及低干扰归档入口 `旧版回合制模式（归档）`（跳回 `res://ui/main.tscn`）。
  - 更新 [README.md](../README.md) 并新增 [EXPORT_GUIDE.md](EXPORT_GUIDE.md)（Windows `.exe` / Android `.apk` / Web HTML5 导出指引，未预提交 `export_presets.cfg`）。
- **新增测试**：[test_phase5_audio_and_stress.gd](../tests/core/survivors/test_phase5_audio_and_stress.gd)（4/4 通过）。

### 3D 透视渲染升级分支（`feat/render-3d-25d`）Render Step R1（2026-12-25）
- **独立分支**：自 `feat/survivors-pivot`（`3965dd6`）切出 `feat/render-3d-25d`，**未改动 `project.godot`**，保留原 2D 大厅与旧回合制入口完好。
- **坐标映射与纹理缓存**：
  - [render_3d_coord.gd](../scenes/render3d/render_3d_coord.gd)：`PX_TO_M = 0.01`（`XY → XZ` 零翻转）、防 Z-fighting 高度分层（`LAYER_SHADOW = 0.012` / `LAYER_PATH = 0.016` / `LAYER_LAMP_GLOW = 0.018` / `LAYER_RUNE = 0.020` / `LAYER_INTERACT = 0.028` / `LAYER_PORTAL_PAD = 0.036`）、纯数学 `ray_to_ground_logic()`（含平行/背向/零向量回退）及带 `is_position_behind()` 保护的 `project_to_screen()`。
  - [billboard_texture_factory.gd](../scenes/render3d/billboard_texture_factory.gd)：全局缓存程序化 `ImageTexture`（青石地砖、悬崖立面、椭圆阴影、暖灯地面光晕、青铜八角阵纹、交互金环、试炼灵涡、石碑符文、方源与传功长老纸片人 Billboard、松柏与远山剪影）。
- **3D 透视营地大厅**：
  - [lobby_courtyard_3d.gd](../scenes/render3d/lobby_courtyard_3d.gd)：带厚度立面（`y: -0.95..0`）与深层基岩的抬高石台、金铜压边、南北引道、中央八角阵纹、石栏、四角暖灯（无阴影低半径 `OmniLight3D`）、外围远山峰峦剪影、松柏纸片（`ALPHA_CUT_DISCARD`）与漂浮雾带。
  - [lobby_facility_3d.gd](../scenes/render3d/lobby_facility_3d.gd)：立体牌坊试炼之门（双层飞檐 + 旋转幽青灵涡）、图鉴/道心石碑、八角青铜炼蛊台与余烬、传功长老纸片人 Billboard。
  - [lobby_3d.gd](../scenes/render3d/lobby_3d.gd) & [lobby_3d.tscn](../scenes/render3d/lobby_3d.tscn)：`Perspective FOV 42°` + 俯角 `-52°` + `FOG_MODE_DEPTH` 墨绿山雾 + 零实时阴影；复用全部现有 UI 面板（`ModeSelectPanel` / `GuCodexPanel` / `LobbyInfoModals` / `LobbyMinimap` / `TouchJoystick` / `AudioManager`），名牌改用 2D `CanvasLayer` 屏幕投影避免 `Label3D` 开销；试炼之门暂跳现有 `survivor_battle.tscn`（R2 切换至 `battle_3d.tscn`）。
- **新增测试**：[test_render3d_r1.gd](../tests/core/survivors/test_render3d_r1.gd)（4/4 通过，覆盖坐标往返、分层递增、射线求交回退、纹理缓存与 `Lobby3D` 冒烟/交互/无阴影/雾效）。

### 3D 透视渲染升级分支（`feat/render-3d-25d`）Render Step R2（2026-12-25）
- **视锥外环与工具扩展**：
  - [render_3d_coord.gd](../scenes/render3d/render_3d_coord.gd)：新增 `LAYER_ORB (0.24)`、`LAYER_PROJECTILE (0.42)`、`compute_frustum_max_ground_radius()`、`compute_camera_ground_radius()` 与 `compute_safe_spawn_radii_px()`。`1280×720` 下 `FOV 40° / pitch -56° / offset (0, 8.79, 5.93)` 实测远端 `-Z` 角点为 `(±9.09, -6.17) m`（最大半径 **`10.99 m`**），动态外扩刷怪外环至 **`[1178.5, 1288.5] px`（`[11.79, 12.89] m`）**，不修改原 2D `750 / 860 px` 常量。
  - [object_pool.gd](../scenes/battle/object_pool.gd)：兼容 `Node3D` 节点的激活/回收显隐切换。
- **3D 透视战场与对象池实体**：
  - [battle_texture_factory.gd](../scenes/render3d/battle_texture_factory.gd)：缓存暗绿无缝石板地面、7 类敌人/木桩纸片剪影、3 种浮空投射物（月刃/冰针/血月）、精英/首领光环、AoE 波纹环与碎石/草簇剪影。
  - [battle_arena_3d.gd](../scenes/render3d/battle_arena_3d.gd)：UV 随玩家 `XZ` 平滑滚动地面 + 20 个循环回绕参照物剪影 + 地面波纹/升级涟漪特效（`LAYER_INTERACT`）。
  - [battle_enemy_3d.gd](../scenes/render3d/battle_enemy_3d.gd) / [battle_projectile_3d.gd](../scenes/render3d/battle_projectile_3d.gd) / [battle_xp_orb_3d.gd](../scenes/render3d/battle_xp_orb_3d.gd) / [battle_hp_overlay_2d.gd](../scenes/render3d/battle_hp_overlay_2d.gd) / [range_target_3d_controller.gd](../scenes/render3d/range_target_3d_controller.gd)。
  - [battle_3d.gd](../scenes/render3d/battle_3d.gd) & [battle_3d.tscn](../scenes/render3d/battle_3d.tscn)：100% 复用 `core/survivors/*`、`SurvivorHud`、`BattleDamageTextNode`（2D `CanvasLayer` 屏幕投影 + `is_position_behind()` 保护）、`AudioManager`、`h_offset/v_offset` 微震与全 4 模式（`normal`/`elite`/`endless`/`range`）；手动瞄准走 `ray_to_ground_logic()`；返回大厅跳回 `lobby_3d.tscn`。
- **3D 闭环接线**：[lobby_3d.gd](../scenes/render3d/lobby_3d.gd) 试炼之门与图鉴靶场入口已切换至 `battle_3d.tscn`；原 2D `survivor_lobby.tscn ↔ survivor_battle.tscn` 链路完全不受影响。
- **新增测试**：[test_render3d_r2.gd](../tests/core/survivors/test_render3d_r2.gd)（4/4 通过，覆盖透视视锥求交/安全外环、纹理缓存、`Battle3D` 四模式与池回收、背面投影保护及 3D 接线）。

### 3D 透视渲染升级分支（`feat/render-3d-25d`）Render Step R3（2026-12-25）
- **默认入口与 2D↔3D 互切**：
  - `project.godot`：`run/main_scene` 切换至 `res://scenes/render3d/lobby_3d.tscn`。
  - [meta_progress.gd](../core/save/meta_progress.gd)：`DEFAULT_SETTINGS` 新增向后兼容键 `"render_mode": "3d"`（旧 `v4` 存档自动合并默认值）。
  - [lobby_info_modals.gd](../scenes/lobby/lobby_info_modals.gd) / [lobby_3d.gd](../scenes/render3d/lobby_3d.gd) / [survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)：顶部栏与「道心石碑 → 设置」均提供 `2.5D 透视 ↔ 2D 俯视` 一键切换，并完整保留 `旧版回合制模式（归档）`。
- **梯形视锥四边外扩刷怪**：
  - [render_3d_coord.gd](../scenes/render3d/render_3d_coord.gd)：新增 `compute_frustum_ground_quad()`、`is_outside_quad_m()` 与 `sample_trapezoid_outer_pos_logic()`，支持 `1920×1080`、`2400×1080` 与异常比例钳制防护。
  - [battle_3d.gd](../scenes/render3d/battle_3d.gd)：沿透视梯形四边外扩 `1.00 ~ 1.75 m` 均匀生成敌人，四边零穿帮且显著缩短近镜端（`+Z`）入场等待；原 2D `WaveSpawner` 默认常量（`750 / 860 px`）保持不变。
- **3D 压测与测试更新**：
  - 新增 [test_render3d_r3.gd](../tests/core/survivors/test_render3d_r3.gd)（3/3 通过，含 `128 敌 + 64 投射物 × 12 帧` 3D 压测与宽屏/存档兼容性校验）。
  - 同步更新 [test_phase5_audio_and_stress.gd](../tests/core/survivors/test_phase5_audio_and_stress.gd) 中原 `run/main_scene` 字面断言为 `res://scenes/render3d/lobby_3d.tscn`（仍保留 2D 大厅/战斗与旧版回合制场景实例化校验）。
- **文档收尾**：同步更新 [README.md](../README.md)、[DECISIONS.md](DECISIONS.md)、[EXPORT_GUIDE.md](EXPORT_GUIDE.md)。

### 视觉急救与外部真实 PNG 素材槽位重构（2026-12-26）
- **撤除错误透视底图与网格**：[survivor_arena_bg.gd](../scenes/battle/survivor_arena_bg.gd) 彻底移除 `combat_bg.png` 与绿色十字调试网格，改为无地平线/无网格的无缝暗绿俯视草地平铺 + 稀疏碎石/草簇/落叶参照物；3D [battle_arena_3d.gd](../scenes/render3d/battle_arena_3d.gd) 同步接入。
- **外部 PNG 直插槽位（2D & 2.5D 共用）**：
  - 新增 [survivor_asset_loader.gd](../scenes/widgets/survivor_asset_loader.gd) 与 [ART_ASSETS_GUIDE.md](ART_ASSETS_GUIDE.md)，创建 `assets/art/survivors/` 目录；自动读取 `ground_grass.png`、`hero_fangyuan.png`、`portrait_fangyuan.png`、`enemy_wolf.png`、`enemy_boar.png`、`enemy_skeleton.png`、`fx_moonblade.png`（兼容编辑器导入与未导入散落 PNG，`fx_moonblade.png` 黑底图自动开启 `Add` 叠加混合）。
  - 彻底移除 [battle_player_node.gd](../scenes/battle/battle_player_node.gd)、[battle_enemy_node.gd](../scenes/battle/battle_enemy_node.gd) 与 [survivor_hud.gd](../scenes/battle/survivor_hud.gd) 中全部圆圈套汉字（`源`/`狼`/`豕`）占位，未放外部图时统一回退至水墨剪影与半身裁切头像。
  - [battle_enemy_3d.gd](../scenes/render3d/battle_enemy_3d.gd)、[battle_projectile_3d.gd](../scenes/render3d/battle_projectile_3d.gd)、[battle_3d.gd](../scenes/render3d/battle_3d.gd)、[lobby_3d.gd](../scenes/render3d/lobby_3d.gd) 同步接入 `SurvivorAssetLoader`。
- **开局割草密度与月光刃强化**：
  - [waves.json](../data/waves.json)：`wave_qm_n1` 刷怪间隔 `1.35 → 0.85s`、狼 `burst 1 → 2`、`max_alive 28 → 42`。
  - [survivor_battle.gd](../scenes/battle/survivor_battle.gd) & [battle_3d.gd](../scenes/render3d/battle_3d.gd)：开局首帧立即在屏幕四边外围刷出 **5 只狼/山猪成群扑入**（保持 `start_battle()` 重置池为 0）。
  - [battle_projectile_node.gd](../scenes/battle/battle_projectile_node.gd) & [battle_projectile_3d.gd](../scenes/render3d/battle_projectile_3d.gd)：加大加亮 `月光蛊` 弯月弧刃与青白拖尾光晕。
- **HUD 细节修复**：[survivor_hud.gd](../scenes/battle/survivor_hud.gd) 左上/顶中面板底色加深提高对比度，头像改 `TextureRect`，`Lv.X (a / b)` 独立置于 `10px` 细经验条上方彻底消除压边框。
- **新增测试**：[test_visual_rescue.gd](../tests/core/survivors/test_visual_rescue.gd)（2/2 通过）；同步更新 [test_phase2_survivors_battle.gd](../tests/core/survivors/test_phase2_survivors_battle.gd) 首帧开局狼猪群断言为 `5`。

### `lobby_3d.tscn` 实机截图 7 项精修（2026-12-26）
1. **重绘 `传功长老` 与直插槽位**：[billboard_texture_factory.gd](../scenes/render3d/billboard_texture_factory.gd) 重写为端正站立的白袍长须宿老（右手衔接持青玉木杖，消除斜切梯形与悬空棍）；[survivor_asset_loader.gd](../scenes/widgets/survivor_asset_loader.gd) & [ART_ASSETS_GUIDE.md](ART_ASSETS_GUIDE.md) 新增 `npc_elder.png` 直插槽位。
2. **拆分顶部 HUD 释放正上方中央**：[lobby_3d.gd](../scenes/render3d/lobby_3d.gd) 移除横贯通栏与 `【源】`，拆为左上紧凑头像卡（`TextureRect` + 方源 + 默认主攻）与右上元石胶囊/小按钮组，摄像机略微拉远至 `CAMERA_DIST = 12.2`，确保 `试炼之门` 牌坊与铭牌完整显露、零遮挡。
3. **修复 `试炼之门` 灵涡黑角穿帮**：`get_portal_vortex_texture()` 改严格圆形径向 Alpha 淡出遮罩（四角 `alpha = 0`），[lobby_facility_3d.gd](../scenes/render3d/lobby_facility_3d.gd) 增加门内深青暗底并缩小灵涡至柱间 `1.12×1.12`。
4. **消除阵纹重叠与脚边黄三角**：[lobby_courtyard_3d.gd](../scenes/render3d/lobby_courtyard_3d.gd) 将中央阵纹缩窄至 `1.88×1.88` 并南移至 `z = 0.72`，与门前阵垫（`1.12×1.12`）保持 **`0.56 m`** 净距；[lobby_3d.gd](../scenes/render3d/lobby_3d.gd) 与 [battle_3d.gd](../scenes/render3d/battle_3d.gd) 均将突出黄三角改为贴地柔和月牙朝向指示弧（`get_facing_arc_texture()`）。
5. **修复左下角虚拟摇杆切边**：[virtual_joystick.gd](../scenes/widgets/virtual_joystick.gd) 钳制外环半径于控件尺寸内；[lobby_3d.gd](../scenes/render3d/lobby_3d.gd)、[survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)、[survivor_hud.gd](../scenes/battle/survivor_hud.gd) 左下边距统一增至 `28 px`。
6. **重塑 `炼蛊台` 与外围苍松**：`炼蛊台` 改为方正双层石案 + 三足青铜双耳鼎炉与矮拱炉盖；外围苍松改为 3 种圆润云团状松针树冠变体（无生硬等腰三角形），错落高低/大小/深浅并融入山雾。
7. **丰富右上角小地图**：[lobby_minimap.gd](../scenes/lobby/lobby_minimap.gd) 绘制石砖庭院矩形台基框、中心十字暗线、中央阵纹圆提示及设施缩写字标（`门`/`鉴`/`心`/`炉`/`老`）。
- **回归断言**：[test_render3d_r1.gd](../tests/core/survivors/test_render3d_r1.gd) 增补漩涡四角透明、长老槽位、摇杆边距、`试炼之门` 顶部留白投影与阵纹净距校验。

### 主角「方源」4 帧行走序列图去边对齐与 2D/2.5D 动画接入（2026-12-26）
- **原图切帧与防翻车净化**：对用户提供的 2×2 方源行走图执行边缘连通 flood-fill 清理、孤立 alpha 杂点剔除（每帧剔除 2–3 处微尘）与 1px 去白边净化，保留白披风、内领与脸部高光；确认默认朝向为 **朝右（`+X`）**。
- **统一对齐与导出（`assets/art/survivors/`）**：全部 4 帧重排为最稳站立/过渡姿起首（`TR → BL → BR → TL`），按统一缩放因子贴入 **`256×256` 透明正方形画布**，头部/躯干中轴严格锁定 `center_x = 128`、脚底基线严格对齐 **`bottom_y = 249`**；同步导出 `hero_fangyuan_walk_0..3.png`、单帧回退 `hero_fangyuan.png` 与半身裁切深墨绿渐变头像 `portrait_fangyuan.png`（已存在则不覆盖）。
- **加载器与双端动画接入**：
  - [survivor_asset_loader.gd](../scenes/widgets/survivor_asset_loader.gd)：新增 `HERO_WALK_PREFIX`、`HERO_WALK_FPS (7.5)`、`get_hero_walk_frames()` 与 `has_external_hero_walk()`（无序列帧自动回退 `hero_fangyuan.png`）。
  - [battle_player_node.gd](../scenes/battle/battle_player_node.gd)、[survivor_lobby.gd](../scenes/lobby/survivor_lobby.gd)、[survivor_battle.gd](../scenes/battle/survivor_battle.gd)：修复 2D 大厅/战斗此前漏传 `p_moving` 参数的问题；移动按 `7.5 fps` 循环切帧并关闭双倍弹跳，待机静止于帧 `0`（配贴地呼吸缩放）。
  - [lobby_3d.gd](../scenes/render3d/lobby_3d.gd) & [battle_3d.gd](../scenes/render3d/battle_3d.gd)：接入 4 帧 `Sprite3D` 行走切换，统一 `ALPHA_CUT_DISCARD` + `alpha_scissor_threshold = 0.48`，微调角色身高（大厅 `1.64 m` / 战斗 `1.50 m`）、脚底贴地偏移与椭圆阴影尺寸，名牌高度抬至 `1.78 m`。
- **文档与测试**：更新 [ART_ASSETS_GUIDE.md](ART_ASSETS_GUIDE.md) 序列帧切图规范（后续野狼/山猪直接复用）；[test_visual_rescue.gd](../tests/core/survivors/test_visual_rescue.gd) 新增 `test_hero_walk_frames_alignment_and_animation()`（校验四角透明、脚底基线对齐、`flip_h`、待机回帧 `0` 与 `alpha_scissor_threshold ∈ [0.45, 0.50]`）。

---

### 任务追踪与逐段赶路（2026-12-26）

- 新增 [TravelRoute](../core/sim/travel_route.gd)。29 条任务中 27 条定位到地图，其中 24 条预选地标。开局任意地点任务与地图外的三叉山任务单独提示。
- 总览显示方向箭头、下一站和剩余总天数。任务中心与右侧追踪栏可定位目标，远端详图每次只行进一段，抵达后重新计算。

### 守蛊人待机与行走（2026-12-26）

- 2D 与 2.5D 营地、战斗和靶场已接入原创守蛊人。行走采用四帧循环、左右镜像，停步恢复静态立绘。HUD 默认从待机图裁出面部。
- 修复 2D 战斗刷新瞄准后丢失移动状态的问题。保留自定义单图和独立头像的优先级。
- [新增 6 项动作测试](../tests/core/survivors/test_hero_motion.gd)，覆盖步态、转向、边界、暂停、重开、受击闪烁、缺图与自定义单图。

## 全量测试与实测结果

- 待合并后在 Godot `4.7.2-stable` 运行全量 GUT 复测更新。

## 已知问题 / 后续阶段建议

1. 尚无独立正面和背面行走图（古月山寨 `village` 模式除外）。
2. 草地和敌人仍可按 [美术指南](ART_ASSETS_GUIDE.md) 替换；若要保留内置高清守蛊人待机与四帧行走，请留空 `hero_fangyuan.png` 槽位。
