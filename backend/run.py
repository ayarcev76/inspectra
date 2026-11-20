"""Run server with correct path setup."""
import sys
import os

# Explicitly add backend to path
backend_dir = os.path.dirname(os.path.abspath(__file__))
if backend_dir not in sys.path:
    sys.path.insert(0, backend_dir)

# Debug: print what we're loading
with open('C:/Users/Александр/Inspectra/load_debug.txt', 'w', encoding='utf-8') as f:
    f.write("Python executable: " + sys.executable + "\n")
    f.write("CWD: " + os.getcwd() + "\n")
    f.write("Backend dir: " + backend_dir + "\n")
    f.write("sys.path[:3]: " + str(sys.path[:3]) + "\n\n")
    
    # Import the app
    from src.main import app
    
    routes = [str(r.path) for r in app.routes if hasattr(r, 'path')]
    f.write("Total routes: " + str(len(routes)) + "\n")
    
    reg_routes = [r for r in routes if 'registration' in r]
    f.write("Registration routes: " + str(len(reg_routes)) + "\n")
    for r in reg_routes:
        f.write("  - " + r + "\n")
    
    f.write("\nRouter module path: " + str(__file__) + "\n")

# Now run uvicorn
from uvicorn import run
from src.main import app

run(app, host="0.0.0.0", port=8000)
