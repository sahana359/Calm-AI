import asyncio
import base64
import io
import json
import os
import struct
import wave

import websockets


HUME_STREAM_URL = "wss://api.hume.ai/v0/stream/models"

CONFIG_PAYLOAD = json.dumps({
    "models": {
        "prosody": {}
    }
})


class HumeStreamingService:
    """
    Manages a single streaming WebSocket session with Hume AI.
    Forwards base64-encoded PCM audio chunks and yields emotion predictions.
    """

    def __init__(self, api_key: str):
        self._api_key = api_key
        self._ws = None

    async def connect(self):
        headers = {"X-Hume-Api-Key": self._api_key}
        self._ws = await websockets.connect(HUME_STREAM_URL, additional_headers=headers)
        # Send model configuration on connect
        await self._ws.send(CONFIG_PAYLOAD)

    async def send_audio(self, audio_b64: str, sample_rate: int = 16000):
        if self._ws is None:
            raise RuntimeError("Not connected. Call connect() first.")

        wav_b64 = self._pcm_float32_to_wav_b64(audio_b64, sample_rate)
        payload = json.dumps({
            "data": wav_b64,
            "models": {"prosody": {}},
            "raw_text": False,
        })
        print(f"Sending audio chunk to Hume AI (size={len(wav_b64)} bytes)")
        await self._ws.send(payload)

    def _pcm_float32_to_wav_b64(self, audio_b64: str, sample_rate: int) -> str:
        raw = base64.b64decode(audio_b64)
        num_samples = len(raw) // 4
        floats = struct.unpack(f"{num_samples}f", raw)
        int16 = [max(-32768, min(32767, int(f * 32767))) for f in floats]

        buf = io.BytesIO()
        with wave.open(buf, "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(sample_rate)
            wav.writeframes(struct.pack(f"{num_samples}h", *int16))

        return base64.b64encode(buf.getvalue()).decode("utf-8")

    async def receive_predictions(self) -> list[dict]:
        """
        Waits for the next response from Hume AI.
        Returns a flat list of emotion dicts: [{"name": str, "score": float}, ...]
        Returns empty list on error or no prosody data.
        """
        if self._ws is None:
            return []

        try:
            raw = await asyncio.wait_for(self._ws.recv(), timeout=5.0)
            response = json.loads(raw)
            print(f"Received response from Hume AI: {response}")
            return self._parse_prosody(response)
        except (asyncio.TimeoutError, websockets.ConnectionClosed):
            return []

    async def close(self):
        if self._ws is not None:
            await self._ws.close()
            self._ws = None

    def _parse_prosody(self, response: dict) -> list[dict]:
        try:
            prosody = response.get("prosody", {})
            predictions = prosody.get("predictions", [])
            if not predictions:
                return []
            # Take the first prediction window's emotions
            emotions = predictions[0].get("emotions", [])
            return [{"name": e["name"], "score": e["score"]} for e in emotions]
        except (KeyError, IndexError, TypeError):
            return []
