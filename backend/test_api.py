"""
Simple test script for UroSmart Backend API
Run this after starting the server to verify all endpoints work
"""

import requests
import json

BASE_URL = "http://localhost:5000/api"

def test_health():
    """Test health check endpoint"""
    print("\n🔍 Testing health check...")
    response = requests.get(f"{BASE_URL}/health")
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    return response.status_code == 200

def test_signup():
    """Test user signup"""
    print("\n🔍 Testing signup...")
    data = {
        "phone_number": "+1234567890",
        "email": "test@example.com",
        "password": "testpassword123"
    }
    response = requests.post(f"{BASE_URL}/auth/signup", json=data)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    
    if response.status_code in [201, 409]:  # 409 if user already exists
        if response.status_code == 201:
            return response.json().get('access_token')
        else:
            # Try login instead
            return test_login()
    return None

def test_login():
    """Test user login"""
    print("\n🔍 Testing login...")
    data = {
        "email": "test@example.com",
        "password": "testpassword123"
    }
    response = requests.post(f"{BASE_URL}/auth/login", json=data)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    
    if response.status_code == 200:
        return response.json().get('access_token')
    return None

def test_get_current_user(token):
    """Test get current user"""
    print("\n🔍 Testing get current user...")
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{BASE_URL}/auth/me", headers=headers)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    return response.status_code == 200

def test_create_report(token):
    """Test create report"""
    print("\n🔍 Testing create report...")
    headers = {"Authorization": f"Bearer {token}"}
    data = {
        "case_number": "TEST-2025-001",
        "yeast_present": True,
        "yeast_count": 5,
        "yeast_confidence": 0.92,
        "triple_phosphate_present": False,
        "triple_phosphate_count": 0,
        "triple_phosphate_confidence": 0.0,
        "calcium_oxalate_present": True,
        "calcium_oxalate_count": 3,
        "calcium_oxalate_confidence": 0.85,
        "squamous_cells_present": False,
        "squamous_cells_count": 0,
        "squamous_cells_confidence": 0.0
    }
    response = requests.post(f"{BASE_URL}/reports", json=data, headers=headers)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    
    if response.status_code == 201:
        return response.json().get('report', {}).get('id')
    return None

def test_get_reports(token):
    """Test get all reports"""
    print("\n🔍 Testing get reports...")
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{BASE_URL}/reports", headers=headers)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    return response.status_code == 200

def test_get_single_report(token, report_id):
    """Test get single report"""
    print(f"\n🔍 Testing get report {report_id}...")
    headers = {"Authorization": f"Bearer {token}"}
    response = requests.get(f"{BASE_URL}/reports/{report_id}", headers=headers)
    print(f"Status: {response.status_code}")
    print(f"Response: {response.json()}")
    return response.status_code == 200

def run_all_tests():
    """Run all API tests"""
    print("=" * 60)
    print("🧪 UroSmart Backend API Tests")
    print("=" * 60)
    
    # Test health check
    if not test_health():
        print("❌ Health check failed! Is the server running?")
        return
    
    # Test signup/login
    token = test_signup()
    if not token:
        print("❌ Authentication failed!")
        return
    
    print(f"\n✅ Got access token: {token[:20]}...")
    
    # Test get current user
    if not test_get_current_user(token):
        print("❌ Get current user failed!")
        return
    
    # Test create report
    report_id = test_create_report(token)
    if not report_id:
        print("❌ Create report failed!")
        return
    
    print(f"\n✅ Created report with ID: {report_id}")
    
    # Test get reports
    if not test_get_reports(token):
        print("❌ Get reports failed!")
        return
    
    # Test get single report
    if not test_get_single_report(token, report_id):
        print("❌ Get single report failed!")
        return
    
    print("\n" + "=" * 60)
    print("✅ All tests passed!")
    print("=" * 60)

if __name__ == "__main__":
    try:
        run_all_tests()
    except requests.exceptions.ConnectionError:
        print("\n❌ Error: Could not connect to server!")
        print("Make sure the backend is running: python app.py")
    except Exception as e:
        print(f"\n❌ Error: {e}")
