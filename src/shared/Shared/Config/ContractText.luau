--[[
	ContractText — 파견 근무 계약서 문구(원문: 한국어)와 언어별 번역.
	ContractController가 플레이어 언어(Translator.LocaleId)로 고른다. 없는 언어는 영어(en).

	키: 언어 코드(소문자). "zh-cn"·"zh-tw"는 지역까지, 나머지는 앞 두 글자만 본다.
	Articles[i] = { 제목, 본문 } — 본문의 \n 은 줄바꿈.
	문구를 고치면 ko를 먼저 고치고 다른 언어도 맞춘다.
]]

local Text = {}

Text.ko = {
	Title = "파견 근무 계약서",
	Articles = {
		{ "제1조 (근무)", "철거 전 5일간, 매일 00:00부터 04:00까지 폐교 1층을 순찰한다." },
		{ "제2조 (업무)", "점검 대상을 확인하고 태블릿으로 [정상] 또는 [이상]을 보고한다." },
		{ "제3조 (연락)", "회사의 지시는 태블릿 메세지로 전달되며,\n회사가 보낸 메세지는 정상적으로 발송된다." },
		{ "제4조 (안전)", "근무 중 생긴 상해와 정신적 변화에 관하여 회사는 책임지지 않는다." },
		{ "제5조 (기밀)", "근무자는 현장에서 보고 들은 내용을 외부에 누설하지 않는다." },
		{ "제6조 (근무자)", "근무자는 근무 시간 동안 근무지를 이탈할 수 없다." },
		{ "제7조 (해지)", "근무자가 근무를 이어갈 수 없는 경우,\n회사는 계약을 해지하고 근무기간 만큼 보상을 지급한다." },
	},
	SignLabel = "근무자 서명",
	SignHint = "마우스로 서명하세요",
	Clear = "지우기",
	ClockIn = "출근",
	Prompt = "[E] 계약서 확인",
}

Text.en = {
	Title = "Assignment Contract",
	Articles = {
		{ "Article 1 (Duty)", "Patrol the first floor of the closed school nightly, 00:00 to 04:00, for the 5 days before demolition." },
		{ "Article 2 (Tasks)", "Check inspection items and report [Normal] or [Abnormal] on the tablet." },
		{ "Article 3 (Contact)", "Company instructions arrive as tablet messages,\nand messages from the Company are delivered normally." },
		{ "Article 4 (Safety)", "The Company bears no responsibility for any injury or psychological change incurred on duty." },
		{ "Article 5 (Secrecy)", "The Worker shall not disclose anything seen or heard on site to outside parties." },
		{ "Article 6 (Worker)", "The Worker may not leave the post during working hours." },
		{ "Article 7 (Termination)", "If the Worker is unable to continue,\nthe Company shall terminate the contract and pay compensation for the period served." },
	},
	SignLabel = "Worker's Signature",
	SignHint = "Sign with your mouse",
	Clear = "Clear",
	ClockIn = "Clock In",
	Prompt = "[E] Read contract",
}

Text.ja = {
	Title = "派遣勤務契約書",
	Articles = {
		{ "第1条（勤務）", "取り壊し前の5日間、毎日00:00から04:00まで廃校の1階を巡回する。" },
		{ "第2条（業務）", "点検対象を確認し、タブレットで「正常」または「異常」を報告する。" },
		{ "第3条（連絡）", "会社の指示はタブレットのメッセージで伝えられ、\n会社が送ったメッセージは正常に送信される。" },
		{ "第4条（安全）", "勤務中に生じた負傷及び精神的変化について、会社は責任を負わない。" },
		{ "第5条（機密）", "勤務者は現場で見聞きした内容を外部に漏らしてはならない。" },
		{ "第6条（勤務者）", "勤務者は勤務時間中、勤務地を離れてはならない。" },
		{ "第7条（解除）", "勤務者が勤務を続けられない場合、\n会社は契約を解除し、勤務期間分の報酬を支払う。" },
	},
	SignLabel = "勤務者署名",
	SignHint = "マウスで署名してください",
	Clear = "消去",
	ClockIn = "出勤",
	Prompt = "[E] 契約書を確認",
}

