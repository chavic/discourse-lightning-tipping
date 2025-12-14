# Discourse Breez Tipping

Client-side Lightning tipping (Path A) powered by the Breez SDK Liquid (WASM). Posters add a receiver address in their profile and tippers pay straight from a Breez wallet running in the browser—no server-side custody or invoice generation.

## Features

- Post menu “Tip” button (only when tipping is enabled and the poster published a receiver)
- Tip modal with quick sat presets, Breez wallet unlock/import/create, and inline payment progress
- User preference panel to store a receiver (Lightning Address, LNURL-pay, etc.)
- Site settings for enabling, min/default sats, network (mainnet/testnet), Breez API key, and debug logging
- Serializer exposure of the receiver on each post

## Setup

1. Enable the plugin (`breez_tip_enabled`).
2. Add a Breez SDK Liquid API key (`breez_tip_breez_api_key`) and pick a network.
3. Ask admins to update CSP for WASM:
   - Add `wasm-unsafe-eval` to `content_security_policy_script_src`.
   - If you restrict `content_security_policy_connect_src`, allow Breez endpoints used by the SDK (e.g. Breez API hosts).
4. Users set their receiver in Preferences → Profile → Breez tipping.

## CSP troubleshooting

If the Breez WASM is blocked, the modal will show a hint:
`Breez WASM blocked by CSP. Add 'wasm-unsafe-eval' to content_security_policy_script_src.`

## Development notes

- Settings live in `config/settings.yml`.
- User receiver is stored in the `breez_tip_receiver` custom field.
- Endpoint: `PUT /breez-tip/receiver` (auth required) for saving/clearing the receiver.
- Post serializer exposes `breez_tip_receiver` when enabled.
- Frontend uses the post-menu-buttons value transformer and FormKit for the preferences form.
