import Contacts
import Foundation
import TetherCore
import UIKit

/// Which name Tether shows for a number: the iPhone's own Contacts first, then the Android phone's.
enum ContactNames {
    static func pick(_ key: String, iphone: [String: String], android: [String: String]) -> String? {
        iphone[key] ?? android[key]
    }
}

/// The iPhone's own Contacts as a name source (Link › Numbers in other apps; off by default). Read on the iPhone only:
/// nothing from here is sent to the Android phone (Import from iPhone is the separate, explicit way to do that). The
/// copies "Copy contacts to this iPhone" made in its "Tether" group are left out, or the Android names would come back
/// looking like the owner's own.
@MainActor
final class IPhoneContacts {
    static let enabledKey = "iphoneContactNames"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }
    static let shared = IPhoneContacts()

    private var observers: [NSObjectProtocol] = []
    private var generation = 0

    /// Whether iOS lets this app read contacts (all of them, or those chosen with iOS 18's limited access).
    static var authorized: Bool {
        let s = CNContactStore.authorizationStatus(for: .contacts)
        if s == .authorized { return true }
        if #available(iOS 18, *) { return s == .limited }
        return false
    }

    /// Match key → name; contacts without a name are skipped, and on a clash the alphabetically first name wins.
    nonisolated static func index(_ contacts: [ImportContact], excluding: Set<String>) -> [String: String] {
        var out: [String: String] = [:]
        let named = contacts.filter { !excluding.contains($0.id) && !$0.name.trimmingCharacters(in: .whitespaces).isEmpty }
        for c in named.sorted(by: { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) {
            for p in c.phones {
                let k = PhoneNumber.matchKey(p.n)
                if !k.isEmpty && out[k] == nil { out[k] = c.name }
            }
        }
        return out
    }

    /// Starts following the address book (changes and returning to the app); call once at launch.
    func start() {
        guard observers.isEmpty else { return }
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: .CNContactStoreDidChange, object: nil, queue: .main) { _ in
            Task { @MainActor in IPhoneContacts.shared.reload() }
        })
    }

    /// Turns the name source on (asking iOS for access when it has not been asked) or off; true when names can be read.
    @discardableResult
    func setEnabled(_ on: Bool) async -> Bool {
        UserDefaults.standard.set(on, forKey: Self.enabledKey)
        if on && CNContactStore.authorizationStatus(for: .contacts) == .notDetermined {
            _ = try? await CNContactStore().requestAccess(for: .contacts)
        }
        reload()
        return on && Self.authorized
    }

    /// Reads the address book again off the main thread (cheap enough on return to the app and after a change).
    func reload() {
        generation += 1
        let gen = generation
        guard Self.enabled, Self.authorized, !AppModel.runningTests else { AppModel.shared.setIPhoneContacts([], excluding: []); return }
        let excluded = ContactsMirror.copyIdentifiers()
        Task.detached(priority: .utility) {
            let list = (try? ContactImport.readFromThisPhone()) ?? []
            await MainActor.run {
                guard gen == IPhoneContacts.shared.generation else { return }
                AppModel.shared.setIPhoneContacts(list, excluding: excluded)
            }
        }
    }
}
