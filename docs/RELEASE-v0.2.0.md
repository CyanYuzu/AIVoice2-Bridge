# AIVoice2 Bridge 0.2.0

0.2.0 移除了桥 DLL 与安装器对 A.I.VOICE2 Editor 版本号及核心文件 SHA-256 的校验。

官方在 2.13.0、2.14.1、2.15.1 之间没有改动桥依赖的插件入口、原插件注册方式和 `aitalk_engine.dll` 的 Talker ABI；2.15.1 的 `aitalk_engine.dll` 与 2.14.1 甚至是相同哈希。继续维护按 Editor 版本分组的指纹只会让每次 Editor 更新都等待一次桥发布，因此取消这层校验。只要官方管线不变，用户更新 Editor 后可以继续使用同一个 0.2.0 桥，不必更新桥。

主要变化：

- DLL 不再加载内嵌构建指纹表，不再在启动前校验 `aivoice.exe`、`data/app.so`、`aitalk_engine.dll` 或原厂插件哈希；原插件仍正常转发。
- `health` 与 `editor-session.json` 的 `editor_version` 改为从 `aivoice.exe` 文件产品版本动态读取，`editor_build` 随之生成；协议仍为 2。
- 安装器不再读取 Editor 构建指纹表。它仍校验包内桥 DLL 自身的 SHA-256，并识别已安装的桥、保留/迁移当前原厂插件备份；Editor 更新后重新运行同一个安装包即可。
- 安装器在目标已经是新原厂插件时不会用旧备份覆盖它；卸载已恢复的插件会安全地报告 `already-original`。
- 构建脚本与发布包移除 `editor-builds.json` 依赖；发行包继续附带自有 DLL 校验值和 AGPL v3/MIT 许可。

验证：

- 2.15.1 实机：8 个正版声库，77/77 项合成检查、14/14 项重启/恢复检查通过。详见 [COMPATIBILITY-2.15.1.md](COMPATIBILITY-2.15.1.md)。
- 安装器夹具 32/32，发行包检查 11/11，构建来源检查 4/4。
- 本轮未重新在 2.13.0、2.14.1 上执行 0.2.0 完整实机测试；旧版记录见 [compatibility-validation.json](compatibility-validation.json)。

下载 `AIVoice2-Bridge-0.2.0-win-x64.zip`，关闭 Editor 并解压。以管理员身份打开 PowerShell，进入解压目录，运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\INSTALL.ps1`。需要卸载时，在同一命令末尾加 `-Uninstall`。

从 0.1.x 升级：关闭 Editor 后直接运行 0.2.0 包内安装脚本，原厂插件备份会保留。Editor 更新后如果官方安装器把 `window_size_plugin.dll` 换回原厂版本，重新运行同一个 0.2.0 安装脚本即可。

[安装与排障](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/INSTALLATION.md) · [API 文档](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/drop-in/README.md) · [验证记录](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/COMPATIBILITY-2.15.1.md)
