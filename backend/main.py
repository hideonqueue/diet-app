import os
import json

from dotenv import load_dotenv
from fastapi import FastAPI, UploadFile, File, HTTPException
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


@app.post("/recognize-food")
async def recognize_food(image: UploadFile = File(...)):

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

    # AI recognition prompt
    prompt = """
    Identify the food shown in this image.

    Prioritise Singaporean and Southeast Asian dishes,
    including hawker centre and local foods.

    Examples:
    - Chicken rice
    - Nasi lemak
    - Laksa
    - Char kway teow
    - Roti prata
    - Mee goreng
    - Bak kut teh
    - Kaya toast
    - Satay

    Return a JSON object with these fields:

    {
        "food_name": "Name of identified food",
        "description": "Short description",
        "confidence": 0.95
    }

    Confidence must be a number between 0 and 1.

    If the food cannot be identified, use:
    food_name: Unknown
    confidence: 0.0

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