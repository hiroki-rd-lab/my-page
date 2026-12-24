import re
import sys
from collections import deque
from datetime import date
from html import escape
from pathlib import Path


def update_recent_memos(path):
    page = path.with_name("index.html")
    if page.is_symlink() or not page.is_file():
        return

    # 頁を直接開いても読めるよう、覚え書きの一覧だけを書き換える。
    before, start, rest = page.read_text(encoding="utf-8").partition('<ol id="recent-memos">')
    _, end, after = rest.partition("</ol>")
    if not start or not end:
        return

    with path.open(encoding="utf-8") as memo:
        lines = deque(memo, maxlen=3)
    items = []
    for line in lines:
        text = escape(line.rstrip("\r\n").removeprefix("- "))
        text = re.sub(r"^(\d{4}-\d{2}-\d{2}) ", r"<time>\1</time> ", text)
        items.append(f"        <li>{text}</li>\n")
    page.write_text(before + start + "\n" + "".join(items) + "      " + end + after, encoding="utf-8")


def main():
    text = " ".join(sys.argv[1:])
    if not text.strip() or "\n" in text or "\r" in text:
        sys.exit('一行の文を指定してください。例：python3 tools/memo.py "猫に会った"')

    path = Path(__file__).resolve().parent.parent / "memo.md"
    if path.is_symlink():
        sys.exit("memo.md がシンボリックリンクのため、追記できません。")

    line = f"- {date.today()} {text}\n"
    with path.open("a+b") as memo:
        # 既存の最終行に改行がない場合だけ、行を区切る。
        if memo.tell():
            memo.seek(-1, 2)
            if memo.read(1) != b"\n":
                line = "\n" + line
        memo.write(line.encode("utf-8"))

    update_recent_memos(path)


if __name__ == "__main__":
    main()
