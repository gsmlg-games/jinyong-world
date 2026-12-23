# 离线字体资产

`assets/fonts/jianghu-sans.ttf` 是从 Google Fonts 官方仓库的 **Noto Sans SC** 生成的静态 Regular 400 子集，内嵌字体族名为 `JianghuSans`。它覆盖界面、发布内容与角色姓名允许的字符，避免依赖在线字体下载。完整原始许可证保存在 `assets/fonts/OFL.txt`。

## 确切来源

- 上游版本：`Version 2.004-H2;hotconv 1.0.118;makeotfexe 2.5.65603`。
- Google Fonts 提交：`a85815a42757630ce188fdad368c2dfc444d4773`。
- [原始可变字体](https://raw.githubusercontent.com/google/fonts/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf)。
- [原始 OFL 许可证](https://raw.githubusercontent.com/google/fonts/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc/OFL.txt)。
- 原始字体 SHA-256：`a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`。

`assets/fonts/provenance.json` 记录原始 Git blob、许可证哈希、生成工具版本、扫描文件、姓名范围、精确保留码点区间、字形数和产物哈希。生成时使用 fontTools 4.61.1，先子集化，再固定 `wght=400`，移除 hinting，并将字体名改为 `JianghuSans`。

## 子集范围与更新

扫描输入为根应用的 `lib/**/*.dart`、`app_lib/`、`app_bloc/`、`app_widget/`、`app_form/`、`app_plugin/` 五个分类目录下所有子包的 `lib/**/*.dart`，以及序章和终章 `assets/content/{prologue,finale}.json`、统一角色名录 `app_lib/game_characters/lib/content/characters.json`、各卷 `app_lib/story_*/lib/content/{manifest,chapter}.json`。插件分类中的嵌套包也属于扫描范围。脚本保留这些输入中的所有非控制字符，因此将界面或规则文本移动到工作区包后仍能纳入字体子集。

`app_lib/game_core/test/fixtures/prologue.json` 是固定规则测试夹具，不是运行时内容，也不作为字体文本来源。新增发布内容时更新实际资产和扫描输入；不要只更新测试夹具。

此外加入可打印 ASCII、中文标点区、常用全角字符、弯引号、省略号、箭头，以及动态数字显示可能使用的 `−±∞°℃‰×÷` 等符号。补充范围只保留原字体中存在的字形；若输入文本中的必需字符不受原字体支持，脚本直接报错。

角色姓名允许 1–8 个字符，范围为 `U+4E00..U+9FEF` 汉字、ASCII 英文字母与数字。生成器额外保留并严格检查这一完整范围，因此范围内的自定义姓名无需重新生成字体，运行时也不需要联网。固定来源缺少 `U+9FF0..U+9FFF` 的 16 个字形，这些字符和扩展区汉字不在当前姓名输入范围内。新增范围外的剧情文字仍需重新生成，若原字体缺字则明确失败。

`provenance.json` 使用包含端点的 `codepointRanges` 记录精确覆盖，避免为两万余汉字逐项展开。`playerNameRanges` 记录必须完整覆盖的姓名范围，生成后会再次验证产物覆盖全部必需字符。

生成方法：在虚拟环境中安装开发期工具 `python3 -m pip install fonttools==4.61.1`，然后从仓库根目录运行 `python3 assets/fonts/regenerate.py`。脚本从官方 GitHub 仓库读取固定 blob，并校验 SHA-256。已有原始文件时，可通过 `--source /path/to/original.ttf --license /path/to/OFL.txt` 离线重建；同样执行哈希检查。Flutter 运行时不依赖 Python 或 fontTools。

## Flutter 与 Web 接入

在根 `pubspec.yaml` 的字体配置中，把该文件注册为 `JianghuSans`，用于应用主题和 Flame 地图文字。资产继续位于根 `assets/fonts/`，由根应用统一打包；展示子包使用已注册字体族，不复制字体文件。当前只提供 400 字重，其他字重由渲染器合成。

**同一文件还需要注册一个 `Roboto` 字体族别名。** Flutter 3.50 的 CanvasKit `loadAssetFonts` 在字体 manifest 没有 `Roboto` 时，会额外下载默认 Roboto；这个别名让默认回退也使用包内资产，不需要复制字体文件或修改引擎源码。

从根目录运行 `dart run melos run build:web`，通过 Flutter 的 `--no-web-resources-cdn` 参数将渲染器资源本地打包。该参数本身不改变缺字时的在线字体回退策略；完整覆盖实际显示文本、注册默认回退别名，并对最终构建进行网络请求验证，才能判断实际画面是否仍有外部字体请求。
