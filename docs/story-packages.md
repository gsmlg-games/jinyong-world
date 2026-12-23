# 十四天书故事包与统一角色包

## 1. 已确认的组织方式

十四本天书对应十四条可交织推进的故事线，每条故事线拥有一个独立内容包；全部角色设计集中在一个统一角色包。包的职责是组织内容、声明引用和提供版本边界。玩家仍在同一张大地图中访问地点与事件，同一地点可以承载多条故事线。

序章、收集进度与终章由共享世界统一组织。序章残卷不计入十四本天书。收齐十四卷后按武林大会、临行辞别、独战天下、江湖再见的顺序推进，善恶与中立不设额外门槛。

本约定延续[原始总纲](original-design.md)的独立天书数据包与全局状态方向，并明确角色的唯一来源。完整玩法边界见[当前设计](design.md)。

## 2. 当前已经组织的内容

工作区共 21 个成员。十四个故事包和统一角色包保持纯 Dart，根应用与校验工具共用 `lib/story_package_sources.dart` 注册表，通过公开入口取得各包身份与清单位置。

- `manifest.json` 维护版本、身份、人物、地点和事实声明。完整改编与人物蓝图仍处于 `draft`。
- 各故事包的 `chapter.json` 单独提供可运行的原创寻卷短篇。每个短篇有开端和两条收束路线，映射为三个地点事件。
- `characters.json` 收录原设计的 54 个名录条目和七位原创守卷人。每位守卷人连接两卷，既是线索人物，也是终章对手。其余人物的名录登记不代表已经出场。
- `assets/content/prologue.json` 定义共享地点和序章。`assets/content/finale.json` 定义切磋参数、七人出阵顺序与数值、四段终章的文本与按钮。

## 3. 十四个故事包

表中顺序用于清单检索，不规定玩家的推进顺序。每行的目录名是 `story_<slug>`，Dart 包名是 `app_story_<slug>`。

| 天书 | 目录 | 故事 ID |
| --- | --- | --- |
| 飞狐外传 | `app_lib/story_feihu_waizhuan/` | `story.feihu_waizhuan` |
| 雪山飞狐 | `app_lib/story_xueshan_feihu/` | `story.xueshan_feihu` |
| 连城诀 | `app_lib/story_liancheng_jue/` | `story.liancheng_jue` |
| 天龙八部 | `app_lib/story_tianlong_babu/` | `story.tianlong_babu` |
| 射雕英雄传 | `app_lib/story_shediao_yingxiong_zhuan/` | `story.shediao_yingxiong_zhuan` |
| 白马啸西风 | `app_lib/story_baima_xiao_xifeng/` | `story.baima_xiao_xifeng` |
| 鹿鼎记 | `app_lib/story_luding_ji/` | `story.luding_ji` |
| 笑傲江湖 | `app_lib/story_xiaoao_jianghu/` | `story.xiaoao_jianghu` |
| 书剑恩仇录 | `app_lib/story_shujian_enchou_lu/` | `story.shujian_enchou_lu` |
| 神雕侠侣 | `app_lib/story_shendiao_xialv/` | `story.shendiao_xialv` |
| 侠客行 | `app_lib/story_xiake_xing/` | `story.xiake_xing` |
| 倚天屠龙记 | `app_lib/story_yitian_tulong_ji/` | `story.yitian_tulong_ji` |
| 碧血剑 | `app_lib/story_bixue_jian/` | `story.bixue_jian` |
| 鸳鸯刀 | `app_lib/story_yuanyang_dao/` | `story.yuanyang_dao` |

每条故事线对应唯一的 `book.<slug>` 天书 ID。故事 ID 表示内容与进度归属；天书 ID 表示收集奖励。完成某个剧情阶段与发放天书是两个需要分别验证的状态变化。

统一角色包位于 `app_lib/game_characters/`，Dart 包名为 `app_game_characters`，内容 ID 为 `characters.main`。

## 4. 每个故事包负责什么

