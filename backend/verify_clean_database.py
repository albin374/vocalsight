#!/usr/bin/env python3
"""
Script to verify that the database is clean of test data
"""

from database import init_db, get_db, User, UserAnalytics, Admin
from sqlalchemy.orm import Session
import sys

def verify_clean_database(db: Session):
    """Verify that the database is clean of test data"""
    
    print("=== VERIFYING DATABASE CLEANLINESS ===\n")
    
    # Check for known test user identifiers
    test_usernames = ["john_doe", "jane_smith", "bob_wilson", "alice_brown", "test_user"]
    test_phone_numbers = ["1234567890", "0987654321", "5551234567", "5559876543", "9998887777"]
    
    test_users = db.query(User).filter(
        User.username.in_(test_usernames) | 
        User.phone_number.in_(test_phone_numbers)
    ).all()
    
    if test_users:
        print("WARNING: Found potential test users:")
        for user in test_users:
            print(f"  - ID: {user.id}, Username: {user.username}, Phone: {user.phone_number}")
        return False
    else:
        print("✓ No known test users found")
    
    print()
    
    # Check for test analytics data
    test_features = ["Test Feature", "Debug Test Feature"]
    test_analytics = db.query(UserAnalytics).filter(
        UserAnalytics.feature_name.in_(test_features)
    ).all()
    
    if test_analytics:
        print("WARNING: Found potential test analytics records:")
        for record in test_analytics:
            print(f"  - ID: {record.id}, User ID: {record.user_id}, Feature: {record.feature_name}, Count: {record.usage_count}")
        return False
    else:
        print("✓ No known test analytics records found")
    
    print()
    
    # Check for users with suspicious phone numbers (all same digits, sequential, etc.)
    all_users = db.query(User).all()
    suspicious_users = []
    
    for user in all_users:
        phone = user.phone_number.replace("+", "").replace("-", "").replace(" ", "")
        # Check for obvious test patterns
        if (phone in ["1234567890", "0987654321"] or 
            len(phone) == 10 and len(set(phone)) == 1 or  # All same digits
            phone.startswith("555")):  # Common test number prefix
            suspicious_users.append(user)
    
    if suspicious_users:
        print("WARNING: Found users with suspicious phone numbers:")
        for user in suspicious_users:
            print(f"  - ID: {user.id}, Username: {user.username}, Phone: {user.phone_number}")
        return False
    else:
        print("✓ No users with obviously suspicious phone numbers found")
    
    print()
    
    # Summary
    users_count = len(all_users)
    analytics_count = db.query(UserAnalytics).count()
    admins_count = db.query(Admin).count()
    
    print(f"=== DATABASE SUMMARY ===")
    print(f"Total Users: {users_count}")
    print(f"Total Analytics Records: {analytics_count}")
    print(f"Total Admins: {admins_count}")
    
    if users_count > 0:
        print("\nUser List:")
        for user in all_users:
            print(f"  - {user.username} ({user.phone_number})")
    
    print("\n=== VERIFICATION COMPLETE ===")
    print("Database appears to be clean of test data.")
    return True

def main():
    # Initialize database
    init_db()
    
    # Get database session
    db_gen = get_db()
    db = next(db_gen)
    
    try:
        is_clean = verify_clean_database(db)
        
        if is_clean:
            print("\n✓ DATABASE VERIFICATION PASSED")
            print("The database is clean of test data.")
        else:
            print("\n✗ DATABASE VERIFICATION FAILED")
            print("Potential test data found in the database.")
            return 1
            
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