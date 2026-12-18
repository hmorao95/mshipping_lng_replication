"""FRED client for fetch_fred.py and fetch_epu.py.

Reads every series as FRED published it on VINTAGE, the day the author
downloaded the data, through FRED's real-time (ALFRED) archive. Later revisions
therefore do not change the files: FRED revised INDPRO after that day, and an
unpinned download moves usipi by up to 1.1 log points.

Uses pyfred-client (https://pypi.org/project/pyfred-client/) and a free FRED
API key in the FRED_API_KEY environment variable
(https://fred.stlouisfed.org/docs/api/api_key.html).
"""

import os

from pyfred import FredClient

VINTAGE = "2026-11-14"


def observations(series_id: str, start: str = "2008-01", end: str = "2024-12",
                 vintage: str = VINTAGE) -> dict[str, float]:
    """Monthly observations of one series as of VINTAGE, as {'2008m1': value, ...}."""
    if not os.environ.get("FRED_API_KEY"):
        raise SystemExit("Set FRED_API_KEY to a free FRED API key: "
                         "https://fred.stlouisfed.org/docs/api/api_key.html")
    obs = FredClient().observations(series_id, start=start, end=end, vintage_dates=[vintage])
    return {f"{d.year}m{d.month}": float(v) for d, v in zip(obs["date"], obs["value"])}
