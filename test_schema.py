import sys
import os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'backend'))

try:
    from src.schemas.registration_request import RegistrationRequestCreate
    print("Schema imported OK")
    
    data = {
        'full_name': 'Test',
        'email': 'test@test.com',
        'password': 'pass123',
        'password_confirm': 'pass123'
    }
    obj = RegistrationRequestCreate(**data)
    print("Schema validation OK:", obj.model_dump())
except Exception as e:
    print("ERROR:", e)
    import traceback
    traceback.print_exc()
