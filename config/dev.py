"""Variables for local development runs.

Load with ``robot -V config/dev.py tests``. Any value can still be overridden
on the command line, e.g. ``-v HEADLESS:True`` or ``-v BROWSER:firefox``.
Credentials are read from environment variables; the fallbacks are the public
demo credentials published by the systems under test.
"""

import os

BASE_URL = os.getenv("BASE_URL") or "https://www.saucedemo.com"
API_URL = os.getenv("API_URL") or "https://restful-booker.herokuapp.com"

BROWSER = os.getenv("BROWSER") or "chromium"
HEADLESS = (os.getenv("HEADLESS") or "false").lower() == "true"
TIMEOUT = "10s"
SLOW_LOGIN_LIMIT = 15

SAUCE_PASSWORD = os.getenv("SAUCE_PASSWORD") or "secret_sauce"
BOOKER_USERNAME = os.getenv("BOOKER_USERNAME") or "admin"
BOOKER_PASSWORD = os.getenv("BOOKER_PASSWORD") or "password123"
