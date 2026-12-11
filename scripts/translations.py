"""Genera los String Catalogs (Localizable.xcstrings e InfoPlist.xcstrings).

Uso: python3 scripts/translations.py
Orden de cada lista: es, fr, de, it, pt-BR, ja, ko, zh-Hans, ru
"""
import json
import os

LANGS = ["es", "fr", "de", "it", "pt-BR", "ja", "ko", "zh-Hans", "ru"]
ROOT = os.path.join(os.path.dirname(__file__), "..", "AudioDecibelsMultiple")

NO_TRANSLATE = ["%lld dB", "+20", "-20", "Base", "Level", "Limit", "Time"]

T = {
    "%lld decibels": ["%lld decibelios", "%lld décibels", "%lld Dezibel", "%lld decibel", "%lld decibéis", "%lld デシベル", "%lld 데시벨", "%lld 分贝", "%lld дБ"],
    "A-weighting (human hearing)": ["Ponderación A (oído humano)", "Pondération A (oreille humaine)", "A-Bewertung (menschliches Gehör)", "Ponderazione A (udito umano)", "Ponderação A (audição humana)", "A特性（人間の聴覚）", "A 가중치(사람의 청각)", "A 计权（人耳听感）", "Коррекция A (слух человека)"],
    "A-weighting matches how the human ear perceives loudness and is the standard for noise and hearing protection.": [
        "La ponderación A se ajusta a cómo el oído humano percibe el volumen y es el estándar para medir ruido y proteger la audición.",
        "La pondération A correspond à la perception humaine du volume et constitue la norme pour le bruit et la protection auditive.",
        "Die A-Bewertung entspricht der Lautstärkewahrnehmung des menschlichen Ohrs und ist der Standard für Lärm- und Gehörschutz.",
        "La ponderazione A riproduce il modo in cui l'orecchio umano percepisce il volume ed è lo standard per rumore e protezione dell'udito.",
        "A ponderação A corresponde à forma como o ouvido humano percebe o volume e é o padrão para ruído e proteção auditiva.",
        "A特性は人間の耳が感じる音の大きさに近く、騒音測定や聴覚保護の標準です。",
        "A 가중치는 사람의 귀가 소리 크기를 인지하는 방식과 일치하며 소음 및 청력 보호의 표준입니다.",
        "A 计权符合人耳对响度的感知，是噪声测量和听力保护的标准。",
        "Коррекция A соответствует восприятию громкости человеческим ухом и является стандартом для измерения шума и защиты слуха."],
    "Allow microphone access in Settings so the app can measure the sound level around you.": [
        "Permite el acceso al micrófono en Ajustes para que la app pueda medir el nivel de sonido a tu alrededor.",
        "Autorisez l'accès au micro dans Réglages pour que l'app puisse mesurer le niveau sonore autour de vous.",
        "Erlaube den Mikrofonzugriff in den Einstellungen, damit die App den Schallpegel um dich herum messen kann.",
        "Consenti l'accesso al microfono in Impostazioni affinché l'app possa misurare il livello sonoro intorno a te.",
        "Permita o acesso ao microfone em Ajustes para que o app possa medir o nível sonoro ao seu redor.",
        "周囲の音量を測定できるよう、設定でマイクへのアクセスを許可してください。",
        "주변 소리 크기를 측정할 수 있도록 설정에서 마이크 접근을 허용하세요.",
        "请在“设置”中允许访问麦克风，以便 App 测量你周围的声音强度。",
        "Разрешите доступ к микрофону в Настройках, чтобы приложение могло измерять уровень звука вокруг вас."],
    "Allow microphone access in the Settings app on your Apple Watch.": [
        "Permite el acceso al micrófono en la app Ajustes de tu Apple Watch.",
        "Autorisez l'accès au micro dans l'app Réglages de votre Apple Watch.",
        "Erlaube den Mikrofonzugriff in der App „Einstellungen“ auf deiner Apple Watch.",
        "Consenti l'accesso al microfono nell'app Impostazioni del tuo Apple Watch.",
        "Permita o acesso ao microfone no app Ajustes do seu Apple Watch.",
        "Apple Watchの設定アプリでマイクへのアクセスを許可してください。",
        "Apple Watch의 설정 앱에서 마이크 접근을 허용하세요.",
        "请在 Apple Watch 的“设置”App 中允许访问麦克风。",
        "Разрешите доступ к микрофону в приложении «Настройки» на Apple Watch."],
    "Allow recording": ["Permitir grabación", "Autoriser l'enregistrement", "Aufnahme erlauben", "Consenti registrazione", "Permitir gravação", "録音を許可", "녹음 허용", "允许录音", "Разрешить запись"],
    "Avg (Leq)": ["Prom. (Leq)", "Moy. (Leq)", "Mittel (Leq)", "Media (Leq)", "Média (Leq)", "平均 (Leq)", "평균 (Leq)", "平均 (Leq)", "Сред. (Leq)"],
    "Busy office, inside a car": ["Oficina concurrida, dentro de un coche", "Bureau animé, intérieur d'une voiture", "Belebtes Büro, im Auto", "Ufficio affollato, dentro un'auto", "Escritório movimentado, dentro de um carro", "にぎやかなオフィス、車内", "붐비는 사무실, 자동차 안", "繁忙的办公室、车内", "Шумный офис, салон автомобиля"],
    "Calibration": ["Calibración", "Étalonnage", "Kalibrierung", "Calibrazione", "Calibração", "キャリブレーション", "보정", "校准", "Калибровка"],
    "Cancel": ["Cancelar", "Annuler", "Abbrechen", "Annulla", "Cancelar", "キャンセル", "취소", "取消", "Отмена"],
    "Chainsaw, leaf blower": ["Motosierra, soplador de hojas", "Tronçonneuse, souffleur de feuilles", "Kettensäge, Laubbläser", "Motosega, soffiatore per foglie", "Motosserra, soprador de folhas", "チェーンソー、ブロワー", "전기톱, 낙엽 송풍기", "电锯、吹叶机", "Бензопила, воздуходувка"],
    "City traffic, loud restaurant": ["Tráfico urbano, restaurante ruidoso", "Circulation urbaine, restaurant bruyant", "Stadtverkehr, lautes Restaurant", "Traffico cittadino, ristorante rumoroso", "Trânsito urbano, restaurante barulhento", "街の交通、騒がしいレストラン", "도시 교통, 시끄러운 식당", "城市交通、嘈杂的餐厅", "Городской трафик, шумный ресторан"],
    "Decibel Meter": ["Medidor de decibelios", "Sonomètre", "Dezibelmesser", "Fonometro", "Medidor de decibéis", "デシベルメーター", "데시벨 측정기", "分贝仪", "Шумомер"],
    "Decibels": ["Decibelios", "Décibels", "Dezibel", "Decibel", "Decibéis", "デシベル", "데시벨", "分贝", "Децибелы"],
    "Delete": ["Eliminar", "Supprimer", "Löschen", "Elimina", "Apagar", "削除", "삭제", "删除", "Удалить"],
    "Done": ["Listo", "OK", "Fertig", "Fine", "OK", "完了", "완료", "完成", "Готово"],
    "Frequency weighting": ["Ponderación de frecuencia", "Pondération fréquentielle", "Frequenzbewertung", "Ponderazione in frequenza", "Ponderação de frequência", "周波数重み付け", "주파수 가중치", "频率计权", "Частотная коррекция"],
    "Jet engine at takeoff, fireworks": ["Avión despegando, fuegos artificiales", "Avion au décollage, feux d'artifice", "Düsentriebwerk beim Start, Feuerwerk", "Aereo al decollo, fuochi d'artificio", "Avião decolando, fogos de artifício", "離陸するジェット機、花火", "이륙하는 제트기, 불꽃놀이", "喷气式飞机起飞、烟花", "Взлёт реактивного самолёта, фейерверк"],
    "Last minute": ["Último minuto", "Dernière minute", "Letzte Minute", "Ultimo minuto", "Último minuto", "直近1分間", "최근 1분", "最近一分钟", "Последняя минута"],
    "Lawn mower, heavy traffic": ["Cortacésped, tráfico pesado", "Tondeuse, circulation dense", "Rasenmäher, starker Verkehr", "Tosaerba, traffico intenso", "Cortador de grama, trânsito pesado", "芝刈り機、激しい交通", "잔디깎이, 혼잡한 교통", "割草机、繁忙的交通", "Газонокосилка, плотный трафик"],
    "Max": ["Máx.", "Max", "Max", "Max", "Máx.", "最大", "최대", "最大", "Макс."],
    "Microphone access denied": ["Acceso al micrófono denegado", "Accès au micro refusé", "Mikrofonzugriff verweigert", "Accesso al microfono negato", "Acesso ao microfone negado", "マイクへのアクセスが拒否されました", "마이크 접근이 거부됨", "麦克风访问被拒绝", "Доступ к микрофону запрещён"],
    "Microphone access is needed to measure sound.": ["Se necesita acceso al micrófono para medir el sonido.", "L'accès au micro est nécessaire pour mesurer le son.", "Zum Messen wird Mikrofonzugriff benötigt.", "Per misurare il suono serve l'accesso al microfono.", "É necessário acesso ao microfone para medir o som.", "音を測定するにはマイクへのアクセスが必要です。", "소리를 측정하려면 마이크 접근이 필요합니다.", "测量声音需要访问麦克风。", "Для измерения звука нужен доступ к микрофону."],
    "Min": ["Mín.", "Min", "Min", "Min", "Mín.", "最小", "최소", "最小", "Мин."],
    "Motorcycle, power tools": ["Motocicleta, herramientas eléctricas", "Moto, outils électriques", "Motorrad, Elektrowerkzeuge", "Moto, utensili elettrici", "Motocicleta, ferramentas elétricas", "オートバイ、電動工具", "오토바이, 전동 공구", "摩托车、电动工具", "Мотоцикл, электроинструмент"],
    "Near silence, a quiet bedroom at night": ["Casi silencio, un dormitorio tranquilo de noche", "Quasi-silence, chambre calme la nuit", "Nahezu Stille, ruhiges Schlafzimmer nachts", "Quasi silenzio, camera da letto di notte", "Quase silêncio, quarto tranquilo à noite", "ほぼ無音、夜の静かな寝室", "거의 무음, 밤의 조용한 침실", "近乎寂静，夜晚安静的卧室", "Почти тишина, спальня ночью"],
    "No microphone is available.": ["No hay ningún micrófono disponible.", "Aucun micro disponible.", "Kein Mikrofon verfügbar.", "Nessun microfono disponibile.", "Nenhum microfone disponível.", "利用できるマイクがありません。", "사용 가능한 마이크가 없습니다.", "没有可用的麦克风。", "Микрофон недоступен."],
    "No recordings": ["Sin grabaciones", "Aucun enregistrement", "Keine Aufnahmen", "Nessuna registrazione", "Nenhuma gravação", "録音はありません", "녹음 없음", "无录音", "Нет записей"],
    "Normal conversation, background music": ["Conversación normal, música de fondo", "Conversation normale, musique de fond", "Normales Gespräch, Hintergrundmusik", "Conversazione normale, musica di sottofondo", "Conversa normal, música de fundo", "通常の会話、BGM", "일반 대화, 배경 음악", "正常交谈、背景音乐", "Обычный разговор, фоновая музыка"],
    "Not measuring": ["Sin medir", "Aucune mesure", "Keine Messung", "Misurazione non attiva", "Sem medir", "測定していません", "측정 중 아님", "未在测量", "Измерение не идёт"],
    "OK": ["Aceptar", "OK", "OK", "OK", "OK", "OK", "확인", "好", "ОК"],
    "Offset": ["Ajuste", "Décalage", "Versatz", "Scostamento", "Ajuste", "オフセット", "오프셋", "偏移", "Смещение"],
    "Open Settings": ["Abrir Ajustes", "Ouvrir Réglages", "Einstellungen öffnen", "Apri Impostazioni", "Abrir Ajustes", "設定を開く", "설정 열기", "打开设置", "Открыть Настройки"],
    "Place your device next to a sound level meter and adjust the offset until both readings match.": [
        "Coloca tu dispositivo junto a un sonómetro y ajusta el valor hasta que ambas lecturas coincidan.",
        "Placez votre appareil à côté d'un sonomètre et réglez le décalage jusqu'à ce que les deux mesures concordent.",
        "Lege dein Gerät neben einen Schallpegelmesser und passe den Versatz an, bis beide Werte übereinstimmen.",
        "Posiziona il dispositivo accanto a un fonometro e regola lo scostamento finché le due letture coincidono.",
        "Coloque o dispositivo ao lado de um decibelímetro e ajuste o valor até que as duas leituras coincidam.",
        "騒音計の隣にデバイスを置き、両方の値が一致するまでオフセットを調整してください。",
        "기기를 소음계 옆에 두고 두 측정값이 일치할 때까지 오프셋을 조정하세요.",
        "将设备放在声级计旁边，调整偏移直到两者读数一致。",
        "Положите устройство рядом с шумомером и настройте смещение, пока показания не совпадут."],
    "Play": ["Reproducir", "Lire", "Abspielen", "Riproduci", "Reproduzir", "再生", "재생", "播放", "Воспроизвести"],
    "Press Start to measure the sound around you.": ["Pulsa Iniciar para medir el sonido a tu alrededor.", "Appuyez sur Démarrer pour mesurer le son autour de vous.", "Drücke auf Start, um den Schall um dich herum zu messen.", "Premi Avvia per misurare il suono intorno a te.", "Toque em Iniciar para medir o som ao seu redor.", "「開始」を押すと周囲の音を測定します。", "시작을 눌러 주변 소리를 측정하세요.", "按“开始”测量你周围的声音。", "Нажмите «Старт», чтобы измерить звук вокруг."],
    "Quiet library, light rain": ["Biblioteca silenciosa, lluvia ligera", "Bibliothèque calme, pluie légère", "Ruhige Bibliothek, leichter Regen", "Biblioteca silenziosa, pioggia leggera", "Biblioteca silenciosa, chuva fraca", "静かな図書館、小雨", "조용한 도서관, 가랑비", "安静的图书馆、小雨", "Тихая библиотека, слабый дождь"],
    "Quiet office, moderate rainfall": ["Oficina tranquila, lluvia moderada", "Bureau calme, pluie modérée", "Ruhiges Büro, mäßiger Regen", "Ufficio tranquillo, pioggia moderata", "Escritório tranquilo, chuva moderada", "静かなオフィス、普通の雨", "조용한 사무실, 보통 비", "安静的办公室、中雨", "Тихий офис, умеренный дождь"],
    "Readings are approximate and depend on the microphone of your device. Use calibration in Settings to adjust them against a reference meter.": [
        "Las lecturas son aproximadas y dependen del micrófono de tu dispositivo. Usa la calibración en Ajustes para igualarlas con un sonómetro de referencia.",
        "Les mesures sont approximatives et dépendent du micro de votre appareil. Utilisez l'étalonnage dans Réglages pour les ajuster à un sonomètre de référence.",
        "Die Messwerte sind Näherungswerte und hängen vom Mikrofon deines Geräts ab. Nutze die Kalibrierung in den Einstellungen, um sie an ein Referenzgerät anzupassen.",
        "Le letture sono approssimative e dipendono dal microfono del dispositivo. Usa la calibrazione in Impostazioni per allinearle a un fonometro di riferimento.",
        "As leituras são aproximadas e dependem do microfone do seu dispositivo. Use a calibração em Ajustes para alinhá-las a um decibelímetro de referência.",
        "測定値は目安であり、デバイスのマイクによって異なります。設定のキャリブレーションで基準となる騒音計に合わせてください。",
        "측정값은 근사치이며 기기의 마이크에 따라 다릅니다. 설정의 보정 기능으로 기준 소음계에 맞추세요.",
        "读数为近似值，取决于设备的麦克风。可在“设置”中通过校准与参考声级计对齐。",
        "Показания приблизительны и зависят от микрофона устройства. Используйте калибровку в Настройках, чтобы сверить их с эталонным шумомером."],
    "Record": ["Grabar", "Enregistrer", "Aufnehmen", "Registra", "Gravar", "録音", "녹음", "录音", "Запись"],
    "Record audio?": ["¿Grabar audio?", "Enregistrer l'audio ?", "Audio aufnehmen?", "Registrare l'audio?", "Gravar áudio?", "音声を録音しますか？", "오디오를 녹음할까요?", "要录制音频吗？", "Записывать звук?"],
    "Recording": ["Grabando", "Enregistrement", "Aufnahme läuft", "Registrazione", "Gravando", "録音中", "녹음 중", "正在录音", "Идёт запись"],
    "Recordings": ["Grabaciones", "Enregistrements", "Aufnahmen", "Registrazioni", "Gravações", "録音", "녹음", "录音", "Записи"],
    "Reference levels": ["Niveles de referencia", "Niveaux de référence", "Referenzpegel", "Livelli di riferimento", "Níveis de referência", "参考レベル", "기준 레벨", "参考声级", "Опорные уровни"],
    "Reset": ["Restablecer", "Réinitialiser", "Zurücksetzen", "Azzera", "Redefinir", "リセット", "재설정", "重置", "Сбросить"],
    "Reset calibration": ["Restablecer calibración", "Réinitialiser l'étalonnage", "Kalibrierung zurücksetzen", "Azzera calibrazione", "Redefinir calibração", "キャリブレーションをリセット", "보정 재설정", "重置校准", "Сбросить калибровку"],
    "Reset statistics": ["Restablecer estadísticas", "Réinitialiser les statistiques", "Statistik zurücksetzen", "Azzera statistiche", "Redefinir estatísticas", "統計をリセット", "통계 재설정", "重置统计", "Сбросить статистику"],
    "Rock concert, stadium crowd": ["Concierto de rock, multitud en un estadio", "Concert de rock, foule dans un stade", "Rockkonzert, Stadionpublikum", "Concerto rock, folla allo stadio", "Show de rock, torcida em estádio", "ロックコンサート、スタジアムの観客", "록 콘서트, 경기장 관중", "摇滚音乐会、体育场人群", "Рок-концерт, стадион"],
    "Safe daily limit: %@": ["Límite diario seguro: %@", "Limite quotidienne sûre : %@", "Sichere Tagesdosis: %@", "Limite giornaliero sicuro: %@", "Limite diário seguro: %@", "1日の安全な上限: %@", "하루 안전 한도: %@", "每日安全上限：%@", "Безопасный предел в день: %@"],
    "Safe for prolonged exposure": ["Seguro para exposición prolongada", "Sans risque en exposition prolongée", "Unbedenklich bei längerer Exposition", "Sicuro per esposizioni prolungate", "Seguro para exposição prolongada", "長時間聞いても安全", "장시간 노출에도 안전", "可长时间安全暴露", "Безопасно при длительном воздействии"],
    "Settings": ["Ajustes", "Réglages", "Einstellungen", "Impostazioni", "Ajustes", "設定", "설정", "设置", "Настройки"],
    "Something went wrong": ["Algo salió mal", "Un problème est survenu", "Etwas ist schiefgelaufen", "Si è verificato un errore", "Algo deu errado", "問題が発生しました", "문제가 발생했습니다", "出现问题", "Что-то пошло не так"],
    "Sound level": ["Nivel de sonido", "Niveau sonore", "Schallpegel", "Livello sonoro", "Nível sonoro", "音のレベル", "소리 크기", "声级", "Уровень звука"],
    "Sound level over the last minute": ["Nivel de sonido del último minuto", "Niveau sonore de la dernière minute", "Schallpegel der letzten Minute", "Livello sonoro dell'ultimo minuto", "Nível sonoro do último minuto", "直近1分間の音のレベル", "최근 1분간 소리 크기", "最近一分钟的声级", "Уровень звука за последнюю минуту"],
    "Start": ["Iniciar", "Démarrer", "Start", "Avvia", "Iniciar", "開始", "시작", "开始", "Старт"],
    "Start measuring and tap Record to save the audio on this device.": [
        "Empieza a medir y pulsa Grabar para guardar el audio en este dispositivo.",
        "Lancez une mesure et appuyez sur Enregistrer pour sauvegarder l'audio sur cet appareil.",
        "Starte eine Messung und tippe auf „Aufnehmen“, um das Audio auf diesem Gerät zu sichern.",
        "Avvia la misurazione e premi Registra per salvare l'audio su questo dispositivo.",
        "Comece a medir e toque em Gravar para salvar o áudio neste dispositivo.",
        "測定を開始して「録音」を押すと、このデバイスに音声を保存します。",
        "측정을 시작하고 녹음을 눌러 이 기기에 오디오를 저장하세요.",
        "开始测量并按“录音”，即可将音频保存在此设备上。",
        "Начните измерение и нажмите «Запись», чтобы сохранить звук на этом устройстве."],
    "Stop": ["Detener", "Arrêter", "Stopp", "Ferma", "Parar", "停止", "정지", "停止", "Стоп"],
    "Save": ["Guardar", "Sauvegarder", "Sichern", "Salva", "Salvar", "保存", "저장", "保存", "Сохранить"],
    "Subway train, shouting": ["Metro, gritos", "Métro, cris", "U-Bahn, Schreien", "Metropolitana, grida", "Metrô, gritos", "地下鉄、叫び声", "지하철, 고함", "地铁、喊叫", "Метро, крик"],
    "The last minute of readings will appear here": ["Aquí aparecerá el último minuto de lecturas", "La dernière minute de mesures s'affichera ici", "Hier erscheint die letzte Minute der Messwerte", "Qui compare l'ultimo minuto di letture", "O último minuto de leituras aparecerá aqui", "直近1分間の測定値がここに表示されます", "최근 1분간의 측정값이 여기에 표시됩니다", "最近一分钟的读数将显示在这里", "Здесь появятся показания за последнюю минуту"],
    "Thunderclap, ambulance siren": ["Trueno, sirena de ambulancia", "Coup de tonnerre, sirène d'ambulance", "Donnerschlag, Krankenwagensirene", "Tuono, sirena di ambulanza", "Trovão, sirene de ambulância", "雷鳴、救急車のサイレン", "천둥, 구급차 사이렌", "雷声、救护车警笛", "Раскат грома, сирена скорой"],
    "Vacuum cleaner, loud radio": ["Aspiradora, radio a alto volumen", "Aspirateur, radio forte", "Staubsauger, laute Musik", "Aspirapolvere, radio ad alto volume", "Aspirador de pó, rádio alto", "掃除機、大音量のラジオ", "진공청소기, 큰 라디오 소리", "吸尘器、大声的收音机", "Пылесос, громкое радио"],
    "While recording is on, the sound captured by the microphone is saved as an audio file on this device only. It is never uploaded. You can stop and delete recordings at any time.": [
        "Mientras la grabación esté activa, el sonido del micrófono se guarda como archivo de audio solo en este dispositivo. Nunca se sube a internet. Puedes detener y eliminar las grabaciones cuando quieras.",
        "Pendant l'enregistrement, le son capté par le micro est sauvegardé dans un fichier audio uniquement sur cet appareil. Il n'est jamais envoyé en ligne. Vous pouvez arrêter et supprimer les enregistrements à tout moment.",
        "Während der Aufnahme wird der vom Mikrofon erfasste Ton nur auf diesem Gerät als Audiodatei gespeichert. Er wird nie hochgeladen. Du kannst Aufnahmen jederzeit beenden und löschen.",
        "Durante la registrazione, il suono captato dal microfono viene salvato come file audio solo su questo dispositivo. Non viene mai caricato online. Puoi interrompere ed eliminare le registrazioni in qualsiasi momento.",
        "Durante a gravação, o som captado pelo microfone é salvo como arquivo de áudio somente neste dispositivo. Ele nunca é enviado. Você pode parar e apagar as gravações a qualquer momento.",
        "録音中、マイクが拾った音はこのデバイスにのみ音声ファイルとして保存され、アップロードされることはありません。録音はいつでも停止・削除できます。",
        "녹음 중에는 마이크로 수집한 소리가 이 기기에만 오디오 파일로 저장되며 업로드되지 않습니다. 언제든지 녹음을 중지하고 삭제할 수 있습니다.",
        "录音期间，麦克风采集的声音仅以音频文件形式保存在此设备上，绝不会上传。你可以随时停止并删除录音。",
        "Во время записи звук с микрофона сохраняется в аудиофайл только на этом устройстве и никуда не загружается. Записи можно остановить и удалить в любой момент."],
    "Whisper, rustling leaves": ["Susurro, hojas crujiendo", "Chuchotement, bruissement de feuilles", "Flüstern, raschelnde Blätter", "Sussurro, fruscio di foglie", "Sussurro, folhas farfalhando", "ささやき声、木の葉のざわめき", "속삭임, 바스락거리는 나뭇잎", "耳语、树叶沙沙声", "Шёпот, шелест листьев"],
    "Z-weighting (flat)": ["Ponderación Z (plana)", "Pondération Z (plate)", "Z-Bewertung (linear)", "Ponderazione Z (piatta)", "Ponderação Z (plana)", "Z特性（フラット）", "Z 가중치(평탄)", "Z 计权（平直）", "Коррекция Z (линейная)"],
}

