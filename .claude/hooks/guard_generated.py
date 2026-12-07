# PreToolUse 훅: 첫 줄이 "-- 생성 파일"인 파일은 Edit/Write를 막는다(docs/CLAUDE.md §2.1).
import json
import os
import sys

path = json.load(sys.stdin.buffer)["tool_input"]["file_path"]
if os.path.exists(path):
    with open(path, encoding="utf-8-sig", errors="ignore") as f:
        if f.readline().startswith("-- 생성 파일"):
            sys.stderr.write("생성 파일입니다. 손으로 고치지 말고 유니티 덤프·tools/ 생성기를 고쳐 다시 생성하세요(/regen-data).")
            sys.exit(2)
