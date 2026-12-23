import 'package:flutter/material.dart';
import '../models/book_item.dart';
import '../services/book_database_service.dart';

class BookDetailsScreen extends StatefulWidget {
  final SavedBook book;

  const BookDetailsScreen({super.key, required this.book});

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  final BookDatabaseService _dbService = BookDatabaseService();
  late SavedBook _book;
  late TextEditingController _pagesController;
  late TextEditingController _totalPagesController;
  late TextEditingController _notesController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
    _pagesController = TextEditingController(text: _book.pagesRead.toString());
    _totalPagesController = TextEditingController(
      text: _book.totalPages.toString(),
    );
    _notesController = TextEditingController(text: _book.notes);
  }

  @override
  void dispose() {
    _pagesController.dispose();
    _totalPagesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _changePagesBy(int delta) {
    final int nextValue = _book.pagesRead + delta;
    setState(() {
      _book.updateProgress(nextValue < 0 ? 0 : nextValue);
      _pagesController.text = _book.pagesRead.toString();
    });
  }

  void _applyTypedPages() {
    final int? parsedTotal = int.tryParse(_totalPagesController.text.trim());
    final int? parsedRead = int.tryParse(_pagesController.text.trim());

    setState(() {
      if (parsedTotal != null && parsedTotal >= 0) {
        _book.updateTotalPages(parsedTotal);
      }
      if (parsedRead != null && parsedRead >= 0) {
        _book.updateProgress(parsedRead);
      }
      _pagesController.text = _book.pagesRead.toString();
      _totalPagesController.text = _book.totalPages.toString();
    });
  }

  Future<void> _saveChanges() async {
    _applyTypedPages();
    _book.updateNotes(_notesController.text);

    setState(() {
      _isSaving = true;
    });

    try {
      await _dbService.updateBook(_book);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Book progress saved')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving changes: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _deleteBook() async {
    try {
      await _dbService.deleteBook(_book.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Book removed from shelf')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting book: $e')),
      );
    }
  }

  Widget _buildStatusButton(String label) {
    final bool isSelected = _book.status == label;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _book.setStatus(label);
          _pagesController.text = _book.pagesRead.toString();
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isSelected ? const Color(0xFF1F3A5F) : const Color(0xFFE8EEF5),
        foregroundColor: isSelected ? Colors.white : const Color(0xFF1F3A5F),
      ),
      child: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int percent = (_book.getProgressRatio() * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: SingleChildScrollView(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: _book.coverUrl.isNotEmpty
                      ? Image.network(
                          _book.coverUrl,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Image.asset(
                              'images/book_placeholder.png',
                              width: double.infinity,
                              fit: BoxFit.cover,
                            );
                          },
                        )
                      : Image.asset(
                          'images/book_placeholder.png',
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.arrow_back,
                              color: Color(0xFF1F3A5F),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F3A5F),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _book.getCategoryLabel(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _book.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F3A5F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'By ${_book.author}'
                    '${_book.publishYear > 0 ? ' • ${_book.publishYear}' : ''}',
                    style: const TextStyle(color: Colors.black54, fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Reading Progress',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '$percent%',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: _book.getProgressRatio(),
                            backgroundColor: const Color(0xFFE8EEF5),
                            color: const Color(0xFFD97706),
                            minHeight: 8,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _pagesController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Pages Read',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _totalPagesController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Total Pages',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _changePagesBy(-10),
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text('-10 pages', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _changePagesBy(10),
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text('+10 pages', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _applyTypedPages,
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text('Apply', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Status & Rating',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildStatusButton('Want to Read'),
                              _buildStatusButton('Reading'),
                              _buildStatusButton('Finished'),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                const Text('Your Rating: '),
                                for (int star = 1; star <= 5; star++)
                                  IconButton(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      setState(() {
                                        _book.setRating(star);
                                      });
                                    },
                                    icon: Icon(
                                      star <= _book.rating
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: const Color(0xFFD97706),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _notesController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Personal Notes',
                              hintText: 'Write key takeaways or bookmark...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: _isSaving
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _saveChanges,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1F3A5F),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Save Changes'),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: _deleteBook,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      child: const Text('Remove Book from Shelf'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}
