# iOS Codex Remote：在同一台 iPhone 上用原生 ChatGPT 操控本地 Codex

**2026 年 12 月 30 日，iPhone 真机概念验证成功。**

让同一台 iPhone 同时充当 Client（原生 ChatGPT App）和 Host（a-Shell mini 内嵌的 Codex App Server），通过 OpenAI 官方 Remote Control 云端中继建立双向通信。不需要电脑、第二台手机、越狱或自建服务器。

这是独立实验项目，不代表 OpenAI 或 a-Shell 官方支持 iOS 作为 Host。

## 复现步骤

1. 安装支持 Codex 和 Execute Long Command 的当前版 a-Shell mini，使用支持 LongRunningIntent 的 iOS 版本（真机实验为 iOS 27.2.x 系列）。
2. 在 a-Shell 登录 Codex，使用和 ChatGPT App 一致的账号/工作区，并开启 MFA。
3. 将仓库中的两个 .sh 文件保存到 a-Shell mini 的 Documents 目录。
4. 在终端运行一次初始配对：

   ```sh
   RUST_LOG=warn dash ~/Documents/codex_pair.sh
   ```

   等待 `PAIRING LINK READY`，在同一台设备上点击链接完成配对。链接及短码是敏感认证凭证，请勿截图公开或上传仓库。配对后停止这个脚本。
5. 在系统快捷指令中新建 **Execute Long Command**（a-Shell mini）动作，输入：

   ```sh
   dash ~/Documents/codex_long.sh
   ```

6. 运行快捷指令，看到灵动岛显示 `Check 1/30: connected` 后，切换到 ChatGPT，选择已配对的 `localhost` 环境。
7. 让 ChatGPT 实际运行 `pwd`、`uname -a` 和 `python3 -c 'print("REMOTE_TEST_OK")'` 并返回结果。

后台脚本默认进行 30 次真实状态查询，每隔约 10 秒一次（约五分钟）。它会以实际完成的检查数报告进度，并将诊断信息写入同目录的 `codex_long.log`，不生成新的配对凭证。测试结束仅关闭当前实例的远程控制，不撤销配对。

可以将参数改成 `180 10` 请求 30 分钟的测试窗口，但 iOS 是否允许持续这么久仍需验证。

## 已验证与未验证的边界

- 已验证：同一台 iPhone 登录、云端注册、配对、后台连接、ChatGPT 中执行本地 Shell 和 Python、读取 a-Shell 文件列表、自动回传结果。
- 未验证：无限期后台运行、打开 ChatGPT 自动启动及防重复实例，iPad 兼容性和 Sony 电视的 ADB 端到端连接（当次连接超时）。
- 这不是 ChatGPT 获得整个 iOS 系统权限；只能使用 a-Shell 及其 Codex 执行环境已有的权限。

## 典型报错

- `403 Multi-factor authentication required`：启用账号 MFA，必要时重新登录 CLI。
- `127`：确保通过显式路径 `~/Documents/codex_long.sh` 调用。
- `timeout`：LongRunningIntent 需要报告进度，且仍受 iOS 生命周期和资源管理限制。
- Host 显示离线：配对和保持在线是不同问题；在终端运行的 Codex 可能在切换 App 时被暂停，尝试后台快捷指令。
- 后台脚本日志可用 `cat ~/Documents/codex_long.log` 查看；分享前检查并删除敏感内容。

详细技术原理、上游资料、真机证据与边界见 [README](README.md) 和 [VERIFICATION](VERIFICATION.md)。
