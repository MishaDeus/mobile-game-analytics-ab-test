CREATE DATABASE game_analytics; 
CREATE TABLE users (
    user_id BIGINT PRIMARY KEY,
    registration_time TIMESTAMP NOT NULL,
    country VARCHAR(20) NOT NULL,
    acquisition_channel VARCHAR(50) NOT NULL,
    payer_type VARCHAR(30) NOT NULL
);
ALTER TABLE users
ADD CONSTRAINT chk_payer_type
CHECK (payer_type IN (
    'non_payer',
    'regular_spender',
    'big_spender'
));

ALTER TABLE users
ADD CONSTRAINT chk_acquisition_channel
CHECK (acquisition_channel IN (
    'organic',
    'paid_social',
    'search_ads',
    'influencer'
));
CREATE TABLE events (
    event_id BIGINT PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users(user_id),
    event_time TIMESTAMP NOT NULL,
    event_name VARCHAR(30) NOT NULL,
    session_id UUID NOT NULL,
    level_number INTEGER,
    experiment_group CHAR(1) NOT NULL,
    purchase_amount NUMERIC(10, 2),

    CHECK (event_name IN (
        'session_start',
        'level_start',
        'level_complete',
        'level_fail',
        'purchase',
        'session_end'
    )),
    CHECK (experiment_group IN ('A', 'B'))
);

CREATE INDEX idx_events_user_time
ON events(user_id, event_time);

CREATE INDEX idx_events_name
ON events(event_name); 
CREATE TABLE user_experiments (
    user_id BIGINT PRIMARY KEY REFERENCES users(user_id),
    experiment_group CHAR(1) NOT NULL
        CHECK (experiment_group IN ('A', 'B'))
);
