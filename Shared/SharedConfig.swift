import Foundation

enum RActionLanguage: String, CaseIterable {
    case en
    case ru

    var displayName: String {
        switch self {
        case .en: return "English (EN)"
        case .ru: return "Русский (RU)"
        }
    }
}

enum RActionID: String, CaseIterable {
    case txt
    case md
    case json
    case docx
    case pptx
    case xlsx
    case copyPath
    case openTerminal

    var title: String {
        switch self {
        case .txt: return "TXT (.txt)"
        case .md: return "Markdown (.md)"
        case .json: return "JSON (.json)"
        case .docx: return "Word (.docx)"
        case .pptx: return "PowerPoint (.pptx)"
        case .xlsx: return "Excel (.xlsx)"
        case .copyPath: return "Copy Path"
        case .openTerminal: return "Open Location in Terminal"
        }
    }

    var isFileTemplate: Bool {
        switch self {
        case .copyPath, .openTerminal: return false
        default: return true
        }
    }
}

struct BuiltinTemplate {
    let actionID: RActionID
    let title: String
    let ext: String
    let resourceName: String
}

struct CustomTemplate {
    let displayName: String
    let fileURL: URL
}

struct L10n {
    let language: RActionLanguage

    var copyPath: String {
        language == .ru ? "Копировать путь" : "Copy Path"
    }

    var openTerminal: String {
        language == .ru ? "Открыть в Терминале" : "Open Location in Terminal"
    }

    var promptTitle: String {
        language == .ru ? "Новый файл" : "New File"
    }

    var promptMessage: String {
        language == .ru ? "Введите имя файла:" : "Enter file name:"
    }

    var createButton: String {
        language == .ru ? "Создать" : "Create"
    }

    var cancelButton: String {
        language == .ru ? "Отмена" : "Cancel"
    }

    var errorTitle: String {
        language == .ru ? "Не удалось создать файл" : "Failed to create file"
    }
}

enum SharedConfig {
    static let suiteName = "com.dima.rAction.shared"
    static let developerWebsite = "https://batalshikov.com"
    static let developerDomain = "batalshikov.com"
    static let supportEmail = "contact@batalshikov.com"

    private static let keyLanguage = "rAction.language"
    private static let keyAutoRename = "rAction.autoRename"
    private static let keyFilenameTemplate = "rAction.filenameTemplate"
    private static let keyShowMenuBarIcon = "rAction.showMenuBarIcon"
    private static let keyActionPrefix = "rAction.action."

    static let builtinTemplates: [BuiltinTemplate] = [
        BuiltinTemplate(actionID: .txt, title: "TXT (.txt)", ext: "txt", resourceName: "empty.txt"),
        BuiltinTemplate(actionID: .md, title: "Markdown (.md)", ext: "md", resourceName: "empty.md"),
        BuiltinTemplate(actionID: .json, title: "JSON (.json)", ext: "json", resourceName: "empty.json"),
        BuiltinTemplate(actionID: .docx, title: "Word (.docx)", ext: "docx", resourceName: "empty.docx"),
        BuiltinTemplate(actionID: .pptx, title: "PowerPoint (.pptx)", ext: "pptx", resourceName: "empty.pptx"),
        BuiltinTemplate(actionID: .xlsx, title: "Excel (.xlsx)", ext: "xlsx", resourceName: "empty.xlsx"),
    ]

    static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    static var showMenuBarIcon: Bool {
        get {
            defaults.bool(forKey: keyShowMenuBarIcon)
        }
        set {
            defaults.set(newValue, forKey: keyShowMenuBarIcon)
        }
    }

    static var language: RActionLanguage {
        get {
            guard let raw = defaults.string(forKey: keyLanguage),
                  let lang = RActionLanguage(rawValue: raw) else {
                return .en
            }
            return lang
        }
        set {
            defaults.set(newValue.rawValue, forKey: keyLanguage)
        }
    }

    static var autoRenameAfterCreate: Bool {
        get {
            if defaults.object(forKey: keyAutoRename) == nil {
                return true
            }
            return defaults.bool(forKey: keyAutoRename)
        }
        set {
            defaults.set(newValue, forKey: keyAutoRename)
        }
    }

