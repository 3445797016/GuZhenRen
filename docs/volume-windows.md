# Windows 只隔离验收用 Godot

需要 PowerShell 7、可用的 BFE 和 MpsSvc、Python 和 Pillow、本地官方 Godot 4.8 图形版，以及已导入资源的项目。使用普通图形版 exe，勿选 console 启动器。

在管理员 PowerShell 下从项目根目录一次性运行 `./tests/setup_volume_firewall.ps1 -Engine 'C:\QA\godot.exe'`。脚本在 Program Files 的 GuVolume199 目录创建单独副本，为该路径添加 GuVolume199-Inbound 和 GuVolume199-Outbound 两条持久阻止规则。不会启动引擎，不修改网卡、代理、默认策略或原版编辑器。规则按路径匹配，该副本的所有实例均受影响。程序规则不能覆盖其他进程代发的流量，不作为整机断网证明。

回到普通 PowerShell 执行

```powershell
$exe = Join-Path $env:ProgramFiles 'GuVolume199\Godot-Volume199.exe'
./tests/run_volume_windows.ps1 -Engine $exe -CheckOnly
./tests/run_volume_windows.ps1 -Engine $exe
```

脚本在启动前、运行中和结束时检查生效策略，失败则中止。运行时请勿变更策略，轮询无法消除检查间隔。报告位于打印的临时目录，包含 engine.log、exitcode.txt、逐章 JSON 和起始与动作帧。自动验收后仍需检查战斗画面。

可运行 `./tests/test_volume_firewall.ps1` 测试规则判断，不修改防火墙。卸载时先关闭并删除专用副本，然后管理员确认规则路径后执行 `Remove-NetFirewallRule -Name GuVolume199-Inbound,GuVolume199-Outbound`。保留原版编辑器。
