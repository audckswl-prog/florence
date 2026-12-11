import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/florence_loader.dart';
import '../../../data/models/user_book_model.dart';
import '../../library/providers/library_providers.dart';
import '../widgets/memo_book_tile.dart';

class MemoScreen extends ConsumerWidget {
  const MemoScreen({super.key}); // Screen for memo list

  int _compareByRecentStart(UserBook a, UserBook b) {
    final dateDiff = b.readingStartedSortDate.compareTo(
      a.readingStartedSortDate,
    );
    if (dateDiff != 0) return dateDiff;
    return a.isbn.compareTo(b.isbn);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(userBooksProvider);

    return booksAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.ivory,
        body: Center(child: FlorenceLoader()),
      ),
      error: (err, stack) => Scaffold(
        backgroundColor: AppColors.ivory,
        body: Center(child: Text('Error: $err')),
      ),
      data: (userBooks) {
        // Filter out 'wish' books, as memos are usually for read/reading books
        final memoBooks = userBooks
            .where((b) => b.status == 'reading' || b.status == 'read')
            .toList();

        // 책이 하나도 없을 때만 상단 안내 문구 노출
        if (memoBooks.isEmpty) {
          return Scaffold(
            backgroundColor: AppColors.ivory,
            appBar: AppBar(
              backgroundColor: AppColors.ivory,
              elevation: 0,
              toolbarHeight: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(70),
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(
                    top: 10,
                    bottom: 20,
                    left: 24,
                    right: 24,
                  ),
                  child: Text(
                    '이 곳에서 메모를 작성하고\n그동안 메모한 것들을 확인하실 수 있습니다.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.burgundy.withValues(alpha: 0.8),
                      fontSize: 13,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.edit_note,
                    size: 64,
                    color: AppColors.greyLight,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '메모를 남길 책이 없습니다.\n서재에서 읽고 있는 책이나 읽은 책을 추가해보세요.',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        // 최근에 읽기 시작한 책이 맨 위로 오도록 정렬
        final readingBooks =
            memoBooks.where((b) => b.status == 'reading').toList()
              ..sort(_compareByRecentStart);
        final readBooks = memoBooks.where((b) => b.status == 'read').toList()
          ..sort(_compareByRecentStart);

        return DefaultTabController(
          length: 2,
          initialIndex: readingBooks.isEmpty && readBooks.isNotEmpty ? 1 : 0,
          child: Scaffold(
            backgroundColor: AppColors.ivory,
            appBar: AppBar(
              backgroundColor: AppColors.ivory,
              elevation: 0,
              toolbarHeight: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(52),
                child: TabBar(
                  indicatorColor: AppColors.burgundy,
                  indicatorWeight: 2.5,
                  dividerColor: AppColors.greyLight.withValues(alpha: 0.3),
                  labelColor: AppColors.burgundy,
                  unselectedLabelColor: AppColors.grey,
                  labelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Pretendard',
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Pretendard',
                  ),
                  overlayColor: WidgetStateProperty.all(Colors.transparent),
                  tabs: const [
                    Tab(text: '읽는 중'),
                    Tab(text: '다 읽은 책'),
                  ],
                ),
              ),
            ),
            body: TabBarView(
              children: [
                _MemoBookList(
                  books: readingBooks,
                  emptyMessage: '현재 읽고 있는 책이 없습니다.\n서재에서 읽고 있는 책을 추가해보세요.',
                ),
                _MemoBookList(
                  books: readBooks,
                  emptyMessage: '아직 다 읽은 책이 없습니다.\n완독한 책의 메모를 이곳에서 확인해보세요.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MemoBookList extends StatelessWidget {
  final List<UserBook> books;
  final String emptyMessage;

  const _MemoBookList({required this.books, required this.emptyMessage});

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.edit_note,
                size: 56,
                color: AppColors.greyLight,
              ),
              const SizedBox(height: 16),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.grey,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      itemCount: books.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: 0), // Tile has bottom margin
      itemBuilder: (context, index) {
        final userBook = books[index];
        return MemoBookTile(userBook: userBook);
      },
    );
  }
}
