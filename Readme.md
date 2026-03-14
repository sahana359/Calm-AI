# Calm
**AI that holds you steady when anxiety spikes**

Anxiety and panic don't announce themselves. They creep in mid-conversation, mid-meeting, mid-day — and by the time you notice, you're already spiraling. Most wellness apps require you to remember to open them. That's the last thing you can do in a moment of distress.

Calm listens passively to your ambient audio. When it detects the emotional signature of anxiety or distress in your speech — rising urgency, fear, overwhelm — it quietly surfaces a grounding intervention right when you need it. No tapping. No opening an app. It meets you in the moment.

---

## How it works

Calm streams audio from your iPhone to a FastAPI backend, which forwards it to [Hume AI](https://hume.ai) for real-time emotion detection. The backend analyzes a rolling window of anxiety scores and decides which intervention to surface:

| Distress Level | Anxiety Score | Intervention |
|---|---|---|
| Moderate | ≥ 0.15 | Box breathing — 4 seconds in, hold, 4 out, hold |
| High | ≥ 0.30 | 5-4-3-2-1 grounding — guided sensory walkthrough |
| None | < 0.15 | No intervention |

The right intervention, at the right moment, without a single tap.

---

## Tech stack

- **iOS** — Swift, captures and streams audio over WebSocket
- **Backend** — Python, FastAPI, WebSocket
- **Emotion AI** — [Hume AI](https://hume.ai) streaming API

---

## Project structure

```
Calm/
├── backend/
│   ├── main.py               # FastAPI app, WebSocket endpoint
│   ├── emotion_analyzer.py   # Anxiety scoring + intervention logic
│   ├── hume_service.py       # Hume AI streaming client
│   └── requirements.txt
└── calm-frontend/            # iOS Xcode project
```

---

## Running locally

### Backend

```bash
cd backend
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

Create a `.env` file:
```
HUME_API_KEY=your_hume_api_key
```

Start the server:
```bash
uvicorn main:app --reload
```

The WebSocket endpoint is available at `ws://localhost:8000/ws/audio`.

### iOS

Open `calm-frontend/calm-frontend.xcodeproj` in Xcode, set the backend URL, and run on a device or simulator.

---

## WebSocket protocol

**Client → Server**
```json
{
  "type": "audio_chunk",
  "data": "<base64-encoded audio>",
  "sample_rate": 16000
}
```

**Server → Client**
```json
{
  "type": "intervention",
  "level": "moderate | high | none",
  "intervention": "box_breathing | grounding_5_4_3_2_1 | none",
  "anxiety_score": 0.27
}
```
