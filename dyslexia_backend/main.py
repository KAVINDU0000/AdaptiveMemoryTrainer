from fastapi import FastAPI, File, UploadFile, Form, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from sqlalchemy.orm import Session
from sqlalchemy import func, desc
import uvicorn
import os
import tempfile
from typing import List, Dict, Optional
import uuid
from datetime import datetime

# Import our custom modules
from models.speech_recognition_model import SpeechRecognitionModel
from models.fluency_checker import FluencyChecker
from models.pronunciation_checker import PronunciationChecker
from models.vocabulary_generator import VocabularyGenerator
from database import create_tables, get_db, Score

# Initialize FastAPI app
app = FastAPI(
    title="Dyslexia Support API",
    description="Backend API for dyslexia support mobile application",
    version="1.0.0"
)

# Configure CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify exact origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Create DB tables on startup
create_tables()

# Initialize AI models
print("Loading AI models...")
speech_model = SpeechRecognitionModel()
fluency_checker = FluencyChecker(speech_model)
pronunciation_checker = PronunciationChecker(speech_model)
vocabulary_generator = VocabularyGenerator()
print("Models loaded successfully!")

# Store for active questions: question_id -> question data
active_questions: Dict[str, Dict] = {}
# Track which question indices have been used per session: session_id -> set of (level, index) tuples
session_used: Dict[str, set] = {}


# Pydantic models
class VocabularyAnswer(BaseModel):
    question_id: str
    answer: str


class ScoreSave(BaseModel):
    player_name: str = "Player"
    game_type: str          # "fluency", "pronunciation", "vocabulary"
    level: int              # 1–10
    score: float            # 0–100


# Health check endpoint
@app.get("/health")
async def health_check():
    return {"status": "healthy", "message": "API is running"}


# Reading Fluency Endpoints
@app.post("/api/fluency/check")
async def check_fluency(
    audio: UploadFile = File(...),
    expected_text: str = Form(...),
    language: str = Form("en"),
):
    """
    Check reading fluency by comparing audio transcription with expected text.
    
    Returns:
    - transcription: What the user said
    - score: Similarity percentage (0-100)
    - feedback: List of words with correctness status
    """
    try:
        # Save uploaded audio to temporary file
        with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as temp_audio:
            content = await audio.read()
            temp_audio.write(content)
            temp_audio_path = temp_audio.name
        
        # Process the audio
        result = fluency_checker.check_fluency(temp_audio_path, expected_text, language=language)
        
        # Clean up temporary file
        os.unlink(temp_audio_path)
        
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error processing audio: {str(e)}")


# Pronunciation Endpoints
@app.post("/api/pronunciation/check")
async def check_pronunciation(
    audio: UploadFile = File(...),
    word: str = Form(...),
    language: str = Form("en"),
):
    """
    Check pronunciation of a single word.
    
    Returns:
    - is_correct: Boolean indicating if pronunciation is correct
    - confidence: Confidence score (0-1)
    - transcription: What the user said
    """
    try:
        # Save uploaded audio to temporary file
        with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as temp_audio:
            content = await audio.read()
            temp_audio.write(content)
            temp_audio_path = temp_audio.name
        
        # Check pronunciation
        result = pronunciation_checker.check_pronunciation(temp_audio_path, word, language=language)
        
        # Clean up temporary file
        os.unlink(temp_audio_path)
        
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error processing audio: {str(e)}")


