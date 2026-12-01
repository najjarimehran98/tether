package app.tether.client.model

import app.tether.core.Sms

/**
 * Which texts count as unread on a client. Only texts that arrived after the client was first linked to the Android
 * phone count: the phone's own store may hold hundreds of old texts never opened in its messaging app (spam or archive
 * folders it keeps to itself), and those are not news to the user. TetherCore's UnreadRule has the same rule.
 */
object UnreadRule {
    /** [seen]: the newest text id the user read in the conversation; [since]: when this client was first linked (epoch ms). */
    fun counts(m: Sms, seen: Long, since: Long?): Boolean =
        m.box == 1 && !m.read && m.id > seen && (since == null || m.date >= since)
}
