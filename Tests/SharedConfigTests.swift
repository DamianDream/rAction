import Foundation

@main
struct SharedConfigTests {
    static func main() throws {
        // 1. Date token resolution & sanitization
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 11
        comps.day = 29
        comps.hour = 12
        comps.minute = 5
        comps.second = 9
        let cal = Calendar(identifier: .gregorian)
        let date = cal.date(from: comps)!

        assert(SharedConfig.resolveBaseName(template: "", date: date) == "Untitled")
        assert(SharedConfig.resolveBaseName(template: "{date}_Note", date: date) == "2026-11-29_Note")
        assert(SharedConfig.resolveBaseName(template: "{datetime}-doc", date: date) == "2026-11-29_12-05-doc")
        assert(SharedConfig.resolveBaseName(template: "a/b:c", date: date) == "a-b-c")

        // 2. Collision avoidance
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("rActionTest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let u1 = SharedConfig.uniqueFileURL(in: tmp, baseName: "Untitled", ext: "txt")
        assert(u1.lastPathComponent == "Untitled.txt")
        try Data().write(to: u1)

        let u2 = SharedConfig.uniqueFileURL(in: tmp, baseName: "Untitled", ext: "txt")
        assert(u2.lastPathComponent == "Untitled 2.txt")
        try Data().write(to: u2)

        let u3 = SharedConfig.uniqueFileURL(in: tmp, baseName: "Untitled", ext: "txt")
        assert(u3.lastPathComponent == "Untitled 3.txt")

        // 3. Action toggle persistence
        let prevJson = SharedConfig.isActionEnabled(.json)
        SharedConfig.setActionEnabled(.json, enabled: false)
        assert(SharedConfig.isActionEnabled(.json) == false)
        SharedConfig.setActionEnabled(.json, enabled: prevJson)

        print("SharedConfigTests: ALL PASSED")
    }
}
