import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/exercise_model.dart';
import '../services/data_service.dart';
import '../widgets/class_button.dart';
import 'chapter_screen.dart';
import 'settings_screen.dart';
import 'about_screen.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;
import 'formulas_screen.dart';
import 'calculator_screen.dart';
// import '../banner_ad_widget.dart';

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
    await SharePlus.instance.share(
      ShareParams(
        text: 'Absolute Mathametic app download karo: '
            'Class 9 se 12 tak ke saare chapters ke PDFs, offline bhi parho!\n'
            'https://www.youtube.com/@AbsoluteMathematic',
        subject: 'Absolute Mathametic',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classMeta = DataService.instance.classMetaList;

    return Scaffold(
      // bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              actions: [
                IconButton(
                  tooltip: 'Share',
                  icon: const Icon(Icons.share_outlined),
                  onPressed: _shareApp,
                ),
                IconButton(
                  tooltip: 'About',
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: 8),
                  // YouTube promo box: soft blue gradient (easy on the
                  // eyes) with a subtle white border, whole box tappable.
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _openYoutubeChannel,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1565C0)
                                  .withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.play_circle_fill_rounded,
                              size: 44,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'For a better understanding',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tap here to watch our video lectures on YouTube',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.9),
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
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Absolute Mathametic',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select your class to begin',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 28),
                  ...classMeta.map(
                    (meta) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: ClassButton(
                        emoji: meta.emoji,
                        label: meta.displayName,
                        gradientColors: meta.gradient,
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
                  ),
                  const FormulasButton(),
                  const CalculatorButton(),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