INFOPLIST = {
    "CFBundleDisplayName": ("Decibel Meter", ["Decibelios", "Sonomètre", "Dezibelmesser", "Fonometro", "Decibéis", "デシベルメーター", "데시벨 측정기", "分贝仪", "Шумомер"]),
    "CFBundleName": ("Decibel Meter", ["Decibelios", "Sonomètre", "Dezibelmesser", "Fonometro", "Decibéis", "デシベルメーター", "데시벨 측정기", "分贝仪", "Шумомер"]),
    "NSMicrophoneUsageDescription": (
        "The microphone is used to measure the sound level around you. Audio is only saved if you choose to record.",
        ["El micrófono se usa para medir el nivel de sonido a tu alrededor. El audio solo se guarda si decides grabar.",
         "Le micro sert à mesurer le niveau sonore autour de vous. L'audio n'est enregistré que si vous le décidez.",
         "Das Mikrofon misst den Schallpegel um dich herum. Audio wird nur gespeichert, wenn du eine Aufnahme startest.",
         "Il microfono serve a misurare il livello sonoro intorno a te. L'audio viene salvato solo se scegli di registrare.",
         "O microfone é usado para medir o nível sonoro ao seu redor. O áudio só é salvo se você decidir gravar.",
         "マイクは周囲の音のレベルを測定するために使用します。音声は録音を選んだ場合にのみ保存されます。",
         "마이크는 주변 소리 크기를 측정하는 데 사용됩니다. 녹음을 선택한 경우에만 오디오가 저장됩니다.",
         "麦克风用于测量你周围的声级。只有在你选择录音时才会保存音频。",
         "Микрофон используется для измерения уровня звука вокруг вас. Звук сохраняется, только если вы включите запись."]),
}


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def build(entries, comment_keys=()):
    strings = {}
    for key in NO_TRANSLATE if comment_keys == () else []:
        strings[key] = {"shouldTranslate": False}
    for key, values in entries.items():
        assert len(values) == len(LANGS), key
        strings[key] = {"localizations": {lang: unit(v) for lang, v in zip(LANGS, values)}}
    return {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}


def build_infoplist():
    strings = {}
    for key, (en, values) in INFOPLIST.items():
        locs = {"en": unit(en)}
        locs.update({lang: unit(v) for lang, v in zip(LANGS, values)})
        strings[key] = {"extractionState": "manual", "localizations": locs}
    return {"sourceLanguage": "en", "strings": strings, "version": "1.0"}


with open(os.path.join(ROOT, "Localizable.xcstrings"), "w", encoding="utf-8") as f:
    json.dump(build(T), f, ensure_ascii=False, indent=2)
with open(os.path.join(ROOT, "InfoPlist.xcstrings"), "w", encoding="utf-8") as f:
    json.dump(build_infoplist(), f, ensure_ascii=False, indent=2)
print("OK", len(T), "cadenas")
