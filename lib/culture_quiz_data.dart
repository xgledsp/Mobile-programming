// ================================================================
// CULTURE QUIZ DATA  —  한국 문화·예절 퀴즈 (오프라인, API 없음)
// ================================================================
//
// 50 built-in questions about Korean culture and etiquette, used by
// CulturePage. Everything is stored in the app, so the quiz works
// without any API key or network.
//
// Adding a question: copy one entry, give it a NEW unique id
// ('c51', 'c52', ...) and never reuse or rename an old id — saved
// progress is matched by id.
// ================================================================

/// A bilingual piece of text (English, Korean).
typedef BiText = (String en, String ko);

class CultureQuestion {
  const CultureQuestion({
    required this.id,
    required this.category,
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
  });

  /// Stable id used to save progress. Never change it.
  final String id;
  final BiText category;
  final BiText question;
  final List<BiText> options;

  /// Index of the correct option in [options].
  final int answer;

  /// Shown after the user answers.
  final BiText explanation;
}

// Categories
const BiText _dining = ('Dining', '식사 예절');
const BiText _speech = ('Language', '언어 예절');
const BiText _holiday = ('Holidays', '명절·기념일');
const BiText _daily = ('Daily life', '생활 문화');
const BiText _campus = ('Campus', '대학 생활');
const BiText _events = ('Ceremonies', '경조사');
const BiText _belief = ('Customs', '풍습·속설');

