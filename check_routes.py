import sys
import os
# Добавляем backend в путь, даже если скрипт запускается из корня
backend_path = os.path.join(os.path.dirname(__file__), 'backend')
sys.path.insert(0, backend_path)

print("Starting imports...", file=sys.stderr)

try:
    from src.main import app
    print("App imported successfully", file=sys.stderr)
    
    routes = [str(r.path) for r in app.routes]
    print(f"Total routes: {len(routes)}", file=sys.stderr)
    
    reg_routes = [r for r in routes if 'registration' in r]
    print(f"Registration routes: {reg_routes}", file=sys.stderr)
    
    with open('C:/Users/Александр/Inspectra/routes.txt', 'w', encoding='utf-8') as f:
        f.write('All routes:\n')
        for r in sorted(routes):
            f.write(f'  {r}\n')
        f.write('\nRegistration routes:\n')
        for r in reg_routes:
            f.write(f'  {r}\n')
    print("DONE - routes.txt created", file=sys.stderr)
    
except Exception as e:
    print(f"ERROR: {e}", file=sys.stderr)
    import traceback
    traceback.print_exc()
    print("ERROR written to C:/Users/Александр/Inspectra/error.txt", file=sys.stderr)
    with open('C:/Users/Александр/Inspectra/error.txt', 'w', encoding='utf-8') as f:
        f.write(str(e))
        f.write('\n\n')
        traceback.dump_exc(sys.exc_info()[2], f)
