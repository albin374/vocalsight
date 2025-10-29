#!/usr/bin/env python3
"""
Script to test the analytics recording endpoint
"""

import requests
import json

def test_analytics_recording():
    """Test the analytics recording endpoint"""
    url = "http://localhost:8000/analytics/record"
    
    # Test data - using existing user ID from the database
    test_data = {
        "user_id": 1,  # albin
        "feature_name": "Test Feature"
    }
    
    try:
        response = requests.post(
            url,
            headers={'Content-Type': 'application/json'},
            data=json.dumps(test_data)
        )
        
        print(f"Status Code: {response.status_code}")
        print(f"Response: {response.text}")
        
        if response.status_code == 200:
            print("Analytics recording successful!")
            return True
        else:
            print("Analytics recording failed!")
            return False
            
    except Exception as e:
        print(f"Error: {e}")
        return False

if __name__ == "__main__":
    test_analytics_recording()