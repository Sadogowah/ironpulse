import 'package:flutter/foundation.dart';

/// App languages: English, Polski, Deutsch, Español.
const langs = {'en': 'English', 'pl': 'Polski', 'de': 'Deutsch', 'es': 'Español'};
final langNote = ValueNotifier('en');
String get lang => langNote.value;
int get _li => ['pl', 'de', 'es'].indexOf(lang);

Map<String, List<String>> _table(String s) => {
      for (final l in s.trim().split('\n'))
        if (l.contains('|')) l.split('|').first: l.split('|').sublist(1)
    };

/// Translate an English UI string; `{0}`, `{1}`… are replaced by [args].
String tr(String en, [List<Object?> args = const []]) {
  var s = _li < 0 ? en : (_ui[en]?[_li] ?? en);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}

/// Exercise display name: "Barbell Bench Press" in English, "Wyciskanie na ławce płaskiej (sztanga)" elsewhere.
String exName(String base, String equip) {
  if (_li < 0) return equip == 'Bodyweight' ? base : '$equip $base';
  final b = _ex[base]?[_li] ?? base;
  return equip == 'Bodyweight' ? b : '$b (${(_eq[equip]?[_li] ?? equip).toLowerCase()})';
}

String eqName(String equip) => _li < 0 ? equip : _eq[equip]?[_li] ?? equip;

// ---------------- detection ----------------
const _dia = {'ą': 'a', 'ć': 'c', 'ę': 'e', 'ł': 'l', 'ń': 'n', 'ó': 'o', 'ś': 's', 'ź': 'z', 'ż': 'z', 'ä': 'a', 'ö': 'o', 'ü': 'u', 'ß': 'ss', 'á': 'a', 'é': 'e', 'í': 'i', 'ú': 'u', 'ñ': 'n', 'è': 'e', 'à': 'a', 'ç': 'c', 'ô': 'o', 'î': 'i'};
const _stop = {'the', 'with', 'on', 'a', 'of', 'and', 'na', 'z', 'ze', 'w', 'do', 'i', 'mit', 'der', 'die', 'das', 'am', 'im', 'auf', 'und', 'de', 'la', 'el', 'en', 'con', 'al', 'y', 'del', 'los', 'las'};

List<String> tokens(String s) {
  s = s.toLowerCase().split('').map((c) => _dia[c] ?? c).join();
  return s.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty && !_stop.contains(t)).toList();
}

