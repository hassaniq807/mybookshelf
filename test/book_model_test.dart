import 'package:flutter_test/flutter_test.dart';
import 'package:book_tracker/models/book_item.dart';

void main() {
  test('ApiBook parses Open Library JSON and handles missing fields', () {
    final ApiBook fullBook = ApiBook.fromApiJson({
      'key': '/works/OL123W',
      'title': 'Clean Code',
      'author_name': ['Robert C. Martin'],
      'first_publish_year': 2008,
      'number_of_pages_median': 464,
      'cover_i': 8065615,
      'subject': ['Software engineering'],
    });

    expect(fullBook.id, '/works/OL123W');
    expect(fullBook.title, 'Clean Code');
    expect(fullBook.author, 'Robert C. Martin');
    expect(fullBook.publishYear, 2008);
    expect(fullBook.estimatedPages, 464);
    expect(
      fullBook.coverUrl,
      'https://covers.openlibrary.org/b/id/8065615-M.jpg',
    );
    expect(fullBook.getCategoryLabel(), 'Software engineering');

    final ApiBook sparseBook = ApiBook.fromApiJson({'title': 'Unknown Draft'});
    expect(sparseBook.author, 'Unknown Author');
    expect(sparseBook.coverUrl, '');
    expect(sparseBook.publishYear, 0);
  });

  test('SavedBook enforces encapsulation and status progression', () {
    final SavedBook book = SavedBook(
      id: 'doc_1',
      userId: 'uid_1',
      workKey: '/works/OL123W',
      title: 'Flutter Basics',
      author: 'Ali Ahmed',
      coverUrl: '',
      publishYear: 2025,
      totalPages: 200,
    );

    expect(book.status, 'Want to Read');
    expect(book.updateProgress(-10), false);
    expect(book.pagesRead, 0);

    expect(book.updateProgress(50), true);
    expect(book.pagesRead, 50);
    expect(book.status, 'Reading');
    expect(book.getProgressRatio(), 0.25);

    book.updateProgress(300);
    expect(book.pagesRead, 200);
    expect(book.status, 'Finished');

    expect(book.setRating(6), false);
    expect(book.rating, 0);
    expect(book.setRating(5), true);
    expect(book.rating, 5);
  });

  test('Polymorphism works across ReadingMaterial subclasses', () {
    final List<ReadingMaterial> items = [
      ApiBook(
        id: '1',
        title: 'Dart Guide',
        author: 'Sara',
        coverUrl: '',
        publishYear: 2024,
        subject: 'Programming',
      ),
      SavedBook(
        id: '2',
        userId: 'u1',
        workKey: '/works/2',
        title: 'Mobile Apps',
        author: 'Noor',
        coverUrl: '',
        publishYear: 2025,
        pagesRead: 30,
        totalPages: 100,
        status: 'Reading',
      ),
    ];

    expect(items[0].getCategoryLabel(), 'Programming');
    expect(items[1].getCategoryLabel(), 'My Shelf • Reading');
  });
}
