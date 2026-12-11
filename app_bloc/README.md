# app_bloc

与 `flutter-app-template` 对齐的状态模块分类目录。当前游戏由纯 Dart reducer 和根应用的显式状态组合驱动，没有 BLoC 包；本目录不是 workspace 成员。

仅在明确需要独立状态模块时添加真实包。目录名称不要求引入 BLoC，不改变 `app_game_core` 的函数式规则边界。包清单与添加步骤见 [工作区说明](../docs/workspace.md)。
