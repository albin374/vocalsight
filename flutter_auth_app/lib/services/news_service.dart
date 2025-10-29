import 'dart:convert';
import 'package:http/http.dart' as http;

class NewsService {
  // NewsAPI.org API key
  static const String _newsApiKey = 'd8ab04fccef547b79313a757c8d9de2b';
  static const String _baseUrl = 'https://newsapi.org/v2';
  
  // Google News API endpoint
  static const String _googleNewsApiKey = 'pub_82038748427c4ed7afd5b9eee405999a';
  static const String _googleNewsBaseUrl = 'https://newsdata.io/api/1';
  
  // Fetch top headlines
  static Future<Map<String, dynamic>> getTopHeadlines({String? category, String? country = 'us'}) async {
    try {
      final url = Uri.parse('$_baseUrl/top-headlines?country=$country&apiKey=$_newsApiKey${category != null ? '&category=$category' : ''}');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching news: $e');
    }
  }
  
  // Fetch news by category
  static Future<Map<String, dynamic>> getNewsByCategory(String category, {String? country = 'us'}) async {
    try {
      final url = Uri.parse('$_baseUrl/top-headlines?country=$country&category=$category&apiKey=$_newsApiKey');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching news: $e');
    }
  }
  
  // Search news
  static Future<Map<String, dynamic>> searchNews(String query, {String? category}) async {
    try {
      final url = Uri.parse('$_baseUrl/everything?q=$query&sortBy=publishedAt&apiKey=$_newsApiKey${category != null ? '&category=$category' : ''}');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to search news: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error searching news: $e');
    }
  }
  
  // Alternative implementation using NewsData.io
  static Future<Map<String, dynamic>> getNewsFromNewsData({String? category, String? country = 'us'}) async {
    try {
      final url = Uri.parse('$_googleNewsBaseUrl/news?apikey=$_googleNewsApiKey&country=$country${category != null ? '&category=$category' : ''}');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load news from NewsData: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching news from NewsData: $e');
    }
  }
}