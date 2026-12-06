import sys
import os
backend_dir = os.path.join(os.path.dirname(__file__), 'backend')
sys.path.insert(0, backend_dir)

with open('C:/Users/Александр/Inspectra/registration_test.txt', 'w', encoding='utf-8') as f:
    try:
        f.write("Step 1: Importing registration module...\n")
        from src.api.v1 import registration
        f.write("OK: Module imported\n")
        f.write("Module file: " + registration.__file__ + "\n")
        
        f.write("Step 2: Checking router...\n")
        f.write("Router prefix: " + registration.router.prefix + "\n")
        f.write("Router routes count: " + str(len(registration.router.routes)) + "\n")
        
        f.write("Step 3: Importing v1 router...\n")
        from src.api.v1 import router as v1_router
        f.write("V1 Router file: " + str(v1_router.__file__) + "\n")
        
        f.write("Step 4: Importing main app...\n")
        from src.main import app
        all_routes = [str(r.path) for r in app.routes if hasattr(r, 'path')]
        f.write("Total routes: " + str(len(all_routes)) + "\n")
        reg_routes = [r for r in all_routes if 'registration' in r]
        f.write("Registration routes: " + str(len(reg_routes)) + "\n")
        for r in reg_routes:
            f.write("  - " + r + "\n")
        
        f.write("\nSUCCESS: All imports OK\n")
        
    except Exception as e:
        f.write("ERROR: " + str(e) + "\n\n")
        import traceback
        f.write(traceback.format_exc())
        f.write("\n\nREGISTRATION FILE CONTENT:\n")
        try:
            with open(os.path.join(backend_dir, 'src/api/v1/registration.py'), 'r', encoding='utf-8') as rf:
                f.write(rf.read()[:500])
        except:
            pass

with open('C:/Users/Александр/Inspectra/registration_test.txt', 'r', encoding='utf-8') as f:
    print(f.read())
