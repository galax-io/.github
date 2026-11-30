import { en } from './en';
import { esAR } from './es-ar';
import { esES } from './es-es';
import type { Locale } from './locales';
import { ru } from './ru';
import type { Strings } from './types';

export type { Strings } from './types';

export const ui: Record<Locale, Strings> = {
  en,
  ru,
  'es-es': esES,
  'es-ar': esAR,
};
