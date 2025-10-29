#!/usr/bin/env python3
"""
Script to initialize the admin user in the database
"""

from database import init_db, get_db, Admin
from sqlalchemy.orm import Session
import hashlib
import sys

def create_admin(username: str, password: str, db: Session):
    """Create an admin user with the given username and password"""
    # Check if admin already exists
    existing_admin = db.query(Admin).filter(Admin.username == username).first()
    if existing_admin:
        print(f"Admin user '{username}' already exists.")
        return False
    
    # Hash password
    password_hash = hashlib.sha256(password.encode()).hexdigest()
    
    # Create new admin
    new_admin = Admin(
        username=username,
        password_hash=password_hash
    )
    db.add(new_admin)
    db.commit()
    db.refresh(new_admin)
    
    print(f"Admin user '{username}' created successfully.")
    return True

def main():
    # Initialize database
    init_db()
    
    # Get database session
    db_gen = get_db()
    db = next(db_gen)
    
    try:
        # Default admin credentials
        username = "admin"
        password = "admin123"
        
        # Override with command line arguments if provided
        if len(sys.argv) >= 3:
            username = sys.argv[1]
            password = sys.argv[2]
        elif len(sys.argv) != 1:
            print("Usage: python init_admin.py [username] [password]")
            print("If no arguments provided, defaults to username='admin' and password='admin123'")
            sys.exit(1)
        
        # Create admin user
        create_admin(username, password, db)
        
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