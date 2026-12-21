import '../models.dart';

/// Sample A1 content used until the Laravel API is ready.
/// The person checks all Somali text before launch.
final mockLevel = Level(
  id: 1,
  code: 'A1',
  title: 'Bilow',
  units: [
    Unit(
      id: 1,
      number: 1,
      title: 'Salaanta',
      grammarTip:
          'Ingiriisiga, "Hello" waxaa la isticmaalaa wakhti kasta. '
          '"Good morning" waxaa la yiraahdaa subaxdii oo keliya.',
      lessons: [
        _lesson(101, 1, 'Salaan', [
          _w(1, 'Hello', 'Haye', 'He-loo', 'Hello, Amina!', 'Haye, Amina!'),
          _w(
            2,
            'Good morning',
            'Subax wanaagsan',
            'Gud moor-ning',
            'Good morning, Hassan.',
            'Subax wanaagsan, Xasan.',
            true,
          ),
          _w(
            3,
            'Thank you',
            'Mahadsanid',
            'Taank yuu',
            'Thank you, Ali.',
            'Mahadsanid, Cali.',
            true,
          ),
          _w(4, 'Yes', 'Haa', 'Yes'),
          _w(5, 'No', 'Maya', 'Noo'),
        ]),
        _lesson(102, 1, 'Is barasho', [
          _w(6, 'Goodbye', 'Nabadgelyo', 'Gud-baay'),
          _w(7, 'Please', 'Fadlan', 'Pliis'),
          _w(
            8,
            'How are you?',
            'Sidee tahay?',
            'Haw aar yuu',
            'How are you, Fatima?',
            'Sidee tahay, Faadumo?',
            true,
          ),
          _w(
            9,
            'My name is',
            'Magacaygu waa',
            'Maay neem is',
            'My name is Yusuf.',
            'Magacaygu waa Yuusuf.',
            true,
          ),
          _w(
            10,
            'Good night',
            'Habeen wanaagsan',
            'Gud naayt',
            null,
            null,
            true,
          ),
        ]),
      ],
    ),
    Unit(
      id: 2,
      number: 2,
      title: 'Qoyska iyo saaxiibada',
      grammarTip:
          '"My" macnaheedu waa "-kayga / -tayda". '
          'Tusaale: "my mother" = "hooyaday".',
      lessons: [
        _lesson(201, 2, 'Qoyska', [
          _w(
            11,
            'Mother',
            'Hooyo',
            'Ma-dhar',
            'My mother is kind.',
            'Hooyaday waa qof naxariis badan.',
          ),
          _w(
            12,
            'Father',
            'Aabe',
            'Faa-dhar',
            'My father is tall.',
            'Aabahay waa nin dheer.',
          ),
          _w(
            13,
            'Brother',
            'Walaal (wiil)',
            'Bra-dhar',
            'Omar is my brother.',
            'Cumar waa walaalkay.',
          ),
          _w(
            14,
            'Sister',
            'Walaal (gabadh)',
            'Sis-tar',
            'Amina is my sister.',
            'Aamina waa walaashay.',
          ),
          _w(15, 'Child', 'Ilmo', 'Chaayld'),
        ]),
        _lesson(202, 2, 'Qoyska weyn', [
          _w(
            16,
            'Family',
            'Qoys',
            'Fa-mi-li',
            'I love my family.',
            'Waan jeclahay qoyskayga.',
          ),
          _w(17, 'Grandmother', 'Ayeeyo', 'Grand-ma-dhar'),
          _w(18, 'Grandfather', 'Awoowe', 'Grand-faa-dhar'),
          _w(19, 'Son', 'Wiil', 'San'),
          _w(20, 'Daughter', 'Gabadh', 'Doo-tar'),
        ]),
        _lesson(203, 2, 'Saaxiibada', [
          _w(
            21,
            'Friend',
            'Saaxiib',
            'Frend',
            'Hodan is my friend.',
            'Hodan waa saaxiibkay.',
          ),
          _w(22, 'Man', 'Nin', 'Maan'),
          _w(23, 'Woman', 'Naag', 'Wu-man'),
          _w(24, 'Boy', 'Wiil', 'Booy'),
          _w(25, 'Girl', 'Gabar', 'Geerl'),
        ]),
      ],
    ),
    Unit(
      id: 3,
      number: 3,
      title: 'Tirooyinka',
      grammarTip:
          'Tirooyinka Ingiriisiga waxay ka horreeyaan magaca: '
          '"two books" = "laba buug".',
      lessons: [
        _lesson(301, 3, '1 - 5', [
          _w(26, 'One', 'Kow', 'Wan'),
          _w(27, 'Two', 'Laba', 'Tuu'),
          _w(28, 'Three', 'Saddex', 'Thrii'),
          _w(29, 'Four', 'Afar', 'Foor'),
          _w(30, 'Five', 'Shan', 'Faayf'),
        ]),
        _lesson(302, 3, '6 - 10', [
          _w(31, 'Six', 'Lix', 'Siks'),
          _w(32, 'Seven', 'Toddoba', 'Se-ven'),
          _w(33, 'Eight', 'Siddeed', 'Eyt'),
          _w(34, 'Nine', 'Sagaal', 'Naayn'),
          _w(35, 'Ten', 'Toban', 'Ten'),
        ]),
      ],
    ),
    Unit(
      id: 4,
      number: 4,
      title: 'Midabada',
      lessons: [
        _lesson(401, 4, 'Midabada 1', [
          _w(36, 'Red', 'Casaan', 'Red'),
          _w(37, 'Blue', 'Buluug', 'Bluu'),
          _w(38, 'Green', 'Cagaar', 'Griin'),
          _w(39, 'White', 'Cad', 'Waayt'),
          _w(40, 'Black', 'Madow', 'Blaak'),
        ], premium: true),
      ],
    ),
  ],
);

Lesson _lesson(
  int id,
  int unitId,
  String title,
  List<WordItem> items, {
  bool premium = false,
}) => Lesson(
  id: id,
  unitId: unitId,
  title: title,
  items: items,
  isPremium: premium,
);

WordItem _w(
  int id,
  String en,
  String so,
  String pron, [
  String? ex,
  String? exSo,
  bool phrase = false,
]) => WordItem(
  id: id,
  english: en,
  somali: so,
  pronunciation: pron,
  example: ex,
  exampleSomali: exSo,
  isPhrase: phrase,
);
