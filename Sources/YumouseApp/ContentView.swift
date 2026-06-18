import SwiftUI
import UniformTypeIdentifiers
import YumouseCore

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var cursorSets: [CursorSet] = []
    @Published var selectedID: CursorSet.ID?
    @Published var message: String?
    @Published var language: YumouseLanguage = .chinese
    @Published var searchText: String = ""

    private let library: YumouseLibrary

    init(library: YumouseLibrary) {
        self.library = library
        reload()
    }

    var strings: YumouseStrings { YumouseStrings(language) }

    var filteredCursorSets: [CursorSet] {
        guard !searchText.isEmpty else { return cursorSets }
        return cursorSets.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var selectedCursorSet: CursorSet? {
        cursorSets.first { $0.id == selectedID }
    }

    func reload() {
        do {
            cursorSets = try library.listCursorSets()
            if selectedID == nil || !cursorSets.contains(where: { $0.id == selectedID }) {
                selectedID = cursorSets.first?.id
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func apply(_ cursorSet: CursorSet) {
        Task {
            do {
                try await library.apply(cursorSet)
                message = cursorSet.cursors[.arrow] == nil
                    ? strings.appliedWithoutArrow(cursorSet.name)
                    : strings.applied(cursorSet.name)
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func importURL(_ url: URL) {
        do {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            let result: ImportResult
            if url.pathExtension.lowercased() == "cape" {
                result = try library.importCape(at: url)
            } else {
                result = try library.importWindowsCursorTheme(at: url)
            }
            reload()
            if let cursorSet = result.cursorSet { selectedID = cursorSet.id }
            message = importMessage(for: result)
        } catch {
            message = error.localizedDescription
        }
    }

    func delete(_ cursorSet: CursorSet) {
        do {
            try library.delete(cursorSet)
            selectedID = nil
            reload()
            message = strings.deleted(cursorSet.name)
        } catch {
            message = error.localizedDescription
        }
    }

    func restoreDefaults() {
        Task {
            do {
                try await library.restoreDefaults()
                message = strings.restoredDefaults
            } catch {
                message = error.localizedDescription
            }
        }
    }

    func export(_ cursorSet: CursorSet, to url: URL) {
        do {
            try library.exportCape(cursorSet, to: url)
            message = strings.exported(cursorSet.name)
        } catch {
            message = error.localizedDescription
        }
    }

    /// All animation frames for each role of a cursor set, sorted by role.
    func previewRoles(for cursorSet: CursorSet) -> [(role: SystemCursorRole, frames: [PreviewFrame])] {
        cursorSet.cursors.values
            .sorted { $0.role.rawValue < $1.role.rawValue }
            .map { asset in
                let frames = asset.frames.compactMap { frame -> PreviewFrame? in
                    guard let image = NSImage(contentsOf: library.frameURL(for: cursorSet, frame: frame)) else { return nil }
                    return PreviewFrame(image: image, duration: frame.duration)
                }
                return (asset.role, frames)
            }
            .filter { !$0.frames.isEmpty }
    }

    private func importMessage(for result: ImportResult) -> String {
        if let cursorSet = result.cursorSet, result.errors.isEmpty {
            if result.warnings.isEmpty { return strings.imported(cursorSet.name) }
            return strings.importedWithWarnings(cursorSet.name, warningCount: result.warnings.count)
        }
        return strings.importFailed(errorCount: result.errors.count)
    }
}

struct ContentView: View {
    @StateObject private var viewModel: LibraryViewModel
    @State private var showingImporter = false
    @State private var showingDeleteConfirmation = false
    @State private var importMode: ImportMode = .general

    private enum ImportMode {
        case general, windows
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

    private var strings: YumouseStrings { viewModel.strings }

    var body: some View {
        NavigationSplitView {
            sidebar
                .frame(minWidth: 220)
        } detail: {
            detail
                .frame(minWidth: 520)
        }
        .toolbar { toolbarContent }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: importMode.allowedTypes, allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                viewModel.importURL(url)
            case .failure(let error):
                viewModel.message = error.localizedDescription
            }
        }
        .confirmationDialog(strings.deleteConfirmationTitle, isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button(strings.deleteButton, role: .destructive) {
                if let set = viewModel.selectedCursorSet { viewModel.delete(set) }
            }
            Button(strings.cancelButton, role: .cancel) {}
        } message: {
            Text(strings.deleteConfirmationMessage)
        }
    }

    // PLACEHOLDER_SUBVIEWS

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                importMode = .general
                showingImporter = true
            } label: {
                Label(strings.importButton, systemImage: "square.and.arrow.down")
            }
            Button {
                viewModel.restoreDefaults()
            } label: {
                Label(strings.restoreButton, systemImage: "arrow.uturn.backward")
            }
            Picker(strings.languageLabel, selection: $viewModel.language) {
                ForEach(YumouseLanguage.allCases, id: \.self) { lang in
                    Text(lang.displayName).tag(lang)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var sidebar: some View {
        List(selection: $viewModel.selectedID) {
            Section(strings.sidebarTitle) {
                ForEach(viewModel.filteredCursorSets) { cursorSet in
                    HStack(spacing: 8) {
                        Image(systemName: "cursorarrow")
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cursorSet.name).lineLimit(1)
                            Text(strings.cursorRoleCount(cursorSet.cursors.count))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tag(cursorSet.id)
                }
            }
        }
        .searchable(text: $viewModel.searchText, placement: .sidebar, prompt: strings.searchPlaceholder)
        .safeAreaInset(edge: .bottom) {
            Button {
                importMode = .windows
                showingImporter = true
            } label: {
                Label(strings.convertWindowsButton, systemImage: "arrow.left.arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .padding(10)
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let cursorSet = viewModel.selectedCursorSet {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    detailHeader(cursorSet)
                    previewGrid(cursorSet)
                    if let message = viewModel.message {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            ContentUnavailableView {
                Label(strings.detailEmptyTitle, systemImage: "cursorarrow.motionlines")
            } description: {
                Text(strings.emptySubtitle)
            } actions: {
                Button(strings.importButton) {
                    importMode = .general
                    showingImporter = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func detailHeader(_ cursorSet: CursorSet) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(cursorSet.name).font(.largeTitle.bold())
                Text([cursorSet.author, strings.cursorRoleCount(cursorSet.cursors.count)]
                    .compactMap { $0 }.joined(separator: " · "))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(spacing: 8) {
                Button(strings.applyButton) { viewModel.apply(cursorSet) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                HStack(spacing: 8) {
                    Button(strings.exportButton) { exportCursorSet(cursorSet) }
                    Button(strings.deleteButton, role: .destructive) {
                        showingDeleteConfirmation = true
                    }
                }
            }
        }
    }

    private func previewGrid(_ cursorSet: CursorSet) -> some View {
        let columns = [GridItem(.adaptive(minimum: 96), spacing: 16)]
        return LazyVGrid(columns: columns, spacing: 16) {
            ForEach(viewModel.previewRoles(for: cursorSet), id: \.role) { item in
                VStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(nsColor: .controlBackgroundColor))
                        AnimatedCursorView(frames: item.frames)
                            .padding(8)
                    }
                    .frame(width: 88, height: 88)
                    Text(item.role.rawValue).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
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


}

