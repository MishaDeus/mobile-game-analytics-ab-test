"""
Generate a synthetic users table for a casual free-to-play game.

Output:
    data/users.csv

Run:
    python generate_users.py

The data is synthetic. Probabilities are illustrative, not industry benchmarks.
"""

from pathlib import Path

import numpy as np
import pandas as pd


# -----------------------------
# Configuration
# -----------------------------
SEED = 42
N_USERS = 10_000

# One calendar year of registrations (end date is exclusive).
START_DATE = "2025-01-01"
END_DATE = "2026-01-01"

OUTPUT_PATH = Path("data/users.csv")


def generate_users() -> pd.DataFrame:
    """Create one row per synthetic user."""
    rng = np.random.default_rng(SEED)

    start = pd.Timestamp(START_DATE)
    end = pd.Timestamp(END_DATE)

    # Random registration timestamps spread across the year.
    total_seconds = int((end - start).total_seconds())
    offsets = rng.integers(0, total_seconds, size=N_USERS)
    registration_time = start + pd.to_timedelta(offsets, unit="s")

    # Countries and acquisition channels are assigned independently for now.
    countries = rng.choice(
        ["US", "GB", "DE", "BR", "PL", "JP", "CA", "Other"],
        size=N_USERS,
        p=[0.20, 0.10, 0.12, 0.15, 0.10, 0.08, 0.08, 0.17],
    )

    acquisition_channels = rng.choice(
        ["organic", "paid_social", "search_ads", "influencer"],
        size=N_USERS,
        p=[0.35, 0.35, 0.20, 0.10],
    )

    # User segment is fixed at registration; actual purchases will be generated later.
    payer_type = rng.choice(
        ["non_payer", "regular_spender", "big_spender"],
        size=N_USERS,
        p=[0.90, 0.08, 0.02],
    )

    users = pd.DataFrame(
        {
            "user_id": np.arange(1, N_USERS + 1),
            "registration_time": registration_time,
            "country": countries,
            "acquisition_channel": acquisition_channels,
            "payer_type": payer_type,
        }
    )

    # Stable ordering makes the CSV easier to inspect.
    users = users.sort_values("registration_time").reset_index(drop=True)
    return users


def validate_users(users: pd.DataFrame) -> None:
    """Fail fast if the generated data violates basic expectations."""
    assert len(users) == N_USERS, "Unexpected number of users."
    assert users["user_id"].is_unique, "user_id must be unique."
    assert users["registration_time"].notna().all(), "Missing registration timestamps."
    assert users["country"].notna().all(), "Missing country values."
    assert users["acquisition_channel"].notna().all(), "Missing acquisition channels."
    assert users["payer_type"].notna().all(), "Missing payer types."

    start = pd.Timestamp(START_DATE)
    end = pd.Timestamp(END_DATE)
    assert users["registration_time"].ge(start).all()
    assert users["registration_time"].lt(end).all()


def main() -> None:
    users = generate_users()
    validate_users(users)

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    users.to_csv(OUTPUT_PATH, index=False, date_format="%Y-%m-%d %H:%M:%S")

    print(f"Generated {len(users):,} users.")
    print(f"Registration period: {START_DATE} to {END_DATE} (end exclusive)")
    print(f"Saved to: {OUTPUT_PATH.resolve()}")
    print("\nPayer-type distribution:")
    print(users["payer_type"].value_counts(normalize=True).mul(100).round(2).astype(str) + "%")
    print("\nSample:")
    print(users.head(10).to_string(index=False))


if __name__ == "__main__":
    main()
