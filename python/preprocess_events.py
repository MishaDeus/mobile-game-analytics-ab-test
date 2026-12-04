import pandas as pd

df = pd.read_csv("data/events.csv")

df["level_number"] = df["level_number"].astype("Int64")

df.to_csv(
    "data/events.csv",
    index=False,
    na_rep=""
)