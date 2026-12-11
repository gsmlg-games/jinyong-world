# 《射雕英雄传》故事设计包

包名：`app_story_shediao_yingxiong_zhuan`；故事 ID：`story.shediao_yingxiong_zhuan`；天书 ID：`book.shediao_yingxiong_zhuan`。

本包是可校验的**内容设计包**，状态为 `draft`。它提供独立的清单、角色引用与故事设计蓝图，尚不进入 Flutter 的运行时内容，也不代表本书剧情已经完成。

- [内容清单](lib/content/manifest.json)：版本、天书归属、角色／地点引用及事实声明。
- [故事设计](lib/content/story-design.md)：本线设计范围、四段式结构与后续验收要求。
- `package:app_story_shediao_yingxiong_zhuan/app_story_shediao_yingxiong_zhuan.dart`：只导出 ASCII 元数据 `storyPackage`，供工作区内容清单与工具定位数据。

角色基础设定统一引用 `app_game_characters` 的 `characters.main` 名录。包之间通过稳定内容 ID 关联；本包没有运行时依赖，也不导入其他故事的代码。

中文内容保存在 JSON／Markdown 中。当前清单版本是内容版本，Dart 包版本独立管理；不要将设计文档路径或 package URI 直接当作已打包的 Flutter asset 路径。