Text["zh-cn"] = {
	Title = "派遣工作合同",
	Articles = {
		{ "第1条（工作）", "在拆除前的5天内，每天从00:00到04:00巡逻废弃学校的一楼。" },
		{ "第2条（业务）", "确认检查对象，并用平板报告【正常】或【异常】。" },
		{ "第3条（联络）", "公司的指示通过平板消息传达，\n公司发出的消息均会正常发送。" },
		{ "第4条（安全）", "对于工作中发生的伤害和精神变化，公司概不负责。" },
		{ "第5条（保密）", "工作人员不得向外泄露在现场所见所闻的内容。" },
		{ "第6条（工作人员）", "工作人员在工作时间内不得擅离工作岗位。" },
		{ "第7条（解除）", "如工作人员无法继续工作，\n公司将解除合同并按工作天数支付补偿。" },
	},
	SignLabel = "工作人员签名",
	SignHint = "请用鼠标签名",
	Clear = "清除",
	ClockIn = "上班",
	Prompt = "[E] 查看合同",
}

Text["zh-tw"] = {
	Title = "派遣工作合約",
	Articles = {
		{ "第1條（工作）", "在拆除前的5天內，每天從00:00到04:00巡邏廢棄學校的一樓。" },
		{ "第2條（業務）", "確認檢查對象，並用平板回報【正常】或【異常】。" },
		{ "第3條（聯絡）", "公司的指示透過平板訊息傳達，\n公司發出的訊息皆會正常發送。" },
		{ "第4條（安全）", "對於工作中發生的傷害與精神變化，公司概不負責。" },
		{ "第5條（保密）", "工作人員不得向外洩露在現場所見所聞的內容。" },
		{ "第6條（工作人員）", "工作人員在工作時間內不得擅離工作崗位。" },
		{ "第7條（解除）", "如工作人員無法繼續工作，\n公司將解除合約並依工作天數支付補償。" },
	},
	SignLabel = "工作人員簽名",
	SignHint = "請用滑鼠簽名",
	Clear = "清除",
	ClockIn = "上班",
	Prompt = "[E] 查看合約",
}

Text.es = {
	Title = "Contrato de Asignación",
	Articles = {
		{ "Artículo 1 (Servicio)", "Patrullar la planta baja de la escuela cerrada cada noche, de 00:00 a 04:00, durante los 5 días previos a la demolición." },
		{ "Artículo 2 (Tareas)", "Revisar los puntos de inspección e informar [Normal] o [Anormal] en la tableta." },
		{ "Artículo 3 (Contacto)", "Las instrucciones de la Empresa llegan como mensajes en la tableta,\ny los mensajes de la Empresa se entregan con normalidad." },
		{ "Artículo 4 (Seguridad)", "La Empresa no se responsabiliza de ninguna lesión ni cambio psicológico sufrido durante el servicio." },
		{ "Artículo 5 (Confidencialidad)", "El Trabajador no revelará a terceros nada de lo visto u oído en el lugar." },
		{ "Artículo 6 (Trabajador)", "El Trabajador no podrá abandonar su puesto durante el horario de trabajo." },
		{ "Artículo 7 (Rescisión)", "Si el Trabajador no puede continuar,\nla Empresa rescindirá el contrato y pagará una compensación por el periodo trabajado." },
	},
	SignLabel = "Firma del Trabajador",
	SignHint = "Firma con el ratón",
	Clear = "Borrar",
	ClockIn = "Fichar entrada",
	Prompt = "[E] Leer contrato",
}