const List<CultureQuestion> cultureQuestions = [
  // ---------------- Dining ----------------
  CultureQuestion(
    id: 'c01',
    category: _dining,
    question: (
      'At a dinner with your professor, when is it polite to start eating?',
      '교수님과 식사할 때, 언제 먹기 시작하는 것이 예의일까요?',
    ),
    options: [
      ('As soon as the food arrives', '음식이 나오자마자'),
      ('After the eldest person starts eating', '가장 웃어른이 먼저 수저를 든 후'),
      ('After everyone has finished talking', '모두 대화를 마친 후'),
    ],
    answer: 1,
    explanation: (
      'In Korea, you usually wait until the eldest or most senior person picks up their spoon first.',
      '한국에서는 보통 가장 나이가 많거나 윗사람이 먼저 수저를 든 뒤에 식사를 시작해요.',
    ),
  ),
  CultureQuestion(
    id: 'c02',
    category: _dining,
    question: (
      'A senior pours you a drink. How should you hold your glass?',
      '선배가 술을 따라줄 때, 잔은 어떻게 받아야 할까요?',
    ),
    options: [
      ('Leave it on the table', '잔을 식탁에 둔 채로 받는다'),
      ('Hold it with one hand', '한 손으로 잔을 든다'),
      ('Hold it with two hands', '두 손으로 잔을 받친다'),
    ],
    answer: 2,
    explanation: (
      'Receiving a drink with both hands shows respect to an older or senior person.',
      '윗사람이 따라주는 술은 두 손으로 받는 것이 존중의 표현이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c03',
    category: _dining,
    question: (
      'When drinking with elders, what do Koreans traditionally do?',
      '어른과 술을 마실 때, 전통적으로 어떻게 마실까요?',
    ),
    options: [
      ('Turn their head slightly away while drinking', '고개를 살짝 돌리고 마신다'),
      ('Make eye contact while drinking', '눈을 마주치며 마신다'),
      ('Finish the glass in one shot every time', '항상 한 번에 다 마신다'),
    ],
    answer: 0,
    explanation: (
      'Turning your head away from an elder while drinking is a traditional sign of respect.',
      '어른 앞에서는 고개를 옆으로 살짝 돌리고 마시는 것이 전통적인 예절이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c04',
    category: _dining,
    question: (
      'Why should you NOT stick your chopsticks upright in a bowl of rice?',
      '밥에 젓가락을 꽂아 두면 안 되는 이유는 무엇일까요?',
    ),
    options: [
      ('It makes the rice cold', '밥이 식어서'),
      (
        'It looks like food offered at ancestral rites (jesa)',
        '제사상에 올리는 밥을 떠올리게 해서'
      ),
      ('It means you want more rice', '밥을 더 달라는 뜻이라서'),
    ],
    answer: 1,
    explanation: (
      'Chopsticks or a spoon standing in rice is associated with jesa for the dead, so it is avoided at meals.',
      '밥에 수저를 꽂는 모습은 제사를 연상시켜서 평소 식사 자리에서는 피해요.',
    ),
  ),
  CultureQuestion(
    id: 'c05',
    category: _dining,
    question: (
      'Which do Koreans usually use to eat rice and soup?',
      '한국에서는 밥과 국을 주로 무엇으로 먹을까요?',
    ),
    options: [
      ('A spoon', '숟가락'),
      ('Chopsticks', '젓가락'),
      ('Lifting the bowl and drinking', '그릇을 들고 마신다'),
    ],
    answer: 0,
    explanation: (
      'Rice and soup are eaten with a spoon, and side dishes with chopsticks. Lifting the rice bowl is not common.',
      '밥과 국은 숟가락, 반찬은 젓가락으로 먹어요. 밥그릇을 들고 먹지는 않아요.',
    ),
  ),
  CultureQuestion(
    id: 'c06',
    category: _dining,
    question: (
      'Is it customary to tip at restaurants in Korea?',
      '한국 식당에서 팁을 주는 것이 일반적일까요?',
    ),
    options: [
      ('Yes, 10–15% is expected', '네, 10~15%가 기본이에요'),
      ('Only at lunch', '점심에만 줘요'),
      ('No, tipping is not customary', '아니요, 팁 문화가 거의 없어요'),
    ],
    answer: 2,
    explanation: (
      'Tipping is generally not expected in Korea. The listed price is what you pay.',
      '한국에서는 팁을 주지 않는 것이 일반적이고, 표시된 가격만 내면 돼요.',
    ),
  ),
  CultureQuestion(
    id: 'c07',
    category: _dining,
    question: (
      'You finished the kimchi at a Korean restaurant. What usually happens?',
      '한국 식당에서 김치를 다 먹었어요. 보통 어떻게 될까요?',
    ),
    options: [
      ('You must pay extra for more', '더 먹으려면 추가 요금을 내야 해요'),
      (
        'Side dishes (banchan) can usually be refilled for free',
        '반찬은 보통 무료로 더 받을 수 있어요'
      ),
      ('Asking for more is rude', '더 달라고 하면 무례해요'),
    ],
    answer: 1,
    explanation: (
      'Most Korean restaurants refill banchan for free. Some have a self-service banchan bar.',
      '대부분의 한식당은 반찬을 무료로 리필해 줘요. 셀프 반찬 코너가 있는 곳도 많아요.',
    ),
  ),
  CultureQuestion(
    id: 'c08',
    category: _dining,
    question: (
      'How do you usually call a server in a Korean restaurant?',
      '한국 식당에서 직원을 부를 때 보통 어떻게 할까요?',
    ),
    options: [
      ('Snap your fingers', '손가락을 튕긴다'),
      ('Wait silently until they notice you', '알아챌 때까지 조용히 기다린다'),
      (
        'Press the call bell or say "Jeogiyo!" (Excuse me!)',
        '호출 벨을 누르거나 "저기요!"라고 부른다'
      ),
    ],
    answer: 2,
    explanation: (
      'Many tables have a call bell. Saying "저기요" or "여기요" politely is also normal.',
      '테이블에 호출 벨이 있는 경우가 많고, "저기요"나 "여기요"라고 불러도 괜찮아요.',
    ),
  ),
  CultureQuestion(
    id: 'c09',
    category: _dining,
    question: (
      'Traditionally, who pours your drink at a Korean dinner?',
      '전통적인 술자리 예절에서 내 잔은 누가 채울까요?',
    ),
    options: [
      (
        'Someone else — you pour for others, not yourself',
        '다른 사람이 따라줘요. 자기 잔은 스스로 채우지 않아요'
      ),
      ('Always yourself', '항상 스스로 따라요'),
      ('Only the restaurant staff', '식당 직원만 따라요'),
    ],
    answer: 0,
    explanation: (
      'People pour drinks for each other. Filling your own glass is traditionally avoided.',
      '서로 잔을 채워주는 것이 예절이고, 전통적으로 자기 잔을 직접 채우지 않아요.',
    ),
  ),
  CultureQuestion(
    id: 'c10',
    category: _dining,
    question: (
      'When dining with elders in Korea, when is the most polite time to start eating?',
      '한국에서 어른과 함께 식사할 때, 식사를 시작하는 가장 예의 바른 타이밍은 언제인가요?',
    ),
    options: [
      (
        'Start eating immediately as soon as the food arrives so it doesn\'t get cold ',
        '음식이 나오자마자 식기 전에 가장 먼저 맛을 본다.'
      ),
      (
        'Wait until the eldest person picks up their spoon first',
        '가장 연장자가 숟가락을 먼저 든 후에 먹기 시작한다.'
      ),
      (
        'Finish your drink completely before touching any food.',
        '음료수를 먼저 다 마신 뒤에 음식을 먹기 시작한다.'
      ),
    ],
    answer: 1,
    explanation: (
      'Korean table manners dictate waiting for the oldest person at the table to take the first bite.',
      '한국의 식사 예절에서는 테이블에서 가장 나이가 많은 어른이 식사를 시작한 뒤에 아랫사람이 수저를 듭니다.',
    ),
  ),

  // ---------------- Language ----------------
  CultureQuestion(
    id: 'c11',
    category: _speech,
    question: (
      'Why do Koreans often ask your age when you first meet?',
      '한국 사람들이 처음 만났을 때 나이를 자주 묻는 이유는?',
    ),
    options: [
      (
        'To decide how to speak and address each other',
        '서로 어떤 말투와 호칭을 쓸지 정하려고'
      ),
      ('To check if you are an adult', '성인인지 확인하려고'),
      ('It is just small talk with no meaning', '아무 의미 없는 잡담이라서'),
    ],
    answer: 0,
    explanation: (
      'Age affects speech levels (jondaetmal/banmal) and titles like 언니, 오빠, 형, 누나.',
      '나이에 따라 존댓말/반말, 언니·오빠·형·누나 같은 호칭이 달라지기 때문이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c12',
    category: _speech,
    question: (
      'You meet a stranger of a similar age. How should you speak?',
      '처음 만난 비슷한 나이의 사람에게 어떻게 말해야 할까요?',
    ),
    options: [
      ('Banmal (casual speech) right away', '바로 반말을 쓴다'),
      (
        'Jondaetmal (polite speech) until you agree otherwise',
        '서로 편하게 하자고 하기 전까지 존댓말을 쓴다'
      ),
      ('Only English', '영어만 쓴다'),
    ],
    answer: 1,
    explanation: (
      'Use polite speech with people you just met. Switching to banmal usually happens after someone suggests "말 놓을까요?"',
      '처음 만난 사람에게는 존댓말을 쓰고, "말 놓을까요?"라고 서로 합의한 뒤에 반말을 써요.',
    ),
  ),
  CultureQuestion(
    id: 'c13',
    category: _speech,
    question: (
      'How should you address your professor?',
      '교수님을 부를 때 어떻게 불러야 할까요?',
    ),
    options: [
      ('By their first name', '이름만 부른다'),
      ('"Seonsaengnim-ah"', '"선생아"'),
      ('"Gyosunim" (Professor + honorific)', '"교수님"'),
    ],
    answer: 2,
    explanation: (
      'Use the title with the honorific 님, e.g. 교수님 or 김 교수님. Calling an elder by name is rude.',
      '"교수님", "김 교수님"처럼 직함에 "님"을 붙여요. 윗사람의 이름만 부르는 건 무례해요.',
    ),
  ),
  CultureQuestion(
    id: 'c14',
    category: _speech,
    question: (
      'A Korean friend asks "밥 먹었어?" (Did you eat?). What do they usually mean?',
      '한국 친구가 "밥 먹었어?"라고 물으면 보통 무슨 뜻일까요?',
    ),
    options: [
      ('They want you to buy them food', '밥을 사달라는 뜻'),
      ('It is a friendly greeting, like "How are you?"', '"잘 지내?" 같은 친근한 인사'),
      ('They think you look hungry', '배고파 보인다는 뜻'),
    ],
    answer: 1,
    explanation: (
      '"밥 먹었어?" is a common way of showing care, similar to "How are you doing?"',
      '"밥 먹었어?"는 안부를 묻고 관심을 표현하는 흔한 인사말이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c15',
    category: _speech,
    question: (
      'What does "언니" mean when a woman says it?',
      '여성이 "언니"라고 부르는 사람은 누구일까요?',
    ),
    options: [
      (
        'An older woman (older sister / close older female)',
        '나이가 많은 여성(언니, 친한 여자 선배)'
      ),
      ('A younger man', '어린 남성'),
      ('A teacher', '선생님'),
    ],
    answer: 0,
    explanation: (
      'Women call older women 언니 and older men 오빠. Men use 누나 and 형.',
      '여성은 나이 많은 여성을 "언니", 남성을 "오빠"라고 불러요. 남성은 "누나", "형"을 써요.',
    ),
  ),
  CultureQuestion(
    id: 'c16',
    category: _speech,
    question: (
      'What do Koreans usually say when answering the phone?',
      '한국에서 전화를 받을 때 보통 뭐라고 할까요?',
    ),
    options: [
      ('"ahn-nyuhng-hee gah-seh-yo"', '"안녕히 가세요"'),
      ('"yuh-boh-seh-yo"', '"여보세요"'),
      ('"jahl muhk-get-sseum-nee-dah"', '"잘 먹겠습니다"'),
    ],
    answer: 1,
    explanation: (
      '"여보세요" (yuh-boh-seh-yo) is the standard "Hello?" on the phone.',
      '"여보세요"는 전화를 받을 때 쓰는 기본 인사예요.',
    ),
  ),
  CultureQuestion(
    id: 'c17',
    category: _speech,
    question: (
      'What do you say before starting a meal someone prepared or paid for?',
      '누군가 차려주거나 사준 음식을 먹기 전에 뭐라고 할까요?',
    ),
    options: [
      ('"jahl muhk-get-sseum-nee-dah"', '"잘 먹겠습니다"'),
      ('"soo-goh-hah-shyuht-sseum-nee-dah"', '"수고하셨습니다"'),
      ('"sheel-leh-hahm-nee-dah"', '"실례합니다"'),
    ],
    answer: 0,
    explanation: (
      'Say "잘 먹겠습니다" (jahl muhk-get-sseum-nee-dah) before eating and "잘 먹었습니다" (jahl muh-guht-sseum-nee-dah) after the meal.',
      '먹기 전에는 "잘 먹겠습니다", 다 먹은 후에는 "잘 먹었습니다"라고 해요.',
    ),
  ),
  CultureQuestion(
    id: 'c18',
    category: _speech,
    question: (
      'In a KakaoTalk chat, what does "ㅋㅋㅋ" mean?',
      '카카오톡에서 "ㅋㅋㅋ"는 무슨 뜻일까요?',
    ),
    options: [
      ('I am angry', '화났어'),
      ('Okay, got it', '알겠어'),
      ('Laughing (like "haha")', '웃음 ("하하")'),
    ],
    answer: 2,
    explanation: (
      'ㅋㅋ comes from the sound of laughing (크크). ㅎㅎ is a softer laugh.',
      'ㅋㅋ는 웃음소리 "크크"에서 왔어요. ㅎㅎ는 좀 더 부드러운 웃음이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c19',
    category: _speech,
    question: (
      'In KakaoTalk, what does the small yellow number "1" next to your message mean?',
      '카카오톡 메시지 옆의 노란 숫자 "1"은 무슨 뜻일까요?',
    ),
    options: [
      ('The message failed to send', '전송 실패'),
      ('One person has not read it yet', '아직 읽지 않은 사람이 1명 있음'),
      ('You got one like', '좋아요 1개를 받음'),
    ],
    answer: 1,
    explanation: (
      'The number shows how many people in the chat have not read the message yet.',
      '숫자는 그 메시지를 아직 읽지 않은 사람 수를 뜻해요.',
    ),
  ),
  CultureQuestion(
    id: 'c20',
    category: _speech,
    question: (
      'How do you give or receive something from an elder?',
      '어른에게 물건을 주거나 받을 때 어떻게 할까요?',
    ),
    options: [
      ('Toss it gently', '살짝 던져서 준다'),
      ('Use one hand only', '한 손으로 주고받는다'),
      (
        'Use two hands (or support your arm with the other hand)',
        '두 손으로, 또는 한 손으로 팔을 받치고 주고받는다'
      ),
    ],
    answer: 2,
    explanation: (
      'Using two hands — for money, cards, gifts or drinks — shows respect.',
      '돈, 명함, 선물, 술잔 등을 두 손으로 주고받는 것이 예의예요.',
    ),
  ),

  // ---------------- Holidays ----------------
  CultureQuestion(
    id: 'c21',
    category: _holiday,
    question: (
      'What do Koreans traditionally eat on Seollal (Lunar New Year)?',
      '설날에 전통적으로 먹는 음식은 무엇일까요?',
    ),
    options: [
      ('Tteokguk (rice cake soup)', '떡국'),
      ('Songpyeon', '송편'),
      ('Samgyetang', '삼계탕'),
    ],
    answer: 0,
    explanation: (
      'Eating tteokguk on Seollal traditionally means you become one year older.',
      '설날에 떡국을 먹으면 한 살 더 먹는다는 말이 있어요.',
    ),
  ),
  CultureQuestion(
    id: 'c22',
    category: _holiday,
    question: (
      'What is the special food of Chuseok (Korean Thanksgiving)?',
      '추석의 대표 음식은 무엇일까요?',
    ),
    options: [
      ('Japchae', '잡채'),
      ('Songpyeon (half-moon rice cakes)', '송편'),
      ('Naengmyeon', '냉면'),
    ],
    answer: 1,
    explanation: (
      'Families make songpyeon together for Chuseok, a harvest holiday on the 15th day of the 8th lunar month.',
      '추석(음력 8월 15일)에는 가족이 모여 송편을 빚어요.',
    ),
  ),
  CultureQuestion(
    id: 'c23',
    category: _holiday,
    question: (
      'On Seollal, children do a deep bow to elders. What is it called?',
      '설날에 아이들이 어른께 큰절을 올리는 것을 무엇이라고 할까요?',
    ),
    options: [
      ('Jesa', '제사'),
      ('Seongmyo', '성묘'),
      ('Sebae', '세배'),
    ],
    answer: 2,
    explanation: (
      'After sebae, elders give good wishes and often New Year money called sebaetdon.',
      '세배를 하면 어른들이 덕담과 함께 세뱃돈을 주시곤 해요.',
    ),
  ),
  CultureQuestion(
    id: 'c24',
    category: _holiday,
    question: (
      'What happens in Korea on November 11?',
      '한국에서 11월 11일은 어떤 날일까요?',
    ),
    options: [
      ('Pepero Day — people give stick-shaped snacks', '빼빼로데이 — 막대 과자를 주고받아요'),
      ('Kimchi Day — schools close', '김치의 날 — 학교가 쉬어요'),
      ('Independence Day', '독립기념일'),
    ],
    answer: 0,
    explanation: (
      '11/11 looks like four sticks, so friends and couples exchange Pepero snacks.',
      '11월 11일이 막대 모양 같아서 친구나 연인끼리 빼빼로를 주고받아요.',
    ),
  ),
  CultureQuestion(
    id: 'c25',
    category: _holiday,
    question: (
      'On Parents\' Day (May 8), what do children traditionally give their parents?',
      '어버이날(5월 8일)에 자녀들이 부모님께 전통적으로 드리는 것은?',
    ),
    options: [
      ('Roses', '장미'),
      ('Carnations', '카네이션'),
      ('Sunflowers', '해바라기'),
    ],
    answer: 1,
    explanation: (
      'Red carnations are given to parents on May 8 and to teachers on Teachers\' Day (May 15).',
      '어버이날에는 부모님께, 스승의 날(5월 15일)에는 선생님께 카네이션을 드려요.',
    ),
  ),
  CultureQuestion(
    id: 'c26',
    category: _holiday,
    question: (
      'Which day is Children\'s Day in Korea?',
      '한국의 어린이날은 언제일까요?',
    ),
    options: [
      ('June 1', '6월 1일'),
      ('April 5', '4월 5일'),
      ('May 5', '5월 5일'),
    ],
    answer: 2,
    explanation: (
      'May 5 is a public holiday. May is often called "Family Month" in Korea.',
      '5월 5일은 공휴일이에요. 그래서 5월을 "가정의 달"이라고도 해요.',
    ),
  ),
  CultureQuestion(
    id: 'c27',
    category: _holiday,
    question: (
      'What do Koreans eat on Dongji (the winter solstice)?',
      '동지에 먹는 전통 음식은 무엇일까요?',
    ),
    options: [
      ('Patjuk (red bean porridge)', '팥죽'),
      ('Bibimbap', '비빔밥'),
      ('Tteokbokki', '떡볶이'),
    ],
    answer: 0,
    explanation: (
      'Red beans were believed to drive away bad spirits on the longest night of the year.',
      '붉은 팥이 나쁜 기운을 쫓아낸다고 믿어서 1년 중 밤이 가장 긴 동지에 팥죽을 먹어요.',
    ),
  ),
  CultureQuestion(
    id: 'c28',
    category: _holiday,
    question: (
      'What is a popular dish on the hottest summer days (boknal)?',
      '한여름 복날에 많이 먹는 음식은?',
    ),
    options: [
      ('Patbingsu only', '팥빙수만'),
      ('Samgyetang (ginseng chicken soup)', '삼계탕'),
      ('Tteokguk', '떡국'),
    ],
    answer: 1,
    explanation: (
      'Koreans eat hot samgyetang on boknal to regain energy — "fighting heat with heat" (이열치열).',
      '복날에는 기운을 보충하려고 뜨거운 삼계탕을 먹어요. "이열치열"이라는 말도 있죠.',
    ),
  ),
  CultureQuestion(
    id: 'c29',
    category: _holiday,
    question: (
      'On Jeongwol Daeboreum (first full moon), what do people crack with their teeth?',
      '정월 대보름에 깨물어 먹는 것은 무엇일까요?',
    ),
    options: [
      ('Ice cubes', '얼음'),
      ('Candy', '사탕'),
      ('Nuts like walnuts and peanuts (bureom)', '호두, 땅콩 같은 부럼'),
    ],
    answer: 2,
    explanation: (
      'Cracking bureom is believed to keep your teeth healthy and prevent skin troubles for the year.',
      '부럼을 깨물면 한 해 동안 이가 튼튼하고 부스럼이 나지 않는다고 믿었어요.',
    ),
  ),
  CultureQuestion(
    id: 'c30',
    category: _holiday,
    question: (
      'What is "kimjang"?',
      '"김장"이란 무엇일까요?',
    ),
    options: [
      (
        'Making a large amount of kimchi together for winter',
        '겨울을 위해 함께 김치를 많이 담그는 것'
      ),
      ('A kimchi festival in summer', '여름 김치 축제'),
      ('A store that sells kimchi', '김치를 파는 가게'),
    ],
    answer: 0,
    explanation: (
      'Families and neighbors make kimchi together in late autumn. Kimjang is on UNESCO\'s Intangible Cultural Heritage list.',
      '늦가을에 가족과 이웃이 모여 김치를 담가요. 김장 문화는 유네스코 인류무형문화유산이에요.',
    ),
  ),

  // ---------------- Daily life ----------------
  CultureQuestion(
    id: 'c31',
    category: _daily,
    question: (
      'You are invited to a Korean friend\'s home. What should you do at the door?',
      '한국 친구 집에 초대받았어요. 현관에서 어떻게 해야 할까요?',
    ),
    options: [
      ('Keep your shoes on', '신발을 신은 채 들어간다'),
      ('Take off your shoes', '신발을 벗고 들어간다'),
      ('Put on a hat', '모자를 쓴다'),
    ],
    answer: 1,
    explanation: (
      'Koreans take off their shoes at the entrance (현관) because people sit and sleep on heated floors (ondol).',
      '한국은 바닥 난방(온돌) 위에서 앉고 생활하기 때문에 현관에서 신발을 벗어요.',
    ),
  ),
  CultureQuestion(
    id: 'c32',
    category: _daily,
    question: (
      'What is a common housewarming (집들이) gift in Korea?',
      '한국에서 집들이 선물로 흔한 것은?',
    ),
    options: [
      ('A clock', '시계'),
      ('Knives', '칼'),
      ('Toilet paper or laundry detergent', '휴지나 세제'),
    ],
    answer: 2,
    explanation: (
      'It is only a popular saying, but people say these became common housewarming gifts because toilet paper means "may things unroll smoothly for you" and detergent means "may your happiness grow like detergent bubbles."',
      '속설에 불과하긴 하지만 휴지는 "일이 술술 풀려라", 세제는 "세제 거품처럼 행복이 불어나라" 라는 의미로 집들이 선물로 많이 주기 시작했다는 말이 있어요.',
    ),
  ),
  CultureQuestion(
    id: 'c33',
    category: _daily,
    question: (
      'How should you throw away food scraps in Korea?',
      '한국에서 음식물 쓰레기는 어떻게 버릴까요?',
    ),
    options: [
      ('Separately, in a food waste bin or bag', '음식물 쓰레기 전용 통이나 봉투에 따로'),
      ('Mixed with general trash', '일반 쓰레기와 섞어서'),
      ('In the recycling box', '재활용 상자에'),
    ],
    answer: 0,
    explanation: (
      'Korea separates food waste, recyclables and general trash. General trash goes in paid volume-rate bags (종량제 봉투).',
      '음식물, 재활용, 일반 쓰레기를 분리해요. 일반 쓰레기는 종량제 봉투에 버려요.',
    ),
  ),
  CultureQuestion(
    id: 'c34',
    category: _daily,
    question: (
      'Who are the pink seats on the Seoul subway reserved for?',
      '서울 지하철의 분홍색 좌석은 누구를 위한 자리일까요?',
    ),
    options: [
      ('Couples', '커플'),
      ('Pregnant women', '임산부'),
      ('Students', '학생'),
    ],
    answer: 1,
    explanation: (
      'Pink seats are for pregnant women. Seats at the ends of cars are for the elderly, disabled and pregnant.',
      '분홍색 좌석은 임산부 배려석이에요. 칸 끝의 좌석은 노약자석이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c35',
    category: _daily,
    question: (
      'What is a jjimjilbang?',
      '찜질방은 어떤 곳일까요?',
    ),
    options: [
      ('A Korean bathhouse and sauna with rest areas', '목욕탕과 사우나, 휴게 공간이 있는 곳'),
      ('A karaoke room', '노래방'),
      ('A PC gaming café', 'PC방'),
    ],
    answer: 0,
    explanation: (
      'At the bath area you wash before entering the tubs. In shared areas you wear the provided clothes.',
      '탕에 들어가기 전에 먼저 씻고, 공용 공간에서는 제공되는 찜질복을 입어요.',
    ),
  ),
  CultureQuestion(
    id: 'c36',
    category: _daily,
    question: (
      'What does "빨리빨리" culture describe?',
      '"빨리빨리" 문화는 무엇을 뜻할까요?',
    ),
    options: [
      ('Eating very slowly', '아주 천천히 먹는 문화'),
      ('Always arriving late', '항상 늦게 오는 문화'),
      (
        'Valuing speed — fast delivery, fast service, fast internet',
        '빠른 배달, 빠른 서비스 등 속도를 중시하는 문화'
      ),
    ],
    answer: 2,
    explanation: (
      '"Ppalli-ppalli" ("hurry hurry") reflects how much speed and efficiency are valued in Korean life.',
      '"빨리빨리"는 한국 생활에서 속도와 효율을 중요하게 여기는 모습을 나타내요.',
    ),
  ),
  CultureQuestion(
    id: 'c37',
    category: _daily,
    question: (
      'What does "눈치" (nunchi) mean?',
      '"눈치"란 무엇일까요?',
    ),
    options: [
      (
        'The ability to read the mood and others\' feelings',
        '분위기와 다른 사람의 마음을 알아채는 능력'
      ),
      ('A kind of eye makeup', '눈 화장의 한 종류'),
      ('Being very direct', '아주 직설적으로 말하는 것'),
    ],
    answer: 0,
    explanation: (
      'Having good nunchi means sensing what others think or need without them saying it.',
      '눈치가 빠르다는 건 말하지 않아도 상대의 생각이나 상황을 잘 알아챈다는 뜻이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c38',
    category: _daily,
    question: (
      'What is "정" (jeong)?',
      '"정"이란 무엇일까요?',
    ),
    options: [
      ('A type of rice cake', '떡의 한 종류'),
      (
        'A deep feeling of affection and attachment between people',
        '사람 사이의 깊은 애정과 유대감'
      ),
      ('A formal greeting', '격식 있는 인사말'),
    ],
    answer: 1,
    explanation: (
      'Jeong is the warm bond that grows over time between friends, neighbors or even classmates.',
      '정은 친구, 이웃, 동기 사이에 시간이 지나며 쌓이는 따뜻한 유대감이에요.',
    ),
  ),
  CultureQuestion(
    id: 'c39',
    category: _daily,
    question: (
      'How do Koreans usually beckon someone to come over?',
      '한국에서 누군가를 손짓으로 부를 때 어떻게 할까요?',
    ),
    options: [
      ('Curl one finger with the palm up', '손바닥을 위로 하고 검지를 까딱인다'),
      ('Whistle loudly', '크게 휘파람을 분다'),
      ('Wave the hand with the palm facing down', '손바닥을 아래로 하고 손을 흔든다'),
    ],
    answer: 2,
    explanation: (
      'Beckoning with one finger palm-up is used for animals and seen as rude. Use the palm-down wave.',
      '손가락 하나로 까딱이는 건 동물을 부를 때 쓰는 동작이라 무례해요. 손바닥을 아래로 해서 불러요.',
    ),
  ),
  CultureQuestion(
    id: 'c40',
    category: _daily,
    question: (
      'On the day of the Suneung (college entrance exam), what happens in Korea?',
      '수능 날 한국에서는 어떤 일이 일어날까요?',
    ),
    options: [
      ('Everyone goes to the beach', '모두 바다에 가요'),
      (
        'Many offices start late, and planes avoid flying during the listening test',
        '많은 회사가 늦게 출근하고, 듣기 평가 시간에는 비행기 이착륙을 멈춰요'
      ),
      ('Shops give away free kimchi', '가게에서 김치를 무료로 나눠줘요'),
    ],
    answer: 1,
    explanation: (
      'The whole country helps test-takers: later work hours to ease traffic and no flights during the English listening section.',
      '수험생을 위해 출근 시간이 늦춰지고, 영어 듣기 평가 시간에는 비행기 이착륙이 금지돼요.',
    ),
  ),

  // ---------------- Campus ----------------
  CultureQuestion(
    id: 'c41',
    category: _campus,
    question: (
      'At a Korean university, what is a "선배" (sunbae)?',
      '대학에서 "선배"는 누구를 말할까요?',
    ),
    options: [
      ('A student who entered school before you', '나보다 먼저 입학한 학생'),
      ('Your professor', '교수님'),
      ('A student from another country', '외국에서 온 학생'),
    ],
    answer: 0,
    explanation: (
      'Sunbae entered before you; hubae (후배) entered after you. Sunbae often help and treat hubae to meals.',
      '먼저 들어온 사람은 선배, 나중에 들어온 사람은 후배예요. 선배가 후배에게 밥을 사주는 일도 많아요.',
    ),
  ),
  CultureQuestion(
    id: 'c42',
    category: _campus,
    question: (
      'A classmate asks "몇 학번이에요?" What are they asking?',
      '동기가 "몇 학번이에요?"라고 물었어요. 무엇을 묻는 걸까요?',
    ),
    options: [
      ('Your phone number', '전화번호'),
      ('Your student ID password', '학생증 비밀번호'),
      ('The year you entered university', '대학에 입학한 연도'),
    ],
    answer: 2,
    explanation: (
      'Hakbeon (e.g. 25학번 = entered in 2025) helps people figure out sunbae/hubae relationships.',
      '학번(예: 25학번 = 2025년 입학)으로 선후배 관계를 알 수 있어요.',
    ),
  ),
  CultureQuestion(
    id: 'c43',
    category: _campus,
    question: (
      'What is an "MT" in Korean university life?',
      '대학 생활에서 "MT"란 무엇일까요?',
    ),
    options: [
      ('A midterm exam', '중간고사'),
      ('A group overnight trip to bond with classmates', '친목을 위한 단체 1박 여행'),
      ('A math tutoring class', '수학 과외'),
    ],
    answer: 1,
    explanation: (
      'MT ("Membership Training") is a trip where departments or clubs play games and get to know each other.',
      'MT(Membership Training)는 학과나 동아리가 함께 여행을 가서 친해지는 행사예요.',
    ),
  ),
  CultureQuestion(
    id: 'c44',
    category: _campus,
    question: (
      'A sunbae says "내가 살게" (I\'ll pay) after a meal. What is a nice response?',
      '선배가 식사 후 "내가 살게"라고 했어요. 좋은 반응은?',
    ),
    options: [
      (
        'Thank them, and offer to buy coffee next time',
        '감사 인사를 하고, 다음에 커피를 사겠다고 한다'
      ),
      ('Insist on paying everything yourself', '무조건 내가 다 내겠다고 고집한다'),
      ('Leave without saying anything', '아무 말 없이 나간다'),
    ],
    answer: 0,
    explanation: (
      'A common custom is "you buy the meal, I buy the coffee" (밥은 선배가, 커피는 후배가).',
      '"밥은 선배가 사고, 커피는 후배가 산다"는 문화가 흔해요. 고마움을 꼭 표현하세요.',
    ),
  ),
  CultureQuestion(
    id: 'c45',
    category: _campus,
    question: (
      'When you meet your professor in the hallway, what should you do?',
      '복도에서 교수님을 만났을 때 어떻게 해야 할까요?',
    ),
    options: [
      ('Pretend not to see them', '못 본 척한다'),
      ('Wave and say "Hi!"', '손을 흔들며 "안녕!"이라고 한다'),
      ('Bow slightly and say "안녕하세요"', '가볍게 고개 숙여 "안녕하세요"라고 인사한다'),
    ],
    answer: 2,
    explanation: (
      'A light bow with "안녕하세요" is the polite greeting for professors and elders.',
      '교수님이나 어른께는 가볍게 목례하며 "안녕하세요"라고 인사해요.',
    ),
  ),

  // ---------------- Ceremonies ----------------
  CultureQuestion(
    id: 'c46',
    category: _events,
    question: (
      'What color clothes should you wear to a Korean funeral?',
      '한국 장례식장에 갈 때 어떤 색 옷을 입어야 할까요?',
    ),
    options: [
      ('Bright red', '밝은 빨간색'),
      ('Black or dark, plain clothes', '검은색 또는 어두운 단정한 옷'),
      ('White with flower patterns', '꽃무늬 흰 옷'),
    ],
    answer: 1,
    explanation: (
      'Wear black or dark, simple clothes. Guests usually give condolence money (부의금) in a white envelope.',
      '검은색이나 어두운 단정한 옷을 입고, 보통 흰 봉투에 부의금을 넣어 전해요.',
    ),
  ),
  CultureQuestion(
    id: 'c47',
    category: _events,
    question: (
      'What do guests usually give at a Korean wedding?',
      '한국 결혼식에서 하객들은 보통 무엇을 줄까요?',
    ),
    options: [
      ('Cash gift in an envelope (축의금)', '봉투에 넣은 축의금'),
      ('A live plant', '화분'),
      ('Nothing at all', '아무것도 주지 않아요'),
    ],
    answer: 0,
    explanation: (
      'Guests hand 축의금 at the reception desk and then usually enjoy a buffet meal.',
      '하객은 접수대에 축의금을 내고, 보통 식사(뷔페)를 하고 가요.',
    ),
  ),

  // ---------------- Customs ----------------
  CultureQuestion(
    id: 'c48',
    category: _belief,
    question: (
      'Why do many Koreans avoid writing a living person\'s name in red ink?',
      '많은 한국인이 살아 있는 사람의 이름을 빨간 펜으로 쓰지 않는 이유는?',
    ),
    options: [
      ('Red ink is expensive', '빨간 잉크가 비싸서'),
      ('It is only for teachers', '선생님만 쓰는 색이라서'),
      (
        'Red names were traditionally written for the dead',
        '예로부터 돌아가신 분의 이름을 빨간색으로 썼기 때문에'
      ),
    ],
    answer: 2,
    explanation: (
      'Writing a living person\'s name in red is seen as bad luck. Use black or blue instead.',
      '살아 있는 사람의 이름을 빨간색으로 쓰면 불길하다고 여겨요. 검은색이나 파란색을 쓰세요.',
    ),
  ),
  CultureQuestion(
    id: 'c49',
    category: _belief,
    question: (
      'Why do some Korean elevators show "F" instead of the 4th floor?',
      '일부 한국 엘리베이터에서 4층을 "F"로 표시하는 이유는?',
    ),
    options: [
      (
        'The number 4 (사) sounds like the word for death (死)',
        '숫자 4(사)가 죽을 사(死)와 발음이 같아서'
      ),
      ('F means "First"', 'F가 "첫 번째"라는 뜻이라서'),
      ('The 4th floor is always a food court', '4층은 항상 푸드코트라서'),
    ],
    answer: 0,
    explanation: (
      '4 is considered unlucky, so buildings sometimes use "F" (Four) or skip it.',
      '4를 불길한 숫자로 여겨서 "F"(Four)로 표시하거나 아예 빼기도 해요.',
    ),
  ),
  CultureQuestion(
    id: 'c50',
    category: _belief,
    question: (
      'Before an important exam, what do Koreans avoid eating, and why?',
      '중요한 시험 전에 한국인들이 피하는 음식과 그 이유는?',
    ),
    options: [
      ('Rice — it makes you sleepy', '밥 — 졸리게 해서'),
      (
        'Miyeokguk (seaweed soup) — it is slippery, like "slipping" (failing) the exam',
        '미역국 — 미끄러워서 시험에서 "미끄러진다(떨어진다)"는 의미라서'
      ),
      ('Apples — they are too sweet', '사과 — 너무 달아서'),
    ],
    answer: 1,
    explanation: (
      'Instead, people give sticky yeot or chapssaltteok so you "stick" (pass, 붙다) to the school.',
      '대신 끈적한 엿이나 찹쌀떡을 선물해서 시험에 "붙으라(합격하라)"고 응원해요.',
    ),
  ),
];
