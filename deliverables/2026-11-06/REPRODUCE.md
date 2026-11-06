# ChatGPT Windows 桌面版中文化复现手册

## 1. 目标

在 Windows 上将 ChatGPT 桌面应用的界面语言持久化为简体中文。

本方案：

- 只修改 ChatGPT 桌面应用的界面语言。
- 不修改回答语言、聊天记录和账号数据。
- 不修改或重新签名 `app.asar`。
- 通过用户级启动脚本实现持久化。

本方案不是 OpenAI 官方中文切换接口。ChatGPT 更新后必须重新验证内部功能层是否仍然存在。

## 2. 已验证基线

- 系统：Windows。
- 应用显示名称：ChatGPT。
- MSIX 包名：`OpenAI.Codex`。
- 包族名：`OpenAI.Codex_2p2nqsd0c76g0`。
- 最终验证版本：`26.1029.7803.0`。
- 用户配置：`%USERPROFILE%\.codex\config.toml`。
- 目标配置：

  ```toml
  [desktop]
  localeOverride = "zh-CN"
  ```

- 运行时功能层 ID：`72216192`。
- 需要开启的参数：`enable_i18n = true`。
- 本地调试端口：`127.0.0.1:9321`。

版本号仅用于说明已验证范围，不要求目标机器使用同一旧版本。脚本会自动查找当前安装版本。

## 3. 根因

此问题不是缺少中文语言包。应用安装资源中已有简体中文，且配置也能保存 `zh-CN`。实际原因是：

1. 应用内部语言功能层未启用。
2. 某些环境下 `statsig-state.json` 写入失败，导致 Statsig 初始化异常。
3. ChatGPT 新版本会忽略通过 `NODE_OPTIONS` 注入的钩子。
4. 功能层只在当前进程内生效，普通重启会恢复英语。

因此不能只执行“设置语言后重启”，也不能修改安装包。

## 4. 交付文件

```text
ChatGPT桌面中文化复现包/
├─ REPRODUCE.md
├─ manifest.json
├─ checksums.sha256
├─ assets/
│  └─ chatgpt-app-light.ico
├─ scripts/
│  ├─ install-chatgpt-zh-cn.ps1
│  ├─ launch-chatgpt-zh-cn.ps1
│  ├─ launch-chatgpt-zh-cn.vbs
│  └─ uninstall-chatgpt-zh-cn.ps1
├─ evidence/
│  └─ verification.log
└─ records/
   └─ ChatGPT中文界面对话记录.txt
```

操作脚本是正式交付内容，其他 AI 不应只根据聊天摘要重新编写。

## 5. 执行顺序

### 5.1 保留安装目录

将整个 `ChatGPT桌面中文化复现包` 放在长期保留的位置。不要安装后移动或删除该目录，因为桌面、开始菜单和登录启动快捷方式会引用它。

### 5.2 安装持久启动入口

在 PowerShell 中执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<安装目录>\scripts\install-chatgpt-zh-cn.ps1"
```

安装脚本会：

1. 备份目标机器原有的桌面 `ChatGPT.lnk`。
2. 将桌面快捷方式替换为中文启动器。
3. 创建开始菜单 `ChatGPT 中文` 入口。
4. 创建登录启动入口。

原快捷方式备份位置：

```text
<安装目录>\backup\ChatGPT-原始快捷方式.lnk
```

### 5.3 启动并注入

双击桌面 `ChatGPT`，或运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<安装目录>\scripts\launch-chatgpt-zh-cn.ps1"
```

启动器会：

1. 查找当前安装的 `ChatGPT.exe`。
2. 以本机回环地址 `127.0.0.1:9321` 启动远程调试端口。
3. 连接 Electron DevTools Protocol。
4. 包装 Statsig 客户端的 `getLayer`。
5. 对功能层 `72216192` 强制返回 `enable_i18n = true`。
6. 调用 `updateUserSync` 触发 React 重新渲染。

首次启动可能等待约 1 分钟，这是为了保证安装包和应用服务完全启动。

## 6. 前置检查

执行前应检查：

```powershell
Get-Content -Raw "$env:USERPROFILE\.codex\config.toml"
```

确认存在：

```toml
[desktop]
localeOverride = "zh-CN"
```

还应确认应用内语言列表包含“简体中文”。若配置不是 `zh-CN`，先让用户在设置中选择简体中文，或写入该配置。

## 7. `statsig-state.json` 修复分支

只有在日志中出现 `EXDEV`、`Failed to initialize host Statsig identity` 或应用无法正常加载功能层时，才执行此分支。

优先检查逻辑目录：

```text
%APPDATA%\Codex\web\Codex
```

如果没有找到，使用 MSIX 实际用户数据目录：

```text
%LOCALAPPDATA%\Packages\OpenAI.Codex_2p2nqsd0c76g0\LocalCache\Roaming\Codex\web\Codex
```

缺失文件名为：

```text
statsig-state.json
```

文件内容格式：

```json
{"statsig-stable-id":"<为当前机器生成的 UUID>"}
```

不要复制示例机器上的 UUID。应使用目标机器新生成的 GUID。该文件必须保留在 ChatGPT 自己的数据目录，不能移动到交付包后删除。

## 8. 成功验收

安装日志：

```text
<安装目录>\scripts\chatgpt-zh-cn-cdp.log
```

成功时必须包含：

```text
patchResult=True
verification={"hasRoot":true,"hasClient":true,"enableI18n":true,...}
```

人工验收：

- 菜单、设置和按钮显示简体中文。
- 关闭 ChatGPT 后，通过桌面 `ChatGPT` 或开始菜单 `ChatGPT 中文` 重新打开，界面仍为中文。
- 重启 Windows 后，登录启动入口仍能应用补丁。
- 聊天记录、登录状态和原有设置保持正常。

注意：日志中的 `lang` 可能仍为 `"en"`，即使界面已经显示中文。最终应以 `enableI18n=true` 和界面实际显示为准。

## 9. 失败分支

| 现象 | 处理方法 |
|---|---|
| 配置不是 `zh-CN` | 修正 `[desktop] localeOverride` |
| 日志出现 `EXDEV` 或 Statsig 初始化失败 | 执行第 7 节状态文件修复 |
| 无调试端口 | 确认应用已完全退出，再通过启动器启动 |
| DevTools WebSocket 中断 | 不要在注入后刷新页面；直接注入当前页面 |
| `enableI18n=true` 但界面未变化 | 确认已调用 `updateUserSync` |
| 应用升级后失效 | 重新检查功能层 ID、`enable_i18n` 参数和应用资源 |
| 普通开始菜单 AppX 条目仍打开英文 | 使用新建的 `ChatGPT 中文` 入口 |

## 10. 回滚

执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<安装目录>\scripts\uninstall-chatgpt-zh-cn.ps1"
```

卸载脚本会：

1. 删除开始菜单和登录启动入口。
2. 恢复原桌面 `ChatGPT.lnk`。
3. 保留补丁文件和日志，便于再次安装或审计。

## 11. 安全与限制

- 调试端口只监听 `127.0.0.1`。
- 不修改签名安装包，不修改账号或聊天内容。
- 功能层 ID、CDP 结构和应用内部实现不是稳定公开 API，升级后可能变化。
- 不要使用来源不明的第三方语言包。
- 不要把个人用户名、ChatGPT 稳定 ID、访问令牌或真实聊天记录放入交付材料。
