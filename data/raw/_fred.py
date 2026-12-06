"""Minimal FRED API client for fetch_fred.py and fetch_epu.py (standard library only).

Reads a free FRED API key from the FRED_API_KEY environment variable
(https://fred.stlouisfed.org/docs/api/api_key.html).
"""

import json
import os
import urllib.parse
import urllib.request

API = "https://api.stlouisfed.org/fred/series/observations"


def observations(series_id: str, start: str = "2008-01-01", end: str = "2024-12-01") -> dict[str, float]:
    """Monthly observations of one series as {'2008m1': value, ...}."""
    key = os.environ.get("FRED_API_KEY")
    if not key:
        raise SystemExit("Set FRED_API_KEY to a free FRED API key: "
                         "https://fred.stlouisfed.org/docs/api/api_key.html")
    query = urllib.parse.urlencode({"series_id": series_id, "api_key": key, "file_type": "json",
                                    "observation_start": start, "observation_end": end})
    with urllib.request.urlopen(f"{API}?{query}", timeout=60) as response:
        obs = json.load(response)["observations"]
    return {f"{int(o['date'][:4])}m{int(o['date'][5:7])}": float(o["value"]) for o in obs}
