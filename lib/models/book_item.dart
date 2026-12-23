// Abstract base class representing general reading material.
// Demonstrates Abstraction: defines shared fields and abstract methods
// that every child class must implement.
abstract class ReadingMaterial {
  final String id;
  final String title;
  final String author;
  final String coverUrl;
  final int publishYear;

  ReadingMaterial({
    required this.id,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.publishYear,
  });

  // Abstract methods: subclasses must provide their own versions (Polymorphism).
  String getCategoryLabel();
  String getReadingSummary();
}

// Child class for live search results returned by the Open Library API.
// Demonstrates Inheritance (extends ReadingMaterial) and Polymorphism (@override).
class ApiBook extends ReadingMaterial {
  final String subject;
  final int estimatedPages;

  ApiBook({
    required super.id,
    required super.title,
    required super.author,
    required super.coverUrl,
    required super.publishYear,
    required this.subject,
    this.estimatedPages = 0,
  });

  // Converts an Open Library search JSON item into an ApiBook object.
  factory ApiBook.fromApiJson(Map<String, dynamic> json) {
    final List<dynamic> authors = json['author_name'] is List
        ? json['author_name'] as List<dynamic>
        : [];
    final String rawAuthor =
        authors.isNotEmpty ? authors.first.toString().trim() : '';
    final String authorText =
        rawAuthor.isEmpty ? 'Unknown Author' : rawAuthor;

    final List<dynamic> subjects = json['subject'] is List
        ? json['subject'] as List<dynamic>
        : [];
    final String subjectText =
        subjects.isNotEmpty ? subjects.first.toString().trim() : 'General';

    final dynamic coverId = json['cover_i'];
    final String coverLink = coverId != null
        ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
        : '';

    final int rawYear = json['first_publish_year'] is int
        ? json['first_publish_year'] as int
        : 0;
    final int year = (rawYear >= 0 && rawYear <= 2100) ? rawYear : 0;

    final int rawPages = json['number_of_pages_median'] is int
        ? json['number_of_pages_median'] as int
        : 0;
    final int pages = (rawPages >= 0 && rawPages <= 100000) ? rawPages : 0;

    final String rawTitle = (json['title'] ?? '').toString().trim();

    return ApiBook(
      id: (json['key'] ?? '').toString(),
      title: rawTitle.isEmpty ? 'Untitled Book' : rawTitle,
      author: authorText,
      coverUrl: coverLink,
      publishYear: year,
      subject: subjectText,
      estimatedPages: pages,
    );
  }

  @override
  String getCategoryLabel() {
    return subject.isEmpty ? 'Open Library Book' : subject;
  }

  @override
  String getReadingSummary() {
    final String yearText = publishYear > 0 ? '$publishYear' : 'Year N/A';
    final String pagesText =
        estimatedPages > 0 ? '$estimatedPages pages' : 'Pages N/A';
    return '$author • $yearText • $pagesText';
  }
}

// Child class for a book saved to the user's personal Firestore shelf.
// Demonstrates Encapsulation (private fields with getters and validated methods),
// Inheritance, and Polymorphism.
class SavedBook extends ReadingMaterial {
  final String userId;
  final String workKey;

  // Private fields for Encapsulation
  int _pagesRead;
  int _totalPages;
  int _rating;
  String _status;
  String _notes;

  SavedBook({
    required super.id,
    required this.userId,
    required this.workKey,
    required super.title,
    required super.author,
    required super.coverUrl,
    required super.publishYear,
    int pagesRead = 0,
    int totalPages = 0,
    int rating = 0,
    String status = 'Want to Read',
    String notes = '',
  }) : _pagesRead = pagesRead < 0 ? 0 : pagesRead,
       _totalPages = totalPages < 0 ? 0 : totalPages,
       _rating = (rating >= 0 && rating <= 5) ? rating : 0,
       _status = status,
       _notes = notes;

  // Read-only getters
  int get pagesRead => _pagesRead;
  int get totalPages => _totalPages;
  int get rating => _rating;
  String get status => _status;
  String get notes => _notes;

  // Controlled update with validation (Encapsulation)
  bool updateProgress(int newPagesRead) {
    if (newPagesRead < 0) {
      return false;
    }
    if (_totalPages > 0 && newPagesRead > _totalPages) {
      _pagesRead = _totalPages;
    } else {
      _pagesRead = newPagesRead;
    }

    if (_totalPages > 0 && _pagesRead >= _totalPages) {
      _status = 'Finished';
    } else if (_pagesRead > 0) {
      _status = 'Reading';
    } else {
      _status = 'Want to Read';
    }
    return true;
  }

  void updateTotalPages(int newTotalPages) {
    if (newTotalPages < 0) {
      return;
    }
    _totalPages = newTotalPages;
    if (_totalPages > 0 && _pagesRead > _totalPages) {
      _pagesRead = _totalPages;
    }
    updateProgress(_pagesRead);
  }

  void setStatus(String newStatus) {
    if (newStatus == 'Want to Read' ||
        newStatus == 'Reading' ||
        newStatus == 'Finished') {
      _status = newStatus;
      if (_status == 'Finished' && _totalPages > 0) {
        _pagesRead = _totalPages;
      }
    }
  }

  bool setRating(int newRating) {
    if (newRating < 0 || newRating > 5) {
      return false;
    }
    _rating = newRating;
    return true;
  }

  void updateNotes(String text) {
    _notes = text.trim();
  }

  double getProgressRatio() {
    if (_totalPages <= 0) {
      return 0.0;
    }
    final double ratio = _pagesRead / _totalPages;
    return ratio > 1.0 ? 1.0 : ratio;
  }

  // Creates a SavedBook from a Firestore document map.
  factory SavedBook.fromMap(String docId, Map<String, dynamic> data) {
    return SavedBook(
      id: docId,
      userId: (data['userId'] ?? '').toString(),
      workKey: (data['workKey'] ?? '').toString(),
      title: (data['title'] ?? 'Untitled').toString(),
      author: (data['author'] ?? 'Unknown Author').toString(),
      coverUrl: (data['coverUrl'] ?? '').toString(),
      publishYear: data['publishYear'] is int ? data['publishYear'] as int : 0,
      pagesRead: data['pagesRead'] is int ? data['pagesRead'] as int : 0,
      totalPages: data['totalPages'] is int ? data['totalPages'] as int : 0,
      rating: data['rating'] is int ? data['rating'] as int : 0,
      status: (data['status'] ?? 'Want to Read').toString(),
      notes: (data['notes'] ?? '').toString(),
    );
  }

  // Converts this object to a Map to save inside Cloud Firestore.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'workKey': workKey,
      'title': title,
      'author': author,
      'coverUrl': coverUrl,
      'publishYear': publishYear,
      'pagesRead': _pagesRead,
      'totalPages': _totalPages,
      'rating': _rating,
      'status': _status,
      'notes': _notes,
    };
  }

  @override
  String getCategoryLabel() {
    return 'My Shelf • $_status';
  }

  @override
  String getReadingSummary() {
    if (_totalPages > 0) {
      return '$_pagesRead / $_totalPages pages ($_status)';
    }
    return '$_pagesRead pages read ($_status)';
  }
}
