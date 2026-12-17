import re
from typing import Annotated, List, Literal, Optional

from pydantic import BaseModel, Field, StringConstraints, field_validator

SchedulePeriod = Literal["Morning", "Afternoon", "Evening", "Night"]


MedicationName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=128)]
Dosage = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=64)]


def normalize_time(v: str) -> str:
    """Accept local clock times and store them at the schedule's minute precision."""
    if not re.fullmatch(r"[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?", v):
        raise ValueError("scheduled_time must be HH:MM or HH:MM:SS")
    h, m, *seconds = map(int, v.split(":"))
    if h >= 24 or m >= 60 or (seconds and seconds[0] >= 60):
        raise ValueError("scheduled_time out of range")
    return f"{h:02d}:{m:02d}"


def validate_days(v: Optional[List[int]]) -> Optional[List[int]]:
    if v is not None and any(d < 0 or d > 6 for d in v):
        raise ValueError("days_of_week values must be 0-6")
    return v


class MedicationCreate(BaseModel):
    name: MedicationName
    dosage: Dosage
    schedule_period: SchedulePeriod
    scheduled_time: str = Field(..., description="Local time HH:MM or HH:MM:SS")
    frequency: Literal["daily", "weekly"] = "daily"
    days_of_week: Optional[List[int]] = Field(None, description="0=Mon..6=Sun, required for weekly")
    instruction: Optional[str] = Field(None, max_length=255)

    _time = field_validator("scheduled_time")(lambda cls, v: normalize_time(v))
    _days = field_validator("days_of_week")(lambda cls, v: validate_days(v))


class MedicationUpdate(BaseModel):
    name: Optional[MedicationName] = None
    dosage: Optional[Dosage] = None
    schedule_period: Optional[SchedulePeriod] = None
    scheduled_time: Optional[str] = None
    frequency: Optional[Literal["daily", "weekly"]] = None
    days_of_week: Optional[List[int]] = None
    instruction: Optional[str] = Field(None, max_length=255)
    is_active: Optional[bool] = None

    @field_validator("name", "dosage", "scheduled_time", "schedule_period", "frequency", "is_active")
    @classmethod
    def reject_explicit_null(cls, value):
        if value is None:
            raise ValueError("Omit unchanged medication fields instead of sending null")
        return value

    _time = field_validator("scheduled_time")(lambda cls, v: normalize_time(v) if v is not None else v)
    _days = field_validator("days_of_week")(lambda cls, v: validate_days(v))


class MedicationItemOut(BaseModel):
    id: str
    name: str
    dosage: str
    schedule_period: str
    time: str
    instruction: Optional[str]
    is_taken: bool
    status: str = "pending"  # taken | missed | pending | skipped (FR-17)
    frequency: str = "daily"


class MedicationAdherenceOut(BaseModel):
    adherence_percentage: int
    streak_days: int
    taken_doses_this_week: int
    total_doses_this_week: int
    missed_doses_this_week: int
