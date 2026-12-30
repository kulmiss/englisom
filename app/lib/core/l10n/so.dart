/// Somali app texts in one place.
///
/// The admin can change each `_t` text in the panel ("App texts"), by its key.
/// The panel's list of keys is backend/resources/app-texts.json; after a
/// change here run `python3 tools/app_texts.py` (a test checks it).
class So {
  So._();

  /// Texts from the admin panel: key -> Somali.
  static Map<String, String> custom = const {};

  static String _t(String key, String text) {
    final mine = custom[key];
    return mine == null || mine.trim().isEmpty ? text : mine;
  }

  static String get appName => _t('appName', 'EngliSom');

  // Tabs
  static String get tabHome => _t('tabHome', 'Guriga');
  static String get tabReview => _t('tabReview', 'Dib u eeg');
  static String get tabWords => _t('tabWords', 'Erayada');
  static String get tabShop => _t('tabShop', 'Dukaan');
  static String get tabProfile => _t('tabProfile', 'Akoon');

  // Common
  static String get comingSoon => _t('comingSoon', 'Dhowaan ayuu imanayaa');
  static String get continueBtn => _t('continueBtn', 'Sii wad');
  static String get check => _t('check', 'Hubi');
  static String get start => _t('start', 'Bilow');

  // Home
  static String get level => _t('level', 'A1');
  static String get unit => _t('unit', 'Cutubka');
  static String get grammarTip => _t('grammarTip', 'Talo naxwe');
  static String get locked => _t('locked', 'Casharkan wali waa xiran yahay');
  static String get lockedHint =>
      _t('lockedHint', 'Marka hore dhammee casharka ka horreeya.');
  static String get premiumLesson =>
      _t('premiumLesson', 'Casharkan waa EngliSom Plus');
  static String get premiumLessonHint => _t(
    'premiumLessonHint',
    'Cashar gaar ah. La xiriir WhatsApp si aad u hesho EngliSom Plus.',
  );
  static String get chest => _t('chest', 'Hadiyad');
  static String get chestHint =>
      _t('chestHint', 'Dhammee cutubka si aad u furto hadiyadda.');
  static String get words => _t('words', 'eray');
  static String get ok => _t('ok', 'Waayahay');

  // Friendly errors (Geelo)
  static String get errorTitle => _t('errorTitle', 'Hoog! Wax baa khaldamay');
  static String get errorBody =>
      _t('errorBody', 'Geelo ma helin casharrada. Isku day mar kale.');
  static String get tryAgain => _t('tryAgain', 'Isku day mar kale');

  // Lesson
  static String get next => _t('next', 'Xiga');
  static String get listen => _t('listen', 'Dhageyso');
  static String get slow => _t('slow', 'Tartiib');
  static String get newWord => _t('newWord', 'Eray cusub');
  static String get pickPicture => _t('pickPicture', 'Dooro sawirka saxda ah');
  static String get pickMeaning => _t('pickMeaning', 'Dooro macnaha saxda ah');
  static String get pickEnglish =>
      _t('pickEnglish', 'Dooro erayga Ingiriisiga');
  static String get typeEnglish => _t('typeEnglish', 'Ku qor Ingiriisi');
  static String get pickAnswer => _t('pickAnswer', 'Dooro jawaabta saxda ah');
  static String get typeAnswer => _t('typeAnswer', 'Qor jawaabta');
  static String get typeHint => _t('typeHint', 'Halkan ku qor...');
  static String get useLetters => _t('useLetters', 'Isticmaal xarfaha');
  static String get useKeyboard => _t('useKeyboard', 'Isticmaal kiiboodhka');
  static String get whatDidYouHear => _t('whatDidYouHear', 'Maxaad maqashay?');
  static String get cantListen => _t('cantListen', 'Hadda ma dhageysan karo');
  static String get buildSentence => _t('buildSentence', 'Dhis weedha');
  static String get matchPairs => _t('matchPairs', 'Isku xir erayada');
  static String get practice => _t('practice', 'Ku celcelis');
  static String get correctTitle => _t('correctTitle', 'Aad u fiican!');
  static String get typoNote => _t('typoNote', 'Qalad yar. Sidan u qor:');
  static String get wrongTitle => _t('wrongTitle', 'Jawaabta saxda ah:');
  static String get gotIt => _t('gotIt', 'Waan fahmay');
  static String get meaningIs => _t('meaningIs', 'macnaheedu waa');
  static String get quitTitle => _t('quitTitle', 'Ma rabtaa inaad ka baxdo?');
  static String get quitBody =>
      _t('quitBody', 'Waxaad sii wadan kartaa mar dambe.');
  static String get keepLearning => _t('keepLearning', 'Sii baro');
  static String get quit => _t('quit', 'Ka bax');

