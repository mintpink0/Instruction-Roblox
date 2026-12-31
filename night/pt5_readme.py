import io
p="G:/NCAI_BrokenCompass/horror house/Builds/RobloxTest/tools/README_tools.md"
s=io.open(p,encoding="utf-8",newline="").read()
a="[빛](H-1·C-2·S-2·T-3·L-2, 12-31 PT4)의 빛 값 덤프"
assert s.count(a)==1
s=s.replace(a,"[빛](H-1·C-2·S-2·T-3·L-2, 12-31 PT4)의 빛 값, [켬](H-2·T-1·H-4, 12-31 PT5)의 물·핏물·걷어차기 값 덤프")
io.open(p,"w",encoding="utf-8",newline="").write(s)
