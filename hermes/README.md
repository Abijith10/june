# Hermes (server)

June talks to **Hermes Agent** on your always-on host.

```text
Glasses skip / Siri
      │
      ▼
iPhone June  ──►  Hermes (your server)
```

## Run

1. Install [Hermes Agent](https://hermes-agent.nousresearch.com/docs/getting-started/installation) on the host.
2. Start the API gateway (`hermes gateway` — default port **8642**).
3. Expose it over Tailscale (preferred) or LAN with TLS.
4. Put the URL in the iPhone app:

```text
https://hermes.your-tailnet.ts.net:8642#token=YOUR_API_SERVER_KEY
```

Or set `HERMES_ENDPOINT` in `ios/Config/Secrets.xcconfig`.

## Env

See [`env.example`](env.example). Keep tokens out of git.
