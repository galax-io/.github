import type {
  ArchivedName,
  FlagshipId,
  GroupId,
  ProductName,
  ProductStatus,
  QuickstartId,
} from '../data/site';

/**
 * Every user-visible string on the site, one entry per locale.
 *
 * Text marked with *asterisks* is rendered as an emphasized span by
 * <Emphasis>; see that component for the tag each slot uses.
 *
 * Not in here, because it is identical in every language: repository names,
 * code snippets, the `lang` caption naming the file a snippet belongs to
 * (`scala · build.sbt`), version lines and URLs.
 */
export interface Strings {
  meta: { title: string; description: string };
  nav: { products: string; community: string; origin: string; priority: string };
  theme: { label: string; system: string; light: string; dark: string };
  language: string;
  cloud: { status: string; description: string; groupNote: string };
  hero: {
    eyebrow: string;
    headline: [string, string];
    lede: string;
    ctaExplore: string;
    ctaRepos: string;
    ctaDigest: string;
    ctaDigestLabel: string;
    facts: string;
    quickstartTitle: string;
    quickstartTabs: Record<QuickstartId, string>;
  };
  products: {
    tag: string;
    title: string;
    kicker: string;
    startHere: string;
    allFilter: string;
    filterLabel: string;
    about: string;
    highlights: string;
    readme: string;
    repository: string;
    copy: string;
    copied: string;
    archived: string;
    statuses: Record<ProductStatus, string>;
    flagships: Record<FlagshipId, string>;
    groups: Record<GroupId, { label: string; note: string }>;
    items: Record<ProductName, ProductCopy>;
    archivedNotes: Record<ArchivedName, string>;
  };
  community: {
    tag: string;
    title: string;
    kicker: string;
    cards: [Card, Card, Card, Card];
    tg: {
      eye: string;
      headline: string;
      body: string;
      members: string;
      active: string;
      languages: string;
    };
  };
  manifesto: { tag: string; title: string; p1: string; p2: string };
  priority: { tag: string; title: string; body: string; cta: string; copyEmailLabel: string };
  footer: {
    about: string;
    sections: string;
    repositories: string;
    community: string;
    allOnGitHub: string;
    telegram: string;
    digest: string;
    githubOrg: string;
    copyright: string;
    tagline: string;
  };
}

export interface ProductCopy {
  summary: string;
  detail: string;
  bullets: string[];
}

export interface Card {
  num: string;
  title: string;
  body: string;
}
