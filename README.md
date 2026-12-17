# 梦境

<p><img src="app/assets/brand/mengjing.png" alt="梦境" width="96"></p>

梦境是软饭基于 [DSH Go](https://github.com/ccch1mneyyy/dsh-Go/tree/98ae869089dac4a2fd48b95e13cdd210083f384e) 开发的独立移动客户端。上游版本为 2.0.0，采用包含桌宠启动修复的提交 `98ae869`。本项目由个人维护，与 DeepSeek 及原项目的官方发行独立。

![梦境启动、聊天与设置预览](docs/mengjing/preview.png)

以上为 Flutter 组件实图，使用模拟连接。v1.0.0 于 2026 年 12 月 17 日修改了品牌、首页、主题、桌宠、iOS 本机插件管理和构建流程。

## 功能

- 首页可进入工作区、脚本、故事创作和函数讲解。浅色与深色界面分别采用晨雾、月夜配色。
- 云昭是随任务状态变化的月狐。可在「设置 → 宠物」更改大小、切换安静模式、暂时隐藏或导入其他宠物。iPhone 在应用外使用系统画中画，显示时机受 iOS 控制。
- 标准预设和插件由当前主机管理。梦境主包不依赖「无间梦境」，也不含任何私人文风或密钥。
- 应用标识为 `io.github.m6gg822zcw.mengjing`。现有 DSH Go 数据不会自动复制到新应用。

## iPhone 安装与导入

在 [Actions](https://github.com/m6gg822zcw-cpu/ruabfyujing/actions/workflows/mengjing-ios.yml) 选择一次成功的构建，下载产物后解压，使用自己的证书签名 IPA 和内嵌扩展，再安装。需要共享文件或小组件时，主应用与扩展应使用同一开发团队和对应的 App Group、钥匙串访问组。

1. 把独立插件的原始 `.tgz` 包存到「文件」，无需解压。打开梦境，选择本机主机，等待引擎就绪。
2. 打开「设置 → 插件 → 已安装 → 从本地导入」，选择包并核对名称与版本。插件可以在本机引擎进程里执行 JavaScript，只安装可信来源的代码。
3. 确认后按提示重启引擎。使用无间梦境 2.1 时，进入「工作」模式的标准对话，打开「预设注入」选择 JSON，预览后启用。iOS 1.0.1 的单份插件文档改用和本地插件安装相同的文件选择器，保留原有的用户确认、连接检查和读取限额。
4. 停用预设时，先把新对话切回标准模式，再到已安装列表停用或卸载插件。现有对话仍有自己的预设记录。

支持用 `npm pack` 生成的纯 JavaScript DSH 插件，需要声明 `dsh.bundle`。压缩包上限 32 MiB，解压上限 128 MiB。不接受带原生模块、WebAssembly、安装脚本、链接或打包依赖目录的插件。普通 JSON 预设和 ZIP 不能直接充当插件。远程主机和安全模式不显示本机导入入口。安装依赖可能需要联网。

## 编译

将源码提交到本仓库的 main 分支或手动运行 [iOS 工作流](.github/workflows/mengjing-ios.yml)。工作流使用 Apple Silicon、Flutter 3.47.7、Xcode 26 和 Node 24.22.1，产出 `Mengjing-v1.0.1-unsigned.ipa` 与 SHA-256 校验文件，不自动发布 Release。

构建脚本校验上游 IPA 的 SHA-256，仅提取 6 个引擎框架及基础运行时，加入 iOS 本地插件导入适配器，重算每个文件的哈希与运行时版本。应用界面、图标、扩展和手机控制组件从本仓库编译。自建引擎可参考 [iOS 工程](app/ios/README.md)。

本地检查可在已安装 Flutter 的环境运行。

```sh
python3 app/tool/l10n_merge.py --no-gen
cd app
flutter pub get --enforce-lockfile
flutter gen-l10n
dart analyze lib
flutter test --concurrency=1 test/plugins/ios_local_plugin_import_test.dart test/plugins/local_plugin_archive_test.dart test/plugins/plugins_screen_test.dart test/plugins/plugins_state_test.dart
```

Widget 测试依赖 Noto Sans CJK 字体，位置可通过 `DSH_TEST_FONT_DIR` 指定，文件名见 [测试字体配置](app/test/support/test_fonts.dart)。旧版品牌的截图基线没有随本项目分发。重新绘制图标使用 [图标脚本](app/tool/make_mengjing_brand.py)，绘制云昭使用 [动画脚本](app/tool/make_yunzhao.cjs)。

## 开源说明

项目保留 [AGPL-3.0](LICENSE) 和原作者声明，完整改动源码应随衍生版本提供。各项资源和依赖见 [素材说明](ASSETS.md) 和 [第三方声明](THIRD_PARTY_NOTICES.md)。本项目不分发原品牌标志、吉祥物、宣传截图或单独许可的 Live2D 模型。应用仍使用 DSH 工具协议，部分服务须单独配置。
