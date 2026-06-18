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
                message = selectedCursorSet.cursors[.arrow] == nil
                    ? YumouseUIStrings.appliedWithoutArrow(selectedCursorSet.name)
                    : YumouseUIStrings.applied(selectedCursorSet.name)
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
                message = YumouseUIStrings.restoredDefaults
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func export(_ cursorSet: CursorSet, to url: URL) {
        do {
            try library.exportCape(cursorSet, to: url)
            message = YumouseUIStrings.exported(cursorSet.name)
        } catch {
            message = error.localizedDescription
        }
    }

    func previewItems(for cursorSet: CursorSet) -> [CursorPreviewItem] {
        cursorSet.cursors.values
            .sorted { $0.role.rawValue < $1.role.rawValue }
            .compactMap { asset in
                guard let frame = asset.frames.first else { return nil }
                return CursorPreviewItem(role: asset.role, url: library.frameURL(for: cursorSet, frame: frame))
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

struct CursorPreviewItem: Identifiable {
    var role: SystemCursorRole
    var url: URL

    var id: SystemCursorRole { role }
}

struct ContentView: View {
    @StateObject private var viewModel: LibraryViewModel
    @State private var showingImporter = false
    @State private var showingDeleteConfirmation = false
    @State private var importMode: ImportMode = .general

    private enum ImportMode {
        case general
        case windows

        var allowedTypes: [UTType] {
            switch self {
            case .general:
                [UTType(filenameExtension: "cape") ?? .data, UTType(filenameExtension: "cur") ?? .data, UTType(filenameExtension: "ani") ?? .data, .folder]
            case .windows:
                [UTType(filenameExtension: "cur") ?? .data, UTType(filenameExtension: "ani") ?? .data, .folder]
            }
        }
    }

    init(library: YumouseLibrary) {
        _viewModel = StateObject(wrappedValue: LibraryViewModel(library: library))
    }

    private func exportCursorSet(_ cursorSet: CursorSet) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(cursorSet.name).cape"
        panel.allowedContentTypes = [.data]
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            viewModel.export(cursorSet, to: url)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroCard
                importedSection
            }
            .padding(28)
            .frame(maxWidth: 980, alignment: .topLeading)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: importMode.allowedTypes, allowsMultipleSelection: false) { result in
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

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Yumouse")
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .tracking(-2)
                Text(YumouseUIStrings.heroSubtitle)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                Button(YumouseUIStrings.convertWindowsButton) {
                    importMode = .windows
                    showingImporter = true
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button(YumouseUIStrings.importButton) {
                    importMode = .general
                    showingImporter = true
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button(YumouseUIStrings.restoreButton) {
                    viewModel.restoreDefaults()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            if let message = viewModel.message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 220, alignment: .bottomLeading)
        .padding(30)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    private var importedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .lastTextBaseline) {
                Text(YumouseUIStrings.importedSectionTitle)
                    .font(.title2.bold())
                Spacer()
                Button(YumouseUIStrings.reloadButton) { viewModel.reload() }
                    .buttonStyle(.borderless)
                Text(YumouseUIStrings.importedCount(viewModel.cursorSets.count))
                    .foregroundStyle(.secondary)
            }

            if viewModel.cursorSets.isEmpty {
                emptyLibraryCard
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.cursorSets) { cursorSet in
                        cursorCard(cursorSet)
                    }
                }
            }
        }
    }

    private var emptyLibraryCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "cursorarrow.motionlines")
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text(YumouseUIStrings.emptyTitle)
                .font(.headline)
            Text(YumouseUIStrings.emptySubtitle)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 170)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func cursorCard(_ cursorSet: CursorSet) -> some View {
        HStack(spacing: 18) {
            VStack(spacing: 10) {
                Button(YumouseUIStrings.deleteButton, role: .destructive) {
                    viewModel.selectedCursorSet = cursorSet
                    showingDeleteConfirmation = true
                }
                .buttonStyle(.bordered)

                Button(YumouseUIStrings.applyButton) {
                    viewModel.selectedCursorSet = cursorSet
                    viewModel.applySelected()
                }
                .buttonStyle(.borderedProminent)

                Button(YumouseUIStrings.exportButton) {
                    exportCursorSet(cursorSet)
                }
                .buttonStyle(.bordered)
            }
            .frame(width: 96)

            VStack(alignment: .leading, spacing: 8) {
                Text(cursorSet.name)
                    .font(.title3.bold())
                Text(YumouseUIStrings.cursorRoleCount(cursorSet.cursors.count))
                    .foregroundStyle(.secondary)
                cursorPreviewStrip(for: cursorSet)
            }

            Spacer()
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(viewModel.selectedCursorSet?.id == cursorSet.id ? Color.blue.opacity(0.45) : Color.secondary.opacity(0.18), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture {
            viewModel.selectedCursorSet = cursorSet
        }
    }

    private func cursorPreviewStrip(for cursorSet: CursorSet) -> some View {
        HStack(spacing: 10) {
            ForEach(viewModel.previewItems(for: cursorSet).prefix(6)) { item in
                VStack(spacing: 5) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(nsColor: .controlBackgroundColor))
                        if let image = NSImage(contentsOf: item.url) {
                            Image(nsImage: image)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .padding(7)
                        } else {
                            Image(systemName: "cursorarrow")
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .frame(width: 50, height: 50)
                    Text(item.role.rawValue)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.top, 6)
    }
}
