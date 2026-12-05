# Antigravity (CLI + Desktop) + GitHub Copilot provider (`copilot-api`)

将 Google Antigravity（**桌面版 Antigravity Desktop** 与 **CLI `agy`**）通过本地 `copilot-api`（`v2.10.5+`）接入 GitHub Copilot 模型：

- **Antigravity 桌面版（+ 全局 CLI）**：通过官方 **Enterprise Gateway** 配置（`~/.gemini/config/config.json`）直连本地 `http://127.0.0.1:4141`，或使用 [CC Switch](https://github.com/farion1231/cc-switch) 一键切换。
- **Antigravity CLI (`agy`) 零污染模式**：使用独立快捷命令 `agp`，仅在当前进程注入环境变量，不改动全局配置、不影响原版 Google 账号登录。

```text
Antigravity Desktop / CLI (agy)
  --[Gemini REST /v1beta/models]--> http://127.0.0.1:4141 (copilot-api v2.10.5+)
  --> GitHub Copilot
```

> **说明**：
> - **Antigravity 桌面版（>= `2.15.0`）**：设置 UI 里没有常规 BYOK 输入框，但官方支持通过 **Enterprise Gateway**（`~/.gemini/config/config.json` 顶层 `gateway` 字段，参见[官方 Enterprise Gateway 文档](https://docs.cloud.google.com/gemini/enterprise/docs/ai-developer-tools/connect-enterprise-gateway)）接入自定义网关，协议支持 `genai`（Gemini 原生）和 `openai`。
> - **Antigravity CLI (`agy`)**：同时支持 Enterprise Gateway 与自带 Gemini API Key 模式（`modelProvider: "gemini"` + `GEMINI_API_KEY` + `GOOGLE_GEMINI_BASE_URL`，参见[官方 Authenticate 文档](https://antigravity.google/docs/install?tab=cli#using-a-gemini-api-key)）。
> - 这是本地实践整理，不是 Google / GitHub 官方集成。已在 Windows、Antigravity Desktop `2.36.0`、Antigravity CLI `1.5.24` / `1.5.25`、`caozhiyuan/copilot-api` `v2.10.5` 上验证。

## 文件

| 文件 | 用途 |
| --- | --- |
| [`agp.ps1`](agp.ps1) | Windows 快捷启动脚本（零污染，自动注入环境变量、模型与权限跳过参数） |
| [`agp.cmd`](agp.cmd) | `cmd.exe` shim，直接调用同目录 `agp.ps1` |
| [`agp-settings.json`](agp-settings.json) | 仅本次会话生效的 `--settings` 配置文件（不改动全局 `settings.json`） |

本仓库不包含任何登录凭据、真实令牌、个人路径或私人配置。

---

## 1. 安装 Antigravity CLI (`agy`)

Windows (PowerShell)：

```powershell
irm https://antigravity.google/cli/install.ps1 | iex
```

默认安装到 `%LOCALAPPDATA%\agy\bin\agy.exe` 并加入用户 `PATH`（新开终端生效）。验证安装：

```powershell
agy --version
```

macOS / Linux：

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

---

## 2. 准备并确认本地代理（`copilot-api` v2.10.5+）

Antigravity CLI 在 `modelProvider: "gemini"` 模式下走 **Gemini 原生 REST 协议（`/v1beta/models/...`）**，不走 OpenAI `/v1/chat/completions` 或 `/v1/responses`。

- 老版本 `copilot-api`（例如 `v2.9.19`）没有 `/v1beta/models` 路由，`agy` 直连会直接报 **`HTTP 404 Not Found`**。
- [`caozhiyuan/copilot-api`](https://github.com/caozhiyuan/copilot-api) 最新版（已验证 **`v2.10.5`**）已原生内置 Antigravity 网关模式（`/v1beta/models`）。

升级并启动本地代理后，确认 `/v1beta/models` 返回 `200` 且包含目标 Gemini 模型：

```powershell
curl.exe --noproxy "*" --fail --silent --show-error http://127.0.0.1:4141/v1beta/models
```

若一切正常，返回列表会包含 `models/gemini-4-neon-low` / `medium` / `high` / `xhigh` 等模型。

### 访问范围与安全提示

- 请确保代理仅监听本机回环地址（`--host 127.0.0.1 --port 4141`），不要将无认证代理暴露到局域网或公网。
- 如果你的 `copilot-api` 开启了客户端 `auth.apiKeys`，`agp.ps1` 会自动从 `%USERPROFILE%\.local\share\copilot-api\config.json` 读取第一个 Key；未开启客户端鉴权时使用占位值 `copilot-api-local`（`agy` 启动时要求 `GEMINI_API_KEY` 非空）。

---

## 3. 配置零污染快捷命令 `agp`（推荐）

将本仓库中的三个文件放到已在用户 `PATH` 里的目录（例如 `%LOCALAPPDATA%\gc2cc\bin` 或自定义 `bin` 目录）：

- `agp.ps1`
- `agp.cmd`
- `agp-settings.json`

### 为什么推荐独立脚本而不是写死全局配置？

1. **零污染**：仅在 `agp` 进程内设置 `GOOGLE_GEMINI_BASE_URL` 与 `GEMINI_API_KEY`，不会干扰你已有的 Gemini CLI（如 `~/.gemini/.env`）或原版 Google 账号登录的 `agy`。
2. **避免直接改 `~/.gemini/antigravity-cli/settings.json` 导致裸跑报错**：官方 `agy` 只要在全局 `settings.json` 写了 `"modelProvider": "gemini"`，在没 export `GEMINI_API_KEY` 的终端里直接运行 `agy` 会拒绝启动。
3. **规避 Windows PowerShell 5.1 引号剥离问题**：`agp.ps1` 通过 `--settings agp-settings.json` 传入文件路径，而不是把内联 JSON 字符串拼在命令行里。

### 常用命令

```powershell
# 交互模式（默认 gemini-4-neon-medium + 跳过全部权限确认 + 允许访问工作区外文件）
agp

# 指定其他模型或推理档位
agp --model gemini-4-neon-high

# 单次非交互调用
agp -p "Reply with only: OK"

# 查看模型列表（子命令不会错误附带 --model / --dangerously-skip-permissions）
agp models
```

---

## 4. 手动 / 全局持久化方式（备选）

如果不想用脚本、只在当前终端临时跑一次：

```powershell
$env:GEMINI_API_KEY = "copilot-api-local"
$env:GOOGLE_GEMINI_BASE_URL = "http://127.0.0.1:4141"
agy --settings '{"modelProvider":"gemini"}' --model gemini-4-neon-medium
```

如果要全局持久化，在 `%USERPROFILE%\.gemini\antigravity-cli\settings.json`（macOS/Linux 为 `~/.gemini/antigravity-cli/settings.json`）写入：

```json
{
  "modelProvider": "gemini"
}
```

并长期导出环境变量 `GEMINI_API_KEY` 与 `GOOGLE_GEMINI_BASE_URL=http://127.0.0.1:4141`。注意：**只设环境变量不写 `modelProvider: "gemini"` 不会生效**。

---

## 5. Antigravity 桌面版（Antigravity Desktop）接入本地 4141 网关

Antigravity 桌面版与 `agy` CLI 共享同一份用户级配置文件 `%USERPROFILE%\.gemini\config\config.json`（macOS / Linux 为 `~/.gemini/config/config.json`）。通过写入顶层 `gateway` 字段即可让桌面版走本地 `copilot-api` 4141 端口。

### 方式 A：直接编辑 `config.json`（推荐，无需额外软件）

打开 `%USERPROFILE%\.gemini\config\config.json`，**保留原有的 `plugins`、`sidecars`、`userSettings` 等字段不动**，在顶层加入 `gateway`：

```json
{
  "gateway": {
    "enabled": true,
    "url": "http://127.0.0.1:4141",
    "apiKey": "copilot-api-local",
    "wireProtocol": "genai"
  }
}
```

- **模型列表**：不写 `models` 字段时，Antigravity 会自动从 `http://127.0.0.1:4141/v1beta/models` 拉取完整模型列表。如果希望指定默认模型或只暴露部分模型，可以在顶层追加 `models`：
  ```json
  "models": {
    "defaultModelId": "gemini-4-neon-medium",
    "list": [
      { "modelId": "gemini-4-neon-medium" },
      { "modelId": "gemini-4-neon-high" }
    ]
  }
  ```
- **API Key**：如果 `copilot-api` 开启了客户端 `auth.apiKeys`，请把 `apiKey` 替换为实际 Key；未开启鉴权时填任意非空占位值（如 `copilot-api-local`）即可。
- **生效方式**：**重启 Antigravity 桌面版**（桌面版仅在启动时读取网关配置与模型列表，且从开始菜单 / Dock 启动通常不继承终端环境变量）。

#### 验证是否生效

- **桌面版**：重启后底部状态栏应显示 `Connected: Enterprise Gateway`（Account Settings 显示 `Enterprise Gateway Mode Active`），模型选择器中会出现 4141 返回的模型列表（如 `Gemini 4 Neon (github-copilot) (Medium)` 等）。
- **命令行快速自检**（可先在不改 `config.json` 的情况下用环境变量验证连通性）：
  ```powershell
  $env:AGY_LLM_GATEWAY_URL = "http://127.0.0.1:4141"
  $env:AGY_LLM_GATEWAY_API_KEY = "copilot-api-local"
  $env:AGY_LLM_GATEWAY_WIRE_PROTOCOL = "genai"
  agy -p "Reply with only: GATEWAY_OK" --model gemini-4-neon-medium
  ```

#### 注意事项与切回官方 Google 账号

- **与 Google 账号互斥**：开启 `gateway.enabled: true` 后，Antigravity 桌面版与直接裸跑的 `agy` CLI 都会走网关模式，不再使用 Google 账号登录态与订阅额度。
- **切回官方账号**：将 `gateway.enabled` 改为 `false`（或移除 `gateway` 字段），然后重启桌面版即可恢复 Google 账号登录。

### 方式 B：使用 CC Switch 可视化一键切换

如果需要频繁在本地 `4141`、其他第三方中转站和官方 Google 账号之间切换，可以使用 [**CC Switch (`farion1231/cc-switch`)**](https://github.com/farion1231/cc-switch)（`v4.0.45+`）：

- 在 Antigravity 页面添加自定义 Provider（地址填 `http://127.0.0.1:4141`，协议选 `genai`，Key 填 `copilot-api-local` 或实际 Key）。
- 切换卡片时，CC Switch 会自动读写 `~/.gemini/config/config.json` 顶层的 `gateway` / `models`（或通过其本地路由代理 `http://127.0.0.1:15721/agy` 转发，支持用量统计与故障转移）；切回官方卡片时会自动清除网关配置。
- 每次切换 Provider 或变更模型后，同样需要**重启 Antigravity 桌面版**。

---

## 6. 跳过所有权限确认（Bypass）及 FAQ

`agp` 默认开启两项配置以实现全自动执行（高风险，请在受信任环境使用）：

1. CLI 参数 `--dangerously-skip-permissions`（对应 `always-proceed`）：自动放行文件修改、终端命令、网络请求与 MCP 工具，不再逐次弹窗确认。
2. `agp-settings.json` 中的 `"allowNonWorkspaceAccess": true`：允许读写当前工作区之外的文件。

### 为什么加了 `--dangerously-skip-permissions`，进去后右下角还是显示 `auto`？

这是**正常现象**，权限跳过已经生效：

- Antigravity CLI 的状态栏执行模式只有 `default` / `accept-edits` / `auto` / `plan` 四种，**没有单独的 `bypass` 模式标签**；从 `v1.5.7` 起在支持的平台上默认显示 `auto`。
- `--dangerously-skip-permissions`（`always-proceed`）是**凌驾于所有执行模式之上的全局权限覆盖**，不会改掉右下角的 `auto` 文字，但会覆盖所有常规审批提示（除非命中你手动配置的 `ask` / `deny` 规则）。

### 如何确认走的是本地代理，而不是消耗自己的 Google 账号额度？

- 启动时务必输入 **`agp`**（而不是裸跑 `agy`）。
- 顶部横幅若显示你的 Gmail / `Google AI Ultra` 等 Google 订阅信息，说明运行的是原版 `agy` 账号登录态；运行 **`agp`** 时，横幅会显示 **`Gemini API key`**，并且本地 `copilot-api` 日志会出现 `POST /v1beta/models/...` 请求记录。

---

## 7. 排错与已知注意点

### 1) `gemini-4-neon` 工具调用回传报 `400 invalid_tool_call_format`（已定位根因并给出修复补丁）

在未打补丁的 `copilot-api` `v2.10.5` 上，纯文本对话可以返回 `200 OK`，但触发工具调用（如 `run_command`）并在下一轮回传结果时会报：

```text
Error 400: Please ensure that the number of function response parts is equal to the number of function call parts of the function call turn. (invalid_tool_call_format)
```

**根因**：

- Antigravity CLI (`agy` `1.5.24`) 在第二轮请求中发送 `functionResponse` 时，把该条 `contents` 的 `role` 设成了 **`"model"`**（而不是 `"user"` / `"function"`）：
  ```json
  { "role": "model", "parts": [{ "functionResponse": { "id": "...", "name": "run_command", "response": { ... } } }] }
  ```
- `copilot-api` `v2.10.5` 的 `translateGoogleToMessages`（源码 `src/routes/google/messages-translation.ts`，打包在 `resources/server/server-*.js`）直接按 `content.role === "model"` 把它归入 `pendingModelContents` -> `translateModelParts()`；而 `translateModelParts()` 只处理 `thought` / `functionCall` / `text`，会**静默丢弃 `functionResponse`**，导致发给上游的请求只有 assistant `tool_use` 而缺少对应的 `tool_result`。

**修复（一行补丁）**：

在 `copilot-api` 的 `translateGoogleToMessages` 中（源码 `src/routes/google/messages-translation.ts` 或打包产物 `resources/server/server-*.js`），仅当 `role === "model"` 且不包含 `functionResponse` 时才走模型分支：

```js
// 修改前
if (content.role === "model") {
  pendingModelContents.push(normalizedParts);
  continue;
}

// 修改后
if (content.role === "model" && !normalizedParts.some((part) => Boolean(part.functionResponse))) {
  pendingModelContents.push(normalizedParts);
  continue;
}
```

Windows 本地已安装 `copilot-api` `v2.10.5` 的一键补丁脚本（需管理员权限，自动先备份 `.bak`）：

```powershell
$serverDir = 'C:\Program Files\Copilot API Gateway\v2.10.5\resources\server'
$target = (Get-ChildItem -Path $serverDir -Filter 'server-*.js' | Select-Object -First 1).FullName
Copy-Item -Path $target -Destination "$target.bak" -Force

$content = [System.IO.File]::ReadAllText($target, [System.Text.Encoding]::UTF8)
$old = 'if (content.role === "model") {'
$new = 'if (content.role === "model" && !normalizedParts.some((part) => Boolean(part.functionResponse))) {'
if ($content.Contains($old)) {
    [System.IO.File]::WriteAllText($target, $content.Replace($old, $new), [System.Text.UTF8Encoding]::new($false))
}

Restart-Service -Name '<your-service-name>' -Force
```

> 打完补丁并重启本地代理后，实测通过 `agp` 直连 `http://127.0.0.1:4141`：
> - 多轮串行工具调用（`run_command` -> 读取工作区外文件 -> 再次 `run_command`）全部 `HTTP 200`、退出码 `0`。
> - 单轮并行多工具调用（同时执行多条命令）全部 `HTTP 200`、退出码 `0`。
> - `/v1/models` 等其他代理接口（Codex / Claude）不受影响。
>
> 如后续升级新版 `copilot-api`，请确认上游是否已合入该修复，避免升级覆盖补丁。

### 2) Windows NSSM 服务升级 `copilot-api` 时报 `Cannot find module 'C:\Program'`

如果你的本地 4141 代理是以 Windows NSSM 服务运行，且 `main.js` 位于带空格路径（如 `C:\Program Files\Copilot API Gateway\v2.10.5\resources\server\main.js`）：

- 在 Windows PowerShell 5.1 中直接执行 `& nssm.exe set <service> AppParameters '"C:\Program Files\..." ...'` 时，内层双引号会被 PowerShell 传参剥离，导致 `node.exe` 启动时报错 `Cannot find module 'C:\Program'`。
- **解决方法**：用管理员权限直接写入服务注册表项（即 `nssm set` 的底层存储），即可精确保留引号：

```powershell
$regPath = 'HKLM:\SYSTEM\CurrentControlSet\Services\<your-service-name>\Parameters'
$params  = '"C:\Program Files\Copilot API Gateway\v2.10.5\resources\server\main.js" start --host 127.0.0.1 --port 4141'
Set-ItemProperty -Path $regPath -Name 'AppParameters' -Value $params
```
