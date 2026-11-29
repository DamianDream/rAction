import Cocoa
import FinderSync
import ServiceManagement

private final class DeveloperBadgeButton: NSView {
    private let onClick: () -> Void

    init(onClick: @escaping () -> Void) {
        self.onClick = onClick
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.backgroundColor = NSColor.controlBackgroundColor.withAlphaComponent(0.55).cgColor

        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        let prefix = NSTextField(labelWithString: "BUILT BY")
        prefix.font = NSFont.monospacedSystemFont(ofSize: 10, weight: .medium)
        prefix.textColor = .secondaryLabelColor

        let domain = NSTextField(labelWithString: SharedConfig.developerDomain)
        domain.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold)
        domain.textColor = .labelColor

        let arrow = NSTextField(labelWithString: "↗")
        arrow.font = NSFont.systemFont(ofSize: 12, weight: .bold)
        arrow.textColor = NSColor(calibratedRed: 0.88, green: 0.47, blue: 0.20, alpha: 1.0)

        row.addArrangedSubview(prefix)
        row.addArrangedSubview(domain)
        row.addArrangedSubview(arrow)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func mouseDown(with event: NSEvent) {
        onClick()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSTextFieldDelegate {
    private var window: NSWindow!
    private var tabView: NSTabView!
    private var statusItem: NSStatusItem?

    // General tab controls
    private var extStatusLabel: NSTextField!
    private var templatesStatusLabel: NSTextField!
    private var languagePopup: NSPopUpButton!
    private var askCheckbox: NSButton!
    private var templateField: NSTextField!
    private var previewLabel: NSTextField!
    private var launchAtLoginCheckbox: NSButton!
    private var menuBarIconCheckbox: NSButton!

    // Actions tab controls
    private var actionSwitches: [RActionID: NSSwitch] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        SharedConfig.seedDefaultTemplatesIfNeeded()
        buildWindow()
        loadSettings()
        refreshAccessStatus()
        updateMenuBarIcon()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidBecomeKey),
            name: NSWindow.didBecomeKeyNotification,
            object: window
        )
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !SharedConfig.showMenuBarIcon
    }

    @objc private func windowDidBecomeKey(_ notification: Notification) {
        refreshAccessStatus()
    }

    private func buildWindow() {
        let rect = NSRect(x: 0, y: 0, width: 500, height: 480)
        window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "rAction"
        window.center()

        tabView = NSTabView()
        tabView.translatesAutoresizingMaskIntoConstraints = false
        window.contentView?.addSubview(tabView)

        if let contentView = window.contentView {
            NSLayoutConstraint.activate([
                tabView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
                tabView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
                tabView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
                tabView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            ])
        }

        let generalItem = NSTabViewItem(identifier: "general")
        generalItem.label = "General"
        generalItem.view = buildGeneralTab()

        let actionsItem = NSTabViewItem(identifier: "actions")
        actionsItem.label = "Actions"
        actionsItem.view = buildActionsTab()

        let aboutItem = NSTabViewItem(identifier: "about")
        aboutItem.label = "About"
        aboutItem.view = buildAboutTab()

        tabView.addTabViewItem(generalItem)
        tabView.addTabViewItem(actionsItem)
        tabView.addTabViewItem(aboutItem)

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeTabStack(in container: NSView, spacing: CGFloat = 12) -> NSStackView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -18),
        ])
        return stack
    }

    private func buildGeneralTab() -> NSView {
        let view = NSView()
        let stack = makeTabStack(in: view, spacing: 12)

        // Permissions / Access Status box
        let statusBox = NSBox()
        statusBox.title = "System Access"
        statusBox.translatesAutoresizingMaskIntoConstraints = false
        let statusStack = NSStackView()
        statusStack.orientation = .vertical
        statusStack.alignment = .leading
        statusStack.spacing = 6
        statusStack.translatesAutoresizingMaskIntoConstraints = false
        statusBox.contentView?.addSubview(statusStack)
        if let boxContent = statusBox.contentView {
            NSLayoutConstraint.activate([
                statusStack.topAnchor.constraint(equalTo: boxContent.topAnchor, constant: 8),
                statusStack.bottomAnchor.constraint(equalTo: boxContent.bottomAnchor, constant: -8),
                statusStack.leadingAnchor.constraint(equalTo: boxContent.leadingAnchor, constant: 10),
                statusStack.trailingAnchor.constraint(equalTo: boxContent.trailingAnchor, constant: -10),
            ])
        }

        extStatusLabel = NSTextField(labelWithString: "Finder Extension: checking…")
        templatesStatusLabel = NSTextField(labelWithString: "Templates Folder: checking…")

        let btnRow = NSStackView()
        btnRow.orientation = .horizontal
        btnRow.spacing = 8
        let openExtButton = NSButton(
            title: "Open Finder Extension Settings…",
            target: self,
            action: #selector(openExtensionSettings)
        )
        openExtButton.bezelStyle = .rounded
        let refreshBtn = NSButton(title: "Refresh", target: self, action: #selector(refreshAccessStatus))
        refreshBtn.bezelStyle = .rounded
        btnRow.addArrangedSubview(openExtButton)
        btnRow.addArrangedSubview(refreshBtn)

        statusStack.addArrangedSubview(extStatusLabel)
        statusStack.addArrangedSubview(templatesStatusLabel)
        statusStack.addArrangedSubview(btnRow)
        stack.addArrangedSubview(statusBox)
        statusBox.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(18, after: statusBox)

        // Language row
        let langRow = NSStackView()
        langRow.orientation = .horizontal
        langRow.spacing = 10
        let langLabel = NSTextField(labelWithString: "Menu language:")
        languagePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        for lang in RActionLanguage.allCases {
            languagePopup.addItem(withTitle: lang.displayName)
            languagePopup.lastItem?.representedObject = lang.rawValue
        }
        languagePopup.target = self
        languagePopup.action = #selector(languageChanged)
        langRow.addArrangedSubview(langLabel)
        langRow.addArrangedSubview(languagePopup)
        stack.addArrangedSubview(langRow)
        stack.setCustomSpacing(16, after: langRow)

        // File naming section
        askCheckbox = NSButton(
            checkboxWithTitle: "Rename file immediately in Finder after creating",
            target: self,
            action: #selector(askChanged)
        )
        stack.addArrangedSubview(askCheckbox)

        let tmplRow = NSStackView()
        tmplRow.orientation = .horizontal
        tmplRow.spacing = 10
        let tmplLabel = NSTextField(labelWithString: "Name template:")
        templateField = NSTextField(string: "")
        templateField.placeholderString = "Untitled"
        templateField.delegate = self
        templateField.translatesAutoresizingMaskIntoConstraints = false
        templateField.widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true
        tmplRow.addArrangedSubview(tmplLabel)
        tmplRow.addArrangedSubview(templateField)
        stack.addArrangedSubview(tmplRow)

        let hint = NSTextField(labelWithString: "Tokens: {date} (YYYY-MM-DD), {time} (HH-MM-SS), {datetime}")
        hint.font = NSFont.systemFont(ofSize: 11)
        hint.textColor = .secondaryLabelColor
        stack.addArrangedSubview(hint)

        previewLabel = NSTextField(labelWithString: "")
        previewLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        previewLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(previewLabel)
        stack.setCustomSpacing(16, after: previewLabel)

        // Startup & Menu bar options
        launchAtLoginCheckbox = NSButton(
            checkboxWithTitle: "Launch at system startup",
            target: self,
            action: #selector(launchAtLoginChanged)
        )
        stack.addArrangedSubview(launchAtLoginCheckbox)

        menuBarIconCheckbox = NSButton(
            checkboxWithTitle: "Show icon in menu bar",
            target: self,
            action: #selector(menuBarIconChanged)
        )
        stack.addArrangedSubview(menuBarIconCheckbox)
        stack.setCustomSpacing(18, after: menuBarIconCheckbox)

        let templatesButton = NSButton(
            title: "Open App Templates Folder",
            target: self,
            action: #selector(openTemplatesFolder)
        )
        templatesButton.bezelStyle = .rounded
        stack.addArrangedSubview(templatesButton)

        return view
    }

    private func buildActionsTab() -> NSView {
        let view = NSView()
        let stack = makeTabStack(in: view, spacing: 10)

        let subtitle = NSTextField(labelWithString: "Enable or disable file formats and context menu actions:")
        subtitle.font = NSFont.systemFont(ofSize: 12)
        subtitle.textColor = .secondaryLabelColor
        stack.addArrangedSubview(subtitle)
        stack.setCustomSpacing(18, after: subtitle)

        let formatsHeader = NSTextField(labelWithString: "File Formats")
        formatsHeader.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        stack.addArrangedSubview(formatsHeader)
        stack.setCustomSpacing(8, after: formatsHeader)

        let formatActions = RActionID.allCases.filter(\.isFileTemplate)
        for (idx, action) in formatActions.enumerated() {
            let row = makeActionToggleRow(for: action)
            stack.addArrangedSubview(row)
            if idx == formatActions.count - 1 {
                stack.setCustomSpacing(20, after: row)
            }
        }

        let additionalHeader = NSTextField(labelWithString: "Additional actions")
        additionalHeader.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        stack.addArrangedSubview(additionalHeader)
        stack.setCustomSpacing(8, after: additionalHeader)

        for action in RActionID.allCases where !action.isFileTemplate {
            stack.addArrangedSubview(makeActionToggleRow(for: action))
        }

        return view
    }

    private func makeActionToggleRow(for action: RActionID) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.distribution = .fill
        row.translatesAutoresizingMaskIntoConstraints = false

        let label = NSTextField(labelWithString: action.title)
        label.font = NSFont.systemFont(ofSize: 13)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let toggle = NSSwitch()
        toggle.controlSize = .small
        toggle.state = SharedConfig.isActionEnabled(action) ? .on : .off
        toggle.target = self
        toggle.action = #selector(actionToggleChanged(_:))
        toggle.identifier = NSUserInterfaceItemIdentifier(action.rawValue)
        actionSwitches[action] = toggle

        row.addArrangedSubview(label)
        row.addArrangedSubview(spacer)
        row.addArrangedSubview(toggle)
        row.widthAnchor.constraint(equalToConstant: 420).isActive = true
        return row
    }

    private func buildAboutTab() -> NSView {
        let view = NSView()
        let stack = makeTabStack(in: view, spacing: 14)

        let headerRow = NSStackView()
        headerRow.orientation = .horizontal
        headerRow.alignment = .centerY
        headerRow.spacing = 12

        if let icon = NSApp.applicationIconImage {
            let iconView = NSImageView(image: icon)
            iconView.translatesAutoresizingMaskIntoConstraints = false
            iconView.widthAnchor.constraint(equalToConstant: 48).isActive = true
            iconView.heightAnchor.constraint(equalToConstant: 48).isActive = true
            headerRow.addArrangedSubview(iconView)
        }

        let titleCol = NSStackView()
        titleCol.orientation = .vertical
        titleCol.alignment = .leading
        titleCol.spacing = 2

        let title = NSTextField(labelWithString: "rAction")
        title.font = NSFont.systemFont(ofSize: 20, weight: .bold)
        titleCol.addArrangedSubview(title)

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let versionLabel = NSTextField(labelWithString: "Version \(version)")
        versionLabel.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        versionLabel.textColor = .secondaryLabelColor
        titleCol.addArrangedSubview(versionLabel)

        headerRow.addArrangedSubview(titleCol)
        stack.addArrangedSubview(headerRow)

        let desc = NSTextField(wrappingLabelWithString: "Lightweight Finder Sync Extension for creating clean files (.txt, .md, .json, .docx, .pptx, .xlsx, custom templates), copying paths, and opening Terminal directly from Finder.")
        desc.font = NSFont.systemFont(ofSize: 13)
        stack.addArrangedSubview(desc)

        let emailBtn = NSButton(
            title: "Contact: \(SharedConfig.supportEmail)",
            target: self,
            action: #selector(openSupportEmail)
        )
        emailBtn.bezelStyle = .inline
        stack.addArrangedSubview(emailBtn)

        let badge = DeveloperBadgeButton { [weak self] in
            self?.openDeveloperWebsite()
        }
        stack.addArrangedSubview(badge)

        let copyright = NSTextField(labelWithString: "© 2026 \(SharedConfig.developerDomain). All rights reserved.")
        copyright.font = NSFont.systemFont(ofSize: 11)
        copyright.textColor = .tertiaryLabelColor
        stack.addArrangedSubview(copyright)

        return view
    }

    private func loadSettings() {
        let currentLang = SharedConfig.language.rawValue
        if let idx = languagePopup.itemArray.firstIndex(where: { ($0.representedObject as? String) == currentLang }) {
            languagePopup.selectItem(at: idx)
        }
        askCheckbox.state = SharedConfig.autoRenameAfterCreate ? .on : .off
        templateField.stringValue = SharedConfig.filenameTemplate
        launchAtLoginCheckbox.state = (SMAppService.mainApp.status == .enabled) ? .on : .off
        menuBarIconCheckbox.state = SharedConfig.showMenuBarIcon ? .on : .off
        updatePreview()
    }

    private func updatePreview() {
        let resolved = SharedConfig.resolveBaseName(template: templateField.stringValue)
        previewLabel.stringValue = "Preview: \(resolved).txt"
    }

    private func updateMenuBarIcon() {
        if SharedConfig.showMenuBarIcon {
            if statusItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
                if let button = item.button {
                    button.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "rAction")
                    if button.image == nil {
                        button.title = "rA"
                    }
                }
                let menu = NSMenu()
                menu.addItem(withTitle: "Open rAction Settings…", action: #selector(showSettingsWindow), keyEquivalent: ",")
                menu.addItem(withTitle: "Open App Templates Folder", action: #selector(openTemplatesFolder), keyEquivalent: "")
                menu.addItem(.separator())
                menu.addItem(withTitle: "Quit rAction", action: #selector(quitApp), keyEquivalent: "q")
                item.menu = menu
                statusItem = item
            }
        } else if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    @objc private func showSettingsWindow() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    @objc private func refreshAccessStatus() {
        let extEnabled = FIFinderSyncController.isExtensionEnabled
        extStatusLabel.stringValue = extEnabled
            ? "Finder Extension: Enabled ✓"
            : "Finder Extension: Disabled — enable it in System Settings"
        extStatusLabel.textColor = extEnabled ? .systemGreen : .systemOrange

        let writable = SharedConfig.isTemplatesDirectoryWritable()
        templatesStatusLabel.stringValue = writable
            ? "Templates Folder: Ready ✓"
            : "Templates Folder: Not writable ✗"
        templatesStatusLabel.textColor = writable ? .systemGreen : .systemRed
    }

    @objc private func openExtensionSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.ExtensionsPreferences?extensionPointIdentifier=com.apple.FinderSync",
            "x-apple.systempreferences:com.apple.preference.extensions"
        ]
        for raw in candidates {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    @objc private func languageChanged() {
        if let raw = languagePopup.selectedItem?.representedObject as? String,
           let lang = RActionLanguage(rawValue: raw) {
            SharedConfig.language = lang
        }
    }

    @objc private func askChanged() {
        SharedConfig.autoRenameAfterCreate = (askCheckbox.state == .on)
    }

    @objc private func launchAtLoginChanged() {
        let enable = (launchAtLoginCheckbox.state == .on)
        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginCheckbox.state = (SMAppService.mainApp.status == .enabled) ? .on : .off
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Startup Setting"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc private func menuBarIconChanged() {
        SharedConfig.showMenuBarIcon = (menuBarIconCheckbox.state == .on)
        updateMenuBarIcon()
    }

    @objc private func actionToggleChanged(_ sender: NSSwitch) {
        guard let raw = sender.identifier?.rawValue,
              let action = RActionID(rawValue: raw) else { return }
        SharedConfig.setActionEnabled(action, enabled: sender.state == .on)
    }

    func controlTextDidChange(_ obj: Notification) {
        SharedConfig.filenameTemplate = templateField.stringValue
        updatePreview()
    }

    @objc private func openTemplatesFolder() {
        SharedConfig.seedDefaultTemplatesIfNeeded()
        let url = SharedConfig.ensureTemplatesDirectory()
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc private func openSupportEmail() {
        if let url = URL(string: "mailto:\(SharedConfig.supportEmail)") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func openDeveloperWebsite() {
        if let url = URL(string: SharedConfig.developerWebsite) {
            NSWorkspace.shared.open(url)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
