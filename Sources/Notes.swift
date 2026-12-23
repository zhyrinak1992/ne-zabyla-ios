import Foundation
import Combine
import CryptoKit
import CommonCrypto
import Security
import LocalAuthentication

struct PersonalNote: Codable, Equatable, Identifiable {
    var id = UUID()
    var title = ""
    var text = ""
    var category = "Личное"
    var date: Date? = nil
    var pinned = false
    var checklist: [NoteCheck] = []
    var created = Date()
    var updated = Date()
    var valid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        checklist.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
    var displayTitle: String {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? "Без названия" : clean
    }
    static func ordered(_ notes: [Self], query: String = "", category: String? = nil) -> [Self] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return notes.filter {
            (category == nil || $0.category == category) &&
            (q.isEmpty || [$0.title, $0.text, $0.category].joined(separator: " ").localizedCaseInsensitiveContains(q) ||
             $0.checklist.contains { $0.text.localizedCaseInsensitiveContains(q) })
        }.sorted {
            if $0.pinned != $1.pinned { return $0.pinned }
            if $0.updated != $1.updated { return $0.updated > $1.updated }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}
struct NoteCheck: Codable, Equatable, Identifiable {
    var id = UUID()
    var text = ""
    var done = false
}
struct NotesFile: Codable, Equatable {
    var normal: [PersonalNote] = []
    var salt: Data? = nil
    var sealed: Data? = nil
    var faceID = false
}
enum NotesFailure: LocalizedError {
    case random, derive, corrupt, locked, invalidPassword, keychain, unavailable, invalidNote
    var errorDescription: String? {
        switch self {
        case .random, .derive: return "Не удалось создать ключ защиты."
        case .corrupt: return "Не удалось прочитать блокнот. Данные не перезаписаны."
        case .locked: return "Сначала открой закрытые заметки."
        case .invalidPassword: return "Неверный пароль или данные недоступны."
        case .keychain: return "Face ID недоступен. Войди с помощью пароля."
        case .unavailable: return "Не удалось сохранить заметку. Попробуй ещё раз."
        case .invalidNote: return "Добавь название, текст или пункт списка."
        }
    }
}
enum NotesCrypto {
    // Random salt, PBKDF2-HMAC-SHA256, 600,000 iterations, AES-256-GCM.
    static func salt() throws -> Data {
        var bytes = Data(count: 32)
        let status = bytes.withUnsafeMutableBytes { p in
            SecRandomCopyBytes(kSecRandomDefault, p.count, p.baseAddress!)
        }
        guard status == errSecSuccess else { throw NotesFailure.random }
        return bytes
    }
    static func derive(_ password: String, salt: Data) throws -> Data {
        guard salt.count == 32 else { throw NotesFailure.corrupt }
        let bytes = Data(password.utf8)
        var out = Data(count: 32)
        let status = out.withUnsafeMutableBytes { outPtr in
            bytes.withUnsafeBytes { passPtr in
                salt.withUnsafeBytes { saltPtr in
                    CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),
                        passPtr.bindMemory(to: Int8.self).baseAddress, bytes.count,
                        saltPtr.bindMemory(to: UInt8.self).baseAddress, salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 600_000,
                        outPtr.bindMemory(to: UInt8.self).baseAddress, 32)
                }
            }
        }
        guard status == kCCSuccess else { throw NotesFailure.derive }
        return out
    }
    static func seal(_ notes: [PersonalNote], key: Data) throws -> Data {
        guard key.count == 32 else { throw NotesFailure.corrupt }
        let box = try AES.GCM.seal(JSONEncoder().encode(notes), using: SymmetricKey(data: key))
        guard let combined = box.combined else { throw NotesFailure.corrupt }
        return combined
    }
    static func open(_ sealed: Data, key: Data) throws -> [PersonalNote] {
        guard key.count == 32 else { throw NotesFailure.corrupt }
        do {
            let data = try AES.GCM.open(AES.GCM.SealedBox(combined: sealed), using: SymmetricKey(data: key))
            let notes = try JSONDecoder().decode([PersonalNote].self, from: data)
            guard Set(notes.map(\.id)).count == notes.count else { throw NotesFailure.corrupt }
            return notes
        } catch { throw NotesFailure.invalidPassword }
    }
}
enum NotesKeychain {
    static let service = "com.nezabyla.prototype.notes.vault.v1"
    static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: "vault-key", kSecAttrSynchronizable as String: false]
    }
    static func available() -> Bool {
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) && context.biometryType == .faceID
    }
    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw NotesFailure.keychain }
    }
    static func save(_ key: Data) throws {
        guard available(), let access = SecAccessControlCreateWithFlags(nil,
            kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .biometryCurrentSet, nil) else {
            throw NotesFailure.keychain
        }
        try remove()
        var item = query
        item[kSecValueData as String] = key
        item[kSecAttrAccessControl as String] = access
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw NotesFailure.keychain }
    }
    static func read(using context: LAContext) throws -> Data {
        var item = query
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        item[kSecUseAuthenticationContext as String] = context
        item[kSecUseOperationPrompt as String] = "Открыть закрытые заметки"
        var result: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, data.count == 32 else { throw NotesFailure.keychain }
        return data
    }
}

