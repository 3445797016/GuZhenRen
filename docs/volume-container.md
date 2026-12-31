# 第一卷离线图形验收

在已导入本分支资源的项目根目录运行 `python tests/run_volume_container.py godot-qa:4.8`。主机需有 Python 3、Pillow 和本地 Docker Linux 容器服务。Windows 端使用 docker_engine 命名管道，Linux 端使用 /var/run/docker.sock。请预装可信的本地镜像，可将命令中的镜像名换成本机标签。镜像需提供 /bin/sh、常用 Unix 工具、godot 4.8 图形版、Xvfb、xvfb-run、xauth、Mesa 软件 OpenGL 和中文字体。脚本不会拉取镜像。

每次运行会打印新的临时报告目录。引擎在独立网络命名空间内运行，启动前要求只有回环接口且 IPv4 路由表为空。项目副本只读，测试用户目录在内存中。没有容器环境时会退出。

报告包含 version.txt、engine.log、exitcode.txt 和 frames 目录。请在清理临时目录前保存报告。可用 `python tests/verify_offline_qa.py 报告目录` 重新检查。该校验也需要 Pillow。

逐章对照 001_start.jpg 和 001_action.jpg 至 199_start.jpg 和 199_action.jpg，查看人物遮挡、目标方向、技能与受击反馈。自动测试直接驱动游戏逻辑并读取存档，两帧差异只能证明画面发生变化，无法判断完整演出质量。报告和进度文件仅保留在本机。
