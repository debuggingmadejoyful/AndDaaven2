class ChangelogRelease {
  const ChangelogRelease({
    required this.buildNumber,
    required this.version,
    required this.changes,
  });

  final int buildNumber;
  final String version;
  final List<String> changes;
}

const List<ChangelogRelease> changelogReleases = [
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
