"""Единая формула оценки инспекции.

score = pass / (pass + fail) * 100 — ответы «н/п» (na) в знаменатель
не входят, иначе оценка зависит от количества неприменимых пунктов.
"""


def calculate_score(passed: int, failed: int) -> int:
    denominator = passed + failed
    if denominator <= 0:
        return 0
    return round(passed / denominator * 100)
