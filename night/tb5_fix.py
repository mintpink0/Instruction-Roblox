import io
p="src/client/Controllers/TabletController.luau"
s=io.open(p,encoding="utf-8",newline="").read()
nl="\r\n" if "\r\n" in s else "\n"
s=s.replace("\r\n","\n")
a='''				if next(unread) == nil then acknowledge() end -- 되돌리면서 지워진 문자의 알람은 남기지 않는다
'''
b='''			if night.day ~= payload.day then glitch.target'''
assert s.count(a)==1 and s.count(b)==1
s=s.replace(a,"")
s=s.replace(b,'''			-- 새 밤이나 재시작으로 지워진 문자의 알람은 남기지 않는다
			if (reopened or not night.live) and next(unread) == nil then acknowledge() end
'''+b)
io.open(p,"w",encoding="utf-8",newline="").write(s.replace("\n",nl))
