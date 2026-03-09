import os
from contextlib import asynccontextmanager

from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from motor.motor_asyncio import AsyncIOMotorClient

from routes.progress import router as progress_router

load_dotenv()

MONGO_URI = os.getenv(
    "MONGO_URI",
    "mongodb+srv://admin:admin123@adaptivememorytrainercl.oydae3k.mongodb.net/?appName=AdaptiveMemoryTrainerCluster",
)
PORT = int(os.getenv("PORT", 3000))


@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.mongo = AsyncIOMotorClient(MONGO_URI)
    app.state.db = app.state.mongo.get_default_database(default="dyslexia")
    print("MongoDB connected")
    yield
    app.state.mongo.close()


app = FastAPI(lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET", "PUT"],
    allow_headers=["Content-Type"],
)

app.include_router(progress_router, prefix="/api/progress")


@app.get("/health")
async def health():
    return {"status": "ok"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("server:app", host="0.0.0.0", port=PORT, reload=True)
