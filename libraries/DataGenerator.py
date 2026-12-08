"""Custom Robot Framework keyword library that builds realistic test data with Faker.

Set the ``FAKER_SEED`` environment variable to make generated data
reproducible, e.g. when re-running a failed CI build locally.
"""

import os
from faker import Faker
from robot.api import logger
from robot.api.deco import keyword, library


@library(scope="GLOBAL", auto_keywords=False)
class DataGenerator:
    """Generates checkout customers for UI tests."""

    def __init__(self, locale: str = "en_GB"):
        self._faker = Faker(locale)
        seed = os.getenv("FAKER_SEED")
        if seed:
            self._faker.seed_instance(int(seed))
            logger.info(f"DataGenerator seeded with FAKER_SEED={seed}")

    @keyword
    def generate_checkout_customer(self) -> dict:
        """Returns a dictionary with ``first_name``, ``last_name`` and ``postal_code``."""
        return {
            "first_name": self._faker.first_name(),
            "last_name": self._faker.last_name(),
            "postal_code": self._faker.postcode(),
        }
