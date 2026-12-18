import pytest

from runcore.pace import pace_s_per_km


def test_5_km_in_25_minutes_is_5_min_per_km() -> None:
    assert pace_s_per_km(5000, 1500) == pytest.approx(300)


def test_zero_distance_is_rejected() -> None:
    with pytest.raises(ValueError):
        pace_s_per_km(0, 1500)
