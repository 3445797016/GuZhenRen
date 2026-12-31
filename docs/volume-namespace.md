# 普通用户的 Linux 离线验收

在允许非特权用户命名空间的 Linux 上，用普通用户在已导入资源的项目根目录运行 `python3 tests/run_volume_namespace.py`。需要本地 Python 3、Pillow、util-linux 的 unshare、Godot 4.8（命令名 godot）、Xvfb、xvfb-run、xauth、Mesa 软件 OpenGL 和中文字体。不会安装软件、修改宿主网络或调用管理员权限。Windows 不能直接运行这个入口。

启动器为本次验收的 Godot、虚拟显示和辅助进程新建网络命名空间。先检查命名空间标识、回环设备和路由，再运行引擎。隔离范围是网络接口，不能隔离宿主文件或所有本地套接字。只用于可信的本地项目。内核限制或依赖缺失时退出，不回退到宿主网络。

报告目录在启动时打印，请及时保存。每次收到 PASS 后检查对应存档游标、两帧解码和图像差异。首个失败会被记录，继续收集后续引擎输出，结束时再次检查完整日志、199 份存档、398 张图和结局标记。自动检查不能评判整段动画和对白。可用 `python3 tests/test_volume_namespace.py` 独立测试隔离判定逻辑。
