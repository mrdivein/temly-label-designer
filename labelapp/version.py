"""Application version and the public place updates come from.

The release workflow reads ``__version__``: raising it on the default branch builds a new installer and publishes it.
"""
__version__ = "22.11.0"

# Public repository whose GitHub Releases hold the installers (this repository).
UPDATE_REPO = "mrdivein/temly-label-designer"
