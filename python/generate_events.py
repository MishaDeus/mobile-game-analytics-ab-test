import numpy as np
import pandas as pd
from pathlib import Path
from uuid import uuid4

SEED = 42
INPUT_USERS = Path("data/users.csv")
OUTPUT_EVENTS = Path("data/events.csv")
OUTPUT_ASSIGNMENTS = Path("data/user_experiments.csv")
SIMULATION_END = pd.Timestamp("2026-01-01")

# Базовая вероятность возврата по дням после регистрации.
# К ней добавляется поправка по результату последней игровой сессии.
def return_probability(day):
    if day == 1:
        return 0.70
    if day == 2:
        return 0.60
    if day == 3:
        return 0.50
    if day <= 5:
        return 0.45
    if day == 6:
        return 0.35
    if day == 7:
        return 0.30
    if day <= 14:
        return 0.20
    if day <= 30:
        return 0.10
    return 0.05


SESSIONS_PER_DAY = (1, 3)  # включительно
LEVEL_ATTEMPTS_PER_SESSION = (2, 6)
MAX_CONSECUTIVE_FAILURES = 3

DEFAULT_PASS_PROBABILITY = 0.80
LEVEL_PASS_PROBABILITIES = {
    1: 0.95,
    2: 0.90,
    3: 0.85,
    4: 0.80,
    # Уровень 5 задаётся отдельно для A/B-групп.
}
A_LEVEL_5_PASS_PROBABILITY = 0.40
B_LEVEL_5_PASS_PROBABILITY = 0.90

# Поправки к вероятности возврата по результату последней сессии.
RETURN_BONUS_AFTER_WIN = 0.10
RETURN_PENALTY_AFTER_LOSS = -0.10
RETURN_PENALTY_AFTER_THREE_FAILURES = -0.25

MAX_RETURN_PROBABILITY = 0.95
MIN_RETURN_PROBABILITY = 0.00

# Покупки по-прежнему не зависят от сложности уровней и их результатов.
PURCHASE_PROBABILITIES = {
    "non_payer": 0.00,
    "regular_spender": 0.10,
    "big_spender": 0.25,
}
PURCHASE_AMOUNTS = {
    "regular_spender": [1.99, 2.99, 4.99],
    "big_spender": [4.99, 9.99, 19.99],
}

# Отдельный генератор нужен, чтобы назначение A/B-группы не зависело
# от количества случайных событий в симуляции.
assignment_rng = np.random.default_rng(SEED + 1)
rng = np.random.default_rng(SEED)


def add_event(rows, user_id, time, name, session_id, level, group, amount=None):
    rows.append({
        "user_id": int(user_id),
        "event_time": time,
        "event_name": name,
        "session_id": session_id,
        "level_number": level,
        "experiment_group": group,
        "purchase_amount": amount,
    })


