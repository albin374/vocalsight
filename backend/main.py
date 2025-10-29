from fastapi import FastAPI, HTTPException, Depends, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBasic, HTTPBasicCredentials
from fastapi.responses import HTMLResponse
from pydantic import BaseModel
from typing import Optional, List
import uvicorn
import hashlib
from sqlalchemy.orm import Session
from sqlalchemy import update
from datetime import datetime
import os

from database import get_db, init_db, User, Admin, UserAnalytics

app = FastAPI(title="Auth API")

# CORS middleware to allow Flutter app to communicate
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins for development
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Security
security = HTTPBasic()

# Pydantic models for request/response
class UserRegister(BaseModel):
    username: str
    phone_number: str
    # Removed biometric_enabled field

class UserLogin(BaseModel):
    phone_number: str

# Removed UserBiometricUpdate class

class UserResponse(BaseModel):
    id: int
    username: str
    phone_number: str
    # Removed biometric_enabled field
    message: str

    class Config:
        from_attributes = True

# Admin models
class AdminCreate(BaseModel):
    username: str
    password: str

class AdminLogin(BaseModel):
    username: str
    password: str

# Analytics models
class AnalyticsRecord(BaseModel):
    user_id: int
    feature_name: str

class AnalyticsResponse(BaseModel):
    feature_name: str
    usage_count: int
    last_used: datetime

class UserAnalyticsResponse(BaseModel):
    user_id: int
    username: str
    feature_name: str
    usage_count: int
    last_used: datetime

@app.on_event("startup")
async def startup_event():
    init_db()

@app.get("/", response_class=HTMLResponse)
async def root():
    # Serve the admin dashboard HTML file
    if os.path.exists("admin_dashboard.html"):
        with open("admin_dashboard.html", "r") as file:
            html_content = file.read()
        return HTMLResponse(content=html_content, status_code=200)
    else:
        return {"message": "Auth API is running. Admin dashboard file not found."}

# Admin routes
@app.post("/admin/create")
async def create_admin(admin: AdminCreate, db: Session = Depends(get_db)):
    # Check if admin already exists
    existing_admin = db.query(Admin).filter(Admin.username == admin.username).first()
    if existing_admin:
        raise HTTPException(status_code=400, detail="Admin already exists")
    
    # Hash password
    password_hash = hashlib.sha256(admin.password.encode()).hexdigest()
    
    # Create new admin
    new_admin = Admin(
        username=admin.username,
        password_hash=password_hash
    )
    db.add(new_admin)
    db.commit()
    db.refresh(new_admin)
    
    return {"message": "Admin created successfully"}

def get_current_admin(credentials: HTTPBasicCredentials = Depends(security), db: Session = Depends(get_db)):
    admin = db.query(Admin).filter(Admin.username == credentials.username).first()
    if admin is None:
        raise HTTPException(status_code=401, detail="Invalid credentials")
    
    password_hash = hashlib.sha256(credentials.password.encode()).hexdigest()
    if str(admin.password_hash) != str(password_hash):
        raise HTTPException(status_code=401, detail="Invalid credentials")
    
    return admin

@app.post("/admin/login")
async def admin_login(admin: AdminLogin, db: Session = Depends(get_db)):
    db_admin = db.query(Admin).filter(Admin.username == admin.username).first()
    if db_admin is None:
        raise HTTPException(status_code=404, detail="Admin not found")
    
    password_hash = hashlib.sha256(admin.password.encode()).hexdigest()
    if str(db_admin.password_hash) != str(password_hash):
        raise HTTPException(status_code=401, detail="Invalid password")
    
    return {"message": "Login successful"}

