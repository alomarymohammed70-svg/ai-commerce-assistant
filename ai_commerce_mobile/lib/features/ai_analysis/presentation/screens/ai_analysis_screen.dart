import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/luxury_design.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/decision_ui_helper.dart';
import '../../data/models/ai_analysis_model.dart';
import '../../data/models/financial_metrics_model.dart';
import '../providers/ai_analysis_notifier.dart';

class AiAnalysisScreen extends ConsumerStatefulWidget {
  final int canonicalProductId;
  final String productTitle;
  final double? defaultPurchasePrice;
  final double? defaultSellingPrice;
  final double? defaultShippingCost;

  const AiAnalysisScreen({
    super.key,
    required this.canonicalProductId,
    required this.productTitle,
    this.defaultPurchasePrice,
    this.defaultSellingPrice,
    this.defaultShippingCost,
  });

  @override
  ConsumerState<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends ConsumerState<AiAnalysisScreen> {
  // Luxury Midnight & Champagne Gold Palette
  static const Color _bgDeep = Color(0xFF070B14);
  static const Color _bgMid = Color(0xFF0D1424);
  static const Color _glassFill = Color(0xFF131C31);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldBright = Color(0xFFF3D06B);
  static const Color _emerald = Color(0xFF10B981);
  static const Color _amberWarm = Color(0xFFF59E0B);
  static const Color _rubySoft = Color(0xFFFB7185);
  static const Color _skySapphire = Color(0xFF38BDF8);
  static const Color _textSilver = Color(0xFFCBD5E1);
  static const Color _textMuted = Color(0xFF94A3B8);

  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _shippingCostController;
  late final TextEditingController _feesController;

  late String _selectedDriver;
  bool _showCustomInputs = false;

  @override
  void initState() {
    super.initState();
    _selectedDriver = EnvConfig.defaultAiDriver;
    _purchasePriceController = TextEditingController(
      text:
          widget.defaultPurchasePrice != null &&
              widget.defaultPurchasePrice! > 0
          ? widget.defaultPurchasePrice!.toStringAsFixed(2)
          : '',
    );
    _sellingPriceController = TextEditingController(
      text:
          widget.defaultSellingPrice != null && widget.defaultSellingPrice! > 0
          ? widget.defaultSellingPrice!.toStringAsFixed(2)
          : '',
    );
    _shippingCostController = TextEditingController(
      text: widget.defaultShippingCost != null
          ? widget.defaultShippingCost!.toStringAsFixed(2)
          : '15.00',
    );
    _feesController = TextEditingController(text: '10.00');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runAnalysis();
    });
  }

  @override
  void dispose() {
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _shippingCostController.dispose();
    _feesController.dispose();
    super.dispose();
  }

  void _runAnalysis() {
    final purchasePrice = double.tryParse(_purchasePriceController.text.trim());
    final sellingPrice = double.tryParse(_sellingPriceController.text.trim());
    final shippingCost = double.tryParse(_shippingCostController.text.trim());
    final fees = double.tryParse(_feesController.text.trim());

    final effectiveDriver = EnvConfig.isProduction && _selectedDriver == 'mock'
        ? 'openai'
        : _selectedDriver;

    ref
        .read(aiAnalysisNotifierProvider.notifier)
        .analyzeProduct(
          canonicalProductId: widget.canonicalProductId,
          purchasePrice: purchasePrice,
          sellingPrice: sellingPrice,
          shippingCost: shippingCost,
          estimatedFees: fees,
          driver: effectiveDriver,
        );
  }

  BoxDecoration _glassDecoration({
    Color? borderColor,
    double borderWidth = 1.0,
    double radius = 20,
    Gradient? gradient,
    Color? fillColor,
  }) {
    return BoxDecoration(
      color: gradient == null
          ? (fillColor ?? _glassFill.withValues(alpha: 0.78))
          : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.10),
        width: borderWidth,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final analysisState = ref.watch(aiAnalysisNotifierProvider);

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bgDeep,
        colorScheme: Theme.of(context).colorScheme.copyWith(
          brightness: Brightness.dark,
          primary: _gold,
          secondary: _emerald,
          surface: _glassFill,
          onSurface: Colors.white,
          onSurfaceVariant: _textSilver,
        ),
      ),
      child: Scaffold(
        backgroundColor: _bgDeep,
        appBar: AppBar(
          backgroundColor: _bgDeep,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            AppStrings.aiAnalysisTitle,
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _showCustomInputs ? Icons.tune_rounded : Icons.tune_outlined,
                color: _showCustomInputs ? _goldBright : _textSilver,
              ),
              tooltip: 'تعديل المعطيات المالية',
              onPressed: () {
                setState(() {
                  _showCustomInputs = !_showCustomInputs;
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _textSilver),
              tooltip: AppStrings.retry,
              onPressed: _runAnalysis,
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_bgDeep, _bgMid, _bgDeep],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProductHeader(),
                  const SizedBox(height: 16),

                  if (_showCustomInputs) ...[
                    _buildInputsCard(),
                    const SizedBox(height: 16),
                  ],

                  analysisState.when(
                    data: (analysis) {
                      if (analysis == null) {
                        return _buildInitialPrompt();
                      }
                      return _buildAnalysisContent(analysis);
                    },
                    loading: () => _buildLoadingState(),
                    error: (error, _) => _buildErrorState(error.toString()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductHeader() {
    return Container(
      decoration: _glassDecoration(
        borderColor: _gold.withValues(alpha: 0.35),
        radius: 20,
        gradient: LinearGradient(
          colors: [
            _glassFill.withValues(alpha: 0.92),
            const Color(0xFF17223B).withValues(alpha: 0.85),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _gold.withValues(alpha: 0.4)),
            ),
            child: const Icon(
              Icons.auto_awesome_outlined,
              color: _goldBright,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.productTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'معرف المنتج: #${widget.canonicalProductId}',
                  style: const TextStyle(fontSize: 12, color: _textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputsCard() {
    return Container(
      decoration: _glassDecoration(
        borderColor: _gold.withValues(alpha: 0.25),
        radius: 20,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.tune_outlined, size: 19, color: _goldBright),
              SizedBox(width: 8),
              Text(
                'المعطيات المالية المخصصة للتحليل',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildDarkTextField(
                  controller: _purchasePriceController,
                  label: 'سعر الشراء (\$)',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDarkTextField(
                  controller: _sellingPriceController,
                  label: 'سعر البيع (\$)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildDarkTextField(
                  controller: _shippingCostController,
                  label: 'تكلفة الشحن (\$)',
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDarkTextField(
                  controller: _feesController,
                  label: 'العمولات التقديرية (\$)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 16,
                color: _goldBright,
              ),
              const SizedBox(width: 6),
              Text(
                'ضبط الشحن السريع (\$${double.tryParse(_shippingCostController.text)?.toStringAsFixed(0) ?? '0'}):',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _textSilver,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _goldBright,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.14),
                    thumbColor: _goldBright,
                    overlayColor: _gold.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value:
                        (double.tryParse(_shippingCostController.text) ?? 15.0)
                            .clamp(0.0, 150.0),
                    min: 0.0,
                    max: 150.0,
                    divisions: 30,
                    label:
                        '\$${(double.tryParse(_shippingCostController.text) ?? 15.0).toStringAsFixed(0)}',
                    onChanged: (val) {
                      setState(() {
                        _shippingCostController.text = val.toStringAsFixed(2);
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'مزود الذكاء: ',
                style: TextStyle(fontSize: 13, color: _textSilver),
              ),
              const SizedBox(width: 8),
              if (!EnvConfig.isProduction) ...[
                ChoiceChip(
                  label: const Text('Mock Engine'),
                  selected: _selectedDriver == 'mock',
                  selectedColor: _gold.withValues(alpha: 0.25),
                  labelStyle: TextStyle(
                    color: _selectedDriver == 'mock'
                        ? _goldBright
                        : _textSilver,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedDriver = 'mock');
                  },
                ),
                const SizedBox(width: 8),
              ],
              ChoiceChip(
                label: const Text('OpenAI'),
                selected: _selectedDriver == 'openai',
                selectedColor: _gold.withValues(alpha: 0.25),
                labelStyle: TextStyle(
                  color: _selectedDriver == 'openai'
                      ? _goldBright
                      : _textSilver,
                  fontSize: 12,
                ),
                onSelected: (val) {
                  if (val) setState(() => _selectedDriver = 'openai');
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _runAnalysis,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _bgDeep,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.bolt_rounded),
              label: const Text(
                'إعادة التحليل بالمعطيات الجديدة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDarkTextField({
    required TextEditingController controller,
    required String label,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _textMuted, fontSize: 12),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _goldBright, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      decoration: _glassDecoration(borderColor: _gold.withValues(alpha: 0.25)),
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: const Column(
        children: [
          CircularProgressIndicator(color: _goldBright),
          SizedBox(height: 20),
          Text(
            'جاري تحليل معطيات السوق والجدوى التجارية...',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'يتم التحقق من الأسعار، حساب التكلفة الواصلة، وتقييم المخاطر والمنافسة.',
            style: TextStyle(fontSize: 13, color: _textSilver),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      decoration: _glassDecoration(
        borderColor: _rubySoft.withValues(alpha: 0.45),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, color: _rubySoft, size: 40),
          const SizedBox(height: 12),
          const Text(
            'تعذر إتمام التحليل الذكي',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: _rubySoft,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(fontSize: 13, color: _textSilver),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _runAnalysis,
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _bgDeep,
            ),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text(AppStrings.retry),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialPrompt() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: _runAnalysis,
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _bgDeep,
        ),
        icon: const Icon(Icons.auto_awesome_outlined),
        label: const Text('تشغيل التحليل التجاري الذكي'),
      ),
    );
  }

  Widget _buildAnalysisContent(AIAnalysisModel analysis) {
    final decision = analysis.decision;
    final detail = analysis.analysis;
    final metrics = analysis.deterministicMetrics;

    final Color accentColor = switch (decision.toUpperCase()) {
      'BUY' => _emerald,
      'WATCH' => _goldBright,
      'AVOID' => _rubySoft,
      _ => _textSilver,
    };

    final double confidenceValue = analysis.confidence != null
        ? analysis.confidence!.clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Luxury Glassmorphic Status Card (Replaces old pale yellow card)
        Container(
          decoration: _glassDecoration(
            borderColor: _gold.withValues(alpha: 0.45),
            borderWidth: 1.2,
            radius: 22,
            gradient: LinearGradient(
              colors: [
                const Color(0xFF141E33).withValues(alpha: 0.92),
                const Color(0xFF0E1525).withValues(alpha: 0.96),
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // High-contrast Status Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          DecisionUiHelper.getDecisionIcon(decision),
                          size: 16,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DecisionUiHelper.getDecisionLabel(decision),
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Circular / Pill Confidence Meter
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          value: analysis.confidence != null
                              ? confidenceValue
                              : 0.0,
                          strokeWidth: 3,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _goldBright,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'مستوى الثقة: ${analysis.confidence != null ? _formatConfidencePercent(analysis.confidence!) : 'غير متاح'}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _goldBright,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: analysis.confidence != null ? confidenceValue : 0.0,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 14),
              Text(
                detail.recommendation.summary.isNotEmpty
                    ? detail.recommendation.summary
                    : 'تم إعداد هذا التقييم بناءً على معطيات السوق الحالية والتحليل المالي الحتمي.',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _buildFinancialTruthBanner(metrics),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. KPI Cards (Investment Opportunity & Risk Level) with Donut Rings
        Row(
          children: [
            Expanded(
              child: _buildScoreCard(
                title: 'فرصة الاستثمار',
                score: analysis.opportunityScore,
                level: detail.opportunity.level,
                icon: Icons.trending_up_rounded,
                color: analysis.opportunityScore == null
                    ? _textMuted
                    : _goldBright,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildScoreCard(
                title: 'مستوى المخاطر',
                score: analysis.riskScore,
                level: detail.risk.level,
                icon: Icons.shield_outlined,
                color: analysis.riskScore == null
                    ? _textMuted
                    : (analysis.riskScore! > 50 ? _rubySoft : _emerald),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 3. Deterministic Financial Breakdown (Grid + Hero Profit Card)
        _buildFinancialSection(metrics),
        const SizedBox(height: 18),

        // 4. Key Reasons
        if (detail.reasons.isNotEmpty) ...[
          _buildListCard(
            title: 'أسباب التوصية الرئيسية',
            icon: Icons.check_circle_outline_rounded,
            iconColor: _emerald,
            items: detail.reasons,
          ),
          const SizedBox(height: 18),
        ],

        // 5. Warnings & Risks
        if (detail.warnings.isNotEmpty || detail.risk.factors.isNotEmpty) ...[
          _buildListCard(
            title: 'التحذيرات والمخاطر المحتملة',
            icon: Icons.warning_amber_rounded,
            iconColor: _amberWarm,
            items: {...detail.warnings, ...detail.risk.factors}.toList(),
          ),
          const SizedBox(height: 18),
        ],

        // 6. Action Plan Timeline
        if (detail.actionPlan.isNotEmpty) ...[
          _buildActionPlanCard(detail.actionPlan),
          const SizedBox(height: 18),
        ],

        // 7. Audit Footer
        _buildAuditFooter(analysis),
        const SizedBox(height: 24),
      ],
    );
  }

  String _formatConfidencePercent(double confidence) {
    final percent = (confidence * 10000).roundToDouble() / 100;
    if (percent == percent.truncateToDouble()) {
      return '${percent.toInt()}%';
    }
    return '${double.parse(percent.toStringAsFixed(2))}%';
  }

  String _formatScoreValue(double score) {
    final rounded = (score * 100).roundToDouble() / 100;
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return double.parse(rounded.toStringAsFixed(2)).toString();
  }

  Widget _buildScoreCard({
    required String title,
    required double? score,
    required String level,
    required IconData icon,
    required Color color,
  }) {
    final double ratio = score != null ? (score / 100).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: _glassDecoration(
        borderColor: color.withValues(alpha: 0.30),
        radius: 20,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _textSilver,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 46,
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: ratio,
                      strokeWidth: 4.5,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                    Icon(icon, size: 18, color: color),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (score != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            _formatScoreValue(score),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                          const Text(
                            '/100',
                            style: TextStyle(fontSize: 11, color: _textMuted),
                          ),
                        ],
                      )
                    else
                      const Text(
                        'غير متاح',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _textMuted,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        LuxuryDesign.localizeLevel(level),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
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

  String _formatFinancialPercent(double? value) {
    if (value == null || !value.isFinite) return 'غير متاح';
    final rounded = double.parse(value.toStringAsFixed(2));
    if (rounded == 0) return '0%';
    if (rounded == rounded.truncateToDouble()) {
      return '${rounded.toInt()}%';
    }
    return '${rounded.toStringAsFixed(2)}%';
  }

  Widget _buildFinancialTruthBanner(FinancialMetricsModel metrics) {
    if (metrics.profitStatus == 'DATA_UNAVAILABLE' ||
        metrics.profitStatus == 'INSUFFICIENT_DATA' ||
        metrics.sellingPrice == null ||
        metrics.estimatedProfit == null) {
      final label = metrics.profitStatus == 'DATA_UNAVAILABLE'
          ? 'بيانات التسعير غير متوفرة — تعذر حساب الربحية'
          : 'بيانات غير كافية — تعذر تأكيد الربحية';

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: _textSilver,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _textSilver,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return DecisionUiHelper.buildDataTruthBadge(
      metrics.profitStatus,
      isShippingVerified: metrics.hasVerifiedShippingSource,
    );
  }

  String _resolveRowTruthTag(double? value, String? backendTruth) {
    if (value == null) return 'غير متاح';
    if (backendTruth != null && backendTruth.isNotEmpty) {
      return backendTruth;
    }
    return 'غير محدد';
  }

  Widget _buildFinancialSection(FinancialMetricsModel metrics) {
    final Color profitHighlightColor = metrics.isProfitable == null
        ? _textSilver
        : (metrics.isProfitable! ? _goldBright : _rubySoft);
    final String profitabilityLabel = metrics.isProfitable == null
        ? 'غير متاح'
        : (metrics.isProfitable! ? 'مربح' : 'غير مربح');

    final gridItems = <_FinancialGridItem>[
      _FinancialGridItem(
        label: 'سعر الشراء المرجعي',
        value: CurrencyFormatter.formatUsd(metrics.purchasePrice),
        tag: _resolveRowTruthTag(metrics.purchasePrice, metrics.purchaseTruth),
      ),
      _FinancialGridItem(
        label: 'سعر البيع المقترح',
        value: CurrencyFormatter.formatUsd(metrics.sellingPrice),
        tag: _resolveRowTruthTag(metrics.sellingPrice, metrics.sellingTruth),
      ),
      _FinancialGridItem(
        label: 'تكلفة الشحن',
        value: CurrencyFormatter.formatUsd(metrics.shippingCost),
        tag: _resolveRowTruthTag(metrics.shippingCost, metrics.shippingTruth),
      ),
      if (metrics.customsFee != null && metrics.customsFee! > 0)
        _FinancialGridItem(
          label:
              'الرسوم الجمركية (${metrics.customsRate != null ? (metrics.customsRate! * 100).toStringAsFixed(0) : '5'}%)',
          value: CurrencyFormatter.formatUsd(metrics.customsFee),
          tag: _resolveRowTruthTag(
            metrics.customsFee,
            metrics.customsTruth ?? 'CALCULATED',
          ),
        ),
      if (metrics.vatAmount != null && metrics.vatAmount! > 0)
        _FinancialGridItem(
          label:
              'ضريبة القيمة المضافة (${metrics.vatRate != null ? (metrics.vatRate! * 100).toStringAsFixed(0) : '15'}%)',
          value: CurrencyFormatter.formatUsd(metrics.vatAmount),
          tag: _resolveRowTruthTag(
            metrics.vatAmount,
            metrics.vatTruth ?? 'CALCULATED',
          ),
        ),
      _FinancialGridItem(
        label: 'العمولات المتوقعة',
        value: CurrencyFormatter.formatUsd(metrics.estimatedFees),
        tag: _resolveRowTruthTag(metrics.estimatedFees, metrics.feesTruth),
      ),
      _FinancialGridItem(
        label: 'تكاليف إضافية',
        value: CurrencyFormatter.formatUsd(metrics.otherCosts),
        tag: _resolveRowTruthTag(metrics.otherCosts, metrics.otherCostsTruth),
      ),
      _FinancialGridItem(
        label: 'إجمالي التكاليف',
        value: CurrencyFormatter.formatUsd(metrics.totalCost),
        tag: _resolveRowTruthTag(metrics.totalCost, metrics.totalCostTruth),
        highlight: true,
      ),
    ];

    return Container(
      decoration: _glassDecoration(
        borderColor: Colors.white.withValues(alpha: 0.12),
        radius: 22,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calculate_outlined,
                color: _goldBright,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'التحليل المالي الحتمي',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _gold.withValues(alpha: 0.35)),
                ),
                child: const Text(
                  'حساب دقيق',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _goldBright,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'الأرقام التالية محسوبة بدقة مركزية عبر الخادم وتُعرض كحقائق مالية حتمية.',
            style: TextStyle(fontSize: 11, color: _textMuted),
          ),
          const SizedBox(height: 14),

          // 2-Column Clean Financial Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: gridItems.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.95,
            ),
            itemBuilder: (context, idx) =>
                _buildFinancialGridTile(gridItems[idx]),
          ),

          if (metrics.landedCost != null && metrics.landedCost! > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _skySapphire.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _skySapphire.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 17,
                        color: _skySapphire,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'التكلفة الواصلة',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    CurrencyFormatter.formatUsd(metrics.landedCost),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _skySapphire,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Hero Profit & Margin Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  profitHighlightColor.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.04),
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: profitHighlightColor.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'صافي الربح المتوقع',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _textSilver,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            CurrencyFormatter.formatUsd(
                              metrics.estimatedProfit,
                            ),
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: metrics.estimatedProfit == null
                                  ? _textMuted
                                  : profitHighlightColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'هامش الربح',
                          style: TextStyle(fontSize: 12, color: _textSilver),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatFinancialPercent(metrics.profitMarginPercent),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: metrics.profitMarginPercent == null
                                ? _textMuted
                                : _goldBright,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.12)),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      'العائد على الاستثمار: ${_formatFinancialPercent(metrics.roiPercent)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: metrics.roiPercent == null
                            ? _textMuted
                            : _textSilver,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: profitHighlightColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: profitHighlightColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'الربحية: $profitabilityLabel',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: profitHighlightColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialGridTile(_FinancialGridItem item) {
    Color tagColor = _textMuted;
    if (item.tag == 'CALCULATED') tagColor = _emerald;
    if (item.tag == 'ESTIMATED') tagColor = _amberWarm;
    if (item.tag == 'OBSERVED') tagColor = _skySapphire;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: item.highlight
            ? _gold.withValues(alpha: 0.09)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.highlight
              ? _gold.withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: const TextStyle(fontSize: 11, color: _textSilver),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: tagColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.tag,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                    color: tagColor,
                  ),
                ),
              ),
            ],
          ),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: item.value == 'غير متاح' ? _textMuted : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<String> items,
  }) {
    return Container(
      decoration: _glassDecoration(
        borderColor: iconColor.withValues(alpha: 0.25),
        radius: 20,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      icon,
                      size: 15,
                      color: iconColor.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: _textSilver,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionPlanCard(List<String> actions) {
    return Container(
      decoration: _glassDecoration(
        borderColor: _gold.withValues(alpha: 0.28),
        radius: 20,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.timeline_rounded, size: 20, color: _goldBright),
              SizedBox(width: 8),
              Text(
                'خطة العمل المقترحة',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...actions.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final isLast = entry.key == actions.length - 1;
            final action = entry.value;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.20),
                          shape: BoxShape.circle,
                          border: Border.all(color: _goldBright, width: 1.2),
                        ),
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            fontSize: 11,
                            color: _goldBright,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: _gold.withValues(alpha: 0.30),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 14, top: 2),
                      child: Text(
                        action,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: _textSilver,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _formatDurationMs(double durationMs) {
    final rounded = (durationMs * 100).roundToDouble() / 100;
    if (rounded == rounded.truncateToDouble()) {
      return '${rounded.toInt()} ms';
    }
    return '${double.parse(rounded.toStringAsFixed(2))} ms';
  }

  Widget _buildAuditFooter(AIAnalysisModel analysis) {
    final durationLabel = analysis.durationMs == null
        ? 'غير متاح'
        : _formatDurationMs(analysis.durationMs!);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        alignment: WrapAlignment.spaceAround,
        children: [
          Text(
            'المزود: ${analysis.provider}',
            style: const TextStyle(fontSize: 11, color: _textMuted),
          ),
          Text(
            'النموذج: ${analysis.model}',
            style: const TextStyle(fontSize: 11, color: _textMuted),
          ),
          Text(
            'الوقت: $durationLabel',
            style: const TextStyle(fontSize: 11, color: _textMuted),
          ),
          Text(
            'الرموز: ${analysis.tokensUsed}',
            style: const TextStyle(fontSize: 11, color: _textMuted),
          ),
        ],
      ),
    );
  }
}

class _FinancialGridItem {
  final String label;
  final String value;
  final String tag;
  final bool highlight;

  const _FinancialGridItem({
    required this.label,
    required this.value,
    required this.tag,
    this.highlight = false,
  });
}