Text.pt = {
	Title = "Contrato de Designação",
	Articles = {
		{ "Artigo 1 (Serviço)", "Patrulhar o primeiro andar da escola fechada todas as noites, das 00:00 às 04:00, durante os 5 dias antes da demolição." },
		{ "Artigo 2 (Tarefas)", "Verificar os itens de inspeção e relatar [Normal] ou [Anormal] no tablet." },
		{ "Artigo 3 (Contato)", "As instruções da Empresa chegam como mensagens no tablet,\ne as mensagens da Empresa são entregues normalmente." },
		{ "Artigo 4 (Segurança)", "A Empresa não se responsabiliza por qualquer lesão ou alteração psicológica sofrida em serviço." },
		{ "Artigo 5 (Sigilo)", "O Trabalhador não revelará a terceiros nada do que viu ou ouviu no local." },
		{ "Artigo 6 (Trabalhador)", "O Trabalhador não pode abandonar o posto durante o horário de trabalho." },
		{ "Artigo 7 (Rescisão)", "Se o Trabalhador não puder continuar,\na Empresa rescindirá o contrato e pagará compensação pelo período trabalhado." },
	},
	SignLabel = "Assinatura do Trabalhador",
	SignHint = "Assine com o mouse",
	Clear = "Apagar",
	ClockIn = "Bater ponto",
	Prompt = "[E] Ler contrato",
}

Text.fr = {
	Title = "Contrat d'Affectation",
	Articles = {
		{ "Article 1 (Service)", "Patrouiller chaque nuit au rez-de-chaussée de l'école fermée, de 00:00 à 04:00, pendant les 5 jours précédant la démolition." },
		{ "Article 2 (Tâches)", "Vérifier les points d'inspection et signaler [Normal] ou [Anormal] sur la tablette." },
		{ "Article 3 (Contact)", "Les instructions de la Société arrivent par messages sur la tablette,\net les messages de la Société sont transmis normalement." },
		{ "Article 4 (Sécurité)", "La Société décline toute responsabilité pour toute blessure ou altération psychologique survenue en service." },
		{ "Article 5 (Secret)", "L'Employé ne divulguera à personne ce qu'il a vu ou entendu sur place." },
		{ "Article 6 (Employé)", "L'Employé ne peut pas quitter son poste pendant les heures de travail." },
		{ "Article 7 (Résiliation)", "Si l'Employé ne peut pas continuer,\nla Société résiliera le contrat et versera une indemnité pour la période effectuée." },
	},
	SignLabel = "Signature de l'Employé",
	SignHint = "Signez avec la souris",
	Clear = "Effacer",
	ClockIn = "Pointer",
	Prompt = "[E] Lire le contrat",
}

Text.de = {
	Title = "Einsatzvertrag",
	Articles = {
		{ "Artikel 1 (Dienst)", "In den 5 Tagen vor dem Abriss jede Nacht von 00:00 bis 04:00 Uhr das Erdgeschoss der geschlossenen Schule bestreifen." },
		{ "Artikel 2 (Aufgaben)", "Prüfpunkte kontrollieren und auf dem Tablet [Normal] oder [Auffällig] melden." },
		{ "Artikel 3 (Kontakt)", "Anweisungen der Firma kommen als Tablet-Nachrichten,\nund Nachrichten der Firma werden ordnungsgemäß zugestellt." },
		{ "Artikel 4 (Sicherheit)", "Die Firma übernimmt keine Haftung für Verletzungen oder psychische Veränderungen im Dienst." },
		{ "Artikel 5 (Geheimhaltung)", "Der Mitarbeiter gibt nichts, was er vor Ort sieht oder hört, an Dritte weiter." },
		{ "Artikel 6 (Mitarbeiter)", "Der Mitarbeiter darf seinen Posten während der Arbeitszeit nicht verlassen." },
		{ "Artikel 7 (Kündigung)", "Kann der Mitarbeiter nicht weitermachen,\nkündigt die Firma den Vertrag und zahlt eine Entschädigung für die geleistete Zeit." },
	},
	SignLabel = "Unterschrift des Mitarbeiters",
	SignHint = "Mit der Maus unterschreiben",
	Clear = "Löschen",
	ClockIn = "Einstempeln",
	Prompt = "[E] Vertrag lesen",
}

