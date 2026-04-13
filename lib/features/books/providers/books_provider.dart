import 'package:flutter/material.dart';

import '../../../core/services/api_client.dart';
import '../models/books.dart';
import '../services/books_service.dart';

class BooksProvider extends ChangeNotifier {
  BooksProvider({BooksService? service}) : _service = service ?? BooksService();

  final BooksService _service;

  List<Story> _stories = const [];
  bool _isLoading = false;
  String? _error;
  String _query = '';

  List<Story> get stories => _stories;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get query => _query;

  Future<void> loadStories() async {
    _setLoading(true);
    _error = null;
    _query = '';

    try {
      _stories = await _service.fetchStories();
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  Future<void> searchStories(String query) async {
    _setLoading(true);
    _error = null;
    _query = query;

    try {
      _stories = await _service.searchStories(query);
    } on ApiException catch (error) {
      _error = error.userFacingMessage;
    } catch (error) {
      _error = 'Unexpected error: $error';
    }

    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
