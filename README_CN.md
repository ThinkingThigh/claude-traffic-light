# Claude 交通灯

一个 macOS 悬浮桌面挂件，将 [Claude Code](https://claude.ai/code) 的工作状态以交通灯的形式可视化展示——瞥一眼屏幕角落，就能知道 Claude 正在做什么，无需盯着终端。

## 状态说明

| 灯光 | 颜色 | 含义 |
|------|------|------|
| 🔴 红灯 | 顶部 | **待处理** — Claude 需要你的注意（有通知） |
| 🟡 黄灯 | 中部 | **思考中** — Claude 正在使用工具 |
| 🟢 绿灯 | 底部 | **空闲** — Claude 正在等待你的下一个指令 |
| ⚫ 灰灯 | 全暗 | **离线** — 状态文件未找到或不可读 |

每个激活状态的灯会根据紧急程度播放动画（空闲时缓慢呼吸，待处理时快速闪烁）。

## 工作原理

Claude Code 在生命周期事件触发时执行 [Hook 脚本](https://docs.anthropic.com/en/docs/claude-code/hooks)。本项目安装一个轻量 Shell 脚本（`update_status.sh`），将状态写入 JSON 文件。macOS 应用使用 `DispatchSourceFileSystemObject` 监听该文件变化，实时更新 UI。

```
Claude Code Hook → update_status.sh → ~/.claude_widget/status.json → SwiftUI 挂件
```

## 环境要求

- macOS 14+
- Xcode 15+（从源码构建时需要）
- Claude Code CLI

## 安装步骤

### 方式 A：下载安装包（推荐）

下载 [ClaudeTrafficLight.dmg](ClaudeTrafficLight.dmg)，打开后将 `ClaudeTrafficLight.app` 拖入 `/Applications` 即可。

### 方式 B：从源码构建

用 Xcode 打开 `ClaudeTrafficLight/ClaudeTrafficLight.xcodeproj`，按 `⌘B` 构建。将生成的 `ClaudeTrafficLight.app` 复制到 `/Applications`。

### 2. 安装 Hook 脚本

```bash
cd ClaudeTrafficLight/ClaudeTrafficLight/Scripts
bash install.sh
```

此脚本会将 `update_status.sh` 复制到 `~/.claude_widget/` 并赋予执行权限。

### 3. 配置 Claude Code Hooks

将 `ClaudeTrafficLight/ClaudeTrafficLight/Scripts/settings_template.json` 的内容合并到你的 `~/.claude/settings.json`：

```json
{
  "hooks": {
    "PreToolUse":    [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh thinking" }] }],
    "PostToolUse":   [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh thinking" }] }],
    "Stop":          [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh idle"     }] }],
    "SubagentStop":  [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh idle"     }] }],
    "Notification":  [{ "matcher": "", "hooks": [{ "type": "command", "command": "~/.claude_widget/update_status.sh pending"  }] }]
  }
}
```

### 4. 启动应用

打开 `ClaudeTrafficLight.app`，屏幕上会出现一个小交通灯挂件，可以拖到任意位置，默认悬浮在所有窗口之上。

## 设置项

点击菜单栏图标可打开菜单，选择 **Settings…** 进入设置：

| 设置项 | 默认值 | 说明 |
|--------|--------|------|
| 挂件大小 | 60 pt | 挂件整体高度 |
| 不透明度 | 100% | 挂件透明度 |
| 灯泡形状 | 圆形 | 圆形或方形灯泡 |
| 动画效果 | 开启 | 呼吸/脉冲动画 |
| 始终置顶 | 开启 | 悬浮于所有窗口之上 |
| 点击穿透 | 关闭 | 忽略鼠标点击事件 |
| 开机自启 | 关闭 | 登录时自动启动 |
| 状态文件路径 | `~/.claude_widget/status.json` | 读取状态的文件位置 |
| 轮询间隔 | 0.5 秒 | 检查文件的频率 |

## 项目结构

```
ClaudeTrafficLight/
├── App/
│   ├── ClaudeTrafficLightApp.swift   # 入口点
│   └── AppDelegate.swift             # 菜单栏与窗口管理
├── Models/
│   ├── WidgetStatus.swift            # WidgetState 枚举与 StatusPayload
│   └── AppSettings.swift             # 持久化用户偏好设置
├── Views/
│   ├── TrafficLightView.swift        # 三灯布局
│   ├── LightBulbView.swift           # 单个带动画灯泡
│   └── SettingsView.swift            # 设置面板
├── Window/
│   ├── FloatingWindowController.swift
│   ├── ClickThroughPanel.swift
│   └── WindowPositionManager.swift
├── Services/
│   ├── StatusFilePoller.swift        # DispatchSource 文件监听
│   └── AutoLaunchService.swift
└── Scripts/
    ├── install.sh                    # 一键安装 Hook 脚本
    ├── update_status.sh              # 由 Claude Code Hooks 调用
    └── settings_template.json       # 合并到 ~/.claude/settings.json 的 Hook 配置
```

## 许可证

MIT