Text.ru = {
	Title = "Договор о командировании",
	Articles = {
		{ "Статья 1 (Служба)", "В течение 5 дней до сноса ежедневно с 00:00 до 04:00 патрулировать первый этаж закрытой школы." },
		{ "Статья 2 (Задачи)", "Проверять объекты осмотра и сообщать на планшете [Норма] или [Отклонение]." },
		{ "Статья 3 (Связь)", "Указания Компании поступают сообщениями на планшет,\nа сообщения Компании доставляются в обычном порядке." },
		{ "Статья 4 (Безопасность)", "Компания не несёт ответственности за травмы и психические изменения, полученные на службе." },
		{ "Статья 5 (Тайна)", "Работник не разглашает посторонним ничего из увиденного или услышанного на объекте." },
		{ "Статья 6 (Работник)", "Работник не вправе покидать пост в рабочее время." },
		{ "Статья 7 (Расторжение)", "Если Работник не может продолжать работу,\nКомпания расторгает договор и выплачивает компенсацию за отработанный срок." },
	},
	SignLabel = "Подпись работника",
	SignHint = "Подпишитесь мышью",
	Clear = "Стереть",
	ClockIn = "Заступить",
	Prompt = "[E] Прочитать договор",
}

Text.id = {
	Title = "Kontrak Penugasan",
	Articles = {
		{ "Pasal 1 (Tugas Jaga)", "Berpatroli di lantai satu sekolah yang ditutup setiap malam, pukul 00:00 hingga 04:00, selama 5 hari sebelum pembongkaran." },
		{ "Pasal 2 (Pekerjaan)", "Periksa objek inspeksi dan laporkan [Normal] atau [Tidak Normal] melalui tablet." },
		{ "Pasal 3 (Kontak)", "Instruksi Perusahaan disampaikan melalui pesan tablet,\ndan pesan dari Perusahaan dikirim secara normal." },
		{ "Pasal 4 (Keselamatan)", "Perusahaan tidak bertanggung jawab atas cedera maupun perubahan psikologis yang terjadi selama bertugas." },
		{ "Pasal 5 (Kerahasiaan)", "Pekerja tidak boleh membocorkan apa pun yang dilihat atau didengar di lokasi kepada pihak luar." },
		{ "Pasal 6 (Pekerja)", "Pekerja tidak boleh meninggalkan pos selama jam kerja." },
		{ "Pasal 7 (Pemutusan)", "Jika Pekerja tidak dapat melanjutkan tugas,\nPerusahaan akan memutus kontrak dan membayar kompensasi sesuai masa kerja." },
	},
	SignLabel = "Tanda Tangan Pekerja",
	SignHint = "Tanda tangan dengan mouse",
	Clear = "Hapus",
	ClockIn = "Absen Masuk",
	Prompt = "[E] Baca kontrak",
}

Text.th = {
	Title = "สัญญาจ้างงานประจำการ",
	Articles = {
		{ "ข้อ 1 (การปฏิบัติงาน)", "ตลอด 5 วันก่อนการรื้อถอน ให้เดินตรวจชั้น 1 ของโรงเรียนร้างทุกคืน ตั้งแต่ 00:00 ถึง 04:00" },
		{ "ข้อ 2 (หน้าที่)", "ตรวจสอบจุดตรวจ และรายงาน [ปกติ] หรือ [ผิดปกติ] ผ่านแท็บเล็ต" },
		{ "ข้อ 3 (การติดต่อ)", "คำสั่งของบริษัทจะส่งเป็นข้อความทางแท็บเล็ต\nและข้อความที่บริษัทส่งจะถูกส่งออกตามปกติ" },
		{ "ข้อ 4 (ความปลอดภัย)", "บริษัทไม่รับผิดชอบต่อการบาดเจ็บหรือการเปลี่ยนแปลงทางจิตใด ๆ ที่เกิดขึ้นระหว่างปฏิบัติงาน" },
		{ "ข้อ 5 (การรักษาความลับ)", "ผู้ปฏิบัติงานต้องไม่เปิดเผยสิ่งที่เห็นหรือได้ยินในพื้นที่ต่อบุคคลภายนอก" },
		{ "ข้อ 6 (ผู้ปฏิบัติงาน)", "ผู้ปฏิบัติงานห้ามออกจากจุดปฏิบัติงานระหว่างเวลาทำงาน" },
		{ "ข้อ 7 (การเลิกสัญญา)", "หากผู้ปฏิบัติงานไม่สามารถทำงานต่อได้\nบริษัทจะเลิกสัญญาและจ่ายค่าตอบแทนตามระยะเวลาที่ทำงาน" },
	},
	SignLabel = "ลายมือชื่อผู้ปฏิบัติงาน",
	SignHint = "เซ็นชื่อด้วยเมาส์",
	Clear = "ลบ",
	ClockIn = "เข้างาน",
	Prompt = "[E] อ่านสัญญา",
}

