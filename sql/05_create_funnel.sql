CREATE OR REPLACE VIEW vw_user_funnel AS

WITH user_flags AS (
    SELECT
        u.user_id,

        BOOL_OR(e.event_name = 'session_start')
            AS had_session,

        BOOL_OR(e.event_name = 'level_start')
            AS started_level,

        BOOL_OR(
            e.event_name = 'level_start'
            AND e.level_number = 5
        ) AS reached_level_5,

        BOOL_OR(
            e.event_name = 'level_complete'
            AND e.level_number = 5
        ) AS completed_level_5,

        BOOL_OR(e.event_name = 'purchase')
            AS made_purchase

    FROM users u
    LEFT JOIN events e
        ON e.user_id = u.user_id
       AND e.event_time >= u.registration_time

    GROUP BY u.user_id
),

counts AS (
    SELECT
        COUNT(*) AS registrations,

        COUNT(*) FILTER (
            WHERE had_session
        ) AS first_session,

        COUNT(*) FILTER (
            WHERE started_level
        ) AS first_level_start,

        COUNT(*) FILTER (
            WHERE reached_level_5
        ) AS reached_level_5,

        COUNT(*) FILTER (
            WHERE completed_level_5
        ) AS completed_level_5,

        COUNT(*) FILTER (
            WHERE made_purchase
        ) AS first_purchase

    FROM user_flags
),

funnel_stages AS (
    SELECT
        1 AS stage_order,
        'Gameplay' AS funnel_branch,
        'Registration' AS stage,
        registrations AS users_count,
        NULL::bigint AS previous_stage_users
    FROM counts

    UNION ALL

    SELECT
        2, 'Gameplay', 'First session',
        first_session, registrations
    FROM counts

    UNION ALL

    SELECT
        3, 'Gameplay', 'First level start',
        first_level_start, first_session
    FROM counts

    UNION ALL

    SELECT
        4, 'Gameplay', 'Reached level 5',
        reached_level_5, first_level_start
    FROM counts

    UNION ALL

    SELECT
        5, 'Gameplay', 'Completed level 5',
        completed_level_5, reached_level_5
    FROM counts

    UNION ALL

    SELECT
        6, 'Monetization', 'First purchase',
        first_purchase, registrations
    FROM counts
)

SELECT
    stage_order,
    funnel_branch,
    stage,
    users_count,
    previous_stage_users,

    ROUND(
        100.0 * users_count /
        NULLIF((SELECT registrations FROM counts), 0),
        2
    ) AS conversion_from_registration_pct,

    ROUND(
        100.0 * users_count /
        NULLIF(previous_stage_users, 0),
        2
    ) AS conversion_from_previous_pct

FROM funnel_stages;





