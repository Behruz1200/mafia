// The meme game's texts in every language, kept apart from the app's ARB
// files: the 40 card captions and 60 situations are many lines that only
// this game uses. Card and situation ids come from `MemeDeck`.
// Generated once from the deck; edit freely.

/// Picks the line for [lang] ('uz', 'ru' or 'en'), English by default.
String pickLang(String lang, ({String en, String ru, String uz}) t) =>
    switch (lang) {
      'ru' => t.ru,
      'uz' => t.uz,
      _ => t.en,
    };

/// How each card face is drawn (see `MemeFace`) and its caption.
class MemeCardSpec {
  const MemeCardSpec({
    required this.eyes,
    required this.mouth,
    this.brows = '',
    this.extra = '',
    required this.caption,
  });

  final String eyes;
  final String mouth;
  final String brows;
  final String extra;
  final ({String en, String ru, String uz}) caption;
}

const memeCards = <String, MemeCardSpec>{
  'suspicious': MemeCardSpec(
    eyes: 'side',
    mouth: 'flat',
    brows: 'raised',
    caption: (en: 'Suspicious', ru: 'Подозрительно', uz: 'Shubhali'),
  ),
  'panic': MemeCardSpec(
    eyes: 'wide',
    mouth: 'scream',
    brows: 'worried',
    extra: 'sweat',
    caption: (en: 'Panic mode', ru: 'Режим паники', uz: 'Vahima rejimi'),
  ),
  'cool': MemeCardSpec(
    eyes: 'shades',
    mouth: 'smirk',
    caption: (en: 'Too cool', ru: 'Слишком крут', uz: 'Juda zo‘r'),
  ),
  'joy': MemeCardSpec(
    eyes: 'happy',
    mouth: 'grin',
    extra: 'blush',
    caption: (en: 'Pure joy', ru: 'Чистое счастье', uz: 'Sof baxt'),
  ),
  'sleepy': MemeCardSpec(
    eyes: 'closed',
    mouth: 'wavy',
    extra: 'zzz',
    caption: (
      en: 'Five more minutes',
      ru: 'Ещё пять минут',
      uz: 'Yana besh daqiqa',
    ),
  ),
  'done': MemeCardSpec(
    eyes: 'x',
    mouth: 'tongue',
    caption: (en: 'I\'m done', ru: 'Я всё', uz: 'Bo‘ldi, tamom'),
  ),
  'wow': MemeCardSpec(
    eyes: 'star',
    mouth: 'o',
    extra: 'sparkle',
    caption: (en: 'Wow!', ru: 'Вау!', uz: 'Voy!'),
  ),
  'meh': MemeCardSpec(
    eyes: 'half',
    mouth: 'flat',
    caption: (en: 'Not impressed', ru: 'Не впечатлён', uz: 'Qoyil qolmadim'),
  ),
  'hurt': MemeCardSpec(
    eyes: 'dot',
    mouth: 'frown',
    brows: 'worried',
    extra: 'tears',
    caption: (en: 'It hurts', ru: 'Больно', uz: 'Alam qildi'),
  ),
  'love': MemeCardSpec(
    eyes: 'heart',
    mouth: 'smile',
    extra: 'blush',
    caption: (en: 'In love', ru: 'Влюблён', uz: 'Oshiq bo‘ldim'),
  ),
  'furious': MemeCardSpec(
    eyes: 'dot',
    mouth: 'flat',
    brows: 'angry',
    extra: 'steam',
    caption: (en: 'Furious', ru: 'В ярости', uz: 'Jahlim chiqdi'),
  ),
  'fine': MemeCardSpec(
    eyes: 'wide',
    mouth: 'smile',
    extra: 'sweat',
    caption: (
      en: 'Everything is fine',
      ru: 'Всё нормально',
      uz: 'Hammasi joyida',
    ),
  ),
  'evil': MemeCardSpec(
    eyes: 'side',
    mouth: 'smirk',
    brows: 'angry',
    caption: (en: 'Evil plan', ru: 'Злой план', uz: 'Yovuz reja'),
  ),
  'silly': MemeCardSpec(
    eyes: 'happy',
    mouth: 'tongue',
    caption: (en: 'Oops, me', ru: 'Упс, это я', uz: 'Voy, men-a'),
  ),
  'what': MemeCardSpec(
    eyes: 'dot',
    mouth: 'o',
    brows: 'raised',
    extra: 'question',
    caption: (en: 'Wait, what?', ru: 'Стоп, что?', uz: 'To‘xta, nima?'),
  ),
  'zen': MemeCardSpec(
    eyes: 'closed',
    mouth: 'smile',
    extra: 'sparkle',
    caption: (
      en: 'Inner peace',
      ru: 'Внутренний покой',
      uz: 'Ichki xotirjamlik',
    ),
  ),
  'awkward': MemeCardSpec(
    eyes: 'wide',
    mouth: 'wavy',
    brows: 'worried',
    caption: (en: 'Awkward…', ru: 'Неловко…', uz: 'Noqulay…'),
  ),
  'winning': MemeCardSpec(
    eyes: 'shades',
    mouth: 'grin',
    caption: (en: 'Winning', ru: 'Побеждаю', uz: 'Yutyapman'),
  ),
  'sure': MemeCardSpec(
    eyes: 'half',
    mouth: 'smirk',
    brows: 'raised',
    caption: (en: 'Sure, buddy', ru: 'Ну-ну, дружок', uz: 'Ha-ha, albatta'),
  ),
  'gameover': MemeCardSpec(
    eyes: 'x',
    mouth: 'scream',
    caption: (en: 'Game over', ru: 'Игра окончена', uz: 'O‘yin tugadi'),
  ),
  'nervous': MemeCardSpec(
    eyes: 'dot',
    mouth: 'grin',
    brows: 'worried',
    extra: 'sweat',
    caption: (en: 'Nervous laugh', ru: 'Нервный смех', uz: 'Asabiy kulgi'),
  ),
  'genius': MemeCardSpec(
    eyes: 'star',
    mouth: 'grin',
    caption: (en: 'Big brain', ru: 'Гениально', uz: 'Dahoman'),
  ),
  'didyousee': MemeCardSpec(
    eyes: 'side',
    mouth: 'o',
    brows: 'raised',
    caption: (en: 'Did you see that?', ru: 'Ты это видел?', uz: 'Ko‘rdingmi?'),
  ),
  'cryinside': MemeCardSpec(
    eyes: 'dot',
    mouth: 'flat',
    extra: 'tears',
    caption: (
      en: 'Crying inside',
      ru: 'Плачу внутри',
      uz: 'Ichimdan yig‘layman',
    ),
  ),
  'disappointed': MemeCardSpec(
    eyes: 'closed',
    mouth: 'frown',
    brows: 'worried',
    caption: (en: 'Disappointed', ru: 'Разочарован', uz: 'Hafsalam pir bo‘ldi'),
  ),
  'takemoney': MemeCardSpec(
    eyes: 'heart',
    mouth: 'grin',
    extra: 'sparkle',
    caption: (
      en: 'Take my coins',
      ru: 'Забирай мои монеты',
      uz: 'Tangalarimni ol',
    ),
  ),
  'blank': MemeCardSpec(
    eyes: 'wide',
    mouth: 'flat',
    caption: (en: 'Blank stare', ru: 'Пустой взгляд', uz: 'Bo‘m-bo‘sh nigoh'),
  ),
  'boring': MemeCardSpec(
    eyes: 'half',
    mouth: 'wavy',
    extra: 'zzz',
    caption: (en: 'Boring', ru: 'Скучно', uz: 'Zerikarli'),
  ),
  'proud': MemeCardSpec(
    eyes: 'happy',
    mouth: 'smile',
    brows: 'raised',
    caption: (
      en: 'Proud of myself',
      ru: 'Горжусь собой',
      uz: 'O‘zimdan faxrlanaman',
    ),
  ),
  'whodid': MemeCardSpec(
    eyes: 'dot',
    mouth: 'scream',
    brows: 'angry',
    extra: 'steam',
    caption: (en: 'WHO DID THIS', ru: 'КТО ЭТО СДЕЛАЛ', uz: 'BUNI KIM QILDI'),
  ),
  'natural': MemeCardSpec(
    eyes: 'side',
    mouth: 'smile',
    extra: 'sweat',
    caption: (
      en: 'Act natural',
      ru: 'Веди себя естественно',
      uz: 'O‘zingni tabiiy tut',
    ),
  ),
  'dealwithit': MemeCardSpec(
    eyes: 'shades',
    mouth: 'flat',
    extra: 'sparkle',
    caption: (en: 'Deal with it', ru: 'Смирись', uz: 'Ko‘nikib ol'),
  ),
  'plottwist': MemeCardSpec(
    eyes: 'wide',
    mouth: 'o',
    brows: 'raised',
    extra: 'sparkle',
    caption: (
      en: 'Plot twist',
      ru: 'Поворот сюжета',
      uz: 'Kutilmagan burilish',
    ),
  ),
  'loading': MemeCardSpec(
    eyes: 'x',
    mouth: 'wavy',
    extra: 'question',
    caption: (
      en: 'Brain loading…',
      ru: 'Мозг грузится…',
      uz: 'Miya yuklanmoqda…',
    ),
  ),
  'knewit': MemeCardSpec(
    eyes: 'dot',
    mouth: 'smirk',
    caption: (en: 'I knew it', ru: 'Я так и знал', uz: 'Bilgandim'),
  ),
  'hehe': MemeCardSpec(
    eyes: 'closed',
    mouth: 'grin',
    extra: 'blush',
    caption: (en: 'Hehe', ru: 'Хи-хи', uz: 'Hi-hi'),
  ),
  'whyme': MemeCardSpec(
    eyes: 'wide',
    mouth: 'frown',
    brows: 'worried',
    extra: 'tears',
    caption: (en: 'Why me?', ru: 'Почему я?', uz: 'Nega aynan men?'),
  ),
  'whatever': MemeCardSpec(
    eyes: 'half',
    mouth: 'tongue',
    caption: (en: 'Whatever', ru: 'Да пофиг', uz: 'Menga baribir'),
  ),
  'hype': MemeCardSpec(
    eyes: 'star',
    mouth: 'scream',
    extra: 'sparkle',
    caption: (en: 'Hype!', ru: 'Ажиотаж!', uz: 'Hayajon!'),
  ),
  'no': MemeCardSpec(
    eyes: 'dot',
    mouth: 'flat',
    brows: 'angry',
    caption: (en: 'Unacceptable', ru: 'Недопустимо', uz: 'Qabul qilinmaydi'),
  ),
};

