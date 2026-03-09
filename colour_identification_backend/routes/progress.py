from fastapi import APIRouter, HTTPException, Request

from models.progress import ProgressModel, ProgressUpdate

router = APIRouter()


def _valid_array(arr) -> bool:
    return (
        isinstance(arr, list)
        and len(arr) == 5
        and all(isinstance(v, int) and 0 <= v <= 3 for v in arr)
    )


def _merge(existing: list, incoming: list) -> list:
    return [max(incoming[i], existing[i] if existing else 0) for i in range(5)]


# GET /api/progress/{userId}
@router.get("/{userId}", response_model=ProgressModel)
async def get_progress(userId: str, request: Request):
    if not userId.strip():
        raise HTTPException(status_code=400, detail="userId is required")

    db = request.app.state.db
    doc = await db.progress.find_one({"userId": userId})

    if doc is None:
        return ProgressModel(userId=userId)

    return ProgressModel(
        userId=doc["userId"],
        match=doc.get("match", [0, 0, 0, 0, 0]),
        sequence=doc.get("sequence", [0, 0, 0, 0, 0]),
        sorting=doc.get("sorting", [0, 0, 0, 0, 0]),
        mixing=doc.get("mixing", [0, 0, 0, 0, 0]),
    )


# PUT /api/progress/{userId}
@router.put("/{userId}", response_model=ProgressModel)
async def put_progress(userId: str, body: ProgressUpdate, request: Request):
    if not userId.strip():
        raise HTTPException(status_code=400, detail="userId is required")

    if not all(
        _valid_array(arr)
        for arr in [body.match, body.sequence, body.sorting, body.mixing]
    ):
        raise HTTPException(
            status_code=400,
            detail="Each game key must be a list of 5 integers (0-3)",
        )

    db = request.app.state.db
    existing = await db.progress.find_one({"userId": userId})

    update = {
        "match":    _merge(existing.get("match")    if existing else None, body.match),
        "sequence": _merge(existing.get("sequence") if existing else None, body.sequence),
        "sorting":  _merge(existing.get("sorting")  if existing else None, body.sorting),
        "mixing":   _merge(existing.get("mixing")   if existing else None, body.mixing),
    }

    result = await db.progress.find_one_and_update(
        {"userId": userId},
        {"$set": update},
        upsert=True,
        return_document=True,
    )

    return ProgressModel(
        userId=userId,
        match=result["match"],
        sequence=result["sequence"],
        sorting=result["sorting"],
        mixing=result["mixing"],
    )
