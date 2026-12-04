CREATE OR REPLACE VIEW vw_ltv AS

WITH observation AS (
    SELECT MAX(event_time) AS data_end
    FROM events
),

horizons AS (
    SELECT 1 AS horizon_days
    UNION ALL
    SELECT 7
    UNION ALL
    SELECT 30
),

user_ltv AS (
    SELECT
        u.user_id,
        DATE_TRUNC('month', u.registration_time)::date AS cohort_month,
        h.horizon_days,
        COALESCE(SUM(e.purchase_amount), 0) AS user_revenue

    FROM users u
    CROSS JOIN horizons h
    CROSS JOIN observation o

    LEFT JOIN events e
        ON e.user_id = u.user_id
       AND e.event_name = 'purchase'
       AND e.event_time >= u.registration_time
       AND e.event_time < (
           u.registration_time
           + h.horizon_days * INTERVAL '1 day'
       )

    WHERE u.registration_time
          + h.horizon_days * INTERVAL '1 day'
          <= o.data_end

    GROUP BY
        u.user_id,
        DATE_TRUNC('month', u.registration_time)::date,
        h.horizon_days
)

SELECT
    cohort_month,
    horizon_days,

    COUNT(*) AS eligible_users,

    COUNT(*) FILTER (
        WHERE user_revenue > 0
    ) AS paying_users,

    ROUND(SUM(user_revenue), 2) AS revenue,

    ROUND(
        SUM(user_revenue) / NULLIF(COUNT(*), 0),
        2
    ) AS ltv,

    ROUND(
        SUM(user_revenue) /
        NULLIF(
            COUNT(*) FILTER (WHERE user_revenue > 0),
            0
        ),
        2
    ) AS arppu

FROM user_ltv

GROUP BY
    cohort_month,
    horizon_days

ORDER BY
    cohort_month,
    horizon_days;
