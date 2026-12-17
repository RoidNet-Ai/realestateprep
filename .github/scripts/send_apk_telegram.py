#!/usr/bin/env python3
"""Send the APK to the Telegram Apks group, delete this app's old APKs,
and verify exactly one remains. Secrets from env only, never printed."""
import asyncio
import os
import sys


async def main() -> int:
    from telethon import TelegramClient
    from telethon.sessions import StringSession

    path, caption = sys.argv[1], sys.argv[2]
    api_id = int(os.environ["TELEGRAM_API_ID"])
    client = TelegramClient(
        StringSession(os.environ["TELEGRAM_SESSION"]),
        api_id,
        os.environ["TELEGRAM_API_HASH"],
    )
    await client.connect()
    chat_raw = os.environ["TELEGRAM_CHAT_ID"].strip()
    try:
        chat = await client.get_input_entity(int(chat_raw))
    except Exception:
        await client.get_dialogs()
        chat = await client.get_input_entity(int(chat_raw))

    msg = await client.send_file(chat, path, caption=caption)
    print(f"TELEGRAM_SENT message_id={msg.id} file={os.path.basename(path)}")

    # Delete older APKs of this app only; keep the one just sent.
    deleted = 0
    async for m in client.iter_messages(chat, limit=500):
        if m.id == msg.id or not m.file:
            continue
        name = (m.file.name or "").lower()
        if name.endswith(".apk") and "realestateprep" in name:
            await m.delete()
            deleted += 1
            print(f"TELEGRAM_DELETED_OLD message_id={m.id} file={name}")
    remaining = []
    async for m in client.iter_messages(chat, limit=500):
        if m.file and (m.file.name or "").lower().endswith(".apk") \
                and "realestateprep" in (m.file.name or "").lower():
            remaining.append(m.id)
    print(f"TELEGRAM_REMAINING count={len(remaining)} ids={remaining}")
    await client.disconnect()
    return 0 if len(remaining) == 1 and remaining[0] == msg.id else 1


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
