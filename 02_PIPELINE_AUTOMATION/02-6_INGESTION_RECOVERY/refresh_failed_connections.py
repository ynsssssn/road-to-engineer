"""binlog 오류로 멈춘 Airbyte 커넥션만 골라 Refresh 하는 예시입니다.

운영 코드의 판정 규칙을 보여주기 위해 다시 쓴 것으로, `api`는 아래 네 메서드를 가진
클라이언트라고 가정합니다.
    last_job(connection_id)              -> Job | None    가장 최근 작업
    last_successful_refresh(connection_id) -> Job | None  가장 최근에 성공한 Refresh
    start_refresh(connection_id)         -> job_id        기존 데이터를 유지하는 Merge 방식
    wait(job_id)                         -> str           끝난 뒤의 상태
"""
from __future__ import annotations

import logging
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone

KST = timezone(timedelta(hours=9))
LOOKBACK = timedelta(hours=24)

# 다시 실행해도 같은 자리에서 실패하고, Refresh로 복구하는 오류
BINLOG_ERRORS = (
    "MissingTableMapEventException",  # 읽던 위치가 잘못 저장됨
    "no longer present",              # 저장된 위치가 원본에 없음
    "Could not find first log file",  # binlog가 지워짐
)


@dataclass(frozen=True)
class Job:
    id: int
    kind: str          # "sync" | "refresh"
    status: str        # "succeeded" | "failed" | "running"
    created_at: datetime
    error: str = ""


def needs_refresh(job: Job | None, now: datetime) -> bool:
    """마지막 작업이 최근 24시간 안에 binlog 오류로 실패한 적재인가"""
    return (
        job is not None
        and job.kind == "sync"
        and job.status == "failed"
        and job.created_at > now - LOOKBACK
        and any(pattern.lower() in job.error.lower() for pattern in BINLOG_ERRORS)
    )


def refreshed_today(job: Job | None, now: datetime) -> bool:
    return job is not None and job.created_at.astimezone(KST).date() == now.astimezone(KST).date()


def refresh_failed_connections(api, connections: dict[str, str], now: datetime) -> None:
    """connections는 {이름: connection_id}. 사람이 봐야 할 것이 있으면 예외로 올려 알림을 보냅니다."""
    targets = {}
    for name, connection_id in connections.items():
        job = api.last_job(connection_id)
        if needs_refresh(job, now):
            targets[name] = (connection_id, job.id)

    needs_human = []
    for name, (connection_id, failed_job_id) in targets.items():
        # 앞 커넥션을 복구하는 동안 누군가 손댔으면 건너뜁니다.
        if api.last_job(connection_id).id != failed_job_id:
            logging.info("%s: 이미 다른 작업이 있어 건너뜀", name)
            continue
        # 오늘 복구했는데 또 깨졌다면 다른 원인일 수 있습니다.
        if refreshed_today(api.last_successful_refresh(connection_id), now):
            needs_human.append(f"{name}: 오늘 복구했는데 다시 실패")
            continue
        # 원본 부하를 막기 위해 하나씩 실행하고 끝날 때까지 기다립니다.
        status = api.wait(api.start_refresh(connection_id))
        logging.info("%s: refresh %s", name, status)
        if status != "succeeded":
            needs_human.append(f"{name}: refresh {status}")

    if needs_human:
        raise RuntimeError(" / ".join(needs_human))
