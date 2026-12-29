# tb6_edit.py의 깨진 치환 부분을 다시 쓴다.
p = "G:/Instruction-Roblox/Instruction-Roblox/night/tb6_edit.py"
s = open(p, encoding="utf-8", newline="").read()
a = s.index("        pat = ")
b = s.index("        if len(re.findall")
s = s[:a] + r'''        pat = "\r?\n".join(re.escape(x) for x in old.split("\n"))
        n = new.replace("\n", "\r\n") if crlf else new
''' + s[b:]
open(p, "w", encoding="utf-8", newline="").write(s)