  // Lesson end
  static String get lessonDone => _t('lessonDone', 'Casharka waa dhammaaday!');
  static String get geeloProud => _t('geeloProud', 'Geelo wuu ku faanayaa.');
  static String get points => _t('points', 'Dhibco');
  static String get accuracy => _t('accuracy', 'Saxnaan');
  static String get time => _t('time', 'Waqti');
  static String get wordsLearned => _t('wordsLearned', 'Erayo');
  static String get perfectLesson =>
      _t('perfectLesson', 'Cashar aan qalad lahayn!');
  static String get dailyGoalDone =>
      _t('dailyGoalDone', 'Hadafka maanta waa la gaaray!');
  static String get dailyGoalBody => _t(
    'dailyGoalBody',
    'Waxaad heshay dhibcihii aad maanta rabtay. Berri soo noqo!',
  );
  static String get streakDays => _t('streakDays', 'maalmood oo xiriir ah');

  // Out of hearts
  static String get outOfHearts =>
      _t('outOfHearts', 'Wadnayaashaadu way dhammaadeen');
  static String get nextHeartIn =>
      _t('nextHeartIn', 'Wadne cusub wuxuu imanayaa');
  static String get after => _t('after', 'kadib');
  static String get practiceForHeart =>
      _t('practiceForHeart', 'Dib u eeg erayada · +1 wadne');
  static String get refillWithPoints => _t('refillWithPoints', 'Buuxi');
  static String get notEnoughPoints =>
      _t('notEnoughPoints', 'Dhibco kuguma filna.');
  static String get getPlus => _t('getPlus', 'Hel EngliSom Plus');
  static String get plusUnlimited =>
      _t('plusUnlimited', 'Wadno aan dhammaad lahayn');
  static String get quitNow => _t('quitNow', 'Hadda ka bax');
  static String get hours => _t('hours', 'saac');
  static String get minutes => _t('minutes', 'daqiiqo');
  static String get whatsappMissing =>
      _t('whatsappMissing', 'Lambarka WhatsApp wali lama dhigin.');
  static String get plusMessage =>
      _t('plusMessage', 'Asc, waxaan rabaa EngliSom Plus.');

  // Review
  static String get reviewReady =>
      _t('reviewReady', 'eray ayaa diyaar u ah dib u eegis maanta');
  static String get reviewNone =>
      _t('reviewNone', 'Maanta wax dib u eegis ah ma jiraan');
  static String get reviewNoneBody => _t(
    'reviewNoneBody',
    'Baro casharro cusub, Geelo ayaa kuu soo celin doona erayada.',
  );
  static String get wordsToReview =>
      _t('wordsToReview', 'Erayada aad iloobi karto');
  static String get startReview => _t('startReview', 'Bilow dib u eegista');
  static String get mistakesTitle => _t('mistakesTitle', 'Khaladaadkaaga');
  static String get mistakesBody =>
      _t('mistakesBody', 'eray oo aad ku qaldantay. Ku celceli bilaash.');

  // Stories
  static String get stories => _t('stories', 'Sheekooyin');
  static String get storiesBody =>
      _t('storiesBody', 'Akhri wadahadallo gaagaaban oo Ingiriis ah.');
  static String get storyLocked =>
      _t('storyLocked', 'Sheekadan wali waa xiran tahay');
  static String get showSomali => _t('showSomali', 'Tus Af-Soomaaliga');
  static String get hideSomali => _t('hideSomali', 'Qari Af-Soomaaliga');
  static String get storyQuestion => _t('storyQuestion', 'Su\'aal');
  static String get storyDone => _t('storyDone', 'Sheekadii waa dhammaatay!');
  static String get storyDoneBody => _t(
    'storyDoneBody',
    'Aad baad u fiicantahay. Sheekada xigta waa furan tahay.',
  );
  static String get backToStories =>
      _t('backToStories', 'Ku noqo sheekooyinka');

  // Words
  static String get all => _t('all', 'Dhammaan');
  static String get starred => _t('starred', 'Xiddigle');
  static String get wordsEmpty => _t('wordsEmpty', 'Wali eray ma baran');
  static String get wordsEmptyBody => _t(
    'wordsEmptyBody',
    'Erayada aad barato halkan ayay ku soo bixi doonaan.',
  );
  static String get starredEmpty =>
      _t('starredEmpty', 'Wali eray xiddig ma saarin');
  static String get starredEmptyBody =>
      _t('starredEmptyBody', 'Taabo xiddigga si aad eray u keydiso.');
  static String get strongWords => _t('strongWords', 'Xooggan');
  static String get mediumWords => _t('mediumWords', 'Dhexe');
  static String get weakWords => _t('weakWords', 'Daciif');
  static String get reportError => _t('reportError', 'Soo sheeg qalad');
  static String get reportSent =>
      _t('reportSent', 'Mahadsanid! Waan eegi doonnaa.');
  static String get example => _t('example', 'Tusaale');

