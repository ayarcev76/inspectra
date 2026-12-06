import requests, json

BASE = "http://localhost:8000/api/v1"

# Login as admin
print("=== Login as admin ===")
login_resp = requests.post(f"{BASE}/auth/login", json={
    "email": "admin@inspectra.local",
    "password": "admin_pass_123"
})
login_data = login_resp.json()
token = login_data.get("access_token")
print(f"Login: {login_resp.status_code}")
print(f"Token: {token[:50]}...")
print(f"User: {login_data.get('user', {})}")

# Get registration requests
print("\n=== Get registration requests ===")
headers = {"Authorization": f"Bearer {token}"}
reqs_resp = requests.get(f"{BASE}/registration/requests", headers=headers)
print(f"Status: {reqs_resp.status_code}")
reqs_data = reqs_resp.json()
print(f"Total: {reqs_data.get('total', 'N/A')}")
for item in reqs_data.get('items', []):
    print(f"  - {item['full_name']} ({item['email']}) [{item['status']}]")

# Create a test registration
print("\n=== Create test registration ===")
reg_resp = requests.post(f"{BASE}/registration/request", json={
    "full_name": "Тест Тестовский",
    "email": "test-user@example.com",
    "password": "testpass123",
    "password_confirm": "testpass123"
})
reg_data = reg_resp.json()
print(f"Status: {reg_resp.status_code}")
print(f"Response: {json.dumps(reg_data, indent=2, ensure_ascii=False)}")

if "request" in reg_data:
    req_id = reg_data["request"]["id"]
    
    # Approve the request
    print(f"\n=== Approve request {req_id} ===")
    approve_resp = requests.patch(f"{BASE}/registration/requests/{req_id}/approve", headers=headers)
    print(f"Status: {approve_resp.status_code}")
    approve_data = approve_resp.json()
    print(f"Response: {json.dumps(approve_data, indent=2, ensure_ascii=False)[:500]}")
