# 技术架构

## 场景流程

```text
MainMenu.tscn
  └─ SceneTransition → Main.tscn (GameManager)
       ├─ Level01.tscn (LongLevel)
       │  ├─ Horse / Cow
       │  ├─ TutorialDirector
       │  ├─ CheckpointManager
       │  ├─ EnvironmentArt / EnvironmentAudio
       │  └─ CompanyArea / SharedCamera
       └─ GameHUD
          ├─ TimerDisplay / TutorialOverlay
          ├─ PauseMenu / SettingsPanel
          └─ ResultOverlay
```

## Autoload

| 名称 | 职责 |
|---|---|
| `SceneTransition` | 唯一场景淡入淡出入口 |
| `EffectManager` | 粒子池、震动和旧音效兼容入口 |
| `AudioManager` | 音乐、音效、环境循环与总线路由 |
| `TutorialService` | 教学完成记录、开关、动态设备提示 |
| `PlaytestLogger` | 匿名会话日志和摘要 |

## 状态职责

- `GameManager`：倒计时、RUNNING/WON/LOST、音乐紧张状态。
- `PlayerBase`：移动、重力、碰撞、合作冲量和通用重置。
- `Horse/Cow`：技能规则和角色专用状态。
- 动画控制器：只处理视觉状态，不修改碰撞或技能力度。
- `CheckpointManager`：安全点、快照、救援和重试。
- `TutorialDirector`：监听技能信号，不接管技能判定。

## 检查点快照协议

需要保存的机关加入 `checkpoint_stateful` 组并实现：

```gdscript
capture_checkpoint_state() -> Dictionary
restore_checkpoint_state(state: Dictionary) -> void
reset_to_initial_state() -> void
```

当前 `PushableObject` 和 `MovingPlatform` 已实现。检查点另存牛马安全位置、剩余时间、绳索/朝向状态。

## 音频资源约定

- `assets/audio/music/<state>.ogg`
- `assets/audio/sfx/<event>.ogg`
- `assets/audio/ambience/<region>.ogg`

资源缺失时不调用不存在路径。循环去重、高频并发限制和场景切换状态均由 `AudioManager` 负责。

## 教学数据

`assets/tutorials/*.tres` 使用 `TutorialData`，包含文案、目标玩家、Input Map动作、世界触发范围、前置ID和完成事件。HUD只负责显示。

## 试玩数据

`PlaytestLogger`仅在带窗口的开发/调试运行中默认开启。每次会话输出 `user://playtests/session_*.json` 和 `_summary.md`，不记录个人信息。