Text.vi = {
	Title = "Hợp Đồng Phái Cử",
	Articles = {
		{ "Điều 1 (Công việc)", "Trong 5 ngày trước khi phá dỡ, tuần tra tầng 1 của ngôi trường bỏ hoang mỗi đêm từ 00:00 đến 04:00." },
		{ "Điều 2 (Nhiệm vụ)", "Kiểm tra các đối tượng và báo cáo [Bình thường] hoặc [Bất thường] bằng máy tính bảng." },
		{ "Điều 3 (Liên lạc)", "Chỉ thị của Công ty được gửi qua tin nhắn trên máy tính bảng,\nvà tin nhắn từ Công ty được gửi đi bình thường." },
		{ "Điều 4 (An toàn)", "Công ty không chịu trách nhiệm về bất kỳ thương tích hay thay đổi tâm lý nào phát sinh trong khi làm việc." },
		{ "Điều 5 (Bảo mật)", "Người lao động không được tiết lộ bất cứ điều gì đã thấy hoặc nghe tại hiện trường cho bên ngoài." },
		{ "Điều 6 (Người lao động)", "Người lao động không được rời vị trí trong giờ làm việc." },
		{ "Điều 7 (Chấm dứt)", "Nếu người lao động không thể tiếp tục,\nCông ty sẽ chấm dứt hợp đồng và trả bồi thường theo thời gian đã làm việc." },
	},
	SignLabel = "Chữ ký người lao động",
	SignHint = "Ký tên bằng chuột",
	Clear = "Xóa",
	ClockIn = "Vào ca",
	Prompt = "[E] Đọc hợp đồng",
}

