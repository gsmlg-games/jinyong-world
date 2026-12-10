# 样本字体资产

`assets/fonts/jianghu-sans.ttf` 是从 Google Fonts 官方仓库的 **Noto Sans SC** 生成的静态 Regular 400 子集，内嵌字体族名为 `JianghuSans`。它供当前中文样本使用，避免依赖在线字体下载。完整原始许可证保存在 `assets/fonts/OFL.txt`。

## 确切来源

- 上游版本：`Version 2.004-H2;hotconv 1.0.118;makeotfexe 2.5.65603`。
- Google Fonts 提交：`a85815a42757630ce188fdad368c2dfc444d4773`。
- [原始可变字体](https://raw.githubusercontent.com/google/fonts/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf)。
- [原始 OFL 许可证](https://raw.githubusercontent.com/google/fonts/a85815a42757630ce188fdad368c2dfc444d4773/ofl/notosanssc/OFL.txt)。
- 原始字体 SHA-256：`a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`。

`assets/fonts/provenance.json` 记录原始 Git blob、许可证哈希、生成工具版本、扫描文件、保留码点、字形数和产物哈希。生成时使用 fontTools 4.61.1，先子集化，再固定 `wght=400`，移除 hinting，并将字体名改为 `JianghuSans`。

## 子集范围与更新

扫描输入为全部 `lib/**/*.dart` 和 `assets/content/prologue.json`；保留其中所有非控制字符。此外加入可打印 ASCII、中文标点区、常用全角字符、弯引号、省略号、箭头，以及动态数字显示可能使用的 `−±∞°℃‰×÷` 等符号。补充范围只保留原字体中存在的字形；若输入文本中的必需字符不受原字体支持，脚本直接报错。

这是当前样本的字符子集，**不是完整的中文字体**。新增剧情或自定义姓名引入新字符时，需要更新输入并重新生成；若未来允许运行时输入任意中文姓名，应改用覆盖完整所需字符集的字体。

生成方法：安装开发期工具 `python3 -m pip install fonttools==4.61.1`，然后从仓库根目录运行 `python3 assets/fonts/regenerate.py`。脚本从官方 GitHub 仓库读取固定 blob，并校验 SHA-256。已有原始文件时，可通过 `--source /path/to/original.ttf --license /path/to/OFL.txt` 离线重建；同样执行哈希检查。Flutter 运行时不依赖 Python 或 fontTools。

## Flutter 与 Web 接入

在 `pubspec.yaml` 的字体配置中，把该文件注册为 `JianghuSans`，用于应用主题和 Flame 地图文字。当前只提供 400 字重，其他字重由渲染器合成。

**同一文件还需要注册一个 `Roboto` 字体族别名。** Flutter 3.50 的 CanvasKit `loadAssetFonts` 在字体 manifest 没有 `Roboto` 时，会额外下载默认 Roboto；这个别名让默认回退也使用包内资产，不需要复制字体文件或修改引擎源码。

Web 构建使用 `flutter build web --no-web-resources-cdn` 将渲染器资源本地打包。该参数本身不改变缺字时的在线字体回退策略；完整覆盖实际显示文本、注册默认回退别名，并对最终构建进行网络请求验证，才能判断样本是否仍有外部字体请求。
