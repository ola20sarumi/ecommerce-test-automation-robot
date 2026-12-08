"""Variables for CI and Docker runs.

Load with ``robot -V config/test.py tests``. Headless by default and with more
generous timeouts, because shared CI runners are slower than a laptop.
Credentials are read from environment variables (GitHub Secrets in CI); the
fallbacks are the public demo credentials published by the systems under test.
"""

import os

BASE_URL = os.getenv("BASE_URL") or "https://www.saucedemo.com"
API_URL = os.getenv("API_URL") or "https://restful-booker.herokuapp.com"

BROWSER = os.getenv("BROWSER") or "chromium"
HEADLESS = (os.getenv("HEADLESS") or "true").lower() == "true"
TIMEOUT = "20s"
SLOW_LOGIN_LIMIT = 20

SAUCE_PASSWORD = os.getenv("SAUCE_PASSWORD") or "secret_sauce"
BOOKER_USERNAME = os.getenv("BOOKER_USERNAME") or "admin"
BOOKER_PASSWORD = os.getenv("BOOKER_PASSWORD") or "password123"