-- 웹 브라우저(윈도우 XP 시절 인터넷 창) 문구
local Web = {
	ko = {
		Browser = "웹 브라우저", Menu = "파일(F)   편집(E)   보기(V)   즐겨찾기(A)   도구(T)   도움말(H)",
		Address = "주소(D)", Go = "이동", Back = "뒤로", Done = "완료", Loading = "웹 페이지 여는 중...", Internet = "인터넷",
		PortalTitle = "신규 파견 근무자 안내",
		Notice = "[공지] 신규 근무자는 근무 시작 전 반드시 계약서를 확인하고 서명하십시오.",
		PortalBody = "본 페이지는 파견 근무자 전용입니다.\n근무 배치 전, 아래 링크에서 파견 근무 계약서를 확인하십시오.",
		ViewContract = "파견 근무 계약서 확인하기 >>", Visitors = "방문자", BestViewed = "이 사이트는 1024×768 해상도에 최적화되어 있습니다.",
	},
	en = {
		Browser = "Web Browser", Menu = "File   Edit   View   Favorites   Tools   Help",
		Address = "Address", Go = "Go", Back = "Back", Done = "Done", Loading = "Opening page...", Internet = "Internet",
		PortalTitle = "New Dispatch Worker Notice",
		Notice = "[NOTICE] New workers must read and sign the contract before starting duty.",
		PortalBody = "This page is for dispatch workers only.\nBefore your assignment, review the contract at the link below.",
		ViewContract = "View the assignment contract >>", Visitors = "Visitors", BestViewed = "Best viewed at 1024×768.",
	},
	ja = {
		Browser = "Web ブラウザ", Menu = "ファイル(F)   編集(E)   表示(V)   お気に入り(A)   ツール(T)   ヘルプ(H)",
		Address = "アドレス(D)", Go = "移動", Back = "戻る", Done = "ページが表示されました", Loading = "ページを開いています...", Internet = "インターネット",
		PortalTitle = "新規派遣勤務者のご案内",
		Notice = "[お知らせ] 新規勤務者は勤務開始前に必ず契約書を確認し、署名してください。",
		PortalBody = "本ページは派遣勤務者専用です。\n配置前に、下のリンクから派遣勤務契約書を確認してください。",
		ViewContract = "派遣勤務契約書を確認する >>", Visitors = "訪問者", BestViewed = "このサイトは1024×768で最適に表示されます。",
	},
	["zh-cn"] = {
		Browser = "网页浏览器", Menu = "文件(F)   编辑(E)   查看(V)   收藏(A)   工具(T)   帮助(H)",
		Address = "地址(D)", Go = "转到", Back = "后退", Done = "完毕", Loading = "正在打开网页...", Internet = "Internet",
		PortalTitle = "新派遣工作人员须知",
		Notice = "[公告] 新员工开始工作前必须阅读并签署合同。",
		PortalBody = "本页面仅供派遣工作人员使用。\n上岗前，请通过下方链接查看派遣工作合同。",
		ViewContract = "查看派遣工作合同 >>", Visitors = "访客", BestViewed = "本站最佳浏览分辨率为1024×768。",
	},
	["zh-tw"] = {
		Browser = "網頁瀏覽器", Menu = "檔案(F)   編輯(E)   檢視(V)   我的最愛(A)   工具(T)   說明(H)",
		Address = "網址(D)", Go = "移至", Back = "上一頁", Done = "完成", Loading = "正在開啟網頁...", Internet = "網際網路",
		PortalTitle = "新派遣工作人員須知",
		Notice = "[公告] 新進人員開始工作前必須閱讀並簽署合約。",
		PortalBody = "本頁面僅供派遣工作人員使用。\n上崗前，請透過下方連結查看派遣工作合約。",
		ViewContract = "查看派遣工作合約 >>", Visitors = "訪客", BestViewed = "本站最佳瀏覽解析度為1024×768。",
	},
	es = {
		Browser = "Navegador web", Menu = "Archivo   Edición   Ver   Favoritos   Herramientas   Ayuda",
		Address = "Dirección", Go = "Ir", Back = "Atrás", Done = "Listo", Loading = "Abriendo página...", Internet = "Internet",
		PortalTitle = "Aviso para nuevos trabajadores",
		Notice = "[AVISO] Los nuevos trabajadores deben leer y firmar el contrato antes de empezar.",
		PortalBody = "Esta página es solo para trabajadores asignados.\nAntes de su asignación, revise el contrato en el enlace de abajo.",
		ViewContract = "Ver el contrato >>", Visitors = "Visitantes", BestViewed = "Se visualiza mejor a 1024×768.",
	},
	pt = {
		Browser = "Navegador", Menu = "Arquivo   Editar   Exibir   Favoritos   Ferramentas   Ajuda",
		Address = "Endereço", Go = "Ir", Back = "Voltar", Done = "Concluído", Loading = "Abrindo página...", Internet = "Internet",
		PortalTitle = "Aviso aos novos trabalhadores",
		Notice = "[AVISO] Novos trabalhadores devem ler e assinar o contrato antes de começar.",
		PortalBody = "Esta página é exclusiva para trabalhadores designados.\nAntes da designação, consulte o contrato no link abaixo.",
		ViewContract = "Ver o contrato >>", Visitors = "Visitantes", BestViewed = "Melhor visualizado em 1024×768.",
	},
	fr = {
		Browser = "Navigateur Web", Menu = "Fichier   Edition   Affichage   Favoris   Outils   ?",
		Address = "Adresse", Go = "OK", Back = "Précédente", Done = "Terminé", Loading = "Ouverture de la page...", Internet = "Internet",
		PortalTitle = "Avis aux nouveaux employés détachés",
		Notice = "[AVIS] Les nouveaux employés doivent lire et signer le contrat avant de commencer.",
		PortalBody = "Cette page est réservée aux employés détachés.\nAvant votre affectation, consultez le contrat via le lien ci-dessous.",
		ViewContract = "Voir le contrat >>", Visitors = "Visiteurs", BestViewed = "Affichage optimal en 1024×768.",
	},
	de = {
		Browser = "Webbrowser", Menu = "Datei   Bearbeiten   Ansicht   Favoriten   Extras   ?",
		Address = "Adresse", Go = "Wechseln zu", Back = "Zurück", Done = "Fertig", Loading = "Seite wird geöffnet...", Internet = "Internet",
		PortalTitle = "Hinweis für neue Einsatzkräfte",
		Notice = "[HINWEIS] Neue Mitarbeiter müssen den Vertrag vor Dienstbeginn lesen und unterschreiben.",
		PortalBody = "Diese Seite ist nur für Einsatzkräfte bestimmt.\nBitte lesen Sie vor Ihrem Einsatz den Vertrag unter dem folgenden Link.",
		ViewContract = "Vertrag ansehen >>", Visitors = "Besucher", BestViewed = "Optimiert für 1024×768.",
	},
	ru = {
		Browser = "Веб-браузер", Menu = "Файл   Правка   Вид   Избранное   Сервис   Справка",
		Address = "Адрес", Go = "Переход", Back = "Назад", Done = "Готово", Loading = "Открытие страницы...", Internet = "Интернет",
		PortalTitle = "Памятка для нового работника",
		Notice = "[ОБЪЯВЛЕНИЕ] Новые работники обязаны прочитать и подписать договор до начала смены.",
		PortalBody = "Эта страница предназначена только для командированных работников.\nПеред началом работы ознакомьтесь с договором по ссылке ниже.",
		ViewContract = "Открыть договор >>", Visitors = "Посетители", BestViewed = "Оптимально для 1024×768.",
	},
	id = {
		Browser = "Peramban Web", Menu = "File   Edit   Tampilan   Favorit   Alat   Bantuan",
		Address = "Alamat", Go = "Buka", Back = "Kembali", Done = "Selesai", Loading = "Membuka halaman...", Internet = "Internet",
		PortalTitle = "Pemberitahuan Pekerja Baru",
		Notice = "[PENGUMUMAN] Pekerja baru wajib membaca dan menandatangani kontrak sebelum bertugas.",
		PortalBody = "Halaman ini khusus untuk pekerja penugasan.\nSebelum bertugas, periksa kontrak melalui tautan di bawah.",
		ViewContract = "Lihat kontrak >>", Visitors = "Pengunjung", BestViewed = "Paling baik dilihat pada 1024×768.",
	},
	th = {
		Browser = "เว็บเบราว์เซอร์", Menu = "แฟ้ม   แก้ไข   มุมมอง   รายการโปรด   เครื่องมือ   วิธีใช้",
		Address = "ที่อยู่", Go = "ไป", Back = "ย้อนกลับ", Done = "เสร็จสิ้น", Loading = "กำลังเปิดหน้าเว็บ...", Internet = "อินเทอร์เน็ต",
		PortalTitle = "ประกาศสำหรับผู้ปฏิบัติงานใหม่",
		Notice = "[ประกาศ] ผู้ปฏิบัติงานใหม่ต้องอ่านและลงนามในสัญญาก่อนเริ่มงาน",
		PortalBody = "หน้านี้สำหรับผู้ปฏิบัติงานประจำการเท่านั้น\nก่อนเริ่มงาน โปรดตรวจสอบสัญญาจากลิงก์ด้านล่าง",
		ViewContract = "ดูสัญญา >>", Visitors = "ผู้เข้าชม", BestViewed = "แสดงผลได้ดีที่สุดที่ 1024×768",
	},
	vi = {
		Browser = "Trình duyệt web", Menu = "Tệp   Sửa   Xem   Ưa thích   Công cụ   Trợ giúp",
		Address = "Địa chỉ", Go = "Đi", Back = "Quay lại", Done = "Xong", Loading = "Đang mở trang...", Internet = "Internet",
		PortalTitle = "Thông báo cho nhân viên mới",
		Notice = "[THÔNG BÁO] Nhân viên mới phải đọc và ký hợp đồng trước khi bắt đầu ca làm.",
		PortalBody = "Trang này chỉ dành cho nhân viên phái cử.\nTrước khi nhận việc, hãy xem hợp đồng tại liên kết bên dưới.",
		ViewContract = "Xem hợp đồng >>", Visitors = "Lượt truy cập", BestViewed = "Hiển thị tốt nhất ở 1024×768.",
	},
}

