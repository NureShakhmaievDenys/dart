from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / 'Звіт_ЛР2_Шахмаєв_ПЗПІ-23-10.docx'


def set_font(run, size=14, bold=False, italic=False, name='Times New Roman'):
    run.font.name = name
    run._element.rPr.rFonts.set(qn('w:eastAsia'), name)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic


def shade(paragraph, fill='F2F2F2'):
    p_pr = paragraph._p.get_or_add_pPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:fill'), fill)
    p_pr.append(shd)


def add_page_number(paragraph):
    field = OxmlElement('w:fldSimple')
    field.set(qn('w:instr'), 'PAGE')
    paragraph._p.append(field)


def paragraph(doc, text='', *, bold_lead=None, align=WD_ALIGN_PARAGRAPH.JUSTIFY):
    p = doc.add_paragraph()
    p.alignment = align
    p.paragraph_format.first_line_indent = Cm(1.25)
    p.paragraph_format.line_spacing = 1.5
    p.paragraph_format.space_after = Pt(6)
    if bold_lead and text.startswith(bold_lead):
        run = p.add_run(bold_lead)
        set_font(run, bold=True)
        run = p.add_run(text[len(bold_lead):])
        set_font(run)
    else:
        run = p.add_run(text)
        set_font(run)
    return p


def heading(doc, text, level=1):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT if level > 1 else WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(8)
    run = p.add_run(text)
    set_font(run, 14 if level > 1 else 15, bold=True)
    return p


def code_block(doc, text, caption):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.8)
    p.paragraph_format.right_indent = Cm(0.4)
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(4)
    shade(p)
    run = p.add_run(text)
    set_font(run, size=9, name='Consolas')
    cap = doc.add_paragraph()
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap.paragraph_format.space_after = Pt(8)
    run = cap.add_run(caption)
    set_font(run, size=11, italic=True)


def page_break(doc):
    doc.add_page_break()


def add_footer(section):
    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run('Програмування мовою Dart   ')
    set_font(run, size=10)
    add_page_number(p)


