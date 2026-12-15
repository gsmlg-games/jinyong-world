# Melos 工作区

## 对齐基准

本项目按 [gsmlg-app/flutter-app-template](https://github.com/gsmlg-app/flutter-app-template/tree/5452ab8f17fa1cf090db21f16d3ca630aa2f10f4) 的目录与工作区约定组织，基准提交为 `5452ab8f17fa1cf090db21f16d3ca630aa2f10f4`。主应用位于仓库根，按职责拆出的包放在 `app_lib/`、`app_bloc/`、`app_widget/`、`app_form/` 和 `app_plugin/`。

使用 **Melos 8.10.0 + Dart Pub workspace**：

- 根 `pubspec.yaml` 同时是 Flutter 应用清单、显式 `workspace` 包列表和 `melos` 配置入口；不使用单独的 `melos.yaml`。
- 根应用设置 `melos.useRootAsPackage: true`，参与工作区列表、分析和测试。Melos 默认不包含根包，见[官方配置说明](https://melos.invertase.dev/configuration/overview)。
- 每个子包声明 `resolution: workspace`。内部依赖使用包名和 `any`，由同一工作区解析；不用相对路径拼装依赖。
- 统一使用根 `pubspec.lock`，不提交子包锁文件、临时依赖覆盖或生成的 `.dart_tool/`。
- 开发基线保持 Flutter 3.50.0 / Dart 3.14.0 / Flame 1.38.2；工作区工具通过根依赖固定版本，无需全局安装 Melos。

本次采用模板的组织约定与 Melos 命令方式。模板的原生平台限制、示例业务、Mason 生成器和发布签名流程不属于本游戏的需求。根 `web/` 与当前 Web 支持继续保留；不存在的业务能力不创建占位包。

## 当前成员与依赖方向

工作区共 **21 个成员**，包括根应用、原有四个规则／基础设施／展示包、一个主角配置包、十四个故事创作包和一个统一角色设计包。十四包的完整映射见[故事包与角色包设计](story-packages.md)。

| 路径 | 包名 | 职责 | 内部依赖 |
| --- | --- | --- | --- |
| 仓库根 | `jinyong_world` | 启动、主题、内容加载、依赖装配与应用页面 | 运行依赖五个规则／基础设施／展示／主角包；开发依赖十五个内容创作包 |
| `app_lib/game_player/` | `app_game_player` | 不可变主角配置、创建选项、输入校验、称谓渲染与独立外观随机化 | 无 |
| `app_lib/game_core/` | `app_game_core` | 内容模型、不可变状态、条件求值、动作归约、确定性战斗 | `app_game_player` |
| `app_lib/game_storage/` | `app_game_storage` | 存档编码／解码、本地持久化 | `app_game_core` |
| `app_lib/game_engine/` | `app_game_engine` | Flame 地图与点选展示 | `app_game_core` |
| `app_widget/game/` | `app_game_widget` | 战报对话框等可复用 Flutter 界面 | `app_game_core` |
| `app_lib/story_<slug>/`，共十四包 | `app_story_<slug>` | 各天书的草稿清单、设计蓝图和引用声明 | 无 Dart 运行时依赖；内容通过 ID 引用统一角色与公开事实 |
| `app_lib/game_characters/` | `app_game_characters` | 全部人物的稳定身份、名录与静态设计 | 无 Dart 运行时依赖 |

`app_game_core` 的运行时代码为纯 Dart；存档包、Flame 展示包和 Flutter 组件包可使用各自需要的平台依赖。根应用通过 `lib/main.dart` 启动，在 `lib/app.dart` 装配，在 `lib/bootstrap.dart` 加载根内容资产，在 `lib/screens/player/` 和 `lib/screens/game/` 组合主菜单、创建、只读角色浏览、地图与场景页面。主角配置包保持纯 Dart，Flutter 立绘展示与着色器加载由根应用负责。

十五个内容创作包同样保持纯 Dart。各包的 `lib/<package_name>.dart` 提供 `packageName`、`id`、`manifestUri` 三个定位字段，开发工具由公开入口解析 `lib/content/` 的 JSON 和设计资料。根 `dev_dependencies` 将这些包提供给创作校验工具；目前不在根应用加载链中，也不因加入 workspace 自动成为 Flutter 资源。

子包不能依赖根 `jinyong_world`。跨包导入各包的公开入口，例如 `package:app_game_core/app_game_core.dart`，不越过入口导入另一个包的 `src/`。展示层只提交动作、观察状态和播放战报；持久化由根应用接入，规则包不承担副作用。

故事之间通过内容中的稳定引用与公开事实交织，不互相导入剧情代码。角色静态设计统一归 `app_game_characters`。`app_game_player` 保存玩家的可选配置和校验，不新增另一份主角身份。`GameState.player` 保存每局选择，家中换装通过 `ChangeAppearance` 归约。生死、好感和队伍等完整动态状态仍待接入。

`app_bloc/`、`app_form/`、`app_plugin/` 当前仅有 README，分别预留状态模块、表单组件和原生插件的分类空间。它们不是 workspace 成员，不要求为了目录一致引入 BLoC 或创建空包。

## 统一命令

以下命令均从仓库根运行。自动化环境设置 `CI=true`。

| 命令 | 用途 |
| --- | --- |
| `dart run melos bootstrap` | 解析并安装统一工作区依赖 |
| `dart run melos run prepare` | 安装依赖，校验工作区、序章运行内容与故事包声明 |
| `dart run melos run format` | 格式化应用、包和开发工具 |
| `dart run melos run format-check` | 检查格式，发现差异时返回失败 |
| `dart run melos run analyze` | 依次运行纯 Dart 与 Flutter 分析 |
| `dart run melos run analyze:dart` | 分析纯 Dart 包 |
| `dart run melos run analyze:flutter` | 分析 Flutter 包与根应用 |
| `dart run melos run test` | 依次运行纯 Dart 与 Flutter 测试 |
| `dart run melos run test:dart` | 运行带测试目录的纯 Dart 包测试 |
| `dart run melos run test:flutter` | 运行带测试目录的 Flutter 包与根应用测试 |
| `dart run melos run validate-content` | 校验实际发布内容 `assets/content/prologue.json` |
| `dart run melos run validate-story-packages` | 校验十四个草稿故事包和统一角色包的标识与引用声明 |
| `dart run melos run verify-workspace` | 检查包成员与工作区结构约定 |
| `dart run melos run build:web` | 构建 Web release，包含本地渲染器资源 |

开发应用仍从根目录运行 `flutter run -d chrome`；构建产物仍为 `build/web/`。`prepare` 没有 l10n 或 build_runner 步骤，当前项目没有相应生成需求。未来引入生成器时，应只对实际声明该工具的包执行生成。

## 测试与内容来源

规则包的既有测试放在 `app_lib/game_core/test/engine_test.dart`，使用该包的 `test/fixtures/prologue.json`。固定夹具验证访问条件、分支、确定性战斗、状态不变性和存档兼容等规则行为，不随每次剧情编辑自动替换。完成工作区 bootstrap 后，可以从核心包目录运行 `dart test`。

根 `test/` 验证完整应用流程，继续加载 `assets/content/prologue.json` 中的实际内容；内容校验也检查这份发布资产。固定规则夹具不会在游戏中加载，不能代替运行时内容的验证。

根测试还验证内容创作契约的错误拒绝行为。`validate-story-packages` 检查草稿 schema、故事／天书／角色身份、角色引用与事实声明；地点目前只验证 `location.*` 标识格式，不验证地点存在或事件图连通。它不能替代后续多包装配、状态可达性或实际游玩验收。

Melos 的包命令从各包目录执行，测试和工具必须明确文件来源。新增测试夹具放到所属包中；需要应用资产的流程测试留在根应用，不通过假定当前目录绕过包边界。

## 保持的兼容契约

当前序章入口继续遵循以下约定：

- 运行时内容路径为 `assets/content/prologue.json`，由根应用打包和加载。
- 字体仍位于 `assets/fonts/`，由根应用注册并供 Flutter 和 Flame 共用。
- 本地存档键为 `jinyong_world.save.v1`，应用存档信封版本 `appSaveVersion` 保持 `1`；内部规则状态的格式和内容标识校验继续生效。
- `GameState.player` 为可序列化主角资料。旧 v1 存档未提供该字段时采用默认主角并保留位置与进度，提供无效值时拒绝读取。
- 序章内容版本保持 `jianghu_prologue` v1，新增 `home` 地点与家中事件，不删除或重命名既有 ID。新游戏从家中开始，旧存档仍恢复其保存地点。
- 点选移动、访问条件、纯函数归约、自动战斗结算和战报播放语义保持一致。
- 根 `web/` 和 Web release 构建继续作为当前可运行入口。

主角图集 `assets/player/male.webp` 与 `female.webp` 各含 2×2 个透明半身像，对应四种发式。根 `shaders/portrait.frag` 对发色、肤色、外袍、内衫和披巾独立染色。静态美术设计与资源说明归统一角色蓝图，实际文件由根应用打包。

字体扫描覆盖根 `lib/` 和五类子包的 `lib/`，包括嵌套插件包。规则测试夹具不属于字体输入，详见 [font-assets.md](font-assets.md)。

内容包的公开 Dart 定位信息使用 ASCII；`draft` JSON 和 Markdown 目前是开发期资料，不属于运行时字体输入。正式启用故事前，应显式配置 Flutter 资源及内容加载，并将实际显示的文字加入字体覆盖检查。

## 旧路径迁移对照

| 原路径或职责 | 当前路径 |
| --- | --- |
| `lib/main.dart` 中的启动逻辑 | `lib/main.dart` |
| `lib/main.dart` 中的应用主题与装配 | `lib/app.dart` |
| `lib/infrastructure/local_data.dart` 中的内容加载 | `lib/bootstrap.dart` |
| `lib/core/engine.dart` 公开导出 | `app_lib/game_core/lib/app_game_core.dart` |
| `lib/core/{content,state,reducer,combat}.dart` | `app_lib/game_core/lib/src/` 中的同名文件 |
| `lib/infrastructure/local_data.dart` 中的存档读写 | `app_lib/game_storage/lib/src/local_save.dart` |
| `lib/infrastructure/save_codec.dart` | `app_lib/game_storage/lib/src/save_codec.dart` |
| `lib/game/jianghu_map.dart` | `app_lib/game_engine/lib/src/jianghu_map.dart` |
| `lib/ui/battle_dialog.dart` | `app_widget/game/lib/src/battle_dialog.dart` |
| `lib/ui/game_screen.dart` | `lib/screens/game/game_screen.dart` |
| `test/core/engine_test.dart` | `app_lib/game_core/test/engine_test.dart` |
| 根 `test/game_flow_test.dart` | 保留在根应用测试目录 |
| 根 `assets/`、`web/`、`tool/` | 保留在根目录；工具改用包公开 API |

## 新增包步骤

1. 根据职责选择分类目录，建立真实需要的包。优先明确输入、输出和副作用边界，再决定是否需要 Flutter。
2. 在子包 `pubspec.yaml` 中设置唯一名称、SDK 约束、`publish_to: none` 和 `resolution: workspace`。只声明它直接使用的依赖。
3. 将子包路径加入根 `workspace` 列表，在消费者清单中添加相应包名的 `any` 依赖。不要添加指向仓库根的依赖。
4. 提供 `lib/<package_name>.dart` 公开入口，运行库实现放在 `lib/src/`；内容创作包提供公开定位信息并把设计资料放在 `lib/content/`。按实际行为添加必要测试，纯 Dart 包使用 `test`，Flutter 包使用 `flutter_test`。
5. 运行 `dart run melos run prepare`，用 `dart run melos list` 检查根应用和新包都在预期成员中，然后执行受影响的分析与测试。
6. 提交根锁文件的必要变更，更新本文件的成员表及相应 API 文档。新增运行时文本时按字体说明重建子集。

工作区结构通过不代表玩法已验收。验证结果应结合实际命令、CI 记录和交互检查报告，不从目录结构推导完成状态。