  // Shop
  static String get streakFreeze => _t('streakFreeze', 'Ilaaliye streak');
  static String get streakFreezeBody =>
      _t('streakFreezeBody', 'Ilaali streak-kaaga hal maalin');
  static String get heartRefill => _t('heartRefill', 'Buuxi wadnayaasha');
  static String get heartRefillBody =>
      _t('heartRefillBody', 'Hel 5 wadne hadda');
  static String get buy => _t('buy', 'Iibso');
  static String get bought => _t('bought', 'Waa la iibsaday!');
  static String get heartsFull =>
      _t('heartsFull', 'Wadnayaashaadu way buuxaan.');
  static String get plusBody =>
      _t('plusBody', 'Wadnayaal aan xad lahayn iyo wax badan.');
  static String get see => _t('see', 'Eeg');
  static String get hearts => _t('hearts', 'Wadnaha');
  static String get howToEarn => _t('howToEarn', 'Sida dhibco loo helo');
  static String get earnCorrect => _t('earnCorrect', 'Jawaab kasta oo sax ah');

  static String get earnLesson => _t('earnLesson', 'Dhammee cashar');

  // Profile
  static String get level1 => _t('level1', 'Heerka 1');
  static String get joined => _t('joined', 'Ku biiray');
  static String get streakLabel => _t('streakLabel', 'Maalmood streak');
  static String get pointsLabel => _t('pointsLabel', 'Dhibcood');
  static String get wordsLearnedLabel =>
      _t('wordsLearnedLabel', 'Eray la bartay');
  static String get lessonsLabel => _t('lessonsLabel', 'Cashar');
  static String get thisWeek => _t('thisWeek', 'Toddobaadkan');
  static String get plusDaysLeft =>
      _t('plusDaysLeft', 'maalmood ayaa ka harsan Plus');
  static const weekDays = ['Sab', 'Axd', 'Isn', 'Tal', 'Arb', 'Kha', 'Jim'];
  static const months = [
    'Janaayo',
    'Febraayo',
    'Maarso',
    'Abriil',
    'Maajo',
    'Juun',
    'Luulyo',
    'Ogosto',
    'Sebtembar',
    'Oktoobar',
    'Nofembar',
    'Diseembar',
  ];
  static String get pickAvatar => _t('pickAvatar', 'Dooro Geelo-gaaga');
  static String get editName => _t('editName', 'Magacaaga');
  static String get save => _t('save', 'Keydi');
  static String get nameTooShort =>
      _t('nameTooShort', 'Magacu waa inuu ka koobnaadaa ugu yaraan 2 xaraf.');

  // Closed for a while, or an old version
  static String get maintenanceTitle =>
      _t('maintenanceTitle', 'Waan soo noqonaynaa!');
  static String get maintenanceBody => _t(
    'maintenanceBody',
    'EngliSom waa la hagaajinayaa. Wax yar kadib isku day mar kale.',
  );
  static String get updateTitle => _t('updateTitle', 'Cusboonaysii EngliSom');
  static String get updateBody => _t(
    'updateBody',
    'Nooc cusub ayaa diyaar ah. Cusboonaysii si aad u sii wadato barashada.',
  );
  static String get updateBtn => _t('updateBtn', 'Cusboonaysii');

  // Unit test
  static String get unitTest => _t('unitTest', 'Imtixaanka cutubka');
  static String get unitTestPassed =>
      _t('unitTestPassed', 'Waad ku baastay imtixaanka!');
  static String get unitTestFailed =>
      _t('unitTestFailed', 'Wali maya. Isku day mar kale!');
  static String get unitTestFailedBody => _t(
    'unitTestFailedBody',
    'Casharrada dib u eeg, kadibna mar kale isku day.',
  );
  static String get newsChannel => _t('newsChannel', 'Wararka EngliSom');
  static String get privacy => _t('privacy', 'Asturnaanta');
  static String get termsLink => _t('termsLink', 'Shuruudaha');
  static String get doublePoints => _t('doublePoints', 'Dhibco labanlaab!');

