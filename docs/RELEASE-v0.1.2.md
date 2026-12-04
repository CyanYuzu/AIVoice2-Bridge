# AIVoice2 Bridge 0.1.2

支持 A.I.VOICE2 Editor 2.13.0、2.14.1 的已验证 Windows x64 构建。针对从 2.13.0 升级后原厂 DLL 已更新、备份仍是旧版的场景，安装器会校验完整文件组合，再归档旧备份并建立当前版本的备份。卸载恢复当前构建的原厂 DLL。

下载 **AIVoice2-Bridge-0.1.2-win-x64.zip**，关闭 Editor 并解压。以管理员身份打开 PowerShell，进入解压目录，运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\INSTALL.ps1`。然后正常打开 Editor。需要卸载时，在同一命令末尾加 `-Uninstall`。

DLL 仍在原 Editor 进程内提供协议 2，已有客户端可继续使用原请求格式。2.14.1 本机实测覆盖 8 个正版声库和 77 项合成检查，14 项重启恢复检查通过。安装器和发行包附带 AGPL v3 项目许可证及第三方许可。

[安装与排障](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/v0.1.2/docs/INSTALLATION.md) · [构建源码与脚本](https://github.com/CyanYuzu/AIVoice2-Bridge/tree/v0.1.2) · [验证记录](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/v0.1.2/docs/COMPATIBILITY-2.14.1.md)
