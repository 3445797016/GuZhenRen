# 《蛊途》导出与双端打包指引（Godot 4.7.2）

本项目使用 **Godot `4.7.2-stable`** + **`gl_compatibility`** 渲染器 + **零外部音频依赖（纯代码合成 PCM `AudioStreamWAV` 与循环环境底声）** + **内嵌开源思源黑/宋体精简子集（约 `2.4 MB`，`SIL OFL-1.1`）**，基准分辨率 `1280×720`，拉伸模式 `canvas_items` + `expand`（自适应 `16:9` / `20:9` 等宽屏与手机比例）。

> 注：仓库不预提交本地 `export_presets.cfg`；推送 `v*` 标签会自动触发 GitHub Actions [release-windows.yml](../.github/workflows/release-windows.yml) 执行全量 GUT 门禁、无源码 PCK 冒烟并发布单文件 Windows 测试版。

---

## 一、前置准备

1. 安装 **Godot `4.7.2-stable`**（须与项目锁定版本一致）。
2. 打开编辑器 → `编辑器 (Editor)` → `管理导出模板 (Manage Export Templates)` → 下载并安装 **`4.7.2.stable`** 模板。
3. 若近期新增大量中文文案，先重建精简字体子集（依赖 `python3-fonttools`）：
   ```bash
   /usr/bin/python3 tools/subset_font.py
   ```
4. 执行资源导入与全量回归校验：
   ```bash
   godot --headless --path . --import
   godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
   ```
5. 确认 [project.godot](../project.godot) 主场景为 `res://scenes/village/guyue.tscn`，图标为 `res://assets/art/app_icon.png`，默认字体为 `res://assets/fonts/noto_sans_sc_subset.otf`。

---

## 二、Windows 桌面版（`.exe`）

### 方式 A：GitHub Actions 自动发布（推荐）
直接推送语义化标签（例如 `git tag -a v0.4.0-alpha -m "..." && git push origin v0.4.0-alpha`），CI 会自动运行 GUT 回归、导出 `GuZhenRen_<tag>.exe`、执行 `/tmp` 无源码 PCK 冒烟并上传至 [GitHub Releases](https://github.com/3445797016/GuZhenRen/releases)。

### 方式 B：本地手动导出
1. `项目 (Project)` → `导出 (Export...)` → `添加...` → 选择 **Windows Desktop**。
2. 推荐设置：
   - **Embed PCK**：开启（生成单个绿色免安装 `.exe`，方便玩家直接下载游玩）。
   - **Architecture**：`x86_64`。
   - **Include Filters**：`*.json,*.gdshaderinc`（**必须配置！** 确保全部 27 份 `data/*.json` 与着色器公共头文件打入 PCK 包）。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*,build/*,*.md`（减小成品体积）。
3. 点击 `导出项目 (Export Project)` 生成 `build/GuZhenRen_v0.4.exe`（当前约 `204 MB`，已含 Lossy WebP 背景瘦身与双内嵌中文字体）。
4. 发布前建议在 `/tmp` 无源码环境以 `linux_release.x86_64` 同名搭配 `.pck` 做冒烟检查（Godot 发布模板不支持 `--main-pack` 路径覆盖）。

---

## 三、Android 手机版（`.apk`）

1. 在 `编辑器设置 → 导出 → Android` 配置 JDK 17 与 Android SDK 路径。
2. `项目 → 导出 → 添加...` → 选择 **Android**。
3. 推荐设置：
   - **Orientation**：`Landscape`（横屏，匹配山寨与 3D 兽潮双端操作布局）。
   - **Architectures**：勾选 `arm64-v8a`（如需兼容老旧设备再加 `armeabi-v7a`）。
   - **Include Filters**：`*.json,*.gdshaderinc`。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*,build/*,*.md`。
4. 触控与性能适配说明：
   - 左下角 `TouchJoystick` 支持多点触控（桌面可在「Esc → 设置」手动开关，触屏设备默认开启）。
   - `F1` 键位速查卡、右上功能列与底部交互键均适配 `1280×720`、`1920×1080` 与 `2400×1080`（`expand`）比例；大尺寸不透明背景已转为 Lossy WebP 且五域图集采用懒加载。
   - 真 2.5D 战斗关闭全部实时阴影、使用 `ALPHA_CUT_DISCARD` 纸片人 Billboard 与单 pass 2D 投影血条；水墨微尘绘制控制在单 pass 26 颗几何光点。

---

## 四、Web 浏览器版（HTML5 / WebGL 2.0）

1. `项目 → 导出 → 添加...` → 选择 **Web**。
2. 推荐设置：
   - **Rendering**：项目已锁定 `gl_compatibility`（WebGL 2.0 兼容性最佳）。
   - **Thread Support**：若托管站点未开启 COOP/COEP 响应头（如 GitHub Pages），请**关闭 Thread Support**（Single-threaded 导出）。
   - **Include Filters**：`*.json,*.gdshaderinc`。
   - **Exclude Filters**：`tests/*,tools/*,addons/gut/*,docs/*,build/*,*.md`。
3. 注意事项：
   - 浏览器限制自动播放音频，玩家首次点击按钮/触摸摇杆后程序化音效与循环环境音会自动发声。
   - 内嵌思源中文字体子集保证了无本地中文字体的 Linux/Web 环境下仍零缺字渲染。
   - 本地预览请通过 HTTP 服务器打开（如 `python3 -m http.server 8000`），勿直接双击 `index.html`。

---

## 五、存档与故障排查

- **默认存档目录（Windows）**：`%APPDATA%\Godot\app_userdata\蛊途\`
  - 槽 1（兼容旧版）：`guyue_walk_v1.json`
  - 槽 2 / 槽 3：`guyue_walk_slot2.json`、`guyue_walk_slot3.json`
  - 每次覆盖前自动校验并滚动备份 `.bak1` / `.bak2`，标题页可直接恢复或点击「复制诊断摘要」反馈问题。
