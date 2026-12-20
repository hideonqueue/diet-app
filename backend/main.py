import os
import json

from dotenv import load_dotenv
from typing import List, Optional

from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from pydantic import BaseModel, Field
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


# ---------------------------------------------------------------------------
# Shared helpers for the text endpoints below
# ---------------------------------------------------------------------------

MEAL_TYPES = ("breakfast", "lunch", "dinner", "snack")


def _clean_names(names, limit=800):
    """Trimmed, de-duplicated names, at most limit of them."""
    seen = set()
    cleaned = []
    for name in names or []:
        name = str(name).strip()[:80]
        if name and name.lower() not in seen:
            seen.add(name.lower())
            cleaned.append(name)
        if len(cleaned) >= limit:
            break
    return cleaned


def _exact_candidate(name, candidates):
    """The candidate spelled like name (ignoring case), or None. The model is
    asked to copy names exactly, but this is checked here, not trusted."""
    lookup = {c.lower(): c for c in candidates}
    return lookup.get(str(name or "").strip().lower())


def _clean_estimate(raw):
    """Nutrition for one serving, or None."""
    if not isinstance(raw, dict):
        return None
    protein = _number(raw.get("protein_g"), 200)
    carbs = _number(raw.get("carbs_g"), 400)
    fat = _number(raw.get("fat_g"), 200)
    calories = _number(raw.get("calories"), 3000)
    if calories == 0 and (protein or carbs or fat):
        calories = round(protein * 4 + carbs * 4 + fat * 9, 1)
    if calories == 0:
        return None
    return {
        "serving": str(raw.get("serving") or "1 serving").strip()[:40],
        "calories": calories,
        "protein_g": protein,
        "carbs_g": carbs,
        "fat_g": fat,
        "sugar_g": _number(raw.get("sugar_g"), 400),
        "sodium_mg": _number(raw.get("sodium_mg"), 20000),
    }


def _ask_gemini_json(prompt):
    if client is None:
        raise HTTPException(status_code=500, detail="Gemini API key is not configured.")
    try:
        response = client.models.generate_content(
            model=MODEL,
            contents=[prompt],
            config=types.GenerateContentConfig(response_mime_type="application/json"),
        )
        return json.loads(response.text)
    except json.JSONDecodeError:
        raise HTTPException(status_code=502, detail="Gemini returned an invalid JSON response.")
    except HTTPException:
        raise
    except Exception as error:
        print("Gemini error:", str(error))
        raise HTTPException(status_code=500, detail="The AI request failed. Please try again.")


def _food_list_block(candidates):
    if not candidates:
        return ""
    return """
    Here is the app's food list, one name per line:
    ---
    """ + "\n    ".join(candidates) + """
    ---
    """


# ---------------------------------------------------------------------------
# Compare the varieties of a Singapore dish
# ---------------------------------------------------------------------------

class CompareVarietiesRequest(BaseModel):
    dish: str = Field(..., max_length=80)
    # Food names in the app, so varieties the app knows are linked to them.
    candidates: List[str] = Field(default_factory=list)
    # Only the restrictions, never who the user is.
    allergens: List[str] = Field(default_factory=list)
    diet: Optional[str] = None
    conditions: List[str] = Field(default_factory=list)


