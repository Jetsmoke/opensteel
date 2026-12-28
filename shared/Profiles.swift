// Named button layouts, shared by the Mac and iPad apps. The mouse stores a single layout, so
// profiles live in the app (profiles.json) and travel between devices as text. The Windows and
// Linux app uses the same format; see desktop/ui/profiles.js.
//
//   {"profiles": [{"name": "Example", "mapping": {"S1": {"type": 81, "code": 58}, …}}]}
//
// A profile only changes the buttons its mapping names. The apps save side buttons 1 to 12.

import Foundation

struct Profile: Codable, Identifiable, Equatable {
    var name: String
    var mapping: [String: ActionCode]
    var id: String { name.lowercased() }

    static let nameMax = 24

    static func cleanName(_ name: String) -> String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(nameMax))
            .trimmingCharacters(in: .whitespaces)
    }

    func matches(_ current: [String: ActionCode]) -> Bool {
        mapping.allSatisfy { current[$0.key] ?? .disabled == $0.value }
    }
}

struct ProfileList: Codable, Equatable {
    var profiles: [Profile] = []

    init() {}

    /// Adds `profile`, replacing one of the same name in place.
    mutating func save(_ profile: Profile) {
        if let i = profiles.firstIndex(where: { $0.id == profile.id }) { profiles[i] = profile } else { profiles.append(profile) }
    }

    /// The text to paste into Opensteel on another device.
    var text: String { (try? JSONEncoder().encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? "" }

    /// Reads pasted text; nil if it isn't Opensteel's. Buttons this app doesn't have are left out.
    init?(text: String) {
        guard let list = try? JSONDecoder().decode(ProfileList.self, from: Data(text.utf8)) else { return nil }
        for var p in list.profiles {
            p.name = Profile.cleanName(p.name)
            p.mapping = p.mapping.filter { slot in allSlots.contains { $0.id == slot.key } }
            if !p.name.isEmpty, !p.mapping.isEmpty { save(p) }
        }
        if profiles.isEmpty { return nil }
    }

    /// Empty when there is no file yet. A damaged file is set aside, not overwritten.
    init(contentsOf url: URL) {
        guard let data = try? Data(contentsOf: url) else { return }
        if let list = try? JSONDecoder().decode(ProfileList.self, from: data) {
            self = list
        } else {
            let aside = url.appendingPathExtension("bad")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: url, to: aside)
        }
    }

    func write(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
