# app_game_core

金庸群侠世界的纯 Dart 规则包。公开入口为 `package:app_game_core/app_game_core.dart`。

本包保存声明式内容模型、不可变游戏状态、地点与事件条件、确定性自动战斗及纯函数状态归约。运行时不依赖 Flutter、Flame、存储、网络或隐式随机源；应用层负责读取内容和存档、提交动作、播放战报。

在仓库根完成 workspace bootstrap 后，可从本目录运行 `dart test`。测试使用 `test/fixtures/prologue.json` 中的固定规则样本，独立验证访问条件、分支结果、战斗、存档与状态不变性。该文件是测试夹具，不是游戏发布内容；根应用的交互测试继续读取实际的 `assets/content/prologue.json`。
