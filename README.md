# 金庸群侠世界 · Jinyong World

基于 **Flutter + Flame** 的本地单机武侠 RPG：点选大地图上的地点，进入场景访问人物与事件，通过对话选择和自动战斗推进江湖故事。

当前可运行内容是**序章交互原型**。内容创作已按十四条天书故事线和统一角色包组织；这些设计包处于 `draft`，完整剧情、其余角色设定与 Overlay 运行能力逐步补齐。主角创建、男女立绘与家中首场景已接入序章。

## 当前原型

- 5 个地点、8 个事件和 1 场自动战斗，内容来自 `assets/content/prologue.json`。
- 启动显示“新游戏”“继续游戏”“角色浏览”“退出”四项主菜单，无存档时“继续游戏”不可用。
- “新游戏”进入创建角色画面，可调整姓名、男女、出身、四种发式，以及发色、肤色、外袍、内衫、披巾五组颜色。
- 男女各四幅[水墨半身立绘](docs/player-art.md)，选项即时预览。外观与出身目前不改变战斗数值。
- 点击“进入江湖”保存初始角色，直接进入主角的家“竹溪小筑”。书案读信、卧榻休息、人物换装、出门前往溪山村均可交互。
- 地点区分尚未发现、已知但锁定、可访问；场景事件按世界状态更新。
- 客栈中的两种选择影响古祠后续事件；战败可以回村休整后重试。
- 三种战前方针、自动战报、加速与直接查看结果。
- 单槽本地存读档，保留主角配置、规则状态、随机数状态和作战方针。“继续游戏”从本机读取并直接进入保存的场景，新建角色覆盖前需确认。创建时自动写入，其后通过“保存进度”或“保存并退出”写入，不按每次行动自动保存。“保存并退出”返回主菜单。
- “角色浏览”只读展示本机角色与男女共八套预设，不更改存档。
- “退出”在 Web 中进入结束页，可关闭标签或返回主菜单。无账号登录流程，进入世界与继续游戏均在本机完成。

这是一段原创机制样本，用于验证交互与内核，尚未实现某一本天书的完整改编。

## 故事与角色内容

十四本天书各有一个 `app_lib/story_<slug>/` 内容包，保存本线清单、设计蓝图和引用声明。全部角色设计集中在 `app_lib/game_characters/`，故事通过稳定的角色 ID 引用人物。角色包已收录原设计明确的 54 个名录条目，含一个可选系统形象；主角的叙事与美术设计见包内 `lib/content/character-design.md`，其余人设、数值和资产仍需逐项完成。主角每局的可变配置由独立纯 Dart 包 `app_lib/game_player/` 承载，保持 `character.player` 身份唯一。

各线在同一世界中交织：地点与角色身份共享，本线进度私有，跨书影响通过公开成果和全局状态表达。十四个故事包与统一角色包仅供开发期创作和校验，游戏仍加载序章内容。目录、包职责和后续接入契约见[故事包与角色包设计](docs/story-packages.md)。

## 已确认的玩法

- 保留大地图；点选可访问地点后直接到达，不使用角色自由行走或格子寻路。
- 进入地点场景后，选择可访问的人物、设施或事件进行交互。
- 战斗自动执行；玩家通过少量战前配置与剧情选择影响结果。
- 纯本地单机，游戏运行不依赖服务器或大模型。
- 剧情与角色采用声明式内容；规则内核使用不可变状态与纯函数归约。
- 十四天书对应十四个故事内容包；角色定义统一管理，动态人物状态由全局规则状态保存。

## 开发运行

开发基线为 **Flutter 3.50.0 / Dart 3.14.0 / Flame 1.38.2**，Flutter 版本记录在 `.flutter-version`。先运行 `flutter doctor` 检查环境。当前支持 Web 和 macOS。

项目采用与 `gsmlg-app/flutter-app-template` 相同的根应用与分类子包结构，使用 **Melos 8.10.0 + Dart Pub workspace**。在仓库根目录运行：

```sh
dart run melos run prepare
flutter run -d macos
```

如需在 Chrome 中运行，使用 `flutter run -d chrome`。

`prepare` 负责依赖安装，以及工作区结构、序章运行内容和故事包声明校验。只需安装依赖时可运行 `dart run melos bootstrap`。

统一检查与构建：

