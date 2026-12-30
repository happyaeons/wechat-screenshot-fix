# WeChat Screenshot Fix · Mac 0.1.0

[简体中文](./README.md) · **English**

If macOS can capture other windows but reports “Could not capture window image” when you select the main WeChat window, this tool may help. Results can vary by device and WeChat version.

## Download

[Download for Mac](https://github.com/happyaeons/wechat-screenshot-fix/raw/main/downloads/WeChatWindowRepair-macOS.zip) · [SHA-256 checksum](https://github.com/happyaeons/wechat-screenshot-fix/blob/main/downloads/WeChatWindowRepair-macOS.zip.sha256)

## How to use

The app interface is in Simplified Chinese. The Chinese button labels below match what you’ll see on screen.

1. Save any drafts, switch to WeChat, and press ⌘Q to quit.
2. Open `微信截图修复.app` and click **备份并修复** (Back Up and Repair), or double-click `修复微信截图.command`. Choose just one method.
3. Wait for WeChat to reopen. Sign in again if prompted. Press ⇧⌘4, then Space, and click the main WeChat window to test the screenshot.
4. In the app, select **截图已恢复** (Screenshots Work Again) or **仍有问题** (Still Having Trouble) based on the result.

The tool backs up your settings automatically and leaves your chat history intact. Some WeChat preferences may reset.

> **Optional scripts** · If you use the app, you can skip the scripts. To use the scripts, keep both files together in the same folder with their original names.
>
> - `修复微信截图.command` starts the backup and repair as soon as you double-click it. There’s no second confirmation.
> - `恢复上次配置.command` undoes the last repair. Double-click it, type `y`, and press Return to confirm. Press Return without typing anything to cancel.

## First launch

Requires macOS 13 or later on an Apple silicon or Intel Mac. This unofficial app has an ad hoc signature and has not been notarized by Apple.

If macOS cannot verify the developer, check the download source first. Only if you trust the app, go to **System Settings → Privacy & Security**, locate the app, and click **Open Anyway**. If macOS warns that the app will damage your computer, stop. [Read Apple’s safety guidance](https://support.apple.com/en-us/102445)

### Allow the repair app to access the WeChat folder

1. Open the Apple menu  in the top-left corner of your Mac screen and choose **System Settings → Privacy & Security → Files & Folders**.
2. Find **微信截图修复.app** and click the **ⓘ** button at the far right of that row.
3. Under **Access Protected Folders**, turn on the switch next to **WeChat** (微信), then click **Done**.

## Backup and restore

Quit WeChat. In the app, click **恢复上次配置** (Restore Previous Settings), or double-click `恢复上次配置.command` and follow the prompt.

The tool backs up your current settings before restoring. Click **打开备份** (Open Backups) to view local backups. Keep them private.

If the process is interrupted, keep your backups and avoid running the tool repeatedly.

## Changelog

**0.1.0** · Automatic backups, repair, and restore. You can now confirm in the app whether screenshots work again.

## ⭐ Support the project

If this tool helped, consider starring the [project on GitHub](https://github.com/happyaeons/wechat-screenshot-fix).

The app shows a one-time invitation only after you select **截图已恢复** (Screenshots Work Again). Choose **下次再说** (Not Now) to dismiss it. Starring the project is optional.
