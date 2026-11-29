import Cocoa
import FinderSync

private enum TemplateSource {
    case builtin(BuiltinTemplate)
    case custom(CustomTemplate)

    var ext: String {
        switch self {
        case .builtin(let t): return t.ext
        case .custom(let c): return c.fileURL.pathExtension
        }
    }

    var sourceURL: URL? {
        switch self {
        case .builtin(let t):
            let customOverride = SharedConfig.templatesDirectoryURL.appendingPathComponent(t.resourceName)
            if FileManager.default.fileExists(atPath: customOverride.path) {
                return customOverride
            }
            let base = (t.resourceName as NSString).deletingPathExtension
            let ext = (t.resourceName as NSString).pathExtension
            return Bundle.main.url(forResource: base, withExtension: ext, subdirectory: "Templates")
                ?? Bundle.main.url(forResource: base, withExtension: ext)
        case .custom(let c):
            return c.fileURL
        }
    }
}

final class FinderSync: FIFinderSync {
    private var pendingTemplates: [Int: TemplateSource] = [:]

    override init() {
        super.init()
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard menuKind == .contextualMenuForContainer || menuKind == .contextualMenuForItems else {
            return nil
        }

        let l10n = L10n(language: SharedConfig.language)
        let rootMenu = NSMenu(title: "rAction")
        let rootItem = NSMenuItem(title: "rAction", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "rAction")

        pendingTemplates.removeAll()
        var tag = 100
        var hasFileItems = false

        for tmpl in SharedConfig.builtinTemplates where SharedConfig.isActionEnabled(tmpl.actionID) {
            let item = NSMenuItem(title: tmpl.title, action: #selector(createFromTemplate(_:)), keyEquivalent: "")
            item.target = self
            item.tag = tag
            pendingTemplates[tag] = .builtin(tmpl)
            submenu.addItem(item)
            tag += 1
            hasFileItems = true
        }

        let customTemplates = SharedConfig.listCustomTemplates()
        if !customTemplates.isEmpty {
            if hasFileItems { submenu.addItem(.separator()) }
            for custom in customTemplates {
                let item = NSMenuItem(title: custom.displayName, action: #selector(createFromTemplate(_:)), keyEquivalent: "")
                item.target = self
                item.tag = tag
                pendingTemplates[tag] = .custom(custom)
                submenu.addItem(item)
                tag += 1
                hasFileItems = true
            }
        }

        let showCopy = SharedConfig.isActionEnabled(.copyPath)
        let showTerm = SharedConfig.isActionEnabled(.openTerminal)

        if hasFileItems && (showCopy || showTerm) {
            submenu.addItem(.separator())
        }

        if showCopy {
            let copyItem = NSMenuItem(title: l10n.copyPath, action: #selector(copyPath(_:)), keyEquivalent: "")
            copyItem.target = self
            submenu.addItem(copyItem)
        }

        if showTerm {
            let termItem = NSMenuItem(title: l10n.openTerminal, action: #selector(openInTerminal(_:)), keyEquivalent: "")
            termItem.target = self
            submenu.addItem(termItem)
        }

        if submenu.items.isEmpty {
            return nil
        }

        rootItem.submenu = submenu
        rootMenu.addItem(rootItem)
        return rootMenu
    }

    private func targetDirectoryURL() -> URL? {
        let controller = FIFinderSyncController.default()
        if let target = controller.targetedURL() {
            return target
        }
        if let first = controller.selectedItemURLs()?.first {
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir), isDir.boolValue {
                return first
            }
            return first.deletingLastPathComponent()
        }
        return nil
    }

    @objc private func createFromTemplate(_ sender: NSMenuItem) {
        guard let source = pendingTemplates[sender.tag],
              let directory = targetDirectoryURL() else {
            return
        }

        let baseName = SharedConfig.resolveBaseName()
        let destination = SharedConfig.uniqueFileURL(in: directory, baseName: baseName, ext: source.ext)

        guard writeTemplate(source, to: destination) else {
            return
        }

        DispatchQueue.main.async {
            NSWorkspace.shared.activateFileViewerSelecting([destination])
            guard SharedConfig.autoRenameAfterCreate else { return }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                let script = """
                tell application "Finder" to activate
                tell application "System Events" to key code 36
                """
                var error: NSDictionary?
                NSAppleScript(source: script)?.executeAndReturnError(&error)
            }
        }
    }

    @discardableResult
    private func writeTemplate(_ source: TemplateSource, to destination: URL) -> Bool {
        do {
            if let srcURL = source.sourceURL, FileManager.default.fileExists(atPath: srcURL.path) {
                try FileManager.default.copyItem(at: srcURL, to: destination)
            } else {
                try Data().write(to: destination, options: .atomic)
            }
            return true
        } catch {
            let l10n = L10n(language: SharedConfig.language)
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = l10n.errorTitle
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
            return false
        }
    }

    @objc private func copyPath(_ sender: NSMenuItem) {
        let controller = FIFinderSyncController.default()
        let urls = controller.selectedItemURLs() ?? []
        let paths: [String]
        if !urls.isEmpty {
            paths = urls.map(\.path)
        } else if let target = controller.targetedURL() {
            paths = [target.path]
        } else {
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(paths.joined(separator: "\n"), forType: .string)
    }

    @objc private func openInTerminal(_ sender: NSMenuItem) {
        let controller = FIFinderSyncController.default()
        let targetDir: URL?
        if let first = controller.selectedItemURLs()?.first {
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir), isDir.boolValue {
                targetDir = first
            } else {
                targetDir = first.deletingLastPathComponent()
            }
        } else {
            targetDir = controller.targetedURL()
        }

        guard let dirURL = targetDir,
              let terminalURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else {
            return
        }

        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([dirURL], withApplicationAt: terminalURL, configuration: config)
    }
}
