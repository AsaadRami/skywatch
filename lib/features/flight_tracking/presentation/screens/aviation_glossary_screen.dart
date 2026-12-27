import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:skywatch/app/theme/app_colors.dart';
import 'package:skywatch/app/theme/app_spacing.dart';
import 'package:skywatch/app/theme/app_text_styles.dart';
import 'package:skywatch/core/widgets/app_background.dart';
import '../../domain/entities/glossary_term.dart';

/// Screen 11 — Aviation Glossary: static, searchable terminology help.
class AviationGlossaryScreen extends StatefulWidget {
  const AviationGlossaryScreen({super.key});

  @override
  State<AviationGlossaryScreen> createState() => _AviationGlossaryScreenState();
}

class _AviationGlossaryScreenState extends State<AviationGlossaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final terms = filterGlossary(kGlossaryTerms, _query);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aviation Glossary'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  AppSpacing.md,
                  AppSpacing.pagePadding,
                  AppSpacing.sm,
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search terms, abbreviations…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              Expanded(
                child: terms.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: AppColors.secondaryText,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'No terms match “$_query”.',
                                style: AppTextStyles.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.pagePadding),
                        itemCount: terms.length,
                        itemBuilder: (context, index) {
                          final term = terms[index];
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: _GlossaryTile(term: term),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlossaryTile extends StatelessWidget {
  const _GlossaryTile({required this.term});

  final GlossaryTerm term;

  @override
  Widget build(BuildContext context) {
    final title = term.abbreviation == null
        ? term.term
        : '${term.term} (${term.abbreviation})';
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.surfaceGradient,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(title, style: AppTextStyles.titleMedium),
        subtitle: term.arabicTerm == null
            ? null
            : Text(term.arabicTerm!, style: AppTextStyles.bodySmall),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(term.definition, style: AppTextStyles.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }
}

/// Static glossary content. Definitions describe what OpenSky shows in this
/// app wherever applicable.
const List<GlossaryTerm> kGlossaryTerms = <GlossaryTerm>[
  GlossaryTerm(
    term: 'ICAO24',
    definition:
        'The unique 24-bit hexadecimal address assigned to an aircraft transponder (shown in this app as e.g. ABC123). It identifies the airframe, not the flight.',
    arabicTerm: 'المعرف الدولي للطائرة',
  ),
  GlossaryTerm(
    term: 'Callsign',
    definition:
        'The flight identifier broadcast by the aircraft (airline designator + flight number, e.g. EGY101). It may be empty; the app then falls back to the ICAO24.',
    arabicTerm: 'نداء الرحلة',
  ),
  GlossaryTerm(
    term: 'Squawk',
    abbreviation: 'SSR',
    definition:
        'The four-digit code set on the transponder. 1200 is the standard VFR code in many regions; 7500/7600/7700 indicate emergencies.',
    arabicTerm: 'كود الاستجابة',
  ),
  GlossaryTerm(
    term: 'Transponder',
    definition:
        'Aircraft equipment that replies to radar/ADS-B interrogations with its identity, position and altitude.',
    arabicTerm: 'جهاز الإرسال والاستجابة',
  ),
  GlossaryTerm(
    term: 'ADS-B',
    definition:
        'Automatic Dependent Surveillance–Broadcast: the aircraft broadcasts its GNSS position, velocity and identification. OpenSky aggregates these broadcasts from ground receivers.',
    arabicTerm: 'البث الآلي للمراقبة',
  ),
  GlossaryTerm(
    term: 'Barometric altitude',
    definition:
        'Altitude derived from air pressure, shown in metres (and feet) in this app. It differs from geometric (GPS) altitude.',
    arabicTerm: 'الارتفاع بالضغط الجوي',
  ),
  GlossaryTerm(
    term: 'Flight level',
    abbreviation: 'FL',
    definition:
        'Altitude in hundreds of feet at standard pressure (FL350 = 35,000 ft), used above transition altitude.',
    arabicTerm: 'مستوى الطيران',
  ),
  GlossaryTerm(
    term: 'True track',
    definition:
        'The aircraft heading over the ground in degrees (0° = north), used to rotate the map marker. Wind can make it differ from the nose heading.',
    arabicTerm: 'الاتجاه الحقيقي',
  ),
  GlossaryTerm(
    term: 'On-ground',
    definition:
        'Status reported when the aircraft is on the ground (taxiing, taking off/landing roll, parked). This app dims on-ground markers.',
    arabicTerm: 'على الأرض',
  ),
  GlossaryTerm(
    term: 'Vertical rate',
    definition:
        'Climb or descent rate in metres per second (positive = climbing). May be null for some aircraft.',
    arabicTerm: 'معدل الصعود والهبوط',
  ),
  GlossaryTerm(
    term: 'Origin country',
    definition:
        'The country where the aircraft is registered (state of registry), as reported by OpenSky — not necessarily the flight’s departure country.',
    arabicTerm: 'دولة التسجيل',
  ),
  GlossaryTerm(
    term: 'Knots',
    abbreviation: 'kt',
    definition:
        'Speed unit of 1 nautical mile per hour (1 kt ≈ 1.852 km/h). OpenSky velocities arrive in m/s; this app displays km/h.',
    arabicTerm: 'عقدة',
  ),
  GlossaryTerm(
    term: 'Mach',
    definition:
        'Speed relative to the speed of sound at current conditions. Airliners typically cruise around Mach 0.78–0.85.',
    arabicTerm: 'ماخ',
  ),
  GlossaryTerm(
    term: 'FIR',
    abbreviation: 'Flight Information Region',
    definition:
        'Airspace in which a flight information service is provided by a specific authority; countries may manage several FIRs.',
    arabicTerm: 'منطقة معلومات الطيران',
  ),
  GlossaryTerm(
    term: 'ATC',
    abbreviation: 'Air Traffic Control',
    definition:
        'Ground service that separates and sequences air traffic for safety and efficiency.',
    arabicTerm: 'مراقبة الحركة الجوية',
  ),
  GlossaryTerm(
    term: 'METAR',
    definition:
        'Routine coded aviation weather report (wind, visibility, clouds, temperature, pressure) issued at airports.',
    arabicTerm: 'تقارير الطقس',
  ),
];
