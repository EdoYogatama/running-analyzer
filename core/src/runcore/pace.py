def pace_s_per_km(distance_m: float, duration_s: float) -> float:
    """Average pace in seconds per kilometer. Inputs are SI units."""
    if distance_m <= 0:
        raise ValueError("distance_m must be positive")

    return duration_s / (distance_m / 1000)