/// The situations, by `MemeTable.promptId`.
const memePrompts = <({String en, String ru, String uz})>[
  (
    en: 'When the teacher says "this won\'t be on the test"',
    ru: 'Когда учитель говорит «этого не будет на контрольной»',
    uz: 'O‘qituvchi «bu imtihonda chiqmaydi» deganda',
  ),
  (
    en: 'Me checking my coins after losing three games in a row',
    ru: 'Я проверяю монеты после трёх проигрышей подряд',
    uz: 'Uch marta ketma-ket yutqazgandan keyin tangalarimni tekshiryapman',
  ),
  (
    en: 'When mom says "we have plov at home"',
    ru: 'Когда мама говорит «у нас дома есть плов»',
    uz: 'Onam «uyda osh bor» deganda',
  ),
  (
    en: 'When the Wi-Fi drops during the final vote',
    ru: 'Когда пропадает Wi-Fi во время последнего голосования',
    uz: 'Oxirgi ovoz berishda Wi-Fi uzilib qolganda',
  ),
  (
    en: 'When your friend says he is the Detective. Again.',
    ru: 'Когда друг снова говорит, что он Комиссар',
    uz: 'Do‘sting yana «men Komissarman» deganda',
  ),
  (
    en: 'The taxi driver when you ask for change from 100,000',
    ru: 'Таксист, когда просишь сдачу со 100 000',
    uz: 'Taksichi 100 000 dan qaytim so‘raganingda',
  ),
  (
    en: 'When the group chat goes silent after your joke',
    ru: 'Когда в групповом чате тишина после твоей шутки',
    uz: 'Hazilingdan keyin guruh chatida jimjitlik',
  ),
  (
    en: 'Monday morning, 7:00 alarm',
    ru: 'Понедельник, 7:00, будильник',
    uz: 'Dushanba, ertalab 7:00, budilnik',
  ),
  (
    en: 'When guests arrive and the house is not clean yet',
    ru: 'Когда пришли гости, а дома ещё не убрано',
    uz: 'Mehmonlar keldi, uy hali yig‘ishtirilmagan',
  ),
  (
    en: 'When someone eats the last samsa',
    ru: 'Когда кто-то съел последнюю самсу',
    uz: 'Kimdir oxirgi somsani yeb qo‘yganda',
  ),
  (
    en: 'Me pretending to understand the game rules',
    ru: 'Я делаю вид, что понял правила',
    uz: 'O‘yin qoidalarini tushungandek o‘zimni ko‘rsatyapman',
  ),
  (
    en: 'When the boss says "quick meeting, 5 minutes"',
    ru: 'Когда начальник говорит «короткая встреча, 5 минут»',
    uz: 'Boshliq «qisqa yig‘ilish, 5 daqiqa» deganda',
  ),
  (
    en: 'When your phone shows 1% battery',
    ru: 'Когда на телефоне 1% заряда',
    uz: 'Telefonda 1% quvvat qolganda',
  ),
  (
    en: 'When you see your exam results',
    ru: 'Когда видишь результаты экзамена',
    uz: 'Imtihon natijalarini ko‘rganda',
  ),
  (
    en: 'When the wedding is at 6 but the plov is at 9',
    ru: 'Когда свадьба в 6, а плов в 9',
    uz: 'To‘y soat 6 da, osh esa 9 da bo‘lsa',
  ),
  (
    en: 'When relatives ask "so, when is your wedding?"',
    ru: 'Когда родственники спрашивают «ну, когда свадьба?»',
    uz: 'Qarindoshlar «xo‘sh, to‘y qachon?» deb so‘raganda',
  ),
  (
    en: 'When you send a voice message by accident',
    ru: 'Когда случайно отправил голосовое',
    uz: 'Tasodifan ovozli xabar yuborib yuborganda',
  ),
  (
    en: 'When the delivery is "5 minutes away" for an hour',
    ru: 'Когда доставка уже час «в 5 минутах»',
    uz: 'Yetkazib berish bir soatdan beri «5 daqiqada»',
  ),
  (
    en: 'When you open the fridge for the tenth time',
    ru: 'Когда открываешь холодильник в десятый раз',
    uz: 'Muzlatkichni o‘ninchi marta ochganda',
  ),
  (
    en: 'When you win the round with your worst card',
    ru: 'Когда выиграл раунд худшей картой',
    uz: 'Eng yomon kartang bilan raundni yutganda',
  ),
  (
    en: 'When your camera turns on by itself',
    ru: 'Когда камера включилась сама',
    uz: 'Kamera o‘z-o‘zidan yonib qolganda',
  ),
  (
    en: 'When someone says "I\'m on my way" from bed',
    ru: 'Когда кто-то говорит «я уже еду», лёжа в кровати',
    uz: 'Kimdir to‘shakdan turib «yo‘ldaman» deganda',
  ),
  (
    en: 'Grandma when you say you are not hungry',
    ru: 'Бабушка, когда говоришь, что не голоден',
    uz: 'Buvim, «ochmasman» deganingda',
  ),
  (
    en: 'When the teacher picks you to answer',
    ru: 'Когда учитель вызвал тебя к доске',
    uz: 'O‘qituvchi seni javob berishga chaqirganda',
  ),
  (
    en: 'When you hear your name in someone else\'s call',
    ru: 'Когда слышишь своё имя в чужом звонке',
    uz: 'Birovning qo‘ng‘irog‘ida ismingni eshitganda',
  ),
  (
    en: 'When the bus leaves right in front of you',
    ru: 'Когда автобус уехал прямо перед тобой',
    uz: 'Avtobus ko‘z oldingda ketib qolganda',
  ),
  (
    en: 'When you finally fix the bug at 3 a.m.',
    ru: 'Когда наконец починил баг в 3 часа ночи',
    uz: 'Tungi soat 3 da nihoyat xatoni tuzatganda',
  ),
  (
    en: 'When the price tag says "only 99,999"',
    ru: 'Когда на ценнике «всего 99 999»',
    uz: 'Narxda «atigi 99 999» deb yozilganda',
  ),
  (
    en: 'When dad finds out who broke the remote',
    ru: 'Когда папа узнал, кто сломал пульт',
    uz: 'Dadam pultni kim sindirganini bilib qolganda',
  ),
  (
    en: 'When someone spoils the end of the series',
    ru: 'Когда тебе проспойлерили конец сериала',
    uz: 'Kimdir serial oxirini aytib qo‘yganda',
  ),
  (
    en: 'When you said "easy" and then lost',
    ru: 'Когда сказал «легко», а потом проиграл',
    uz: '«Oson» deding, keyin yutqazding',
  ),
  (
    en: 'When the neighbor starts drilling at 8 a.m. on Sunday',
    ru: 'Когда сосед сверлит в 8 утра в воскресенье',
    uz: 'Qo‘shni yakshanba ertalab 8 da parma boshlaganda',
  ),
  (
    en: 'When the waiter brings someone else\'s order',
    ru: 'Когда официант принёс чужой заказ',
    uz: 'Ofitsiant boshqaning buyurtmasini olib kelganda',
  ),
  (
    en: 'When you remember your homework at 11 p.m.',
    ru: 'Когда вспомнил про домашку в 11 вечера',
    uz: 'Uy vazifasini kechqurun 11 da eslaganda',
  ),
  (
    en: 'When your friend says "trust me"',
    ru: 'Когда друг говорит «доверься мне»',
    uz: 'Do‘sting «menga ishon» deganda',
  ),
  (
    en: 'When the salary arrives and leaves the same day',
    ru: 'Когда зарплата пришла и ушла в тот же день',
    uz: 'Oylik kelib, o‘sha kuni ketib qolganda',
  ),
  (
    en: 'When you hear "we need to talk"',
    ru: 'Когда слышишь «нам надо поговорить»',
    uz: '«Gaplashishimiz kerak» degan gapni eshitganda',
  ),
  (
    en: 'When someone takes your seat at the table',
    ru: 'Когда кто-то занял твоё место за столом',
    uz: 'Kimdir dasturxondagi joyingni egallaganda',
  ),
  (
    en: 'When the video call freezes on your worst face',
    ru: 'Когда видеозвонок завис на твоём худшем лице',
    uz: 'Video qo‘ng‘iroq eng xunuk yuzingda qotib qolganda',
  ),
  (
    en: 'When you clap first and nobody joins',
    ru: 'Когда ты захлопал первым, а никто не подхватил',
    uz: 'Birinchi chapak chalding, hech kim qo‘shilmadi',
  ),
  (
    en: 'When it starts raining right after the car wash',
    ru: 'Когда пошёл дождь сразу после мойки',
    uz: 'Mashinani yuvdirgandan keyin darrov yomg‘ir yog‘ganda',
  ),
  (
    en: 'When the game says "one more round"',
    ru: 'Когда игра говорит «ещё один раунд»',
    uz: 'O‘yin «yana bir raund» deganda',
  ),
  (
    en: 'When your little brother uses your phone',
    ru: 'Когда младший брат взял твой телефон',
    uz: 'Ukang telefoningni olib qolganda',
  ),
  (
    en: 'When you read the group chat after 300 messages',
    ru: 'Когда читаешь чат после 300 сообщений',
    uz: '300 ta xabardan keyin guruh chatini o‘qiganda',
  ),
  (
    en: 'When someone says "I\'m not hungry" and eats your fries',
    ru: 'Когда кто-то «не голоден», но ест твою картошку',
    uz: 'Kimdir «ochmasman» deb kartoshkangni yeyapti',
  ),
  (
    en: 'When the elevator stops between floors',
    ru: 'Когда лифт застрял между этажами',
    uz: 'Lift qavatlar orasida to‘xtab qolganda',
  ),
  (
    en: 'When you get a message "are you awake?" at 2 a.m.',
    ru: 'Когда в 2 ночи пишут «ты не спишь?»',
    uz: 'Tungi 2 da «uxlamayapsanmi?» deb yozishganda',
  ),
  (
    en: 'When the teacher says "open your notebooks"',
    ru: 'Когда учитель говорит «откройте тетради»',
    uz: 'O‘qituvchi «daftarlarni oching» deganda',
  ),
  (
    en: 'When you find money in an old jacket',
    ru: 'Когда нашёл деньги в старой куртке',
    uz: 'Eski kurtkadan pul topib olganda',
  ),
  (
    en: 'When your team loses and you were the Mafia',
    ru: 'Когда твоя команда проиграла, а Мафией был ты',
    uz: 'Jamoang yutqazdi, Mafia esa sen eding',
  ),
  (
    en: 'When someone joins the call without headphones',
    ru: 'Когда кто-то зашёл в звонок без наушников',
    uz: 'Kimdir qo‘ng‘iroqqa quloqchinsiz kirganda',
  ),
  (
    en: 'When you see the electricity bill',
    ru: 'Когда увидел счёт за свет',
    uz: 'Elektr to‘lovini ko‘rganda',
  ),
  (
    en: 'When you say "bye" and walk the same way',
    ru: 'Когда попрощались и пошли в одну сторону',
    uz: 'Xayrlashib, bir tomonga yurib ketganda',
  ),
  (
    en: 'When the photo is good but your eyes are closed',
    ru: 'Когда фото хорошее, но у тебя закрыты глаза',
    uz: 'Rasm zo‘r, lekin ko‘zlaring yumuq chiqqan',
  ),
  (
    en: 'When someone repeats your idea and gets the praise',
    ru: 'Когда кто-то повторил твою идею и его хвалят',
    uz: 'Kimdir g‘oyangni takrorlab, maqtovni olganda',
  ),
  (
    en: 'When your playlist plays the wrong song at the party',
    ru: 'Когда на вечеринке играет не та песня из твоего плейлиста',
    uz: 'Bazmda pleylistingdan noto‘g‘ri qo‘shiq chiqqanda',
  ),
  (
    en: 'When the cashier says "no change, take a candy"',
    ru: 'Когда кассир говорит «сдачи нет, возьмите конфету»',
    uz: 'Kassir «qaytim yo‘q, konfet oling» deganda',
  ),
  (
    en: 'When your friend is late and you are already \'almost there\' too',
    ru: 'Когда друг опаздывает, а ты тоже «почти на месте»',
    uz: 'Do‘sting kechikyapti, sen ham «deyarli yetib keldim»',
  ),
  (
    en: 'When the host starts the game before you are ready',
    ru: 'Когда хост начал игру, пока ты не был готов',
    uz: 'Xost sen tayyor bo‘lmasingdan o‘yinni boshlaganda',
  ),
  (
    en: 'When you see a spider in the bathroom',
    ru: 'Когда видишь паука в ванной',
    uz: 'Hammomda o‘rgimchakni ko‘rganda',
  ),
];
