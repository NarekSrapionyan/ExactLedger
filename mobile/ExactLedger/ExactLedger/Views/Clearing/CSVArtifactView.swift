import SwiftUI
import UniformTypeIdentifiers
import CoreTransferable

extension CSVArtifact: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { artifact in artifact.data }
            .suggestedFileName { $0.filename }
    }
}
private struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
struct CSVArtifactView: View {
    let artifact: CSVArtifact
    @State private var saving = false
    @State private var saveError: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(artifact.filename).font(.caption).textSelection(.enabled)
            Text(L10n.clearingHash + ": " + artifact.sha256).font(.caption2).textSelection(.enabled)
            ShareLink(item: artifact, preview: SharePreview(artifact.filename)) { Label(L10n.clearingShareFile, systemImage: "square.and.arrow.up") }
            Button(L10n.clearingSaveFile) { saving = true }
            if let saveError { Text(saveError).foregroundStyle(.red) }
        }
        .fileExporter(isPresented: $saving, document: CSVDocument(data: artifact.data), contentType: .commaSeparatedText, defaultFilename: artifact.filename) { result in
            if case .failure(let error) = result { saveError = L10n.clearingSaveError + ": " + error.localizedDescription }
        }
    }
}
