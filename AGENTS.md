# 《牛马上班记》工程协作约定

本项目使用 Godot 4.7 与 GDScript。启动场景为 `res://scenes/ui/MainMenu.tscn`，第一关入口为 `res://scenes/Main.tscn`，实际关卡为 `res://scenes/Level01.tscn`。

开始修改前必须阅读与任务相关的 `docs/` 文档，至少检查 `DEVELOPMENT_STATUS.md`、`TECHNICAL_ARCHITECTURE.md` 和 `CHANGELOG.md`。

## 不可破坏的约束

- Horse/Cow继续使用 `CharacterBody2D`，视觉动画不得缩放碰撞体。
- 不擅自改变顶飞、后踢、绳索、冲撞和15分钟倒计时规则；平衡修改必须有真实试玩证据。
- 音频资源缺失时安全静默，不虚构资源路径或版权来源。
- 不编造真人试玩反馈；日志、观察记录和问卷必须区分客观数据、主观反馈和推断。
- UI使用容器和锚点；玩法世界和HUD保持分层。
- 关键机关如需支持检查点，必须实现检查点状态协议。

## 修改后验证

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --editor --quit
for test in tests/*_smoke.gd; do
  /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script "$test"
done
```

涉及视觉UI时还需进行1280×720窗口渲染检查。涉及导出时必须报告真实模板与签名状态。
