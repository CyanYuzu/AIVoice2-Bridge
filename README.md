# A.I.VOICE2 Editor 根目录 DLL API Bridge

普通用户可在 [Releases](https://github.com/CyanYuzu/AIVoice2-Bridge/releases) 下载预编译安装包。当前版本为 **0.2.0**，面向 Windows x64。

从 0.2.0 起，安装器和 DLL 不再核对 Editor 版本号，也不校验 `aivoice.exe`、`data/app.so`、`aitalk_engine.dll` 等文件的 SHA-256。只要官方没有改动桥依赖的插件入口与合成管线，更新 A.I.VOICE2 Editor 后可以继续使用同一个桥版本，不必等待新的桥发布。本版已在 **2.15.1** 上实测：8 个正版声库、77 项合成检查、14 项重启/恢复检查全部通过；官方 2.15.1 的 `aitalk_engine.dll` 与 2.14.1 保持了相同哈希。

首次安装、YMM4 配套使用、卸载和故障排查见 [完整使用说明](docs/INSTALLATION.md)。

API 由一个 DLL 提供，文件名为 `window_size_plugin.dll`。
它替换原程序根目录同名插件，并转调原插件的备份 `aivoice2_window_size_original.dll`。
正常打开原版 `aivoice.exe`，API 自动在该编辑器进程中可用。
无需启动器、注入器、Python 服务或任何客户端程序保持运行；本 DLL 不启动任何进程。

安装、卸载及完整协议见 [drop-in/README.md](drop-in/README.md)。
安装只涉及备份和替换 DLL；关闭原编辑器后可手工复制，或以管理员身份执行
`drop-in/INSTALL.ps1`。原厂 DLL 的完整备份必须保留在安装目录。
安装器仍会校验自身桥 DLL 的 SHA-256；在 Editor 更新后，它会把旧的原厂备份归档，并用当前原厂插件建立新备份，但不会因为 Editor 版本或核心文件哈希不同而拒绝安装。

API 是仅本机同一用户可访问的命名管道 `\\.\pipe\AIVoice2Bridge2-<编辑器PID>`。
它提供声库枚举、原厂语音参数、WAV 合成、串行任务队列、状态查询、取消和恢复。
发现信息与任务日志位于 `%LOCALAPPDATA%\AIVoice2Bridge\v2`。

合成调用直接转接已逆向验证的原厂 `aitalk_engine.dll` 中的
`ai_Talker_*`、`ai_TalkerConfig_*` 及音频回调；启动初始化与许可验证由原版编辑器完成。
不重做合成引擎、不修改声库、不绕过激活。
当前源码面向 **A.I.VOICE2 Editor / Windows x64**。2.15.1 的验证记录见
[COMPATIBILITY-2.15.1.md](docs/COMPATIBILITY-2.15.1.md)。
只有官方改动 `window_size_plugin.dll` 入口、原插件注册方式或 `aitalk_engine.dll` 的 Talker ABI 时，才需要更新桥。
0.1.x 使用的 Editor 版本/指纹白名单已移除；2.13.0、2.14.1 的原厂资料仍保留在
[configs/editor-builds.json](configs/editor-builds.json) 供查阅，0.2.0 不再读取它，旧机制见
[COMPATIBILITY-2.14.1.md](docs/COMPATIBILITY-2.14.1.md)。

## 从源码构建

需要 Windows x64、PowerShell 和 Visual Studio 的 C++ x64 构建工具。
仓库包含编译所需的 nlohmann/json 单头文件及其 MIT 许可；无需安装分析工具即可构建。

```powershell
.\scripts\build-dropin.ps1
# 关闭 Editor 后，在管理员 PowerShell 中安装刚构建的 DLL：
.\drop-in\INSTALL.ps1
```

DLL、打包产物和本机验收文件由构建/测试生成，不提交到源码仓库。
本地 `evidence/` 保存原始分析和运行记录，未对外上传；验收摘要见
[COMPATIBILITY-2.15.1.md](docs/COMPATIBILITY-2.15.1.md) 及
[compatibility-validation.json](docs/compatibility-validation.json)（2.13.0/2.14.1 历史记录）。仓库不分发原版程序、声库或许可文件。

## 接入其他应用

- YMM4 直接通过命名管道连接 Editor。下载 [YMM4 语音插件](https://github.com/CyanYuzu/AIVoice2-Bridge-YMM4-plugin)。
- AstrBot 通过 [AIVoiceBridge HTTP 适配器](https://github.com/CyanYuzu/AIVoiceBridge) 获取 WAV，通过 [AstrBot 参数插件](https://github.com/CyanYuzu/astrbot_plugin_aivoicebridge) 设置默认声库和参数。

## 许可证

Bridge 项目代码按 [GNU Affero General Public License v3](LICENSE) 授权。nlohmann/json 继续按 MIT 授权，其他第三方组件见 [第三方通知](THIRD_PARTY_NOTICES.md)。原厂 Editor、引擎和声库适用其各自许可。

原始分析见 [docs/FINDINGS.md](docs/FINDINGS.md)，0.1.0 的部署验证见
[docs/DROPIN-VALIDATION.md](docs/DROPIN-VALIDATION.md)。

源码：`src/dropin.cpp` 为 DLL 自动加载、原插件转调、API 与队列；
`src/bridge.cpp` 为原厂引擎接口适配。`scripts/build-dropin.ps1` 仅编译 DLL。
`scripts/test-dropin.ps1`、`scripts/test-dropin-restart.ps1` 为实机验证脚本；
`scripts/test-installer.ps1`、`scripts/test-package.ps1`、`scripts/test-build-provenance.ps1` 为夹具/打包测试。
这些脚本不是运行依赖。