  // Settings
  static String get settings => _t('settings', 'Hagaajinta');
  static String get dailyGoal => _t('dailyGoal', 'Hadafka maalinlaha');
  static String get pointsShort => _t('pointsShort', 'dhibco');
  static String get darkMode => _t('darkMode', 'Habka mugdiga');
  static String get followPhone => _t('followPhone', 'Sida taleefanka');
  static String get light => _t('light', 'Iftiin');
  static String get dark => _t('dark', 'Mugdi');
  static String get reminder => _t('reminder', 'Xusuusin maalinle');
  static String get sounds => _t('sounds', 'Codadka');
  static String get soundsBody =>
      _t('soundsBody', 'Taabashada, jawaabaha iyo guulaha');
  static String get haptics => _t('haptics', 'Gariirka');
  static String get hapticsBody =>
      _t('hapticsBody', 'Gariir marka aad jawaabto');
  static String get autoplay => _t('autoplay', 'Si toos ah u daar codka');
  static String get wifiOnly => _t('wifiOnly', 'Ku soo deji Wi-Fi oo keliya');
  static String get support => _t('support', 'Caawimo (WhatsApp)');
  static String get logout => _t('logout', 'Ka bax');
  static String get logoutUnsynced =>
      _t('logoutUnsynced', 'Horumarkaagii qaar wali lama keydin');
  static String get logoutUnsyncedBody => _t(
    'logoutUnsyncedBody',
    'Haddii aad hadda ka baxdo, waad lumin kartaa. Ku xir internetka marka hore.',
  );
  static String get logoutAnyway => _t('logoutAnyway', 'Haa, ka bax');
  static String get cancel => _t('cancel', 'Jooji');
  static String get eraseLetter => _t('eraseLetter', 'Tirtir xarafka');
  static String get deleteAccount => _t('deleteAccount', 'Tirtir akoonka');
  static String get deleteTitle => _t('deleteTitle', 'Ma hubtaa?');
  static String get deleteBody => _t(
    'deleteBody',
    'Codsigaaga waxaa eegi doona maamulaha. Akoonkaaga iyo horumarkaaga waa la tirtiri doonaa.',
  );
  static String get deleteSend => _t('deleteSend', 'Dir codsiga');
  static String get deleteSent => _t('deleteSent', 'Codsigaaga waa la diray.');

  static String get maxFreezes =>
      _t('maxFreezes', 'Waxaad haysataa inta ugu badan ee ilaaliye.');
  static String get needInternet =>
      _t('needInternet', 'Ku xir internetka oo isku day mar kale.');
  static String get notDownloaded =>
      _t('notDownloaded', 'Casharkan wali lama soo dejin');
  static String get notDownloadedBody => _t(
    'notDownloadedBody',
    'Ku xir internetka mar keliya, kadibna internet la\'aan ayuu shaqeyn doonaa.',
  );

  // Welcome and onboarding
  static String get tagline =>
      _t('tagline', 'Ku baro Ingiriisiga af Soomaali.');
  static String get taglineBody => _t(
    'taglineBody',
    'Casharro gaagaaban, maalin kasta. Xitaa internet la\'aan way shaqeeyaan.',
  );
  static String get getStarted => _t('getStarted', 'Bilow');
  static String get haveAccount => _t('haveAccount', 'Akoon baan haystaa');
  static String get stepOf => _t('stepOf', 'Tallaabada');
  static String get whyLearn =>
      _t('whyLearn', 'Maxaad Ingiriisi u baranaysaa?');
  static const reasons = {
    'work': 'Shaqo',
    'study': 'Waxbarasho',
    'travel': 'Safar',
    'family': 'Qoys iyo saaxiibo',
    'fun': 'Madadaalo',
  };
  static String get howMuchDaily =>
      _t('howMuchDaily', 'Maalintii intee baad rabtaa inaad barato?');
  static const goalLevels = ['Fudud', 'Caadi', 'Dhab ah', 'Adag'];
  static String get minutesShort => _t('minutesShort', 'daqiiqo');
  static String get whenRemind =>
      _t('whenRemind', 'Goorma ayaan ku xasuusiyaa?');
  static String get reminderHint =>
      _t('reminderHint', 'Hal fariin maalintii. Habeenkii ma soo dirno.');
  static String get howMuchEnglish =>
      _t('howMuchEnglish', 'Intee le\'eg ayaad Ingiriisi taqaan?');
  static const levelsSelf = [
    'Waxba ma aqaan',
    'Erayo yar ayaan aqaan',
    'Wax yar ayaan ku hadlaa',
    'Si fiican ayaan u hadlaa',
  ];
  static String get placementLater => _t(
    'placementLater',
    'Markaad gasho, imtixaan gaaban ayaad qaadan kartaa si aad uga boodo casharrada aad taqaan.',
  );
  static String get signInTitle => _t('signInTitle', 'Keydi horumarkaaga');
  static String get signInBody => _t(
    'signInBody',
    'Ku gal Google si horumarkaagu u keydsamo, taleefan kastana uga sii wadato.',
  );
  static String get signInGoogle => _t('signInGoogle', 'Ku gal Google');
  static String get tryFirst => _t('tryFirst', 'Marka hore isku day 1 cashar');
  static String get terms =>
      _t('terms', 'Markaad gasho, waxaad aqbashay shuruudaha.');
  static String get noServer => _t(
    'noServer',
    'Tijaabo: server lama xirin, xog tusaale ah ayaa la isticmaalayaa.',
  );
  static String get signInCancelled =>
      _t('signInCancelled', 'Gelitaanka waa la joojiyay.');
  static String get signInBlocked =>
      _t('signInBlocked', 'Akoonkan waa la xiray. La xiriir caawimada.');

