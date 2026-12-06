class ApiError(Exception):
    """Raise this anywhere in a route to send a clean JSON error to the app."""

    def __init__(self, message: str, status: int = 400):
        super().__init__(message)
        self.message = message
        self.status = status
