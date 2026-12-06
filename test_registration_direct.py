import sys
import os
import asyncio
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'backend'))

async def test_registration():
    from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
    from src.core.dependencies import async_session_factory
    from src.api.v1.registration import create_registration_request
    from src.schemas.registration_request import RegistrationRequestCreate
    from src.models.user import User
    from sqlalchemy import select
    
    async with async_session_factory() as db:
        # Test 1: Check if table exists
        result = await db.execute(select(User).limit(1))
        user = result.scalar_one_or_none()
        print(f"User table works: {user is not None}")
        
        # Test 2: Check registration_requests table
        from src.models.registration_request import RegistrationRequest
        result = await db.execute(select(RegistrationRequest).limit(1))
        req = result.scalar_one_or_none()
        print(f"RegistrationRequest table works: {req is not None}")
        
        # Test 3: Try to create a request
        try:
            data = RegistrationRequestCreate(
                full_name="Test User",
                email="test_direct@test.com",
                password="testpass123",
                password_confirm="testpass123"
            )
            response = await create_registration_request(data, db)
            print(f"Registration successful: {response}")
        except Exception as e:
            print(f"Registration ERROR: {e}")
            import traceback
            traceback.print_exc()

try:
    asyncio.run(test_registration())
except Exception as e:
    print(f"CRITICAL ERROR: {e}")
    import traceback
    traceback.print_exc()
