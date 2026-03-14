from collections import deque

ANXIETY_EMOTIONS = ["Anxiety", "Fear", "Distress"]

MODERATE_THRESHOLD = 0.15
HIGH_THRESHOLD = 0.30
ROLLING_WINDOW = 3  # consecutive chunks before triggering


class EmotionAnalyzer:
    def __init__(self):
        self._score_history: deque[float] = deque(maxlen=ROLLING_WINDOW)

    def analyze(self, predictions: list[dict]) -> dict:
        """
        predictions: list of emotion dicts from Hume AI, each with
                     {"name": str, "score": float}
        Returns:
            {
                "intervention": "none" | "box_breathing" | "grounding_5_4_3_2_1",
                "level": "none" | "moderate" | "high",
                "anxiety_score": float
            }
        """
        score = self._extract_anxiety_score(predictions)
        self._score_history.append(score)

        avg = sum(self._score_history) / len(self._score_history)

        if len(self._score_history) < ROLLING_WINDOW:
            # Not enough data yet — wait for full window
            return {"intervention": "none", "level": "none", "anxiety_score": round(avg, 4)}

        if avg >= HIGH_THRESHOLD:
            return {"intervention": "grounding_5_4_3_2_1", "level": "high", "anxiety_score": round(avg, 4)}
        elif avg >= MODERATE_THRESHOLD:
            return {"intervention": "box_breathing", "level": "moderate", "anxiety_score": round(avg, 4)}
        else:
            return {"intervention": "none", "level": "none", "anxiety_score": round(avg, 4)}

    def reset(self):
        self._score_history.clear()

    def _extract_anxiety_score(self, predictions: list[dict]) -> float:
        if not predictions:
            return 0.0
        scores = [
            p["score"]
            for p in predictions
            if p.get("name") in ANXIETY_EMOTIONS
        ]
        return max(scores) if scores else 0.0
