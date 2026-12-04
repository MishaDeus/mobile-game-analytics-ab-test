CREATE OR REPLACE VIEW vw_experiment_retention AS

WITH observation AS (
    SELECT MAX(DATE(event_time)) AS last_date
    FROM events
    WHERE event_name = 'session_start'
),

activity AS (
    SELECT DISTINCT
        user_id,
        DATE(event_time) AS activity_date
    FROM events
    WHERE event_name = 'session_start'
),

cohort AS (
    SELECT
        u.user_id,
        x.experiment_group,
        DATE(u.registration_time) AS registration_date,

        o.last_date,

        EXISTS (
            SELECT 1
            FROM activity a
            WHERE a.user_id = u.user_id
              AND a.activity_date =
                  DATE(u.registration_time) + 1
        ) AS returned_d1,

        EXISTS (
            SELECT 1
            FROM activity a
            WHERE a.user_id = u.user_id
              AND a.activity_date =
                  DATE(u.registration_time) + 7
        ) AS returned_d7

    FROM users u
    JOIN user_experiments x
        ON u.user_id = x.user_id
    CROSS JOIN observation o
),

retention AS (
    SELECT
        experiment_group,

        COUNT(*) FILTER (
            WHERE registration_date + 1 <= last_date
        ) AS d1_eligible_users,

        COUNT(*) FILTER (
            WHERE registration_date + 1 <= last_date
              AND returned_d1
        ) AS d1_returned_users,

        COUNT(*) FILTER (
            WHERE registration_date + 7 <= last_date
        ) AS d7_eligible_users,

        COUNT(*) FILTER (
            WHERE registration_date + 7 <= last_date
              AND returned_d7
        ) AS d7_returned_users

    FROM cohort
    GROUP BY experiment_group
)

SELECT
    experiment_group,
    'D1' AS retention_day,
    d1_eligible_users AS eligible_users,
    d1_returned_users AS returned_users,
    d1_returned_users::numeric /
        NULLIF(d1_eligible_users, 0) AS retention_rate
FROM retention

UNION ALL

SELECT
    experiment_group,
    'D7' AS retention_day,
    d7_eligible_users AS eligible_users,
    d7_returned_users AS returned_users,
    d7_returned_users::numeric /
        NULLIF(d7_eligible_users, 0) AS retention_rate
FROM retention;