| 内容 | 归属与约束 |
| --- | --- |
| 故事定位 | 所属天书、主题、原稿分组、入口与目标 |
| 剧情与事件 | 短篇的背景、冲突、线索、选择、分支、对话和结算 |
| 本线进度 | 本线阶段、私有旗标、一次性事件记录；使用所属故事的命名空间 |
| 角色参与 | 通过 `characterIds` 引用统一角色；出场情境、当前台词和事件中的身份归本线设计 |
| 地点参与 | 通过 `locationIds` 引用共享世界地点；共享坐标与基础地点定义由世界内容统一维护 |
| 自动战斗 | 遭遇配置、战前选择、胜败后续和奖励；普通攻防由统一内核运行 |
| 对外影响 | 明确声明公开事实、需要读取的外部公开事实，以及会改变的全局角色或世界状态 |
| 天书获得 | 获得条件、发放时机、失败后续和重复提交保护 |
| 专属资源 | 本线独有背景、插图和音效的资源标识；共享人物立绘由角色包统一管理 |

当前故事 `manifest.json` 的字段分为四组：

| 字段 | 当前含义 |
| --- | --- |
| `schemaVersion`、`id`、`contentVersion`、`status` | 清单格式、稳定内容身份、内容版本和创作状态 |
| `book` | 唯一天书 ID 与标题 |
| `characterCatalogId`、`characterIds`、`locationIds` | 角色名录及角色、地点的引用声明 |
| `privateFacts`、`publicFacts`、`requiredPublicFacts`、`designFile` | 私有／公开事实边界、外部公开事实需求和设计蓝图路径 |

### 4.1 可玩短篇

`chapter.json` 的 `storyId` 必须对应清单。根字段 `version` 是短篇版本，`keeperId` 指向统一角色目录。开端与分支均有 `locationId`、`title` 和 `text`。三个地点必须各不相同并可在共享世界中查到。主角的家保留给家中设施。短篇中的 `{keeper}` 在装配时展开，主角变量由展示层渲染。

`branches` 按 `a`、`b` 排列。每项含选项 `label`、提示 `clue`、到达后的事件、收束动作 `action`、切磋标记 `duel` 与结果 `outcome`。至少一路无需战斗。当前短篇共用这组字段，长篇的事件结构仍可扩展。

以《飞狐外传》为例，古祠剧情完成后在溪山村访问 `story.feihu_waizhuan`，选择核对药账会设置本线私有事实 `story.feihu_waizhuan.a`。之后只能到听雨客栈完成该分支。追查狐迹则前往断霞谷切磋，已获《笑傲江湖》时还可凭旧识免战。收束成功同时写入分支事件记录、公开事实 `story.feihu_waizhuan.resolved` 和奖励 `book.feihu_waizhuan`。切磋失败不发书，也不会关闭路线。选择凭旧识免战时额外写入私有事实 `story.feihu_waizhuan.bond`，让图谱可以回顾当时的实际选择。两卷不能互相凭借对方的完成记录同时免战。

## 5. 全角色设计只有一个来源

角色身份始终使用统一的 `characterId`。主角为 `character.player`；胡斐为 `character.hu_fei`，飞狐外传和雪山飞狐两个清单引用同一个 ID。后一例用于验证跨书共享身份，具体出场、招募和事件后果仍需在故事蓝图中设计。

同一个人可以在不同事件中充当交谈对象、敌人、队友或终局候选。不同剧情用途不会产生另一个人物定义。

### 5.1 静态角色设计

| 层次 | 角色包负责的设计 |
| --- | --- |
| 身份 | 稳定 ID、默认名称、别名、基础身份与人物关系说明 |
| 人设 | 性格锚点、表达方式、价值取向、行为红线与称谓规则 |
| 能力 | 基础能力模板、武学方向、叙事检定标签与成长设计 |
| 队友规则 | 招募／离队原则、路线容忍度、个人支线设计及其事件引用 |
| 交互规则 | 初始态度模板、条件反应、可传授内容和功能定位 |
| 视觉与声音 | 立绘、表情、外观预设、语音的稳定资源 ID 与制作优先级 |

当前 `characters.json` 仅落实名录字段：`id`、`name`、`designStatus`、`roles`、`assetPriority`、`optional`。其余人设字段按角色蓝图逐步补充，不根据名录自动生成未经确认的性格、数值或阵营结论。`roles` 描述设计用途，不能代替当前队伍、敌我或生死状态。

主角叙事定位、美术规范与资源对应关系集中在统一角色包的 `character-design.md`。`app_game_player` 实现 `PlayerProfile`、创建选项及校验，`GameState.player` 保存本局姓名、性别、出身、发式与颜色。主角继续使用唯一 `character.player` 身份。根应用打包男女各四幅透明水墨半身立绘图集，并通过着色器提供发色、肤色、外袍、内衫和披巾配色。

故事对话使用 `{charname}`、`{honorific}` 与 `{peer}` 变量，由 `renderPlayerText` 渲染，不为每种性别复制一套角色或故事。出身目前是叙事标签，配色与发式只影响外观。

