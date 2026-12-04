import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String apiKey = String.fromEnvironment('NEWS_API_KEY');

void main() {
  runApp(const NewsApp());
}

class Article {
  final String source;
  final String title;
  final String description;
  final String content;
  final String author;
  final String date;
  final String imageUrl;

  Article({
    required this.source,
    required this.title,
    required this.description,
    required this.content,
    required this.author,
    required this.date,
    required this.imageUrl,
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      source: json['source']?['name'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      content: json['content'] ?? '',
      author: json['author'] ?? 'Unknown',
      date: json['publishedAt'] ?? '',
      imageUrl: json['urlToImage'] ?? '',
    );
  }
}

class NewsService {
  static Future<List<Article>> search(String query) async {
    if (apiKey.isEmpty) {
      throw Exception('Add your own NewsAPI key: --dart-define=NEWS_API_KEY=your_key');
    }
    final url = Uri.parse('https://newsapi.org/v2/everything?q=$query&apiKey=$apiKey');
    final response = await http.get(url);
    final data = jsonDecode(response.body);
    if (data['status'] != 'ok') {
      throw Exception(data['message'] ?? 'Something went wrong');
    }
    final list = data['articles'] as List;
    return list.map((item) => Article.fromJson(item)).toList();
  }

  static Future<List<Article>> topHeadlines() async {
    if (apiKey.isEmpty) {
      throw Exception('Add your own NewsAPI key: --dart-define=NEWS_API_KEY=your_key');
    }
    final url = Uri.parse('https://newsapi.org/v2/top-headlines?country=us&apiKey=$apiKey');
    final response = await http.get(url);
    final data = jsonDecode(response.body);
    if (data['status'] != 'ok') {
      throw Exception(data['message'] ?? 'Something went wrong');
    }
    final list = data['articles'] as List;
    return list.map((item) => Article.fromJson(item)).toList();
  }
}

class NewsApp extends StatelessWidget {
  const NewsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'News',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Article>> future;

  @override
  void initState() {
    super.initState();
    future = NewsService.topHeadlines();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('News'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: ArticlesList(future: future),
    );
  }
}

class ArticlesList extends StatelessWidget {
  final Future<List<Article>> future;

  const ArticlesList({super.key, required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Article>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                snapshot.error.toString().replaceFirst('Exception: ', ''),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final articles = snapshot.data!;
        if (articles.isEmpty) {
          return const Center(child: Text('No articles found'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: articles.length,
          itemBuilder: (context, index) {
            return ArticleCard(article: articles[index]);
          },
        );
      },
    );
  }
}

class ArticleImage extends StatelessWidget {
  final String url;
  final double height;

  const ArticleImage({super.key, required this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(
        height: height,
        width: double.infinity,
        color: Colors.grey.shade300,
        child: const Icon(Icons.image, size: 40),
      );
    }
    return Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          height: height,
          width: double.infinity,
          color: Colors.grey.shade300,
          child: const Icon(Icons.broken_image, size: 40),
        );
      },
    );
  }
}

class ArticleCard extends StatelessWidget {
  final Article article;

  const ArticleCard({super.key, required this.article});

  void openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ArticleImage(url: article.imageUrl, height: 180),
              ),
              const SizedBox(height: 12),
              Text(
                article.title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                article.content.isEmpty ? article.description : article.content,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FullArticleScreen(article: article),
                      ),
                    );
                  },
                  child: const Text('View Full Article'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openSheet(context),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArticleImage(url: article.imageUrl, height: 160),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(article.source, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(
                    article.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullArticleScreen extends StatelessWidget {
  final Article article;

  const FullArticleScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(article.source)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            article.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('By : ${article.author}', style: const TextStyle(color: Colors.grey)),
          Text(article.date, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ArticleImage(url: article.imageUrl, height: 220),
          ),
          const SizedBox(height: 12),
          Text(article.description),
          const SizedBox(height: 12),
          Text(article.content),
        ],
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController controller = TextEditingController();
  Future<List<Article>>? future;

  void search() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      future = NewsService.search(text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) => search(),
          decoration: InputDecoration(
            hintText: 'Search',
            border: InputBorder.none,
            suffixIcon: IconButton(
              onPressed: () {
                controller.clear();
              },
              icon: const Icon(Icons.close),
            ),
          ),
        ),
        actions: [
          IconButton(onPressed: search, icon: const Icon(Icons.search)),
        ],
      ),
      body: future == null
          ? const Center(child: Text('Type something to search'))
          : ArticlesList(future: future!),
    );
  }
}
