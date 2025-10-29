#!/usr/bin/env python3
"""
Script to check the current data in the database
"""

from database import init_db, get_db, User, UserAnalytics, Admin
from sqlalchemy.orm import Session
import sys

def check_data(db: Session):
    """Check and display current data in the database"""
    
    print("=== DATABASE CONTENTS ===\n")
    
    # Check users
    users = db.query(User).all()
    print(f"Users ({len(users)}):")
    if users:
        for user in users:
            print(f"  - ID: {user.id}, Username: {user.username}, Phone: {user.phone_number}")
    else:
        print("  No users found")
    
    print()
    
    # Check admins
    admins = db.query(Admin).all()
    print(f"Admins ({len(admins)}):")
    if admins:
        for admin in admins:
            print(f"  - ID: {admin.id}, Username: {admin.username}")
    else:
        print("  No admins found")
    
    print()
    
    # Check analytics
    analytics = db.query(UserAnalytics).all()
    print(f"Analytics Records ({len(analytics)}):")
    if analytics:
        for record in analytics:
            print(f"  - ID: {record.id}, User ID: {record.user_id}, Feature: {record.feature_name}, Count: {record.usage_count}")
    else:
        print("  No analytics records found")
    
    print("\n=== END DATABASE CONTENTS ===")

def main():
    # Initialize database
    init_db()
    
    # Get database session
    db_gen = get_db()
    db = next(db_gen)
    
    try:
        check_data(db)
        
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