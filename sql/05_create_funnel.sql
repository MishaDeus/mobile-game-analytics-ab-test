CREATE OR REPLACE VIEW vw_experiment_level5 AS
SELECT
    experiment_group,

    COUNT(DISTINCT user_id) AS users_reached_level_5,

    COUNT(*) FILTER (
        WHERE event_name = 'level_start'
    ) AS total_attempts,

    COUNT(*) FILTER (
        WHERE event_name = 'level_complete'
    ) AS successful_attempts,

    COUNT(*) FILTER (
        WHERE event_name = 'level_fail'
    ) AS failed_attempts,

    COUNT(DISTINCT user_id) FILTER (
        WHERE event_name = 'level_complete'
    ) AS users_completed_level_5,

    ROUND(
        100.0 *
        COUNT(*) FILTER (
            WHERE event_name = 'level_complete'
        ) /
        NULLIF(
            COUNT(*) FILTER (
                WHERE event_name IN ('level_complete', 'level_fail')
            ), 0
        ),
        2
    ) AS attempt_pass_rate_pct,

    ROUND(
        COUNT(*) FILTER (
            WHERE event_name = 'level_start'
        )::numeric /
        NULLIF(COUNT(DISTINCT user_id), 0),
        2
    ) AS avg_attempts_per_user

FROM events
WHERE level_number = 5
  AND event_name IN (
      'level_start',
      'level_complete',
      'level_fail'
  )
GROUP BY experiment_group;