```sh
dart run melos run format-check
dart run melos run analyze
dart run melos run test
dart run melos run validate-content
dart run melos run validate-story-packages
dart run melos run verify-workspace
dart run melos run build:web
```

依赖版本以根 `pubspec.yaml` 和唯一的根 `pubspec.lock` 为准。Melos 配置内嵌根 `pubspec.yaml`，根应用也参与分析和测试。`build:web` 使用 release 构建并包含本地渲染器资源，产物位于 `build/web/`。

GitHub Actions 使用这些工作区命令执行结构与内容校验、格式检查、静态分析、行为测试和 Web 构建，并保存可下载的构建产物。CI 从固定 Flutter 标签安装 SDK；在自动化环境使用 `CI=true`。各次提交的实际验证结果以 CI 记录为准。

原型随包提供覆盖界面、内容和允许输入姓名字符的字体子集，Web 构建使用本地渲染器资源。新增文字时按 [字体说明](docs/font-assets.md) 更新子集。Web 仍需通过本地或静态 HTTP 服务加载；当前未实现离线安装／PWA 缓存。

## 项目结构

| 路径 | 职责 |
| --- | --- |
| `lib/main.dart`、`lib/app.dart` | 根 Flutter 应用启动、主题与依赖装配 |
| `lib/bootstrap.dart`、`lib/screens/player/`、`lib/screens/game/` | 加载内容与美术资源，组合主菜单、创建角色、只读浏览、地图与场景页面 |
| `app_lib/game_player/` | `app_game_player` 主角配置、外观选项、校验与称谓渲染，纯 Dart |
| `app_lib/game_core/` | `app_game_core`：纯 Dart 内容模型、状态归约和确定性自动战斗 |
| `app_lib/game_storage/` | `app_game_storage`：存档编码与本地持久化 |
| `app_lib/game_engine/` | `app_game_engine`：Flame 大地图绘制与点选输入 |
| `app_widget/game/` | `app_game_widget`：战报对话框等可复用 Flutter 界面 |
| `app_lib/story_<slug>/` | 十四个 `app_story_<slug>` 故事创作包：清单、蓝图与引用声明 |
| `app_lib/game_characters/` | `app_game_characters`：所有角色的统一名录与设计 |
| `app_bloc/`、`app_form/`、`app_plugin/` | 与模板一致的分类预留；当前仅有说明，未创建包 |
| `assets/content/` | 声明式样本内容 |
| `assets/player/`、`assets/scenes/`、`shaders/` | 主角立绘图集、场景与标题美术、运行时染色着色器 |
| `app_lib/game_core/test/` | 纯 Dart 规则测试与固定测试夹具 |
| `test/` | 使用实际应用内容的完整交互流程测试 |
| `tool/` | 内容与工作区结构校验等开发工具 |
| `docs/` | 设计、接口约定和后续开发范围 |

UI 和 Flame 组件向内核提交动作，再根据返回状态展示结果；它们不直接改变规则状态。战斗计算与战报播放分离，播放速度不影响结算结果。应用继续从 `assets/content/prologue.json` 加载内容，使用 `jinyong_world.save.v1` 读写存档；存档信封与规则格式均保持 v1。旧存档缺少 `player` 时补上默认主角，保留原地点与进度，存在但无效的主角数据明确报错。

工作区共 21 个成员，包括根应用、4 个规则／基础设施／展示包、1 个主角配置包、14 个故事包和 1 个角色设计包。十五个内容创作包通过根开发依赖供校验工具使用，其草稿清单尚未进入运行装配。主角立绘由根应用显式打包。

## 设计与开发

- [当前设计与范围](docs/design.md)：已确认玩法、架构边界和待定内容。
- [Melos 工作区](docs/workspace.md)：模板对齐、依赖方向、迁移对照和新增包步骤。
- [故事包与角色包设计](docs/story-packages.md)：十四条故事线、角色唯一来源、共享状态与内容版本。
- [开发路线图](docs/roadmap.md)：分阶段目标与验收条件。
- [原始设计总纲](docs/original-design.md)：原附件的完整原文，供内容规划参考。
- [内核接口](docs/core-api.md)：内容、状态、动作与自动战斗结果。
- [开发约束](AGENTS.md)：后续人工与 Agent 开发共同遵循的规则。

原始总纲中关于移动、战斗及技术选型的描述，以当前设计中记录的后续确认要求为准。
