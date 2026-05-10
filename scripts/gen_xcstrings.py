#!/usr/bin/env python3
"""Generate Localizable.xcstrings for 和カメラ (16 languages)."""
import json
from pathlib import Path

# All UI strings. Source language is Japanese. Each entry maps the source key
# to translations for all supported languages.
# Languages: en, zh-Hans, zh-Hant, ko, es, fr, de, pt-BR, ru, ar, hi, id, it, vi, th
LANGS = ["en","zh-Hans","zh-Hant","ko","es","fr","de","pt-BR","ru","ar","hi","id","it","vi","th"]

# key (source ja) -> [en, zh-Hans, zh-Hant, ko, es, fr, de, pt-BR, ru, ar, hi, id, it, vi, th]
T = {
    # Brand / generic
    "和カメラ": ["WaCamera","和相机","和相機","와카메라","WaCamera","WaCamera","WaCamera","WaCamera","WaCamera","واكاميرا","वा कैमरा","WaCamera","WaCamera","WaCamera","WaCamera"],
    "和カメラ Pro": ["WaCamera Pro","和相机 Pro","和相機 Pro","와카메라 Pro","WaCamera Pro","WaCamera Pro","WaCamera Pro","WaCamera Pro","WaCamera Pro","واكاميرا Pro","वा कैमरा Pro","WaCamera Pro","WaCamera Pro","WaCamera Pro","WaCamera Pro"],
    "保存": ["Save","保存","儲存","저장","Guardar","Enregistrer","Speichern","Salvar","Сохранить","حفظ","सहेजें","Simpan","Salva","Lưu","บันทึก"],
    "閉じる": ["Close","关闭","關閉","닫기","Cerrar","Fermer","Schließen","Fechar","Закрыть","إغلاق","बंद करें","Tutup","Chiudi","Đóng","ปิด"],
    "削除": ["Delete","删除","刪除","삭제","Eliminar","Supprimer","Löschen","Excluir","Удалить","حذف","हटाएं","Hapus","Elimina","Xóa","ลบ"],
    "キャンセル": ["Cancel","取消","取消","취소","Cancelar","Annuler","Abbrechen","Cancelar","Отмена","إلغاء","रद्द करें","Batal","Annulla","Hủy","ยกเลิก"],
    "次へ": ["Next","下一步","下一步","다음","Siguiente","Suivant","Weiter","Próximo","Далее","التالي","अगला","Lanjut","Avanti","Tiếp","ถัดไป"],
    "戻る": ["Back","返回","返回","뒤로","Atrás","Retour","Zurück","Voltar","Назад","رجوع","वापस","Kembali","Indietro","Quay lại","ย้อนกลับ"],
    "はじめる": ["Get Started","开始使用","開始使用","시작하기","Empezar","Commencer","Loslegen","Começar","Начать","ابدأ","शुरू करें","Mulai","Inizia","Bắt đầu","เริ่มต้น"],
    "復元": ["Restore","恢复","恢復","복원","Restaurar","Restaurer","Wiederherstellen","Restaurar","Восстановить","استعادة","पुनर्स्थापित","Pulihkan","Ripristina","Khôi phục","กู้คืน"],
    "編集": ["Edit","编辑","編輯","편집","Editar","Modifier","Bearbeiten","Editar","Изменить","تعديل","संपादित करें","Edit","Modifica","Sửa","แก้ไข"],
    "共有": ["Share","分享","分享","공유","Compartir","Partager","Teilen","Compartilhar","Поделиться","مشاركة","साझा करें","Bagikan","Condividi","Chia sẻ","แชร์"],
    "設定": ["Settings","设置","設定","설정","Ajustes","Réglages","Einstellungen","Ajustes","Настройки","الإعدادات","सेटिंग्स","Pengaturan","Impostazioni","Cài đặt","ตั้งค่า"],

    # Camera permission gate
    "カメラへのアクセス": ["Camera Access","访问相机","存取相機","카메라 접근","Acceso a la cámara","Accès à la caméra","Kamerazugriff","Acesso à câmera","Доступ к камере","الوصول إلى الكاميرا","कैमरा एक्सेस","Akses Kamera","Accesso fotocamera","Quyền truy cập camera","การเข้าถึงกล้อง"],
    "和カメラで写真を撮影するために、\nカメラへのアクセスを許可してください。": [
        "To take photos in WaCamera,\nplease allow camera access.",
        "为了在和相机中拍摄照片，\n请允许访问相机。",
        "為了在和相機中拍攝照片，\n請允許存取相機。",
        "와카메라에서 사진을 촬영하려면\n카메라 접근을 허용해 주세요.",
        "Para tomar fotos en WaCamera,\npermite el acceso a la cámara.",
        "Pour prendre des photos dans WaCamera,\nveuillez autoriser l'accès à la caméra.",
        "Um in WaCamera Fotos zu machen,\nerlaube bitte den Kamerazugriff.",
        "Para tirar fotos no WaCamera,\npermita o acesso à câmera.",
        "Чтобы делать снимки в WaCamera,\nразрешите доступ к камере.",
        "لالتقاط الصور في واكاميرا،\nيرجى السماح بالوصول إلى الكاميرا.",
        "वा कैमरा में फ़ोटो लेने के लिए,\nकृपया कैमरा एक्सेस की अनुमति दें।",
        "Untuk memotret di WaCamera,\nizinkan akses kamera.",
        "Per scattare foto in WaCamera,\nconsenti l'accesso alla fotocamera.",
        "Để chụp ảnh trong WaCamera,\nvui lòng cho phép truy cập camera.",
        "หากต้องการถ่ายภาพใน WaCamera\nโปรดอนุญาตการเข้าถึงกล้อง"
    ],
    "設定を開く": ["Open Settings","打开设置","開啟設定","설정 열기","Abrir ajustes","Ouvrir les Réglages","Einstellungen öffnen","Abrir Ajustes","Открыть настройки","فتح الإعدادات","सेटिंग्स खोलें","Buka Pengaturan","Apri Impostazioni","Mở Cài đặt","เปิดการตั้งค่า"],
    "カメラを使う": ["Use Camera","使用相机","使用相機","카메라 사용","Usar cámara","Utiliser la caméra","Kamera verwenden","Usar câmera","Использовать камеру","استخدام الكاميرا","कैमरा उपयोग करें","Gunakan Kamera","Usa fotocamera","Dùng camera","ใช้กล้อง"],

    # Edit tabs
    "プリセット": ["Preset","预设","預設","프리셋","Preset","Préréglage","Voreinstellung","Predefinição","Пресет","الإعداد المسبق","प्रीसेट","Preset","Preset","Cài đặt sẵn","พรีเซ็ต"],
    "光": ["Light","光线","光線","빛","Luz","Lumière","Licht","Luz","Свет","الإضاءة","प्रकाश","Cahaya","Luce","Ánh sáng","แสง"],
    "色": ["Color","色彩","色彩","색상","Color","Couleur","Farbe","Cor","Цвет","اللون","रंग","Warna","Colore","Màu","สี"],
    "質感": ["Texture","质感","質感","질감","Textura","Texture","Textur","Textura","Текстура","الملمس","बनावट","Tekstur","Texture","Kết cấu","พื้นผิว"],
    "粒子": ["Grain","颗粒","顆粒","그레인","Grano","Grain","Korn","Grão","Зерно","الحبيبات","ग्रेन","Butiran","Grana","Hạt","เกรน"],
    "ぼかし": ["Blur","模糊","模糊","블러","Desenfoque","Flou","Unschärfe","Desfoque","Размытие","ضبابية","धुंधलापन","Blur","Sfocatura","Mờ","เบลอ"],
    "日付": ["Date","日期","日期","날짜","Fecha","Date","Datum","Data","Дата","التاريخ","दिनांक","Tanggal","Data","Ngày","วันที่"],
    "額": ["Frame","边框","邊框","프레임","Marco","Cadre","Rahmen","Moldura","Рамка","الإطار","फ्रेम","Bingkai","Cornice","Khung","กรอบ"],
    "比率": ["Ratio","比例","比例","비율","Relación","Ratio","Verhältnis","Proporção","Соотношение","النسبة","अनुपात","Rasio","Rapporto","Tỷ lệ","อัตราส่วน"],

    # Sliders
    "露出": ["Exposure","曝光","曝光","노출","Exposición","Exposition","Belichtung","Exposição","Экспозиция","التعريض","एक्सपोज़र","Eksposur","Esposizione","Phơi sáng","แสง"],
    "明度": ["Brightness","亮度","亮度","밝기","Brillo","Luminosité","Helligkeit","Brilho","Яркость","السطوع","चमक","Kecerahan","Luminosità","Độ sáng","ความสว่าง"],
    "コントラスト": ["Contrast","对比度","對比","대비","Contraste","Contraste","Kontrast","Contraste","Контраст","التباين","कंट्रास्ट","Kontras","Contrasto","Tương phản","ความเปรียบต่าง"],
    "ハイライト": ["Highlights","高光","高光","하이라이트","Luces","Hautes lumières","Lichter","Realces","Светá","الإضاءات","हाइलाइट","Sorotan","Luci","Vùng sáng","ไฮไลต์"],
    "シャドウ": ["Shadows","阴影","陰影","그림자","Sombras","Ombres","Schatten","Sombras","Тени","الظلال","छाया","Bayangan","Ombre","Vùng tối","เงา"],
    "彩度": ["Saturation","饱和度","飽和度","채도","Saturación","Saturation","Sättigung","Saturação","Насыщенность","التشبع","संतृप्ति","Saturasi","Saturazione","Độ bão hòa","ความอิ่มสี"],
    "自然な彩度": ["Vibrance","自然饱和","自然飽和","생동감","Vibración","Vibrance","Dynamik","Vibração","Сочность","الحيوية","वाइब्रेंस","Vibrans","Vivacità","Độ rực","ความสดใส"],
    "色温度": ["Warmth","色温","色溫","색온도","Temperatura","Température","Wärme","Temperatura","Тепло","الدفء","गर्माहट","Suhu Warna","Calore","Nhiệt độ màu","อุณหภูมิสี"],
    "色合い": ["Tint","色调","色調","틴트","Tono","Teinte","Farbton","Matiz","Оттенок","الصبغة","रंगत","Rona","Tinta","Sắc","สี"],
    "テクスチャ": ["Texture","纹理","紋理","텍스처","Textura","Texture","Textur","Textura","Текстура","الملمس","टेक्सचर","Tekstur","Texture","Kết cấu","พื้นผิว"],
    "明瞭度": ["Clarity","清晰度","清晰度","선명도","Claridad","Clarté","Klarheit","Claridade","Чёткость","الوضوح","स्पष्टता","Kejernihan","Nitidezza","Độ rõ","ความคมชัด"],
    "フェード": ["Fade","褪色","褪色","페이드","Desvanecer","Atténuation","Verblassen","Esmaecer","Выцветание","تلاشي","फेड","Pudar","Sbiadito","Mờ","ซีดจาง"],
    "周辺減光": ["Vignette","暗角","暗角","비네팅","Viñeta","Vignette","Vignette","Vinheta","Виньетка","تظليل الحواف","विग्नेट","Vignet","Vignettatura","Tối góc","ขอบดำ"],
    "粒子量": ["Grain Amount","颗粒强度","顆粒強度","그레인 양","Cantidad","Quantité","Stärke","Quantidade","Зерно","الكمية","ग्रेन मात्रा","Jumlah","Quantità","Mức hạt","ปริมาณเกรน"],
    "粒子サイズ": ["Grain Size","颗粒大小","顆粒大小","그레인 크기","Tamaño","Taille","Größe","Tamanho","Размер","الحجم","ग्रेन आकार","Ukuran","Dimensione","Kích thước hạt","ขนาดเกรน"],
    "モノクロ粒子": ["Monochrome Grain","单色颗粒","單色顆粒","흑백 그레인","Grano monocromo","Grain monochrome","Mono-Korn","Grão monocromático","Моно зерно","حبيبات أحادية","श्वेत-श्याम ग्रेन","Butiran Mono","Grana monocromatica","Hạt đơn sắc","เกรนขาวดำ"],
    "グロー": ["Glow","柔光","柔光","글로우","Brillo","Lueur","Glühen","Brilho","Свечение","التوهج","ग्लो","Pendar","Bagliore","Phát sáng","เรืองแสง"],

    # Section labels
    "日付スタンプ": ["Date Stamp","日期戳","日期戳","날짜 스탬프","Sello de fecha","Tampon de date","Datumsstempel","Carimbo de data","Дата","ختم التاريخ","दिनांक मुहर","Cap Tanggal","Timbro data","Đóng dấu ngày","ตราวันที่"],
    "位置": ["Position","位置","位置","위치","Posición","Position","Position","Posição","Положение","الموضع","स्थिति","Posisi","Posizione","Vị trí","ตำแหน่ง"],
    "フレーム": ["Frame","边框","邊框","프레임","Marco","Cadre","Rahmen","Moldura","Рамка","الإطار","फ्रेम","Bingkai","Cornice","Khung","กรอบ"],

    # Date stamp positions
    "右下": ["Bottom Right","右下","右下","오른쪽 아래","Inf. derecha","Bas droite","Unten rechts","Inf. direita","Внизу справа","أسفل يمين","नीचे दाएं","Kanan Bawah","In basso a dx","Dưới phải","ขวาล่าง"],
    "左下": ["Bottom Left","左下","左下","왼쪽 아래","Inf. izquierda","Bas gauche","Unten links","Inf. esquerda","Внизу слева","أسفل يسار","नीचे बाएं","Kiri Bawah","In basso a sx","Dưới trái","ซ้ายล่าง"],
    "右上": ["Top Right","右上","右上","오른쪽 위","Sup. derecha","Haut droite","Oben rechts","Sup. direita","Вверху справа","أعلى يمين","ऊपर दाएं","Kanan Atas","In alto a dx","Trên phải","ขวาบน"],
    "左上": ["Top Left","左上","左上","왼쪽 위","Sup. izquierda","Haut gauche","Oben links","Sup. esquerda","Вверху слева","أعلى يسار","ऊपर बाएं","Kiri Atas","In alto a sx","Trên trái","ซ้ายบน"],

    # Date stamp styles
    "なし": ["None","无","無","없음","Ninguno","Aucun","Keine","Nenhum","Нет","لا شيء","कोई नहीं","Tidak ada","Nessuno","Không","ไม่มี"],
    "フィルム'98": ["Film '98","胶片'98","膠片'98","필름'98","Film '98","Film '98","Film '98","Filme '98","Плёнка '98","فيلم '98","फ़िल्म '98","Film '98","Film '98","Phim '98","ฟิล์ม '98"],
    "コンパクト": ["Compact","简约","簡約","컴팩트","Compacto","Compact","Kompakt","Compacto","Компакт","مدمج","कॉम्पैक्ट","Ringkas","Compatto","Gọn","กะทัดรัด"],
    "VHS": ["VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS","VHS"],
    "和暦": ["Wareki","和历","和曆","와레키","Wareki","Ère japonaise","Japan. Ära","Wareki","Японский","التقويم الياباني","वारेकी","Wareki","Era jap.","Lịch Nhật","ปีญี่ปุ่น"],

    # Frame styles
    "白": ["White","白色","白色","화이트","Blanco","Blanc","Weiß","Branco","Белая","أبيض","सफेद","Putih","Bianco","Trắng","ขาว"],
    "ポラロイド": ["Polaroid","拍立得","拍立得","폴라로이드","Polaroid","Polaroid","Polaroid","Polaroid","Полароид","بولارويد","पोलरॉइड","Polaroid","Polaroid","Polaroid","โพลารอยด์"],
    "フィルム": ["Film","胶片","膠片","필름","Película","Pellicule","Film","Filme","Плёнка","فيلم","फ़िल्म","Film","Pellicola","Phim","ฟิล์ม"],
    "黒フィルム": ["Black Film","黑色胶片","黑色膠片","블랙 필름","Película negra","Film noir","Schwarz Film","Filme preto","Чёрная плёнка","فيلم أسود","ब्लैक फ़िल्म","Film Hitam","Pellicola nera","Phim đen","ฟิล์มดำ"],
    "和絵葉書": ["Wa Postcard","和风明信片","和風明信片","와풍 엽서","Postal japonesa","Carte postale jap.","Wa-Postkarte","Cartão japonês","Японская открытка","بطاقة بريدية","वा पोस्टकार्ड","Kartu Pos Wa","Cartolina giap.","Bưu thiếp Wa","โปสการ์ดวา"],
    "ミニマル和": ["Minimal Wa","极简和","極簡和","미니멀 와","Minimal Wa","Minimal Wa","Minimal Wa","Mínimo Wa","Минимализм Wa","الحد الأدنى وا","मिनिमल वा","Minimal Wa","Minimal Wa","Tối giản Wa","มินิมอลวา"],

    # Album
    "アルバム": ["Album","相册","相簿","앨범","Álbum","Album","Album","Álbum","Альбом","الألبوم","एल्बम","Album","Album","Album","อัลบั้ม"],
    "まだ写真がありません": ["No photos yet","还没有照片","還沒有照片","아직 사진이 없습니다","Aún no hay fotos","Aucune photo","Noch keine Fotos","Nenhuma foto ainda","Пока нет фото","لا توجد صور بعد","अभी कोई फ़ोटो नहीं","Belum ada foto","Nessuna foto","Chưa có ảnh","ยังไม่มีรูปภาพ"],
    "シャッターを切って\n最初の一枚を撮影しましょう": [
        "Tap the shutter to\ncapture your first shot",
        "按下快门\n拍摄你的第一张照片",
        "按下快門\n拍攝你的第一張照片",
        "셔터를 눌러\n첫 사진을 촬영해 보세요",
        "Toca el obturador para\ntomar tu primera foto",
        "Appuyez sur le déclencheur\npour votre première photo",
        "Tippe auf den Auslöser\nfür dein erstes Foto",
        "Toque no obturador para\nsua primeira foto",
        "Нажмите спуск для\nпервого снимка",
        "اضغط على الزر لالتقاط\nصورتك الأولى",
        "अपनी पहली फ़ोटो लेने के\nलिए शटर दबाएं",
        "Tekan rana untuk\nfoto pertamamu",
        "Tocca lo scatto per\nla tua prima foto",
        "Nhấn nút chụp\ncho ảnh đầu tiên",
        "แตะชัตเตอร์เพื่อ\nถ่ายภาพแรกของคุณ"
    ],
    "今日": ["Today","今天","今天","오늘","Hoy","Aujourd'hui","Heute","Hoje","Сегодня","اليوم","आज","Hari ini","Oggi","Hôm nay","วันนี้"],
    "昨日": ["Yesterday","昨天","昨天","어제","Ayer","Hier","Gestern","Ontem","Вчера","الأمس","कल","Kemarin","Ieri","Hôm qua","เมื่อวาน"],

    # Photo detail
    "削除しますか？": ["Delete?","删除？","刪除？","삭제할까요?","¿Eliminar?","Supprimer ?","Löschen?","Excluir?","Удалить?","حذف؟","हटाएं?","Hapus?","Eliminare?","Xóa?","ลบ?"],
    "この写真は完全に削除されます。": [
        "This photo will be permanently deleted.",
        "这张照片将被永久删除。",
        "這張照片將被永久刪除。",
        "이 사진은 완전히 삭제됩니다.",
        "Esta foto se eliminará permanentemente.",
        "Cette photo sera supprimée définitivement.",
        "Dieses Foto wird endgültig gelöscht.",
        "Esta foto será excluída permanentemente.",
        "Это фото будет удалено навсегда.",
        "سيتم حذف هذه الصورة نهائيًا.",
        "यह फ़ोटो स्थायी रूप से हटा दी जाएगी।",
        "Foto ini akan dihapus permanen.",
        "La foto sarà eliminata definitivamente.",
        "Ảnh này sẽ bị xóa vĩnh viễn.",
        "ภาพนี้จะถูกลบอย่างถาวร"
    ],
    "保存しました": ["Saved","已保存","已儲存","저장됨","Guardado","Enregistré","Gespeichert","Salvo","Сохранено","تم الحفظ","सहेजा गया","Tersimpan","Salvato","Đã lưu","บันทึกแล้ว"],
    "写真ライブラリへのアクセスが必要です": [
        "Photo library access required",
        "需要访问照片图库",
        "需要存取相片圖庫",
        "사진 라이브러리 접근이 필요합니다",
        "Se requiere acceso a la fototeca",
        "Accès à la photothèque requis",
        "Zugriff auf Fotos erforderlich",
        "Acesso ao álbum necessário",
        "Требуется доступ к фото",
        "يلزم الوصول إلى مكتبة الصور",
        "फ़ोटो लाइब्रेरी एक्सेस आवश्यक है",
        "Akses galeri foto diperlukan",
        "Accesso a Foto richiesto",
        "Cần quyền truy cập thư viện ảnh",
        "ต้องการสิทธิ์เข้าถึงคลังภาพ"
    ],
    "上書き保存": ["Overwrite","覆盖保存","覆蓋儲存","덮어쓰기","Sobrescribir","Écraser","Überschreiben","Sobrescrever","Перезаписать","استبدال","अधिलेखित","Timpa","Sovrascrivi","Ghi đè","เขียนทับ"],
    "別名で保存": ["Save as Copy","另存为副本","另存為副本","사본으로 저장","Guardar copia","Enregistrer copie","Als Kopie speichern","Salvar como cópia","Сохранить копию","حفظ كنسخة","कॉपी सहेजें","Simpan salinan","Salva copia","Lưu bản sao","บันทึกสำเนา"],

    # SNS share buttons
    "Instagram ストーリーズ": ["Instagram Stories","Instagram 快拍","Instagram 限動","인스타그램 스토리","Instagram Stories","Instagram Stories","Instagram Stories","Instagram Stories","Instagram Stories","قصص إنستغرام","इंस्टाग्राम स्टोरीज़","Instagram Stories","Instagram Stories","Instagram Stories","Instagram Stories"],
    "X (Twitter)": ["X (Twitter)","X (推特)","X (推特)","X (트위터)","X (Twitter)","X (Twitter)","X (Twitter)","X (Twitter)","X (Twitter)","X (تويتر)","X (ट्विटर)","X (Twitter)","X (Twitter)","X (Twitter)","X (Twitter)"],
    "LINE": ["LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE","LINE"],
    "その他": ["More","更多","更多","더 보기","Más","Plus","Mehr","Mais","Ещё","المزيد","अधिक","Lainnya","Altro","Khác","อื่น ๆ"],
    "アプリがインストールされていません": [
        "App is not installed",
        "应用未安装",
        "應用未安裝",
        "앱이 설치되어 있지 않습니다",
        "La app no está instalada",
        "L'app n'est pas installée",
        "App ist nicht installiert",
        "App não instalado",
        "Приложение не установлено",
        "التطبيق غير مثبت",
        "ऐप इंस्टॉल नहीं है",
        "Aplikasi belum terpasang",
        "App non installata",
        "Ứng dụng chưa cài",
        "ยังไม่ได้ติดตั้งแอป"
    ],
    "画像をクリップボードにコピーしました。LINEを開いて貼り付けてください。": [
        "Image copied to clipboard. Open LINE and paste.",
        "图片已复制到剪贴板。打开 LINE 粘贴即可。",
        "圖片已複製到剪貼簿。開啟 LINE 貼上即可。",
        "이미지가 클립보드에 복사되었습니다. LINE을 열고 붙여 넣으세요.",
        "Imagen copiada. Abre LINE y pega.",
        "Image copiée. Ouvrez LINE et collez.",
        "Bild kopiert. Öffne LINE und füge ein.",
        "Imagem copiada. Abra LINE e cole.",
        "Изображение скопировано. Откройте LINE и вставьте.",
        "تم نسخ الصورة. افتح LINE والصقها.",
        "छवि कॉपी की गई। LINE खोलें और पेस्ट करें।",
        "Gambar disalin. Buka LINE dan tempel.",
        "Immagine copiata. Apri LINE e incolla.",
        "Đã sao chép ảnh. Mở LINE và dán.",
        "คัดลอกภาพแล้ว เปิด LINE และวาง"
    ],

    # Settings
    "言語": ["Language","语言","語言","언어","Idioma","Langue","Sprache","Idioma","Язык","اللغة","भाषा","Bahasa","Lingua","Ngôn ngữ","ภาษา"],
    "system_language": ["System Default","跟随系统","跟隨系統","시스템 기본값","Predeterminado","Système","System","Sistema","Системный","افتراضي النظام","सिस्टम","Sistem","Sistema","Hệ thống","ค่าเริ่มต้นระบบ"],
    "Pro 利用中": ["Pro active","Pro 已激活","Pro 已啟用","Pro 사용 중","Pro activo","Pro actif","Pro aktiv","Pro ativo","Pro активен","Pro نشط","Pro सक्रिय","Pro aktif","Pro attivo","Pro đang dùng","Pro ใช้งานอยู่"],
    "Pro にアップグレード": ["Upgrade to Pro","升级到 Pro","升級到 Pro","Pro로 업그레이드","Actualizar a Pro","Passer à Pro","Auf Pro upgraden","Atualizar para Pro","Перейти на Pro","الترقية إلى Pro","Pro में अपग्रेड","Tingkatkan ke Pro","Passa a Pro","Nâng cấp Pro","อัปเกรดเป็น Pro"],
    "購入を復元": ["Restore Purchases","恢复购买","恢復購買","구매 복원","Restaurar compras","Restaurer les achats","Käufe wiederherstellen","Restaurar compras","Восстановить покупки","استعادة المشتريات","खरीदारी पुनर्स्थापित","Pulihkan pembelian","Ripristina acquisti","Khôi phục mua hàng","กู้คืนการซื้อ"],
    "情報": ["About","信息","資訊","정보","Información","À propos","Über","Sobre","Информация","المعلومات","जानकारी","Info","Informazioni","Thông tin","ข้อมูล"],
    "App をレビューする": ["Rate the App","评价应用","評論應用","앱 평가하기","Calificar la app","Noter l'app","App bewerten","Avaliar o app","Оценить приложение","قيّم التطبيق","ऐप को रेट करें","Beri rating app","Valuta l'app","Đánh giá app","ให้คะแนนแอป"],
    "利用規約": ["Terms of Use","使用条款","使用條款","이용 약관","Términos de uso","Conditions","Nutzungsbedingungen","Termos de uso","Условия","شروط الاستخدام","उपयोग की शर्तें","Syarat penggunaan","Termini","Điều khoản","ข้อกำหนด"],
    "プライバシーポリシー": ["Privacy Policy","隐私政策","隱私政策","개인정보 처리방침","Política de privacidad","Confidentialité","Datenschutz","Privacidade","Конфиденциальность","سياسة الخصوصية","गोपनीयता नीति","Kebijakan privasi","Privacy","Bảo mật","ความเป็นส่วนตัว"],
    "和カメラについて": ["About WaCamera","关于和相机","關於和相機","와카메라 정보","Sobre WaCamera","À propos de WaCamera","Über WaCamera","Sobre o WaCamera","О WaCamera","حول واكاميرا","वा कैमरा के बारे में","Tentang WaCamera","Info su WaCamera","Giới thiệu WaCamera","เกี่ยวกับ WaCamera"],
    "バージョン": ["Version","版本","版本","버전","Versión","Version","Version","Versão","Версия","الإصدار","संस्करण","Versi","Versione","Phiên bản","เวอร์ชัน"],
    "言語を変更しました": ["Language Changed","语言已更改","語言已變更","언어가 변경되었습니다","Idioma cambiado","Langue modifiée","Sprache geändert","Idioma alterado","Язык изменён","تم تغيير اللغة","भाषा बदली गई","Bahasa diubah","Lingua cambiata","Đã đổi ngôn ngữ","เปลี่ยนภาษาแล้ว"],
    "完全に切り替えるためにアプリを再起動してください。": [
        "Please relaunch the app to apply.",
        "请重启应用以完全应用更改。",
        "請重新啟動應用以完全套用變更。",
        "완전히 적용하려면 앱을 다시 시작하세요.",
        "Reinicia la app para aplicar.",
        "Redémarrez l'app pour appliquer.",
        "Bitte App neu starten.",
        "Reinicie o app para aplicar.",
        "Перезапустите приложение.",
        "أعد تشغيل التطبيق للتطبيق الكامل.",
        "बदलाव लागू करने के लिए ऐप पुनः आरंभ करें।",
        "Mulai ulang aplikasi untuk menerapkan.",
        "Riavvia l'app per applicare.",
        "Khởi động lại để áp dụng.",
        "รีสตาร์ทแอปเพื่อใช้งาน"
    ],

    # Pro paywall
    "すべてのプリセットと\n上質な書き出しを、あなたへ。": [
        "All presets and premium\nexports, made for you.",
        "全部预设与\n高品质导出，献给你。",
        "全部預設與\n高品質匯出，為你而生。",
        "모든 프리셋과 프리미엄\n저장을 당신에게.",
        "Todos los presets\ny exportación premium.",
        "Tous les préréglages\net export premium.",
        "Alle Voreinstellungen\nund Premium-Export.",
        "Todos os presets\ne exportação premium.",
        "Все пресеты и премиум-\nэкспорт для вас.",
        "كل الإعدادات والتصدير\nالمميز من أجلك.",
        "सभी प्रीसेट और\nप्रीमियम एक्सपोर्ट आपके लिए।",
        "Semua preset dan\nekspor premium untuk Anda.",
        "Tutti i preset ed\nesportazione premium.",
        "Mọi preset và xuất\nfile cao cấp dành cho bạn.",
        "พรีเซ็ตทั้งหมดและ\nการส่งออกระดับพรีเมียม"
    ],
    "全プリセット解放（10種以上）": ["Unlock all presets (10+)","解锁全部预设（10+）","解鎖全部預設（10+）","모든 프리셋 해제 (10+)","Todos los presets (10+)","Tous les préréglages (10+)","Alle Voreinstellungen (10+)","Todos os presets (10+)","Все пресеты (10+)","افتح كل الإعدادات (10+)","सभी प्रीसेट खोलें (10+)","Buka semua preset (10+)","Tutti i preset (10+)","Mở khóa preset (10+)","ปลดล็อกพรีเซ็ตทั้งหมด (10+)"],
    "高画質書き出し / 透かし無し": ["High-quality export / no watermark","高画质导出 / 无水印","高畫質匯出 / 無浮水印","고화질 / 워터마크 없음","Exportación HD / sin marca","Export HD / sans filigrane","HD Export / kein Wasserzeichen","Export HD / sem marca","HD-экспорт / без водяного знака","تصدير عالي الدقة / بدون علامة","HD एक्सपोर्ट / बिना वॉटरमार्क","Ekspor HD / tanpa watermark","Export HD / no filigrana","Xuất HD / không watermark","ส่งออก HD / ไม่มีลายน้ำ"],
    "新作プリセットの優先提供": ["Early access to new presets","新预设优先提供","新預設優先提供","신규 프리셋 우선 제공","Acceso anticipado a presets","Accès anticipé aux préréglages","Frühzugriff auf neue Voreinstellungen","Acesso antecipado a presets","Ранний доступ к пресетам","الوصول المبكر للإعدادات","नए प्रीसेट तक जल्दी पहुँच","Akses awal preset baru","Accesso anticipato ai preset","Truy cập sớm preset mới","เข้าถึงพรีเซ็ตใหม่ก่อนใคร"],
    "広告なし": ["No ads","无广告","無廣告","광고 없음","Sin anuncios","Sans publicité","Keine Werbung","Sem anúncios","Без рекламы","بدون إعلانات","कोई विज्ञापन नहीं","Tanpa iklan","Niente pubblicità","Không quảng cáo","ไม่มีโฆษณา"],
    "Pro を始める": ["Start Pro","开通 Pro","開通 Pro","Pro 시작하기","Empezar Pro","Démarrer Pro","Pro starten","Iniciar Pro","Начать Pro","ابدأ Pro","Pro शुरू करें","Mulai Pro","Inizia Pro","Bắt đầu Pro","เริ่ม Pro"],
    "• 自動更新は次回更新日の24時間前までキャンセルできます。": [
        "• Auto-renewal can be cancelled up to 24 hours before renewal.",
        "• 自动续订可在下次续订前 24 小时取消。",
        "• 自動續訂可在下次續訂前 24 小時取消。",
        "• 자동 갱신은 갱신 24시간 전까지 취소할 수 있습니다.",
        "• La renovación se puede cancelar 24 h antes.",
        "• Le renouvellement se résilie jusqu'à 24 h avant.",
        "• Verlängerung bis 24 h vorher kündbar.",
        "• Renovação cancelável até 24 h antes.",
        "• Подписку можно отменить за 24 часа.",
        "• يمكن إلغاء التجديد قبل 24 ساعة.",
        "• ऑटो-नवीनीकरण 24 घंटे पहले रद्द किया जा सकता है।",
        "• Pembaruan otomatis dapat dibatalkan 24 jam sebelumnya.",
        "• Rinnovo annullabile fino a 24 ore prima.",
        "• Có thể hủy gia hạn trước 24 giờ.",
        "• สามารถยกเลิกการต่ออายุได้ 24 ชม. ก่อนหน้า"
    ],
    "• 利用規約 / プライバシーポリシーは設定からご確認ください。": [
        "• Terms / Privacy can be reviewed in Settings.",
        "• 使用条款 / 隐私政策可在设置中查看。",
        "• 使用條款 / 隱私政策可在設定中查看。",
        "• 이용 약관 / 개인정보 처리방침은 설정에서 확인하세요.",
        "• Términos / Privacidad en Ajustes.",
        "• Conditions / Confidentialité dans Réglages.",
        "• AGB / Datenschutz in Einstellungen.",
        "• Termos / Privacidade em Ajustes.",
        "• Условия / Конфиденциальность в настройках.",
        "• الشروط / الخصوصية في الإعدادات.",
        "• शर्तें / गोपनीयता सेटिंग्स में देखें।",
        "• Syarat / Privasi tersedia di Pengaturan.",
        "• Termini / Privacy in Impostazioni.",
        "• Điều khoản / Bảo mật trong Cài đặt.",
        "• ดูข้อกำหนด/ความเป็นส่วนตัวได้ที่การตั้งค่า"
    ],

    # Onboarding
    "言語を選んでください": ["Choose your language","选择你的语言","選擇你的語言","언어를 선택하세요","Elige tu idioma","Choisissez votre langue","Wähle deine Sprache","Escolha seu idioma","Выберите язык","اختر لغتك","अपनी भाषा चुनें","Pilih bahasa","Scegli la lingua","Chọn ngôn ngữ","เลือกภาษา"],
    "和カメラへようこそ": ["Welcome to WaCamera","欢迎来到和相机","歡迎來到和相機","와카메라에 오신 것을 환영합니다","Bienvenido a WaCamera","Bienvenue dans WaCamera","Willkommen bei WaCamera","Bem-vindo ao WaCamera","Добро пожаловать в WaCamera","مرحبًا بك في واكاميرا","वा कैमरा में आपका स्वागत है","Selamat datang di WaCamera","Benvenuto su WaCamera","Chào mừng đến WaCamera","ยินดีต้อนรับสู่ WaCamera"],
    "日本の伝統美をまとった、\n新しいカメラ体験を。": [
        "A new camera experience\nclothed in Japanese beauty.",
        "披上日本传统之美的\n全新相机体验。",
        "披上日本傳統之美的\n全新相機體驗。",
        "일본의 전통미를 입힌\n새로운 카메라 경험.",
        "Una nueva experiencia de cámara\ncon belleza tradicional japonesa.",
        "Une nouvelle expérience caméra\naux couleurs du Japon.",
        "Eine neue Kamera-Erfahrung\nmit japanischer Eleganz.",
        "Uma nova experiência de câmera\ncom a beleza tradicional japonesa.",
        "Камера с японской\nтрадиционной эстетикой.",
        "تجربة كاميرا جديدة\nمستوحاة من الجمال الياباني.",
        "जापानी पारंपरिक सुंदरता का\nनया कैमरा अनुभव।",
        "Pengalaman kamera baru\nbernuansa Jepang.",
        "Una nuova esperienza fotografica\ncon bellezza giapponese.",
        "Trải nghiệm camera mới\nmang vẻ đẹp Nhật Bản.",
        "ประสบการณ์กล้องใหม่\nในความงามของญี่ปุ่น"
    ],
    "表現を選ぶ": ["Choose Your Look","选择你的风格","選擇你的風格","스타일을 선택","Elige tu estilo","Choisis ton style","Wähle deinen Look","Escolha seu estilo","Выберите стиль","اختر نمطك","अपना लुक चुनें","Pilih gayamu","Scegli il tuo stile","Chọn phong cách","เลือกสไตล์"],
    "令和、平成、昭和、大正——\n10種類の時代をひと押しで。": [
        "Reiwa, Heisei, Showa, Taisho —\n10 eras at your fingertips.",
        "令和、平成、昭和、大正——\n10 个时代一触即得。",
        "令和、平成、昭和、大正——\n10 個時代一觸即得。",
        "레이와, 헤이세이, 쇼와, 다이쇼\n10가지 시대를 한 번에.",
        "Reiwa, Heisei, Showa, Taisho:\n10 eras al alcance.",
        "Reiwa, Heisei, Showa, Taisho —\n10 époques au bout des doigts.",
        "Reiwa, Heisei, Showa, Taisho —\n10 Epochen auf Fingerdruck.",
        "Reiwa, Heisei, Showa, Taisho —\n10 eras na ponta dos dedos.",
        "Рэйва, Хэйсэй, Сёва, Тайсё —\n10 эпох в одно касание.",
        "ريوا، هيسي، شوا، تايشو —\n10 حقب بلمسة.",
        "रेइवा, हेइसेइ, शोवा, ताइशो—\n10 युग एक स्पर्श में।",
        "Reiwa, Heisei, Showa, Taisho—\n10 era dalam satu sentuh.",
        "Reiwa, Heisei, Showa, Taisho —\n10 epoche con un tocco.",
        "Reiwa, Heisei, Showa, Taisho —\n10 thời đại trong một chạm.",
        "เรวะ เฮเซ โชวะ ไทโช —\n10 ยุคในปลายนิ้ว"
    ],
    "細部まで美しく": ["Beautiful to the Detail","精美至每一处","精美至每一處","디테일까지 아름답게","Bello al detalle","Beau dans le détail","Schön im Detail","Belo nos detalhes","Красота в деталях","جمال في كل تفصيل","हर विवरण में सुंदर","Indah hingga detail","Bello nei dettagli","Đẹp đến từng chi tiết","งดงามทุกรายละเอียด"],
    "光・色・粒子・額——\n一枚を作品へと仕上げる。": [
        "Light, color, grain, frame —\nturn each shot into art.",
        "光、色、颗粒、边框——\n让每一张都成为作品。",
        "光、色、顆粒、邊框——\n讓每張都成為作品。",
        "빛·색·그레인·프레임\n한 장을 작품으로.",
        "Luz, color, grano, marco:\nconvierte la foto en arte.",
        "Lumière, couleur, grain, cadre —\nchaque cliché devient œuvre.",
        "Licht, Farbe, Korn, Rahmen —\nzu einem Kunstwerk.",
        "Luz, cor, grão, moldura —\ncada foto vira arte.",
        "Свет, цвет, зерно, рамка —\nкаждый кадр — искусство.",
        "ضوء، لون، حبيبات، إطار —\nكل لقطة عمل فني.",
        "रोशनी, रंग, ग्रेन, फ्रेम—\nहर शॉट को कला बनाएँ।",
        "Cahaya, warna, grain, bingkai—\njadikan setiap foto karya.",
        "Luce, colore, grana, cornice —\ntrasforma in arte.",
        "Ánh sáng, màu, hạt, khung —\nbiến mỗi ảnh thành tác phẩm.",
        "แสง สี เกรน กรอบ —\nเปลี่ยนภาพเป็นศิลปะ"
    ],
    "思い出を残す": ["Keep Your Memories","留住回忆","留住回憶","추억을 간직하세요","Guarda tus recuerdos","Conservez vos souvenirs","Erinnerungen bewahren","Guarde suas memórias","Сохраните воспоминания","احتفظ بذكرياتك","अपनी यादें संजोएं","Simpan kenangan","Conserva i ricordi","Lưu giữ kỷ niệm","เก็บความทรงจำ"],
    "撮影直後の写真は\nアプリ内アルバムにも残ります。": [
        "Photos are also kept\nin your in-app album.",
        "拍摄的照片也会\n保留在应用内相册中。",
        "拍攝的照片也會\n保留在應用內相簿中。",
        "촬영한 사진은\n앱 안의 앨범에도 남습니다.",
        "Las fotos también se guardan\nen el álbum de la app.",
        "Vos photos sont aussi gardées\ndans l'album de l'app.",
        "Fotos werden auch im\nApp-Album gespeichert.",
        "Suas fotos ficam também\nno álbum interno.",
        "Фото также сохраняются\nв альбоме приложения.",
        "تُحفظ الصور أيضًا\nفي ألبوم التطبيق.",
        "तस्वीरें ऐप के एल्बम\nमें भी सहेजी जाती हैं।",
        "Foto juga tersimpan di\nalbum dalam aplikasi.",
        "Le foto si conservano anche\nnell'album dell'app.",
        "Ảnh cũng được lưu\ntrong album của app.",
        "ภาพถูกเก็บใน\nอัลบั้มของแอปด้วย"
    ],
    "はじめましょう": ["Let's Begin","开始吧","開始吧","시작해 볼까요","Comencemos","Commençons","Los geht's","Vamos começar","Начнём","لنبدأ","आइए शुरू करें","Mari mulai","Iniziamo","Bắt đầu nào","มาเริ่มกันเลย"],
    "撮影のためにカメラの使用を\n許可してください。": [
        "Allow camera access\nto start shooting.",
        "请允许使用相机\n以开始拍摄。",
        "請允許使用相機\n以開始拍攝。",
        "촬영을 위해 카메라\n사용을 허용해 주세요.",
        "Permite el uso de la cámara\npara empezar a fotografiar.",
        "Autorisez la caméra\npour commencer à shooter.",
        "Erlaube die Kamera,\num zu fotografieren.",
        "Permita o uso da câmera\npara fotografar.",
        "Разрешите камеру,\nчтобы снимать.",
        "اسمح بالكاميرا\nلبدء التصوير.",
        "शूटिंग के लिए कैमरा\nउपयोग की अनुमति दें।",
        "Izinkan kamera untuk\nmulai memotret.",
        "Consenti la fotocamera\nper iniziare a scattare.",
        "Cấp quyền camera để\nbắt đầu chụp.",
        "อนุญาตกล้องเพื่อเริ่มถ่าย"
    ],
}


def main():
    out = {
        "sourceLanguage": "ja",
        "version": "1.0",
        "strings": {}
    }
    for key, vals in T.items():
        loc = {
            "ja": {"stringUnit": {"state": "translated", "value": key if key != "system_language" else "システム既定"}}
        }
        for i, lang in enumerate(LANGS):
            if i < len(vals):
                loc[lang] = {"stringUnit": {"state": "translated", "value": vals[i]}}
        out["strings"][key] = {
            "extractionState": "manual",
            "localizations": loc
        }

    p = Path(__file__).parent.parent / "wa-camera" / "Localizable.xcstrings"
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(out, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {p} with {len(T)} keys × {len(LANGS) + 1} languages")


if __name__ == "__main__":
    main()
