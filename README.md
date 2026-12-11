# 金庸群侠世界 · Jinyong World

基于 **Flutter + Flame** 的本地单机武侠 RPG：点选大地图上的地点，进入场景访问人物与事件，通过对话选择和自动战斗推进江湖故事。

当前阶段为**项目初始化与交互原型**。十四天书、完整人物阵容、立绘和 Overlay 内容包是后续目标；原型使用少量样本事件验证玩法与架构。

## 当前原型

- 4 个地点、6 个事件和 1 场自动战斗，内容来自 `assets/content/prologue.json`。
- 地点区分尚未发现、已知但锁定、可访问；场景事件按世界状态更新。
- 客栈中的两种选择影响古祠后续事件；战败可以回村休整后重试。
- 三种战前方针、自动战报、加速与直接查看结果。
- 手动本地存读档，保留规则状态、随机数状态和所选作战方针。

这是一段原创机制样本，用于验证交互与内核，尚未实现某一本天书的完整改编。

## 已确认的玩法

- 保留大地图；点选可访问地点后直接到达，不使用角色自由行走或格子寻路。
- 进入地点场景后，选择可访问的人物、设施或事件进行交互。
- 战斗自动执行；玩家通过少量战前配置与剧情选择影响结果。
- 纯本地单机，游戏运行不依赖服务器或大模型。
- 剧情与角色采用声明式内容；规则内核使用不可变状态与纯函数归约。

## 开发运行

开发基线为 **Flutter 3.50.0 / Dart 3.14.0 / Flame 1.38.2**，Flutter 版本记录在 `.flutter-version`。先运行 `flutter doctor` 检查环境。当前提供 Web 入口，Android、iOS、桌面原生 runner 与平台适配后续补齐。

项目采用与 `gsmlg-app/flutter-app-template` 相同的根应用与分类子包结构，使用 **Melos 8.10.0 + Dart Pub workspace**。在仓库根目录运行：

```sh
dart run melos run prepare
flutter run -d chrome
```

`prepare` 依次安装工作区依赖、检查工作区结构并校验运行时内容。只需安装依赖时可运行 `dart run melos bootstrap`。

统一检查与构建：

```sh
dart run melos run format-check
dart run melos run analyze
dart run melos run test
dart run melos run validate-content
dart run melos run verify-workspace
dart run melos run build:web
```

依赖版本以根 `pubspec.yaml` 和唯一的根 `pubspec.lock` 为准。Melos 配置内嵌根 `pubspec.yaml`，根应用也参与分析和测试。`build:web` 使用 release 构建并包含本地渲染器资源，产物位于 `build/web/`。

GitHub Actions 使用这些工作区命令执行结构与内容校验、格式检查、静态分析、行为测试和 Web 构建，并保存可下载的构建产物。CI 从固定 Flutter 标签安装 SDK；在自动化环境使用 `CI=true`。各次提交的实际验证结果以 CI 记录为准。

原型随包提供覆盖当前中文内容的字体子集，Web 构建使用本地渲染器资源。新增文字时按 [字体说明](docs/font-assets.md) 更新子集。Web 仍需通过本地或静态 HTTP 服务加载；当前未实现离线安装／PWA 缓存。

## 项目结构

| 路径 | 职责 |
| --- | --- |
| `lib/main.dart`、`lib/app.dart` | 根 Flutter 应用启动、主题与依赖装配 |
| `lib/bootstrap.dart`、`lib/screens/game/` | 加载应用内容、组合地图与事件页面 |
| `app_lib/game_core/` | `app_game_core`：纯 Dart 内容模型、状态归约和确定性自动战斗 |
| `app_lib/game_storage/` | `app_game_storage`：存档编码与本地持久化 |
| `app_lib/game_engine/` | `app_game_engine`：Flame 大地图绘制与点选输入 |
| `app_widget/game/` | `app_game_widget`：战报对话框等可复用 Flutter 界面 |
| `app_bloc/`、`app_form/`、`app_plugin/` | 与模板一致的分类预留；当前仅有说明，未创建包 |
| `assets/content/` | 声明式样本内容 |
| `app_lib/game_core/test/` | 纯 Dart 规则测试与固定测试夹具 |
| `test/` | 使用实际应用内容的完整交互流程测试 |
| `tool/` | 内容与工作区结构校验等开发工具 |
| `docs/` | 设计、接口约定和后续开发范围 |

UI 和 Flame 组件向内核提交动作，再根据返回状态展示结果；它们不直接改变规则状态。战斗计算与战报播放分离，播放速度不影响结算结果。应用继续从 `assets/content/prologue.json` 加载内容，使用 `jinyong_world.save.v1` 读写存档；目录拆分不改变这些兼容性约定。

## 设计与开发

- [当前设计与范围](docs/design.md)：已确认玩法、架构边界和待定内容。
- [Melos 工作区](docs/workspace.md)：模板对齐、依赖方向、迁移对照和新增包步骤。
- [开发路线图](docs/roadmap.md)：分阶段目标与验收条件。
- [原始设计总纲](docs/original-design.md)：原附件的完整原文，供内容规划参考。
- [内核接口](docs/core-api.md)：内容、状态、动作与自动战斗结果。
- [开发约束](AGENTS.md)：后续人工与 Agent 开发共同遵循的规则。

原始总纲中关于移动、战斗及技术选型的描述，以当前设计中记录的后续确认要求为准。
