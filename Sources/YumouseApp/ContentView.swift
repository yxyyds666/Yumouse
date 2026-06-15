import SwiftUI
import UniformTypeIdentifiers
import YumouseCore

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var cursorSets: [CursorSet] = []
    @Published var selectedCursorSet: CursorSet?
    @Published var message: String?

    private let library: YumouseLibrary

    init(library: YumouseLibrary) {
        self.library = library
        reload()
    }

    func reload() {
        do {
            cursorSets = try library.listCursorSets()
            if selectedCursorSet == nil {
                selectedCursorSet = cursorSets.first
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func applySelected() {
        guard let selectedCursorSet else { return }
        Task {
            do {
                try await library.apply(selectedCursorSet)
                message = "Applied \(selectedCursorSet.name)"
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func importURL(_ url: URL) {
        do {
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let result: ImportResult
            if url.pathExtension.lowercased() == "cape" {
                result = try library.importCape(at: url)
            } else {
                result = try library.importWindowsCursorTheme(at: url)
            }

            reload()
            if let cursorSet = result.cursorSet {
                selectedCursorSet = cursorSet
            }
            message = importMessage(for: result)
        } catch {
            message = error.localizedDescription
        }
    }

    func deleteSelected() {
        guard let selectedCursorSet else { return }
        do {
            try library.delete(selectedCursorSet)
            self.selectedCursorSet = nil
            reload()
            message = "Deleted \(selectedCursorSet.name)"
        } catch {
            message = error.localizedDescription
        }
    }

    func restoreDefaults() {
        Task {
            do {
                try await library.restoreDefaults()
                message = "Restored default cursor"
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func importMessage(for result: ImportResult) -> String {
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            if result.warnings.isEmpty {
                return "Imported \(cursorSet.name)"
            }
            return "Imported \(cursorSet.name) with \(result.warnings.count) warning(s); parser support is partial"
        }
        return "Import failed with \(result.errors.count) error(s)"
    }
}

struct ContentView: View {
    @StateObject private var viewModel: LibraryViewModel
    @State private var showingImporter = false
    @State private var showingDeleteConfirmation = false

    private let importTypes: [UTType] = [
        UTType(filenameExtension: "cape") ?? .data,
        UTType(filenameExtension: "cur") ?? .data,
        UTType(filenameExtension: "ani") ?? .data,
        .folder
    ]

    init(library: YumouseLibrary) {
        _viewModel = StateObject(wrappedValue: LibraryViewModel(library: library))
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $viewModel.selectedCursorSet) {
                Section("Cursor Sets") {
                    ForEach(viewModel.cursorSets) { cursorSet in
                        Text(cursorSet.name)
                            .tag(Optional(cursorSet))
                    }

                    if viewModel.cursorSets.isEmpty {
                        Text("No cursor sets imported yet")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Yumouse")
            .toolbar {
                Button("Import") { showingImporter = true }
                Button("Reload") { viewModel.reload() }
            }
        } detail: {
            VStack(spacing: 16) {
                if let cursorSet = viewModel.selectedCursorSet {
                    Text(cursorSet.name)
                        .font(.largeTitle)
                    Text("\(cursorSet.cursors.count) cursor roles")
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("Apply") { viewModel.applySelected() }
                        Button("Restore") { viewModel.restoreDefaults() }
                        Button("Delete", role: .destructive) { showingDeleteConfirmation = true }
                    }
                } else {
                    Image(systemName: "cursorarrow.motionlines")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                    Text("Import a cursor set to begin")
                        .font(.title2)
                    Text("Yumouse supports .cape, .cur, .ani, and Windows .inf cursor themes.")
                        .foregroundStyle(.secondary)
                }

                if let message = viewModel.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: importTypes, allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                viewModel.importURL(url)
            case .failure(let error):
                viewModel.message = error.localizedDescription
            }
        }
        .confirmationDialog("Delete cursor set?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { viewModel.deleteSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the imported cursor set from Yumouse storage.")
        }
    }
}