### 5.2 动态角色状态

角色的生死、伤势、好感、当前阵营、所在地、在队状态和已发生的重要关系变化，未来统一保存到全局规则状态。它们不写回内容包，也不由每个故事各保存一份。

现有 `GameState.player` 已保存主角配置，并通过家中的 `ChangeAppearance` 动作更新外观；其他角色仍没有这些完整字段。当前只增的事实集合不足以表达所有人物状态；增加角色运行机制时，需要明确数据模型、动作验证和保存兼容，不能只在各包中添加互相冲突的旗标。

一次事件产生的角色变化由全局 reducer 校验并原子提交。重新加载某个故事、重新进入地点或重播战报，都不能重置人物身份和状态。

## 6. 故事之间怎样交织

各故事保留私有事件与进度命名空间。其他故事只读取明确公开的成果、共享角色状态和世界事实，不直接读取另一本天书的私有节点或修改其内部进度。故事包之间不互相导入 Dart 代码来推进剧情。

公开事实也具有明确的声明者与稳定 ID。读取方在 `requiredPublicFacts` 声明需要的事实；同一个事实不能由多个故事各自定义。公开事实依赖表示可理解的内容契约，不应随意把两条线设计成必须互相完成才能开始的闭环。

地点保持同样的唯一来源：一个地点对应一套身份和坐标，各故事把自己的事件挂到该地点。角色与地点的共享不会把故事文件重新集中到一个大包。

守卷人的结缘进度从已完成书卷推导。配对书的公开事实只为指定切磋增加免战选项，两书均能独立完成。天书脉络和地点事件读取同一套内容与进度。

```mermaid
flowchart TD
    S["十四个故事包"] --> C["纯函数内容装配"]
    A["统一角色包"] --> C
    W["共享世界与启用清单"] --> C
    C --> I["不可变内容索引"]
    I --> R["全局状态归约"]
    G["统一存档状态"] --> R
    R --> G
```

根应用负责 I/O 与启用清单，纯函数装配负责合并和验证，reducer 根据统一内容与当前状态处理动作。重复定义应报错，不能依赖文件读取顺序决定哪个版本覆盖哪个版本。Overlay 的有意覆写需走后续独立契约。

## 7. 内容、资源与存档版本

| 版本 | 用途 |
| --- | --- |
| `pubspec.yaml` 中的包版本 | Dart 工作区的依赖与发布管理 |
| `schemaVersion` | JSON 内容清单的格式契约 |
| `contentVersion` | 某个故事或角色目录的内容修订 |
| 短篇与终章的 `version` | 可玩内容和终章配置的各自版本 |
| 存档格式版本 | 规则状态的序列化结构与迁移策略 |

本地存档键 `jinyong_world.save.v1`、应用信封、规则格式和 `jianghu_prologue` 内容版本均保持 v1。新增的 `campaignVersions` 记录十四个故事清单、十四份短篇、`characters.main` 和 `world.finale`。修改事件含义、角色身份或规则参数时应更新相应版本。新档版本缺失或不符时明确拒绝，避免把原有选择解释为另一条路线。

合法旧序章档可以缺少该版本表，读入后附上当前版本，保留角色、位置、选择和残卷。旧档缺少 `player` 时沿用默认主角。存档中的私有选择、已完成事件、公开事实、奖励、终章顺序必须一致。终章依次记录 `finale.champion`、`finale.departed`、`finale.victory`，不单独保存一个可能冲突的页码。

根 `pubspec.yaml` 显式打包序章、终章、清单、短篇和角色名录。`lib/bootstrap.dart` 负责加载，纯函数 `assembleCampaign` 负责装配。设计 Markdown 不随游戏打包。运行文字纳入[字体扫描](font-assets.md)。

## 8. 校验与验收

- `dart run melos run validate-story-packages` 校验清单、角色身份、事实归属和文件位置，再调用与应用相同的装配函数，检查地点、分支、配对关系、终章名单与战斗数值。
- `test/campaign_validation_test.dart` 覆盖无效引用和内容结构。`test/campaign_play_test.dart` 使用发布内容和实际动作，覆盖 28 条路线、两书互认、残卷排除、终章顺序、重试和存档一致性。
- `test/story_flow_test.dart` 验证图谱、地点对话、终章战报与结局读写。静态校验和这些路径样本仍不能证明所有状态组合均能通关。
