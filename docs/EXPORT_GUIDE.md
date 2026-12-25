# 《蛊途》导出与双端打包指引（Godot 4.7.2）

本项目使用 **Godot `4.7.2-stable`** + **`gl_compatibility`** 渲染器 + **零外部音频依赖（纯代码合成 PCM `AudioStreamWAV`）**，基准分辨率 `1280×720`，拉伸模式 `canvas_items` + `expand`（自适应 16:9 / 20:9 等宽屏与手机比例）。

> 注：仓库不预提交未经本地导出模板验证的 `export_presets.cfg`，请在安装对应版本导出模板后按以下步骤在本地导出。

---

## 一、前置准备

1. 安装 **Godot `4.7.2-stable`**（须与项目锁定版本一致）。
2. 打开编辑器 → `编辑器 (Editor)` → `管理导出模板 (Manage Export Templates)` → 下载并安装 **`4.7.2.stable`** 模板。
3. 先执行一次资源导入与测试校验：
   ```bash
   godot --headless --path . --import
   godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
   ```
4. 确认 `project.godot` 主场景为 `res://scenes/lobby/survivor_lobby.tscn`。

---

## 二、Windows 桌面版（`.exe`）

1. `项目 (Project)` → `导出 (Export...)` → `添加...` → 选择 **Windows Desktop**。
2. 推荐设置：
   - **Embed PCK**：开启（生成单个绿色免安装 `.exe`，方便玩家直接下载游玩）。
   - **Architecture**：`x86_64`。
   - **Include Filters**：`*.json`（**非常重要！** 确保 `data/*.json` 全部打入 PCK 包）。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*`（减小成品体积）。
3. 点击 `导出项目 (Export Project)` 生成 `GuZhenRen.exe`。

---

## 三、Android 手机版（`.apk`）

1. 在 `编辑器设置 → 导出 → Android` 配置 JDK 17 与 Android SDK 路径。
2. `项目 → 导出 → 添加...` → 选择 **Android**。
3. 推荐设置：
   - **Orientation**：`Landscape`（横屏，匹配大厅与割草双端操作布局）。
   - **Architectures**：勾选 `arm64-v8a`（如需兼容老旧设备再加 `armeabi-v7a`）。
   - **Include Filters**：`*.json`。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*`。
4. 触控适配说明：
   - 默认开启 **`touch_controls = true`**，左下角 `TouchJoystick` 支持多点触控。
   - 右下角 `交互 · xxx` / `瞄准：自动/手动` 按钮已预留舒适点击热区。
   - 玩家可在大厅「道心石碑」或战斗暂停界面切换显示/隐藏虚拟摇杆。

---

## 四、Web 浏览器版（HTML5）

1. `项目 → 导出 → 添加...` → 选择 **Web**。
2. 推荐设置：
   - **Rendering**：项目已锁定 `gl_compatibility`（WebGL 2.0 兼容性最佳）。
   - **Thread Support**：若托管站点未开启 COOP/COEP 响应头（如 GitHub Pages），请**关闭 Thread Support**（Single-threaded 导出）。
   - **Include Filters**：`*.json`。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*`。
3. 注意事项：
   - 浏览器限制自动播放音频，玩家首次点击按钮/触摸摇杆后程序化音效会自动正常发声。
   - 本地预览请通过 HTTP 服务器打开（如 `python3 -m http.server 8000`），勿直接双击 `index.html`。