@MainActor final class NotesStore: ObservableObject {
    @Published private(set) var file = NotesFile()
    @Published private(set) var privateNotes: [PersonalNote] = []
    @Published private(set) var unlocked = false
    @Published private(set) var readable = true
    @Published private(set) var busy = false
    private var key: Data?
    private var generation = UUID()
    private var context: LAContext?
    private let url: URL

    init(fileURL: URL? = nil) {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        url = fileURL ?? dir.appendingPathComponent("notes-v1.json")
        do {
            if FileManager.default.fileExists(atPath: url.path) {
                let loaded = try JSONDecoder().decode(NotesFile.self, from: Data(contentsOf: url))
                guard Set(loaded.normal.map(\.id)).count == loaded.normal.count,
                      (loaded.salt == nil) == (loaded.sealed == nil),
                      loaded.salt == nil || loaded.salt?.count == 32,
                      !loaded.faceID || loaded.sealed != nil else { throw NotesFailure.corrupt }
                file = loaded
            }
        } catch { readable = false }
    }
    var configured: Bool { file.sealed != nil }
    var canUseFaceID: Bool { NotesKeychain.available() }

    private func persist(_ next: NotesFile) throws {
        guard readable else { throw NotesFailure.corrupt }
        let bytes = try JSONEncoder().encode(next)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: url, options: .atomic)
        #endif
        file = next
    }
    func lock() {
        generation = UUID()
        context?.invalidate()
        context = nil
        key = nil
        privateNotes = []
        unlocked = false
        busy = false
    }
    func preparePassword(_ password: String, create: Bool) async throws {
        guard !busy, readable else { throw NotesFailure.unavailable }
        guard !create || (!configured && password.count >= 8) else { throw NotesFailure.invalidPassword }
        guard !password.isEmpty else { throw NotesFailure.invalidPassword }
        let token = generation
        let salt: Data
        if create { salt = try NotesCrypto.salt() }
        else if let existing = file.salt { salt = existing }
        else { throw NotesFailure.corrupt }
        let oldSealed = file.sealed
        busy = true
        defer { if token == generation { busy = false } }
        let derived = try await Task.detached(priority: .userInitiated) {
            try NotesCrypto.derive(password, salt: salt)
        }.value
        guard generation == token else { throw NotesFailure.locked }
        if create {
            var next = file
            next.salt = salt
            next.sealed = try NotesCrypto.seal([], key: derived)
            next.faceID = false
            try persist(next)
            privateNotes = []
        } else {
            guard let sealed = oldSealed else { throw NotesFailure.corrupt }
            privateNotes = try NotesCrypto.open(sealed, key: derived)
        }
        key = derived
        unlocked = true
    }
    func unlockFaceID() async throws {
        guard !busy, readable, file.faceID, let sealed = file.sealed else { throw NotesFailure.keychain }
        let token = generation
        let ctx = LAContext()
        ctx.localizedFallbackTitle = ""
        ctx.touchIDAuthenticationAllowableReuseDuration = 0
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil),
              ctx.biometryType == .faceID else { throw NotesFailure.keychain }
        context = ctx
        busy = true
        defer { if token == generation { busy = false; context = nil } }
        let derived = try await Task.detached(priority: .userInitiated) {
            try NotesKeychain.read(using: ctx)
        }.value
        guard generation == token else { throw NotesFailure.locked }
        privateNotes = try NotesCrypto.open(sealed, key: derived)
        key = derived
        unlocked = true
    }
    func setFaceID(_ enabled: Bool) throws {
        guard unlocked, let key else { throw NotesFailure.locked }
        if enabled {
            try NotesKeychain.save(key)
            var next = file; next.faceID = true
            do { try persist(next) } catch { try? NotesKeychain.remove(); throw error }
        } else {
            try NotesKeychain.remove()
            var next = file; next.faceID = false
            try persist(next)
        }
    }

    // One atomic file write: moving normal to private never leaves a plaintext duplicate in the active file.
    func save(_ draft: PersonalNote, protected: Bool) throws {
        guard draft.valid else { throw NotesFailure.invalidNote }
        let wasPrivate = privateNotes.contains { $0.id == draft.id }
        guard !(protected || wasPrivate) || (unlocked && key != nil) else { throw NotesFailure.locked }
        var note = draft
        note.title = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        note.checklist.removeAll { $0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        note.updated = Date()
        var next = file
        var secret = privateNotes
        next.normal.removeAll { $0.id == note.id }
        secret.removeAll { $0.id == note.id }
        if protected { secret.append(note) } else { next.normal.append(note) }
        if protected || wasPrivate {
            guard let key else { throw NotesFailure.locked }
            next.sealed = try NotesCrypto.seal(secret, key: key)
        }
        try persist(next)
        if unlocked { privateNotes = secret }
    }
    func delete(_ id: UUID, protected: Bool) throws {
        var next = file
        if protected {
            guard unlocked, let key else { throw NotesFailure.locked }
            let secret = privateNotes.filter { $0.id != id }
            next.sealed = try NotesCrypto.seal(secret, key: key)
            try persist(next)
            privateNotes = secret
        } else {
            next.normal.removeAll { $0.id == id }
            try persist(next)
        }
    }
}
