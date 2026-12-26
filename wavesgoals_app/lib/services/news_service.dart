import 'package:http/http.dart' as http;
import 'package:xml/xml.dart'; // RSS çekmek için 'xml' paketini pubspec.yaml'a eklemelisin

class NewsService {
  // Örnek bir denizcilik haberleri RSS köprüsü
  final String _rssUrl = 'https://www.maritime-executive.com/rss'; 

  Future<List<Map<String, String>>> fetchMaritimeNews() async {
    try {
      // 1. Google veya sektörel bir kaynaktan veriyi çekiyoruz
      final response = await http.get(Uri.parse(_rssUrl));

      if (response.statusCode == 200) {
        // 2. Gelen XML verisini parçalıyoruz (Parsing)
        final document = XmlDocument.parse(response.body);
        final items = document.findAllElements('item');

        return items.take(5).map((node) {
          return {
            'tag': 'GÜNCEL',
            'title': node.findElements('title').first.innerText,
            'source': 'Maritime Executive',
          };
        }).toList();
      }
    } catch (e) {
      print("Haber çekme hatası: $e");
    }
    
    // Hata durumunda veya internet yoksa yedek (fallback) haberler
    return [
      {'tag': 'EU ETS', 'title': 'Denizcilik karbon vergisi güncellendi.', 'source': 'Google News'},
      {'tag': 'YAKIT', 'title': 'Yeşil metanol dolum istasyonları artıyor.', 'source': 'Lloyds List'},
    ];
  }
}