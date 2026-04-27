// ignore_for_file: unused_element, unused_field

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:file_picker/file_picker.dart";
import "package:flutter/material.dart";
import "package:flutter_tts/flutter_tts.dart";
import "package:http/http.dart" as http;
import "package:image_picker/image_picker.dart";
import "package:path/path.dart" as path_util;
import "package:path_provider/path_provider.dart";
import "package:record/record.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../models/app_models.dart";
import "../services/inference/offline_inference_service.dart";
import "../services/storage/local_health_db.dart";
import "../state/app_state.dart";
import "../theme/app_colors.dart";
import "health_check_screen.dart";
import "health_records_screen.dart";

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  static const String _prefVoiceOutput = "settings_voice_output";
  static const String _geminiApiKey = String.fromEnvironment("GEMINI_API_KEY");
  static const String _openRouterApiKey =
      String.fromEnvironment("OPENROUTER_API_KEY");
  static const String _openAiApiKey = String.fromEnvironment("OPENAI_API_KEY");
  static const String _geminiModel = "gemini-2.0-flash";
  static const String _openRouterModel = "google/gemini-2.0-flash-001";
  static const String _openAiModel =
      String.fromEnvironment("OPENAI_MODEL", defaultValue: "gpt-4o-mini");
  static const String _openAiTranscriptionModel = String.fromEnvironment(
      "OPENAI_TRANSCRIPTION_MODEL",
      defaultValue: "whisper-1");
  static const String _openRouterTranscriptionModel = String.fromEnvironment(
      "OPENROUTER_TRANSCRIPTION_MODEL",
      defaultValue: "openrouter/free");
  static const String _openAiLaunchHint =
      "Launch with --dart-define-from-file=.env.local.json or add OPENAI_API_KEY / OPENROUTER_API_KEY.";
  static const Map<String, String> _ttsLocaleByLanguageCode = <String, String>{
    "hindi": "hi-IN",
    "marathi": "mr-IN",
    "gujarati": "gu-IN",
    "punjabi": "pa-IN",
    "bengali": "bn-IN",
    "tamil": "ta-IN",
    "telugu": "te-IN",
    "kannada": "kn-IN",
    "malayalam": "ml-IN",
    "english": "en-US",
  };
  static const Map<String, String> _languageNames = <String, String>{
    "hindi": "Hindi",
    "marathi": "Marathi",
    "gujarati": "Gujarati",
    "punjabi": "Punjabi",
    "bengali": "Bengali",
    "tamil": "Tamil",
    "telugu": "Telugu",
    "kannada": "Kannada",
    "malayalam": "Malayalam",
    "english": "English",
  };

  final LocalHealthDb _db = LocalHealthDb.instance;
  final OfflineInferenceService _inference = OfflineInferenceService.instance;
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _voiceRecorder = AudioRecorder();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _assistantInputController =
      TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  bool _loading = true;
  bool _refreshingSummary = false;
  bool _analyzingImage = false;
  bool _assistantReplying = false;
  bool _voiceRecording = false;
  bool _voiceTranscribing = false;
  bool _voiceOutputEnabled = true;
  bool _useGemini = _geminiApiKey.trim().isNotEmpty ||
      _openRouterApiKey.trim().isNotEmpty ||
      _openAiApiKey.trim().isNotEmpty;

  String? _selectedCowId;
  String? _error;
  String? _analysisSummary;
  String _assistantSummary = "";
  String tr(String key) => widget.appState.t(key);
  String localize(String value) => widget.appState.localizeDynamicText(value);

  List<CowRecord> _dbCows = const <CowRecord>[];
  List<_CowTarget> _targets = const <_CowTarget>[];
  final List<_AssistantMessage> _assistantMessages = <_AssistantMessage>[];
  Uint8List? _pendingAttachmentBytes;
  String? _pendingAttachmentName;
  String? _pendingAttachmentMimeType;
  String? _pendingAttachmentText;

  bool get _geminiConfigured =>
      _geminiApiKey.trim().isNotEmpty ||
      _openRouterApiKey.trim().isNotEmpty ||
      _openAiApiKey.trim().isNotEmpty;

  bool get _assistantBusy => _assistantReplying || _voiceTranscribing;

  bool get _assistantComposerLocked => _assistantBusy || _voiceRecording;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _assistantInputController.dispose();
    _chatScrollController.dispose();
    _voiceRecorder.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _db.initialize();
      await _loadAssistantPreferences();
      await _refreshLocalInsight();
      await _loadAssistantChatFromDb();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "${tr("Assistant initialization failed:")} $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _refreshLocalInsight() async {
    if (mounted) {
      setState(() {
        _refreshingSummary = true;
        _error = null;
      });
    }

    try {
      final cows = await _db.getAllCows();
      final logs = await _db.getHealthLogs();
      final targets = _buildTargets(
        dbCows: cows,
        appCattle: widget.appState.cattle,
      );
      if (!mounted) return;

      final summary = _buildLocalSummary(
        cattle: widget.appState.cattle,
        alerts: widget.appState.alerts,
        logs: logs,
        cowMap: {for (final cow in targets) cow.id: cow},
      );

      setState(() {
        _dbCows = cows;
        _targets = targets;
        _selectedCowId ??= targets.isNotEmpty ? targets.first.id : null;
        _assistantSummary = summary;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "Unable to analyze local reports: $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _refreshingSummary = false;
        });
      }
    }
  }

  String _buildLocalSummary({
    required List<Cattle> cattle,
    required List<FarmAlert> alerts,
    required List<HealthLogRecord> logs,
    required Map<String, _CowTarget> cowMap,
  }) {
    final total = cattle.length;
    final critical = cattle.where((c) => c.status == "critical").length;
    final attention = cattle.where((c) => c.status == "attention").length;
    final healthy = total - critical - attention;
    final unreadAlerts = alerts.where((a) => !a.read).length;

    final latestByCow = <String, HealthLogRecord>{};
    for (final log in logs) {
      latestByCow.putIfAbsent(log.cowId, () => log);
    }

    HealthLogRecord? topRisk;
    for (final log in latestByCow.values) {
      if (topRisk == null || log.riskScore > topRisk.riskScore) {
        topRisk = log;
      }
    }

    final latestLines = logs.take(3).map((log) {
      final name = cowMap[log.cowId]?.name ?? log.cowId;
      final score = (log.riskScore * 100).toStringAsFixed(1);
      return "$name - ${localize(log.riskLevel)} ($score%)";
    }).join("\n");

    final topRiskLine = topRisk == null
        ? tr("No health logs found yet.")
        : "${tr("Highest current risk:")} ${(cowMap[topRisk.cowId]?.name ?? topRisk.cowId)} "
            "(${localize(topRisk.riskLevel)}, ${(topRisk.riskScore * 100).toStringAsFixed(1)}%).";

    final needsDeepCheck = critical > 0 || attention > 0 || unreadAlerts > 0;
    final actionLine = needsDeepCheck
        ? tr("Action: Assistant gallery analysis recommended for high-risk cattle.")
        : tr("Action: Continue routine offline monitoring.");

    final recentReportsLine = latestLines.isEmpty
        ? tr("Recent reports: none")
        : "${tr("Recent reports:")}\n$latestLines";

    return "${tr("Herd Summary")}\n"
        "${tr("Total Cattle")}: $total\n"
        "${tr("Healthy")}: $healthy, ${tr("Attention")}: $attention, ${tr("Critical")}: $critical\n"
        "${tr("Unread Alerts")}: $unreadAlerts\n\n"
        "$topRiskLine\n\n"
        "$recentReportsLine\n\n"
        "$actionLine";
  }

  List<_CowTarget> _buildTargets({
    required List<CowRecord> dbCows,
    required List<Cattle> appCattle,
  }) {
    final byId = <String, _CowTarget>{};

    for (final cow in dbCows) {
      byId[cow.cowId] = _CowTarget(
        id: cow.cowId,
        name: cow.name,
        breed: cow.breed,
        age: cow.age,
        location: cow.location,
      );
    }

    for (final cattle in appCattle) {
      final cowId = cattle.muzzleId.trim();
      if (cowId.isEmpty || byId.containsKey(cowId)) continue;
      byId[cowId] = _CowTarget(
        id: cowId,
        name: cattle.name,
        breed: cattle.breed,
        age: cattle.age,
        location: cattle.location,
      );
    }

    final targets = byId.values.toList();
    targets.sort((a, b) => a.name.compareTo(b.name));
    return targets;
  }

  Future<void> _runAssistantImageAnalysis() async {
    if (_loading || _analyzingImage) return;

    final selectedCowId = _selectedCowId;
    if (selectedCowId == null || selectedCowId.isEmpty) {
      setState(() {
        _error = tr("Select a cattle target first.");
      });
      return;
    }
    final selectedTarget =
        _targets.firstWhereOrNull((c) => c.id == selectedCowId);

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (image == null || !mounted) return;

    setState(() {
      _analyzingImage = true;
      _error = null;
      _analysisSummary = null;
    });

    try {
      final bytes = await image.readAsBytes();
      final skin = await _inference.runSkinModel(bytes);
      const acousticFallback = AcousticModelResult(
        label: "normal",
        probabilities: <String, double>{
          "normal": 1.0,
          "food": 0.0,
          "cough": 0.0,
          "estrus": 0.0,
        },
        riskScore: 0.1,
        respiratoryDistress: false,
      );

      final fused = _inference.fuseHealth(
        acoustic: acousticFallback,
        skin: skin,
      );

      await _ensureCowExistsInDb(
        cowId: selectedCowId,
        target: selectedTarget,
      );

      _GeminiImageAssessment? geminiAssessment;
      if (_useGemini && _geminiConfigured) {
        geminiAssessment = await _analyzeImageWithGemini(
          imageBytes: bytes,
          imageName: image.name,
          cowId: selectedCowId,
          skin: skin,
          fused: fused,
        );
      }
      final finalFused = _mergeFusedResult(
        offline: fused,
        skin: skin,
        gemini: geminiAssessment,
      );

      await _db.insertHealthLog(
        cowId: selectedCowId,
        acousticResult: <String, dynamic>{
          "label": "assistant_skin_only",
          "source": "ai_assistant",
          "gemini_used": geminiAssessment != null,
          "gemini_confidence": geminiAssessment?.confidence ?? 0.0,
        },
        skinResult: <String, dynamic>{
          "label": skin.label,
          "probabilities": skin.probabilities,
          "risk_score": skin.riskScore,
          "lumpy_detected": skin.lumpyDetected,
          "gemini_likely_condition": geminiAssessment?.likelyCondition,
          "gemini_lumpy_suspected": geminiAssessment?.lumpySuspected ?? false,
          "gemini_explanation": geminiAssessment?.explanation,
        },
        riskScore: finalFused.riskScore,
        riskLevel: finalFused.riskLevel,
        healthStatus: finalFused.healthStatus,
        recommendations: finalFused.recommendations,
        timestamp: finalFused.timestamp,
      );

      _applyAssessmentToAppState(
        cowId: selectedCowId,
        target: selectedTarget,
        fused: finalFused,
        recommendation: finalFused.recommendations,
      );

      final labelName = selectedTarget?.name ?? selectedCowId;
      final statusLine =
          "${localize(finalFused.healthStatus)} (${localize(finalFused.riskLevel)}, ${(finalFused.riskScore * 100).toStringAsFixed(1)}%)";
      final sourceLine = geminiAssessment == null
          ? (_useGemini && _geminiConfigured
              ? tr("Source: Offline model (cloud response unavailable)")
              : tr("Source: Offline model"))
          : tr("Source: Gemini + Offline fusion");

      if (!mounted) return;
      setState(() {
        _analysisSummary =
            "${tr("Assistant updated report for")} $labelName.\n${tr("Result")}: $statusLine\n$sourceLine";
      });
      await _refreshLocalInsight();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "${tr("Assistant image analysis failed:")} $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _analyzingImage = false;
        });
      }
    }
  }

  void _applyAssessmentToAppState({
    required String cowId,
    required _CowTarget? target,
    required FusedHealthResult fused,
    required String recommendation,
  }) {
    final existing = widget.appState.findCattleByMuzzleId(cowId) ??
        (target == null
            ? null
            : widget.appState.findCattleByNameAndBreed(
                name: target.name,
                breed: target.breed,
              ));
    final healthScore = (100 - (fused.riskScore * 100)).round().clamp(0, 100);
    final status = _riskToStatus(fused.riskLevel);
    final alertCount =
        status == "critical" ? 2 : (status == "attention" ? 1 : 0);

    if (existing != null) {
      widget.appState.updateCattle(
        existing.copyWith(
          healthScore: healthScore,
          status: status,
          alerts: alertCount,
          lastScan: "Just now",
        ),
      );
    } else if (target != null) {
      widget.appState.addCattle(
        name: target.name,
        breed: target.breed,
        age: target.age <= 0 ? 3 : target.age,
        location: target.location,
        healthScore: healthScore,
        status: status,
        digitalTwinActive: true,
        muzzleId: cowId,
      );
    }

    widget.appState.incrementScanCount();

    if (fused.riskLevel != "GREEN") {
      widget.appState.createAlert(
        cattleName: target?.name ?? cowId,
        cattleBreed: target?.breed ?? tr("Unknown"),
        type: fused.riskLevel == "RED" ? "critical" : "warning",
        title: "AI Assistant Risk ${fused.riskLevel}",
        description: recommendation,
        actionRequired: true,
      );
    }
  }

  String _riskToStatus(String riskLevel) {
    if (riskLevel == "RED") return "critical";
    if (riskLevel == "YELLOW") return "attention";
    return "healthy";
  }

  String _maxRiskLevel(String a, String b) {
    final pa = _riskPriority(a);
    final pb = _riskPriority(b);
    return pa >= pb ? a : b;
  }

  int _riskPriority(String level) {
    final v = level.toUpperCase();
    if (v == "RED") return 3;
    if (v == "YELLOW") return 2;
    return 1;
  }

  FusedHealthResult _mergeFusedResult({
    required FusedHealthResult offline,
    required SkinModelResult skin,
    required _GeminiImageAssessment? gemini,
  }) {
    if (gemini == null) {
      return offline;
    }

    var riskLevel = _maxRiskLevel(offline.riskLevel, gemini.riskLevel);
    var riskScore = offline.riskScore > gemini.riskScore
        ? offline.riskScore
        : gemini.riskScore;

    if (skin.lumpyDetected || gemini.lumpySuspected) {
      riskLevel = "RED";
      final severity =
          ((skin.riskScore + gemini.confidence) / 2).clamp(0.0, 1.0);
      final redFloor = 0.55 + (0.25 * severity);
      if (riskScore < redFloor) {
        riskScore = redFloor;
      }
    }

    final healthStatus = switch (riskLevel) {
      "RED" => "Critical Risk",
      "YELLOW" => "Moderate Risk",
      _ => "Stable",
    };

    final recParts = <String>[
      offline.recommendations,
    ];
    if (gemini.recommendations.trim().isNotEmpty) {
      recParts.add("Gemini Recommendation: ${gemini.recommendations.trim()}");
    }
    if (gemini.explanation.trim().isNotEmpty) {
      recParts.add("Gemini Observation: ${gemini.explanation.trim()}");
    }

    return FusedHealthResult(
      riskScore: riskScore.clamp(0.0, 1.0),
      riskLevel: riskLevel,
      healthStatus: healthStatus,
      recommendations: recParts.join("\n\n"),
      overrideApplied: true,
      timestamp: offline.timestamp,
    );
  }

  Future<void> _ensureCowExistsInDb({
    required String cowId,
    required _CowTarget? target,
  }) async {
    final exists = _dbCows.any((cow) => cow.cowId == cowId);
    if (exists || target == null) {
      return;
    }

    final record = CowRecord(
      cowId: cowId,
      name: target.name,
      breed: target.breed,
      age: target.age <= 0 ? 3 : target.age,
      location: target.location,
      embeddingVector: const <double>[],
    );
    await _db.upsertCow(record);
    _dbCows = <CowRecord>[..._dbCows, record];
  }

  Future<_GeminiImageAssessment?> _analyzeImageWithGemini({
    required Uint8List imageBytes,
    required String imageName,
    required String cowId,
    required SkinModelResult skin,
    required FusedHealthResult fused,
  }) async {
    final openAiKey = _openAiApiKey.trim();
    final googleKey = _geminiApiKey.trim();
    final openRouterKey = _openRouterApiKey.trim();
    if (openAiKey.isEmpty && googleKey.isEmpty && openRouterKey.isEmpty) {
      return null;
    }

    final prompt = _buildGeminiPrompt(
      cowId: cowId,
      skin: skin,
      fused: fused,
    );
    final mimeType = _mimeTypeFor(imageName);
    final base64Image = base64Encode(imageBytes);

    try {
      if (openAiKey.isNotEmpty) {
        final uri = Uri.parse("https://api.openai.com/v1/chat/completions");
        final body = <String, dynamic>{
          "model": _openAiModel,
          "messages": <Map<String, dynamic>>[
            <String, dynamic>{
              "role": "user",
              "content": <Map<String, dynamic>>[
                <String, dynamic>{
                  "type": "text",
                  "text": prompt,
                },
                <String, dynamic>{
                  "type": "image_url",
                  "image_url": <String, dynamic>{
                    "url": "data:$mimeType;base64,$base64Image",
                  },
                },
              ],
            },
          ],
          "temperature": 0.1,
          "max_tokens": 300,
        };

        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openAiKey",
              },
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 25));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final choices = decoded["choices"];
            if (choices is List<dynamic> && choices.isNotEmpty) {
              final firstChoice = choices.first;
              if (firstChoice is Map<String, dynamic>) {
                final message = firstChoice["message"];
                if (message is Map<String, dynamic>) {
                  final rawContent = message["content"];
                  String? text;
                  if (rawContent is String) {
                    text = rawContent.trim();
                  } else if (rawContent is List<dynamic>) {
                    for (final part in rawContent) {
                      if (part is Map<String, dynamic> &&
                          part["text"] != null) {
                        text = part["text"].toString().trim();
                        break;
                      }
                    }
                  }
                  final parsed = _parseGeminiAssessment(text);
                  if (parsed != null) {
                    return parsed;
                  }
                }
              }
            }
          }
        }
      }

      if (googleKey.isNotEmpty) {
        final body = <String, dynamic>{
          "contents": <Map<String, dynamic>>[
            <String, dynamic>{
              "parts": <Map<String, dynamic>>[
                <String, dynamic>{"text": prompt},
                <String, dynamic>{
                  "inlineData": <String, dynamic>{
                    "mimeType": mimeType,
                    "data": base64Image,
                  },
                },
              ],
            },
          ],
          "generationConfig": <String, dynamic>{
            "temperature": 0.1,
            "maxOutputTokens": 300,
          },
        };

        final uri = Uri.parse(
          "https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent?key=$googleKey",
        );

        final response = await http
            .post(
              uri,
              headers: const <String, String>{
                "Content-Type": "application/json",
              },
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 25));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final candidates = decoded["candidates"];
            if (candidates is List<dynamic> && candidates.isNotEmpty) {
              final first = candidates.first;
              if (first is Map<String, dynamic>) {
                final content = first["content"];
                if (content is Map<String, dynamic>) {
                  final parts = content["parts"];
                  if (parts is List<dynamic> && parts.isNotEmpty) {
                    final firstPart = parts.first;
                    if (firstPart is Map<String, dynamic>) {
                      final text = firstPart["text"]?.toString().trim();
                      final parsed = _parseGeminiAssessment(text);
                      if (parsed != null) {
                        return parsed;
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      if (openRouterKey.isNotEmpty) {
        final uri = Uri.parse("https://openrouter.ai/api/v1/chat/completions");
        final body = <String, dynamic>{
          "model": _openRouterModel,
          "messages": <Map<String, dynamic>>[
            <String, dynamic>{
              "role": "user",
              "content": <Map<String, dynamic>>[
                <String, dynamic>{
                  "type": "text",
                  "text": prompt,
                },
                <String, dynamic>{
                  "type": "image_url",
                  "image_url": <String, dynamic>{
                    "url": "data:$mimeType;base64,$base64Image",
                  },
                },
              ],
            },
          ],
          "temperature": 0.1,
          "max_tokens": 300,
        };

        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openRouterKey",
                "HTTP-Referer": "https://pranag.local",
                "X-Title": "PRANA-G AI Assistant",
              },
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 25));

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return null;
        }

        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          return null;
        }

        final choices = decoded["choices"];
        if (choices is! List<dynamic> || choices.isEmpty) {
          return null;
        }
        final firstChoice = choices.first;
        if (firstChoice is! Map<String, dynamic>) {
          return null;
        }
        final message = firstChoice["message"];
        if (message is! Map<String, dynamic>) {
          return null;
        }

        final rawContent = message["content"];
        String? text;
        if (rawContent is String) {
          text = rawContent.trim();
        } else if (rawContent is List<dynamic>) {
          for (final part in rawContent) {
            if (part is Map<String, dynamic> && part["text"] != null) {
              text = part["text"].toString().trim();
              break;
            }
          }
        }

        return _parseGeminiAssessment(text);
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String _buildGeminiPrompt({
    required String cowId,
    required SkinModelResult skin,
    required FusedHealthResult fused,
  }) {
    return "You are a veterinary image triage assistant for cattle.\n"
        "Cow ID: $cowId\n"
        "Offline skin label: ${skin.label}\n"
        "Offline skin risk score: ${(skin.riskScore * 100).toStringAsFixed(1)}%\n"
        "Offline fused risk level: ${fused.riskLevel}\n"
        "Offline fused health status: ${fused.healthStatus}\n\n"
        "Analyze the image and return ONLY valid JSON with exact schema:\n"
        "{"
        "\"risk_level\":\"GREEN|YELLOW|RED\","
        "\"risk_score\":0.0,"
        "\"lumpy_suspected\":false,"
        "\"likely_condition\":\"...\","
        "\"confidence\":0.0,"
        "\"explanation\":\"...\","
        "\"recommendations\":\"...\""
        "}\n"
        "Rules:\n"
        "- if lumpy skin signs are visible, risk_level must be RED.\n"
        "- risk_score and confidence must be 0 to 1.\n"
        "- explanation and recommendations must be concise.";
  }

  _GeminiImageAssessment? _parseGeminiAssessment(String? text) {
    if (text == null || text.isEmpty) {
      return null;
    }

    final payload = _extractJsonObject(text);
    if (payload == null) {
      return null;
    }

    String level = (payload["risk_level"] ?? "GREEN").toString().toUpperCase();
    if (level != "GREEN" && level != "YELLOW" && level != "RED") {
      level = "GREEN";
    }

    final likelyCondition = (payload["likely_condition"] ?? "").toString();
    final explanation = (payload["explanation"] ?? "").toString();
    final recommendations = (payload["recommendations"] ?? "").toString();
    final confidence =
        _asDouble(payload["confidence"], fallback: 0.0).clamp(0.0, 1.0);
    var riskScore =
        _asDouble(payload["risk_score"], fallback: 0.0).clamp(0.0, 1.0);

    final textBlob = "$likelyCondition $explanation".toLowerCase();
    final lumpyByText = textBlob.contains("lumpy") ||
        textBlob.contains("lump") ||
        textBlob.contains("skin lesion");
    final lumpySuspected = _asBool(payload["lumpy_suspected"]) || lumpyByText;

    if (lumpySuspected && level == "GREEN") {
      level = "RED";
    }
    if (lumpySuspected) {
      final lumpyFloor = 0.58 + (confidence * 0.22);
      if (riskScore < lumpyFloor) {
        riskScore = lumpyFloor;
      }
    }

    return _GeminiImageAssessment(
      riskLevel: level,
      riskScore: riskScore,
      lumpySuspected: lumpySuspected,
      likelyCondition: likelyCondition,
      explanation: explanation,
      recommendations: recommendations,
      confidence: confidence,
    );
  }

  Map<String, dynamic>? _extractJsonObject(String text) {
    final trimmed = text.trim();
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}

    final start = trimmed.indexOf("{");
    final end = trimmed.lastIndexOf("}");
    if (start < 0 || end <= start) {
      return null;
    }

    final raw = trimmed.substring(start, end + 1);
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  double _asDouble(Object? value, {required double fallback}) {
    if (value is num) {
      return value.toDouble();
    }
    if (value == null) {
      return fallback;
    }
    return double.tryParse(value.toString()) ?? fallback;
  }

  bool _asBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    final raw = value?.toString().toLowerCase().trim();
    return raw == "true" || raw == "yes" || raw == "1";
  }

  String _mimeTypeFor(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith(".png")) return "image/png";
    if (lower.endsWith(".webp")) return "image/webp";
    return "image/jpeg";
  }

  String _guessAttachmentMimeType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith(".png")) return "image/png";
    if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
    if (lower.endsWith(".webp")) return "image/webp";
    if (lower.endsWith(".txt") || lower.endsWith(".log")) return "text/plain";
    if (lower.endsWith(".csv")) return "text/csv";
    if (lower.endsWith(".json")) return "application/json";
    return "application/octet-stream";
  }

  Future<void> _loadAssistantChatFromDb() async {
    final stored = await _db.getAssistantMessages(limit: 200);
    if (!mounted) return;

    if (stored.isEmpty) {
      setState(() {
        _assistantMessages
          ..clear()
          ..add(
            _AssistantMessage(
              role: _AssistantRole.assistant,
              text:
                  "Assistant ready. Type your prompt, attach file/image, and send.",
              source: "system",
              timestamp: DateTime.now(),
            ),
          );
      });
      return;
    }

    final restored = stored.map((row) {
      final role =
          row.role == "user" ? _AssistantRole.user : _AssistantRole.assistant;
      final source = row.source.trim().isEmpty ? null : row.source.trim();
      return _AssistantMessage(
        role: role,
        text: row.text,
        source: source,
        timestamp: row.timestamp,
      );
    }).toList(growable: false);

    setState(() {
      _assistantMessages
        ..clear()
        ..addAll(restored);
    });
  }

  Future<void> _loadAssistantPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _voiceOutputEnabled = prefs.getBool(_prefVoiceOutput) ?? true;
  }

  String _normalizedLanguageCode(String? code) {
    if (code == null) return "english";
    final normalized = code.trim().toLowerCase();
    if (_ttsLocaleByLanguageCode.containsKey(normalized)) return normalized;
    return "english";
  }

  String? _detectLanguageCodeFromText(String text) {
    final input = text.trim();
    if (input.isEmpty) return null;

    final selected =
        _normalizedLanguageCode(widget.appState.selectedLanguageCode);
    if (RegExp(r"[\u0A80-\u0AFF]").hasMatch(input)) return "gujarati";
    if (RegExp(r"[\u0A00-\u0A7F]").hasMatch(input)) return "punjabi";
    if (RegExp(r"[\u0980-\u09FF]").hasMatch(input)) return "bengali";
    if (RegExp(r"[\u0B80-\u0BFF]").hasMatch(input)) return "tamil";
    if (RegExp(r"[\u0C00-\u0C7F]").hasMatch(input)) return "telugu";
    if (RegExp(r"[\u0C80-\u0CFF]").hasMatch(input)) return "kannada";
    if (RegExp(r"[\u0D00-\u0D7F]").hasMatch(input)) return "malayalam";
    if (RegExp(r"[\u0900-\u097F]").hasMatch(input)) {
      return selected == "marathi" ? "marathi" : "hindi";
    }
    if (RegExp(r"[A-Za-z]").hasMatch(input)) {
      return selected == "english" ? "english" : selected;
    }
    return selected;
  }

  String _languageInstructionForPrompt(String prompt) {
    final languageCode = _detectLanguageCodeFromText(prompt) ??
        _normalizedLanguageCode(widget.appState.selectedLanguageCode);
    final languageName = _languageNames[languageCode] ?? "English";
    return "Always reply in the same language and script as the user's latest message. "
        "For this request, respond in $languageName. If uncertain, still respond in $languageName.";
  }

  String _sanitizeTextForSpeech(String text) {
    var cleaned = text;
    cleaned = cleaned.replaceAll(RegExp(r"```[\s\S]*?```"), " ");
    cleaned = cleaned.replaceAll(RegExp(r"`([^`]*)`"), r"$1");
    cleaned = cleaned.replaceAll(RegExp(r"https?://\S+"), " ");
    cleaned = cleaned.replaceAll(RegExp(r"[_*#>~]"), " ");
    cleaned = cleaned.replaceAll(RegExp(r"\s+"), " ").trim();
    return cleaned;
  }

  Future<void> _speakAssistantMessageIfEnabled(
      _AssistantMessage message) async {
    if (message.role != _AssistantRole.assistant) return;

    final source = (message.source ?? "").trim().toLowerCase();
    if (source == "system" || source == "error") return;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_prefVoiceOutput) ?? _voiceOutputEnabled;
    _voiceOutputEnabled = enabled;
    if (!enabled) return;

    final cleaned = _sanitizeTextForSpeech(message.text);
    if (cleaned.isEmpty) return;
    final speakText =
        cleaned.length > 900 ? "${cleaned.substring(0, 900)}..." : cleaned;

    final languageCode = _detectLanguageCodeFromText(cleaned) ??
        _normalizedLanguageCode(widget.appState.selectedLanguageCode);
    final locale = _ttsLocaleByLanguageCode[languageCode] ?? "en-US";

    try {
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.stop();
      await _tts.speak(speakText);
    } catch (_) {
      // Keep chat flow uninterrupted if text-to-speech is unavailable.
    }
  }

  void _addAssistantMessage({
    required _AssistantRole role,
    required String text,
    String? source,
  }) {
    if (!mounted) return;
    final msg = _AssistantMessage(
      role: role,
      text: text.trim(),
      source: source,
      timestamp: DateTime.now(),
    );
    setState(() {
      _assistantMessages.add(msg);
    });

    _persistAssistantMessage(msg);
    Future<void>.microtask(() => _speakAssistantMessageIfEnabled(msg));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _persistAssistantMessage(_AssistantMessage msg) async {
    try {
      await _db.insertAssistantMessage(
        role: msg.role == _AssistantRole.user ? "user" : "assistant",
        text: msg.text,
        source: msg.source ?? "",
        timestamp: msg.timestamp,
      );
    } catch (_) {}
  }

  Map<String, String> _parseCommandFields(String prompt) {
    final matches = RegExp(r"([a-zA-Z_ ]+)\s*[:=]\s*([^,;\n]+)")
        .allMatches(prompt)
        .toList(growable: false);
    final out = <String, String>{};
    for (final m in matches) {
      final rawKey = (m.group(1) ?? "").trim().toLowerCase();
      final key = rawKey.replaceAll(" ", "_");
      final value = (m.group(2) ?? "").trim();
      if (key.isEmpty || value.isEmpty) continue;
      out[key] = value;
    }
    return out;
  }

  Cattle? _findCattleForWriteCommand(
      Map<String, String> fields, String prompt) {
    final muzzleId =
        (fields["muzzle_id"] ?? fields["muzzleid"] ?? fields["cow_id"] ?? "")
            .trim();
    if (muzzleId.isNotEmpty) {
      return widget.appState.findCattleByMuzzleId(muzzleId);
    }

    final name = (fields["name"] ?? "").trim();
    final breed = (fields["breed"] ?? "").trim();
    if (name.isNotEmpty && breed.isNotEmpty) {
      return widget.appState.findCattleByNameAndBreed(name: name, breed: breed);
    }

    final normalized = prompt.trim().toLowerCase();
    final commandRemoved = normalized
        .replaceFirst(RegExp(r"^(update|edit|remove|delete)\s+cattle"), "")
        .trim();
    if (commandRemoved.isEmpty) return null;

    final byName = widget.appState.cattle
        .where((c) => c.name.trim().toLowerCase() == commandRemoved)
        .toList(growable: false);
    if (byName.length == 1) return byName.first;

    return widget.appState.findCattleByMuzzleId(commandRemoved);
  }

  String _normalizeWriteStatus(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == "critical" || value == "red") return "critical";
    if (value == "attention" || value == "yellow" || value == "warning") {
      return "attention";
    }
    return "healthy";
  }

  Future<String?> _tryHandleLocalWriteCommand(String prompt) async {
    final normalized = prompt.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    if (!(normalized.startsWith("add cattle") ||
        normalized.startsWith("update cattle") ||
        normalized.startsWith("edit cattle") ||
        normalized.startsWith("remove cattle") ||
        normalized.startsWith("delete cattle"))) {
      return null;
    }

    final fields = _parseCommandFields(prompt);

    if (normalized.startsWith("add cattle")) {
      final name = (fields["name"] ?? "").trim();
      final breed = (fields["breed"] ?? "").trim();
      final location = (fields["location"] ?? "").trim();
      final age = int.tryParse((fields["age"] ?? "").trim()) ?? 0;
      final healthScore = int.tryParse(
              (fields["health_score"] ?? fields["health"] ?? "").trim()) ??
          80;
      final status = _normalizeWriteStatus(fields["status"] ?? "healthy");
      final digitalTwin =
          (fields["digital_twin"] ?? fields["digital_twin_active"] ?? "true")
                  .trim()
                  .toLowerCase() !=
              "false";
      final muzzleId = (fields["muzzle_id"] ?? fields["muzzleid"] ?? "").trim();

      if (name.isEmpty || breed.isEmpty || location.isEmpty || age <= 0) {
        return "Add cattle failed. Use: add cattle name=..., breed=..., age=..., location=..., status=healthy|attention|critical";
      }
      widget.appState.addCattle(
        name: name,
        breed: breed,
        age: age,
        location: location,
        healthScore: healthScore.clamp(0, 100),
        status: status,
        digitalTwinActive: digitalTwin,
        muzzleId: muzzleId.isEmpty ? null : muzzleId,
      );
      await _refreshLocalInsight();
      return "Cattle added successfully: $name ($breed).";
    }

    final target = _findCattleForWriteCommand(fields, prompt);
    if (target == null) {
      return "Cattle not found. Provide `muzzle_id=...` or exact `name` + `breed`.";
    }

    if (normalized.startsWith("remove cattle") ||
        normalized.startsWith("delete cattle")) {
      widget.appState.removeCattle(target.id);
      await _refreshLocalInsight();
      return "Cattle removed: ${target.name} (${target.muzzleId}).";
    }

    final name = (fields["name"] ?? target.name).trim();
    final breed = (fields["breed"] ?? target.breed).trim();
    final location = (fields["location"] ?? target.location).trim();
    final age = int.tryParse((fields["age"] ?? "").trim()) ?? target.age;
    final healthScore = int.tryParse(
            (fields["health_score"] ?? fields["health"] ?? "").trim()) ??
        target.healthScore;
    final status = fields.containsKey("status")
        ? _normalizeWriteStatus(fields["status"] ?? "healthy")
        : target.status;
    final digitalTwin = fields.containsKey("digital_twin") ||
            fields.containsKey("digital_twin_active")
        ? (fields["digital_twin"] ?? fields["digital_twin_active"] ?? "true")
                .trim()
                .toLowerCase() !=
            "false"
        : target.digitalTwinActive;

    widget.appState.updateCattle(
      target.copyWith(
        name: name,
        breed: breed,
        age: age,
        location: location,
        healthScore: healthScore.clamp(0, 100),
        status: status,
        digitalTwinActive: digitalTwin,
        alerts: status == "critical" ? 2 : (status == "attention" ? 1 : 0),
      ),
    );
    await _refreshLocalInsight();
    return "Cattle updated: ${target.name} (${target.muzzleId}).";
  }

  Future<void> _sendTypedAssistantPrompt() async {
    if (_assistantComposerLocked) return;
    final prompt = _assistantInputController.text.trim();
    final hasAttachment = _pendingAttachmentBytes != null;
    if (prompt.isEmpty && !hasAttachment) return;
    _assistantInputController.clear();

    final attachmentBytes = _pendingAttachmentBytes;
    final attachmentName = _pendingAttachmentName;
    final attachmentMime = _pendingAttachmentMimeType;
    final attachmentText = _pendingAttachmentText;
    if (mounted) {
      setState(() {
        _pendingAttachmentBytes = null;
        _pendingAttachmentName = null;
        _pendingAttachmentMimeType = null;
        _pendingAttachmentText = null;
      });
    }

    final userPrompt =
        prompt.isEmpty ? "Please analyze this attachment." : prompt;
    final userLine = attachmentName == null
        ? userPrompt
        : "[Attachment: $attachmentName] $userPrompt";
    _addAssistantMessage(role: _AssistantRole.user, text: userLine);

    if (attachmentBytes == null && attachmentText == null) {
      final localWriteResult = await _tryHandleLocalWriteCommand(userPrompt);
      if (localWriteResult != null) {
        _addAssistantMessage(
          role: _AssistantRole.assistant,
          text: localWriteResult,
          source: "local-db",
        );
        return;
      }
    }

    if (!_geminiConfigured) {
      _addAssistantMessage(
        role: _AssistantRole.assistant,
        text:
            "API key missing. Start app with --dart-define=OPENAI_API_KEY=...",
        source: "system",
      );
      return;
    }

    if (attachmentBytes != null &&
        (attachmentMime ?? "").startsWith("image/")) {
      if (mounted) {
        setState(() {
          _assistantReplying = true;
        });
      }
      try {
        final dbContext = await _buildDbSnapshotContext();
        final cloudReply = await _askCloudVisionAssistant(
          prompt:
              "$userPrompt\nIf visible disease signs are unclear, answer as likely healthy/low-risk and mention uncertainty.",
          context: "$dbContext\n\n${_recentChatContext()}",
          imageBytes: attachmentBytes,
          imageName: attachmentName ?? "attachment.jpg",
        );
        if (cloudReply == null) {
          _addAssistantMessage(
            role: _AssistantRole.assistant,
            text:
                "Image analysis failed from cloud model. Check API key/quota and retry.",
            source: "error",
          );
        } else {
          _addAssistantMessage(
            role: _AssistantRole.assistant,
            text: cloudReply.text,
            source: cloudReply.source,
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _assistantReplying = false;
          });
        }
      }
      return;
    }

    if (attachmentBytes != null &&
        (attachmentText == null || attachmentText.isEmpty)) {
      _addAssistantMessage(
        role: _AssistantRole.assistant,
        text:
            "This attachment type is not supported for text analysis. Use image/txt/csv/json.",
        source: "system",
      );
      return;
    }

    if (attachmentText != null && attachmentText.isNotEmpty) {
      await _resolveAssistantPrompt(
        prompt: "$userPrompt\n\nAttachment Content:\n$attachmentText",
      );
      return;
    }

    await _resolveAssistantPrompt(prompt: userPrompt);
  }

  Future<void> _pickAttachment() async {
    if (_assistantComposerLocked) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>[
        "png",
        "jpg",
        "jpeg",
        "webp",
        "txt",
        "csv",
        "json",
        "log",
      ],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;

    final file = picked.files.first;
    Uint8List? bytes = file.bytes;
    if ((bytes == null || bytes.isEmpty) &&
        file.path != null &&
        file.path!.isNotEmpty) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) {
      if (!mounted) return;
      setState(() {
        _error = "Failed to read selected attachment.";
      });
      return;
    }

    final name = file.name.trim().isEmpty ? "attachment" : file.name.trim();
    final mimeType = _guessAttachmentMimeType(name);
    String? text;
    if (mimeType.startsWith("text/") || mimeType == "application/json") {
      text = utf8.decode(bytes, allowMalformed: true).trim();
      if (text.length > 12000) {
        text = text.substring(0, 12000);
      }
    }

    if (!mounted) return;
    setState(() {
      _pendingAttachmentBytes = bytes;
      _pendingAttachmentName = name;
      _pendingAttachmentMimeType = mimeType;
      _pendingAttachmentText = text;
      _error = null;
    });
  }

  Future<void> _sendAssistantImagePrompt() async {
    if (_assistantComposerLocked) return;

    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 92,
    );
    if (image == null || !mounted) return;

    final rawPrompt = _assistantInputController.text.trim();
    final prompt = rawPrompt.isEmpty
        ? "Analyze this cattle image and provide clear findings, likely issue, risk level, and next actions."
        : rawPrompt;
    _assistantInputController.clear();
    _addAssistantMessage(role: _AssistantRole.user, text: "[Image] $prompt");

    if (mounted) {
      setState(() {
        _assistantReplying = true;
      });
    }

    try {
      final bytes = await image.readAsBytes();
      final logs = await _db.getHealthLogs();
      final context = _buildAssistantContext(logs: logs);

      final cloudReply = _geminiConfigured
          ? await _askCloudVisionAssistant(
              prompt: prompt,
              context: context,
              imageBytes: bytes,
              imageName: image.name,
            )
          : null;

      if (cloudReply != null) {
        _addAssistantMessage(
          role: _AssistantRole.assistant,
          text: cloudReply.text,
          source: cloudReply.source,
        );
      } else {
        _addAssistantMessage(
          role: _AssistantRole.assistant,
          text:
              "Cloud vision response unavailable. Verify API key/quota and retry.",
          source: "error",
        );
      }
    } catch (e) {
      _addAssistantMessage(
        role: _AssistantRole.assistant,
        text: "Image prompt failed: $e",
        source: "error",
      );
    } finally {
      if (mounted) {
        setState(() {
          _assistantReplying = false;
        });
      }
    }
  }

  Future<void> _analyzeCurrentReportsInAssistant() async {
    if (_assistantComposerLocked) return;
    const prompt =
        "Analyze all current herd reports and provide a priority-wise action plan for today.";
    _addAssistantMessage(
      role: _AssistantRole.user,
      text: "Analyze current reports and tell me priority actions.",
    );
    await _resolveAssistantPrompt(prompt: prompt);
  }

  Future<void> _uploadReportForAssistantAnalysis() async {
    if (_assistantComposerLocked) return;
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>["json", "csv", "txt", "log"],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;

    final file = picked.files.first;
    String reportText = "";

    if (file.bytes != null) {
      reportText = utf8.decode(file.bytes!, allowMalformed: true);
    } else if (file.path != null && file.path!.isNotEmpty) {
      reportText = await File(file.path!).readAsString();
    }

    reportText = reportText.trim();
    if (reportText.isEmpty) {
      setState(() {
        _error = "Selected report file is empty.";
      });
      return;
    }

    if (reportText.length > 12000) {
      reportText = reportText.substring(0, 12000);
    }

    _addAssistantMessage(
      role: _AssistantRole.user,
      text: "Uploaded report `${file.name}`. Please analyze this report.",
    );

    await _resolveAssistantPrompt(
      prompt:
          "Analyze this uploaded report and provide: (1) risk summary, (2) suspicious signals, (3) action checklist.",
      reportText: reportText,
      reportName: file.name,
    );
  }

  Future<void> _toggleVoicePrompt() async {
    if (_assistantBusy) return;

    try {
      if (_voiceRecording) {
        final path = await _voiceRecorder.stop();
        if (!mounted) return;
        setState(() {
          _voiceRecording = false;
          _error = null;
        });
        if (path == null || path.isEmpty) {
          setState(() {
            _error = "Voice recording failed. Please retry.";
          });
          return;
        }
        await _transcribeAndSend(path);
        return;
      }

      final openAiKey = _openAiApiKey.trim();
      final openRouterKey = _openRouterApiKey.trim();
      if (openAiKey.isEmpty && openRouterKey.isEmpty) {
        setState(() {
          _error =
              "Voice input requires OPENAI_API_KEY or OPENROUTER_API_KEY. $_openAiLaunchHint";
        });
        return;
      }

      final hasPermission = await _voiceRecorder.hasPermission();
      if (!hasPermission) {
        setState(() {
          _error = "Microphone permission denied.";
        });
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final path =
          "${tempDir.path}${Platform.pathSeparator}assistant_voice_${DateTime.now().millisecondsSinceEpoch}.wav";

      await _voiceRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );

      if (!mounted) return;
      setState(() {
        _voiceRecording = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceRecording = false;
        _error = "Voice input failed: $e";
      });
    }
  }

  Future<void> _transcribeAndSend(String wavPath) async {
    final openAiKey = _openAiApiKey.trim();
    final openRouterKey = _openRouterApiKey.trim();
    if (openAiKey.isEmpty && openRouterKey.isEmpty) {
      setState(() {
        _error =
            "Voice transcription requires OPENAI_API_KEY or OPENROUTER_API_KEY. $_openAiLaunchHint";
      });
      return;
    }

    final audioFile = File(wavPath);
    if (!await audioFile.exists()) {
      if (!mounted) return;
      setState(() {
        _error = "Voice recording file was not created. Please retry.";
      });
      return;
    }

    final audioBytes = await audioFile.length();
    if (audioBytes < 2048) {
      if (!mounted) return;
      setState(() {
        _error = "Recorded audio is too short. Hold the mic and speak longer.";
      });
      return;
    }

    if (mounted) {
      setState(() {
        _voiceTranscribing = true;
      });
    }

    try {
      String? transcript;
      Object? openAiError;
      Object? openRouterError;

      if (openAiKey.isNotEmpty) {
        try {
          transcript =
              await _transcribeVoiceWithOpenAi(wavPath: wavPath, apiKey: openAiKey);
        } catch (e) {
          openAiError = e;
        }
      }

      if ((transcript == null || transcript.trim().isEmpty) &&
          openRouterKey.isNotEmpty) {
        try {
          transcript = await _transcribeVoiceWithOpenRouter(
            wavPath: wavPath,
            apiKey: openRouterKey,
          );
        } catch (e) {
          openRouterError = e;
        }
      }

      if (!mounted) return;
      if (transcript == null || transcript.trim().isEmpty) {
        setState(() {
          _error =
              _buildVoiceTranscriptionErrorMessage(
            openAiError: openAiError,
            openRouterError: openRouterError,
          );
        });
        return;
      }
      final prompt = transcript.trim();
      _addAssistantMessage(role: _AssistantRole.user, text: prompt);
      await _resolveAssistantPrompt(prompt: prompt);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = "Voice transcription failed: $e";
      });
    } finally {
      if (mounted) {
        setState(() {
          _voiceTranscribing = false;
        });
      }
    }
  }

  Future<String?> _transcribeVoiceWithOpenAi({
    required String wavPath,
    required String apiKey,
  }) async {
    final request = http.MultipartRequest(
      "POST",
      Uri.parse("https://api.openai.com/v1/audio/transcriptions"),
    );
    request.headers["Authorization"] = "Bearer $apiKey";
    request.fields["model"] = _openAiTranscriptionModel;
    request.fields["response_format"] = "json";
    request.files.add(
      await http.MultipartFile.fromPath(
        "file",
        wavPath,
        filename: path_util.basename(wavPath),
      ),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 35));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception(
        _extractOpenAiErrorMessage(
          body: body,
          statusCode: streamed.statusCode,
        ),
      );
    }

    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final text = decoded["text"]?.toString().trim();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    }

    throw Exception("OpenAI transcription returned an empty transcript.");
  }

  Future<String?> _transcribeVoiceWithOpenRouter({
    required String wavPath,
    required String apiKey,
  }) async {
    final audioBytes = await File(wavPath).readAsBytes();
    final base64Audio = base64Encode(audioBytes);

    final response = await http
        .post(
          Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
          headers: <String, String>{
            "Authorization": "Bearer $apiKey",
            "Content-Type": "application/json",
            "HTTP-Referer": "https://pranag.local",
            "X-Title": "PRANA-G AI Assistant",
          },
          body: jsonEncode(<String, dynamic>{
            "model": _openRouterTranscriptionModel,
            "messages": <Map<String, dynamic>>[
              <String, dynamic>{
                "role": "user",
                "content": <Map<String, dynamic>>[
                  <String, String>{
                    "type": "text",
                    "text":
                        "Transcribe this audio exactly. Return only the spoken words. No labels, no summary, no markdown.",
                  },
                  <String, dynamic>{
                    "type": "input_audio",
                    "input_audio": <String, String>{
                      "data": base64Audio,
                      "format": "wav",
                    },
                  },
                ],
              },
            ],
            "temperature": 0,
            "max_tokens": 500,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        _extractOpenRouterErrorMessage(
          body: response.body,
          statusCode: response.statusCode,
        ),
      );
    }

    final decoded = jsonDecode(response.body);
    final text = _extractChatText(decoded)?.trim();
    if (text != null && text.isNotEmpty) {
      return text;
    }

    throw Exception("OpenRouter STT returned an empty transcript.");
  }

  String _extractOpenAiErrorMessage({
    required String body,
    required int statusCode,
  }) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded["error"];
        if (error is Map<String, dynamic>) {
          final message = error["message"]?.toString().trim();
          if (message != null && message.isNotEmpty) {
            return "OpenAI STT error ($statusCode): $message";
          }
        }
      }
    } catch (_) {
      // Fall through to raw-body fallback.
    }

    final compactBody = body.trim().replaceAll(RegExp(r"\s+"), " ");
    if (compactBody.isEmpty) {
      return "OpenAI STT error ($statusCode): empty response body.";
    }

    final preview =
        compactBody.length > 180 ? "${compactBody.substring(0, 180)}..." : compactBody;
    return "OpenAI STT error ($statusCode): $preview";
  }

  String _extractOpenRouterErrorMessage({
    required String body,
    required int statusCode,
  }) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded["error"];
        if (error is Map<String, dynamic>) {
          final message = error["message"]?.toString().trim();
          if (message != null && message.isNotEmpty) {
            return "OpenRouter STT error ($statusCode): $message";
          }
        }
      }
    } catch (_) {
      // Fall through to raw-body fallback.
    }

    final compactBody = body.trim().replaceAll(RegExp(r"\s+"), " ");
    if (compactBody.isEmpty) {
      return "OpenRouter STT error ($statusCode): empty response body.";
    }

    final preview =
        compactBody.length > 180 ? "${compactBody.substring(0, 180)}..." : compactBody;
    return "OpenRouter STT error ($statusCode): $preview";
  }

  String _buildVoiceTranscriptionErrorMessage({
    Object? openAiError,
    Object? openRouterError,
  }) {
    final errors = <String>[
      if (openAiError != null) "OpenAI: $openAiError",
      if (openRouterError != null) "OpenRouter: $openRouterError",
    ];

    if (errors.isEmpty) {
      return "Unable to transcribe voice. Check internet/API access and try clearer audio.";
    }

    return "Voice transcription failed. ${errors.join(' | ')}";
  }

  Future<void> _resolveAssistantPrompt({
    required String prompt,
    String? reportText,
    String? reportName,
  }) async {
    if (_assistantReplying) return;
    if (!_geminiConfigured) {
      _addAssistantMessage(
        role: _AssistantRole.assistant,
        text:
            "API key missing. Start app with --dart-define=OPENAI_API_KEY=...",
        source: "system",
      );
      return;
    }

    if (mounted) {
      setState(() {
        _assistantReplying = true;
      });
    }

    try {
      final history = List<_AssistantMessage>.from(_assistantMessages);
      final dbContext = await _buildDbSnapshotContext();
      final response = await _askCloudAssistant(
        prompt: prompt,
        history: history,
        dbContext: dbContext,
      );
      if (response == null) {
        _addAssistantMessage(
          role: _AssistantRole.assistant,
          text:
              "Cloud response unavailable. Verify API key, model access, and internet connection.",
          source: "error",
        );
      } else {
        _addAssistantMessage(
          role: _AssistantRole.assistant,
          text: response.text,
          source: response.source,
        );
      }
    } catch (e) {
      _addAssistantMessage(
        role: _AssistantRole.assistant,
        text: "Assistant could not process this request. Error: $e",
        source: "error",
      );
    } finally {
      if (mounted) {
        setState(() {
          _assistantReplying = false;
        });
      }
    }
  }

  String _buildAssistantContext({
    required List<HealthLogRecord> logs,
    String? reportText,
    String? reportName,
  }) {
    final localLines = logs.take(8).map((log) {
      final target = _targets.firstWhereOrNull((c) => c.id == log.cowId);
      final name = target?.name ?? log.cowId;
      final score = (log.riskScore * 100).toStringAsFixed(1);
      return "- $name (${log.cowId}): ${log.riskLevel} $score%, status ${log.healthStatus}";
    }).join("\n");

    final selectedCow =
        _targets.firstWhereOrNull((c) => c.id == _selectedCowId);
    final reportSection = (reportText == null || reportText.trim().isEmpty)
        ? ""
        : "\n\nUploaded Report ${reportName == null ? "" : "($reportName)"}:\n${reportText.trim()}";

    return "Local Insight:\n$_assistantSummary\n\n"
        "Selected cow: ${selectedCow?.name ?? "none"} (${selectedCow?.id ?? "-"})\n"
        "Recent logs:\n${localLines.isEmpty ? "- none" : localLines}"
        "$reportSection";
  }

  Future<String> _buildDbSnapshotContext() async {
    final cows = await _db.getAllCows();
    final logs = await _db.getHealthLogs();

    final cowLines =
        cows.take(8).map((c) => "${c.name} (${c.cowId})").join(", ");
    final logLines = logs.take(8).map((log) {
      final target = _targets.firstWhereOrNull((c) => c.id == log.cowId);
      final name = target?.name ?? log.cowId;
      final score = (log.riskScore * 100).toStringAsFixed(1);
      return "$name -> ${log.riskLevel} $score%";
    }).join("; ");

    return "Total cows: ${cows.length}\n"
        "Cow list: ${cowLines.isEmpty ? "none" : cowLines}\n"
        "Recent health logs: ${logLines.isEmpty ? "none" : logLines}";
  }

  _AssistantReply _buildOfflineAssistantReply({
    required String prompt,
    required List<HealthLogRecord> logs,
  }) {
    final q = prompt.toLowerCase();
    if (logs.isEmpty) {
      return const _AssistantReply(
        text:
            "No health logs available yet. Upload an image or run a health check first, then I can analyze trend and risk.",
        source: "offline",
      );
    }

    final latestByCow = <String, HealthLogRecord>{};
    for (final log in logs) {
      latestByCow.putIfAbsent(log.cowId, () => log);
    }

    final ranked = latestByCow.values.toList()
      ..sort((a, b) => b.riskScore.compareTo(a.riskScore));
    final top = ranked.first;
    final topCow = _targets.firstWhereOrNull((c) => c.id == top.cowId);
    final topName = topCow?.name ?? top.cowId;

    if (q.contains("highest") || q.contains("top") || q.contains("risk")) {
      final lines = ranked.take(3).map((log) {
        final target = _targets.firstWhereOrNull((c) => c.id == log.cowId);
        final name = target?.name ?? log.cowId;
        return "$name: ${log.riskLevel} ${(log.riskScore * 100).toStringAsFixed(1)}%";
      }).join("\n");
      return _AssistantReply(
        text:
            "Highest risk currently: $topName (${top.riskLevel}, ${(top.riskScore * 100).toStringAsFixed(1)}%).\nTop priorities:\n$lines",
        source: "offline",
      );
    }

    if (q.contains("critical") || q.contains("alert")) {
      final flagged = ranked
          .where((log) => log.riskLevel == "RED" || log.riskLevel == "YELLOW")
          .take(5)
          .map((log) {
        final target = _targets.firstWhereOrNull((c) => c.id == log.cowId);
        final name = target?.name ?? log.cowId;
        return "$name -> ${log.riskLevel} ${(log.riskScore * 100).toStringAsFixed(1)}%";
      }).join("\n");
      return _AssistantReply(
        text: flagged.isEmpty
            ? "No active YELLOW/RED cases right now. Continue routine monitoring."
            : "Attention required:\n$flagged\nAction: prioritize RED first, then YELLOW for repeat scan.",
        source: "offline",
      );
    }

    final selected = _targets.firstWhereOrNull((c) => c.id == _selectedCowId);
    if (selected != null &&
        (q.contains(selected.name.toLowerCase()) ||
            q.contains(selected.id.toLowerCase()))) {
      final cowLogs =
          logs.where((log) => log.cowId == selected.id).take(3).toList();
      if (cowLogs.isEmpty) {
        return _AssistantReply(
          text:
              "${selected.name} has no report history in local DB. Upload an image to create a baseline.",
          source: "offline",
        );
      }
      final latest = cowLogs.first;
      return _AssistantReply(
        text:
            "${selected.name} latest status: ${latest.healthStatus} (${latest.riskLevel}, ${(latest.riskScore * 100).toStringAsFixed(1)}%).\nRecommendation: ${latest.recommendations}",
        source: "offline",
      );
    }

    return _AssistantReply(
      text:
          "$_assistantSummary\n\nImmediate recommendation: re-check top-risk cattle first ($topName), and upload new skin image if condition changed.",
      source: "offline",
    );
  }

  Future<_AssistantReply?> _askCloudAssistant({
    required String prompt,
    required List<_AssistantMessage> history,
    required String dbContext,
  }) async {
    final languageInstruction = _languageInstructionForPrompt(prompt);
    final system =
        "You are a helpful AI assistant. Respond naturally like a normal chat assistant. "
        "If user asks about cattle health, be cautious and state uncertainty when evidence is weak. "
        "$languageInstruction\n\n"
        "App database context:\n$dbContext";
    final historyMessages = history
        .where((m) =>
            m.role == _AssistantRole.user || m.role == _AssistantRole.assistant)
        .where((m) => m.source != "system")
        .toList();
    final recent = historyMessages.length <= 14
        ? historyMessages
        : historyMessages.sublist(historyMessages.length - 14);

    final openAiMessages = <Map<String, String>>[
      <String, String>{"role": "system", "content": system},
      ...recent.map((m) {
        final role = m.role == _AssistantRole.user ? "user" : "assistant";
        return <String, String>{"role": role, "content": m.text};
      }),
    ];

    if (openAiMessages.length == 1) {
      openAiMessages.add(<String, String>{"role": "user", "content": prompt});
    }

    try {
      final openAiKey = _openAiApiKey.trim();
      if (openAiKey.isNotEmpty) {
        final uri = Uri.parse("https://api.openai.com/v1/chat/completions");
        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openAiKey",
              },
              body: jsonEncode(<String, dynamic>{
                "model": _openAiModel,
                "messages": openAiMessages,
                "temperature": 0.2,
                "max_tokens": 500,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          final text = _extractChatText(decoded);
          if (text != null && text.isNotEmpty) {
            return _AssistantReply(text: text, source: "openai");
          }
        }
      }

      final googleKey = _geminiApiKey.trim();
      if (googleKey.isNotEmpty) {
        final transcript = recent
            .map((m) =>
                "${m.role == _AssistantRole.user ? "User" : "Assistant"}: ${m.text}")
            .join("\n\n");
        final uri = Uri.parse(
          "https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent?key=$googleKey",
        );
        final response = await http
            .post(
              uri,
              headers: const <String, String>{
                "Content-Type": "application/json",
              },
              body: jsonEncode(<String, dynamic>{
                "contents": <Map<String, dynamic>>[
                  <String, dynamic>{
                    "parts": <Map<String, String>>[
                      <String, String>{
                        "text":
                            "$system\n\nConversation:\n${transcript.isEmpty ? "User: $prompt" : transcript}\n\nRespond to the latest user message."
                      },
                    ],
                  },
                ],
                "generationConfig": <String, dynamic>{
                  "temperature": 0.2,
                  "maxOutputTokens": 500,
                },
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final candidates = decoded["candidates"];
            if (candidates is List<dynamic> && candidates.isNotEmpty) {
              final first = candidates.first;
              if (first is Map<String, dynamic>) {
                final content = first["content"];
                if (content is Map<String, dynamic>) {
                  final parts = content["parts"];
                  if (parts is List<dynamic> && parts.isNotEmpty) {
                    final p = parts.first;
                    if (p is Map<String, dynamic>) {
                      final text = p["text"]?.toString().trim();
                      if (text != null && text.isNotEmpty) {
                        return _AssistantReply(text: text, source: "gemini");
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      final openRouterKey = _openRouterApiKey.trim();
      if (openRouterKey.isNotEmpty) {
        final routerMessages = <Map<String, String>>[
          <String, String>{"role": "system", "content": system},
          ...recent.map((m) {
            final role = m.role == _AssistantRole.user ? "user" : "assistant";
            return <String, String>{"role": role, "content": m.text};
          }),
        ];
        if (routerMessages.length == 1) {
          routerMessages
              .add(<String, String>{"role": "user", "content": prompt});
        }
        final uri = Uri.parse("https://openrouter.ai/api/v1/chat/completions");
        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openRouterKey",
                "HTTP-Referer": "https://pranag.local",
                "X-Title": "PRANA-G AI Assistant",
              },
              body: jsonEncode(<String, dynamic>{
                "model": _openRouterModel,
                "messages": routerMessages,
                "temperature": 0.2,
                "max_tokens": 500,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          final text = _extractChatText(decoded);
          if (text != null && text.isNotEmpty) {
            return _AssistantReply(text: text, source: "openrouter");
          }
        }
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<_AssistantReply?> _askCloudVisionAssistant({
    required String prompt,
    required String context,
    required Uint8List imageBytes,
    required String imageName,
  }) async {
    final languageInstruction = _languageInstructionForPrompt(prompt);
    final system =
        "You are PRANA-G veterinary vision assistant. Analyze cattle image + prompt and provide practical findings, "
        "risk call (GREEN/YELLOW/RED), confidence, and next actions. "
        "Do not overcall risk: if clear disease signs are not visible, prefer GREEN or LOW concern with uncertainty note. "
        "Only mark YELLOW/RED when visible evidence supports it. "
        "$languageInstruction";
    final mimeType = _mimeTypeFor(imageName);
    final base64Image = base64Encode(imageBytes);
    final textInput = "Context:\n$context\n\nUser prompt:\n$prompt";

    try {
      final openAiKey = _openAiApiKey.trim();
      if (openAiKey.isNotEmpty) {
        final uri = Uri.parse("https://api.openai.com/v1/chat/completions");
        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openAiKey",
              },
              body: jsonEncode(<String, dynamic>{
                "model": _openAiModel,
                "messages": <Map<String, dynamic>>[
                  <String, dynamic>{
                    "role": "system",
                    "content": system,
                  },
                  <String, dynamic>{
                    "role": "user",
                    "content": <Map<String, dynamic>>[
                      <String, dynamic>{
                        "type": "text",
                        "text": textInput,
                      },
                      <String, dynamic>{
                        "type": "image_url",
                        "image_url": <String, String>{
                          "url": "data:$mimeType;base64,$base64Image",
                        },
                      },
                    ],
                  },
                ],
                "temperature": 0.2,
                "max_tokens": 500,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          final text = _extractChatText(decoded);
          if (text != null && text.isNotEmpty) {
            return _AssistantReply(text: text, source: "openai-vision");
          }
        }
      }

      final googleKey = _geminiApiKey.trim();
      if (googleKey.isNotEmpty) {
        final uri = Uri.parse(
          "https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent?key=$googleKey",
        );
        final response = await http
            .post(
              uri,
              headers: const <String, String>{
                "Content-Type": "application/json",
              },
              body: jsonEncode(<String, dynamic>{
                "contents": <Map<String, dynamic>>[
                  <String, dynamic>{
                    "parts": <Map<String, dynamic>>[
                      <String, String>{"text": "$system\n\n$textInput"},
                      <String, dynamic>{
                        "inlineData": <String, dynamic>{
                          "mimeType": mimeType,
                          "data": base64Image,
                        },
                      },
                    ],
                  },
                ],
                "generationConfig": <String, dynamic>{
                  "temperature": 0.2,
                  "maxOutputTokens": 500,
                },
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final candidates = decoded["candidates"];
            if (candidates is List<dynamic> && candidates.isNotEmpty) {
              final first = candidates.first;
              if (first is Map<String, dynamic>) {
                final content = first["content"];
                if (content is Map<String, dynamic>) {
                  final parts = content["parts"];
                  if (parts is List<dynamic> && parts.isNotEmpty) {
                    final p = parts.first;
                    if (p is Map<String, dynamic>) {
                      final text = p["text"]?.toString().trim();
                      if (text != null && text.isNotEmpty) {
                        return _AssistantReply(
                            text: text, source: "gemini-vision");
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      final openRouterKey = _openRouterApiKey.trim();
      if (openRouterKey.isNotEmpty) {
        final uri = Uri.parse("https://openrouter.ai/api/v1/chat/completions");
        final response = await http
            .post(
              uri,
              headers: <String, String>{
                "Content-Type": "application/json",
                "Authorization": "Bearer $openRouterKey",
                "HTTP-Referer": "https://pranag.local",
                "X-Title": "PRANA-G AI Assistant",
              },
              body: jsonEncode(<String, dynamic>{
                "model": _openRouterModel,
                "messages": <Map<String, dynamic>>[
                  <String, dynamic>{
                    "role": "system",
                    "content": system,
                  },
                  <String, dynamic>{
                    "role": "user",
                    "content": <Map<String, dynamic>>[
                      <String, dynamic>{
                        "type": "text",
                        "text": textInput,
                      },
                      <String, dynamic>{
                        "type": "image_url",
                        "image_url": <String, String>{
                          "url": "data:$mimeType;base64,$base64Image",
                        },
                      },
                    ],
                  },
                ],
                "temperature": 0.2,
                "max_tokens": 500,
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final decoded = jsonDecode(response.body);
          final text = _extractChatText(decoded);
          if (text != null && text.isNotEmpty) {
            return _AssistantReply(text: text, source: "openrouter-vision");
          }
        }
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String _recentChatContext() {
    final relevant = _assistantMessages
        .where((m) =>
            m.role == _AssistantRole.user || m.role == _AssistantRole.assistant)
        .where((m) => m.source != "system")
        .toList();
    final recent =
        relevant.length <= 8 ? relevant : relevant.sublist(relevant.length - 8);
    return recent
        .map((m) =>
            "${m.role == _AssistantRole.user ? "User" : "Assistant"}: ${m.text}")
        .join("\n\n");
  }

  String? _extractChatText(Object? payload) {
    if (payload is! Map<String, dynamic>) return null;

    final choices = payload["choices"];
    if (choices is! List<dynamic> || choices.isEmpty) return null;

    final first = choices.first;
    if (first is! Map<String, dynamic>) return null;

    final message = first["message"];
    if (message is! Map<String, dynamic>) return null;

    final rawContent = message["content"];
    if (rawContent is String) {
      return rawContent.trim();
    }

    if (rawContent is List<dynamic>) {
      for (final part in rawContent) {
        if (part is Map<String, dynamic> && part["text"] != null) {
          final text = part["text"].toString().trim();
          if (text.isNotEmpty) {
            return text;
          }
        }
      }
    }
    return null;
  }

  Future<void> _openRecords() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const HealthRecordsScreen(),
      ),
    );
  }

  Future<void> _openHealthWorkflow() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HealthCheckScreen(appState: widget.appState),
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
          tr("AI Assistant"),
          style: TextStyle(color: appBarText),
        ),
        backgroundColor: appBarBg,
        actions: [
          IconButton(
            onPressed: () async {
              await _db.clearAssistantMessages();
              if (!mounted) return;
              setState(() {
                _assistantMessages.clear();
                _assistantMessages.add(
                  _AssistantMessage(
                    role: _AssistantRole.assistant,
                    text: tr("Chat cleared. Ask anything or attach image/report."),
                    source: "system",
                    timestamp: DateTime.now(),
                  ),
                );
              });
              _persistAssistantMessage(_assistantMessages.first);
            },
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: tr("Clear chat"),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ),
                  Expanded(child: _buildAssistantConsoleCard()),
                ],
              ),
            ),
    );
  }

  Widget _buildModeCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Assistant Mode"),
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _useGemini,
            onChanged: (value) {
              setState(() {
                _useGemini = value;
              });
            },
            title: Text(tr("Use AI for image risk decision")),
            subtitle: Text(
              _geminiConfigured
                  ? tr("AI will verify image and can override GREEN to YELLOW/RED.")
                  : "Add key: --dart-define=OPENAI_API_KEY=... or GEMINI_API_KEY / OPENROUTER_API_KEY",
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Local Data Insight"),
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            _assistantSummary,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssistantConsoleCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final shadowColor =
        isDark ? const Color(0x22000000) : const Color(0x12000000);
    final titleColor = isDark ? Colors.white : AppColors.text;
    final chatBg = isDark ? const Color(0xFF0F1725) : AppColors.background;
    final chatBorder = isDark ? const Color(0xFF2A3446) : AppColors.border;
    final emptyText =
        isDark ? const Color(0xFFB0BECF) : AppColors.textSecondary;
    final composerStatus = _voiceRecording
        ? "Listening... tap the mic again to stop and send."
        : (_voiceTranscribing
            ? "Converting speech to text..."
            : (_assistantReplying ? tr("Assistant is analyzing...") : null));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _geminiConfigured
                ? tr("Chat + Attachment")
                : "Add API key: --dart-define=OPENAI_API_KEY=...",
            style: TextStyle(
              fontSize: 14,
              color: _geminiConfigured ? titleColor : AppColors.warning,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: chatBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: chatBorder),
              ),
              child: _assistantMessages.isEmpty
                  ? Center(
                      child: Text(
                        tr("No assistant messages yet."),
                        style: TextStyle(color: emptyText),
                      ),
                    )
                  : ListView.builder(
                      controller: _chatScrollController,
                      itemCount: _assistantMessages.length,
                      itemBuilder: (context, index) =>
                          _buildAssistantMessageBubble(
                              _assistantMessages[index]),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          if (_pendingAttachmentName != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _pendingAttachmentName!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _pendingAttachmentBytes = null;
                        _pendingAttachmentName = null;
                        _pendingAttachmentMimeType = null;
                        _pendingAttachmentText = null;
                      });
                    },
                    child: const Icon(Icons.close,
                        size: 16, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                onPressed: _assistantComposerLocked ? null : _pickAttachment,
                icon: const Icon(Icons.attach_file),
                tooltip: tr("Upload attachment"),
              ),
              Expanded(
                child: TextField(
                  controller: _assistantInputController,
                  minLines: 1,
                  maxLines: 5,
                  readOnly: _assistantComposerLocked,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendTypedAssistantPrompt(),
                  decoration: InputDecoration(
                    hintText: _voiceRecording
                        ? "Listening..."
                        : (_voiceTranscribing
                            ? "Transcribing speech..."
                            : tr("Message")),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: _assistantBusy ? null : _toggleVoicePrompt,
                style: IconButton.styleFrom(
                  backgroundColor:
                      _voiceRecording ? AppColors.danger : AppColors.infoLight,
                  foregroundColor:
                      _voiceRecording ? AppColors.white : AppColors.text,
                ),
                icon: Icon(
                  _voiceRecording ? Icons.stop_rounded : Icons.mic_none_rounded,
                ),
                tooltip:
                    _voiceRecording ? "Stop voice input" : "Start voice input",
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed:
                    _assistantComposerLocked ? null : _sendTypedAssistantPrompt,
                icon: const Icon(Icons.arrow_upward),
                tooltip: tr("Send"),
              ),
            ],
          ),
          if (composerStatus != null) ...[
            const SizedBox(height: 8),
            Text(
              composerStatus,
              style: TextStyle(
                fontSize: 12,
                color: _voiceRecording
                    ? AppColors.danger
                    : (isDark
                        ? const Color(0xFFB0BECF)
                        : AppColors.textSecondary),
                fontWeight:
                    _voiceRecording ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssistantMessageBubble(_AssistantMessage message) {
    final isUser = message.role == _AssistantRole.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bubbleColor = isUser
        ? AppColors.primary
        : (isDark ? const Color(0xFF233244) : const Color(0xFFEEF2F7));
    final textColor =
        isUser ? AppColors.white : (isDark ? Colors.white : AppColors.text);
    final sourceColor =
        isDark ? const Color(0xFF93A4BA) : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                SelectableText(
                  message.text,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
                if (!isUser &&
                    message.source != null &&
                    message.source!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    "${tr("Source")}: ${message.source}",
                    style: TextStyle(
                      color: sourceColor,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageActionCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("Assistant Image Analysis"),
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedCowId,
              decoration: InputDecoration(
                labelText: tr("Target Cattle"),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            items: _targets
                .map(
                  (target) => DropdownMenuItem<String>(
                    value: target.id,
                    child: Text("${target.name} (${target.id})"),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                _selectedCowId = value;
              });
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _analyzingImage ? null : _runAssistantImageAnalysis,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _analyzingImage
                    ? "Analyzing & Updating..."
                    : "Pick Gallery Photo and Update Health Report",
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GeminiImageAssessment {
  const _GeminiImageAssessment({
    required this.riskLevel,
    required this.riskScore,
    required this.lumpySuspected,
    required this.likelyCondition,
    required this.explanation,
    required this.recommendations,
    required this.confidence,
  });

  final String riskLevel;
  final double riskScore;
  final bool lumpySuspected;
  final String likelyCondition;
  final String explanation;
  final String recommendations;
  final double confidence;
}

enum _AssistantRole { user, assistant }

class _AssistantMessage {
  const _AssistantMessage({
    required this.role,
    required this.text,
    required this.source,
    required this.timestamp,
  });

  final _AssistantRole role;
  final String text;
  final String? source;
  final DateTime timestamp;
}

class _AssistantReply {
  const _AssistantReply({
    required this.text,
    required this.source,
  });

  final String text;
  final String source;
}

class _CowTarget {
  const _CowTarget({
    required this.id,
    required this.name,
    required this.breed,
    required this.age,
    required this.location,
  });

  final String id;
  final String name;
  final String breed;
  final int age;
  final String location;
}

extension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T item) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}
