"""Vertical kanji date for hyprlock. Self-check: python3 kanji_date.py --test"""
import datetime
import sys

DIGITS = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]


def number(n):
    """1 to 99."""
    if n < 10:
        return DIGITS[n]
    return ("" if n < 20 else DIGITS[n // 10]) + "十" + DIGITS[n % 10]


def kanji(day):
    return f"{number(day.month)}月{number(day.day)}日　{'月火水木金土日'[day.weekday()]}曜日"


if __name__ != "__main__":
    pass
elif "--test" in sys.argv:
    assert [number(n) for n in (1, 10, 12, 20, 31)] == ["一", "十", "十二", "二十", "三十一"]
    assert kanji(datetime.date(2026, 12, 5)) == "十二月五日　土曜日"
    print("ok")
else:
    print("\n".join(kanji(datetime.date.today())))
