#!/usr/bin/env python3
"""
Send a file to a Telegram chat using a USER ACCOUNT (MTProto via Telethon).

Why not the official Bot API?
  - Bot API (api.telegram.org/bot...) has a HARD 50 MB upload limit.
  - A user account via MTProto can upload up to 2 GB (4 GB with Telegram Premium).

This script uses a pre-generated StringSession so it runs non-interactively in CI.

Usage:
  send_to_telegram.py <file_path> [caption]

Required environment variables:
  TELEGRAM_API_ID     - api_id from https://my.telegram.org
  TELEGRAM_API_HASH   - api_hash from https://my.telegram.org
  TELEGRAM_SESSION    - StringSession generated locally (one-time login)
  TELEGRAM_CHAT_ID    - destination: "me" (Saved Messages) or a numeric id/username
"""

import asyncio
import os
import sys


async def send_to_telegram(
    api_id: int,
    api_hash: str,
    session_string: str,
    chat_id: str,
    file_path: str,
    caption: str,
) -> int:
    """Connect, authorize-check, and upload the file. Returns exit code."""
    from telethon import TelegramClient
    from telethon.sessions import StringSession

    client = TelegramClient(StringSession(session_string), api_id, api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            print("❌ Session is not authorized. Regenerate the TELEGRAM_SESSION string.")
            return 1

        progress_last = {"p": -1}

        def progress(sent: int, total: int):
            pct = int(sent * 100 / total) if total else 0
            # Print every 10% to keep CI logs readable.
            bucket = (pct // 10) * 10
            if bucket != progress_last["p"]:
                progress_last["p"] = bucket
                print(f"   ⬆️  {pct}% ({sent // (1024 * 1024)} / {total // (1024 * 1024)} MB)")

        await client.send_file(
            entity=chat_id,
            file=file_path,
            caption=caption[:1024],  # Telegram caption limit
            part_size_kb=512,
            progress_callback=progress,
            force_document=True,
        )
        print("✅ Sent to Telegram!")
        return 0
    except Exception as e:  # noqa: BLE001
        print(f"❌ Telegram send failed: {e}")
        return 1
    finally:
        await client.disconnect()


def main() -> int:
    api_id = os.environ.get("TELEGRAM_API_ID")
    api_hash = os.environ.get("TELEGRAM_API_HASH")
    session_string = os.environ.get("TELEGRAM_SESSION")
    # Default to Saved Messages ("me") so the file lands on your own phone.
    chat_id = os.environ.get("TELEGRAM_CHAT_ID") or "me"

    missing = [
        name
        for name, val in [
            ("TELEGRAM_API_ID", api_id),
            ("TELEGRAM_API_HASH", api_hash),
            ("TELEGRAM_SESSION", session_string),
        ]
        if not val
    ]
    if missing:
        print("❌ Missing required environment variables: " + ", ".join(missing))
        return 1

    if len(sys.argv) < 2:
        print("❌ Usage: send_to_telegram.py <file_path> [caption]")
        return 1

    file_path = sys.argv[1]
    caption = sys.argv[2] if len(sys.argv) > 2 else ""

    if not os.path.isfile(file_path):
        print(f"❌ File not found: {file_path}")
        return 1

    size_mb = os.path.getsize(file_path) / (1024 * 1024)
    if size_mb > 2048:
        print(f"❌ File is {size_mb:.1f} MB — exceeds the 2 GB user-account limit.")
        return 1

    print(f"📦 Sending {file_path} ({size_mb:.1f} MB) to Telegram chat '{chat_id}'...")

    try:
        return asyncio.run(
            send_to_telegram(
                int(api_id),
                api_hash,
                session_string,
                chat_id,
                file_path,
                caption,
            )
        )
    except ImportError:
        print("❌ telethon is not installed. Run: pip install telethon")
        return 1


if __name__ == "__main__":
    sys.exit(main())
