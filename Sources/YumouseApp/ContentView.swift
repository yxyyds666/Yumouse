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
                message = YumouseUIStrings.applied(selectedCursorSet.name)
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
            message = YumouseUIStrings.deleted(selectedCursorSet.name)
        } catch {
            message = error.localizedDescription
        }
    }

    func restoreDefaults() {
        Task {
            do {
                try await library.restoreDefaults()
                message = "已恢复默认鼠标"
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func importMessage(for result: ImportResult) -> String {
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            if result.warnings.isEmpty {
                return YumouseUIStrings.imported(cursorSet.name)
            }
            return YumouseUIStrings.importedWithWarnings(cursorSet.name, warningCount: result.warnings.count)
        }
        return YumouseUIStrings.importFailed(errorCount: result.errors.count)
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
                Section(YumouseUIStrings.cursorSetsSection) {
                    ForEach(viewModel.cursorSets) { cursorSet in
                        Text(cursorSet.name)
                            .tag(Optional(cursorSet))
                    }

                    if viewModel.cursorSets.isEmpty {
                        Text(YumouseUIStrings.emptyListMessage)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Yumouse")
            .toolbar {
                Button(YumouseUIStrings.importButton) { showingImporter = true }
                Button(YumouseUIStrings.reloadButton) { viewModel.reload() }
            }
        } detail: {
            VStack(spacing: 16) {
                if let cursorSet = viewModel.selectedCursorSet {
                    Text(cursorSet.name)
                        .font(.largeTitle)
                    Text(YumouseUIStrings.cursorRoleCount(cursorSet.cursors.count))
                        .foregroundStyle(.secondary)
                    HStack {
                        Button(YumouseUIStrings.applyButton) { viewModel.applySelected() }
                        Button(YumouseUIStrings.restoreButton) { viewModel.restoreDefaults() }
                        Button(YumouseUIStrings.deleteButton, role: .destructive) { showingDeleteConfirmation = true }
                    }
                } else {
                    Image(systemName: "cursorarrow.motionlines")
                        .font(.system(size: 64))
                        .foregroundStyle(.secondary)
                    Text(YumouseUIStrings.emptyTitle)
                        .font(.title2)
                    Text(YumouseUIStrings.emptySubtitle)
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
        .confirmationDialog(YumouseUIStrings.deleteConfirmationTitle, isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button(YumouseUIStrings.deleteButton, role: .destructive) { viewModel.deleteSelected() }
            Button(YumouseUIStrings.cancelButton, role: .cancel) {}
        } message: {
            Text(YumouseUIStrings.deleteConfirmationMessage)
        }
    }
}
