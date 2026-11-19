from minio import Minio

client = Minio(
    "localhost:9000",
    access_key="minio",
    secret_key="minio123",
    secure=False,
)

bucket_name = "inspectra-media"

if not client.bucket_exists(bucket_name):
    client.make_bucket(bucket_name)
    print(f"[OK] Bucket '{bucket_name}' created")
else:
    print(f"[OK] Bucket '{bucket_name}' already exists")
