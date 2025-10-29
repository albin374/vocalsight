#!/usr/bin/env python3
"""
Script to remove test data from the database
"""

from database import init_db, get_db, User, UserAnalytics, Admin
from sqlalchemy.orm import Session
import sys

def remove_test_data(db: Session):
    """Remove test data from the database"""
    
    # Define test user identifiers
    test_usernames = ["john_doe", "jane_smith", "bob_wilson", "alice_brown", "test_user"]
    test_phone_numbers = ["1234567890", "0987654321", "5551234567", "5559876543", "9998887777"]
    
    # Remove analytics data for test users
    removed_analytics_count = 0
    test_users = db.query(User).filter(
        User.username.in_(test_usernames) | 
        User.phone_number.in_(test_phone_numbers)
    ).all()
    
    for user in test_users:
        # Remove analytics records for this user
        analytics_records = db.query(UserAnalytics).filter(UserAnalytics.user_id == user.id).all()
        for record in analytics_records:
            db.delete(record)
            removed_analytics_count += 1
    
    # Remove test users
    removed_users_count = 0
    for user in test_users:
        db.delete(user)
        removed_users_count += 1
    
    # Remove analytics records with test feature names
    test_features = ["Test Feature", "Debug Test Feature"]
    test_analytics = db.query(UserAnalytics).filter(
        UserAnalytics.feature_name.in_(test_features)
    ).all()
    
    for record in test_analytics:
        db.delete(record)
        removed_analytics_count += 1
    
    # Commit changes
    db.commit()
    
    print(f"Removed {removed_analytics_count} analytics records")
    print(f"Removed {removed_users_count} test users")
    
    return removed_analytics_count, removed_users_count

def remove_all_test_data_completely(db: Session):
    """Remove all data from the database - USE WITH CAUTION"""
    print("WARNING: This will remove ALL data from the database!")
    print("This includes all users, analytics, and admins except the main admin user.")
    
    # Remove all analytics records
    all_analytics = db.query(UserAnalytics).all()
    removed_analytics_count = len(all_analytics)
    for record in all_analytics:
        db.delete(record)
    
    # Remove all users except those that seem to be real users
    real_usernames = ["albin", "Alosious", "akash"]  # Based on the check_data output
    test_users = db.query(User).filter(~User.username.in_(real_usernames)).all()
    removed_users_count = len(test_users)
    for user in test_users:
        db.delete(user)
    
    # Commit changes
    db.commit()
    
    print(f"Removed {removed_analytics_count} analytics records")
    print(f"Removed {removed_users_count} test users")
    
    return removed_analytics_count, removed_users_count

def main():
    # Initialize database
    init_db()
    
    # Get database session
    db_gen = get_db()
    db = next(db_gen)
    
    try:
        print("Removing test data from database...")
        print("1. Remove only identified test data")
        print("2. Remove all data (WARNING: This will clear the entire database!)")
        
        choice = input("Enter your choice (1 or 2): ").strip()
        
        if choice == "1":
            removed_analytics, removed_users = remove_test_data(db)
        elif choice == "2":
            confirm = input("Are you sure? Type 'YES' to confirm: ").strip()
            if confirm == "YES":
                removed_analytics, removed_users = remove_all_test_data_completely(db)
            else:
                print("Operation cancelled.")
                return
        else:
            print("Invalid choice. Exiting.")
            return
        
        print(f"\nSuccessfully removed {removed_analytics} analytics records and {removed_users} test users.")
        print("Database is now clean of test data.")
        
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