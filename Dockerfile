# Repeatable runtime for the test suite: Python 3.12 + Node.js 22 + Playwright Chromium.
#
# Build:  docker build -t ecommerce-test-automation-robot .
# Smoke:  docker run --rm -v "$PWD/results:/tests/results" ecommerce-test-automation-robot
# Full:   docker run --rm -v "$PWD/results:/tests/results" --entrypoint pabot \
#             ecommerce-test-automation-robot --processes 4 -V config/test.py \
#             --skiponfailure known-bug --outputdir results tests
FROM python:3.12-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

ARG NODE_MAJOR=22

# Node.js is required by the Browser library's Playwright wrapper.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
    && curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /tests

# Dependencies first, so code changes do not invalidate this (slow) layer.
COPY requirements.txt .
RUN pip install -r requirements.txt \
    && rfbrowser init --with-deps chromium \
    && rm -rf /var/lib/apt/lists/*

COPY . .

# Runs as root so the mounted results/ folder is writable on any host
# without matching user ids; the container is short-lived and only talks
# to the two public systems under test.
ENTRYPOINT ["robot", "-V", "config/test.py", "--outputdir", "results"]
CMD ["--include", "smoke", "--exclude", "known-bug", "tests"]