double _sim(String a, String b) {
  if (a == b) return 1;
  if (a.length >= 4 && b.length >= 4 && (a.startsWith(b) || b.startsWith(a))) return .92;
  final n = a.length, m = b.length;
  var prev = List.generate(m + 1, (j) => j);
  for (var i = 1; i <= n; i++) {
    final cur = [i, ...List.filled(m, 0)];
    for (var j = 1; j <= m; j++) {
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  final d = 1 - prev[m] / (n > m ? n : m);
  // shared stem (≥5 chars) handles inflections like "wyciskanie"/"wyciskania"
  final p = [for (var k = 0; k < (n < m ? n : m) && a[k] == b[k]; k++) k].length;
  return p >= 5 ? (d > .85 ? d : .85) : d;
}

/// Matches free text (any supported language, typos, abbreviations) to (base name, equipment or null, score 0..1).
(String, String?, double)? detect(String input) {
  var q = tokens(input);
  if (q.isEmpty) return null;
  String? equip;
  for (final e in {..._eq.entries.map((e) => MapEntry(e.key, [e.key, ...e.value])), ..._eqSyn.entries}) {
    for (final term in e.value) {
      final t = tokens(term);
      if (t.isNotEmpty && t.every((x) => q.any((y) => _sim(x, y) >= .85))) {
        equip ??= e.key;
        q = q.where((y) => !t.any((x) => _sim(x, y) >= .85)).toList();
      }
    }
  }
  if (q.isEmpty) return null;
  String? best;
  var score = 0.0;
  for (final e in _ex.entries) {
    for (final name in [e.key, ...e.value, ...?_syn[e.key]]) {
      final t = tokens(name);
      if (t.isEmpty) continue;
      final hit = t.where((x) => q.any((y) => _sim(x, y) >= .8)).length, used = q.where((y) => t.any((x) => _sim(x, y) >= .8)).length;
      final s = .55 * hit / t.length + .45 * used / q.length;
      if (s > score) (best, score) = (e.key, s);
    }
  }
  return best == null || score < .62 ? null : (best, equip, score);
}

// ---------------- tables: en | pl | de | es ----------------
final _eq = _table('''
Barbell|Sztanga|Langhantel|Barra
Dumbbell|Hantle|Kurzhantel|Mancuernas
Cable|Wyciąg|Kabelzug|Polea
Machine|Maszyna|Maschine|Máquina
Smith Machine|Suwnica Smitha|Multipresse|Máquina Smith
Kettlebell|Kettlebell|Kettlebell|Pesa rusa
Bodyweight|Masa ciała|Körpergewicht|Peso corporal
Band|Guma|Widerstandsband|Banda elástica
EZ-Bar|Gryf łamany|SZ-Stange|Barra EZ
Trap Bar|Sztanga heksagonalna|Trap Bar|Barra hexagonal
''');

final _eqSyn = _table('''
Barbell|bb|sztangą|sztangi|sztanga|barbells|langhantel|barra olimpica
Dumbbell|db|dumbbells|hantlami|hantlem|hantla|hantel|hantelki|kurzhanteln|mancuerna
Cable|cables|wyciągu|wyciągiem|linka|kabel|polea|poleas
Machine|maszynie|maszyny|maquina|geraet
Smith Machine|smith|smitha|multipresse
Kettlebell|kb|kettlem|kettla|kettlebells|pesa
EZ-Bar|ez|ez bar|łamanym|sz stange
Band|gumą|gumie|bands|resistance band|banda
Trap Bar|hex bar|hex|trapbar
''');

final _syn = _table('''
Bench Press|bench|bp|flat bench|klata|wyciskanie lezac|wyciskanie na klate|bankdruck|press banca
Incline Bench Press|incline bench|incline press|skos|wyciskanie skos|schragbank
Overhead Press|ohp|military press|shoulder press|wyciskanie zolnierskie|zolnierskie|press militar|press hombros
Deadlift|dl|deadlifts|martwy|martwe|kreuzheben|peso muerto
Romanian Deadlift|rdl|rumunski|rumanian deadlift
Pull-Up|pullup|pull ups|pullups|drazek|podciaganie|klimmzug|dominada
Chin-Up|chinup|chin ups|podciaganie podchwytem
Biceps Curl|curl|curls|bicep curl|biceps|uginanie bicepsa|bizeps|curl biceps
Hammer Curl|hammer|mlotki|młotki
Triceps Pushdown|pushdown|rope pushdown|triceps rope|prostowanie na wyciagu|triceps wyciag
Back Squat|squat|squats|przysiad|przysiady|kniebeuge|sentadilla
Lat Pulldown|pulldown|lat pull|sciaganie|drazek wyciag|latzug|jalon
Skull Crusher|skullcrusher|skull crushers|french press|francuskie|wyciskanie francuskie
Leg Press|suwnica|suwnicy|prensa|beinpresse
Hip Thrust|hip thrusts|glute thrust|wypychanie bioder
Lateral Raise|side raise|lateral raises|side lateral|wznosy bokiem|odwodzenie ramion|unoszenie bokiem
Crunch|crunches|sit up|situps|brzuszki|abs
Push-Up|pushup|push ups|pushups|press up|pompka|pompki|flexion
Dip|dips|poręcze|porecze|fondos
Shrug|shrugs|szrugi|szrugsy|trapy
Standing Calf Raise|calf raise|calves|lydki|wspiecia|gemelos
Plank|planka|deska|plancha
Leg Extension|leg extensions|prostowanie nog|wyprost nog|beinstrecker
Lying Leg Curl|leg curl|hamstring curl|uginanie nog|beinbeuger|curl femoral
Bent-Over Row|barbell row|row|rows|wioslowanie|rudern|remo
Bulgarian Split Squat|bulgarian|bss|split squat|bulgarski|bulgarskie
''');

final _ex = _table('''
Bench Press|Wyciskanie na ławce płaskiej|Bankdrücken|Press de banca
Incline Bench Press|Wyciskanie na ławce skośnej|Schrägbankdrücken|Press de banca inclinado
Decline Bench Press|Wyciskanie na ławce ujemnej|Negativbankdrücken|Press de banca declinado
Chest Fly|Rozpiętki|Fliegende|Aperturas de pecho
Incline Fly|Rozpiętki na skosie|Schrägbank-Fliegende|Aperturas inclinadas
Push-Up|Pompki|Liegestütze|Flexiones
Dip|Pompki na poręczach|Dips|Fondos
Floor Press|Wyciskanie z podłogi|Bodendrücken|Press en el suelo
Svend Press|Wyciskanie Svend|Svend-Press|Press Svend
Crossover|Krzyżowanie linek|Kabel-Crossover|Cruce de poleas
Pec Deck|Butterfly|Butterfly-Maschine|Contractora de pecho
Overhead Press|Wyciskanie nad głowę|Schulterdrücken|Press militar
Seated Shoulder Press|Wyciskanie na barki siedząc|Sitzendes Schulterdrücken|Press de hombros sentado
Arnold Press|Wyciskanie Arnolda|Arnold-Press|Press Arnold
Lateral Raise|Wznosy bokiem|Seitheben|Elevaciones laterales
Front Raise|Wznosy w przód|Frontheben|Elevaciones frontales
Rear Delt Fly|Odwrotne rozpiętki|Reverse Flys|Pájaros
Face Pull|Przyciąganie liny do twarzy|Face Pulls|Face pull
Upright Row|Podciąganie wzdłuż tułowia|Aufrechtes Rudern|Remo al mentón
Push Press|Wypychanie nad głowę|Push Press|Push press
Landmine Press|Wyciskanie landmine|Landmine-Drücken|Press landmine
Pike Push-Up|Pompki szczupakowe|Pike-Liegestütze|Flexiones en pica
Handstand Push-Up|Pompki w staniu na rękach|Handstand-Liegestütze|Flexiones en pino
Deadlift|Martwy ciąg|Kreuzheben|Peso muerto
Romanian Deadlift|Martwy ciąg rumuński|Rumänisches Kreuzheben|Peso muerto rumano
Sumo Deadlift|Martwy ciąg sumo|Sumo-Kreuzheben|Peso muerto sumo
Stiff-Leg Deadlift|Martwy ciąg na prostych nogach|Kreuzheben mit gestreckten Beinen|Peso muerto piernas rígidas
Good Morning|Skłony good morning|Good Mornings|Buenos días
Rack Pull|Martwy ciąg ze stojaków|Rack Pulls|Rack pull
Back Extension|Wyprosty tułowia|Rückenstrecken|Hiperextensiones
Bent-Over Row|Wiosłowanie w opadzie|Vorgebeugtes Rudern|Remo inclinado
Pendlay Row|Wiosłowanie Pendlay|Pendlay-Rudern|Remo Pendlay
One-Arm Row|Wiosłowanie jednorącz|Einarmiges Rudern|Remo a una mano
Seated Row|Wiosłowanie siedząc|Rudern sitzend|Remo sentado
T-Bar Row|Wiosłowanie T-sztangą|T-Bar-Rudern|Remo en T
Chest-Supported Row|Wiosłowanie z podparciem klatki|Brustgestütztes Rudern|Remo con apoyo en pecho
Inverted Row|Podciąganie australijskie|Umgekehrtes Rudern|Remo invertido
Pull-Up|Podciąganie nachwytem|Klimmzüge|Dominadas
Chin-Up|Podciąganie podchwytem|Klimmzüge im Untergriff|Dominadas supinas
Lat Pulldown|Ściąganie drążka do klatki|Latzug|Jalón al pecho
Close-Grip Pulldown|Ściąganie wąskim chwytem|Enger Latzug|Jalón agarre estrecho
Straight-Arm Pulldown|Ściąganie na prostych rękach|Überzüge am Kabel|Jalón con brazos rectos
Pullover|Przenoszenie pullover|Überzüge|Pullover
Shrug|Szrugsy|Schulterheben|Encogimientos de hombros
Dead Hang|Zwis na drążku|Toter Hang|Colgado en barra
Biceps Curl|Uginanie ramion|Bizepscurls|Curl de bíceps
Hammer Curl|Uginanie młotkowe|Hammercurls|Curl martillo
Preacher Curl|Uginanie na modlitewniku|Scottcurls|Curl predicador
Incline Curl|Uginanie na ławce skośnej|Schrägbankcurls|Curl inclinado
Concentration Curl|Uginanie w koncentracji|Konzentrationscurls|Curl concentrado
Spider Curl|Uginanie spider|Spidercurls|Curl araña
Bayesian Curl|Uginanie bayesian|Bayesian-Curls|Curl bayesiano
Reverse Curl|Uginanie nachwytem|Reverse Curls|Curl invertido
Wrist Curl|Uginanie nadgarstków|Handgelenkcurls|Curl de muñeca
Triceps Pushdown|Prostowanie ramion na wyciągu|Trizepsdrücken am Kabel|Extensión de tríceps en polea
Overhead Triceps Extension|Prostowanie ramion nad głową|Trizepsstrecken über Kopf|Extensión de tríceps sobre la cabeza
Skull Crusher|Wyciskanie francuskie|French Press|Press francés
Triceps Kickback|Prostowanie ramienia w opadzie|Trizeps-Kickbacks|Patada de tríceps
Close-Grip Bench Press|Wyciskanie wąskim chwytem|Enges Bankdrücken|Press de banca agarre cerrado
Diamond Push-Up|Pompki diamentowe|Diamant-Liegestütze|Flexiones diamante
Bench Dip|Pompki w podporze tyłem|Bankdips|Fondos en banco
Back Squat|Przysiad ze sztangą na plecach|Kniebeuge|Sentadilla trasera
Front Squat|Przysiad przedni|Frontkniebeuge|Sentadilla frontal
Goblet Squat|Przysiad goblet|Goblet-Kniebeuge|Sentadilla goblet
Hack Squat|Hack przysiad|Hackenschmidt-Kniebeuge|Sentadilla hack
Leg Press|Wypychanie nogami|Beinpresse|Prensa de piernas
Bulgarian Split Squat|Przysiad bułgarski|Bulgarische Kniebeuge|Sentadilla búlgara
Lunge|Wykroki|Ausfallschritte|Zancadas
Walking Lunge|Wykroki chodzone|Gehende Ausfallschritte|Zancadas caminando
Reverse Lunge|Wykroki w tył|Rückwärts-Ausfallschritte|Zancadas hacia atrás
Step-Up|Wchodzenie na skrzynię|Step-ups|Subidas al cajón
Leg Extension|Prostowanie nóg na maszynie|Beinstrecker|Extensión de piernas
Sissy Squat|Przysiad sissy|Sissy-Kniebeuge|Sentadilla sissy
Pistol Squat|Przysiad pistolet|Pistol-Kniebeuge|Sentadilla pistol
Box Squat|Przysiad do skrzyni|Box-Kniebeuge|Sentadilla al cajón
Thruster|Thruster|Thruster|Thruster
Lying Leg Curl|Uginanie nóg leżąc|Beinbeuger liegend|Curl femoral tumbado
Seated Leg Curl|Uginanie nóg siedząc|Beinbeuger sitzend|Curl femoral sentado
Nordic Curl|Nordic curl|Nordic Curls|Curl nórdico
Single-Leg RDL|Martwy ciąg rumuński na jednej nodze|Einbeiniges rumänisches Kreuzheben|Peso muerto rumano a una pierna
Hip Thrust|Hip thrust|Hip Thrust|Empuje de cadera
Glute Bridge|Mostek biodrowy|Glute Bridge|Puente de glúteos
Glute Kickback|Odwodzenie nogi w tył|Glute Kickbacks|Patada de glúteo
Hip Abduction|Odwodzenie bioder|Hüftabduktion|Abducción de cadera
Kettlebell Swing|Swing|Kettlebell-Swing|Swing con pesa rusa
Clean|Zarzut|Umsetzen|Cargada
Standing Calf Raise|Wspięcia na palce stojąc|Wadenheben stehend|Elevación de talones de pie
Seated Calf Raise|Wspięcia na palce siedząc|Wadenheben sitzend|Elevación de talones sentado
Plank|Deska|Unterarmstütz|Plancha
Side Plank|Deska bokiem|Seitstütz|Plancha lateral
Crunch|Brzuszki|Crunches|Abdominales
Hanging Leg Raise|Unoszenie nóg w zwisie|Hängendes Beinheben|Elevación de piernas colgado
Woodchop|Drwal|Holzhacker|Leñador
Russian Twist|Russian twist|Russian Twist|Giro ruso
Ab Wheel Rollout|Kółko do brzucha|Bauchroller|Rueda abdominal
Dead Bug|Dead bug|Dead Bug|Bicho muerto
Pallof Press|Pallof press|Pallof-Press|Press Pallof
Bicycle Crunch|Rowerek|Fahrrad-Crunches|Abdominales bicicleta
Decline Sit-Up|Brzuszki na ławce skośnej|Sit-ups auf der Negativbank|Abdominales declinados
Mountain Climber|Wspinaczka|Bergsteiger|Escaladores
Burpee|Burpees|Burpees|Burpees
Turkish Get-Up|Tureckie wstawanie|Türkisches Aufstehen|Levantamiento turco
Farmer's Carry|Spacer farmera|Farmer's Walk|Paseo del granjero
Sled Push|Pchanie sań|Schlittenschieben|Empuje de trineo
''');

final _ui = _table('''
Chest|Klatka|Brust|Pecho
Shoulders|Barki|Schultern|Hombros
Biceps|Biceps|Bizeps|Bíceps
Triceps|Triceps|Trizeps|Tríceps
Forearms|Przedramiona|Unterarme|Antebrazos
Abs|Brzuch|Bauch|Abdominales
Obliques|Skośne brzucha|Seitliche Bauchmuskeln|Oblicuos
Traps|Kaptury|Trapez|Trapecios
Lats|Najszersze|Latissimus|Dorsales
Mid Back|Środek pleców|Oberer Rücken|Espalda media
Lower Back|Dolny grzbiet|Unterer Rücken|Lumbares
Glutes|Pośladki|Gesäß|Glúteos
Quads|Czworogłowe|Quadrizeps|Cuádriceps
Hamstrings|Dwugłowe ud|Beinbeuger|Isquiotibiales
Calves|Łydki|Waden|Gemelos
Back|Plecy|Rücken|Espalda
Arms|Ręce|Arme|Brazos
Legs|Nogi|Beine|Piernas
Core|Core|Rumpf|Core
HOME|GŁÓWNA|HOME|INICIO
STATS|STATY|STATS|STATS
SOCIAL|EKIPA|SOCIAL|SOCIAL
PROFILE|PROFIL|PROFIL|PERFIL
START|START|START|EMPEZAR
RESUME|WRÓĆ|WEITER|SEGUIR
WELCOME TO IRONPULSE|WITAJ W IRONPULSE|WILLKOMMEN BEI IRONPULSE|BIENVENIDO A IRONPULSE
Load 9 weeks of demo training so you can explore charts, PRs and the muscle map? You can wipe it anytime in Settings.|Wczytać 9 tygodni przykładowych treningów, żeby zobaczyć wykresy, rekordy i mapę mięśni? Możesz je usunąć w Ustawieniach.|9 Wochen Demo-Training laden, um Diagramme, PRs und die Muskelkarte zu entdecken? Du kannst es jederzeit in den Einstellungen löschen.|¿Cargar 9 semanas de entrenamiento de demostración para explorar gráficos, récords y el mapa muscular? Puedes borrarlo en Ajustes.
Start fresh|Zacznij od zera|Neu starten|Empezar de cero
LOAD DEMO|WCZYTAJ DEMO|DEMO LADEN|CARGAR DEMO
LET'S GET IT|JAZDA!|LOS GEHT'S|¡VAMOS!
EMPTY WORKOUT|PUSTY TRENING|LEERES TRAINING|ENTRENO VACÍO
Routines|Plany|Routinen|Rutinas
Manage|Zarządzaj|Verwalten|Gestionar
No routines yet. Generate a plan →|Brak planów. Wygeneruj plan →|Noch keine Routinen. Plan erstellen →|Aún no hay rutinas. Genera un plan →
NEXT|NASTĘPNY|NÄCHSTE|SIGUIENTE
GOOD MORNING|DZIEŃ DOBRY|GUTEN MORGEN|BUENOS DÍAS
GOOD AFTERNOON|DZIEŃ DOBRY|GUTEN TAG|BUENAS TARDES
GOOD EVENING|DOBRY WIECZÓR|GUTEN ABEND|BUENAS NOCHES
DAY STREAK|DNI Z RZĘDU|TAGE STREAK|DÍAS SEGUIDOS
THIS WEEK|TEN TYDZIEŃ|DIESE WOCHE|ESTA SEMANA
OF {0}|Z {0}|VON {0}|DE {0}
NEXT UP|NASTĘPNY|ALS NÄCHSTES|SIGUIENTE
Freestyle|Freestyle|Freestyle|Libre
Build your own session|Zbuduj własny trening|Stell dein eigenes Training zusammen|Crea tu propia sesión
{0} exercises · ~{1} min|{0} ćwiczeń · ~{1} min|{0} Übungen · ~{1} Min|{0} ejercicios · ~{1} min
Muscle heat · this week|Mapa mięśni · ten tydzień|Muskel-Heatmap · diese Woche|Calor muscular · esta semana
{0} SETS|{0} SERII|{0} SÄTZE|{0} SERIES
COLD|ZIMNO|KALT|FRÍO
ON FIRE|W OGNIU|ON FIRE|EN LLAMAS
ROUTINES|PLANY|ROUTINEN|RUTINAS
EXERCISES|ĆWICZENIA|ÜBUNGEN|EJERCICIOS
BODY & PHOTOS|CIAŁO I ZDJĘCIA|KÖRPER & FOTOS|CUERPO Y FOTOS
PLAN GENERATOR|GENERATOR PLANU|PLAN-GENERATOR|GENERADOR DE PLAN
HISTORY|HISTORIA|VERLAUF|HISTORIAL
Log more sessions to see a chart|Zapisz więcej treningów, by zobaczyć wykres|Logge mehr Einheiten für ein Diagramm|Registra más sesiones para ver un gráfico
Monday|Poniedziałek|Montag|Lunes
Tuesday|Wtorek|Dienstag|Martes
Wednesday|Środa|Mittwoch|Miércoles
Thursday|Czwartek|Donnerstag|Jueves
Friday|Piątek|Freitag|Viernes
Saturday|Sobota|Samstag|Sábado
Sunday|Niedziela|Sonntag|Domingo
NEW WORKOUT FOR THIS DAY|NOWY TRENING NA TEN DZIEŃ|NEUES TRAINING FÜR DIESEN TAG|NUEVO ENTRENO PARA ESTE DÍA
REST DAY|DZIEŃ ODPOCZYNKU|RUHETAG|DÍA DE DESCANSO
Week plan|Plan tygodnia|Wochenplan|Plan semanal
WEEK PLAN|PLAN TYGODNIA|WOCHENPLAN|PLAN SEMANAL
PROGRAM WEEK {0}|TYDZIEŃ PROGRAMU {0}|PROGRAMMWOCHE {0}|SEMANA {0} DEL PROGRAMA
DELOAD|ROZTRENOWANIE|DELOAD|DESCARGA
Deload week every|Tydzień roztrenowania co|Deload-Woche alle|Semana de descarga cada
Off|Wył.|Aus|No
{0} weeks|{0} tyg.|{0} Wochen|{0} semanas
Weights go up automatically each time you hit all reps. Miss twice → 10% back-off. Deload weeks use 60% weight and half the sets.|Ciężary rosną automatycznie, gdy zrobisz wszystkie powtórzenia. Dwa razy nie wyjdzie → 10% mniej. W tygodniu roztrenowania 60% ciężaru i połowa serii.|Gewichte steigen automatisch, wenn du alle Wdh. schaffst. Zweimal verfehlt → 10 % runter. Deload-Wochen: 60 % Gewicht, halbe Sätze.|El peso sube solo cuando completas todas las reps. Si fallas dos veces → 10 % menos. En descarga: 60 % del peso y la mitad de series.
{0} exercises · {1} sets|{0} ćwiczeń · {1} serii|{0} Übungen · {1} Sätze|{0} ejercicios · {1} series
Planned sets per muscle|Zaplanowane serie na mięsień|Geplante Sätze pro Muskel|Series planificadas por músculo
Orange = under 8 sets/week. Aim for 10–20 for growth.|Pomarańczowy = mniej niż 8 serii/tydz. Na wzrost celuj w 10–20.|Orange = unter 8 Sätze/Woche. Für Wachstum 10–20 anpeilen.|Naranja = menos de 8 series/semana. Para crecer apunta a 10–20.
No week plan yet. Pick a workout for each day and IRONPULSE fills in your weights.|Brak planu tygodnia. Wybierz trening na każdy dzień, a IRONPULSE uzupełni ciężary.|Noch kein Wochenplan. Wähle ein Training pro Tag und IRONPULSE trägt deine Gewichte ein.|Aún no hay plan semanal. Elige un entreno por día e IRONPULSE rellena tus pesos.
PLAN MY WEEK|ZAPLANUJ TYDZIEŃ|WOCHE PLANEN|PLANIFICAR SEMANA
DONE FOR TODAY|NA DZIŚ GOTOWE|FÜR HEUTE ERLEDIGT|HECHO POR HOY
Great work. Eat, hydrate, sleep.|Świetna robota. Jedz, pij, śpij.|Starke Arbeit. Essen, trinken, schlafen.|Buen trabajo. Come, hidrátate, duerme.
Recover: light walk, stretching, 8h sleep.|Regeneracja: spacer, rozciąganie, 8 h snu.|Erholung: Spaziergang, Dehnen, 8 h Schlaf.|Recupera: paseo suave, estiramientos, 8 h de sueño.
DELOAD WEEK: 60% weight, half the sets|TYDZIEŃ ROZTRENOWANIA: 60% ciężaru, połowa serii|DELOAD-WOCHE: 60 % Gewicht, halbe Sätze|SEMANA DE DESCARGA: 60 % del peso, mitad de series
TODAY|DZIŚ|HEUTE|HOY
PROGRAM|PROGRAM|PROGRAMM|PROGRAMA
WEEK {0}|TYDZIEŃ {0}|WOCHE {0}|SEMANA {0}
No deload weeks|Bez roztrenowania|Keine Deload-Wochen|Sin semanas de descarga
Deload week now|Teraz roztrenowanie|Jetzt Deload-Woche|Ahora semana de descarga
Deload in {0} weeks|Roztrenowanie za {0} tyg.|Deload in {0} Wochen|Descarga en {0} semanas
FREE WORKOUT|WOLNY TRENING|FREIES TRAINING|ENTRENO LIBRE
Weight|Ciężar|Gewicht|Peso
auto|auto|auto|auto
+/week|+/tydz.|+/Woche|+/semana
INCREASE PER WORKOUT|PRZYROST NA TRENING|STEIGERUNG PRO TRAINING|AUMENTO POR ENTRENO
per workout|na trening|pro Training|por entreno
Default: {0}|Domyślnie: {0}|Standard: {0}|Por defecto: {0}
Added every time you hit all target reps. Leave empty to use the default.|Dodawane za każdym razem, gdy zrobisz wszystkie powtórzenia. Zostaw puste, by użyć domyślnego.|Wird jedes Mal addiert, wenn du alle Ziel-Wdh. schaffst. Leer lassen für Standard.|Se suma cada vez que completas todas las reps. Déjalo vacío para usar el valor por defecto.
Use default|Użyj domyślnego|Standard verwenden|Usar por defecto
Weight increase…|Przyrost ciężaru…|Gewichtssteigerung…|Aumento de peso…
Add warm-up sets|Dodaj serie rozgrzewkowe|Aufwärmsätze hinzufügen|Añadir series de calentamiento
Deload week: no increase this time|Roztrenowanie: tym razem bez przyrostu|Deload-Woche: diesmal keine Steigerung|Semana de descarga: sin aumento esta vez
Hit {0}×{1} → +{2} next time|Zrób {0}×{1} → następnym razem +{2}|Schaffe {0}×{1} → nächstes Mal +{2}|Haz {0}×{1} → la próxima vez +{2}
Increase per workout · upper body|Przyrost na trening · góra ciała|Steigerung pro Training · Oberkörper|Aumento por entreno · tren superior
Increase per workout · legs|Przyrost na trening · nogi|Steigerung pro Training · Beine|Aumento por entreno · piernas
Default for every exercise. Change per exercise in routines.|Domyślnie dla każdego ćwiczenia. Zmień dla ćwiczenia w planach.|Standard für jede Übung. Pro Übung in Routinen änderbar.|Por defecto para cada ejercicio. Cámbialo por ejercicio en las rutinas.
Back up all data|Kopia zapasowa danych|Alle Daten sichern|Copia de seguridad
Save a backup file (Drive, email…) to restore after reinstalling|Zapisz plik kopii (Dysk, e-mail…), by przywrócić po reinstalacji|Sicherungsdatei speichern (Drive, E-Mail…), um nach Neuinstallation wiederherzustellen|Guarda un archivo (Drive, email…) para restaurar tras reinstalar
Restore backup|Przywróć kopię|Sicherung wiederherstellen|Restaurar copia
Replace everything with this backup?|Zastąpić wszystko tą kopią?|Alles durch diese Sicherung ersetzen?|¿Reemplazar todo con esta copia?
Backup restored ✓|Kopia przywrócona ✓|Sicherung wiederhergestellt ✓|Copia restaurada ✓
That file is not an IRONPULSE backup|To nie jest kopia IRONPULSE|Das ist keine IRONPULSE-Sicherung|Ese archivo no es una copia de IRONPULSE
Training days|Dni treningowe|Trainingstage|Días de entrenamiento
Tap a muscle · swipe to rotate|Dotknij mięśnia · przesuń, by obrócić|Muskel antippen · wischen zum Drehen|Toca un músculo · desliza para girar
FRONT|PRZÓD|VORNE|FRENTE
BACK|TYŁ|HINTEN|ESPALDA
No sets completed|Brak ukończonych serii|Keine Sätze abgeschlossen|No hay series completadas
Discard this workout?|Odrzucić ten trening?|Dieses Training verwerfen?|¿Descartar este entrenamiento?
Keep going|Kontynuuj|Weitermachen|Seguir
Discard|Odrzuć|Verwerfen|Descartar
Workout name|Nazwa treningu|Trainingsname|Nombre del entrenamiento
Save|Zapisz|Speichern|Guardar
FINISH|KONIEC|FERTIG|TERMINAR
ADD EXERCISE|DODAJ ĆWICZENIE|ÜBUNG HINZUFÜGEN|AÑADIR EJERCICIO
Cancel workout|Anuluj trening|Training abbrechen|Cancelar entrenamiento
REST|PRZERWA|PAUSE|DESCANSO
Breathe. Next set loading…|Oddychaj. Następna seria się ładuje…|Atmen. Nächster Satz lädt…|Respira. Siguiente serie cargando…
SKIP|POMIŃ|ÜBERSPRINGEN|SALTAR
NEW PR!|NOWY REKORD!|NEUER PR!|¡NUEVO RÉCORD!
SUPERSET|SUPERSERIA|SUPERSATZ|SUPERSERIE
Plate calculator|Kalkulator talerzy|Scheibenrechner|Calculadora de discos
Unlink superset|Rozłącz superserię|Supersatz trennen|Desvincular superserie
Superset with next|Superseria z następnym|Supersatz mit nächster|Superserie con el siguiente
Move up|Przesuń wyżej|Nach oben|Subir
Remove exercise|Usuń ćwiczenie|Übung entfernen|Quitar ejercicio
Plateau: {0}|Zastój: {0}|Plateau: {0}|Estancamiento: {0}
Notes…|Notatki…|Notizen…|Notas…
SET|SERIA|SATZ|SERIE
PREVIOUS|POPRZEDNIO|VORHER|ANTERIOR
REPS|POWT.|WDH.|REPS
ADD SET|DODAJ SERIĘ|SATZ HINZUFÜGEN|AÑADIR SERIE
PLATE CALCULATOR|KALKULATOR TALERZY|SCHEIBENRECHNER|CALCULADORA DE DISCOS
Target|Cel|Ziel|Objetivo
Just the bar|Sam gryf|Nur die Stange|Solo la barra
EACH SIDE: {0}|NA STRONĘ: {0}|PRO SEITE: {0}|POR LADO: {0}
Closest load: {0}|Najbliższy ciężar: {0}|Nächste Last: {0}|Carga más cercana: {0}
Workout complete|Trening ukończony|Training abgeschlossen|Entrenamiento completado
SHARE TO STORY|UDOSTĘPNIJ RELACJĘ|IN STORY TEILEN|COMPARTIR EN HISTORIA
DONE|GOTOWE|FERTIG|LISTO
MOVED|PODNIESIONE|BEWEGT|LEVANTADOS
MIN|MIN|MIN|MIN
SETS|SERIE|SÄTZE|SERIES
PRS|REKORDY|PRS|RÉCORDS
{0} DAY STREAK|{0} DNI Z RZĘDU|{0} TAGE STREAK|{0} DÍAS SEGUIDOS
Just crushed {0} on IRONPULSE ⚡|Właśnie zmiażdżyłem {0} w IRONPULSE ⚡|Gerade {0} in IRONPULSE zerlegt ⚡|Acabo de arrasar con {0} en IRONPULSE ⚡
Add exercise|Dodaj ćwiczenie|Übung hinzufügen|Añadir ejercicio
Exercises|Ćwiczenia|Übungen|Ejercicios
Search {0} exercises|Szukaj w {0} ćwiczeniach|{0} Übungen durchsuchen|Buscar en {0} ejercicios
CUSTOM|WŁASNE|EIGENE|PROPIO
CUSTOM EXERCISE|WŁASNE ĆWICZENIE|EIGENE ÜBUNG|EJERCICIO PROPIO
Name|Nazwa|Name|Nombre
Main muscle|Główny mięsień|Hauptmuskel|Músculo principal
Equipment|Sprzęt|Ausrüstung|Equipo
Create|Utwórz|Erstellen|Crear
custom|własne|eigene|propio
Detected: {0}|Wykryto: {0}|Erkannt: {0}|Detectado: {0}
DID YOU MEAN?|CZY CHODZI O?|MEINST DU?|¿QUISISTE DECIR?
We found this exercise in the library:|Znaleźliśmy to ćwiczenie w bibliotece:|Wir haben diese Übung in der Bibliothek gefunden:|Encontramos este ejercicio en la biblioteca:
USE THIS ONE|UŻYJ TEGO|DIESE NEHMEN|USAR ESTE
Add "{0}" as custom|Dodaj „{0}” jako własne|„{0}“ als eigene hinzufügen|Añadir «{0}» como propio
Target muscles|Mięśnie docelowe|Zielmuskeln|Músculos objetivo
MAIN|GŁÓWNE|HAUPT|PRINCIPAL
ALSO WORKS|POMOCNICZE|AUCH|TAMBIÉN
Form tips|Wskazówki techniczne|Technik-Tipps|Consejos de técnica
Control the lowering phase (2–3 s).|Kontroluj fazę opuszczania (2–3 s).|Kontrolliere die Absenkphase (2–3 s).|Controla la fase de bajada (2–3 s).
Stop 1–2 reps before form breaks down.|Kończ 1–2 powtórzenia przed załamaniem techniki.|Hör 1–2 Wdh. vor dem Technikverlust auf.|Para 1–2 reps antes de perder la técnica.
Estimated 1RM|Szacowany 1RM|Geschätztes 1RM|1RM estimado
Personal records|Rekordy osobiste|Persönliche Rekorde|Récords personales
Heaviest|Najcięższy|Schwerster|Más pesado
Most reps|Najwięcej powtórzeń|Meiste Wdh.|Más reps
Best volume|Najlepsza objętość|Bestes Volumen|Mejor volumen
Best 1RM|Najlepszy 1RM|Bestes 1RM|Mejor 1RM
Heaviest weight|Największy ciężar|Höchstes Gewicht|Mayor peso
GENERATE PLAN|GENERUJ PLAN|PLAN ERSTELLEN|GENERAR PLAN
NEW|NOWY|NEU|NUEVO
New Routine|Nowy plan|Neue Routine|Nueva rutina
No routines yet — generate a plan or build your own.|Brak planów — wygeneruj plan lub zbuduj własny.|Noch keine Routinen — erstelle einen Plan oder bau deine eigene.|Aún no hay rutinas — genera un plan o crea la tuya.
Edit routine|Edytuj plan|Routine bearbeiten|Editar rutina
sets|serie|Sätze|series
{0} sets|{0} serii|{0} Sätze|{0} series
1 set|1 seria|1 Satz|1 serie
reps|powt.|Wdh.|reps
SAVE ROUTINE|ZAPISZ PLAN|ROUTINE SPEICHERN|GUARDAR RUTINA
Plan generator|Generator planu|Plan-Generator|Generador de plan
Goal|Cel|Ziel|Objetivo
Strength|Siła|Kraft|Fuerza
Muscle|Masa|Muskeln|Músculo
Fat loss|Redukcja|Fettabbau|Pérdida de grasa
Full gym|Pełna siłownia|Volles Studio|Gimnasio completo
Dumbbells|Hantle|Kurzhanteln|Mancuernas
Bodyweight|Masa ciała|Körpergewicht|Peso corporal
DAYS PER WEEK: {0}|DNI W TYGODNIU: {0}|TAGE PRO WOCHE: {0}|DÍAS POR SEMANA: {0}
Split: FULL BODY|Podział: FBW|Split: GANZKÖRPER|División: CUERPO COMPLETO
Split: UPPER / LOWER|Podział: GÓRA / DÓŁ|Split: OBER / UNTER|División: SUPERIOR / INFERIOR
Split: PUSH / PULL / LEGS|Podział: PUSH / PULL / NOGI|Split: PUSH / PULL / BEINE|División: EMPUJE / TIRÓN / PIERNA
DAY {0}|DZIEŃ {0}|TAG {0}|DÍA {0}
SAVE PLAN|ZAPISZ PLAN|PLAN SPEICHERN|GUARDAR PLAN
Replace your current routines with this plan?|Zastąpić obecne plany tym planem?|Aktuelle Routinen durch diesen Plan ersetzen?|¿Reemplazar tus rutinas actuales con este plan?
Add to them|Dodaj do nich|Hinzufügen|Añadir
Replace|Zastąp|Ersetzen|Reemplazar
Push|Push|Push|Empuje
Pull|Pull|Pull|Tirón
Upper|Góra|Oberkörper|Superior
Lower|Dół|Unterkörper|Inferior
Full Body|FBW|Ganzkörper|Cuerpo completo
PROGRESS|POSTĘPY|FORTSCHRITT|PROGRESO
BODY|CIAŁO|KÖRPER|CUERPO
OVERVIEW|PRZEGLĄD|ÜBERSICHT|RESUMEN
LIFTS|BOJE|LIFTS|LEVANTAMIENTOS
PR BOARD|REKORDY|PR-TAFEL|RÉCORDS
Workouts|Treningi|Trainings|Entrenos
{0} lifted|{0} podniesione|{0} bewegt|{0} levantados
Best streak|Najdłuższa seria|Beste Serie|Mejor racha
Weekly volume ({0})|Objętość tygodniowa ({0})|Wochenvolumen ({0})|Volumen semanal ({0})
NOW|TERAZ|JETZT|AHORA
Muscle balance · 4 weeks|Balans mięśni · 4 tygodnie|Muskelbalance · 4 Wochen|Equilibrio muscular · 4 semanas
Sets per muscle · this week|Serie na mięsień · ten tydzień|Sätze pro Muskel · diese Woche|Series por músculo · esta semana
No sets this week yet. Go train!|Brak serii w tym tygodniu. Do roboty!|Diese Woche noch keine Sätze. Ab ins Training!|Aún no hay series esta semana. ¡A entrenar!
Aim for 10–20 hard sets per muscle per week.|Celuj w 10–20 ciężkich serii na mięsień tygodniowo.|Ziel: 10–20 harte Sätze pro Muskel und Woche.|Apunta a 10–20 series duras por músculo por semana.
Muscle heatmap|Mapa mięśni|Muskel-Heatmap|Mapa de calor muscular
Training calendar|Kalendarz treningów|Trainingskalender|Calendario de entrenamiento
Finish a workout to track lifts|Ukończ trening, by śledzić boje|Beende ein Training, um Lifts zu verfolgen|Termina un entrenamiento para seguir tus levantamientos
ESTIMATED 1RM|SZACOWANY 1RM|GESCHÄTZTES 1RM|1RM ESTIMADO
Top set weight|Ciężar najlepszej serii|Gewicht Topsatz|Peso de la mejor serie
Plateau detected. {0}|Wykryto zastój. {0}|Plateau erkannt. {0}|Estancamiento detectado. {0}
Your PRs will show up here|Tu pojawią się Twoje rekordy|Hier erscheinen deine PRs|Aquí aparecerán tus récords
Body & photos|Ciało i zdjęcia|Körper & Fotos|Cuerpo y fotos
MEASUREMENTS|POMIARY|MASSE|MEDIDAS
PHOTOS|ZDJĘCIA|FOTOS|FOTOS
LOG MEASUREMENTS|ZAPISZ POMIARY|MASSE EINTRAGEN|REGISTRAR MEDIDAS
weight|waga|Gewicht|peso
arms|ramiona|Arme|brazos
chest|klatka|Brust|pecho
waist|talia|Taille|cintura
legs|uda|Beine|piernas
LOG TODAY|ZAPISZ DZIŚ|HEUTE EINTRAGEN|REGISTRAR HOY
CAMERA|APARAT|KAMERA|CÁMARA
GALLERY|GALERIA|GALERIE|GALERÍA
Add at least 2 photos to unlock the before/after slider. Same pose, same light, every 2–4 weeks.|Dodaj co najmniej 2 zdjęcia, by odblokować porównanie przed/po. Ta sama poza i światło co 2–4 tygodnie.|Füge mindestens 2 Fotos hinzu, um den Vorher/Nachher-Slider freizuschalten. Gleiche Pose, gleiches Licht, alle 2–4 Wochen.|Añade al menos 2 fotos para desbloquear el comparador antes/después. Misma pose y luz cada 2–4 semanas.
Before / after|Przed / po|Vorher / Nachher|Antes / después
BEFORE|PRZED|VORHER|ANTES
AFTER|PO|NACHHER|DESPUÉS
Long-press a photo below to set BEFORE, tap to set AFTER|Przytrzymaj zdjęcie, by ustawić PRZED, dotknij, by ustawić PO|Foto lange drücken für VORHER, tippen für NACHHER|Mantén pulsada una foto para ANTES, toca para DESPUÉS
Timeline|Oś czasu|Zeitleiste|Cronología
{0} days ago|{0} dni temu|vor {0} Tagen|hace {0} días
SQUAD|EKIPA|CREW|EQUIPO
OFFLINE DEMO|DEMO OFFLINE|OFFLINE-DEMO|DEMO SIN CONEXIÓN
FEED|AKTYWNOŚĆ|FEED|NOVEDADES
LEADERBOARD|RANKING|RANGLISTE|CLASIFICACIÓN
FRIENDS|ZNAJOMI|FREUNDE|AMIGOS
You|Ty|Du|Tú
Weekly volume|Objętość tygodnia|Wochenvolumen|Volumen semanal
Streak|Seria|Serie|Racha
Bench|Ławka|Bankdrücken|Banca
Squat|Przysiad|Kniebeuge|Sentadilla
Deadlift|Martwy ciąg|Kreuzheben|Peso muerto
{0} days|{0} dni|{0} Tage|{0} días
ADD FRIEND|DODAJ ZNAJOMEGO|FREUND HINZUFÜGEN|AÑADIR AMIGO
Add|Dodaj|Hinzufügen|Añadir
Friends are simulated on-device until a sync server is connected.|Znajomi są symulowani na telefonie, dopóki nie zostanie podłączony serwer.|Freunde werden auf dem Gerät simuliert, bis ein Sync-Server verbunden ist.|Los amigos se simulan en el dispositivo hasta conectar un servidor.
🔥 {0} day streak · {1} this week|🔥 {0} dni z rzędu · {1} w tym tygodniu|🔥 {0} Tage Serie · {1} diese Woche|🔥 {0} días seguidos · {1} esta semana
Push Day|Dzień push|Push-Tag|Día de empuje
Leg Day 🦵|Dzień nóg 🦵|Beintag 🦵|Día de pierna 🦵
Pull Power|Moc pull|Pull Power|Poder de tirón
Upper Pump|Pompa góry|Oberkörper-Pump|Bombeo superior
Full Body Blast|FBW na full|Ganzkörper-Blast|Cuerpo completo a tope
Arms & Abs|Ręce i brzuch|Arme & Bauch|Brazos y abdomen
LEVEL|POZIOM|LEVEL|NIVEL
Total XP|Suma XP|Gesamt-XP|XP total
PRs|Rekordy|PRs|Récords
Rank ladder|Drabina rang|Rangleiter|Escalera de rangos
Monthly challenges|Wyzwania miesiąca|Monatliche Challenges|Retos mensuales
Achievements|Osiągnięcia|Erfolge|Logros
Exercise library|Biblioteka ćwiczeń|Übungsbibliothek|Biblioteca de ejercicios
Settings|Ustawienia|Einstellungen|Ajustes
Workout history|Historia treningów|Trainingsverlauf|Historial de entrenos
Rookie|Żółtodziób|Rookie|Novato
Iron|Żelazo|Eisen|Hierro
Steel|Stal|Stahl|Acero
Titan|Tytan|Titan|Titán
Legend|Legenda|Legende|Leyenda
Profile|Profil|Profil|Perfil
Display name|Nazwa|Anzeigename|Nombre visible
Weekly goal|Cel tygodniowy|Wochenziel|Objetivo semanal
{0} workouts|{0} treningów|{0} Trainings|{0} entrenos
Workout|Trening|Training|Entreno
Units|Jednostki|Einheiten|Unidades
Language|Język|Sprache|Idioma
Default rest timer|Domyślna przerwa|Standard-Pausentimer|Descanso por defecto
Timer sound|Dźwięk timera|Timer-Ton|Sonido del temporizador
Beep when rest is over|Sygnał po końcu przerwy|Piepton am Pausenende|Pitido al terminar el descanso
Haptics|Wibracje|Haptik|Vibración
Vibrate on rest end and PRs|Wibruj po przerwie i przy rekordach|Vibration bei Pausenende und PRs|Vibrar al acabar el descanso y en récords
Connections|Połączenia|Verbindungen|Conexiones
Health Connect / Google Fit|Health Connect / Google Fit|Health Connect / Google Fit|Health Connect / Google Fit
Coming soon: needs Health Connect setup. Toggle saved only.|Wkrótce: wymaga konfiguracji Health Connect. Zapisuje tylko ustawienie.|Demnächst: benötigt Health-Connect-Einrichtung. Nur Schalter gespeichert.|Próximamente: requiere configurar Health Connect. Solo se guarda el ajuste.
Smartwatch (Wear OS)|Smartwatch (Wear OS)|Smartwatch (Wear OS)|Reloj (Wear OS)
Coming soon: companion app not built yet. Toggle saved only.|Wkrótce: aplikacja na zegarek jeszcze nie powstała. Zapisuje tylko ustawienie.|Demnächst: Uhr-App noch nicht gebaut. Nur Schalter gespeichert.|Próximamente: la app del reloj aún no existe. Solo se guarda el ajuste.
Home screen widget|Widżet na ekranie głównym|Startbildschirm-Widget|Widget de inicio
Long-press your home screen → Widgets → IRONPULSE|Przytrzymaj ekran główny → Widżety → IRONPULSE|Startbildschirm lange drücken → Widgets → IRONPULSE|Mantén pulsado el inicio → Widgets → IRONPULSE
ADD|DODAJ|HINZUFÜGEN|AÑADIR
Data|Dane|Daten|Datos
Export CSV|Eksport CSV|CSV exportieren|Exportar CSV
All sets, works offline|Wszystkie serie, działa offline|Alle Sätze, funktioniert offline|Todas las series, funciona sin conexión
Load demo data|Wczytaj dane demo|Demodaten laden|Cargar datos de demo
Replace everything with demo data?|Zastąpić wszystko danymi demo?|Alles durch Demodaten ersetzen?|¿Reemplazar todo con datos de demo?
Reset all data|Usuń wszystkie dane|Alle Daten löschen|Borrar todos los datos
Delete all workouts, routines, measurements and photos?|Usunąć wszystkie treningi, plany, pomiary i zdjęcia?|Alle Trainings, Routinen, Maße und Fotos löschen?|¿Borrar todos los entrenos, rutinas, medidas y fotos?
Cancel|Anuluj|Abbrechen|Cancelar
Yes|Tak|Ja|Sí
IRONPULSE v1.3.3 · data stays on your device|IRONPULSE v1.3.3 · dane zostają na telefonie|IRONPULSE v1.3.3 · Daten bleiben auf dem Gerät|IRONPULSE v1.3.3 · los datos se quedan en tu móvil
No workouts yet|Brak treningów|Noch keine Trainings|Aún no hay entrenos
Delete workout?|Usunąć trening?|Training löschen?|¿Borrar entrenamiento?
Delete|Usuń|Löschen|Borrar
SHARE|UDOSTĘPNIJ|TEILEN|COMPARTIR
DELOAD WEEK: {0}. Cut weight ~40% and sets by half this week, then come back stronger.|TYDZIEŃ ROZTRENOWANIA: {0}. Zmniejsz ciężar o ~40% i serie o połowę, potem wróć silniejszy.|DELOAD-WOCHE: {0}. Gewicht um ~40 % und Sätze halbieren, dann stärker zurückkommen.|SEMANA DE DESCARGA: {0}. Baja el peso ~40 % y las series a la mitad, luego vuelve más fuerte.
{0} hard weeks in a row|{0} ciężkich tygodni z rzędu|{0} harte Wochen am Stück|{0} semanas duras seguidas
{0} lifts stalled|{0} bojów stoi w miejscu|{0} Lifts stagnieren|{0} levantamientos estancados
PLATEAU on {0}. {1}|ZASTÓJ w {0}. {1}|PLATEAU bei {0}. {1}|ESTANCAMIENTO en {0}. {1}
Switch rep range for 3 weeks (e.g. 5×5 → 3×10).|Zmień zakres powtórzeń na 3 tygodnie (np. 5×5 → 3×10).|Wechsle 3 Wochen den Wdh.-Bereich (z. B. 5×5 → 3×10).|Cambia el rango de reps 3 semanas (p. ej. 5×5 → 3×10).
Add a paused or tempo variation to fix the weak point.|Dodaj wersję z pauzą lub tempem, by poprawić słaby punkt.|Füge eine Pausen- oder Tempovariante für den Schwachpunkt hinzu.|Añade una variante con pausa o tempo para el punto débil.
Sleep 8h and eat enough protein (1.6–2.2 g/kg).|Śpij 8 h i jedz dość białka (1,6–2,2 g/kg).|Schlafe 8 h und iss genug Protein (1,6–2,2 g/kg).|Duerme 8 h y come suficiente proteína (1,6–2,2 g/kg).
Drop the weight 10% and rebuild with perfect form.|Zrzuć 10% ciężaru i odbuduj z idealną techniką.|Reduziere das Gewicht um 10 % und baue mit perfekter Technik neu auf.|Baja el peso un 10 % y reconstruye con técnica perfecta.
Add one extra hard set per week for this muscle.|Dodaj jedną ciężką serię tygodniowo na ten mięsień.|Füge pro Woche einen harten Satz für diesen Muskel hinzu.|Añade una serie dura extra por semana para este músculo.
Last time {0} → try {1} today|Ostatnio {0} → dziś spróbuj {1}|Letztes Mal {0} → heute {1} versuchen|La última vez {0} → hoy prueba {1}
Last time {0} reps → go for {1} today|Ostatnio {0} powt. → dziś celuj w {1}|Letztes Mal {0} Wdh. → heute {1}|La última vez {0} reps → hoy ve a por {1}
Last time {0} (RPE {1}) → repeat it with cleaner reps|Ostatnio {0} (RPE {1}) → powtórz z czystszą techniką|Letztes Mal {0} (RPE {1}) → mit saubereren Wdh. wiederholen|La última vez {0} (RPE {1}) → repítelo con reps más limpias
Move {0} {1}|Podnieś {0} {1}|Bewege {0} {1}|Levanta {0} {1}
Train {0} days|Trenuj {0} dni|Trainiere {0} Tage|Entrena {0} días
Hit {0} PRs|Pobij {0} rekordy|Knacke {0} PRs|Logra {0} récords
Complete {0} sets|Zrób {0} serii|Schaffe {0} Sätze|Completa {0} series
First Rep|Pierwsze powtórzenie|Erste Wiederholung|Primera rep
Finish your first workout|Ukończ pierwszy trening|Beende dein erstes Training|Termina tu primer entreno
Regular|Stały bywalec|Stammgast|Habitual
Grinder|Harujący|Malocher|Currante
Centurion|Centurion|Zenturio|Centurión
{0} workouts done|{0} treningów|{0} Trainings|{0} entrenos
100kg Bench Club|Klub 100 kg na ławce|100-kg-Bankdrück-Club|Club 100 kg en banca
Bench 100 kg|Wyciśnij 100 kg|100 kg Bankdrücken|Banca 100 kg
140kg Squat Club|Klub 140 kg w przysiadzie|140-kg-Kniebeugen-Club|Club 140 kg en sentadilla
Squat 140 kg|Przysiad 140 kg|140 kg Kniebeuge|Sentadilla 140 kg
180kg Deadlift Club|Klub 180 kg w martwym|180-kg-Kreuzheben-Club|Club 180 kg en peso muerto
Deadlift 180 kg|Martwy ciąg 180 kg|180 kg Kreuzheben|Peso muerto 180 kg
On Fire|W ogniu|On Fire|En llamas
7-day streak|7 dni z rzędu|7-Tage-Serie|Racha de 7 días
30-Day Streak|30 dni z rzędu|30-Tage-Serie|Racha de 30 días
Keep it alive for 30 days|Utrzymaj serię 30 dni|Halte sie 30 Tage am Leben|Mantenla 30 días
PR Hunter|Łowca rekordów|PR-Jäger|Cazador de récords
Hit 10 personal records|Pobij 10 rekordów|Knacke 10 persönliche Rekorde|Logra 10 récords personales
Ten Tonner|Dziesięciotonowiec|Zehntonner|Diez toneladas
10,000 kg in one workout|10 000 kg w jednym treningu|10.000 kg in einem Training|10.000 kg en un entreno
Early Bird|Ranny ptaszek|Frühaufsteher|Madrugador
Train before 7 AM|Trenuj przed 7:00|Trainiere vor 7 Uhr|Entrena antes de las 7
Night Owl|Nocny marek|Nachteule|Búho nocturno
Train after 10 PM|Trenuj po 22:00|Trainiere nach 22 Uhr|Entrena después de las 22
Locked In|Pełne skupienie|Voll fokussiert|Concentrado
5 workouts in one week|5 treningów w tygodniu|5 Trainings in einer Woche|5 entrenos en una semana
''');
