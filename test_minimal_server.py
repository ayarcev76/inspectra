"""Minimal test - create app and add routes directly."""
import sys
import os

# Set path
backend_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'backend')
if backend_dir not in sys.path:
    sys.path.insert(0, backend_dir)

# Create minimal FastAPI app
from fastapi import FastAPI
app = FastAPI()

# Manually import and include routers
from src.api.v1.router import router as v1_router

# Check the v1 router
routes = [r.path for r in v1_router.routes if hasattr(r, 'path')]
print("V1 Router routes:", len(routes))
print("Registration routes:", [r for r in routes if 'registration' in r])

# Include in app
app.include_router(v1_router)

# Check final app routes
final_routes = [r.path for r in app.routes if hasattr(r, 'path')]
print("\nApp routes total:", len(final_routes))
print("Registration in app:", [r for r in final_routes if 'registration' in r])

# Run server
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
