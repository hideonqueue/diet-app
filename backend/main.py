import os
import json

from dotenv import load_dotenv
from typing import Optional

from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from google import genai
from google.genai import types

# Load environment variables
load_dotenv()

# Configuration
API_KEY = os.getenv("GEMINI_API_KEY")
MODEL = os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite")

app = FastAPI(
    title="Diet App Food Recognition API",
    description="AI-powered food photo recognition using Gemini",
    version="1.0.0"
)

client = genai.Client(api_key=API_KEY) if API_KEY else None


@app.get("/")
def home():
    return {
        "message": "Diet App Food Recognition API is running!"
    }


@app.get("/health")
def health():
    return {
        "status": "healthy",
        "gemini_configured": client is not None
    }


def _number(value, upper):
    """A non-negative number no larger than upper, or 0."""
    try:
        n = float(value)
    except (TypeError, ValueError):
        return 0.0
    if n != n or n < 0:  # NaN or negative
        return 0.0
    return round(min(n, upper), 1)


def clean_photo_estimate(raw):
    """Checks the AI's per-component estimate and adds up the totals here,
    so the totals always match the components (the model's own arithmetic
    is not trusted)."""
    if not isinstance(raw, dict):
        return None
    components = []
    for c in (raw.get("components") or [])[:15]:
        if not isinstance(c, dict):
            continue
        item = str(c.get("item") or "").strip()[:80]
        if not item:
            continue
        protein = _number(c.get("protein_g"), 200)
        carbs = _number(c.get("carbs_g"), 400)
        fat = _number(c.get("fat_g"), 200)
        calories = _number(c.get("calories"), 3000)
        if calories == 0 and (protein or carbs or fat):
            calories = round(protein * 4 + carbs * 4 + fat * 9, 1)
        components.append({
            "item": item,
            "grams": _number(c.get("grams"), 3000),
            "calories": calories,
            "protein_g": protein,
            "carbs_g": carbs,
            "fat_g": fat,
        })
    if not components:
        return None
    total = {
        key: round(sum(c[key] for c in components), 1)
        for key in ("grams", "calories", "protein_g", "carbs_g", "fat_g")
    }
    portion = str(raw.get("portion") or "typical").lower()
    if portion not in ("smaller", "typical", "larger"):
        portion = "typical"
    return {
        "components": components,
        "total": total,
        "portion": portion,
        "notes": str(raw.get("notes") or "").strip()[:300],
    }


@app.post("/recognize-food")
async def recognize_food(
    image: UploadFile = File(...),
    # Optional: the food names in the app's database, one per line. When
    # given, Gemini picks the exact variety from this list (e.g. "Soy sauce
    # chicken rice" rather than just "Chicken rice").
    candidates: Optional[str] = Form(None),
):

    if client is None:
        raise HTTPException(
            status_code=500,
            detail="Gemini API key is not configured."
        )

    # Determine MIME type from the uploaded filename
    allowed_types = {
        ".jpg": "image/jpeg",
        ".jpeg": "image/jpeg",
        ".png": "image/png",
        ".webp": "image/webp"
    }

    file_extension = os.path.splitext(image.filename or "")[1].lower()

    mime_type = allowed_types.get(file_extension)

    if mime_type is None:
        raise HTTPException(
            status_code=400,
            detail="Only JPEG, PNG and WebP images are supported."
        )

    # Read uploaded image
    image_bytes = await image.read()

    if not image_bytes:
        raise HTTPException(
            status_code=400,
            detail="Uploaded image is empty."
        )

    # Check image size (10 MB maximum)
    if len(image_bytes) > 10 * 1024 * 1024:
        raise HTTPException(
            status_code=400,
            detail="Image must be smaller than 10 MB."
        )

    # Keep the list to a sensible size for the prompt.
    candidate_names = []
    if candidates:
        seen = set()
        for line in candidates.splitlines():
            name = line.strip()[:80]
            if name and name.lower() not in seen:
                seen.add(name.lower())
                candidate_names.append(name)
            if len(candidate_names) >= 800:
                break

    # AI recognition prompt
    prompt = """
    Identify the food shown in this image.

    Prioritise Singaporean and Southeast Asian dishes,
    including hawker centre and local foods. Many dishes
    have several varieties (for example steamed, roasted or
    soy sauce chicken rice; dry or soup noodles; white or
    black carrot cake). Look closely at the cooking style,
    colour, sauce and sides to tell the variety apart.
    """

    if candidate_names:
        prompt += """
    Here is the app's food list, one name per line:
    ---
    """ + "\n    ".join(candidate_names) + """
    ---

    If the food matches an item in the list, set "food_name"
    to that item EXACTLY as written and "in_database" to true.
    Put up to 3 other list items it could also be in
    "alternatives" (exact names, most likely first).

    If nothing in the list matches, set "in_database" to false,
    give your own short name in "food_name", and estimate one
    typical Singapore serving in "estimate".
    """

    prompt += """
    Also estimate the nutrition of the food IN THIS PHOTO, as
    served, in "photo_estimate":
    - List each visible component separately (for example
      rice, chicken with skin, cucumber, chilli sauce, egg,
      gravy, fried shallots, drink), with its estimated weight
      in grams judged from the plate, bowl and cutlery size.
    - For each component give calories, protein_g, carbs_g and
      fat_g based on standard food composition data for that
      ingredient and cooking method (for example rice cooked
      in chicken fat, deep-fried, coconut milk gravy).
    - Include hidden fats and sauces that are typical for the
      dish (oil, lard, coconut milk, sugar in sauces).
    - Say whether the portion looks "smaller", "typical" or
      "larger" than a typical Singapore serving.
    - Add a short note on what most affects the estimate.

    Return a JSON object with these fields:

    {
        "food_name": "Name of identified food",
        "description": "Short description",
        "confidence": 0.95,
        "in_database": true,
        "alternatives": ["Other possible food", "..."],
        "estimate": {
            "serving": "1 plate",
            "calories": 600,
            "protein_g": 25,
            "carbs_g": 80,
            "fat_g": 20
        },
        "photo_estimate": {
            "components": [
                {"item": "Rice cooked in chicken stock and fat",
                 "grams": 250, "calories": 400, "protein_g": 7,
                 "carbs_g": 72, "fat_g": 9}
            ],
            "portion": "typical",
            "notes": "Short note"
        }
    }

    Confidence must be a number between 0 and 1.
    "estimate" may be null when "in_database" is true.

    If the food cannot be identified, use:
    food_name: Unknown
    confidence: 0.0
    in_database: false
    estimate: null

    Do not invent ingredients or claim certainty when
    the image is unclear.

    Return only valid JSON.
    """

    try:
        response = client.models.generate_content(
            model=MODEL,
            contents=[
                prompt,
                types.Part.from_bytes(
                    data=image_bytes,
                    mime_type=mime_type
                )
            ],
            config=types.GenerateContentConfig(
                response_mime_type="application/json"
            )
        )

        result = json.loads(response.text)
        result["photo_estimate"] = clean_photo_estimate(result.get("photo_estimate"))

        return {
            "success": True,
            "food": result
        }

    except json.JSONDecodeError:
        raise HTTPException(
            status_code=502,
            detail="Gemini returned an invalid JSON response."
        )

    except Exception as error:
        print("Food recognition error:", str(error))

        raise HTTPException(
            status_code=500,
            detail="Food recognition failed. Check the backend terminal."
        )