# Vocabulary Endpoints
@app.get("/api/vocabulary/question")
async def get_vocabulary_question(level: int = 1, session_id: str = "", language: str = "en"):
    """
    Get a vocabulary question for the given level.
    Pass session_id to avoid repeating questions within the same play-through.

    Returns:
    - question_id: Unique identifier for this question instance
    - question: The question text
    - options: List of answer options (shuffled)
    """
    try:
        # Collect which question indices have already been used this session
        used_indices: set = set()
        if session_id:
            used_indices = {
                idx for (lvl, idx) in session_used.get(session_id, set())
                if lvl == level
            }

        question_data = vocabulary_generator.generate_question(
            level=level, used_indices=used_indices, language=language
        )
        question_id = str(uuid.uuid4())

        # Record this question as used for the session
        if session_id:
            if session_id not in session_used:
                session_used[session_id] = set()
            session_used[session_id].add((level, question_data["question_index"]))

        # Store the question with its correct answer for later checking
        active_questions[question_id] = question_data

        return {
            "question_id": question_id,
            "question": question_data["question"],
            "options": question_data["options"],
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error generating question: {str(e)}")


@app.delete("/api/vocabulary/session/{session_id}")
async def clear_vocabulary_session(session_id: str):
    """Clear used-question tracking for a session (call when leaving a level)."""
    session_used.pop(session_id, None)
    return {"cleared": True}


@app.post("/api/vocabulary/check")
async def check_vocabulary_answer(answer_data: VocabularyAnswer):
    """
    Check if the submitted answer is correct.
    
    Returns:
    - is_correct: Boolean indicating if answer is correct
    - correct_answer: The correct answer
    - explanation: Explanation of the answer
    """
    try:
        question_id = answer_data.question_id
        user_answer = answer_data.answer
        
        if question_id not in active_questions:
            raise HTTPException(status_code=404, detail="Question not found")
        
        question_data = active_questions[question_id]
        correct_answer = question_data["correct_answer"]
        
        is_correct = user_answer.lower().strip() == correct_answer.lower().strip()
        
        # Clean up the question from memory
        del active_questions[question_id]
        
        return {
            "is_correct": is_correct,
            "correct_answer": correct_answer,
            "explanation": question_data.get("explanation", "")
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error checking answer: {str(e)}")


# ── Score / Leaderboard / Dashboard Endpoints ─────────────────────────────────

@app.post("/api/scores/save")
async def save_score(data: ScoreSave, db: Session = Depends(get_db)):
    """Save a completed-level score to the database."""
    entry = Score(
        player_name=data.player_name or "Player",
        game_type=data.game_type,
        level=data.level,
        score=data.score,
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return {"success": True, "id": entry.id}


@app.get("/api/leaderboard/{game_type}")
async def get_leaderboard(game_type: str, limit: int = 10, db: Session = Depends(get_db)):
    """
    Return top scores for a given game type.
    Groups by player_name + level and takes best score per player per level,
    then ranks by total score descending.
    """
    valid_games = {"fluency", "pronunciation", "vocabulary"}
    if game_type not in valid_games:
        raise HTTPException(status_code=400, detail=f"game_type must be one of {valid_games}")

    # Best score per (player, level)
    subq = (
        db.query(
            Score.player_name,
            Score.level,
            func.max(Score.score).label("best_score"),
        )
        .filter(Score.game_type == game_type)
        .group_by(Score.player_name, Score.level)
        .subquery()
    )

    # Total best-score sum per player
    rows = (
        db.query(
            subq.c.player_name,
            func.sum(subq.c.best_score).label("total_score"),
            func.count(subq.c.level).label("levels_completed"),
        )
        .group_by(subq.c.player_name)
        .order_by(desc("total_score"))
        .limit(limit)
        .all()
    )

    return [
        {
            "rank": i + 1,
            "player_name": row.player_name,
            "total_score": round(row.total_score, 1),
            "levels_completed": row.levels_completed,
            "avg_score": round(row.total_score / row.levels_completed, 1),
        }
        for i, row in enumerate(rows)
    ]


@app.get("/api/dashboard")
async def get_dashboard(player_name: str = "Player", db: Session = Depends(get_db)):
    """Return dashboard stats for a given player."""
    game_types = ["fluency", "pronunciation", "vocabulary"]
    stats = {}

    for game in game_types:
        rows = (
            db.query(Score)
            .filter(Score.game_type == game, Score.player_name == player_name)
            .all()
        )
        if rows:
            best_per_level = {}
            for r in rows:
                if r.level not in best_per_level or r.score > best_per_level[r.level]:
                    best_per_level[r.level] = r.score
            levels_done = len(best_per_level)
            avg = sum(best_per_level.values()) / levels_done if levels_done else 0
            stats[game] = {
                "levels_completed": levels_done,
                "avg_score": round(avg, 1),
                "best_score": round(max(best_per_level.values()), 1),
            }
        else:
            stats[game] = {"levels_completed": 0, "avg_score": 0.0, "best_score": 0.0}

    # Recent scores (last 5)
    recent = (
        db.query(Score)
        .filter(Score.player_name == player_name)
        .order_by(desc(Score.completed_at))
        .limit(5)
        .all()
    )

    total_levels = sum(s["levels_completed"] for s in stats.values())
    all_scores = [
        s["avg_score"] for s in stats.values() if s["levels_completed"] > 0
    ]
    overall_avg = round(sum(all_scores) / len(all_scores), 1) if all_scores else 0.0

    return {
        "player_name": player_name,
        "total_levels_completed": total_levels,
        "overall_avg_score": overall_avg,
        "games": stats,
        "recent_scores": [
            {
                "game_type": r.game_type,
                "level": r.level,
                "score": round(r.score, 1),
                "completed_at": r.completed_at.isoformat() if r.completed_at else None,
            }
            for r in recent
        ],
    }


if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True
    )
