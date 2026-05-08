# WS Echo Client

A Flutter application that demonstrates real-time WebSocket communication with a stateful echo server. The app sends 30 messages over a WebSocket, collects and orders all server responses, and reconciles any missed messages via a REST endpoint.

## Features

- One-tap reset of server state via `POST /reset`
- Sends 30 sequential WebSocket messages and shows live console output
- Reconciles dropped WS responses with `GET /messages` (guaranteed ordering)
- Displays results in **monotonically increasing counter order**
- Dark, modern UI with real-time status indicator

## Prerequisites

| Tool | Version |
|------|---------|
| Flutter SDK | ≥ 3.6.1 |
| Dart SDK | ≥ 3.6.1 |

Verify with:
```bash
flutter --version
```

## Run Instructions

```bash
# 1. Install dependencies
flutter pub get

# 2. Run on a connected device / emulator / Chrome
flutter run

# For a specific platform:
flutter run -d chrome     # Web
flutter run -d macos      # macOS desktop
flutter run -d <device>   # Android / iOS
```

## Project Structure

```
lib/
├── main.dart                   # App root + HomePage UI
├── models/
│   └── message_model.dart      # ServerMessage data class
└── services/
    ├── api_service.dart        # REST calls (health / messages / reset)
    └── ws_service.dart         # WebSocket 30-message flow + reconciliation
```

## Usage

1. Launch the app.
2. Tap **Reset** to clear any prior server state for your token.
3. Tap **Start (30 messages)** — the app connects via WebSocket, sends 30 `ping N` messages, then reconciles with the REST endpoint.
4. The **Ordered Results** table and **Console Log** show all 30 messages with monotonically increasing counters.

## Console Output Example

```
[WS →] Sent: ping 1
[WS ←] [#1] "ping 1"  ts=1711900000000
[WS →] Sent: ping 2
...
[FINAL] Counter list: [1, 2, 3, 4, ..., 30]
[ORDERED] [#1] "ping 1"  ts=...
[ORDERED] [#2] "ping 2"  ts=...
...
[ORDERED] [#30] "ping 30"  ts=...
```
