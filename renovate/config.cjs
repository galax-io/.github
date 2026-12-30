/**
 * What Renovate does in every repository it updates (BCKLG-1657): it offers new versions of what Galaxio itself releases
 * and nothing else. A repository says in its own renovate.json where its versions are written and which are held back.
 *
 * DEMO_COMMIT is the commit of galax-io/demo-repository whose canary is green (scripts/verified-demo.sh). With it a
 * repository may take the versions of the libraries from that commit through the datasources `custom.demo-<artifact>`.
 */
const demo = 'galax-io/demo-repository';
const commit = process.env.DEMO_COMMIT ?? '';
if (commit !== '' && !/^[0-9a-f]{40}$/.test(commit)) {
  throw new TypeError(`DEMO_COMMIT is not a commit: ${commit}`);
}

const internal = [
  'org.galaxio:**',
  'galaxioteam/**',
  'galax-io/**',
  'github.com/galax-io/**',
  'https://github.com/galax-io/**',
];

const verified = (file, pattern) => ({
  defaultRegistryUrlTemplate: `https://raw.githubusercontent.com/${demo}/${commit}/${file}`,
  format: 'plain',
  transformTemplates: [
    `{"releases": [$map(releases.version, function($l){ $match($l, /${pattern}/).{"version": groups[0]} })]}`,
  ],
});

const library = (artifact) =>
  verified(
    'project/Dependencies.scala',
    `^(?:(?!\\/\\/).)*"${artifact}" % "([0-9]+[.][0-9]+[.][0-9]+)"`,
  );

const verifiedSet = {
  customDatasources: {
    ...Object.fromEntries(
      [
        'gatling-picatinny',
        'gatling-kafka-plugin',
        'gatling-jdbc-plugin',
        'gatling-amqp-plugin',
      ].map((artifact) => [`demo-${artifact}`, library(artifact)]),
    ),
    'demo-docker-images': verified(
      'docker-compose.yml',
      '^ *image: galaxioteam[/]gatling-sbt-runtime:[0-9]+-([0-9]+[.][0-9]+[.][0-9]+)$',
    ),
  },
  prBodyNotes: [`Versions checked together: https://github.com/${demo}/commit/${commit}`],
};

module.exports = {
  platform: 'github',
  onboarding: false,
  requireConfig: 'required',
  allowedCommands: [
    '^bash \\.github/scripts/bump-changed-templates\\.sh (patch|minor)$',
    '^bash \\.github/scripts/update-readme-compat\\.sh$',
    '^bash (?:\\.github/)?scripts/update-pins\\.sh$',
  ],
  dependencyDashboard: { enabled: false },
  automerge: false,
  assignees: ['jigarkhwar'],
  reviewers: ['jigarkhwar'],
  vulnerabilityAlerts: { enabled: false },
  prHourlyLimit: 0,
  prConcurrentLimit: 0,
  separateMajorMinor: true,
  rebaseWhen: 'behind-base-branch',
  semanticCommits: 'enabled',
  semanticCommitScope: 'galaxio',
  packageRules: [
    { matchPackageNames: ['*'], enabled: false },
    { matchPackageNames: internal, enabled: true },
    {
      matchPackageNames: internal,
      matchUpdateTypes: ['minor', 'patch'],
      groupName: 'internal versions',
    },
    {
      description:
        'An image tag is <java>-<version>: another Java is another image, not an update.',
      matchDatasources: ['docker'],
      matchPackageNames: ['galaxioteam/**'],
      versioning: 'regex:^(?<compatibility>\\d+)-(?<major>\\d+)\\.(?<minor>\\d+)\\.(?<patch>\\d+)$',
    },
  ],
  ...(commit === '' ? {} : verifiedSet),
};