    static var filenameTemplate: String {
        get {
            let value = defaults.string(forKey: keyFilenameTemplate)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return value.isEmpty ? "Untitled" : value
        }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(trimmed.isEmpty ? "Untitled" : trimmed, forKey: keyFilenameTemplate)
        }
    }

    static func isActionEnabled(_ action: RActionID) -> Bool {
        let key = keyActionPrefix + action.rawValue
        if defaults.object(forKey: key) == nil {
            return true
        }
        return defaults.bool(forKey: key)
    }

    static func setActionEnabled(_ action: RActionID, enabled: Bool) {
        defaults.set(enabled, forKey: keyActionPrefix + action.rawValue)
    }

    static var templatesDirectoryURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport
            .appendingPathComponent("rAction", isDirectory: true)
            .appendingPathComponent("Templates", isDirectory: true)
    }

    @discardableResult
    static func ensureTemplatesDirectory() -> URL {
        let url = templatesDirectoryURL
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func seedDefaultTemplatesIfNeeded() {
        let dir = ensureTemplatesDirectory()
        for tmpl in builtinTemplates {
            let dest = dir.appendingPathComponent(tmpl.resourceName)
            guard !FileManager.default.fileExists(atPath: dest.path) else { continue }
            let base = (tmpl.resourceName as NSString).deletingPathExtension
            let ext = (tmpl.resourceName as NSString).pathExtension
            if let bundled = Bundle.main.url(forResource: base, withExtension: ext, subdirectory: "Templates")
                ?? Bundle.main.url(forResource: base, withExtension: ext) {
                try? FileManager.default.copyItem(at: bundled, to: dest)
            }
        }
    }

    static func isTemplatesDirectoryWritable() -> Bool {
        let dir = ensureTemplatesDirectory()
        return FileManager.default.isWritableFile(atPath: dir.path)
    }

    static func listCustomTemplates() -> [CustomTemplate] {
        let dir = ensureTemplatesDirectory()
        let builtinNames = Set(builtinTemplates.map(\.resourceName))
        guard let items = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return items.compactMap { url -> CustomTemplate? in
            if builtinNames.contains(url.lastPathComponent) { return nil }
            let values = try? url.resourceValues(forKeys: [.isRegularFileKey])
            guard values?.isRegularFile == true else { return nil }
            let ext = url.pathExtension
            let name = url.deletingPathExtension().lastPathComponent
            let display = ext.isEmpty ? name : "\(name) (.\(ext))"
            return CustomTemplate(displayName: display, fileURL: url)
        }.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    static func resolveBaseName(template: String? = nil, date: Date = Date()) -> String {
        let raw = (template ?? filenameTemplate).trimmingCharacters(in: .whitespacesAndNewlines)
        let source = raw.isEmpty ? "Untitled" : raw

        let dateFmt = DateFormatter()
        dateFmt.locale = Locale(identifier: "en_US_POSIX")
        dateFmt.dateFormat = "yyyy-MM-dd"

        let timeFmt = DateFormatter()
        timeFmt.locale = Locale(identifier: "en_US_POSIX")
        timeFmt.dateFormat = "HH-mm-ss"

        let dateTimeFmt = DateFormatter()
        dateTimeFmt.locale = Locale(identifier: "en_US_POSIX")
        dateTimeFmt.dateFormat = "yyyy-MM-dd_HH-mm"

        var resolved = source
            .replacingOccurrences(of: "{datetime}", with: dateTimeFmt.string(from: date))
            .replacingOccurrences(of: "{date}", with: dateFmt.string(from: date))
            .replacingOccurrences(of: "{time}", with: timeFmt.string(from: date))

        resolved = resolved
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return resolved.isEmpty ? "Untitled" : resolved
    }

    static func uniqueFileURL(in directory: URL, baseName: String, ext: String) -> URL {
        let cleanExt = ext.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        let makeFilename: (Int) -> String = { index in
            let suffix = index == 1 ? "" : " \(index)"
            return cleanExt.isEmpty ? "\(baseName)\(suffix)" : "\(baseName)\(suffix).\(cleanExt)"
        }

        var index = 1
        while true {
            let candidate = directory.appendingPathComponent(makeFilename(index))
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            index += 1
        }
    }
}
