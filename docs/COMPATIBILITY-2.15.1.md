# 2.15.1 兼容性验证与取消版本校验

验证日期：2026-12-16。对应桥版本：0.2.0。

## 背景

官方 A.I.VOICE2 Editor 2.15.1 更新了 `aivoice.exe`、`data/app.so` 和原厂 `window_size_plugin.dll`；
桥调用的 `aitalk_engine.dll` 与 2.14.1 保持相同 SHA-256。旧版 0.1.x 会在 DLL 启动和安装时核对
Editor 版本号及核心文件 SHA-256，因此即使 ABI 没有变化，也会被白名单直接拒绝。

官方 2.13.0、2.14.1、2.15.1 之间没有改动桥依赖的插件入口、原插件注册方式和
`aitalk_engine.dll` 的 Talker ABI。为每个 Editor 版本维护一组指纹只会增加维护成本，并让用户每次更新 Editor 后等待新的桥发布，因此 0.2.0 移除了 Editor 版本与文件 SHA-256 门禁。

## 改动

- **DLL**：移除 `verified_builds` 配置与文件哈希/版本拒绝逻辑；原插件仍照常加载并转发 `WindowSizePluginRegisterWithRegistrar`。
- **动态版本字段**：`health` 与 `editor-session.json` 的 `editor_version` 从 `aivoice.exe` 文件产品版本读取，`editor_build` 动态生成为 `aivoice2-<version>-win-x64`；它们只用于报告，不再作为启动门禁。协议仍为 2。
- **安装器**：不再读取 Editor 构建指纹表。它仍校验包内桥 DLL 自身的 SHA-256，并通过文件中的 `AIVoice2Bridge_GetProtocolVersion` 导出特征识别桥；Editor 更新后会把旧原厂备份归档、用当前原厂插件建立新备份，再安装桥。
- **构建**：删除生成嵌入式构建指纹的脚本与头文件，DLL、安装器、发行包不再依赖 `editor-builds.json`。
- 不校验 Editor 版本/哈希不代表保证所有未来版本永久兼容；若官方改动插件入口或引擎 ABI，仍需更新桥。

## 2.15.1 文件情况

| 文件 | 2.15.1 SHA-256 | 与 2.14.1 对比 |
|---|---|---|
| `aivoice.exe` | `ccb0e9d03e93e380d189e96832f104bee635b500fe75e70db67592a95bda8aba` | 改变 |
| `data/app.so` | `8d120ce3c0dddefc82745957c3c8bebe6e1414259e558d7c1e0492e2ecad0824` | 改变 |
| `Lib/AITalk/aitalk_engine.dll` | `711aa449c58754bd89402093e077695e8e6175159623c8cf063b979aa3515c17` | 未改变 |
| 原厂 `window_size_plugin.dll` | `398ba5db8032636d34bd913ade0a3177e777887008699b9b61e1ae9cf2edbe6e` | 改变 |

2.15.1 原厂插件作为 `aivoice2_window_size_original.dll` 保留；桥 DLL 为 0.2.0，SHA-256
`098250379cb224c533b90325e7d1dda31c8680a420a8bc02a3419320baeb00ad`。

## 实机验证

本机已安装的 A.I.VOICE2 Editor 2.15.1，8 个已授权声库。通过官方插件入口正常打开 Editor 后：

| 项目 | 结果 |
|---|---|
| `health` ready / 协议 2 / `fault=null` | 通过 |
| `health` 动态报告 `editor_version=2.15.1`、`editor_build=aivoice2-2.15.1-win-x64` | 通过 |
| 全部 8 个声库可用 | 8/8 |
| 合成、参数、队列、取消、恢复及错误路径 | 77/77 |
| 正常关闭、重启自动加载、中断/恢复、历史与波形一致性 | 14/14 |
| 桥 DLL、原厂插件、`aitalk_engine.dll` 同时加载 | 通过 |

验证脚本：`scripts/test-dropin.ps1`、`scripts/test-dropin-restart.ps1`。
安装器夹具：`scripts/test-installer.ps1` 32/32 通过；发布包与来源检查：`scripts/test-package.ps1` 11/11、
`scripts/test-build-provenance.ps1` 4/4 通过。

## 验证边界

- 本轮只在 2.15.1 上重新执行完整实机测试。2.13.0、2.14.1 的旧测试记录仍保留在
  [compatibility-validation.json](compatibility-validation.json) 与
  [COMPATIBILITY-2.14.1.md](COMPATIBILITY-2.14.1.md)；0.2.0 的改动没有修改引擎适配层。
- 本次没有对 2.15.1 的 `data/app.so` 做完整 Dart AOT 等价证明；验证依赖真实编辑器启动、插件模块加载和完整 API 回归。
- 未覆盖长期压力、所有未来 Editor 版本或听感质量。若官方更换插件入口或引擎 ABI，API 可能报告
  `ABI_MISMATCH` 或无法就绪；此时应查看 `%LOCALAPPDATA%\AIVoice2Bridge\v2\last-fault.json` 并更新桥。
