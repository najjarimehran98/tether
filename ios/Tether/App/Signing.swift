import Foundation

/// This build's signature, read from the provisioning profile inside the app: when it runs out (a free Apple account's
/// lasts 7 days) and when it was made.
enum Signing {
    private static let dates: (expiry: Date?, created: Date?) = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: data[start.lowerBound..<end.upperBound], format: nil) as? [String: Any]
        else { return (nil, nil) }
        return (plist["ExpirationDate"] as? Date, plist["CreationDate"] as? Date)
    }()

    static var expiry: Date? { dates.expiry }
    static var created: Date? { dates.created }

    static var daysLeft: Int? {
        guard let expiry else { return nil }
        return max(0, Int(ceil(expiry.timeIntervalSinceNow / 86_400)))
    }
}
