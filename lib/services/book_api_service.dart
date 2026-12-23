import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/book_item.dart';

// Service class responsible for fetching real book data from Open Library API.
class BookApiService {
  static const String _baseUrl = 'https://openlibrary.org/search.json';

  Future<List<ApiBook>> searchBooks(String query) async {
    final String cleanQuery = query.trim();
    if (cleanQuery.isEmpty) {
      return [];
    }

    final Uri url = Uri.parse(
      '$_baseUrl?q=${Uri.encodeQueryComponent(cleanQuery)}'
      '&fields=key,title,author_name,first_publish_year,number_of_pages_median,cover_i,subject'
      '&limit=15',
    );

    final http.Response response = await http.get(url);

    if (response.statusCode == 200) {
      final String data = response.body;
      final Map<String, dynamic> decodedData =
          jsonDecode(data) as Map<String, dynamic>;
      final List<dynamic> docs = decodedData['docs'] is List
          ? decodedData['docs'] as List<dynamic>
          : [];

      final List<ApiBook> results = [];
      for (final dynamic item in docs) {
        if (item is Map<String, dynamic>) {
          results.add(ApiBook.fromApiJson(item));
        }
      }
      return results;
    } else {
      throw Exception('Failed to load books (${response.statusCode})');
    }
  }
}
