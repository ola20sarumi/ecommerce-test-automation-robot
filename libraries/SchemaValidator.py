"""Robot Framework keywords for checking JSON responses against JSON Schema contracts.

Contracts live in ``schemas/restful_booker.json`` under ``$defs``; a keyword call
names the contract to use, e.g. ``Should Match Schema    ${body}    booking``.
Validation uses JSON Schema draft 2020-12 with format checking, so
``"format": "date"`` is enforced (an ISO 8601 calendar date such as 2027-01-31).
"""

import json
from pathlib import Path

from jsonschema import Draft202012Validator
from robot.api import logger
from robot.api.deco import keyword, library

SCHEMA_FILE = Path(__file__).resolve().parent.parent / "schemas" / "restful_booker.json"


@library(scope="GLOBAL")
class SchemaValidator:
    """Validates JSON data against the named contracts in ``schemas/restful_booker.json``."""

    def __init__(self, schema_file: str = str(SCHEMA_FILE)):
        self._schema = json.loads(Path(schema_file).read_text(encoding="utf-8"))
        Draft202012Validator.check_schema(self._schema)
        self._validators = {}

    def _validator(self, contract: str) -> Draft202012Validator:
        if contract not in self._schema["$defs"]:
            known = ", ".join(sorted(self._schema["$defs"]))
            raise ValueError(f"Unknown contract '{contract}'. Known contracts: {known}.")
        if contract not in self._validators:
            schema = dict(self._schema, **{"$ref": f"#/$defs/{contract}"})
            self._validators[contract] = Draft202012Validator(
                schema, format_checker=Draft202012Validator.FORMAT_CHECKER
            )
        return self._validators[contract]

    @keyword
    def should_match_schema(self, data, contract: str):
        """Fails if ``data`` does not match the named ``contract``, listing every problem with its JSON path.

        Example: ``Should Match Schema    ${body}    created_booking``
        """
        errors = sorted(self._validator(contract).iter_errors(data), key=lambda error: list(error.path))
        if errors:
            problems = "; ".join(f"{error.json_path}: {error.message}" for error in errors[:10])
            more = f" (and {len(errors) - 10} more)" if len(errors) > 10 else ""
            raise AssertionError(f"Response does not match contract '{contract}': {problems}{more}")
        logger.info(f"Response matches contract '{contract}'.")
