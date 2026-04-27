import "dart:io";

import "package:file_picker/file_picker.dart";
import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";

import "../services/inference/offline_inference_service.dart";
import "../services/storage/local_health_db.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "health_records_screen.dart";

enum _AnalysisModel { skin, muzzle }

class OfflineImageAnalysisScreen extends StatefulWidget {
  const OfflineImageAnalysisScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<OfflineImageAnalysisScreen> createState() =>
      _OfflineImageAnalysisScreenState();
}

class _OfflineImageAnalysisScreenState extends State<OfflineImageAnalysisScreen> {
  final LocalHealthDb _db = LocalHealthDb.instance;
  final OfflineInferenceService _inference = OfflineInferenceService.instance;
  final ImagePicker _picker = ImagePicker();

  _AnalysisModel _model = _AnalysisModel.skin;
  XFile? _image;
  String? _pickedFileName;
  String? _selectedCowId;
  List<CowRecord> _cows = const <CowRecord>[];
  bool _loading = true;
  bool _running = false;
  String? _error;
  String? _summary;
  String tr(String key) => widget.appState.t(key);
  String localize(String value) => widget.appState.localizeDynamicText(value);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _db.initialize();
      final cows = await _db.getAllCows();
      if (!mounted) {
        return;
      }
      setState(() {
        _cows = cows;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = "${tr("Failed to load resources:")} $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null || !mounted) {
      return;
    }
    setState(() {
      _image = image;
      _pickedFileName = image.name;
      _summary = null;
      _error = null;
    });
  }

