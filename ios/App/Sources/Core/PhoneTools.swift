import Foundation
import RealtimeVoice

/// Phone-line dial actions for Live AI. Opens the system dial sheet on this
/// iPhone — no Contacts / SMS / call-log permission required. Prefer this when
/// the wearer wants a call on their own SIM; use `hermes_execute` when Hermes
/// should place a cloud telephony call (Twilio / Vapi / Bland) instead.
enum PhoneTools {
    static let all: [RealtimeTool] = [call]

    static let instructionsAddendum = """
    You can place a call on the wearer's iPhone line. When they ask to call a \
    number (or a contact whose number they dictate), confirm the number out loud, \
    then call phone_call. That opens the Phone dial sheet — the wearer must tap \
    Call to connect. Do not claim the call connected until they confirm. \
    If they want an AI-handled outbound call that does not use their SIM, \
    delegate to hermes_execute instead (cloud telephony on the Hermes machine).
    """

    static let call = RealtimeTool(
        name: "phone_call",
        description: "Open the iPhone Phone dial sheet for a number on the wearer's cellular line. The wearer must confirm the call. Use when they want to dial from their own phone number.",
        parametersJSON: """
        {"type":"object","properties":{\
        "number":{"type":"string","description":"Phone number to dial, preferably E.164 (e.g. +15551234567)"},\
        "label":{"type":"string","description":"Optional human-readable name for the recipient"}},\
        "required":["number"]}
        """
    )
}
