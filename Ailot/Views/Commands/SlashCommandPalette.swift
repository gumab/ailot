import SwiftUI
import SwiftData

/// Claude Code 기본 슬래시 커맨드
private struct BuiltInCommand: Identifiable {
    let id = UUID()
    let name: String
    let description: String
    var text: String { "/\(name)" }
}

private let builtInCommands: [BuiltInCommand] = [
    .init(name: "clear",   description: "대화 내역 초기화"),
    .init(name: "compact", description: "컨텍스트 압축 (토큰 절약)"),
    .init(name: "help",    description: "Claude Code 도움말"),
    .init(name: "model",   description: "모델 변경"),
    .init(name: "review",  description: "코드 리뷰 요청"),
    .init(name: "commit",  description: "커밋 생성"),
    .init(name: "pr",      description: "PR 생성"),
    .init(name: "init",    description: "Claude Code 초기화"),
]

/// 슬래시 커맨드 팔레트
struct SlashCommandPalette: View {
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomCommand.sortOrder) private var customCommands: [CustomCommand]

    @State private var searchText = ""
    @State private var showAddCustom = false

    private var filteredBuiltIn: [BuiltInCommand] {
        guard !searchText.isEmpty else { return builtInCommands }
        return builtInCommands.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.description.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredCustom: [CustomCommand] {
        guard !searchText.isEmpty else { return customCommands }
        return customCommands.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.text.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !filteredBuiltIn.isEmpty {
                    Section("기본 커맨드") {
                        ForEach(filteredBuiltIn) { cmd in
                            CommandRow(
                                name: "/\(cmd.name)",
                                description: cmd.description,
                                isCustom: false
                            ) {
                                select(cmd.text)
                            }
                        }
                    }
                }

                if !filteredCustom.isEmpty {
                    Section("커스텀 커맨드") {
                        ForEach(filteredCustom) { cmd in
                            CommandRow(
                                name: cmd.name.hasPrefix("/") ? cmd.name : "/\(cmd.name)",
                                description: cmd.text,
                                isCustom: true
                            ) {
                                select(cmd.text)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    modelContext.delete(cmd)
                                } label: {
                                    Label("삭제", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                if filteredBuiltIn.isEmpty && filteredCustom.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText, prompt: "커맨드 검색...")
            .navigationTitle("슬래시 커맨드")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddCustom = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddCustom) {
                CustomCommandAddView()
            }
        }
    }

    private func select(_ text: String) {
        onSelect(text)
        dismiss()
    }
}

// MARK: - CommandRow

private struct CommandRow: View {
    let name: String
    let description: String
    let isCustom: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.primary)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isCustom {
                    Text("커스텀")
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - CustomCommandAddView

struct CustomCommandAddView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomCommand.sortOrder) private var commands: [CustomCommand]

    @State private var name = ""
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("이름 (예: reset)", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    TextField("전송 텍스트 (예: /reset 또는 git status)", text: $text)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("새 커스텀 커맨드")
                } footer: {
                    Text("이름은 팔레트에 표시되고, 전송 텍스트는 실제로 tmux로 전달됩니다.")
                }
            }
            .navigationTitle("커맨드 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty ||
                                  text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let cmd = CustomCommand(
            name: name.trimmingCharacters(in: .whitespaces),
            text: text.trimmingCharacters(in: .whitespaces),
            sortOrder: commands.count
        )
        modelContext.insert(cmd)
        dismiss()
    }
}
