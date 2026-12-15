# app_game_player

纯 Dart 主角配置包。统一人物身份仍是 `app_game_characters` 的 `character.player`，本包管理每次开局选择的姓名、性别、出身与外观。

`PlayerProfile` 不可变，创建、复制与读档时验证全部字段。外观包括男女各四种发型组合、四种肤色，以及发色、外袍、披巾与内衫各八色。出身当前是角色设定标签，不修改战斗数值。颜色使用稳定 ID 保存，RGB 值供展示层读取。

`randomizePlayerAppearance` 接收独立显式种子，仅随机外观。它不读取时间、不消耗战斗 RNG。`renderPlayerText` 替换姓名及性别称谓。序列化只接受受支持版本、身份、枚举及调色板 ID。

从本包目录可运行 `dart test` 和 `dart analyze --fatal-infos`。依赖由根 Pub workspace 统一解析。
