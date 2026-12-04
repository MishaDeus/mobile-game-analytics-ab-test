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





CREATE OR REPLACE VIEW vw_experiment_retention_stats AS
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
        o.last_date
    FROM users u
    JOIN user_experiments x USING (user_id)
    CROSS JOIN observation o
),

user_retention AS (
    SELECT
        c.user_id,
        c.experiment_group,

        CASE
            WHEN c.registration_date + 1 <= c.last_date
            THEN TRUE ELSE NULL
        END AS d1_eligible,

        CASE
            WHEN c.registration_date + 1 <= c.last_date
            THEN EXISTS (
                SELECT 1
                FROM activity a
                WHERE a.user_id = c.user_id
                  AND a.activity_date = c.registration_date + 1
            )
            ELSE NULL
        END AS returned_d1,

        CASE
            WHEN c.registration_date + 7 <= c.last_date
            THEN TRUE ELSE NULL
        END AS d7_eligible,

        CASE
            WHEN c.registration_date + 7 <= c.last_date
            THEN EXISTS (
                SELECT 1
                FROM activity a
                WHERE a.user_id = c.user_id
                  AND a.activity_date = c.registration_date + 7
            )
            ELSE NULL
        END AS returned_d7

    FROM cohort c
)

SELECT
    experiment_group,

    COUNT(*) FILTER (
        WHERE d1_eligible IS TRUE
    ) AS d1_total,

    COUNT(*) FILTER (
        WHERE returned_d1 IS TRUE
    ) AS d1_returned,

    COUNT(*) FILTER (
        WHERE returned_d1 IS FALSE
    ) AS d1_not_returned,

    COUNT(*) FILTER (
        WHERE d7_eligible IS TRUE
    ) AS d7_total,

    COUNT(*) FILTER (
        WHERE returned_d7 IS TRUE
    ) AS d7_returned,

    COUNT(*) FILTER (
        WHERE returned_d7 IS FALSE
    ) AS d7_not_returned

FROM user_retention
GROUP BY experiment_group;

CREATE OR REPLACE VIEW vw_ab_test_significance AS

WITH counts AS (
    SELECT
        experiment_group,
        d1_total,
        d1_returned,
        d7_total,
        d7_returned
    FROM vw_experiment_retention_stats
),

ab AS (
    SELECT
        MAX(d1_total) FILTER (
            WHERE experiment_group = 'A'
        ) AS n1_d1,

        MAX(d1_returned) FILTER (
            WHERE experiment_group = 'A'
        ) AS x1_d1,

        MAX(d1_total) FILTER (
            WHERE experiment_group = 'B'
        ) AS n2_d1,

        MAX(d1_returned) FILTER (
            WHERE experiment_group = 'B'
        ) AS x2_d1,

        MAX(d7_total) FILTER (
            WHERE experiment_group = 'A'
        ) AS n1_d7,

        MAX(d7_returned) FILTER (
            WHERE experiment_group = 'A'
        ) AS x1_d7,

        MAX(d7_total) FILTER (
            WHERE experiment_group = 'B'
        ) AS n2_d7,

        MAX(d7_returned) FILTER (
            WHERE experiment_group = 'B'
        ) AS x2_d7
    FROM counts
),

rates AS (
    SELECT
        *,
        x1_d1::numeric / n1_d1 AS p1_d1,
        x2_d1::numeric / n2_d1 AS p2_d1,
        x1_d7::numeric / n1_d7 AS p1_d7,
        x2_d7::numeric / n2_d7 AS p2_d7
    FROM ab
),

z_values AS (
    SELECT
        *,
        (
            p2_d1 - p1_d1
        ) / SQRT(
            (
                (
                    (x1_d1 + x2_d1)::numeric /
                    (n1_d1 + n2_d1)
                ) *
                (
                    1 - (x1_d1 + x2_d1)::numeric /
                    (n1_d1 + n2_d1)
                )
            ) *
            (
                1.0 / n1_d1 + 1.0 / n2_d1
            )
        ) AS z_d1,

        (
            p2_d7 - p1_d7
        ) / SQRT(
            (
                (
                    (x1_d7 + x2_d7)::numeric /
                    (n1_d7 + n2_d7)
                ) *
                (
                    1 - (x1_d7 + x2_d7)::numeric /
                    (n1_d7 + n2_d7)
                )
            ) *
            (
                1.0 / n1_d7 + 1.0 / n2_d7
            )
        ) AS z_d7

    FROM rates
)

SELECT
    'D1' AS metric,
    n1_d1 AS users_a,
    n2_d1 AS users_b,
    ROUND(100 * (p1_d1), 2) AS rate_a_pct,
    ROUND(100 * (p2_d1), 2) AS rate_b_pct,
    ROUND(100 * (p2_d1 - p1_d1), 2) AS difference_pp,
    ROUND(z_d1, 4) AS z_statistic,
    ROUND(
        (2 * (1 - 0.5 * (1 + erf(ABS(z_d1) / SQRT(2)))))::numeric,
        6
    ) AS p_value
FROM z_values

UNION ALL

SELECT
    'D7',
    n1_d7,
    n2_d7,
    ROUND(100 * p1_d7, 2),
    ROUND(100 * p2_d7, 2),
    ROUND(100 * (p2_d7 - p1_d7), 2),
    ROUND(z_d7, 4),
    ROUND(
        (2 * (1 - 0.5 * (1 + erf(ABS(z_d7) / SQRT(2)))))::numeric,
        6
    )
FROM z_values; 

CREATE OR REPLACE VIEW vw_ab_test_confidence_intervals AS

WITH counts AS (
    SELECT
        MAX(d1_total) FILTER (WHERE experiment_group = 'A') AS n1_d1,
        MAX(d1_returned) FILTER (WHERE experiment_group = 'A') AS x1_d1,
        MAX(d1_total) FILTER (WHERE experiment_group = 'B') AS n2_d1,
        MAX(d1_returned) FILTER (WHERE experiment_group = 'B') AS x2_d1,

        MAX(d7_total) FILTER (WHERE experiment_group = 'A') AS n1_d7,
        MAX(d7_returned) FILTER (WHERE experiment_group = 'A') AS x1_d7,
        MAX(d7_total) FILTER (WHERE experiment_group = 'B') AS n2_d7,
        MAX(d7_returned) FILTER (WHERE experiment_group = 'B') AS x2_d7
    FROM vw_experiment_retention_stats
),

metrics AS (
    SELECT
        'D1' AS metric,
        n1_d1 AS n_a,
        x1_d1 AS x_a,
        n2_d1 AS n_b,
        x2_d1 AS x_b
    FROM counts

    UNION ALL

    SELECT
        'D7',
        n1_d7,
        x1_d7,
        n2_d7,
        x2_d7
    FROM counts
),

rates AS (
    SELECT
        *,
        x_a::numeric / n_a AS p_a,
        x_b::numeric / n_b AS p_b
    FROM metrics
),

intervals AS (
    SELECT
        *,
        p_b - p_a AS difference,
        SQRT(
            p_a * (1 - p_a) / n_a +
            p_b * (1 - p_b) / n_b
        ) AS standard_error
    FROM rates
)

SELECT
    metric,
    n_a AS users_a,
    n_b AS users_b,
    ROUND(100 * difference, 2) AS difference_pp,
    ROUND(100 * (difference - 1.96 * standard_error), 2) AS ci_lower_pp,
    ROUND(100 * (difference + 1.96 * standard_error), 2) AS ci_upper_pp
FROM intervals;
