"""Custom Robot Framework keyword library that builds realistic test data with Faker.

Set the ``FAKER_SEED`` environment variable to make generated data
reproducible, e.g. when re-running a failed CI build locally.
"""

import os
from datetime import date, timedelta

from faker import Faker
from robot.api import logger
from robot.api.deco import keyword, library

ADDITIONAL_NEEDS = ["Breakfast", "Late checkout", "Airport transfer", "Extra pillows", "Parking"]


@library(scope="GLOBAL", auto_keywords=False)
class DataGenerator:
    """Generates checkout customers and booking payloads for UI and API tests."""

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

    @keyword
    def generate_booking_payload(self) -> dict:
        """Returns a valid restful-booker booking body with future check-in/check-out dates."""
        checkin = date.today() + timedelta(days=self._faker.random_int(min=1, max=90))
        checkout = checkin + timedelta(days=self._faker.random_int(min=1, max=14))
        return {
            "firstname": self._faker.first_name(),
            "lastname": self._faker.last_name(),
            "totalprice": self._faker.random_int(min=50, max=2000),
            "depositpaid": self._faker.boolean(),
            "bookingdates": {
                "checkin": checkin.isoformat(),
                "checkout": checkout.isoformat(),
            },
            "additionalneeds": self._faker.random_element(ADDITIONAL_NEEDS),
        }

    @keyword
    def generate_booking_payload_with(self, field: str, value):
        """Returns a valid booking payload with one field changed, for validation tests.

        ``field`` is a dotted path such as ``totalprice`` or ``bookingdates.checkin``.
        ``value`` is the new value, or one of two markers:

        - ``<missing>``: remove the field entirely
        - ``<before-checkin>``: set the date to one day before the check-in date
        """
        payload = self.generate_booking_payload()
        *parents, name = field.split(".")
        target = payload
        for parent in parents:
            target = target[parent]
        if name not in target:
            raise ValueError(f"Unknown booking field '{field}'.")
        if value == "<missing>":
            del target[name]
        elif value == "<before-checkin>":
            checkin = date.fromisoformat(payload["bookingdates"]["checkin"])
            target[name] = (checkin - timedelta(days=1)).isoformat()
        else:
            target[name] = value
        return payload

    @keyword
    def generate_partial_booking_update(self) -> dict:
        """Returns a body for PATCH that changes only ``firstname`` and ``additionalneeds``."""
        return {
            "firstname": self._faker.first_name(),
            "additionalneeds": self._faker.random_element(ADDITIONAL_NEEDS),
        }
