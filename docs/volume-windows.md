# Windows 原生离线验收

仅用于已物理断网的专用 Windows 机器。需要 PowerShell 7、Python 及 Pillow、已导入本分支资源的项目和本地 Godot 4.8 图形版。脚本不会断开网络、修改防火墙或提权。不要在远程工作机上断网。

预先为专用 Godot 可执行文件配置 Windows 防火墙入站和出站阻止规则，内部名称分别为 GuVolume199-Inbound 和 GuVolume199-Outbound。要求全部配置文件启用，规则适用所有配置文件、地址、协议、端口、服务和接口。脚本还要求规则显示完全生效，无法查询或确认时会退出。运行中保持物理断网，轮询无法保证发现短暂重连。

在项目根目录运行 `pwsh -File tests/run_volume_windows.ps1 -Engine C:\QA\godot.exe -CheckOnly`。通过后移除 -CheckOnly 运行图形验收。输出目录位于临时目录，每次新建，及时保留。测试使用独立用户目录，逐章读取 JSON，对照起始和动作 JPEG。检查 engine.log 里的首个 FAIL 及对应帧。自动检查不能判断战斗动画是否连贯，仍需人工复核。

本次开发环境仅验证了活动网卡拒绝路径，完整启动路径待实测。
