import io
B='G:/Instruction-Roblox/Instruction-Roblox/'
def ed(p,prs):
    s=io.open(p,encoding='utf-8',newline='').read()
    for a,b in prs:
        assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    io.open(p,'w',encoding='utf-8',newline='').write(s)
ed(B+'docs/로블록스_맵포팅_변경기록.md',[('→ 다음은 PT3 점검 이상 연출 ①.','→ PT3 점검 이상 연출 ①(**완료 v196**, `night/notes/PT3.md`) → 다음은 PT4 점검 이상 연출 ②.')])
ed(B+'night/notes/PT3.md',[
('자리 59곳의 충돌(의자 48·화분 책상 15곳 등) | 책 더미와','자리 69곳의 충돌(인체 모형 4·의자 48·화분 17) | 인체 모형 구간 1~3은 뒤쪽 벽 메시와 겹친다고 나옴(원래 자리에서 도는 것이라 유니티와 같은 자리). 책 더미와'),
('S-1과 L-1은 옮긴 자리에서 응시됨. C-1은 구간 2로 응시와 보고를 확인','S-1과 L-1은 옮긴 자리에서 응시됨. C-1은 이 시험에서 시선을 못 맞춰 구간 2로 다시 봐서 천장·벽·책상 모두 응시됨'),
('접수됨. 원래 자리','접수됨(보고까지 본 것은 C-1뿐). 원래 자리')])
ed(B+'night/NIGHT_STATE.md',[(' 1일차는 태블릿이 펼쳐져 응시가 잡히지 않는다.',' 1일차 시작 직후에는 응시가 잡히지 않은 적이 있다(펼친 태블릿 탓으로 추정).')])
