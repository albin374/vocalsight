#!/usr/bin/env python3
"""
Debug script to check what's happening with analytics
"""

import requests
import json

def debug_analytics():
    """Debug the analytics recording process"""
    print("=== Debugging Analytics Recording ===")
    
    # First, let's register a new test user
    print("\n1. Registering a new test user...")
    register_url = "http://localhost:8000/register"
    user_data = {
        "username": "test_user",
        "phone_number": "9998887777"
    }
    
    try:
        response = requests.post(
            register_url,
            headers={'Content-Type': 'application/json'},
            data=json.dumps(user_data)
        )
        
        if response.status_code == 200:
            user_response = response.json()
            user_id = user_response['id']
            print(f"   User registered successfully with ID: {user_id}")
        else:
            print(f"   Registration failed: {response.text}")
            return
            
    except Exception as e:
        print(f"   Registration error: {e}")
        return
    
    # Now try to record analytics for this user
    print("\n2. Recording analytics for the new user...")
    analytics_url = "http://localhost:8000/analytics/record"
    analytics_data = {
        "user_id": user_id,
        "feature_name": "Debug Test Feature"
    }
    
    try:
        response = requests.post(
            analytics_url,
            headers={'Content-Type': 'application/json'},
            data=json.dumps(analytics_data)
        )
        
        print(f"   Analytics Status Code: {response.status_code}")
        print(f"   Analytics Response: {response.text}")
        
        if response.status_code == 200:
            print("   Analytics recording successful!")
        else:
            print("   Analytics recording failed!")
            
    except Exception as e:
        print(f"   Analytics error: {e}")

if __name__ == "__main__":
    debug_analytics()