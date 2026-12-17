import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../services/firestore_service.dart';

class MediaScreen extends StatefulWidget {
  final String recipeId;
  const MediaScreen(this.recipeId, {super.key});
  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  late final db = context.read<FirestoreService>();
  late final storage = db.media;
  final picker = ImagePicker();
  final urls = <String, Future<String>>{};
  List<Reference> files = [];
  bool busy = false;
  bool reading = false;
  double? progress;
  String? error;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  String explain(Object e) {
    if (e is StateError) return e.message;
    if (e is FirebaseException) {
      return switch (e.code) {
        'unauthorized' || 'permission-denied' =>
          'Sem acesso. Verifica a conta e as regras do Firebase.',
        'bucket-not-found' => 'Cria o bucket do projeto no Firebase Storage.',
        'quota-exceeded' => 'Quota de armazenamento excedida.',
        _ => 'Não foi possível concluir o pedido (${e.code}).',
      };
    }
    return 'Verifica a ligação e as permissões da câmara.';
  }

  Future<void> refresh() async {
    setState(() {
      reading = true;
    });
    try {
      final current = await storage
          .files(widget.recipeId)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        files = current;
        urls.clear();
        error = null;
        for (final ref in files) {
          if (ref.name != 'tutorial') {
            urls[ref.name] = ref.getDownloadURL().catchError((Object _) => '');
          }
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = explain(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          reading = false;
        });
      }
    }
  }

  Future<void> pick(ImageSource source, bool video) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final XFile? file = video
          ? await picker.pickVideo(
              source: source,
              maxDuration: const Duration(seconds: 30),
            )
          : await picker.pickImage(
              source: source,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 78,
            );
      if (file == null || !mounted) return;
      setState(() {
        progress = 0;
      });
      // Mark before uploading so deleting a recipe after a restart also cleans up files.
      final doc = db.recipesCollection.doc(widget.recipeId);
      await doc.update({'hasMedia': true}).timeout(const Duration(seconds: 15));
      await storage.upload(
        widget.recipeId,
        file,
        video,
        files.map((f) => f.name),
        (p) {
          if (mounted) {
            setState(() {
              progress = p;
            });
          }
        },
      );
      await refresh();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = explain(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
        });
      }
    }
  }

  Future<void> remove(Reference ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar ficheiro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      busy = true;
    });
    try {
      await storage.remove(ref);
      await refresh();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = explain(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Widget photo(Reference ref) => FutureBuilder<String>(
    future: urls[ref.name],
    builder: (context, s) {
      if (s.hasError || s.data == "") {
        return const Center(child: Text('Imagem indisponível'));
      }
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      return InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(title: const Text('Fotografia')),
              body: Center(
                child: InteractiveViewer(
                  child: Image.network(
                    s.requireData,
                    errorBuilder: (_, e, st) =>
                        const Text('Imagem indisponível'),
                  ),
                ),
              ),
            ),
          ),
        ),
        child: Image.network(
          s.requireData,
          fit: BoxFit.cover,
          cacheWidth: 600,
          errorBuilder: (_, e, st) =>
              const Center(child: Icon(Icons.broken_image_outlined)),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final photos = files.where((f) => f.name != 'tutorial').toList();
    final video = files.where((f) => f.name == 'tutorial').firstOrNull;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fotografias e vídeo'),
          actions: [
            IconButton(
              onPressed: reading || busy ? null : refresh,
              icon: const Icon(Icons.refresh),
              tooltip: 'Atualizar',
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (reading && !busy) const LinearProgressIndicator(),
              if (busy) ...[
                LinearProgressIndicator(value: progress),
                Text(
                  progress == null
                      ? 'A preparar…'
                      : 'A enviar · ${(progress! * 100).round()}%',
                ),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Text(
                'Fotografias · ${photos.length}/6',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'Regista os passos ou o prato final. Até 3 MiB por imagem.',
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final src in ImageSource.values)
                    OutlinedButton.icon(
                      onPressed: reading || busy || photos.length >= 6
                          ? null
                          : () => pick(src, false),
                      icon: Icon(
                        src == ImageSource.camera
                            ? Icons.photo_camera
                            : Icons.photo_library,
                      ),
                      label: Text(
                        src == ImageSource.camera ? 'Câmara' : 'Galeria',
                      ),
                    ),
                ],
              ),
              if (photos.isNotEmpty)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  children: [
                    for (final ref in photos)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            photo(ref),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: IconButton.filled(
                                tooltip: 'Eliminar fotografia',
                                onPressed: reading || busy
                                    ? null
                                    : () => remove(ref),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              const Divider(height: 36),
              Text(
                'Vídeo da receita',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text('MP4 até 25 MiB. Gravação até 30 segundos.'),
              if (video == null)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final src in ImageSource.values)
                      OutlinedButton.icon(
                        onPressed: reading || busy
                            ? null
                            : () => pick(src, true),
                        icon: Icon(
                          src == ImageSource.camera
                              ? Icons.videocam
                              : Icons.video_library,
                        ),
                        label: Text(
                          src == ImageSource.camera ? 'Gravar' : 'Galeria',
                        ),
                      ),
                  ],
                )
              else ...[
                FilledButton.icon(
                  onPressed: reading || busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TutorialScreen(video),
                          ),
                        ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Ver vídeo'),
                ),
                TextButton(
                  onPressed: reading || busy ? null : () => remove(video),
                  child: const Text('Eliminar vídeo'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TutorialScreen extends StatefulWidget {
  final Reference ref;
  const TutorialScreen(this.ref, {super.key});
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  VideoPlayerController? player;
  late final ready = load();
  Future<void> load() async {
    final url = await widget.ref.getDownloadURL();
    if (!mounted) return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    player = controller;
    await controller.initialize();
  }

  @override
  void dispose() {
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vídeo da receita')),
    body: FutureBuilder<void>(
      future: ready,
      builder: (context, s) {
        if (s.hasError) {
          return const Center(child: Text('Não foi possível abrir o vídeo.'));
        }
        if (s.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final p = player!;
        return ListView(
          children: [
            AspectRatio(
              aspectRatio: p.value.aspectRatio,
              child: VideoPlayer(p),
            ),
            VideoProgressIndicator(p, allowScrubbing: true),
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: p,
              builder: (context, value, child) => IconButton(
                iconSize: 44,
                tooltip: value.isPlaying ? 'Pausa' : 'Reproduzir',
                onPressed: () => value.isPlaying ? p.pause() : p.play(),
                icon: Icon(
                  value.isPlaying ? Icons.pause_circle : Icons.play_circle,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
