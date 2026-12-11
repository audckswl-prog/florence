import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:florence/data/models/ai_promotion_model.dart';
import 'package:florence/data/models/book_model.dart';
import 'package:florence/data/models/memo_model.dart';
import 'package:florence/data/models/user_book_model.dart';
import 'package:florence/features/library/providers/ai_promotion_provider.dart';
import 'package:florence/features/library/providers/library_providers.dart';
import 'package:florence/features/library/widgets/book_detail_modal.dart';
import 'package:florence/features/memo/providers/memo_providers.dart';
import 'package:florence/features/memo/screens/memo_screen.dart';

Book _makeBook(String isbn, String title, {int pageCount = 300}) {
  return Book(
    title: title,
    author: '테스트 저자',
    pubDate: '2026-01-01',
    description: '설명',
    isbn: isbn,
    coverUrl: '',
    publisher: '테스트 출판사',
    categoryName: '',
    link: '',
    pageCount: pageCount,
  );
}

UserBook _makeUserBook({
  required String id,
  required String isbn,
  required String title,
  required String status,
  DateTime? startedAt,
  DateTime? finishedAt,
  DateTime? createdAt,
}) {
  return UserBook(
    id: id,
    userId: 'user-1',
    isbn: isbn,
    status: status,
    startedAt: startedAt,
    finishedAt: finishedAt,
    createdAt: createdAt,
    book: _makeBook(isbn, title),
  );
}

void main() {
  group('MemoScreen tests', () {
    testWidgets('shows guidance text and hides tabs when no reading/read books exist', (
      tester,
    ) async {
      final wishOnly = [
        _makeUserBook(
          id: '1',
          isbn: '111',
          title: '읽고 싶은 책',
          status: 'wish',
          createdAt: DateTime(2026, 10, 1),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userBooksProvider.overrideWith((ref) async => wishOnly),
          ],
          child: const MaterialApp(home: MemoScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('이 곳에서 메모를 작성하고\n그동안 메모한 것들을 확인하실 수 있습니다.'),
        findsOneWidget,
      );
      expect(find.text('읽는 중'), findsNothing);
      expect(find.text('다 읽은 책'), findsNothing);
    });

    testWidgets(
      'hides guidance text, shows tabs, and sorts by most recently started first',
      (tester) async {
        final books = [
          _makeUserBook(
            id: 'r1',
            isbn: '101',
            title: '오래전 시작한 읽는 책',
            status: 'reading',
            startedAt: DateTime(2026, 1, 10),
            createdAt: DateTime(2026, 1, 10),
          ),
          _makeUserBook(
            id: 'r2',
            isbn: '102',
            title: '가장 최근 시작한 읽는 책',
            status: 'reading',
            startedAt: DateTime(2026, 12, 1),
            createdAt: DateTime(2026, 12, 1),
          ),
          _makeUserBook(
            id: 'r3',
            isbn: '103',
            title: '중간에 시작한 읽는 책',
            status: 'reading',
            startedAt: DateTime(2026, 6, 15),
            createdAt: DateTime(2026, 6, 15),
          ),
          _makeUserBook(
            id: 'd1',
            isbn: '201',
            title: '바로 완독 등록한 옛 책',
            status: 'read',
            startedAt: null,
            createdAt: DateTime(2026, 2, 1),
            finishedAt: DateTime(2026, 2, 1),
          ),
          _makeUserBook(
            id: 'd2',
            isbn: '202',
            title: '최근 시작 후 완독한 책',
            status: 'read',
            startedAt: DateTime(2026, 11, 20),
            createdAt: DateTime(2026, 11, 20),
            finishedAt: DateTime(2026, 11, 25),
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              userBooksProvider.overrideWith((ref) async => books),
              memosProvider.overrideWith((ref, isbn) async => <Memo>[]),
            ],
            child: const MaterialApp(home: MemoScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // 안내 문구는 숨겨지고 탭이 표시됨
        expect(
          find.text('이 곳에서 메모를 작성하고\n그동안 메모한 것들을 확인하실 수 있습니다.'),
          findsNothing,
        );
        expect(find.text('읽는 중'), findsOneWidget);
        expect(find.text('다 읽은 책'), findsOneWidget);

        // 읽는 중 탭: 최신 시작 순 정렬 검증 (y 좌표 비교)
        final recentY = tester.getTopLeft(find.text('가장 최근 시작한 읽는 책')).dy;
        final midY = tester.getTopLeft(find.text('중간에 시작한 읽는 책')).dy;
        final oldY = tester.getTopLeft(find.text('오래전 시작한 읽는 책')).dy;
        expect(recentY, lessThan(midY));
        expect(midY, lessThan(oldY));

        // 다 읽은 책은 읽는 중 탭에 보이지 않음
        expect(find.text('최근 시작 후 완독한 책'), findsNothing);

        // 다 읽은 책 탭으로 전환
        await tester.tap(find.text('다 읽은 책'));
        await tester.pumpAndSettle();

        final recentReadY = tester.getTopLeft(find.text('최근 시작 후 완독한 책')).dy;
        final oldReadY = tester.getTopLeft(find.text('바로 완독 등록한 옛 책')).dy;
        expect(recentReadY, lessThan(oldReadY));
      },
    );
  });

  group('BookDetailModal dismiss tests', () {
    Widget buildModalHost(
      Book book, {
      TargetPlatform platform = TargetPlatform.android,
    }) {
      final fakePromo = AIPromotionModel(
        isbn: book.isbn,
        hookTitle: '테스트 도슨트 제목',
        historicalBackground: '테스트 배경 설명입니다. ' * 40,
        closingQuestion: '당신의 선택은?',
      );

      return ProviderScope(
        overrides: [
          aiPromotionFutureProvider(book).overrideWith((ref) async => fakePromo),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet<dynamic>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => BookDetailModal(book: book),
                    );
                  },
                  child: const Text('Open Modal'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('dismisses when swiping down on modal content (Android)', (
      tester,
    ) async {
      final book = _makeBook('999', '테스트 도서');
      await tester.pumpWidget(
        buildModalHost(book, platform: TargetPlatform.android),
      );
      await tester.tap(find.text('Open Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsOneWidget);

      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(0, 500),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsNothing);
    });

    testWidgets('dismisses when swiping down on modal content (iOS)', (
      tester,
    ) async {
      final book = _makeBook('999', '테스트 도서');
      await tester.pumpWidget(
        buildModalHost(book, platform: TargetPlatform.iOS),
      );
      await tester.tap(find.text('Open Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsOneWidget);

      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(0, 500),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsNothing);
    });

    testWidgets('dismisses when tapping close (X) button', (tester) async {
      final book = _makeBook('999', '테스트 도서');
      await tester.pumpWidget(buildModalHost(book));
      await tester.tap(find.text('Open Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsNothing);
    });

    testWidgets('dismisses when tapping outside scrim above modal', (
      tester,
    ) async {
      final book = _makeBook('999', '테스트 도서');
      await tester.pumpWidget(buildModalHost(book));
      await tester.tap(find.text('Open Modal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsOneWidget);

      // 화면 최상단(모달 바깥 배경 영역) 탭
      await tester.tapAt(const Offset(200, 20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BookDetailModal), findsNothing);
    });
  });
}
