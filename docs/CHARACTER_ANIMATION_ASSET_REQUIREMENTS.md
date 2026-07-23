# 《牛马上班记》角色动画素材规范

## 当前接入状态

项目暂无正式马、牛精灵图。当前使用 `Polygon2D` 占位角色和运行时 `AnimationPlayer` 动画，所有动画状态、优先级和技能信号已接入。

正式素材建议使用 `AnimatedSprite2D + SpriteFrames`。粒子、形变、拖尾和震动仍由现有反馈系统处理。

## 通用制作规范

- 建议单帧画布：`128 × 128 px`。若需要更大动作范围，可统一使用 `160 × 160 px`，不要混用画布尺寸。
- 角色视觉高度建议：马 `72–88 px`，牛 `76–92 px`。
- 锚点：水平居中，垂直位于脚底上方。所有帧脚底基准线必须一致。
- 默认绘制方向：面向右。左向统一使用 `AnimatedSprite2D.flip_h`，不制作重复左向图集。
- 建议为非像素手绘素材保留线性过滤；若最终采用像素风，在纹理 Import 中关闭 Filter 并使用整数缩放。
- 导出应使用透明背景 PNG，色彩空间使用 sRGB。
- 不在精灵帧中绘制命中粒子、烟尘、震动或拖尾，避免和反馈系统重复。

## 马动画清单

| 动画名 | 建议帧数 | 建议帧率 | 循环 | 制作重点 |
|---|---:|---:|:---:|---|
| `idle` | 6–8 | 8 fps | 是 | 呼吸、耳朵或尾巴小幅动作 |
| `run` | 8–10 | 12–16 fps | 是 | 轻快、四肢节奏清楚 |
| `jump_start` | 3–4 | 16 fps | 否 | 压低后蹬离地面 |
| `rise` | 3–4 | 8 fps | 是 | 上升拉伸姿态 |
| `fall` | 3–4 | 8 fps | 是 | 下落、四肢稍张开 |
| `land` | 4 | 16 fps | 否 | 轻压缩与恢复 |
| `heavy_land` | 5–6 | 16 fps | 否 | 更夸张的下蹲和回弹 |
| `kick_windup` | 3 | 20 fps | 否 | 身体前倾、后腿蓄力 |
| `kick_active` | 3–4 | 24 fps | 否 | 后腿瞬间踢出，轮廓清楚 |
| `kick_recover` | 3 | 18 fps | 否 | 快速收腿 |
| `rope_deploy` | 5–6 | 16 fps | 否 | 拿出并抛下绳索 |
| `rope_hold` | 4–6 | 8 fps | 是 | 保持绳索受力姿态 |
| `launched` | 3–4 | 20 fps | 否 | 被牛角顶起的惊讶瞬间 |
| `airborne_hit` | 6–8 | 12 fps | 是 | 空中摆动、四肢失控 |
| `stunned` | 5–6 | 10 fps | 是 | 短暂晕眩或后仰 |
| `victory` | 8–12 | 12 fps | 是 | 打卡成功庆祝动作 |

## 牛动画清单

| 动画名 | 建议帧数 | 建议帧率 | 循环 | 制作重点 |
|---|---:|---:|:---:|---|
| `idle` | 6–8 | 6–8 fps | 是 | 稳重呼吸、鼻子或耳朵动作 |
| `run` | 8–10 | 10–14 fps | 是 | 踏地沉重，身体起伏大于马 |
| `jump_start` | 3–4 | 14 fps | 否 | 先沉下再离地 |
| `rise` | 3–4 | 8 fps | 是 | 上升姿态 |
| `fall` | 3–4 | 8 fps | 是 | 重心向下 |
| `land` | 4–5 | 14 fps | 否 | 比马更沉的落地 |
| `heavy_land` | 6–8 | 16 fps | 否 | 强烈压缩和回弹 |
| `horn_charge` | 3–4 | 18 fps | 否 | 低头、牛角指向明确 |
| `horn_attack` | 3–4 | 24 fps | 否 | 向前上方顶出 |
| `horn_recover` | 3 | 18 fps | 否 | 快速回到站立 |
| `charge_start` | 3–4 | 18 fps | 否 | 前倾、蹄子蓄力 |
| `charge_loop` | 6–8 | 16 fps | 是 | 低头疾跑、踏地强 |
| `charge_impact` | 4–5 | 20 fps | 否 | 成功撞击后的顶住姿态 |
| `wall_hit` | 5–6 | 16 fps | 否 | 撞墙后压扁和短暂后仰 |
| `kicked` | 3–4 | 20 fps | 否 | 被马踢中的夸张表情 |
| `airborne_hit` | 6–8 | 12 fps | 是 | 空中翻滚和慌张四肢 |
| `rope_grab` | 3–4 | 16 fps | 否 | 双手/前蹄抓住绳索 |
| `rope_climb` | 6–8 | 10–12 fps | 是 | 上下交替用力，可在停止爬行时降速 |
| `rope_exit` | 4–5 | 16 fps | 否 | 翻上平台并站稳 |
| `stunned` | 5–6 | 10 fps | 是 | 晕眩、耳朵下垂 |
| `victory` | 8–12 | 10–12 fps | 是 | 稳重但搞笑的庆祝 |

## 文件和 Sprite Sheet 命名

推荐资源路径：

```text
assets/characters/horse/horse_frames.tres
assets/characters/horse/horse_sheet.png
assets/characters/cow/cow_frames.tres
assets/characters/cow/cow_sheet.png
```

若每个动画单独图片：

```text
horse_idle_00.png
horse_idle_01.png
horse_kick_active_00.png
cow_horn_attack_00.png
cow_rope_climb_00.png
```

若使用统一 Sprite Sheet：

- 每行只放一个动画。
- 帧宽、帧高和帧间距全部一致。
- 按上方动画清单顺序排列。
- 左上角是第 0 帧，同行从左向右播放。
- 空白单元保持全透明，不填入占位颜色。

## 正式素材替换步骤

1. 为马和牛分别创建 `SpriteFrames` 资源，动画名必须与本文档完全一致。
2. 将资源分别赋给 `Horse/Cow/Visual/FeedbackRoot/FacingRoot/AnimationRoot/AnimatedSprite2D`。
3. 确认每个动画存在且至少有一帧。控制器会自动显示 `AnimatedSprite2D` 并隐藏 Polygon2D 占位图形。
4. 设置 `AnimatedSprite2D.position` 调整精灵脚底与现有碰撞体底部对齐。不修改 `CollisionShape2D`。
5. 在 `CharacterAnimationPreview.tscn` 中遍历所有动画，检查锚点、转向、循环和速度。
6. 运行 Level01，检查技能判定和视觉时序。动画不得修改角色根节点或碰撞体的缩放。

## 变换层职责

```text
CharacterBody2D             物理、碰撞、技能判定
└─ Visual
   └─ FeedbackRoot        形变、受击旋转
      └─ FacingRoot        占位 Polygon 转向；正式精灵改用 flip_h
         └─ AnimationRoot  AnimationPlayer 姿态动画
```

三层不要混用属性，可避免形变、旋转和动画中断后留下永久变换。
