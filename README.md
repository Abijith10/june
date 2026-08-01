# June

**June** is a hands-free voice interface for Ray-Ban Meta glasses that talks to **your Hermes agent**.

You wear the glasses, skip (or Siri), and speak. OpenAI Realtime (or Gemini Live) handles the conversation on the phone; Hermes on your server does the real work — tools, memory, messaging, whatever you’ve configured there.

```text
Glasses skip / Siri
        │
        ▼
   iPhone June  ──voice──►  OpenAI Realtime
        │                        │
        │                   tool calls
        └───────────────────────► Hermes (your server)
```

That’s the product: glasses in, Hermes out — just the iOS app and your Hermes endpoint.

## What you can do

1. Pair Ray-Ban Meta glasses (Meta Wearables DAT).
2. Point June at Hermes (`https://host:8642#token=…`).
3. Double-tap **skip** on the glasses — or say “Hey Siri, talk to June”.
4. Talk. The voice model can call `hermes_ask`, `hermes_execute`, and related tools.

## Layout

```text
ios/       Native SwiftUI app (the product)
hermes/    Notes for running Hermes on your server
```

## Requirements

- macOS with Xcode 16+ and the iOS 17 SDK
- XcodeGen (`brew install xcodegen`)
- iPhone on iOS 17+
- Ray-Ban Meta glasses (firmware v20+) for glasses features
- Hermes Agent on a reachable host (Tailscale / LAN recommended)
- OpenAI API key for Live AI voice (Gemini optional)

## Configure

Create `ios/Config/Secrets.xcconfig` (gitignored):

```xcconfig
DEVELOPMENT_TEAM = YOUR_APPLE_TEAM_ID
META_APP_ID = YOUR_META_APP_ID
CLIENT_TOKEN = YOUR_META_CLIENT_TOKEN
OPENAI_LIVE_KEY = sk-…
GEMINI_LIVE_KEY =
HERMES_ENDPOINT = https://hermes.your-tailnet.ts.net:8642#token=YOUR_API_SERVER_KEY
```

`HERMES_ENDPOINT` is the default server. You can also pair a URL in-app under **Hermes**.

In the Wearables Developer Center, set the app link scheme to `june://` to match `Info.plist`.

## Build

```sh
cd ios
xcodegen generate
open June.xcodeproj
```

```sh
xcodebuild \
  -project ios/June.xcodeproj \
  -scheme June \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Hands-free

| Trigger | Effect |
| --- | --- |
| Glasses **skip** (next track) | Start Live AI → Hermes |
| Siri / Shortcuts “Talk to June” | Same |
| Temple tap while DAT camera is live | Toggle Live AI |
| Play/pause while live | Stop Live AI |

June claims Now Playing while active so glasses skip reaches the app.

## Hermes on your server

```sh
# On the always-on host
hermes gateway   # API on port 8642 by default
```

Put the reachable URL + `API_SERVER_KEY` into `HERMES_ENDPOINT` or pair it in the app.

See [`hermes/README.md`](hermes/README.md).
