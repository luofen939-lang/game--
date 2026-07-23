# 更新日志

## v0.3-playtest · 2026-07-12

### 新增

- 42个原创程序化试玩音频：3首音乐、6个环境循环、33个角色/UI音效。
- 可重复生成全部音频的 `tools/generate_demo_audio.py`。
- `AudioManager`：菜单/正常/紧张音乐状态、角色/UI音效池、区域环境音交叉淡入。
- `TutorialService`、`TutorialDirector`、6个教学数据资源和动态按键提示。
- `CheckpointManager`：双人激活、剩余时间与关键机关快照、掉坑救援。
- 暂停和失败界面的“从最近检查点继续”，以及长按T防软锁恢复。
- `PlaytestLogger`：匿名事件JSON和Markdown试玩摘要。
- 试玩指南、观察表、14题问卷和证据驱动平衡记录。
- macOS试玩导出预设。

### 调整

- 音频总线扩展为 `Master/Music/SFX/CharacterSFX/EnvironmentSFX/UI`。
- 原 `EffectManager` 音效调用委托给统一音频管理器。
- 环境音继续按六个真实关卡区域切换。
- 单角色掉出地图时不再仅依赖角色自身出生点，而由检查点救援统一清理状态。

### 未调整

- 因没有真实试玩数据，本版未调整关卡几何、技能力度和15分钟倒计时。
