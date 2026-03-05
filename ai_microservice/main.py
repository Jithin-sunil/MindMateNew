import os
import uuid
import requests
from fastapi import FastAPI, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from supabase import create_client, Client
from typing import Optional
import uvicorn
import numpy as np
import cv2
import face_recognition

app = FastAPI(title="MindMate+ AI Vision Engine", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)

# Supabase details
SUPABASE_URL = "https://disbpshtlcxhvzozplpb.supabase.co"
SUPABASE_KEY = "sb_publishable_EDMIfGN40YB3NVojTYxBhQ_2n6QrHC1"
supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)

class RecognitionResponse(BaseModel):
    status: str
    match_found: bool
    confidence: float
    message: str
    person_id: Optional[int] = None

@app.get("/")
def health_check():
    return {"status": "AI Vision Engine is Online and Ready."}

@app.post("/analyze-face", response_model=RecognitionResponse)
async def analyze_face(
    image: UploadFile = File(...),
    patient_id: str = Form(...)
):
    """
    Actual implementation of Face Recognition.
    Compares uploaded image with known_persons for this patient.
    """
    try:
        # 1. Save incoming face image locally
        file_path = os.path.join(UPLOAD_DIR, f"incoming_{uuid.uuid4()}_{image.filename}")
        with open(file_path, "wb") as buffer:
            buffer.write(await image.read())

        # Load incoming image for recognition
        unknown_image = face_recognition.load_image_file(file_path)
        unknown_encodings = face_recognition.face_encodings(unknown_image)

        if not unknown_encodings:
            return RecognitionResponse(
                status="success",
                match_found=False,
                confidence=0.0,
                message="No face detected in the image."
            )

        new_encoding = unknown_encodings[0]

        # 2. Fetch all known persons for this patient from DB
        res = supabase.table("tbl_known_person").select("*").eq("patient_id", patient_id).execute()
        known_persons = res.data
        if not known_persons:
            return RecognitionResponse(
                status="success",
                match_found=False,
                confidence=0.0,
                message="No registered faces for this patient."
            )

        # 3. Download and Compare
        best_match_id = None
        best_match_distance = 1.0

        for person in known_persons:
            img_url = person.get("image_url")
            person_id = person.get("id")

            if not img_url:
                continue
                
            # Download known person image
            img_resp = requests.get(img_url)
            if img_resp.status_code == 200:
                # Convert downloaded bytes to numpy array
                img_arr = np.frombuffer(img_resp.content, np.uint8)
                known_img_cv = cv2.imdecode(img_arr, cv2.IMREAD_COLOR)
                
                # Convert BGR (OpenCV) to RGB (face_recognition)
                known_img_rgb = cv2.cvtColor(known_img_cv, cv2.COLOR_BGR2RGB)
                
                encds = face_recognition.face_encodings(known_img_rgb)
                if encds:
                    known_enc = encds[0]
                    # Calculate distance (lower is more strictly similar)
                    face_distances = face_recognition.face_distance([known_enc], new_encoding)
                    dist = face_distances[0]
                    
                    if dist < 0.6: # 0.6 is the default reasonable threshold
                        if dist < best_match_distance:
                            best_match_distance = dist
                            best_match_id = person_id

        if best_match_id is not None:
            confidence = float(1.0 - best_match_distance)
            return RecognitionResponse(
                status="success",
                match_found=True,
                confidence=confidence,
                message="Match Found",
                person_id=best_match_id
            )
        else:
            return RecognitionResponse(
                status="success",
                match_found=False,
                confidence=0.0,
                message="No match found."
            )

    except Exception as e:
        return RecognitionResponse(
            status="error",
            match_found=False,
            confidence=0.0,
            message=str(e)
        )

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
