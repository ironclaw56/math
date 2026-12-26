import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/exercise_model.dart';
import '../services/data_service.dart';
import 'chapter_screen.dart';
import 'card_screen.dart';
import 'settings_screen.dart';
import 'about_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'formulas_screen.dart';
import 'calculator_screen.dart';
import '../widgets/home_card.dart';
import 'package:flutter/services.dart';
import '../ads/banner_ad_box.dart';
import '../services/remote_config.dart';

/// Home screen: app title + four large gradient buttons for
/// Class 9 / 10 / 11 / 12, each with its own "download all PDFs" icon.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// classId -> whether every exercise PDF for that class is already
  /// cached on disk. Until a class has been checked, it's treated as
  /// "not fully downloaded" so the download button stays visible.
  final Map<String, bool> _allDownloaded = {};

  @override
  void initState() {
    super.initState();
    _checkAllClassesDownloadStatus();
    _autoDownloadFormulas();
    Remote.changes.addListener(_onRemoteChange);
  }

  /// Firebase se naye chapters/formulas aayen to download status dobara check.
  void _onRemoteChange() {
    _checkAllClassesDownloadStatus();
    _autoDownloadFormulas();
  }

  @override
  void dispose() {
    Remote.changes.removeListener(_onRemoteChange);
    super.dispose();
  }
    /// Silently downloads the 3 formula PDFs in the background the first
  /// time the app opens. Anything already on the device is skipped, and
  /// failures (no internet / PDF not uploaded yet) are retried on the
  /// next app launch.
  Future<void> _autoDownloadFormulas() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (final ex in formulaExercises) {
        final file = File('${dir.path}/${ex.cacheFileName}');
        if (await file.exists()) continue;
        try {
          final response = await http.get(Uri.parse(ex.pdfUrl));
          if (response.statusCode == 200) {
            await file.writeAsBytes(response.bodyBytes);
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _checkAllClassesDownloadStatus() async {
    for (final meta in DataService.instance.classMetaList) {
      final isComplete = await _isClassFullyDownloaded(meta.id);
      if (mounted) {
        setState(() => _allDownloaded[meta.id] = isComplete);
      }
    }
  }

  Future<bool> _isClassFullyDownloaded(String classId) async {
    final classModel = await DataService.instance.loadClass(classId);
    final allExercises = <ExerciseModel>[
      for (final chapter in classModel.chapters) ...chapter.exercises,
    ];
    if (allExercises.isEmpty) return true;

    final dir = await getApplicationDocumentsDirectory();
    for (final ex in allExercises) {
      final file = File('${dir.path}/${ex.cacheFileName}');
      if (!await file.exists()) return false;
    }
    return true;
  }

  /// Formats milliseconds as a short remaining-time label.
  static String _formatRemaining(int ms) {
    final seconds = (ms / 1000).ceil();
    if (seconds <= 1) return '1 sec remaining';
    if (seconds < 60) return '$seconds sec remaining';
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes}m ${secs}s remaining';
  }

  /// Downloads every exercise PDF for [classId] that isn't already
  /// cached, showing a live progress dialog with a percentage and a
  /// "X sec remaining" estimate. Once complete, the class's download
  /// button is hidden since everything is now cached locally.
  Future<void> _downloadAllPdfs(
    BuildContext context,
    String classId,
    String classDisplayName,
  ) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preparing the list for $classDisplayName...'),
        duration: const Duration(seconds: 1),
      ),
    );

    final classModel = await DataService.instance.loadClass(classId);
    final allExercises = <ExerciseModel>[
      for (final chapter in classModel.chapters) ...chapter.exercises,
    ];

    final dir = await getApplicationDocumentsDirectory();

    final toDownload = <ExerciseModel>[];
    for (final ex in allExercises) {
      final file = File('${dir.path}/${ex.cacheFileName}');
      if (!await file.exists()) {
        toDownload.add(ex);
      }
    }

    if (toDownload.isEmpty) {
      if (mounted) {
        setState(() => _allDownloaded[classId] = true);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'All PDFs for $classDisplayName are already downloaded ✓',
            ),
          ),
        );
      }
      return;
    }

    int completed = 0;
    int failed = 0;
    final total = toDownload.length;
    final stopwatch = Stopwatch()..start();

    if (!context.mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (completed == 0 && failed == 0) {
              () async {
                for (final ex in toDownload) {
                  try {
                    final response = await http.get(Uri.parse(ex.pdfUrl));
                    if (response.statusCode == 200) {
                      final file = File('${dir.path}/${ex.cacheFileName}');
                      await file.writeAsBytes(response.bodyBytes);
                    } else {
                      failed++;
                    }
                  } catch (_) {
                    failed++;
                  }
                  completed++;
                  if (dialogContext.mounted) {
                    setDialogState(() {});
                  }
                }
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              }();
            }

            final progress = total == 0 ? 0.0 : completed / total;
            final percent = (progress * 100).round();

            final elapsedMs = stopwatch.elapsedMilliseconds;
            final remainingCount = total - completed;
            String remainingLabel = 'Calculating...';
            if (completed > 0 && remainingCount > 0) {
              final avgPerFile = elapsedMs / completed;
              remainingLabel =
                  _formatRemaining((avgPerFile * remainingCount).round());
            } else if (remainingCount == 0) {
              remainingLabel = 'Almost done...';
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cloud_download_outlined, size: 26),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Downloading $classDisplayName',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$percent%',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$completed of $total files',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      remainingLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    if (failed > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        '$failed file(s) could not be downloaded',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    stopwatch.stop();

    if (failed == 0 && mounted) {
      setState(() => _allDownloaded[classId] = true);
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failed == 0
                ? 'All PDFs for $classDisplayName downloaded successfully ✓'
                : '${total - failed} PDFs downloaded, $failed failed',
          ),
        ),
      );
    }
  }

  Future<void> _openYoutubeChannel() async {
    // TODO: double-check this is your exact channel URL before shipping.
    final uri = Uri.parse('https://www.youtube.com/@AbsoluteMathematic');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } 
  }
     Future<void> _shareApp() async {
    const message = 'Absolute Mathematic app: Class 9 se 12 tak ke saare '
        'chapters ke PDFs, formulas aur scientific calculator. '
        'Is file ko install karke use karo.';
    try {
      final apkPath = await const MethodChannel('app/apk')
          .invokeMethod<String>('apkPath');
      if (apkPath == null) throw Exception('apk path not found');
      final tmp = await getTemporaryDirectory();
      final copy =
          await File(apkPath).copy('${tmp.path}/AbsoluteMathematic.apk');
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(copy.path,
                mimeType: 'application/vnd.android.package-archive'),
          ],
          text: message,
        ),
      );
    } catch (_) {
      // If the APK can't be read, fall back to sharing the YouTube link.
      await SharePlus.instance.share(
        ShareParams(
          text: '$message\nhttps://www.youtube.com/@AbsoluteMathematic',
        ),
      );
    }
  }

    @override
  Widget build(BuildContext context) =>
      RemoteBuilder(builder: _buildPage);

  Widget _buildPage(BuildContext context) {
    final classMeta = DataService.instance.classMetaList;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      drawer: _buildDrawer(context),
      body: Container(
        decoration: isDark
            ? null
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFDCE9FF),
                    Color(0xFFF6F9FF),
                    Color(0xFFE8F0FF),
                  ],
                ),
              ),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              const SliverPadding(
                padding: EdgeInsets.only(top: 12),
                sliver: SliverToBoxAdapter(child: BannerAdBox()),
              ),
              if (Remote.text('announcement_title').isNotEmpty ||
                  Remote.text('announcement_text').isNotEmpty)
                SliverToBoxAdapter(child: _buildAnnouncement()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverToBoxAdapter(child: _buildYoutubeBanner()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: 160,
                  ),
                  delegate: SliverChildListDelegate([
                    ...classMeta.map(
                      (meta) => HomeCard(
                        title: meta.displayName,
                        subtitle: 'Mathematics',
                        icon: Icons.menu_book_rounded,
                        colors: meta.gradient,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChapterScreen(classId: meta.id),
                            ),
                          );
                        },
                        onDownloadTap: (_allDownloaded[meta.id] ?? false)
                            ? null
                            : () => _downloadAllPdfs(
                                  context,
                                  meta.id,
                                  meta.displayName,
                                ),
                      ),
                    ),
                    HomeCard(
                      title: 'Formulas',
                      subtitle: 'Key Formulas',
                      icon: Icons.functions_rounded,
                      iconTile: true,
                      colors: const [Color(0xFF00ACC1), Color(0xFF4DD0E1)],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FormulasScreen(),
                        ),
                      ),
                    ),
                    HomeCard(
                      title: 'Scientific Calculator',
                      subtitle: 'Calculate Easily',
                      icon: Icons.calculate_rounded,
                      iconTile: true,
                      colors: const [Color(0xFF26A69A), Color(0xFF66BB6A)],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CalculatorScreen(),
                        ),
                      ),
                    ),
                    // Firebase wale naye cards
                    for (final card in Remote.list('home_cards'))
                      HomeCard(
                        title: '${card['title'] ?? ''}',
                        subtitle: '${card['subtitle'] ?? ''}',
                        icon: Icons.star_rounded,
                        iconTile: true,
                        colors: const [Color(0xFF5C6BC0), Color(0xFF9FA8DA)],
                        onTap: () {
                          if (card['chapters'] == null &&
                              card['exercises'] == null) {
                            Remote.openLink('${card['url'] ?? ''}');
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CardScreen(card: card),
                            ),
                          );
                        },
                      ),
                  ]),
                ),
              ),
              const SliverToBoxAdapter(child: HomeFooter()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnnouncement() {
    final title = Remote.text('announcement_title');
    final text = Remote.text('announcement_text');
    final link = Remote.text('announcement_link');
    return Card(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: ListTile(
        leading: const Icon(Icons.campaign_rounded),
        title: title.isEmpty ? Text(text) : Text(title),
        subtitle: title.isEmpty || text.isEmpty ? null : Text(text),
        trailing: link.isEmpty ? null : const Icon(Icons.open_in_new_rounded),
        onTap: link.isEmpty ? null : () => Remote.openLink(link),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                'Absolute Mathematic',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share app'),
              onTap: () {
                Navigator.of(context).pop();
                _shareApp();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navy = isDark ? cs.onSurface : const Color(0xFF0D1B4C);
    final blue = cs.primary;
    final grey = isDark ? cs.onSurfaceVariant : const Color(0xFF55607A);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
      child: Stack(
        children: [
          const Positioned(right: 0, top: 64, child: MathDoodle()),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Builder(
                    builder: (ctx) => IconButton(
                      tooltip: 'Menu',
                      icon: Icon(Icons.menu_rounded, size: 30, color: blue),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? cs.primaryContainer
                          : const Color(0xFFDCE8FB),
                    ),
                    child: IconButton(
                      tooltip: 'Scientific Calculator',
                      icon: Icon(Icons.calculate_rounded, color: blue),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CalculatorScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Remote.text('title_line1'),
                      style: TextStyle(
                        fontSize: 32,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: navy,
                      ),
                    ),
                    Text(
                      Remote.text('title_line2'),
                      style: TextStyle(
                        fontSize: 32,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        color: blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      Remote.text('home_tagline'),
                      style: TextStyle(fontSize: 16, color: grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildYoutubeBanner() {
    const deep = Color(0xFF0B3C9E);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: _openYoutubeChannel,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [deep, Color(0xFF1565C0), Color(0xFF2F7BE0)],
            ),
            boxShadow: [
              BoxShadow(
                color: deep.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  right: 18,
                  bottom: -6,
                  child: Icon(
                    Icons.school_rounded,
                    size: 84,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 36,
                          color: deep,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Container(
                        width: 1,
                        height: 56,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'For a better understanding',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tap here to watch our video lectures on YouTube',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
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
