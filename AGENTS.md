# 开发约束

## 项目目标与指令优先级

本项目是 Flutter + Flame 本地单机武侠 RPG。先阅读 `docs/design.md`、`docs/roadmap.md` 以及本次任务涉及的接口和代码。

用户当前任务与后续明确要求优先于仓库文档。`docs/original-design.md` 保存历史原稿；其自由探索表现、逐回合选招等旧描述不能覆盖用户后来确认的点选探索与全自动战斗。发现设计冲突时，明确指出并按已确认要求处理，不自行改变整个游戏方向。

保持以下产品约束：

- 玩家点选大地图上的可访问地点，直接进入地点场景。
- 场景以可访问人物、设施和事件作为交互入口。
- 战斗自动执行；普通攻防不要求玩家逐回合选择招式。
- 游戏运行不依赖服务器、账号或大模型；AI 可以用于开发期内容生产。
- 十四天书各有一个故事内容包；主角、队友、NPC 和 Boss 的静态设计全部集中在统一角色包。
- 不把完整十四天书、全部角色或完整 Overlay 系统当作当前原型已经具备的能力。

## 函数式内核与副作用边界

- `app_lib/game_core/lib/` 保持纯 Dart，不导入 Flutter、Flame、文件系统或网络库。公开入口是 `package:app_game_core/app_game_core.dart`。
- 使用不可变数据和纯函数处理条件、动作、战斗及状态归约。数据类可以承载值，不在其内部隐藏可变全局状态或服务依赖。
- 输入由显式动作和状态构成；返回新状态、结果或可识别的拒绝原因。失败动作不得留下部分提交。
- 根 `lib/bootstrap.dart` 加载应用的内容资产；`app_lib/game_storage/` 负责存档编码和本地持久化。时间获取等其他副作用也必须放在明确的应用边界。
- Flutter 页面和 Flame 组件只提交动作、观察状态、播放演出，不直接改写人物、进度、奖励或 RNG 状态。
- 保持实现规模与当前任务相称，优先小的可组合函数，避免提前建设通用框架。

## Melos 工作区

详细结构与迁移映射见 `docs/workspace.md`。工作区与 `gsmlg-app/flutter-app-template` 的根应用和分类包目录结构对齐。

- 根目录保留 Flutter 应用：`lib/main.dart` 启动，`lib/app.dart` 装配，`lib/screens/game/` 承载应用页面；`assets/` 与 `web/` 仍由根应用管理。
- `app_lib/game_core/` 为纯规则；`app_lib/game_storage/` 为本地存档；`app_lib/game_engine/` 为 Flame 展示；`app_widget/game/` 为可复用 Flutter 界面。
- 十四个 `app_lib/story_<slug>/` 与 `app_lib/game_characters/` 是纯 Dart 内容创作包，连同根应用和原有四包共 20 个成员。公开入口提供包身份与 manifest URI，`lib/content/` 保存 JSON 和设计蓝图；详细契约见 `docs/story-packages.md`。
- 根 `pubspec.yaml` 同时声明 Pub `workspace` 和 `melos` 配置，使用 Melos 8.10.0，并设置 `useRootAsPackage: true`；不另建 `melos.yaml`。
- 子包使用 `resolution: workspace`；内部依赖使用包名和 `any`，由工作区统一解析。只提交根 `pubspec.lock`，不要在子包生成锁文件或依赖覆盖配置。
- 跨包通过公开库入口依赖，不能导入其他包的 `lib/src/`。子包不能反向依赖根应用；规则包不能依赖存储和展示包。
- `app_bloc/`、`app_form/`、`app_plugin/` 当前仅预留分类说明。不要为了填充目录创建空包或引入 BLoC、原生插件等额外框架。
- 新增包时更新根 `workspace`、实际消费者的依赖和必要文档，然后运行工作区校验。包命令必须能从该包目录执行，不依赖仓库根作为当前目录。
- `prepare` 进行 bootstrap、工作区结构、序章内容和故事包声明校验；没有代码生成需求时不引入 l10n 或 build_runner 步骤。
- 保持游戏现有 Web 支持；不套用模板禁止 Web 的平台约束。

