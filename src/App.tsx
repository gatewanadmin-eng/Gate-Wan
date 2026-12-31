import { lazy, Suspense, useEffect, useState } from 'react';
import logoUrl from '../assets/brand/gatewan_logo.jpg';
import { LanguageDialog } from './components/LanguageDialog';
import { WebSimBar } from './components/WebSimBar';
import { detectTier } from './device/runtime';
import type { GraphicsTier } from './device/capability';
import { useI18n } from './i18n/I18nProvider';
import type { MessageKey } from './i18n/messages';
import { THEME_OPTIONS } from './theme/options';
import { useTheme } from './theme/useTheme';
import { SIM_PLATFORMS, type SimPlatform } from './web/sim';

const RegistrationPage1 = lazy(() => import('./form/RegistrationPage1'));

function initialPlatform(): SimPlatform {
  const param = new URLSearchParams(window.location.search).get('platform');
  return SIM_PLATFORMS.find((item) => item === param) ?? 'android';
}

export default function App() {
  const { t, locale, dir } = useI18n();
  const theme = useTheme();
  const [tier, setTier] = useState<GraphicsTier>('medium');
  const [platform, setPlatform] = useState<SimPlatform>(initialPlatform);
  const [langOpen, setLangOpen] = useState(false);
  const [view, setView] = useState<'home' | 'form1'>('home');

  useEffect(() => {
    let cancelled = false;
    void detectTier().then((next) => {
      if (!cancelled) setTier(next);
    });
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    document.documentElement.dataset.tier = tier;
  }, [tier]);

  return (
    <div className="gw-app" dir={dir} data-platform={platform}>
      <WebSimBar platform={platform} onPlatformChange={setPlatform} />

      {view === 'form1' ? (
        <Suspense
          fallback={
            <main className="gw-main">
              <p className="gw-empty" role="status">
                {t('common.loading')}
              </p>
            </main>
          }
        >
          <RegistrationPage1 onBack={() => setView('home')} />
        </Suspense>
      ) : (
      <main className="gw-main">
        <section className="gw-card gw-brand-card">
          <img className="gw-logo" src={logoUrl} alt="Gate Wan" width={112} height={112} />
          <h1 className="gw-title" lang="en" dir="ltr">
            Gate Wan
          </h1>
          <p className="gw-tagline">{t('app.tagline')}</p>
        </section>

        <section className="gw-card gw-settings-card" aria-label={t('settings.title')}>
          <div className="gw-setting-row">
            <span className="gw-setting-label">{t('theme.label')}</span>
            <div className="gw-segmented" role="group" aria-label={t('theme.label')}>
              {THEME_OPTIONS.map((option) => (
                <button
                  key={option}
                  type="button"
                  className={`gw-chip${theme.preference === option ? ' is-active' : ''}`}
                  aria-pressed={theme.preference === option}
                  onClick={() => theme.setPreference(option)}
                >
                  {t(`theme.${option}` as MessageKey)}
                </button>
              ))}
            </div>
          </div>

          <div className="gw-setting-row">
            <span className="gw-setting-label">{t('language.label')}</span>
            <button type="button" className="gw-btn" onClick={() => setLangOpen(true)}>
              <span>
                {locale === 'fa' ? 'فارسی' : 'English'}
              </span>
              <span className="gw-btn-hint">{t('language.change')}</span>
            </button>
          </div>

          <div className="gw-setting-row">
            <span className="gw-setting-label">{t('graphics.label')}</span>
            <span className="gw-value">{t(`graphics.${tier}` as MessageKey)}</span>
          </div>
        </section>

        <section className="gw-card gw-start-card">
          <div>
            <h2 className="gw-section-title">{t('form.startTitle')}</h2>
            <p className="gw-hint">{t('form.startHint')}</p>
          </div>
          <button type="button" className="gw-btn gw-btn-primary" onClick={() => setView('form1')}>
            {t('form.startButton')}
          </button>
        </section>
      </main>
      )}

      {langOpen ? <LanguageDialog onClose={() => setLangOpen(false)} /> : null}
    </div>
  );
}
