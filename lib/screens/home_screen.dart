import 'package:flutter/material.dart';
import '../models/book_item.dart';
import '../services/auth_service.dart';
import '../services/book_database_service.dart';
import 'book_details_screen.dart';
import 'search_books_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final BookDatabaseService _dbService = BookDatabaseService();
  String _selectedFilter = 'All';

  void _openAddCustomBookDialog(String userId, String userEmail) {
    String titleInput = '';
    String authorInput = '';
    String pagesInput = '';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Add Custom Book'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                onChanged: (value) => titleInput = value,
                decoration: const InputDecoration(labelText: 'Book Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (value) => authorInput = value,
                decoration: const InputDecoration(labelText: 'Author'),
              ),
              const SizedBox(height: 8),
              TextField(
                keyboardType: TextInputType.number,
                onChanged: (value) => pagesInput = value,
                decoration: const InputDecoration(labelText: 'Total Pages'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final String title = titleInput.trim();
                if (title.isEmpty) {
                  return;
                }
                final int pages = int.tryParse(pagesInput.trim()) ?? 0;
                try {
                  await _dbService.addCustomBook(
                    userId: userId,
                    userEmail: userEmail,
                    title: title,
                    author: authorInput,
                    totalPages: pages,
                  );
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to add book: $e')),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label) {
    final bool isSelected = _selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _selectedFilter = label;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isSelected ? const Color(0xFF1F3A5F) : Colors.white,
          foregroundColor:
              isSelected ? Colors.white : const Color(0xFF1F3A5F),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildBookThumbnail(SavedBook book) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: book.coverUrl.isNotEmpty
          ? Image.network(
              book.coverUrl,
              width: 50,
              height: 70,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'images/book_placeholder.png',
                  width: 50,
                  height: 70,
                  fit: BoxFit.cover,
                );
              },
            )
          : Image.asset(
              'images/book_placeholder.png',
              width: 50,
              height: 70,
              fit: BoxFit.cover,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Not signed in')),
      );
    }

    final String userEmail = user.email ?? 'Reader';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F3A5F),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('MyBookShelf'),
            Text(
              userEmail,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Add Custom Book',
            onPressed: () => _openAddCustomBookDialog(user.uid, userEmail),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => _authService.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<SavedBook>>(
          stream: _dbService.streamUserBooks(user.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text('Error loading shelf: ${snapshot.error}'),
                ),
              );
            }

            final List<SavedBook> allBooks = snapshot.data ?? [];
            final int readingCount =
                allBooks.where((b) => b.status == 'Reading').length;
            final int finishedCount =
                allBooks.where((b) => b.status == 'Finished').length;
            int totalPagesRead = 0;
            for (final SavedBook b in allBooks) {
              totalPagesRead += b.pagesRead;
            }

            final List<SavedBook> visibleBooks = _selectedFilter == 'All'
                ? allBooks
                : allBooks
                    .where((b) => b.status == _selectedFilter)
                    .toList();

            final double screenWidth = MediaQuery.of(context).size.width;
            final bool isWideScreen = screenWidth > 600;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 850),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => SearchBooksScreen(
                                      userId: user.uid,
                                      userEmail: userEmail,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.search),
                              label: const Text('Discover Books (Online API)'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: isWideScreen ? 4 : 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: isWideScreen ? 1.7 : 1.5,
                            children: [
                              _buildStatCard(
                                'Total Books',
                                '${allBooks.length}',
                                Icons.library_books,
                                const Color(0xFF1F3A5F),
                              ),
                              _buildStatCard(
                                'Reading Now',
                                '$readingCount',
                                Icons.menu_book,
                                const Color(0xFFD97706),
                              ),
                              _buildStatCard(
                                'Finished',
                                '$finishedCount',
                                Icons.check_circle,
                                Colors.green,
                              ),
                              _buildStatCard(
                                'Pages Read',
                                '$totalPagesRead',
                                Icons.auto_stories,
                                Colors.indigo,
                              ),
                            ],
                          ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterButton('All'),
                            _buildFilterButton('Want to Read'),
                            _buildFilterButton('Reading'),
                            _buildFilterButton('Finished'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: visibleBooks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              allBooks.isEmpty
                                  ? 'Your shelf is empty.\nTap "Discover Books" to search and add real books!'
                                  : 'No books with status "$_selectedFilter".',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: visibleBooks.length,
                          itemBuilder: (context, index) {
                            final SavedBook book = visibleBooks[index];
                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: _buildBookThumbnail(book),
                                title: Text(
                                  book.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      book.author,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      book.getReadingSummary(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF1F3A5F),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (book.rating > 0) ...[
                                      const Icon(
                                        Icons.star,
                                        color: Color(0xFFD97706),
                                        size: 18,
                                      ),
                                      Text(' ${book.rating}'),
                                    ],
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          BookDetailsScreen(book: book),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  ),
);
  }
}
