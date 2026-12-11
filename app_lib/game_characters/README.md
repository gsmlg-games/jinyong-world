# 统一角色设计包

包名：`app_game_characters`；名录 ID：`characters.main`。

本包是所有角色基础设计的统一归属。当前收录原始设计稿明确列出的 **54 个命名条目**：主角与 25 名队友、22 个 P1 条目、6 名 P2 配角。全部为 `draft`，系统 AI 虚拟形象为可选条目。这份名录不是金庸全部人物清单，也不代表人物完整设计已经完成。

- [包清单](lib/content/manifest.json)：内容版本及数据入口。
- [角色名录](lib/content/characters.json)：稳定 ID、显示名、设计状态与原稿资产优先级。
- [角色设计蓝图](lib/content/character-design.md)：身份共享、设计归属及后续填写规则。
- `package:app_game_characters/app_game_characters.dart`：只导出 ASCII 元数据 `characterPackage`。

故事包通过 `characterId` 引用本包的角色。人物的生死、好感、队伍归属和当前位置属于将来的统一游戏状态，不能直接修改这份静态名录。

本包没有运行时依赖，尚不进入 Flutter 运行时内容。JSON／Markdown 是可校验的设计资料，package URI 不等同于 Flutter asset 路径。
