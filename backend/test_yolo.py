"""
Test script for YOLO object detection endpoint
"""
import requests

# Test the detection endpoint
def test_detection():
    url = "http://127.0.0.1:8000/detect/"
    
    # Use any image file for testing
    with open("test_image.jpg", "rb") as f:
        files = {"file": f}
        response = requests.post(url, files=files)
    
    print(f"Status Code: {response.status_code}")
    print(f"Response: {response.json()}")

if __name__ == "__main__":
    test_detection()