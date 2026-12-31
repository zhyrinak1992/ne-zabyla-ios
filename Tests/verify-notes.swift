import Foundation

@main struct NotesVerification {
    @MainActor static func main() async throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = path.appendingPathComponent("notes-v1.json")
        defer { try? FileManager.default.removeItem(at: path) }
        let store = NotesStore(fileURL: url)
        precondition(store.readable && !store.configured && !store.unlocked)
        var a = PersonalNote()
        a.title = "Обычная"
        a.date = nil
        var b = PersonalNote()
        b.title = "Закреплённая"
        b.pinned = true
        b.checklist = [NoteCheck(text: "Второй пункт", done: true)]
        try store.save(a, protected: false)
        try store.save(b, protected: false)
        precondition(PersonalNote.ordered(store.file.normal).first?.id == b.id)
        precondition(PersonalNote.ordered(store.file.normal, query: "второй").map(\.id) == [b.id])
        do { try store.save(a, protected: true); fatalError("Locked write allowed") }
        catch NotesFailure.locked {}
        let pass = "Акация-test-2026"
        try await store.preparePassword(pass, create: true)
        precondition(store.unlocked && store.configured && !store.file.faceID)
        a.title = "UNIQUE_SECRET_TITLE"
        a.text = "UNIQUE_SECRET_BODY"
        a.category = "UNIQUE_SECRET_CATEGORY"
        a.checklist = [NoteCheck(text: "UNIQUE_SECRET_CHECK")]
        try store.save(a, protected: true)
        precondition(store.file.normal.map(\.id) == [b.id])
        precondition(store.privateNotes.map(\.id) == [a.id])
        let first = try Data(contentsOf: url)
        let text = String(decoding: first, as: UTF8.self)
        precondition(!text.contains("UNIQUE_SECRET") && !text.contains(pass))
        let firstSealed = store.file.sealed
        try store.save(a, protected: true)
        precondition(firstSealed != store.file.sealed)
        store.lock()
        precondition(!store.unlocked && store.privateNotes.isEmpty)
        let second = NotesStore(fileURL: url)
        precondition(second.configured && !second.unlocked && second.privateNotes.isEmpty)
        precondition(second.file.normal.map(\.id) == [b.id])
        do { try await second.preparePassword("wrong-password", create: false); fatalError("Wrong password opened vault") }
        catch NotesFailure.invalidPassword {}
        precondition(!second.unlocked)
        try await second.preparePassword(pass, create: false)
        precondition(second.privateNotes.first?.text == a.text)
        precondition(second.privateNotes.first?.checklist.first?.text == a.checklist.first?.text)
        var secret = second.file.sealed!
        secret[secret.index(before: secret.endIndex)] ^= 1
        let key = try NotesCrypto.derive(pass, salt: second.file.salt!)
        do { _ = try NotesCrypto.open(secret, key: key); fatalError("Tampered vault decrypted") }
        catch NotesFailure.invalidPassword {}
        try second.save(a, protected: false)
        precondition(second.privateNotes.isEmpty && second.file.normal.contains { $0.id == a.id })
        try second.save(a, protected: true)
        try second.delete(a.id, protected: true)
        second.lock()
        try await second.preparePassword(pass, create: false)
        precondition(second.privateNotes.isEmpty)
        precondition(second.file.normal.map(\.id) == [b.id])
        try second.delete(b.id, protected: false)
        precondition(second.file.normal.isEmpty)
        let createsBefore = try Data(contentsOf: url)
        do { try await second.preparePassword("another-password", create: true); fatalError("Replaced vault") }
        catch NotesFailure.invalidPassword {}
        let createsAfter = try Data(contentsOf: url)
        precondition(createsBefore == createsAfter)
        // Unreadable records must never be treated as an empty notebook.
        let broken = Data("broken".utf8)
        try broken.write(to: url)
        let third = NotesStore(fileURL: url)
        precondition(!third.readable)
        do { try third.save(b, protected: false); fatalError("Corrupt file overwritten") }
        catch NotesFailure.corrupt {}
        let stillBroken = try Data(contentsOf: url)
        precondition(stillBroken == broken)
        print("Notes: independent cards, search, optional dates, encrypted vault, wrong password, tampering, lock, persistence, move/delete and corrupt-file guard passed.")
    }
}
