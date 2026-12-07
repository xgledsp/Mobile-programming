import 'package:flutter/material.dart';
import 'app_theme.dart';

class CulturePage extends StatelessWidget {
  const CulturePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: ResponsiveLayout(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Page title, same style as Home / Quests / Me.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      langOnly('Culture Coach', '문화 코치'),
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: darkText),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(bi('Quiz Mode', '퀴즈 모드'), style: const TextStyle(color: primaryBlue, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                langOnly('문화 상황 해설 · Why did that happen?', '문화 상황 해설 · 왜 그랬을까요?'),
                style: const TextStyle(fontSize: 13, color: lightText),
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderGray),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: primaryBlue),
                    const SizedBox(width: 8),
                    Text(bi('Situation', '상황', sep: ' '), style: const TextStyle(fontWeight: FontWeight.bold, color: darkText)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Text(
                bi(
                  'At my first group project meeting, a senior asked my age. I answered, then a second-year student bowed and called me "unnie". Was I rude?',
                  '첫 조별 과제 모임에서 한 선배가 제 나이를 물어봤어요. 대답했더니 2학년 학생이 고개 숙여 인사하며 저를 "언니"라고 불렀어요. 제가 무례했던 걸까요?',
                  sep: '\n',
                ),
                style: const TextStyle(fontSize: 15, height: 1.5, color: darkText),
              ),
              const SizedBox(height: 24),

              Text(bi('QUESTION 1', '질문 1'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: lightText)),
              const SizedBox(height: 12),
              _buildOption('A', bi("You weren't rude — they're just being friendly", '무례하지 않았어요. 친근하게 대한 거예요', sep: '\n'), false),
              const SizedBox(height: 12),
              _buildOption('B', bi('Yes, you should have asked their age first', '네, 먼저 상대의 나이를 물어봤어야 해요', sep: '\n'), false),
              const SizedBox(height: 12),
              _buildOption('C', bi('You were rude by speaking informally', '반말을 써서 무례했어요', sep: '\n'), false),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('${bi('Next question', '다음 질문', sep: ' ')} →', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildOption(String label, String text, bool isSelected) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSelected ? primaryBlue.withOpacity(0.1) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isSelected ? primaryBlue : borderGray, width: isSelected ? 2 : 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isSelected ? primaryBlue : bgColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(label, style: TextStyle(color: isSelected ? Colors.white : lightText, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 14, color: darkText, height: 1.4)),
          )
        ],
      ),
    );
  }
}