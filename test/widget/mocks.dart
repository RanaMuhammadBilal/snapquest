import 'package:mockito/annotations.dart';
import 'package:snap_quest/Provider/PostProvider.dart';
import 'package:snap_quest/Provider/NotificationProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';

import 'package:snap_quest/Provider/ProfileProvider.dart';
import 'package:snap_quest/Provider/SearchProvider.dart';

@GenerateMocks([PostProvider, NotificationProvider, ThemeProvider, ProfileProvider, SearchProvider])
void main() {}
