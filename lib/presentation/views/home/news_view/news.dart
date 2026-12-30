import 'package:cabo_counter/core/app_icons.dart';
import 'package:cabo_counter/data/dto/news_item.dart';

final localizedNews = [
  NewsItem(
    localizedTitle: {'de': 'Namensvorschläge', 'en': 'Name Suggestions'},
    localizedText: {
      'de': 'Beim Erstellen von Spielen werden jetzt die Namen von Spieler:innen aus Spielen der letzten 30 Tage eingeblendet. Danke an Lukas für diese Idee!',
      'en': 'When creating a game, the names of players from games in the last 30 days are now suggested. Thanks to Lukas for this idea!',
    },
    icon: AppIcons.newsSuggestions,
  ),
  NewsItem(
    localizedTitle: {'de': 'Neues App-Icon', 'en': 'New App Icon'},
    localizedText: {
      'de': 'Das App-Icon hat ein neues Design bekommen. Außerdem passt es sich jetzt an, wenn du auf deinem Homescreen dunkle oder eingefärbte Icons verwendest.',
      'en': 'The app icon has a new design. It now also adapts if you use dark or tinted icons on your home screen.',
    },
    icon: AppIcons.newsAppIcon,
  ),
  NewsItem(
    localizedTitle: {'de': 'Eigene Dateiendung', 'en': 'Custom File Extension'},
    localizedText: {
      'de': 'Exportierte Spiele werden jetzt als .cabo-Datei gespeichert. Wenn du eine solche Datei auf deinem Gerät öffnest, werden die Spiele direkt in die App importiert.',
      'en': 'Exported games are now saved as .cabo files. When you open one of these files on your device, the games are imported straight into the app.',
    },
    icon: AppIcons.newsFileExtension,
  ),
  NewsItem(
    localizedTitle: {'de': 'Fehler & Feedback', 'en': 'Errors & Feedback'},
    localizedText: {
      'de': 'Die Fehlerbehandlung wurde verbessert. Außerdem hast du jetzt direkt in der App die Möglichkeit Feedback zu hinterlassen. Gehe dazu in die Einstellungen unter "Feedback & Kontakt" und wähle "Feedback geben".',
      'en': 'Error handling has been improved. You can now also leave feedback directly in the app. To do so, go to "Feedback & Contact" in the settings and select "Give Feedback".',
    },
    icon: AppIcons.newsFeedback,
  ),
  NewsItem(
    localizedTitle: {
      'de': 'Duplikate bei Import',
      'en': 'Duplicates on Import',
    },
    localizedText: {
      'de': 'Der Datenimport bricht bei bereits vorhandenen Spielen nicht mehr ab. Alle neuen Spiele werden importiert und für Spiele, die du bereits hast, kannst du entscheiden, ob deine lokalen Spiele überschrieben werden sollen.',
      'en': 'The data import no longer fails for games that already exist. All new games are imported, and for games you already have, you can choose whether to overwrite your local games.',
    },
    icon: AppIcons.duplicate,
  ),
];
