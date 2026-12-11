import Foundation
import G2NuKit
import SwiftUI
import UniformTypeIdentifiers

struct PatchFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var file: PatchFile

    init(file: PatchFile) { self.file = file }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        file = try JSONDecoder().decode(PatchFile.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try file.jsonData())
    }
}
