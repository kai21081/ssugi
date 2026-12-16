import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/spacing_question.dart';

class SpacingRepository {
  SpacingRepository();

  late final List<SpacingQuestion> questions = [
    SpacingQuestion(
      '아버지가 방에 들어가신다',
      '조사 ‘가’, ‘에’는 앞말에 붙여 쓰고, 낱말과 낱말 사이는 띄어 써요.',
    ),
    SpacingQuestion('나도 할 수 있다', '‘수’는 혼자 쓰이지 못하는 의존 명사지만 띄어 써요.'),
    SpacingQuestion('먹을 것이 많다', '의존 명사 ‘것’은 앞말과 띄어 쓰고, 조사 ‘이’는 붙여 써요.'),
    SpacingQuestion('사과 한 개를 먹었다', '수를 꾸미는 말 ‘한’과 단위를 나타내는 ‘개’는 띄어 써요.'),
    SpacingQuestion('공부를 열심히 해야 한다', '‘해야’와 ‘한다’는 서로 다른 낱말이라 띄어 써요.'),
    SpacingQuestion('동생은 나보다 키가 크다', '비교를 나타내는 ‘보다’는 조사라서 앞말에 붙여 써요.'),
    SpacingQuestion('너뿐만 아니라 나도 간다', '‘뿐’, ‘만’이 명사 뒤에 오면 조사라서 붙여 써요.'),
    SpacingQuestion(
      '먹을 만큼만 덜어 먹자',
      '‘먹을’ 뒤의 ‘만큼’은 의존 명사라 띄우고, 그 뒤의 ‘만’은 조사라 붙여요.',
    ),
    SpacingQuestion('집에 가는 데 한 시간이 걸렸다', '‘일, 것’을 뜻하는 ‘데’는 의존 명사라 띄어 써요.'),
    SpacingQuestion('책상 위에 연필이 있다', '‘책상’과 ‘위’는 각각의 낱말이라 띄어 써요.'),
    SpacingQuestion('비가 올 것 같다', '의존 명사 ‘것’과 ‘같다’는 모두 띄어 써요.'),
    SpacingQuestion(
      '한국에 온 지 삼 년이 되었다',
      '시간이 지난 것을 나타내는 ‘지’는 띄어 쓰고, 단위 ‘년’도 띄어 써요.',
    ),
    SpacingQuestion('밥을 먹는 대신 빵을 먹었다', '‘대신’은 명사라서 앞말과 띄어 써요.'),
    SpacingQuestion('그것은 내 것이 아니다', '‘내’와 의존 명사 ‘것’은 띄어 쓰고, ‘아니다’도 띄어 써요.'),
  ];
}

final spacingRepositoryProvider = Provider<SpacingRepository>(
  (ref) => SpacingRepository(),
);
