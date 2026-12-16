import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/dictation_item.dart';

class DictationRepository {
  const DictationRepository();

  List<DictationItem> itemsFor(DictationLevel level) => switch (level) {
    DictationLevel.basic => _basic,
    DictationLevel.batchim => _batchim,
    DictationLevel.sentence => _sentence,
  };

  static const _basic = [
    DictationItem('나무', context: '나무에 새가 앉아 있어요.'),
    DictationItem('바다', context: '여름에 바다에 갔어요.'),
    DictationItem('학교', context: '아침에 학교에 가요.'),
    DictationItem('친구', context: '친구와 함께 놀아요.'),
    DictationItem('사과', context: '빨간 사과를 먹어요.'),
    DictationItem('우유', context: '아침마다 우유를 마셔요.'),
    DictationItem('하늘', context: '하늘이 파래요.'),
    DictationItem('가방', context: '가방에 책을 넣어요.'),
    DictationItem('의자', context: '의자에 앉아요.'),
    DictationItem('시계', context: '시계가 세 시를 가리켜요.'),
    DictationItem('비행기', context: '비행기가 하늘을 날아요.'),
    DictationItem('고양이', context: '고양이가 잠을 자요.'),
  ];

  static const _batchim = [
    DictationItem('꽃잎', context: '꽃잎이 바람에 날려요.'),
    DictationItem('닭고기', context: '저녁에 닭고기를 먹었어요.'),
    DictationItem('부엌', context: '엄마가 부엌에서 요리해요.'),
    DictationItem('옷걸이', context: '옷걸이에 옷을 걸어요.'),
    DictationItem('해돋이', context: '새해 첫날 해돋이를 봤어요.'),
    DictationItem('깨끗이', context: '손을 깨끗이 씻어요.'),
    DictationItem('같이', context: '친구와 같이 가요.'),
    DictationItem('많이', context: '밥을 많이 먹었어요.'),
    DictationItem('앉아요', context: '의자에 앉아요.'),
    DictationItem('읽어요', context: '동화책을 읽어요.'),
    DictationItem('맑아요', context: '오늘은 하늘이 맑아요.'),
    DictationItem('넓어요', context: '운동장이 넓어요.'),
  ];

  static const _sentence = [
    DictationItem('책을 읽어요.'),
    DictationItem('손을 깨끗이 씻어요.'),
    DictationItem('하늘이 맑아요.'),
    DictationItem('친구와 같이 놀아요.'),
    DictationItem('꽃이 활짝 피었어요.'),
    DictationItem('의자에 앉으세요.'),
    DictationItem('밥을 많이 먹었어요.'),
    DictationItem('바람이 시원해요.'),
    DictationItem('강아지가 짖어요.'),
    DictationItem('숙제를 다 했어요.'),
  ];
}

final dictationRepositoryProvider = Provider<DictationRepository>(
  (ref) => const DictationRepository(),
);
