# 微信截图修复 · Mac 测试版 0.1.0

如果 Mac 自带截屏可以截取其他窗口，却在选择微信主窗口时提示「无法捕捉窗口图像」，可以试试这个工具。效果可能因微信版本和设备而异。

[下载 Mac 版](https://github.com/happyaeons/wechat-screenshot-fix/raw/main/downloads/WeChatWindowRepair-macOS.zip) · [校验值](https://github.com/happyaeons/wechat-screenshot-fix/blob/main/downloads/WeChatWindowRepair-macOS.zip.sha256)

## 使用方法

> **脚本提示**　用 App 修复或恢复时，无需运行脚本。若使用脚本，请把以下两个文件放在同一文件夹，保留原文件名。
>
> - `修复微信截图.command` 用于修复截图故障。双击即开始备份和修复，无需再次确认。
> - `恢复上次配置.command` 仅在需要撤销修复时使用。双击后输入 `y` 并按回车确认，直接按回车可取消。

1. 保存正在编辑的内容，切回微信，按 ⌘Q 完全退出。
2. 打开「微信截图修复.app」，点击「备份并修复」。或直接双击「修复微信截图.command」。两种方式任选一种即可。
3. 等微信重新打开，必要时重新登录。按 ⇧⌘4，再按空格，点击微信主窗口，验证截图。

工具会自动备份，不会删除聊天记录。部分微信偏好设置可能重置。

## 首次打开

支持 macOS 13 及以上版本，适用于 Apple 芯片和 Intel Mac。此非官方测试版仅有本地临时签名，未经 Apple 公证。

如果 macOS 提示无法验证开发者，请先核实下载来源。确认可信后，前往「系统设置 → 隐私与安全」，找到该 App，点击「仍要打开」。如果系统提示软件会损害电脑，请停止使用。[查看 Apple 的安全说明](https://support.apple.com/zh-cn/102445)

## 恢复上次配置

退出微信，在工具中点「恢复上次配置」，或双击「恢复上次配置.command」并按提示确认。

恢复前会自动备份当前设置。点击「打开备份」可查看本机备份，请勿将备份分享给他人。

如果操作中断，请保留备份，避免连续运行。

<details>
<summary>开发者选项</summary>

在安装了 Python 3 和 Apple 命令行开发工具的 Mac 上，进入源码目录后运行以下命令。

```sh
# 运行模拟测试，不启动微信
python3 -IB tests/test_repair.py -v

# 构建 App 并生成下载包
./scripts/build.zsh
```

</details>
