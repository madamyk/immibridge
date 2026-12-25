import Foundation
import Testing
@testable import ImmiBridge

@Test func mirrorRejectsDateFiltersBeforeScanning() {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let exporter = PhotoBackupExporter()
    for filter in 0...2 {
        let options = PhotoBackupOptions(folderExport: FolderExportOptions(destination: dir),
            tempDir: dir, backupMode: .mirror, since: filter == 0 ? Date() : nil,
            until: filter == 1 ? Date() : nil, ageCutoff: filter == 2 ? Date() : nil)
        do {
            _ = try exporter.export(options: options, progress: { _ in }, runState: { .running })
            preconditionFailure("Filtered mirror unexpectedly started")
        } catch {
            #expect((error as NSError).domain == "ImmiBridge")
            #expect((error as NSError).code == 400)
        }
    }
    #expect(!FileManager.default.fileExists(atPath: dir.path))
}
