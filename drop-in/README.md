# 仅 DLL 的编辑器内 API Bridge

适用：A.I.VOICE2 Editor / Windows x64，已安装并授权目标声库。2.13.0、2.14.1、2.15.1 已有运行验证。
从 0.2.0 起，DLL 与安装器不校验 Editor 版本号或核心文件 SHA-256；只要官方未改动原插件入口和 `aitalk_engine.dll` 的合成 ABI，同一个桥版本可以跨 Editor 更新继续使用。当前 2.15.1 的验证见
[COMPATIBILITY-2.15.1.md](https://github.com/CyanYuzu/AIVoice2-Bridge/blob/main/docs/COMPATIBILITY-2.15.1.md)。

安装时关闭原编辑器。在原程序根目录，将原 `window_size_plugin.dll` 备份为
`aivoice2_window_size_original.dll`，再将本目录的 `window_size_plugin.dll` 复制进去。
正常打开原来的 `aivoice.exe` 即会加载桥接 DLL。原插件注册功能由备份原 DLL 继续完成。
推荐使用包内 `INSTALL.ps1` 安装和卸载，它会按文件内容识别桥接 DLL，处理 Editor 更新后留下的旧备份，并保留当前原厂插件作为还原点；安装到 Program Files 需要管理员权限。

部署新增的功能组件只有一个 DLL。DLL 不调用 CreateProcess、ShellExecute、Python，
不需要启动器、注入器、独立服务器或客户端进程维持 API。
编辑器关闭，API 随之关闭。API 的监听线程、队列和合成工作线程全部属于原编辑器进程。

## 对外协议

协议仍为 2，已有 YMM4 插件与命名管道调用方无需更换请求格式。
`health` 额外返回 `editor_build`、`editor_version`、`abi_profile`，用于说明实际承载的编辑器。
`editor_version` 从 `aivoice.exe` 的文件产品版本动态读取，`editor_build` 按 `aivoice2-<version>-win-x64` 生成；这些字段只用于报告和排障，不参与启动或安装门禁。
`abi_profile` 标识桥内的引擎适配器（当前为 `aitalk-2.13.0-x64`，已在 2.14.1 与 2.15.1 上继续使用）。

本地命名管道：`\\.\pipe\AIVoice2Bridge2-<编辑器PID>`，仅允许本机同一用户访问。
发现文件：`%LOCALAPPDATA%\AIVoice2Bridge\v2\editor-session.json`。
每个连接发送一个 UTF-8 JSON 消息，读取一个 JSON 回复后断开；消息最大 60,000 字节。
成功为 `{"ok":true,"result":...}`，失败为 `{"ok":false,"error":...}`。
不附带、不运行 Python 客户端；任何未来调用方均可使用系统命名管道 API。

| op | 请求内容 | 功能 |
|---|---|---|
| health / ping | 仅 op | ready、pid、fault、队列数量、编辑器版本 |
| voices | 仅 op | 正版声库 ID、名称、采样率、风格标签 |
| parameters | 仅 op | 原引擎参数边界、默认参数 |
| submit | request_id,text,voice,parameters,output_path,language | 提交合成，立即返回任务 |
| status | id | 查询任务与结果 |
| jobs | limit，1 至 100 | 最近任务；大回复需减小 limit |
| cancel | id | 取消排队或正在合成的任务 |
| recover | 仅 op | 空闲时重建桥接器自身 Talker |

示例请求只是协议说明，不会自动启动调用程序：

```json
{"op":"submit","request_id":"example-001","text":"こんにちは。","voice":"YuzukiYukari_ns_48","parameters":{"rate":1.15,"pitch":1.0,"volume":0.9,"emphasis":1.0,"styles":{"J":0.5}}}
```

`output_path` 可省略，默认输出到 `%LOCALAPPDATA%\AIVoice2Bridge\v2\outputs`；
指定时须为绝对 `.wav` 路径，不覆盖已有文件。`language` 默认为 standard，可用 kansai。
每个任务独立设置参数。状态有 queued、running、cancelling、succeeded、failed、cancelled、interrupted。
任务记录保存在 v2/jobs；编辑器异常退出后，原运行任务标记 interrupted，排队任务恢复。
相同 request_id 与相同内容返回同一个任务，不重复合成；不同内容拒绝复用。

调用链：本 DLL → 原厂 `ai_Talker_*` / `ai_TalkerConfig_*` → 原厂引擎 → 原厂音频回调 → WAV。
正常启动与授权由原编辑器完成。桥不调用原厂初始化/认证函数，不修改许可或声库。
使用独立 Talker，API 文本合成不宣称等同于编辑器的全部逐音素项目调谐。

如果官方更新改动了插件入口或引擎 ABI，API 可能报告 `ABI_MISMATCH`、`EDITOR_NOT_READY` 或无法创建命名管道；此时才需要更新桥。当前验证范围见仓库 `docs/COMPATIBILITY-2.15.1.md` 与 `docs/compatibility-validation.json`。
