"""Debug script to check what's happening with the server routes."""
import sys
import os

# Get the path to the backend
backend_dir = os.path.join(os.path.dirname(__file__), 'backend')
sys.path.insert(0, backend_dir)

print("Backend dir:", backend_dir)
print("Python executable:", sys.executable)
print("Python path:", sys.path[:3])

# Now import and check
from src.main import app

print("\n=== ALL ROUTES ===")
for route in app.routes:
    if hasattr(route, 'path') and hasattr(route, 'methods'):
        print(f"  {route.path} -> {route.methods}")

print("\n=== REGISTRATION ROUTES ===")
reg_routes = [r for r in app.routes if hasattr(r, 'path') and 'registration' in r.path]
for r in reg_routes:
    print(f"  {r.path} -> {getattr(r, 'methods', 'N/A')}")

print("\n=== ROUTER MODULES ===")
from src.api.v1 import router as api_router
print(f"API Router tags: {[rt.tags for rt in api_router.routes]}")
