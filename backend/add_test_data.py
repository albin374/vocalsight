#!/usr/bin/env python3
"""
Script to add test data to the database for demonstration purposes
"""

from database import init_db, get_db, User, UserAnalytics
from sqlalchemy.orm import Session
from datetime import datetime, timedelta
import random
import sys

def add_test_users(db: Session):
    """Add some test users to the database"""
    test_users = [
        {"username": "john_doe", "phone_number": "1234567890"},
        {"username": "jane_smith", "phone_number": "0987654321"},
        {"username": "bob_wilson", "phone_number": "5551234567"},
        {"username": "alice_brown", "phone_number": "5559876543"},
    ]
    
    added_users = []
    for user_data in test_users:
        # Check if user already exists
        existing_user = db.query(User).filter(User.phone_number == user_data["phone_number"]).first()
        if existing_user:
            print(f"User with phone {user_data['phone_number']} already exists.")
            added_users.append(existing_user)
            continue
        
        # Create new user
        new_user = User(
            username=user_data["username"],
            phone_number=user_data["phone_number"]
        )
        db.add(new_user)
        db.commit()
        db.refresh(new_user)
        added_users.append(new_user)
        print(f"Added user: {new_user.username} ({new_user.phone_number})")
    
    return added_users

def add_test_analytics(db: Session, users):
    """Add some test analytics data"""
    features = [
        "OCR Scanner", "WhatsApp Messages", "Object Detection", 
        "Send Email", "YouTube Search", "Voice Commands"
    ]
    
    # Add analytics records for each user
    for user in users:
        # Each user uses 2-4 different features
        num_features = random.randint(2, 4)
        selected_features = random.sample(features, num_features)
        
        for feature in selected_features:
            # Each feature is used 1-10 times
            usage_count = random.randint(1, 10)
            
            # Create analytics record
            new_record = UserAnalytics(
                user_id=user.id,
                feature_name=feature,
                usage_count=usage_count,
                last_used=datetime.now() - timedelta(days=random.randint(0, 30))
            )
            db.add(new_record)
            print(f"Added analytics for {user.username}: {feature} ({usage_count} times)")
    
    db.commit()
    print("Test analytics data added successfully.")

def main():
    # Initialize database
    init_db()
    
    # Get database session
    db_gen = get_db()
    db = next(db_gen)
    
    try:
        # Add test users
        print("Adding test users...")
        users = add_test_users(db)
        
        # Add test analytics
        print("\nAdding test analytics data...")
        add_test_analytics(db, users)
        
        print("\nTest data added successfully!")
        print(f"Added {len(users)} users with analytics data.")
        
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)
    finally:
        # Close database session
        try:
            db_gen.close()
        except:
            pass

if __name__ == "__main__":
    main()