def build():
    doc = Document()
    section = doc.sections[0]
    section.top_margin = Cm(2)
    section.bottom_margin = Cm(2)
    section.left_margin = Cm(3)
    section.right_margin = Cm(1.5)
    add_footer(section)

    normal = doc.styles['Normal']
    normal.font.name = 'Times New Roman'
    normal._element.rPr.rFonts.set(qn('w:eastAsia'), 'Times New Roman')
    normal.font.size = Pt(14)

    # Title page.
    for _ in range(2):
        doc.add_paragraph()
    for line in ['ХАРКІВСЬКИЙ НАЦІОНАЛЬНИЙ', 'УНІВЕРСИТЕТ РАДІОЕЛЕКТРОНІКИ', 'Кафедра «Програмної інженерії»']:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        set_font(p.add_run(line), 14, bold=True)
    for _ in range(5):
        doc.add_paragraph()
    for line in ['Звіт', 'з лабораторної роботи №2', 'з дисципліни «Програмування мовою Dart»']:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        set_font(p.add_run(line), 16 if line == 'Звіт' else 14, bold=line == 'Звіт')
    for _ in range(5):
        doc.add_paragraph()
    table = doc.add_table(rows=1, cols=2)
    table.autofit = False
    table.columns[0].width = Cm(7.5)
    table.columns[1].width = Cm(7.5)
    left, right = table.rows[0].cells
    lp = left.paragraphs[0]
    lp.alignment = WD_ALIGN_PARAGRAPH.LEFT
    for line in ['Виконав:', 'ст. гр. ПЗПІ-23-10', 'Шахмаєв Д.О.']:
        r = lp.add_run(line + '\n')
        set_font(r, 14)
    rp = right.paragraphs[0]
    rp.alignment = WD_ALIGN_PARAGRAPH.LEFT
    for line in ['Перевірив:', 'асистент каф. ПІ', 'Баличев М. Д.']:
        r = rp.add_run(line + '\n')
        set_font(r, 14)
    for _ in range(5):
        doc.add_paragraph()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    set_font(p.add_run('Харків 2026'), 14)
    page_break(doc)

    heading(doc, '1 МЕТА РОБОТИ ТА ЗАВДАННЯ ЗА ВАРІАНТОМ')
    paragraph(doc, 'Метою лабораторної роботи є набуття навичок проєктування об’єктно-орієнтованої моделі предметної області засобами Dart: класів і конструкторів, ієрархій типів, домішок, методів розширення, узагальнень, записів і зіставлення зі зразком.')
    paragraph(doc, 'Варіант №7 — «Щоденник тренувань». Основна сутність предметної області: тренування, яке містить дату, вид активності, тривалість у хвилинах, дистанцію в кілометрах, пульс і самопочуття.')
    paragraph(doc, 'У межах роботи програму з лабораторної роботи №1 перероблено на бібліотеку класів. Вхідні CSV-подібні рядки перетворюються на об’єкти, а агрегація й формування звіту виконуються над колекціями цих об’єктів.')
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(0.8)
    p.paragraph_format.line_spacing = 1.5
    for i, item in enumerate([
        'створити незмінний клас Training та конструктори різних видів;',
        'реалізувати sealed-ієрархію режимів тренування й поліморфну поведінку;',
        'застосувати mixin з обмеженням on, extension, enum і generics;',
        'використати record, деструктуризацію та pattern matching з guard when;',
        'перевірити код командами dart format, dart analyze і dart fix --dry-run.',
    ], 1):
        run = p.add_run(f'{i}. {item}\n')
        set_font(run)
    page_break(doc)

    heading(doc, '2 ОСНОВНА ЧАСТИНА ОБҐРУНТУВАННЯ ПРИЙНЯТИХ РІШЕНЬ')
    heading(doc, '2.1 Структура програми та клас-сутність', 2)
    paragraph(doc, 'У каталозі bin розташовано лише точку входу. Каталог lib містить всю предметну логіку: клас Training, ієрархію TrainingMode, узагальнене сховище Repository, extension-методи, функції розбору та формування звіту. Такий розподіл дає змогу повторно використовувати модель у наступних лабораторних роботах.')
    paragraph(doc, 'Клас Training є незмінним: усі його поля оголошено final. Це запобігає появі об’єкта в частково зміненому або некоректному стані. Для оголошення полів використано первинний конструктор Dart 3.13. Він скорочує код порівняно зі звичайним генеративним конструктором, але не змінює створювану модель даних.')
    code_block(doc, "final class Training(\n  @override final String id, {\n  required final DateTime date,\n  required final String activity,\n  required final int durationMinutes,\n  required final double distanceKilometers,\n  required final int heartRate,\n  required final String wellbeing,\n  required final TrainingMode mode,\n}) implements Identifiable { ... }", 'Лістинг 1 — Первинний конструктор незмінного класу Training')
    paragraph(doc, 'Для представлення кількох обчислених показників функція calculateStatistics повертає record. У точці входу record деструктурується в окремі змінні count, totalMinutes, totalDistance та averageHeartRate.')
    page_break(doc)

    heading(doc, '2.2 Конструктори, розбір і рівність об’єктів', 2)
    paragraph(doc, 'Іменований конструктор Training.fromCsv замінює функцію розбору з попередньої лабораторної роботи. Він перевіряє кількість полів, безпечно перетворює числові значення та дату, створює об’єкт Training і виконує перевірку діапазонів значень. У разі некоректного рядка генерується FormatException, який обробляється на рівні пакета рядків без аварійного завершення програми.')
    code_block(doc, "factory Training.fromCsv(String line) {\n  final fields = line.split(';');\n  final date = DateTime.tryParse(fields[0]);\n  final duration = int.tryParse(fields[2]);\n  if (date == null || duration == null) {\n    throw const FormatException('Некоректні дані.');\n  }\n  return Training(...);\n}", 'Лістинг 2 — Скорочений фрагмент конструктора fromCsv')
    paragraph(doc, 'Фабричний конструктор Training.cached реалізує кешування. Якщо об’єкт із таким самим ідентифікатором уже створено, повертається наявний екземпляр. Для порівняння тренувань за вмістом перевизначено оператор == і властивість hashCode. Експеримент із Set підтвердив, що два різні об’єкти з однаковими полями зберігаються в множині як один елемент.')
    page_break(doc)

    heading(doc, '2.3 Ієрархія, домішка та перелічення', 2)
    paragraph(doc, 'Режим тренування подано sealed-класом TrainingMode. Від нього успадковуються RunningMode, SwimmingMode, CyclingMode та GeneralMode. Кожен підтип має власний коефіцієнт витрати калорій, а поліморфний метод estimateCalories обчислює витрати за тривалістю тренування.')
    code_block(doc, "sealed class TrainingMode {\n  const TrainingMode(this.label, this.caloriesPerMinute);\n  final String label;\n  final double caloriesPerMinute;\n  double estimateCalories(int minutes) => minutes * caloriesPerMinute;\n}\n\nfinal class RunningMode extends TrainingMode with ModeLabel {\n  const RunningMode() : super('біг', 10.0);\n}", 'Лістинг 3 — Sealed-ієрархія категорій тренування')
    paragraph(doc, 'Домішка ModeLabel має обмеження on TrainingMode. Воно гарантує, що домішку можна застосувати лише до підтипів TrainingMode, і водночас дає домішці доступ до полів label та caloriesPerMinute. Домішка підключена до RunningMode, SwimmingMode і CyclingMode. Успадкування для цієї поведінки не підходить, оскільки класи вже належать до однієї ієрархії та потребують лише додаткового способу представлення даних.')
    paragraph(doc, 'Перелічення WorkoutIntensity містить значення інтенсивності, поле minimumHeartRate, текстову назву та статичний метод fromHeartRate. Це забезпечує типобезпечне визначення інтенсивності без рядкових констант.')
    page_break(doc)

    heading(doc, '2.4 Узагальнення, extension і pattern matching', 2)
    paragraph(doc, 'Для зберігання сутностей застосовано узагальнений клас Repository<T extends Identifiable>. Обмеження T extends Identifiable гарантує, що будь-який об’єкт у сховищі має ідентифікатор id. Завдяки цьому методи add, findById та where не залежать від конкретного класу Training і можуть бути повторно використані для інших сутностей.')
    code_block(doc, "final class Repository<T extends Identifiable> {\n  final Map<String, T> _items = <String, T>{};\n  void add(T item) => _items[item.id] = item;\n  T? findById(String id) => _items[id];\n  Iterable<T> where(bool Function(T item) test) =>\n      _items.values.where(test);\n}", 'Лістинг 4 — Узагальнене сховище з обмеженням параметра типу')
    paragraph(doc, 'Extension TrainingDateExtension доповнює DateTime методами isoDate і daysUntil. Це полегшує формування звіту без створення допоміжного класу. Для визначення текстового опису категорії застосовано switch-вираз без default. У гілці RunningMode використано guard when: біг із пульсом від 150 ударів за хвилину визначається як інтенсивний.')
    code_block(doc, "return switch (mode) {\n  RunningMode() when training.heartRate >= 150 => 'інтенсивний біг',\n  RunningMode() => 'легкий біг',\n  SwimmingMode() => 'плавання',\n  CyclingMode() => 'велосипед',\n  GeneralMode() => 'загальне тренування',\n};", 'Лістинг 5 — Pattern matching із guard when')
    paragraph(doc, 'Під час експерименту з вичерпністю switch було тимчасово додано новий підтип TrainingMode без відповідної гілки у switch-виразі. Аналізатор повідомив про невичерпне зіставлення. Після додавання гілки помилка зникла. Такий механізм допомагає не пропустити обробку нового підтипу під час розвитку програми.')
    page_break(doc)

    heading(doc, '3 РЕЗУЛЬТАТИ ВИКОНАННЯ')
    heading(doc, '3.1 Перевірка інструментами', 2)
    paragraph(doc, 'Проєкт відформатовано командою dart format. Статичний аналіз виконано з рекомендованими правилами пакета lints. Команда dart analyze завершилася без помилок і зауважень. Команда dart fix --dry-run не запропонувала автоматичних виправлень.')
    code_block(doc, "$ dart analyze\nAnalyzing lab2...\nNo issues found!\n\n$ dart fix --dry-run\nComputing fixes in lab2 (dry run)...\nNothing to fix!", 'Лістинг 6 — Результат перевірки якості коду')
    heading(doc, '3.2 Робота програми', 2)
    paragraph(doc, 'Після запуску програма обробила 18 рядків. П’ятнадцять коректних тренувань додано до сховища, а три пошкоджені записи відхилено: з нечисловою тривалістю, недостатньою кількістю полів і некоректною датою. Звіт містить сумарну тривалість 767 хвилин, дистанцію 90,6 км, середній пульс 130,8 ударів за хвилину, інтенсивність та орієнтовні витрати калорій.')
    code_block(doc, "ЩОДЕННИК ТРЕНУВАНЬ - ЛР 2\nКоректних: 15; відхилених: 3\nТривалість: 767 хв\nДистанція: 90.6 км\nСередній пульс: 130.8\nУнікальних у Set: 1\nКешування підтверджено: так", 'Лістинг 7 — Фрагмент результату запуску програми')
    page_break(doc)

    heading(doc, '4 ВИСНОВКИ')
    paragraph(doc, 'У ході виконання лабораторної роботи №2 програму щоденника тренувань було перероблено на об’єктно-орієнтовану модель. Створено незмінний клас Training із первинним, іменованим та фабричним конструкторами, реалізовано коректне порівняння об’єктів за значенням і кешування екземплярів.')
    paragraph(doc, 'Було побудовано sealed-ієрархію режимів тренування, застосовано поліморфізм, домішку з обмеженням on, extension-метод для DateTime, enum із полями та методом, узагальнене сховище з обмеженням типу, records, деструктуризацію та pattern matching із guard when.')
    paragraph(doc, 'Програма безпечно обробляє коректні й пошкоджені вхідні дані, групує та агрегує тренування, розраховує статистичні показники і формує текстовий звіт. Код відформатовано та перевірено інструментами Dart; dart analyze не виявив зауважень, а dart fix --dry-run не запропонував змін. Мету лабораторної роботи досягнуто.')
    page_break(doc)

    heading(doc, 'ПЕРЕЛІК ВИКОРИСТАНИХ ДЖЕРЕЛ')
    sources = [
        'Dart language tour [Електронний ресурс]. Режим доступу: https://dart.dev/language',
        'Effective Dart [Електронний ресурс]. Режим доступу: https://dart.dev/effective-dart',
        'Classes in Dart [Електронний ресурс]. Режим доступу: https://dart.dev/language/classes',
        'Mixins in Dart [Електронний ресурс]. Режим доступу: https://dart.dev/language/mixins',
        'Generics in Dart [Електронний ресурс]. Режим доступу: https://dart.dev/language/generics',
        'Patterns and records in Dart [Електронний ресурс]. Режим доступу: https://dart.dev/language/patterns',
        'Методичні вказівки з дисципліни «Програмування мовою Dart». Харківський національний університет радіоелектроніки, 2026.',
    ]
    for index, source in enumerate(sources, 1):
        paragraph(doc, f'{index}. {source}', align=WD_ALIGN_PARAGRAPH.LEFT)

    doc.save(OUTPUT)
    print(OUTPUT)


if __name__ == '__main__':
    build()
