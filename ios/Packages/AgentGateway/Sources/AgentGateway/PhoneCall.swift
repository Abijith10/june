import Foundation

/// Thin phone-line dial helper for the glasses node.
///
/// Opens the system Phone dial sheet via `tel:` — no Contacts, SMS, or
/// call-log access required. The wearer still confirms the call in the
/// Phone UI (Apple does not allow silent auto-dial from third-party apps).
public enum PhoneCall {
    /// Digits-only E.164-ish form. Keeps a leading `+` when present; strips
    /// spaces, dashes, parentheses, and other punctuation. Returns nil when
    /// fewer than 3 digits remain.
    public static func normalize(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var digits = ""
        var leadingPlus = false
        for (index, character) in trimmed.enumerated() {
            if character == "+", index == 0 {
                leadingPlus = true
                continue
            }
            if character.isNumber {
                digits.append(character)
            }
        }
        guard digits.count >= 3 else { return nil }
        return leadingPlus ? "+\(digits)" : digits
    }

    /// Builds a `tel:` / `telprompt:` URL for the system Phone app.
    /// `telprompt` (default) always shows the confirmation sheet.
    public static func telURL(number: String, prompt: Bool = true) -> URL? {
        guard let normalized = normalize(number) else { return nil }
        let scheme = prompt ? "telprompt" : "tel"
        // Percent-encode so a leading `+` survives URL(string:) parsing.
        var allowed = CharacterSet.urlPathAllowed
        allowed.insert("+")
        let encoded = normalized.addingPercentEncoding(withAllowedCharacters: allowed) ?? normalized
        return URL(string: "\(scheme):\(encoded)")
    }
}
