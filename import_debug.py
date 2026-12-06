import sys
import os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'backend'))

with open('C:/Users/Александр/Inspectra/import_debug.txt', 'w', encoding='utf-8') as f:
    f.write("Python executable: " + sys.executable + "\n")
    f.write("Python path: " + repr(sys.path[:5]) + "\n\n")
    
    try:
        import src.api.v1.router as router_module
        f.write("Router module: " + router_module.__file__ + "\n")
        f.write("Has registration: " + str(hasattr(router_module, 'registration')) + "\n")
        
        # Check if router is in the v1 namespace
        if hasattr(router_module, 'router'):
            f.write("V1 router found\n")
            f.write("V1 router tags: " + str(router_module.router.tags) + "\n")
        
        # Now check the app
        import src.main
        
        reg_routes = [str(r.path) for r in src.main.app.routes if hasattr(r, 'path') and 'registration' in r.path]
        f.write("\nRegistration routes in app:\n")
        for r in reg_routes:
            f.write("  " + r + "\n")
        
        f.write("\nTotal routes in app: " + str(len([r for r in src.main.app.routes if hasattr(r, 'path')])) + "\n")
        
    except Exception as e:
        f.write("ERROR: " + str(e) + "\n")
        import traceback
        f.write(traceback.format_exc())

with open('C:/Users/Александр/Inspectra/import_debug.txt', 'r', encoding='utf-8') as f:
    print(f.read())
