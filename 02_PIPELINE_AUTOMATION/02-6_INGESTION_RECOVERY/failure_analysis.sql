-- Airbyte 내부 DB(PostgreSQL)에서 적재 실패의 원인을 월별로 집계합니다.
-- 어떤 실패부터 자동화할지 정하는 데 사용했습니다.

WITH sync_jobs AS (
    SELECT
        j.id,
        to_char(j.created_at AT TIME ZONE 'Asia/Seoul', 'YYYY-MM') AS month,
        j.status::text AS status,
        EXISTS (
            SELECT 1
            FROM attempts a
            WHERE a.job_id = j.id
              AND (
                   -- 읽던 위치가 잘못 저장됨
                   a.failure_summary::text ILIKE '%MissingTableMapEvent%'
                   -- 읽던 위치의 binlog가 이미 지워짐
                OR a.failure_summary::text ILIKE '%no longer present%'
                OR a.failure_summary::text ILIKE '%Could not find first log file%'
              )
        ) AS has_binlog_error
    FROM jobs j
    WHERE j.config_type::text = 'sync'
)
SELECT
    month,
    count(*)                                                       AS syncs,
    count(*) FILTER (WHERE status = 'failed')                      AS failed,
    count(*) FILTER (WHERE status = 'failed' AND has_binlog_error) AS failed_by_binlog
FROM sync_jobs
GROUP BY month
ORDER BY month;
