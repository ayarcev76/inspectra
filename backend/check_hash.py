with open('/tmp/hash.txt', 'r') as f:
    h = f.read()

print(f"Length: {len(h)}")
print(f"First 5 chars: {repr(h[:5])}")
print(f"Hash: {h}")

# Тестируем bcrypt
import bcrypt
result = bcrypt.checkpw(b'admin', h.encode())
print(f"Verify 'admin': {result}")