@app.post("/compare-varieties")
def compare_varieties(request: CompareVarietiesRequest):
    dish = request.dish.strip()
    if len(dish) < 2:
        raise HTTPException(status_code=400, detail="Type the name of a dish to compare.")

    candidates = _clean_names(request.candidates)
    restrictions = []
    if request.allergens:
        restrictions.append("allergies: " + ", ".join(_clean_names(request.allergens, 20)))
    if request.diet and request.diet != "none":
        restrictions.append("diet: " + request.diet[:20])
    if request.conditions:
        restrictions.append("health conditions: " + ", ".join(_clean_names(request.conditions, 10)))

    prompt = f"""
    The user wants to compare the common varieties of this dish as sold
    in Singapore hawker centres, kopitiams and food courts: "{dish}".

    List 3 to 6 varieties people commonly choose between (for example,
    for chicken rice: steamed, roasted, soy sauce and chicken rice ball;
    for carrot cake: white and black; for prata: plain, egg, cheese).
    If the text is not a food, return an empty "varieties" list.

    For each variety estimate ONE typical Singapore serving, using
    standard food composition data (such as Singapore's Health Promotion
    Board figures where you know them): calories, protein_g, carbs_g,
    fat_g, sugar_g and sodium_mg. Include typical hidden fats, sauces
    and sugar.
    {_food_list_block(candidates)}
    If a variety matches an item in the list, set "db_name" to that item
    EXACTLY as written, otherwise null.

    {"The user has these restrictions: " + "; ".join(restrictions) + ". In each variety's " + '"watch_out" note, mention any typical ingredient that conflicts with them.' if restrictions else 'Set "watch_out" to any common allergen worth knowing (for example peanuts, shellfish), or null.'}

    Return a JSON object:
    {{
      "dish": "Chicken rice",
      "varieties": [
        {{
          "name": "Steamed chicken rice",
          "db_name": "Chicken rice",
          "description": "Poached chicken on rice cooked in chicken fat",
          "serving": "1 plate",
          "calories": 600, "protein_g": 25, "carbs_g": 80,
          "fat_g": 20, "sugar_g": 2, "sodium_mg": 1300,
          "watch_out": "Contains soy and sesame",
          "tip": "Ask for less rice or remove the skin to save about 100 kcal"
        }}
      ],
      "healthiest": "Name of the variety that is the best everyday choice",
      "summary": "Two or three sentences comparing the varieties"
    }}

    Keep text short and practical. Return only valid JSON.
    """

    raw = _ask_gemini_json(prompt)
    if not isinstance(raw, dict):
        raise HTTPException(status_code=502, detail="The AI sent back an answer the app could not read.")

    varieties = []
    for v in (raw.get("varieties") or [])[:8]:
        if not isinstance(v, dict):
            continue
        name = str(v.get("name") or "").strip()[:80]
        estimate = _clean_estimate(v)
        if not name or estimate is None:
            continue
        varieties.append({
            "name": name,
            "db_name": _exact_candidate(v.get("db_name"), candidates),
            "description": str(v.get("description") or "").strip()[:200],
            **estimate,
            "watch_out": (str(v.get("watch_out")).strip()[:160] or None) if v.get("watch_out") else None,
            "tip": str(v.get("tip") or "").strip()[:200],
        })

    names = {v["name"].lower() for v in varieties}
    healthiest = str(raw.get("healthiest") or "").strip()
    return {
        "success": True,
        "dish": str(raw.get("dish") or dish).strip()[:80],
        "varieties": varieties,
        "healthiest": healthiest if healthiest.lower() in names else None,
        "summary": str(raw.get("summary") or "").strip()[:600],
    }


# ---------------------------------------------------------------------------
# Turn a spoken or typed sentence into foods to log
# ---------------------------------------------------------------------------

class ParseMealRequest(BaseModel):
    text: str = Field(..., max_length=1000)
    candidates: List[str] = Field(default_factory=list)


@app.post("/parse-meal")
def parse_meal(request: ParseMealRequest):
    text = request.text.strip()
    if len(text) < 2:
        raise HTTPException(status_code=400, detail="Say or type what you ate.")

    candidates = _clean_names(request.candidates)

    prompt = f"""
    A user in Singapore described what they ate, by voice (so the text
    may have speech-recognition mistakes, Singlish or local food names
    misheard, for example "char kway tiao", "bak chor me", "kopi oh"):

    "{text}"

    Work out each separate food or drink they ate and how many servings.
    "Two plates" = 2, "half a bowl" = 0.5, "a cup of kopi" = 1. If no
    amount is said, use 1. Ignore words that are not foods.
    {_food_list_block(candidates)}
    For each food, if it matches an item in the list, set "db_name" to that
    item EXACTLY as written (pick the closest variety, for example "kopi"
    with no details -> "Kopi (with milk and sugar)"). Otherwise set
    "db_name" to null, give a short "name", and estimate one typical
    Singapore serving in "estimate".

    If the user says which meal it was (breakfast, lunch, dinner, supper,
    snack, tea break), set "meal_type" to one of: breakfast, lunch, dinner,
    snack (supper and tea break = snack). Otherwise null.

    Return a JSON object:
    {{
      "items": [
        {{
          "heard": "the words this item came from",
          "db_name": "Chicken rice",
          "name": "Chicken rice",
          "servings": 1,
          "estimate": null
        }},
        {{
          "heard": "otah",
          "db_name": null,
          "name": "Otah",
          "servings": 2,
          "estimate": {{"serving": "1 piece", "calories": 60,
            "protein_g": 5, "carbs_g": 3, "fat_g": 3}}
        }}
      ],
      "meal_type": "lunch"
    }}

    Return only valid JSON.
    """

    raw = _ask_gemini_json(prompt)
    if not isinstance(raw, dict):
        raise HTTPException(status_code=502, detail="The AI sent back an answer the app could not read.")

    items = []
    for item in (raw.get("items") or [])[:15]:
        if not isinstance(item, dict):
            continue
        db_name = _exact_candidate(item.get("db_name"), candidates)
        name = db_name or str(item.get("name") or "").strip()[:80]
        if not name:
            continue
        servings = _number(item.get("servings"), 20) or 1.0
        estimate = None if db_name else _clean_estimate(item.get("estimate"))
        if db_name is None and estimate is None:
            continue  # nothing the app could log
        items.append({
            "heard": str(item.get("heard") or "").strip()[:120],
            "name": name,
            "db_name": db_name,
            "servings": servings,
            "estimate": estimate,
        })

    meal_type = str(raw.get("meal_type") or "").lower()
    return {
        "success": True,
        "items": items,
        "meal_type": meal_type if meal_type in MEAL_TYPES else None,
    }