  Future<void> _pickFromFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>["jpg", "jpeg", "png", "webp"],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) {
      return;
    }
    setState(() {
      _image = XFile(path);
      _pickedFileName = result!.files.single.name;
      _summary = null;
      _error = null;
    });
  }

  Future<void> _runAnalysis() async {
    if (_loading || _running) {
      return;
    }
    if (_image == null) {
      setState(() {
        _error = tr("Please select stored image first.");
      });
      return;
    }

    setState(() {
      _running = true;
      _error = null;
      _summary = null;
    });

    try {
      final bytes = await _image!.readAsBytes();

      if (_model == _AnalysisModel.skin) {
        final skin = await _inference.runSkinModel(bytes);
        final acousticPlaceholder = AcousticModelResult(
          label: "normal",
          probabilities: const <String, double>{
            "normal": 1.0,
            "food": 0.0,
            "cough": 0.0,
            "estrus": 0.0,
          },
          riskScore: 0.1,
          respiratoryDistress: false,
        );
        final fused = _inference.fuseHealth(
          acoustic: acousticPlaceholder,
          skin: skin,
        );

        final cowId = _selectedCowId ?? (_cows.isNotEmpty ? _cows.first.cowId : null);
        if (cowId == null) {
          setState(() {
            _error = tr("No cow found. Register a cow from workflow first.");
          });
          return;
        }

        await _db.insertHealthLog(
          cowId: cowId,
          acousticResult: <String, dynamic>{
            "label": "normal",
            "note": "offline_image_analysis_skin_only",
          },
          skinResult: <String, dynamic>{
            "label": skin.label,
            "probabilities": skin.probabilities,
            "risk_score": skin.riskScore,
          },
          riskScore: fused.riskScore,
          riskLevel: fused.riskLevel,
          healthStatus: fused.healthStatus,
          recommendations: fused.recommendations,
          timestamp: fused.timestamp,
        );

        final healthScore = (100 - (fused.riskScore * 100)).round().clamp(0, 100);
        final status = fused.riskLevel == "RED"
            ? "critical"
            : (fused.riskLevel == "YELLOW" ? "attention" : "healthy");
        final matchedCow = _cows.where((c) => c.cowId == cowId).firstOrNull;
        final existing = widget.appState.findCattleByMuzzleId(cowId) ??
            (matchedCow == null
                ? null
                : widget.appState.findCattleByNameAndBreed(
                    name: matchedCow.name,
                    breed: matchedCow.breed,
                  ));
        if (existing != null) {
          widget.appState.updateCattle(
            existing.copyWith(
              healthScore: healthScore,
              status: status,
              alerts: status == "critical" ? 2 : (status == "attention" ? 1 : 0),
              lastScan: "Just now",
            ),
          );
        } else if (matchedCow != null) {
          widget.appState.addCattle(
            name: matchedCow.name,
            breed: matchedCow.breed,
            age: matchedCow.age,
            location: matchedCow.location,
            healthScore: healthScore,
            status: status,
            digitalTwinActive: true,
            muzzleId: cowId,
          );
        }

        widget.appState.incrementScanCount();
        if (fused.riskLevel != "GREEN") {
          final cow = matchedCow;
          widget.appState.createAlert(
            cattleName: cow?.name ?? cowId,
            cattleBreed: cow?.breed ?? tr("Unknown"),
            type: fused.riskLevel == "RED" ? "critical" : "warning",
            title: "${tr("Offline Skin Analysis")} ${localize(fused.riskLevel)}",
            description: fused.recommendations,
            actionRequired: true,
          );
        }

        if (!mounted) {
          return;
        }
        setState(() {
          _summary =
              "${tr("Skin analysis complete.")} ${localize(fused.healthStatus)} (${localize(fused.riskLevel)}) ${tr("log saved.")}";
        });
        return;
      }

      final embeddingResult = await _inference.runMuzzleEmbedding(bytes);
      if (embeddingResult == null) {
        setState(() {
          _error = tr("Muzzle not detected in selected image.");
        });
        return;
      }

      final match = await _db.findBestMatch(
        embeddingResult.embedding,
        acceptThreshold: 0.82,
      );
      final cowId = match?.cow.cowId ?? _selectedCowId;
      if (cowId == null) {
        setState(() {
          _error = tr("No matching cow found. Select cow for log append.");
        });
        return;
      }

      final similarity = match?.similarity ?? 0.0;
      final matched = match != null;
      final level = matched ? "GREEN" : "YELLOW";

      await _db.insertHealthLog(
        cowId: cowId,
        acousticResult: <String, dynamic>{
          "label": "muzzle_only",
          "matched": matched,
          "similarity": similarity,
        },
        skinResult: const <String, dynamic>{
          "label": "not_run",
        },
        riskScore: matched ? 0.1 : 0.5,
        riskLevel: level,
        healthStatus: matched ? "Muzzle Verified" : "Muzzle Uncertain",
        recommendations: matched
            ? tr("Cow identity verified from stored image.")
            : tr("Identity uncertain. Capture fresh muzzle image."),
      );

      final riskScore = matched ? 0.1 : 0.5;
      final healthScore = (100 - (riskScore * 100)).round().clamp(0, 100);
      final status = matched ? "healthy" : "attention";
      final cow = _cows.where((c) => c.cowId == cowId).firstOrNull;
      final existing = widget.appState.findCattleByMuzzleId(cowId) ??
          (cow == null
              ? null
              : widget.appState.findCattleByNameAndBreed(
                  name: cow.name,
                  breed: cow.breed,
                ));
      if (existing != null) {
        widget.appState.updateCattle(
          existing.copyWith(
            healthScore: healthScore,
            status: status,
            alerts: status == "critical" ? 2 : (status == "attention" ? 1 : 0),
            lastScan: "Just now",
          ),
        );
      } else if (cow != null) {
        widget.appState.addCattle(
          name: cow.name,
          breed: cow.breed,
          age: cow.age,
          location: cow.location,
          healthScore: healthScore,
          status: status,
          digitalTwinActive: true,
          muzzleId: cowId,
        );
      }

      widget.appState.incrementScanCount();
      if (!matched) {
        widget.appState.createAlert(
          cattleName: cow?.name ?? cowId,
          cattleBreed: cow?.breed ?? tr("Unknown"),
          type: "warning",
          title: tr("Muzzle verification uncertain"),
          description: tr("Stored image verification below threshold."),
          actionRequired: true,
        );
      }

      if (!mounted) {
        return;
      }
        setState(() {
          _summary =
              "${tr("Muzzle analysis complete.")} ${matched ? tr("Matched") : tr("Unmatched")} ${tr("log appended.")}";
        });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = "${tr("Offline image analysis failed:")} $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
        });
      }
    }
  }

  Future<void> _openRecords() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HealthRecordsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? AppColors.backgroundDark : AppColors.background;
    final appBarBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final appBarText = isDark ? Colors.white : AppColors.text;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        title: Text(
          tr("Offline Image Analysis"),
          style: TextStyle(color: appBarText),
        ),
        backgroundColor: appBarBg,
        actions: [
          IconButton(
            onPressed: _openRecords,
            icon: const Icon(Icons.history),
            tooltip: tr("Open Records"),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildModelSelector(),
                  const SizedBox(height: 12),
                  _buildCowSelector(),
                  const SizedBox(height: 12),
                  _buildImagePicker(),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _running ? null : _runAnalysis,
                      icon: const Icon(Icons.analytics),
                      label: Text(tr("Run Analysis")),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                      ),
                    ),
                  ),
                  if (_running) ...[
                    const SizedBox(height: 12),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ],
                  if (_summary != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _summary!,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildModelSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final titleColor = isDark ? Colors.white : AppColors.text;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Model"),
            style: TextStyle(
              color: titleColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<_AnalysisModel>(
            segments: [
              ButtonSegment<_AnalysisModel>(
                value: _AnalysisModel.skin,
                label: Text(tr("Skin")),
                icon: const Icon(Icons.health_and_safety),
              ),
              ButtonSegment<_AnalysisModel>(
                value: _AnalysisModel.muzzle,
                label: Text(tr("Muzzle")),
                icon: const Icon(Icons.fingerprint),
              ),
            ],
            selected: {_model},
            onSelectionChanged: (set) {
              setState(() {
                _model = set.first;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCowSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedCowId,
        decoration: InputDecoration(
          labelText: tr("Target Cow (optional for muzzle match)"),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: _cows
            .map(
              (cow) => DropdownMenuItem<String>(
                value: cow.cowId,
                child: Text("${cow.name} (${cow.cowId})"),
              ),
            )
            .toList(),
        onChanged: (value) {
          setState(() {
            _selectedCowId = value;
          });
        },
      ),
    );
  }

  Widget _buildImagePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final subtitle = isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _pickedFileName ?? tr("No image selected"),
            style: TextStyle(color: subtitle),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _running ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo),
                  label: Text(tr("Gallery")),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _running ? null : _pickFromFiles,
                  icon: const Icon(Icons.folder_open),
                  label: Text(tr("Files")),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          if (_image != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(_image!.path),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
