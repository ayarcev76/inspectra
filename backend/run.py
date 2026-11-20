"""Run server with correct path setup."""
import sys
import os

# Add the backend/src directory to Python path so that 'src' package is importable
# This works regardless of the current working directory
backend_dir = os.path.dirname(os.path.abspath(__file__))
src_dir = os.path.join(backend_dir, "src")
if src_dir not in sys.path:
    sys.path.insert(0, backend_dir)

if __name__ == "__main__":
    import uvicorn
    from src.config import settings

    uvicorn.run(
        "src.main:app",
        host="0.0.0.0",
        port=settings.api_port,
        reload=bool(settings.debug),
    )