def main():
    if not INPUT_USERS.exists():
        raise FileNotFoundError(
            f"Не найден {INPUT_USERS}. Запусти скрипт из папки проекта."
        )

    users = pd.read_csv(INPUT_USERS, parse_dates=["registration_time"])
    required = {"user_id", "registration_time", "payer_type"}
    missing = required - set(users.columns)
    if missing:
        raise ValueError(f"В users.csv не хватает колонок: {sorted(missing)}")

    rows = []
    assignments = []

    for user in users.itertuples(index=False):
        uid = int(user.user_id)
        registered = pd.Timestamp(user.registration_time)
        payer = user.payer_type

        # A/B-группа назначается один раз на пользователя.
        group = str(assignment_rng.choice(["A", "B"]))
        p_level_5 = (
            A_LEVEL_5_PASS_PROBABILITY
            if group == "A"
            else B_LEVEL_5_PASS_PROBABILITY
        )
        assignments.append({
            "user_id": uid,
            "experiment_group": group,
        })

        current_level = 1
        day = registered.normalize()
        day_number = 0

        # Поправка рассчитывается по последней сессии пользователя
        # и сохраняется, пока не состоится следующая игровая сессия.
        return_modifier = 0.0

        while day < SIMULATION_END:
            if day_number == 0:
                active_today = True
            else:
                base_probability = return_probability(day_number)
                adjusted_probability = np.clip(
                    base_probability + return_modifier,
                    MIN_RETURN_PROBABILITY,
                    MAX_RETURN_PROBABILITY,
                )
                active_today = rng.random() < adjusted_probability

            if active_today:
                n_sessions = int(rng.integers(
                    SESSIONS_PER_DAY[0],
                    SESSIONS_PER_DAY[1] + 1
                ))

                # По условию на возврат влияет именно последняя сессия дня.
                last_session_modifier = return_modifier

                for _ in range(n_sessions):
                    start = day + pd.Timedelta(
                        seconds=int(rng.integers(8 * 3600, 23 * 3600))
                    )
                    sid = str(uuid4())
                    add_event(
                        rows, uid, start, "session_start", sid, None, group
                    )

                    # Покупка генерируется независимо от сложности уровней.
                    if rng.random() < PURCHASE_PROBABILITIES[payer]:
                        amount = float(rng.choice(PURCHASE_AMOUNTS[payer]))
                        add_event(
                            rows,
                            uid,
                            start + pd.Timedelta(
                                seconds=int(rng.integers(10, 300))
                            ),
                            "purchase",
                            sid,
                            None,
                            group,
                            amount,
                        )

                    n_attempts = int(rng.integers(
                        LEVEL_ATTEMPTS_PER_SESSION[0],
                        LEVEL_ATTEMPTS_PER_SESSION[1] + 1
                    ))
                    failures_in_row = 0
                    last_level_passed = None
                    last_time = start

                    for _ in range(n_attempts):
                        if failures_in_row >= MAX_CONSECUTIVE_FAILURES:
                            break

                        level = current_level
                        level_start = last_time + pd.Timedelta(
                            seconds=int(rng.integers(5, 60))
                        )
                        add_event(
                            rows,
                            uid,
                            level_start,
                            "level_start",
                            sid,
                            level,
                            group,
                        )

                        p_pass = (
                            p_level_5
                            if level == 5
                            else LEVEL_PASS_PROBABILITIES.get(
                                level, DEFAULT_PASS_PROBABILITY
                            )
                        )
                        passed = rng.random() < p_pass
                        level_end = level_start + pd.Timedelta(
                            seconds=int(rng.integers(30, 240))
                        )

                        if passed:
                            add_event(
                                rows,
                                uid,
                                level_end,
                                "level_complete",
                                sid,
                                level,
                                group,
                            )
                            current_level += 1
                            failures_in_row = 0
                            last_level_passed = True
                        else:
                            add_event(
                                rows,
                                uid,
                                level_end,
                                "level_fail",
                                sid,
                                level,
                                group,
                            )
                            failures_in_row += 1
                            last_level_passed = False

                        last_time = level_end

                    add_event(
                        rows,
                        uid,
                        last_time + pd.Timedelta(seconds=5),
                        "session_end",
                        sid,
                        None,
                        group,
                    )

                    # Обновляем поправку после каждой сессии.
                    # В конце дня останется поправка от последней сессии.
                    if failures_in_row >= MAX_CONSECUTIVE_FAILURES:
                        session_modifier = RETURN_PENALTY_AFTER_THREE_FAILURES
                    elif last_level_passed:
                        session_modifier = RETURN_BONUS_AFTER_WIN
                    else:
                        session_modifier = RETURN_PENALTY_AFTER_LOSS

                    last_session_modifier = session_modifier

                return_modifier = last_session_modifier

            day += pd.Timedelta(days=1)
            day_number += 1

    events = pd.DataFrame(rows)
    events = events.sort_values(
        ["event_time", "user_id"]
    ).reset_index(drop=True)
    events.insert(
        0,
        "event_id",
        np.arange(1, len(events) + 1, dtype=np.int64),
    )

    OUTPUT_EVENTS.parent.mkdir(parents=True, exist_ok=True)
    events.to_csv(OUTPUT_EVENTS, index=False, na_rep="")
    pd.DataFrame(assignments).to_csv(OUTPUT_ASSIGNMENTS, index=False)

    print(f"Пользователей: {len(users):,}")
    print(f"Событий: {len(events):,}")
    print(f"События сохранены: {OUTPUT_EVENTS}")
    print(f"A/B-группы сохранены: {OUTPUT_ASSIGNMENTS}")
    print("\nКоличество событий по типам:")
    print(events["event_name"].value_counts())
    print("\nРазмеры A/B-групп:")
    print(pd.DataFrame(assignments)["experiment_group"].value_counts())


if __name__ == "__main__":
    main()

