CREATE OR REPLACE VIEW vw_user_metrics AS
WITH user_events AS (
    SELECT
        user_id,
        COUNT(*) FILTER (
            WHERE event_name = 'session_start'
        ) AS total_sessions,

        COUNT(*) FILTER (
            WHERE event_name = 'purchase'
        ) AS total_purchases,

        COALESCE(
            SUM(purchase_amount) FILTER (
                WHERE event_name = 'purchase'
            ), 0
        ) AS total_revenue,

        MIN(event_time) FILTER (
            WHERE event_name = 'session_start'
        ) AS first_session,

        MAX(event_time) FILTER (
            WHERE event_name = 'session_start'
        ) AS last_session,

        COUNT(DISTINCT DATE(event_time)) FILTER (
            WHERE event_name = 'session_start'
        ) AS active_days

    FROM events
    GROUP BY user_id
)
SELECT
    u.user_id,
    u.registration_time,
    u.country,
    u.acquisition_channel,
    u.payer_type,
    x.experiment_group,

    COALESCE(e.total_sessions, 0) AS total_sessions,
    COALESCE(e.total_purchases, 0) AS total_purchases,
    COALESCE(e.total_revenue, 0) AS total_revenue,
    e.first_session,
    e.last_session,
    COALESCE(e.active_days, 0) AS active_days

FROM users u
LEFT JOIN user_experiments x
    ON u.user_id = x.user_id
LEFT JOIN user_events e
    ON u.user_id = e.user_id;