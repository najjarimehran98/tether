/// Which texts count as unread on a client. Only texts that arrived after the client was first linked to the Android
/// phone count: the phone's own store may hold hundreds of old texts never opened in its messaging app (spam or
/// archive folders it keeps to itself), and those are not news to the user. The Android client has the same rule.
public enum UnreadRule {
    /// `seen`: the newest text id the user read in the conversation; `since`: when this client was first linked
    /// (epoch ms, nil only before any text is stored).
    public static func counts(_ m: Sms, seen: Int64, since: Int64?) -> Bool {
        m.incoming && !m.read && m.id > seen && (since.map { m.date >= $0 } ?? true)
    }
}
