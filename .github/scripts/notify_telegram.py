#!/usr/bin/env python3
"""
Send a SHORT text notification to Telegram when the CI build fails.

Design choices:
  - Text only (no file, no logs) — keeps it brief, exactly as requested.
  - NEVER fails the step: if Telegram credentials are missing or the send
    errors out, we print a warning and exit 0 so we never mask the real
    build failure or turn a red build into a worse-looking one.

Usage:
  notify_telegram.py "<message>"

Required environment variables (same as send_to_telegram.py):
  TELEGRAM_API_ID
  TELEGRAM_API_HASH
  TELEGRAM_SESSION
  TELEGRAM_CHAT_ID   (default: "me")
"""

import os
import sys


def main() -> int:
    message = sys.argv[1] if len(sys.argv) > 1 else "❌ Build failed."
    chat_id = os.environ.get("TELEGRAM_CHAT_ID") or "me"

    api_id = os.environ.get("TELEGRAM_API_ID")
    api_hash = os.environ.get("TELEGRAM_API_HASH")
    session_string = os.environ.get("TELEGRAM_SESSION")

    if not (api_id and api_hash and session_string):
        print("⚠️  Telegram secrets missing — skipping failure notification.")
        return 0  # do not fail the step

    try:
        from telethon import TelegramClient
        from telethon.sessions import StringSession
    except ImportError:
        print("⚠️  telethon not installed — skipping failure notification.")
        return 0

    try:
        client = TelegramClient(StringSession(session_string), int(api_id), api_hash)
        client.connect()
        if not client.is_user_authorized():
            print("⚠️  Telegram session not authorized — skipping failure notification.")
            return 0
        client.send_message(entity=chat_id, message=message[:4096], link_preview=False)
        print("✅ Failure notification sent to Telegram.")
        return 0
    except Exception as e:  # noqa: BLE001 — must never fail the step
        print(f"⚠️  Telegram notify failed: {e}")
        return 0
    finally:
        try:
            client.disconnect()  # type: ignore[name-defined]
        except Exception:
            pass


if __name__ == "__main__":
    sys.exit(main())
