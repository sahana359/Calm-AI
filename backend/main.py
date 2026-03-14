import asyncio
import json
import os

from dotenv import load_dotenv
from fastapi import FastAPI, WebSocket, WebSocketDisconnect

from emotion_analyzer import EmotionAnalyzer
from hume_service import HumeStreamingService

load_dotenv()

app = FastAPI(title="Calm Backend")

HUME_API_KEY = os.getenv("HUME_API_KEY", "")


@app.websocket("/ws/audio")
async def audio_websocket(websocket: WebSocket):
    await websocket.accept()

    hume = HumeStreamingService(api_key=HUME_API_KEY)
    analyzer = EmotionAnalyzer()

    try:
        await hume.connect()

        while True:
            # Receive audio chunk from iOS
            raw = await websocket.receive_text()
            message = json.loads(raw)
            print(f"Received message.")

            if message.get("type") != "audio_chunk":
                continue

            audio_b64: str = message["data"]
            sample_rate: int = message.get("sample_rate", 16000)

            # Forward to Hume AI
            await hume.send_audio(audio_b64, sample_rate=sample_rate)

            # Get emotion predictions
            predictions = await hume.receive_predictions()

            # Analyze for anxiety/distress
            result = analyzer.analyze(predictions)

            # Send intervention decision back to iOS
            response = {
                "type": "intervention",
                "level": result["level"],
                "intervention": result["intervention"],
                "anxiety_score": result["anxiety_score"],
            }
            await websocket.send_text(json.dumps(response))

    except WebSocketDisconnect:
        pass
    except Exception as e:
        await websocket.send_text(json.dumps({"type": "error", "message": str(e)}))
    finally:
        await hume.close()


@app.get("/health")
async def health():
    return {"status": "ok"}
