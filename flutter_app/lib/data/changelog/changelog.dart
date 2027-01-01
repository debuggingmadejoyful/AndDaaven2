class ChangelogRelease {
  const ChangelogRelease({
    required this.buildNumber,
    required this.version,
    required this.changes,
    this.note,
  });

  final int buildNumber;
  final String version;
  final List<String> changes;
  final String? note;
}

const List<ChangelogRelease> changelogReleases = [
  ChangelogRelease(
    buildNumber: 14,
    version: '1.0.7',
    changes: [
      'Replaced the side navigation drawer with a bottom navigation bar (Siddur, Zmanim, Compass, Settings) and added Other prayers directly on Home',
      'Updated the prayer reader top bar with a standard Back button and clearer [Sections] [More] icon order',
      'Added a live current-section subtitle in the reader top bar, bolder section landmarks, and a fade-in fast-scroll thumb with a floating section label while scrolling',
    ],
    note: 'Thanks to Meir R. for the feedback.',
  ),
  ChangelogRelease(
    buildNumber: 12,
    version: '1.0.6',
    changes: [
      'Hide or show sections you do not say, from Settings (Hide / show sections) or Edit mode in the Sections list',
      'Optional collapsed heading style for hidden sections so you can tap a heading to expand it for the current session',
      'Grouped Sections drawer with expandable submenus so jumping through Shacharit, Mincha, and Maariv is much shorter',
    ],
    note: 'Thanks to Justin B. for the feedback.',
  ),
  ChangelogRelease(
    buildNumber: 11,
    version: '1.0.5',
    changes: [
      'Keeps your place when leaving and returning to the app, reopening the same tefilla at your exact scroll position',
    ],
    note: 'Thanks to Rivkie M. for the feedback.',
  ),
  ChangelogRelease(
    buildNumber: 10,
    version: '1.0.4',
    changes: [
      'Torah reading sections in Shacharit (opening and returning the ark, blessings, and Hagbahah) now show automatically only on days with Torah reading',
    ],
    note: 'Thanks to Howard J. for spotting this.',
  ),
  ChangelogRelease(
    buildNumber: 8,
    version: '1.0.3',
    changes: [
      'Added a Kotel compass in the menu below Zmanim and a live direction indicator at the start of every Amidah',
      'Added the Tehillat Hashem verses after Shir HaMaalot in Birkat HaMazon',
      'Automatic Magdil and Migdol switching in Birkat HaMazon, including Saturday night for Melaveh Malkah',
      'Added the State of Israel and IDF soldiers HaRachaman paragraphs in Birkat HaMazon (can be hidden in Overrides)',
    ],
    note: 'Thanks to Dovi B. for the feedback behind these updates.',
  ),
  ChangelogRelease(
    buildNumber: 7,
    version: '1.0.2',
    changes: [
      'Shorter, cleaner instructions with tap-to-expand full notes when you want the extra detail',
      'Background commentary tucked behind the long-press peek bar so the page stays uncluttered',
      'Clearer subheadings inside prayers and consistent Hebrew terms in English instructions',
    ],
  ),
  ChangelogRelease(
    buildNumber: 4,
    version: '1.0.1',
    changes: [
      'Redesigned Settings into compact grouped cards with a dedicated overrides page',
      'Shorter, cleaner first-run setup dialog',
      'Natural wording tailored to your nusach (davening for Ashkenaz and Sefard, tefilla for Edot HaMizrach)',
      "Added What's new changelog popup on updates and in Settings",
    ],
  ),
  ChangelogRelease(
    buildNumber: 3,
    version: '1.0.0',
    changes: [
      'Weekday Shacharit, Mincha, Maariv, Birkat HaMazon, Berachot, Kiddush Levana, Chanukah, and Megillat Esther across Ashkenaz, Sefard, and Edot HaMizrach',
      'Smart daily insertions, optional English instructions, and offline translations',
      'Customizable home screen zmanim quick view and 14 halachic times for 51 cities or device location',
    ],
  ),
];

int get currentChangelogVersion => changelogReleases.first.buildNumber;

String get currentChangelogLabel => changelogReleases.first.version;

List<ChangelogRelease> unseenChangelogReleases(int lastSeenBuild) {
  if (lastSeenBuild >= currentChangelogVersion) return const [];
  if (lastSeenBuild <= 0) return [changelogReleases.first];
  return [
    for (final release in changelogReleases)
      if (release.buildNumber > lastSeenBuild) release,
  ];
}