  // Daily quests
  static String get questsTitle => _t('questsTitle', 'Hawlaha maanta');
  static String get questsAllDone =>
      _t('questsAllDone', 'Waad dhammaysay hawlaha maanta!');
  static String get questsTomorrow =>
      _t('questsTomorrow', 'Hawlo cusub ayaa berri imanaya.');
  static String questLessons(int n) => 'Dhammee $n cashar';
  static String questPerfect(int n) => n == 1
      ? 'Dhammee cashar adigoon wax khaldin'
      : 'Dhammee $n cashar adigoon wax khaldin';
  static String questCorrect(int n) => "Si sax ah uga jawaab $n su'aalood";
  static String questReview(int n) =>
      n == 1 ? 'Samee dib u eegis' : 'Samee $n dib u eegis';
  static String questWords(int n) => 'Baro $n eray oo cusub';

  // Daily reminders
  static String get remindersOn => _t('remindersOn', 'Xusuusin');
  static String get remindersOnBody =>
      _t('remindersOnBody', 'Fariin yar haddii aadan maanta baran.');
  static const reminderMessages = [
    (
      'Geelo ayaa ku sugaya! 🐪',
      'Hal cashar oo gaaban maanta? 5 daqiiqo ayuun.',
    ),
    (
      'Ha lumin xariggaaga 🔥',
      'Cashar yar samee si aad u ilaaliso xariggaaga.',
    ),
    ('Waqtigii Ingiriisiga ⏰', 'Erayo cusub ayaa ku sugaya. Aan bilowno!'),
    (
      'Wax yar maalin kasta 📚',
      'Wax yar oo joogto ah ayaa ka fiican wax badan hal mar.',
    ),
    ('Hawlaha maanta 🏁', 'Hawlahaaga maanta weli waa furan yihiin.'),
  ];

  // Placement test
  static String get placementTitle => _t('placementTitle', 'Imtixaanka heerka');
  static String get placementIntro => _t(
    'placementIntro',
    "Ka jawaab su'aalo gaagaaban. Cutubyada aad taqaan waad ka boodi doontaa. Ma jiraan wadnayaal la lumiyo.",
  );
  static String get placementStart => _t('placementStart', 'Bilow imtixaanka');
  static String get placementNotNow => _t('placementNotNow', 'Hadda maya');
  static String get placementMeaning =>
      _t('placementMeaning', 'Maxay ka dhigan tahay?');
  static String unitTestIntro(int questions, int passMark) =>
      "$questions su'aalood. Waxaad u baahan tahay $passMark% sax ah.";
  static String placementQuestion(int n) => "Su'aasha $n";
  static String placementSkipped(int n) =>
      n == 1 ? 'Waad ka boodday 1 cutub!' : 'Waad ka boodday $n cutub!';
  static String get placementFromStart =>
      _t('placementFromStart', 'Aan ka bilowno bilowga');
  static String get placementFromStartBody => _t(
    'placementFromStartBody',
    'Taasi waa caadi. Geelo ayaa kula socon doona tallaabo tallaabo.',
  );
  static String get placementSkippedBody => _t(
    'placementSkippedBody',
    'Casharradaadu waxay ka bilaabanayaan meesha kugu habboon.',
  );
  static String get placementCardTitle =>
      _t('placementCardTitle', 'Ingiriisi ma taqaan?');
  static String get placementCardBody => _t(
    'placementCardBody',
    'Imtixaan gaaban qaado oo ka bood waxa aad taqaan.',
  );
  static String get placementUnavailable => _t(
    'placementUnavailable',
    'Imtixaanka hadda lama heli karo. Isku day marka casharrada la soo dejiyo.',
  );
}