## 确定性与自动战斗

- 规则随机数必须具有显式、可序列化的状态。不要使用系统时间或隐式随机源决定游戏结果。
- 注意 Dart VM 与 Web 的数值差异；用于回放的 RNG 和整数运算须在目标平台得到相同结果。
- 同一内容版本、初始状态和动作序列应产生同一规则结果。
- 战斗结果由规则计算，战报、动画、加速和跳过只影响呈现。
- 已结算的事件和战斗奖励不得因重建 Widget、重播战报或重复提交而再次发放。
- 存档包含格式版本与内容标识。遇到不支持的版本或不兼容内容要明确报告，不能静默解释成另一份进度。
- 目录迁移保持本地存档键 `jinyong_world.save.v1`、应用存档格式版本和内容资产路径 `assets/content/prologue.json`。后续变更这些契约需明确兼容策略。

## 声明式内容

- 剧情、地点、人物、武功和战斗数据与规则代码分离，使用稳定 ID 引用。
- 新内容优先通过现有条件和效果操作表达。新增规则时同时更新模型、校验、运行时和必要测试。
- 内核必须重新验证动作的访问条件，不能只依靠界面隐藏按钮。
- 校验器应报告具体文件、实体或字段。不要把引用完整或图连通误报为所有状态下都可通关。
- 共享人物和世界事实保持唯一来源，故事包的私有进度与跨故事事实分别组织。
- 角色使用稳定的 `characterId`，全部静态人物设计归 `app_game_characters`。同一人物在不同故事中扮演敌人、NPC 或队友时不能复制角色定义。人物生死、好感、所在地和队伍状态属于未来全局运行状态，不写回设计包。
- 每条故事线只拥有自己的私有进度。跨书影响通过显式公开事实与共享角色／世界状态表达，不互相导入剧情代码或直接修改另一条线的私有旗标。共享地点的身份和坐标由世界内容统一定义。
- `draft` 清单与角色名录用于开发期创作和校验；它们尚未进入 Flutter 资源或运行装配。包注册成功、角色引用有效不能被描述为十四条故事已经可玩。
- 接入首条真实故事时，需要显式完成内容装配、角色状态、事件数据、资源与字体覆盖、存档兼容以及行为验证；不要仅修改草稿状态就绕过这些工作。
- `docs/original-design.md` 保持原文；设计调整写入当前设计或单独的决策记录。

## 验证与交付

按改动涉及的具体风险执行验证：规则变更检查确定性、访问条件、状态不变性、重复奖励与存读档；界面变更检查实际交互和布局。

可用的基础命令：

```sh
dart run melos run prepare
dart run melos run format-check
dart run melos run analyze
dart run melos run test
dart run melos run build:web
```

- 可分别运行 `analyze:dart`、`analyze:flutter`、`test:dart`、`test:flutter`，或单独运行 `validate-content`、`validate-story-packages`、`verify-workspace`。自动化环境使用 `CI=true`。
- 纯规则测试位于 `app_lib/game_core/test/`，使用固定的 `test/fixtures/prologue.json`；它不是运行时内容。根应用流程测试继续加载 `assets/content/prologue.json`，不能以固定夹具替代实际发布内容验证。
- 新增中文界面或内容时按 `docs/font-assets.md` 更新字体子集，扫描范围包含根 `lib/` 和各分类目录下的子包 `lib/`。
- 用有意义的行为测试验证改动，不添加只重复实现逻辑的测试。
- 不通过禁用检查、吞掉错误或删除失败测试掩盖问题。
- 工具链、网络或平台限制导致检查未运行时，准确记录限制、已完成检查和未验证范围。
- 报告改了什么、为什么、如何验证及剩余事项；不以编译成功代替实际玩法验收。
- 对外提交和发布按用户当次授权执行，不擅自扩展到其他仓库、服务或发布渠道。
