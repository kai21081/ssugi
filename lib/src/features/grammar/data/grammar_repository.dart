import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/grammar_question.dart';

class GrammarRepository {
  const GrammarRepository();

  List<GrammarQuestion> questionsFor(GrammarCategory? category) =>
      category == null
      ? _questions
      : _questions.where((q) => q.category == category).toList();

  static const _s = GrammarCategory.spelling;
  static const _p = GrammarCategory.particle;
  static const _h = GrammarCategory.honorific;
  static const _t = GrammarCategory.tense;

  static const _questions = [
    // 헷갈리는 맞춤법
    GrammarQuestion(
      category: _s,
      prompt: '이제 집에 가도 ___.',
      answer: '돼요',
      wrongChoices: ['되요'],
      explanation: '‘되어요’를 줄이면 ‘돼요’예요. ‘되어’로 바꿔 말이 되면 ‘돼’를 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '나는 커서 선생님이 ___ 싶어요.',
      answer: '되고',
      wrongChoices: ['돼고'],
      explanation: '‘되어고’는 말이 안 되니까 ‘되고’가 맞아요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '오늘은 밥을 ___ 먹었어요.',
      answer: '안',
      wrongChoices: ['않'],
      explanation: '‘안’은 ‘아니’의 준말로 움직임을 나타내는 말 앞에 와요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '동생이 숙제를 하지 ___.',
      answer: '않았다',
      wrongChoices: ['안았다'],
      explanation: '‘-지’ 뒤에는 ‘아니하다’의 준말 ‘않다’를 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '수수께끼의 정답을 ___.',
      answer: '맞혔다',
      wrongChoices: ['맞췄다'],
      explanation: '문제의 답을 틀리지 않게 하는 것은 ‘맞히다’예요. ‘맞추다’는 퍼즐을 맞추듯 짝을 맞출 때 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '손가락으로 달을 ___.',
      answer: '가리켰다',
      wrongChoices: ['가르쳤다'],
      explanation: '방향을 짚어 보이는 것은 ‘가리키다’, 지식을 알려 주는 것은 ‘가르치다’예요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '길에서 지갑을 ___.',
      answer: '잃어버렸다',
      wrongChoices: ['잊어버렸다'],
      explanation: '물건이 없어진 것은 ‘잃어버리다’, 기억이 나지 않는 것은 ‘잊어버리다’예요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '오늘이 ___이에요?',
      answer: '며칠',
      wrongChoices: ['몇일'],
      explanation: '‘몇일’이라는 말은 없어요. 언제나 ‘며칠’로 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '아기가 ___ 잠들었다.',
      answer: '금세',
      wrongChoices: ['금새'],
      explanation: '‘금세’는 ‘금시에’가 줄어든 말이에요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '밥 먹기 전에 손을 ___ 씻어요.',
      answer: '깨끗이',
      wrongChoices: ['깨끗히'],
      explanation: '‘ㅅ’ 받침 뒤에서는 ‘-이’를 써요. (깨끗이, 따뜻이)',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '오늘은 ___ 기분이 좋아요.',
      answer: '왠지',
      wrongChoices: ['웬지'],
      explanation: '‘왠지’는 ‘왜인지’가 줄어든 말이에요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '이게 ___이야?',
      answer: '웬일',
      wrongChoices: ['왠일'],
      explanation: '‘어찌 된 일’이라는 뜻의 낱말은 ‘웬일’이에요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '이 문제는 ___ 풀어요?',
      answer: '어떻게',
      wrongChoices: ['어떡해'],
      explanation: '방법을 물을 때는 ‘어떻게’, ‘어떻게 해’를 줄인 말은 ‘어떡해’예요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '이 연필은 제 ___.',
      answer: '거예요',
      wrongChoices: ['거에요'],
      explanation: '받침 없는 말 뒤에는 ‘-이에요’가 줄어든 ‘-예요’를 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '민수가 내일 온___.',
      answer: '대요',
      wrongChoices: ['데요'],
      explanation: '다른 사람에게 들은 말을 전할 때는 ‘-대요’를 써요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '학생___ 할 일을 열심히 해요.',
      answer: '으로서',
      wrongChoices: ['으로써'],
      explanation: '자격이나 신분을 나타낼 때는 ‘(으)로서’, 수단이나 도구는 ‘(으)로써’예요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '저녁을 먹고 ___를 했다.',
      answer: '설거지',
      wrongChoices: ['설겆이'],
      explanation: '표준어는 ‘설거지’예요.',
    ),
    GrammarQuestion(
      category: _s,
      prompt: '감기가 다 ___.',
      answer: '나았다',
      wrongChoices: ['낳았다'],
      explanation: '병이 좋아지는 것은 ‘낫다’(나았다), 아기를 낳는 것은 ‘낳다’예요.',
    ),

    // 조사
    GrammarQuestion(
      category: _p,
      prompt: '저는 사과___ 좋아해요.',
      answer: '를',
      wrongChoices: ['을'],
      explanation: '받침이 없는 말 뒤에는 ‘를’, 받침이 있으면 ‘을’을 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '도서관에서 책___ 읽어요.',
      answer: '을',
      wrongChoices: ['를'],
      explanation: '‘책’처럼 받침이 있는 말 뒤에는 ‘을’을 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '내 동생___ 초등학생이에요.',
      answer: '은',
      wrongChoices: ['는'],
      explanation: '받침이 있는 말 뒤에는 ‘은’, 없으면 ‘는’을 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '아침에 빵___ 우유를 먹었어요.',
      answer: '과',
      wrongChoices: ['와'],
      explanation: '받침이 있는 말 뒤에는 ‘과’, 없으면 ‘와’를 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '주말에 서울___ 여행을 가요.',
      answer: '로',
      wrongChoices: ['으로'],
      explanation: '받침이 없거나 ‘ㄹ’ 받침인 말 뒤에는 ‘로’를 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '학교가 끝나면 집___ 가요.',
      answer: '으로',
      wrongChoices: ['로'],
      explanation: '‘ㄹ’이 아닌 받침이 있는 말 뒤에는 ‘으로’를 써요.',
    ),
    GrammarQuestion(
      category: _p,
      prompt: '고양이___ 소파 위에서 자요.',
      answer: '가',
      wrongChoices: ['이'],
      explanation: '받침이 없는 말 뒤에는 ‘가’, 받침이 있으면 ‘이’를 써요.',
    ),

    // 높임말
    GrammarQuestion(
      category: _h,
      prompt: '할머니께서 방에서 ___.',
      answer: '주무세요',
      wrongChoices: ['자세요'],
      explanation: '웃어른이 잘 때는 ‘주무시다’를 써요.',
    ),
    GrammarQuestion(
      category: _h,
      prompt: '선생님께 꽃을 ___.',
      answer: '드렸어요',
      wrongChoices: ['줬어요'],
      explanation: '웃어른에게 무엇을 줄 때는 ‘드리다’를 써요.',
    ),
    GrammarQuestion(
      category: _h,
      prompt: '할아버지, 진지 ___.',
      answer: '드세요',
      wrongChoices: ['먹으세요'],
      explanation: '웃어른이 먹는 것은 ‘드시다’ 또는 ‘잡수시다’라고 해요.',
    ),
    GrammarQuestion(
      category: _h,
      prompt: '아버지___ 회사에 가셨어요.',
      answer: '께서',
      wrongChoices: ['가'],
      explanation: '웃어른을 높일 때는 ‘이/가’ 대신 ‘께서’를 써요.',
    ),
    GrammarQuestion(
      category: _h,
      prompt: '할머니, 연세가 어떻게 ___?',
      answer: '되세요',
      wrongChoices: ['돼'],
      explanation: '웃어른께 물을 때는 ‘-세요’를 붙여 높여 말해요.',
    ),

    // 시제
    GrammarQuestion(
      category: _t,
      prompt: '어제 친구와 영화를 ___.',
      answer: '봤어요',
      wrongChoices: ['볼 거예요', '봐요'],
      explanation: '‘어제’처럼 지난 일은 ‘-았/었-’을 써서 말해요.',
    ),
    GrammarQuestion(
      category: _t,
      prompt: '내일 할머니 댁에 ___.',
      answer: '갈 거예요',
      wrongChoices: ['갔어요', '가고 있어요'],
      explanation: '‘내일’처럼 앞으로 할 일은 ‘-(으)ㄹ 거예요’로 말해요.',
    ),
    GrammarQuestion(
      category: _t,
      prompt: '지금 동생이 그림을 ___.',
      answer: '그리고 있어요',
      wrongChoices: ['그렸어요', '그릴 거예요'],
      explanation: '지금 하는 중인 일은 ‘-고 있다’로 말해요.',
    ),
    GrammarQuestion(
      category: _t,
      prompt: '작년에 우리 가족은 제주도에 ___.',
      answer: '갔어요',
      wrongChoices: ['가요', '갈 거예요'],
      explanation: '‘작년’은 지난 때라서 ‘갔어요’로 말해요.',
    ),
  ];
}

final grammarRepositoryProvider = Provider<GrammarRepository>(
  (ref) => const GrammarRepository(),
);
