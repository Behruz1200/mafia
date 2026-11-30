import 'package:contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';

import 'meme_deck_text.dart';

/// The meme game's own words in Uzbek, Russian and English. Kept here and
/// not in the ARB files so the game stays in one folder.
class MemeText {
  const MemeText(this.lang);

  factory MemeText.of(BuildContext context) =>
      MemeText(Localizations.localeOf(context).languageCode);

  /// 'uz', 'ru' or 'en'.
  final String lang;

  String _t(String en, String ru, String uz) =>
      pickLang(lang, (en: en, ru: ru, uz: uz));

  String caption(String cardId) {
    final spec = memeCards[cardId];
    return spec == null ? '' : pickLang(lang, spec.caption);
  }

  String prompt(int id) =>
      id >= 0 && id < memePrompts.length ? pickLang(lang, memePrompts[id]) : '';

  String get gameName => _t('Memes', 'Мемы', 'Memlar');
  String get homeHint => _t(
    'Play the funniest card · 3–8 players',
    'Сыграй самую смешную карту · 3–8 игроков',
    'Eng kulgili kartani tashla · 3–8 o‘yinchi',
  );
  String get game => _t('Game', 'Игра', 'O‘yin');
  String get mafia => 'Mafia';

  String get pickTitle => _t('Pick a meme', 'Выбери мем', 'Mem tanla');
  String roundOf(int n, int of) =>
      _t('Round $n of $of', 'Раунд $n из $of', '$of raunddan $n-raund');
  String get situation => _t('SITUATION', 'СИТУАЦИЯ', 'VAZIYAT');
  String get yourCards => _t('Your cards', 'Твои карты', 'Kartalaring');
  String playedCount(int n, int of) => _t(
    '$n of $of played',
    'Сыграли: $n из $of',
    '$of tadan $n tasi tashladi',
  );
  String get playThis =>
      _t('Play this card', 'Сыграть эту карту', 'Shu kartani tashlash');
  String get tapACard =>
      _t('Tap a card to pick it', 'Нажми на карту', 'Kartani bosib tanla');
  String get played => _t(
    'Played! You can still change it',
    'Сыграно! Ещё можно поменять',
    'Tashlandi! Hali almashtirsa bo‘ladi',
  );
  String get voteTitle => _t('Vote', 'Голосование', 'Ovoz berish');
  String get voteHint => _t(
    'Tap the funniest. Not your own!',
    'Выбери самый смешной. Не свой!',
    'Eng kulgilisini tanla. O‘zingnikini emas!',
  );
  String get yourCard => _t('Your card', 'Твоя карта', 'Sening karting');
  String get yourVote => _t('Your vote', 'Твой голос', 'Sening ovozing');
  String votedCount(int n, int of) => _t(
    '$n of $of voted',
    'Проголосовали: $n из $of',
    '$of tadan $n tasi ovoz berdi',
  );
  String roundWinner(int n) =>
      _t('Round $n winner', 'Победитель раунда $n', '$n-raund g‘olibi');
  String get roundResult => _t('Round result', 'Итог раунда', 'Raund natijasi');
  String get nextRoundIn =>
      _t('Next round in', 'Следующий раунд через', 'Keyingi raund');
  String get finalIn => _t('Final scores in', 'Итоги через', 'Yakuniy natija');
  String get noVotes => _t(
    'No votes this round',
    'В этом раунде нет голосов',
    'Bu raundda ovoz yo‘q',
  );
  String get nobodyPlayed => _t(
    'Nobody played a card this round',
    'В этом раунде никто не сыграл',
    'Bu raundda hech kim karta tashlamadi',
  );
  String votes(int n) => switch (lang) {
    'ru' => '$n ${_ru(n, 'голос', 'голоса', 'голосов')}',
    'uz' => '$n ta ovoz',
    _ => n == 1 ? '1 vote' : '$n votes',
  };
  String points(int n) => switch (lang) {
    'ru' => '$n ${_ru(n, 'очко', 'очка', 'очков')}',
    'uz' => '$n ball',
    _ => n == 1 ? '1 pt' : '$n pts',
  };
  String funniest(String name) => _t(
    '$name is the funniest!',
    '$name — самый смешной!',
    '$name eng kulgili!',
  );
  String get draw => _t(
    'A draw! Everyone gets their coins back.',
    'Ничья! Монеты вернутся всем.',
    'Durang! Hammaga tangalari qaytadi.',
  );
  String get topHalfWins => _t(
    'The top half of the table wins',
    'Побеждает лучшая половина стола',
    'Stolning yuqori yarmi g‘olib',
  );
  String get youLeft => _t('Left', 'Вышел', 'Chiqdi');
  String get waitingForCards =>
      _t('Dealing the cards…', 'Раздаём карты…', 'Kartalar tarqatilmoqda…');
  String get rulesTitle =>
      _t('How Memes works', 'Как играть в Мемы', 'Memlar qanday o‘ynaladi');
  String get rulesBody => _t(
    'Each round a funny situation appears. Everyone plays the meme card from '
        'their hand that fits it best. Then everyone votes for the funniest '
        'card (not their own); each vote is a point. After 8 rounds the top '
        'half of the table wins.',
    'В каждом раунде появляется смешная ситуация. Каждый кладёт из своей '
        'руки мем, который подходит лучше всего. Потом все голосуют за самую '
        'смешную карту (не свою); каждый голос — очко. После 8 раундов '
        'побеждает лучшая половина стола.',
    'Har raundda kulgili vaziyat chiqadi. Har kim qo‘lidagi eng mos mem '
        'kartani tashlaydi. Keyin hamma eng kulgili kartaga ovoz beradi '
        '(o‘zinikiga emas); har bir ovoz bir ball. 8 raunddan keyin stolning '
        'yuqori yarmi g‘olib bo‘ladi.',
  );

  String category(MemeCategory c) => switch (c) {
    MemeCategory.photos => _t(
      'Reaction photos',
      'Фото-реакции',
      'Reaksiya fotolari',
    ),
    MemeCategory.faces => _t('Reaction faces', 'Рожицы', 'Reaksiya yuzlari'),
    MemeCategory.images => _t(
      'Reaction images',
      'Картинки-реакции',
      'Reaksiya rasmlari',
    ),
    MemeCategory.cute => _t('Cute memes', 'Милые мемы', 'Yoqimli memlar'),
  };
  String get soon => _t('soon', 'скоро', 'tez kunda');
  String get pickCategories => _t(
    'Tap the kinds of cards to play with',
    'Выбери, какими картами играть',
    'Qaysi kartalar bilan o‘ynashni tanla',
  );

  static String _ru(int n, String one, String few, String many) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return one;
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
    return many;
  }
}
