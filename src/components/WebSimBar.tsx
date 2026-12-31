import { useI18n } from '../i18n/I18nProvider';
import { isTauri, SIM_PLATFORMS, type SimPlatform } from '../web/sim';
import type { MessageKey } from '../i18n/messages';

interface Props {
  platform: SimPlatform;
  onPlatformChange: (platform: SimPlatform) => void;
}

/** Shown only in the browser test build. A device build never shows this bar. */
export function WebSimBar({ platform, onPlatformChange }: Props) {
  const { t } = useI18n();
  if (isTauri()) return null;

  return (
    <div className="gw-simbar" role="region" aria-label={t('sim.simulated')}>
      <p className="gw-sim-banner">{t('sim.banner')}</p>
      <div className="gw-sim-row">
        <span className="gw-sim-label">{t('sim.platform')}</span>
        <div className="gw-sim-platforms" role="group" aria-label={t('sim.platform')}>
          {SIM_PLATFORMS.map((item) => (
            <button
              key={item}
              type="button"
              className={`gw-chip${item === platform ? ' is-active' : ''}`}
              onClick={() => onPlatformChange(item)}
              aria-pressed={item === platform}
            >
              {t(`platform.${item}` as MessageKey)}
            </button>
          ))}
        </div>
        <span className="gw-sim-badge">{t('sim.simulated')}</span>
      </div>
    </div>
  );
}