# Analytics routes
@app.post("/analytics/record")
async def record_analytics(analytics: AnalyticsRecord, db: Session = Depends(get_db)):
    # Check if user exists
    user = db.query(User).filter(User.id == analytics.user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # Check if analytics record already exists for this user and feature
    existing_record = db.query(UserAnalytics).filter(
        UserAnalytics.user_id == analytics.user_id,
        UserAnalytics.feature_name == analytics.feature_name
    ).first()
    
    if existing_record:
        # Update existing record
        stmt = update(UserAnalytics).where(UserAnalytics.id == existing_record.id).values(
            usage_count=UserAnalytics.usage_count + 1,
            last_used=datetime.utcnow()
        )
        db.execute(stmt)
    else:
        # Create new record
        new_record = UserAnalytics(
            user_id=analytics.user_id,
            feature_name=analytics.feature_name,
            usage_count=1,
            last_used=datetime.utcnow()
        )
        db.add(new_record)
    
    db.commit()
    return {"message": "Analytics recorded successfully"}

@app.get("/analytics/summary", dependencies=[Depends(get_current_admin)])
async def get_analytics_summary(db: Session = Depends(get_db)):
    # Get all analytics records with user info
    records = db.query(UserAnalytics, User).join(User).all()
    
    # Aggregate by feature
    feature_stats = {}
    for record, user in records:
        feature_name = record.feature_name
        if feature_name not in feature_stats:
            feature_stats[feature_name] = {
                "usage_count": 0,
                "last_used": record.last_used
            }
        feature_stats[feature_name]["usage_count"] += record.usage_count
        if record.last_used > feature_stats[feature_name]["last_used"]:
            feature_stats[feature_name]["last_used"] = record.last_used
    
    # Convert to response format
    result = [
        AnalyticsResponse(
            feature_name=feature,
            usage_count=stats["usage_count"],
            last_used=stats["last_used"]
        )
        for feature, stats in feature_stats.items()
    ]
    
    # Sort by usage count (descending)
    result.sort(key=lambda x: x.usage_count, reverse=True)
    
    return result

@app.get("/analytics/user-details", dependencies=[Depends(get_current_admin)])
async def get_user_analytics_details(db: Session = Depends(get_db)):
    # Get all analytics records with user info
    records = db.query(UserAnalytics, User).join(User).all()
    
    # Convert to response format
    result = [
        UserAnalyticsResponse(
            user_id=record.user_id,
            username=user.username,
            feature_name=record.feature_name,
            usage_count=record.usage_count,
            last_used=record.last_used
        )
        for record, user in records
    ]
    
    # Sort by last used (descending)
    result.sort(key=lambda x: x.last_used, reverse=True)
    
    return result

@app.get("/users", dependencies=[Depends(get_current_admin)])
async def get_all_users(db: Session = Depends(get_db)):
    # Get all users
    users = db.query(User).all()
    
    # Refresh each user to ensure attributes are loaded
    for user in users:
        db.refresh(user)
    
    # Convert to response format
    result = []
    for user in users:
        user_dict = {
            "id": getattr(user, 'id', 0),
            "username": getattr(user, 'username', ''),
            "phone_number": getattr(user, 'phone_number', ''),
            "message": "User details"
        }
        result.append(UserResponse(**user_dict))
    
    return result

# Original user routes
@app.post("/register", response_model=UserResponse)
async def register(user: UserRegister, db: Session = Depends(get_db)):
    # Check if username already exists
    existing_user = db.query(User).filter(User.username == user.username).first()
    if existing_user:
        raise HTTPException(status_code=400, detail="Username already registered")
    
    # Check if phone number already exists
    existing_phone = db.query(User).filter(User.phone_number == user.phone_number).first()
    if existing_phone:
        raise HTTPException(status_code=400, detail="Phone number already registered")
    
    # Create new user
    new_user = User(
        username=user.username,
        phone_number=user.phone_number
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    # Removed biometric preference update
    
    # Create response with user data
    response_data = {
        "id": new_user.id,
        "username": new_user.username,
        "phone_number": new_user.phone_number,
        "message": "Registration successful"
    }
    return UserResponse(**response_data)

@app.post("/login", response_model=UserResponse)
async def login(user: UserLogin, db: Session = Depends(get_db)):
    # Find user by phone number
    db_user = db.query(User).filter(User.phone_number == user.phone_number).first()
    
    if not db_user:
        raise HTTPException(status_code=404, detail="Phone number not found")
    
    # Create response with user data
    response_data = {
        "id": db_user.id,
        "username": db_user.username,
        "phone_number": db_user.phone_number,
        "message": "Login successful"
    }
    return UserResponse(**response_data)

# Removed update_user_biometric endpoint

# YOLOv8 Object Detection
try:
    from ultralytics import YOLO  # type: ignore
    import cv2
    import numpy as np
    from fastapi import File, UploadFile
    from fastapi.responses import JSONResponse
    
    # Initialize YOLO model
    model = YOLO('yolov8n.pt')  # Using the nano version for faster inference
    
    @app.post("/detect/")
    async def detect_objects(file: UploadFile = File(...)):
        try:
            # Read image file
            image_bytes = await file.read()
            # Convert to numpy array
            np_img = np.frombuffer(image_bytes, np.uint8)
            # Decode image
            img = cv2.imdecode(np_img, cv2.IMREAD_COLOR)
            
            # Check if image was decoded successfully
            if img is None:
                raise ValueError("Could not decode image")
            
            # Perform object detection
            results = model(img)
            
            # Extract detections
            detections = []
            for box in results[0].boxes.data.tolist():
                x1, y1, x2, y2, score, cls_id = box
                detections.append({
                    "label": model.names[int(cls_id)],
                    "confidence": round(float(score), 2)
                })
            
            return JSONResponse(content={"detections": detections})
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Error processing image: {str(e)}")
            
except ImportError as e:
    print(f"Warning: Could not import YOLO dependencies. Object detection endpoint will not be available. Error: {e}")
    @app.post("/detect/")
    async def detect_objects_unavailable():
        raise HTTPException(status_code=500, detail="Object detection not available. Missing dependencies.")

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)