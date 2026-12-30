import AppKit
import SwiftUI

@main
struct WindowRepairApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene {
        Window("微信截图修复", id: "repair") {
            RepairView().environmentObject(delegate)
        }
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var confirm = false
    @Published var prompt = StarPrompt()
    @Published var showInvitation = false
    @Published var title = "准备就绪"
    @Published var detail = "在微信按 ⌘Q 完全退出。修复后微信将重新打开，部分偏好可能重置。"
    @Published var icon = "info.circle"
    @Published var failure = false
    @Published var working = false
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { !working }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        working ? .terminateCancel : .terminateNow
    }
    func setBusy(_ busy: Bool) {
        working = busy
        NSApp.mainWindow?.standardWindowButton(.closeButton)?.isEnabled = !busy
    }
}

struct RepairView: View {
    @EnvironmentObject var control: AppDelegate
    private var vault: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("微信配置备份/WindowRepair")
    }

    var body: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 84, height: 84)
            VStack(spacing: 6) {
                Text("微信截图修复").font(.system(size: 25, weight: .bold))
                Text("为无法截取微信主窗口的情况重建本地配置。")
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 12) {
                Label("先备份并校验两个全局配置文件", systemImage: "externaldrive.badge.checkmark")
                Divider()
                Label("仅在本机操作，保留聊天记录", systemImage: "lock.shield")
            }.frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).background(.primary.opacity(0.047), in: RoundedRectangle(cornerRadius: 13))
            HStack(alignment: .top, spacing: 10) {
                if control.working {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: control.icon).foregroundColor(control.failure ? .orange : .secondary)
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(control.title).fontWeight(.semibold)
                    Text(control.detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 0)
            }.frame(minHeight: 64, alignment: .topLeading)
            HStack {
                Button("打开备份") {
                    if FileManager.default.fileExists(atPath: vault.path) {
                        NSWorkspace.shared.open(vault)
                    } else {
                        control.title = "还没有备份"
                        control.detail = "首次修复时会在个人目录的「微信配置备份」中创建 WindowRepair 文件夹。"
                    }
                }
                Button("恢复上次配置") { control.confirm = true }
                Spacer()
                if control.prompt.awaitingConfirmation {
                    Button("仍有问题") { verify(false) }
                    Button("截图已恢复") { verify(true) }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("备份并修复") { start(restore: false) }
                        .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                }
            }.controlSize(.large).disabled(control.working)
        }
        .padding(.horizontal, 28).padding(.top, 22).padding(.bottom, 26).frame(width: 530)
        .alert("✓ 截图恢复正常", isPresented: $control.showInvitation) {
            Button("下次再说", role: .cancel) {}
            Button("⭐ 前往 GitHub") {
                if !NSWorkspace.shared.open(StarPrompt.project) {
                    control.detail = "请在浏览器打开 " + StarPrompt.project.absoluteString
                }
            }
        } message: {
            Text("如果这个小工具帮到了你，欢迎在 GitHub 上点一颗星，支持后续更新。")
        }
        .alert("恢复上次配置？", isPresented: $control.confirm) {
            Button("取消", role: .cancel) {}
            Button("确认恢复") { start(restore: true) }
        } message: {
            Text("将先备份当前配置，再恢复本工具最近一次尚未撤销的修复备份。原来的截图问题也可能回来。")
        }
    }

    private func verify(_ recovered: Bool) {
        guard !control.working, control.prompt.awaitingConfirmation else { return }
        let invite = control.prompt.answer(recovered: recovered)
        control.title = recovered ? "截图恢复正常" : "截图仍有问题"
        control.detail = recovered ? "可以关闭工具了。请保留本次备份。" : "请保留备份，避免反复修复。需要撤销时请先退出微信，再点「恢复上次配置」。"
        control.icon = recovered ? "checkmark.circle.fill" : "info.circle"
        control.showInvitation = invite
    }

    private func start(restore: Bool) {
        guard !control.working else { return }
        guard let script = Bundle.main.url(forResource: "repair", withExtension: "command") else {
            control.title = "找不到修复脚本"
            control.detail = "请使用完整的应用程序。"
            return
        }
        _ = control.prompt.answer(recovered: false)
        control.setBusy(true)
        control.failure = false
        control.title = restore ? "准备恢复" : "准备备份"
        control.detail = "若微信仍在运行，请在微信中按 ⌘Q 退出。"
        Task { @MainActor in
            defer { control.setBusy(false) }
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-f", script.path, restore ? "--restore" : "--repair"]
            process.standardOutput = pipe
            process.standardError = pipe
            do {
                try process.run()
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    if !line.isEmpty { control.detail = line }
                    if line.hasPrefix("微信仍") { control.title = "等待微信退出" }
                    if line.hasPrefix("备份已通过") { control.title = "备份校验通过" }
                    if line.hasPrefix("两个原件") || line.hasPrefix("已放回") { control.title = "等待微信启动" }
                }
                process.waitUntilExit()
                control.failure = process.terminationStatus != 0 || process.terminationReason != .exit
                if !control.failure {
                    control.prompt.finished(restore: restore, exitCode: process.terminationStatus)
                }
                if control.failure {
                    control.title = process.terminationStatus == 3 ? "请检查微信" : "操作未完成，请查看提示"
                    control.icon = "exclamationmark.triangle"
                } else {
                    control.title = restore ? "已恢复配置" : "请验证微信主窗口截图"
                    if !restore {
                        control.detail = "登录微信后按 ⇧⌘4，再按空格，点击微信主窗口。请根据实际结果选择下方按钮。"
                    }
                    control.icon = "checkmark.circle.fill"
                }
            } catch {
                control.title = "无法完成操作"
                control.detail = error.localizedDescription
                control.icon = "exclamationmark.triangle"
                control.failure = true
            }
        }
    }
}