-- 출근 대기 팝업(WaitTitle 제목 · Waiting "출근 대기중" + ... (n/m) · WaitHint 안내 · Cancel 단추 · Moving 출발 로딩)
local Wait = {
	ko = { WaitTitle = "출근 대기", Waiting = "출근 대기중", WaitHint = "모든 근무자가 출근하면 경비실로 이동합니다.", Cancel = "취소", Moving = "근무지로 이동 중..." },
	en = { WaitTitle = "Clock In", Waiting = "Waiting to clock in", WaitHint = "Once every worker clocks in, you will be moved to the guard room.", Cancel = "Cancel", Moving = "Heading to your post..." },
	ja = { WaitTitle = "出勤待機", Waiting = "出勤待機中", WaitHint = "全員が出勤すると警備室へ移動します。", Cancel = "キャンセル", Moving = "勤務地へ移動中..." },
	["zh-cn"] = { WaitTitle = "上班等待", Waiting = "等待上班中", WaitHint = "所有人员上班后将移动到警卫室。", Cancel = "取消", Moving = "正在前往工作岗位..." },
	["zh-tw"] = { WaitTitle = "上班等待", Waiting = "等待上班中", WaitHint = "所有人員上班後將移動到警衛室。", Cancel = "取消", Moving = "正在前往工作崗位..." },
	es = { WaitTitle = "Fichar entrada", Waiting = "Esperando para fichar", WaitHint = "Cuando todos fichen, irán a la caseta de vigilancia.", Cancel = "Cancelar", Moving = "Yendo a su puesto..." },
	pt = { WaitTitle = "Bater ponto", Waiting = "Aguardando entrada", WaitHint = "Quando todos baterem o ponto, vocês irão para a sala da guarda.", Cancel = "Cancelar", Moving = "Indo para o posto..." },
	fr = { WaitTitle = "Pointage", Waiting = "En attente de pointage", WaitHint = "Quand tous les employés auront pointé, vous serez envoyés au poste de garde.", Cancel = "Annuler", Moving = "En route vers votre poste..." },
	de = { WaitTitle = "Einstempeln", Waiting = "Warte auf Einstempeln", WaitHint = "Sobald alle eingestempelt sind, geht es in den Wachraum.", Cancel = "Abbrechen", Moving = "Unterwegs zum Posten..." },
	ru = { WaitTitle = "Начало смены", Waiting = "Ожидание начала смены", WaitHint = "Когда все отметятся, вы перейдёте в комнату охраны.", Cancel = "Отмена", Moving = "Переход на пост..." },
	id = { WaitTitle = "Absen Masuk", Waiting = "Menunggu absen masuk", WaitHint = "Setelah semua pekerja absen, kalian akan dipindahkan ke pos jaga.", Cancel = "Batal", Moving = "Menuju pos jaga..." },
	th = { WaitTitle = "เข้างาน", Waiting = "กำลังรอเข้างาน", WaitHint = "เมื่อทุกคนเข้างานแล้ว จะย้ายไปที่ห้องรักษาความปลอดภัย", Cancel = "ยกเลิก", Moving = "กำลังไปยังจุดประจำการ..." },
	vi = { WaitTitle = "Vào ca", Waiting = "Đang chờ vào ca", WaitHint = "Khi mọi người đã vào ca, tất cả sẽ được đưa đến phòng bảo vệ.", Cancel = "Hủy", Moving = "Đang đến vị trí làm việc..." },
}

for _, extra in ipairs({ Web, Wait }) do
	for lang, strings in pairs(extra) do
		local t = Text[lang]
		if t then
			for k, v in pairs(strings) do
				t[k] = v
			end
		end
	end
end

Text.Fallback = "en"

-- "en-us" → en, "zh-cn" → zh-cn, "zh-hk" → zh-tw, "pt-br" → pt ...
function Text.Resolve(localeId)
	local id = string.lower(tostring(localeId or ""))
	if id == "zh-hk" or id == "zh-mo" or id == "zh-hant" or id == "zh-tw" then
		id = "zh-tw"
	elseif string.sub(id, 1, 2) == "zh" then
		id = "zh-cn"
	end
	if Text[id] and type(Text[id]) == "table" then
		return Text[id], id
	end
	local lang = string.sub(id, 1, 2)
	if lang ~= "zh" and Text[lang] and type(Text[lang]) == "table" then
		return Text[lang], lang
	end
	return Text[Text.Fallback], Text.Fallback
end

return Text
