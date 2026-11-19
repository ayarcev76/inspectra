class APIError(Exception):
    def __init__(self, code: str, message: str, http_status: int = 400, details: dict | None = None):
        self.code = code
        self.message = message
        self.http_status = http_status
        self.details = details or {}

    def to_dict(self) -> dict:
        return {
            "error": {
                "code": self.code,
                "message": self.message,
                "status": self.http_status,
                "details": self.details,
            }
        }
