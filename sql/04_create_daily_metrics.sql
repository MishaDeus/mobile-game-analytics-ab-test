CREATE OR REPLACE VIEW vw_daily_metrics AS
SELECT
    DATE(event_time) AS activity_date,

    COUNT(DISTINCT user_id) FILTER (
        WHERE event_name = 'session_start'
    ) AS dau,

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
    ) AS daily_revenue

FROM events
GROUP BY DATE(event_time)
ORDER BY activity_date;