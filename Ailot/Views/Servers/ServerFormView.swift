import SwiftUI
import SwiftData

/// 서버 추가/편집 폼
struct ServerFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var editingProfile: ServerProfile? = nil

    @State private var name = ""
    @State private var host = ""
    @State private var port = "22"
    @State private var username = ""
    @State private var authType: ServerProfile.AuthType = .password
    @State private var credential = ""   // 비밀번호 or SSH 키(PEM)
    @State private var isFavorite = false

    @State private var isSaving = false
    @State private var errorMessage: String?

    var isEditing: Bool { editingProfile != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("서버 정보") {
                    TextField("이름 (예: My Server)", text: $name)
                        .autocorrectionDisabled()
                    TextField("호스트", text: $host)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    TextField("포트", text: $port)
                        .keyboardType(.numberPad)
                    TextField("사용자명", text: $username)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                Section("인증") {
                    Picker("인증 방식", selection: $authType) {
                        ForEach(ServerProfile.AuthType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    if authType == .password {
                        SecureField("비밀번호", text: $credential)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("SSH 개인 키 (PEM 형식)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextEditor(text: $credential)
                                .font(.system(.caption, design: .monospaced))
                                .frame(minHeight: 120)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                    }
                }

                Section {
                    Toggle("즐겨찾기", isOn: $isFavorite)
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(isEditing ? "서버 편집" : "서버 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "저장" : "추가") {
                        save()
                    }
                    .disabled(!isFormValid || isSaving)
                }
            }
            .onAppear {
                if let profile = editingProfile {
                    populate(from: profile)
                }
            }
        }
    }

    private var isFormValid: Bool {
        !name.isEmpty && !host.isEmpty && !username.isEmpty && !credential.isEmpty
    }

    private func populate(from profile: ServerProfile) {
        name = profile.name
        host = profile.host
        port = String(profile.port)
        username = profile.username
        authType = profile.authTypeEnum
        isFavorite = profile.isFavorite
        credential = (try? KeychainService.load(forKey: profile.keychainKey)) ?? ""
    }

    private func save() {
        isSaving = true
        errorMessage = nil

        let portNumber = Int(port) ?? 22

        do {
            if let profile = editingProfile {
                profile.name = name
                profile.host = host
                profile.port = portNumber
                profile.username = username
                profile.authType = authType.rawValue
                profile.isFavorite = isFavorite
                try KeychainService.save(credential, forKey: profile.keychainKey)
            } else {
                let profile = ServerProfile(
                    name: name,
                    host: host,
                    port: portNumber,
                    username: username,
                    authType: authType,
                    isFavorite: isFavorite
                )
                try KeychainService.save(credential, forKey: profile.keychainKey)
                modelContext.insert(profile)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
        }
    }
}
