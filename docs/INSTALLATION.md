# AIVoice2-Bridge 0.2.0 安装与使用

下载页：[Releases](https://github.com/CyanYuzu/AIVoice2-Bridge/releases)。
下载 **`AIVoice2-Bridge-0.2.0-win-x64.zip`**，解压后运行包内安装脚本。GitHub 的 Source code 压缩包用于构建。

## 适用环境

- Windows x64，正版、已激活的 A.I.VOICE2 Editor，已安装并授权目标声库。
- 0.2.0 **不校验 Editor 版本号或文件 SHA-256**。2.13.0、2.14.1、2.15.1 已有运行验证；官方在这几个版本之间没有改动桥依赖的插件入口与合成管线。
- 只要官方后续更新没有改动 `window_size_plugin.dll` 入口、原插件注册方式或 `aitalk_engine.dll` 的 Talker ABI，同一个 0.2.0 桥可以在更新 Editor 后继续使用，不必等待桥更新。
- 不承诺 Editor 永远兼容。若官方改动上述管线，API 可能无法就绪或报告 `ABI_MISMATCH`，届时需要更新桥。
- 不支持一代 Editor，也不是一代 `TtsControl` 的 COM 兼容层。本地 API 为 JSON 命名管道协议 2。
- 安装到 Program Files 需要 Windows 管理员权限；日常打开 Editor 和使用调用方时保持同一 Windows 用户和权限级别。
- 用户不需要安装 Python、编译器或额外启动一个 API 服务。DLL 的直接依赖只有 Windows 系统 DLL。

## 下载内容

安装包附带第一方代码的 AGPL v3 许可及 nlohmann/json 的 MIT 许可。可获取与 DLL 对应的构建源码和脚本。

| 文件 | 用途 |
|---|---|
| `AIVoice2-Bridge-0.2.0-win-x64.zip` | 推荐，包含 DLL、安装/卸载脚本、说明、第三方许可与 DLL 校验值 |
| `window_size_plugin.dll` | 单独的桥接 DLL，供熟悉手工安装的用户使用 |
| `SHA256SUMS.txt` | Release 附件的 SHA-256 校验表 |

安装包不包含原厂 Editor、原插件、引擎、声库或许可文件，也不再附带 Editor 构建指纹表。
下载后可用 `Get-FileHash .\AIVoice2-Bridge-0.2.0-win-x64.zip -Algorithm SHA256` 与校验表比较。
ZIP 若在 Windows 属性中显示“解除锁定”，先解除后再解压到一个可写目录。
包内 `COLLECT-DIAGNOSTICS.ps1` 供只读排障使用，不需要复制进 Editor 根目录。
`release.json` 记录版本、协议与 `editor_version_check=false` 等发布信息。

## 推荐安装

1. 保存项目，完全退出 A.I.VOICE2 Editor。
2. 解压 ZIP；不要直接在压缩包预览窗口里运行脚本。
3. 以管理员身份打开 PowerShell，进入解压目录，执行：

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\INSTALL.ps1
   ```

   自定义安装目录时：

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\INSTALL.ps1 -EditorRoot 'D:\Apps\AIVoice2Editor'
   ```

4. 脚本校验包内桥 DLL 自己的 SHA-256，把当前 `window_size_plugin.dll` 备份为
   `aivoice2_window_size_original.dll`，再放入桥接 DLL。它**不校验 Editor 版本或核心文件哈希**。
   它只操作文件，不启动 Editor、不注册服务或自启动项。失败时查看当前解压目录的 `installation-result.json`。
5. 正常双击原版 `aivoice.exe`，等待声库和授权加载完成。之后 API 与 Editor 一起运行，关闭 Editor 后 API 也关闭。

原安装目录现在应同时保留这两个文件：

```text
AIVoice2Editor\
  aivoice.exe
  window_size_plugin.dll             ← 本 Release 的桥接 DLL
  aivoice2_window_size_original.dll   ← 用户自己原厂文件的完整备份，必须保留
```

安装器如何识别文件：

- 目标 `window_size_plugin.dll` 含有桥的 `AIVoice2Bridge_GetProtocolVersion` 导出时，视为已安装的桥接 DLL；它不会把这个桥误存为原厂备份，并且要求已有原厂备份。
- 目标是其他 DLL 时，视为当前原厂插件（或用户自己的替换文件）。安装前把它存为新的原厂备份；若已有内容不同的旧备份，会把旧备份重命名归档为 `aivoice2_window_size_original.dll.stale-<哈希前缀>-<唯一编号>.bak`。
- 这套识别只比较文件内容特征，不依赖 Editor 版本号或白名单。

## Editor 更新之后

官方 MSI 更新可能把 `window_size_plugin.dll` 换回新版原厂插件，同时保留旧版的 `aivoice2_window_size_original.dll`。此时：

1. 关闭 Editor。
2. 重新运行**同一个 0.2.0 安装包**的 `INSTALL.ps1`，不需要等待新的桥 Release。
3. 脚本把当前原厂 DLL 保存为新的备份，归档旧备份，然后重新安装桥 DLL。
4. 像平常一样打开 Editor。若官方没有改动插件入口与合成管线，API 直接可用。

如果官方只更新了无关功能，甚至不必更新桥的二进制。需要关注的是启动时是否仍加载原插件入口，以及 API 是否报告 ABI 不匹配。

## 手工复制安装

关闭 Editor，将当前 `window_size_plugin.dll` **复制备份**为同目录的 `aivoice2_window_size_original.dll`，
然后把 Release 的 `window_size_plugin.dll` 覆盖到原目录。不要把一个已经替换过的桥接 DLL 当作原厂备份。
已有备份或刚更新过 Editor 时，优先使用安装脚本；它会按文件内容识别桥接 DLL，并保留当前版本的还原点。
本版本不再提供按 Editor 版本枚举的原厂哈希表。

## 用于 YMM4

还需安装配套 [AIVoice2-Bridge YMM4 插件](https://github.com/CyanYuzu/AIVoice2-Bridge-YMM4-plugin/releases)。
打开 Editor 后，在 YMM4 的 **A.I.VOICE2 Bridge** 设置页执行“检查连接”“更新声库”，
再在角色编辑器选择此引擎和实际声库，输入台词生成语音。完整步骤见插件的 Release 页面。
这个组合直接连接 Editor 内的 DLL，不需要 AIVoiceBridge HTTP 服务或 AstrBot 插件。

## 用于其他本地程序

发现文件为 `%LOCALAPPDATA%\AIVoice2Bridge\v2\editor-session.json`，包含当前 Editor PID 和管道名。
发现文件可能在退出后保留，存在文件本身不等于 Editor 正在运行，应查询 `health` 的 `ready`。

调用方以同一 Windows 用户连接 `\\.\pipe\AIVoice2Bridge2-<PID>`；每个连接写入一个 UTF-8 JSON 消息，
读回一个 JSON 回复后断开。不要使用 HTTP、COM 或一代的 `TtsControl` 调用方式。

```json
{"op":"health"}
{"op":"voices"}
{"op":"submit","request_id":"my_unique_job_001","text":"こんにちは。","voice":"YuzukiYukari_ns_48","parameters":{"rate":1.15,"pitch":1.0,"volume":0.9,"emphasis":1.0,"styles":{}}}
{"op":"status","id":"my_unique_job_001"}
```

上面是四个独立请求。`voice` 应取 `voices` 的实际 ID；`submit` 立即返回任务，轮询 `status`，
直到 `succeeded` 后读取 `result.output_path` 指向的 WAV。输出默认在本用户的 `v2\outputs` 中，
也可指定新的绝对 `.wav` 路径。每个任务使用新的 request_id；重试同一任务则保持 ID 和全部内容一致。
完整参数、取消和恢复协议见安装包 `API.md`，或仓库 [API 文档](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/drop-in/README.md)。协议仍为 2，已有客户端可继续使用相同的请求格式。

## 卸载、恢复与升级

关闭 Editor，在解压目录用管理员 PowerShell 执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\INSTALL.ps1 -Uninstall
```

自定义目录时一并传入 `-EditorRoot`。
如果目标是桥接 DLL，脚本用 `aivoice2_window_size_original.dll` 恢复原插件并校验复制结果；不删除声库、项目或许可。
如果官方更新已经把目标换成了新的原厂插件，`-Uninstall` 不会用旧备份覆盖它，而是报告 `already-original` 并保持现状。
如果目标是桥但原厂备份缺失，安装和卸载都会被拒绝；此时先用官方安装器修复当前 Editor，再重新安装桥。
如仍使用 YMM4 插件，应改选其他引擎或一并卸载该插件。

从 0.1.x 升级到 0.2.0：关闭 Editor 后直接运行 0.2.0 安装脚本即可。脚本能把 0.1.x 的桥 DLL 识别为桥并替换为 0.2.0 DLL，同时保留已保存的原厂备份。
自定义或第三方替换的 `window_size_plugin.dll` 会被当作当前原厂插件保存为备份，再安装桥；如果不想保留该文件，请先自行备份或移除。

## 常见问题与验证范围

- **脚本提示拒绝访问**：关闭 Editor，并在管理员 PowerShell 中执行安装；不要修改 Program Files 的权限来绕过。
- **`BACKUP_MISSING`**：桥已安装，但原厂备份丢失。使用官方安装器修复 Editor，再重新安装桥。
- **`TARGET_MISSING`**：指定的 `EditorRoot` 下没有 `window_size_plugin.dll`，请传入正确的 Editor 根目录。
- **`BRIDGE_PAYLOAD_MISMATCH` / `PACKAGE_INVALID`**：安装包不完整或被修改，重新下载并解压。
- **`EDITOR_RUNNING`**：完全退出 Editor 后重试。
- **`EDITOR_UNAVAILABLE`**：正常打开已安装本桥的 Editor；使用同一用户，避免一个程序以管理员运行、另一个以普通用户运行。
- **Editor 更新后 API 消失**：官方安装器覆盖了 `window_size_plugin.dll`，关闭 Editor 后重新运行同一个 0.2.0 安装脚本即可。
- **`ABI_MISMATCH` / API 一直未就绪**：官方可能改动了引擎导出或回调 ABI。查看 `%LOCALAPPDATA%\AIVoice2Bridge\v2\last-fault.json`，此时才需要更新桥。
- **没有声库**：先在原版 Editor 中完成正版声库安装与授权，再查询/刷新声库。
- **能力范围**：支持文本合成、音量/语速/音高/抑扬/原生风格、WAV 和任务队列；不提供逐音素项目调谐、三档停顿或跨语种模型转换。

2.15.1 的实测包括 8 个正版声库、77 项合成检查、14 项重启/恢复检查，全部通过；同一版本的 `aitalk_engine.dll` 与 2.14.1 哈希一致。详见 [2.15.1 兼容性记录](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/COMPATIBILITY-2.15.1.md)。
2.13.0、2.14.1 的历史记录见 [compatibility-validation.json](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/compatibility-validation.json) 和 [2.14.1 兼容性记录](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/COMPATIBILITY-2.14.1.md)。
长期压力、所有未来 Editor 版本和听感质量不在保证范围内。

排障时可在解压目录运行：

```powershell
.\COLLECT-DIAGNOSTICS.ps1 -EditorRoot 'C:\Program Files\AI\AIVoice2\AIVoice2Editor' -OutFile .\editor-diagnostics.json
```

脚本只读取关键文件版本、哈希、桥 DLL 特征和备份是否存在，不包含声库、许可内容或激活信息。启动失败时管道可能尚未创建，同时查看 `%LOCALAPPDATA%\AIVoice2Bridge\v2\last-fault.json`。
