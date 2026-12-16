# Gloamwatch：最后的灯火

**五分钟，守住最后一束灯火。**

一款使用 Godot 4.8 制作的 2D 生存游戏。你是海岸灯塔最后的守夜人。潮影从海雾中涌来，灵焰会自动追踪它们——但只有你自己能躲过追击，坚持到黎明。

> English version: [README.md](README.md)

**[浏览器直接游玩](https://youkaighost.github.io/gloamwatch/)**

| 守夜开始 | 潮影现身 |
|---|---|
| ![Gloamwatch 标题画面](assets/screenshots/title.png) | ![Gloamwatch 游戏画面](assets/screenshots/gameplay.png) |

![钟鸣者预警射击，环绕余烬守护守夜人](assets/screenshots/bellcaller.png)

## 开始游戏

使用 **Godot 4.8** 打开 `project.godot`，按 **F6**（或 F5 运行整个项目）。

| 按键 | 操作 |
|---|---|
| `W A S D` | 移动 |
| `E` | 灯影步：快速闪避，短暂无敌，有冷却 |
| `空格` | 灯火脉冲：伤害并击退附近潮影 |
| `Shift` + 鼠标 | 优先攻击光标附近的潮影 |
| `Esc` / `P` | 暂停 / 继续 |
| `1` / `2` / `3` | 选择升级 |
| `R` | 重抽当前升级选项（每局一次） |
| `L` | 切换中 / 英文 |
| `M` | 开关音乐 |
| `C` | 胜利后继续进入「无尽守夜」模式 |
| `F11` | 切换全屏 |

灵焰会自动攻击最近的潮影；按住 `Shift` 并指向目标可改变优先级。收集它们留下的余烬，每次升级从三种祝福中选择其一，并在五分钟内活到黎明。最后一段时间，潮渊巨兽「溺亡者」将会现身。

## 游戏特色

- **完整游戏流程：** 标题画面、五分钟生存、升级三选一、暂停、失败和黎明结算。
- **灯影步闪避：** 按 `E` 短暂无敌冲刺，可穿过巨影冲锋和弹幕。
- **无尽守夜模式：** 撑过五分钟获得胜利后，可继续迎接越来越密的潮影与周期性出现的 Boss，并刷新更高分数。
- **八种可叠加升级：** 强化灵焰、攻速、穿透、射程、移动速度、生命值、脉冲范围和环绕余烬。
- **两种一次性进化：** 组合升级等级，解锁「日冕长枪」或「余烬王冠」。
- **每局一次升级重抽：** 在升级三选一界面按 `R` 或点击按钮，重抽全部三个选项。
- **四段潮汐节奏：** 开局适应、压力上升、黑水涌来，最后进入 Boss 战。
- **可读的 Boss 攻击与狂潮：** 「溺亡者」会先预警瞄准射击，并交替释放环形弹幕；半血后进入「狂潮」，弹幕更密、瞄准变为三向散射。
- **敌人各有威胁：** 幽灵群聚、重型巨影预警冲锋、飞蛾侧翼俯冲，钟鸣者远程射击。
- **四种潮影与 Boss：** 幽灵、重型巨影、迅捷飞蛾、远程钟鸣者，以及潮渊巨兽「溺亡者」。
- **原创视觉：** 角色、海岸竞技场、特效和图标均由项目程序绘制，不依赖来源不明的素材包。
- **原创合成音频：** 环境音乐和音效可通过 `tools/generate_audio.py` 重新生成。
- **中英双语界面：** 默认中文，可随时切换英文。
- **持久化设置：** 可在标题或暂停界面调整环境音乐与战斗音效音量。
- **灯塔徽章：** 七枚本地持久化成就，覆盖初见黎明、无伤守夜、击败 Boss、两种进化与无尽守夜里程碑，解锁时会弹出即时提示。
- **本地纪录：** 最佳生存时间与得分保存在 `user://gloamwatch.cfg`。

## 运行和测试

```sh
# 在有图形界面的电脑上运行游戏
godot --path .

# 在服务器上导入 / 检查项目
godot-headless --path . --editor --quit

# 运行无头玩法烟测
godot-headless --path . --script res://tests/smoke_test.gd

# 用确定性的测试玩家模拟完整五分钟
godot-headless --path . --script res://tests/full_run_test.gd
```

无头烟测会检查设置、移动、灯影步、脉冲、环绕余烬、巨影冲锋、飞蛾俯冲、钟鸣者预警、进化条件与效果、Boss 狂潮攻击、无尽模式、暂停/继续和胜利结算。完整跑局测试会用可复现的 Bot 跑过全部潮汐阶段，并检查所有预警攻击。GitHub Actions 会自动运行两项测试。

## 目录结构

```text
scenes/main.tscn          主场景
scripts/main.gd           游戏状态、刷怪、计分、升级和纪录
scripts/game_world.gd     竞技场、敌人/拾取物/弹体模拟和特效
scripts/player.gd         守夜人移动、自动索敌、脉冲和环绕余烬
scripts/shadow_enemy.gd   幽灵、巨影、飞蛾和溺亡者
scripts/hud.gd            手绘式中英双语界面
assets/audio/             合成音乐和音效
assets/fonts/             Noto Sans SC（SIL 开源字体许可）
assets/screenshots/       标题和游戏截图
tools/generate_audio.py   重新生成原创 WAV 文件
tests/smoke_test.gd       无头玩法烟测
tests/full_run_test.gd    五分钟确定性 Bot 跑局
```

## 许可

游戏代码和原创素材采用 [MIT 许可](LICENSE)。随附的 Noto Sans SC 字体单独采用 [SIL Open Font License](assets/fonts/OFL.txt)，详见[字体说明](assets/fonts/README.md)。
