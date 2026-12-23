import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/book_item.dart';

// Handles Cloud Firestore CRUD operations for the user's saved books.
class BookDatabaseService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference get _booksRef => _db.collection('books');

  // Reads the signed-in user's books in real time.
  Stream<List<SavedBook>> streamUserBooks(String userId) {
    return _booksRef
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((QuerySnapshot snapshot) {
          final List<SavedBook> books = [];
          for (final QueryDocumentSnapshot doc in snapshot.docs) {
            final Map<String, dynamic> data =
                doc.data() as Map<String, dynamic>;
            books.add(SavedBook.fromMap(doc.id, data));
          }
          // Sort locally by title so no custom composite index is needed.
          books.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
          return books;
        });
  }

  // Adds a book fetched from Open Library API into Cloud Firestore.
  Future<bool> addBookFromApi({
    required String userId,
    required String userEmail,
    required ApiBook apiBook,
  }) async {
    // Check if the same workKey was already saved by this user.
    final QuerySnapshot existing = await _booksRef
        .where('userId', isEqualTo: userId)
        .get();
    for (final QueryDocumentSnapshot doc in existing.docs) {
      final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      if (data['workKey'] == apiBook.id) {
        return false;
      }
    }

    final SavedBook newBook = SavedBook(
      id: '',
      userId: userId,
      workKey: apiBook.id,
      title: apiBook.title,
      author: apiBook.author,
      coverUrl: apiBook.coverUrl,
      publishYear: apiBook.publishYear,
      totalPages: apiBook.estimatedPages,
      status: 'Want to Read',
    );

    final Map<String, dynamic> docData = newBook.toMap();
    docData['userEmail'] = userEmail;
    docData['createdAt'] = FieldValue.serverTimestamp();

    await _booksRef.add(docData);
    return true;
  }

  // Adds a custom book entered manually by the user.
  Future<void> addCustomBook({
    required String userId,
    required String userEmail,
    required String title,
    required String author,
    required int totalPages,
  }) async {
    final SavedBook newBook = SavedBook(
      id: '',
      userId: userId,
      workKey: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      author: author.trim().isEmpty ? 'Unknown Author' : author.trim(),
      coverUrl: '',
      publishYear: DateTime.now().year,
      totalPages: totalPages,
      status: 'Want to Read',
    );

    final Map<String, dynamic> docData = newBook.toMap();
    docData['userEmail'] = userEmail;
    docData['createdAt'] = FieldValue.serverTimestamp();

    await _booksRef.add(docData);
  }

  // Updates reading progress, total pages, status, rating, and notes.
  Future<void> updateBook(SavedBook book) async {
    await _booksRef.doc(book.id).update({
      'pagesRead': book.pagesRead,
      'totalPages': book.totalPages,
      'rating': book.rating,
      'status': book.status,
      'notes': book.notes,
    });
  }

  // Deletes a saved book document from Cloud Firestore.
  Future<void> deleteBook(String docId) async {
    await _booksRef.doc(docId).delete();
  }
}
