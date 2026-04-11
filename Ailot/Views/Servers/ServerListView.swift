import SwiftUI
import SwiftData

struct ServerListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ServerProfile.createdAt, order: .reverse) private var servers: [ServerProfile]

    @State private var showingAddServer = false
    @State private var selectedServer: ServerProfile?

    var body: some View {
        NavigationStack {
            Group {
                if servers.isEmpty {
                    emptyState
                } else {
                    serverList
                }
            }
            .navigationTitle("Ailot")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddServer = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddServer) {
                ServerFormView()
            }
            .sheet(item: $selectedServer) { server in
                ServerConnectionView(profile: server)
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("서버 없음", systemImage: "server.rack")
        } description: {
            Text("+ 버튼으로 SSH 서버를 추가하세요")
        } actions: {
            Button("서버 추가") {
                showingAddServer = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var serverList: some View {
        List {
            if !servers.filter(\.isFavorite).isEmpty {
                Section("즐겨찾기") {
                    ForEach(servers.filter(\.isFavorite)) { server in
                        ServerRowView(profile: server) {
                            selectedServer = server
                        }
                    }
                }
            }

            Section("전체") {
                ForEach(servers.filter { !$0.isFavorite }) { server in
                    ServerRowView(profile: server) {
                        selectedServer = server
                    }
                }
                .onDelete(perform: deleteServers)
            }
        }
    }

    private func deleteServers(at offsets: IndexSet) {
        let nonFavorites = servers.filter { !$0.isFavorite }
        for index in offsets {
            let server = nonFavorites[index]
            try? KeychainService.delete(forKey: server.keychainKey)
            modelContext.delete(server)
        }
    }
}

struct ServerRowView: View {
    let profile: ServerProfile
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("\(profile.username)@\(profile.host):\(profile.port)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: profile.authTypeEnum == .sshKey ? "key.fill" : "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let lastConnected = profile.lastConnectedAt {
                        Text(lastConnected, style: .relative)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
