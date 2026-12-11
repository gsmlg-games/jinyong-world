# app_plugin

与 `flutter-app-template` 对齐的原生插件分类目录。当前游戏使用现成依赖，没有自有原生插件；本目录仅保留分类说明，不是 workspace 成员。

需要自有平台能力时，再添加插件及必要的平台实现。若使用嵌套的 federated 结构，每个实际包都需要加入根 `workspace`，声明 `resolution: workspace`；无需预建全部平台或移除游戏的 Web 支持。包清单与添加步骤见 [工作区说明](../docs/workspace.md)。
