import { useEffect, useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import { searchLanguages, type LanguageInfo } from '../i18n/languages';

interface Props {
  onClose: () => void;
}

/** Mounted only while open, so the search box starts empty every time. */
export function LanguageDialog({ onClose }: Props) {
  const { locale, setLocale, t } = useI18n();
  const [query, setQuery] = useState('');
  const list = useMemo(() => searchLanguages(query), [query]);

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [onClose]);

  const choose = (item: LanguageInfo) => {
    setLocale(item.code);
    onClose();
  };

  return (
    <div className="gw-modal-backdrop" onClick={onClose}>
      <div
        className="gw-modal"
        role="dialog"
        aria-modal="true"
        aria-label={t('language.change')}
        onClick={(event) => event.stopPropagation()}
      >
        <div className="gw-modal-head">
          <h2>{t('language.change')}</h2>
          <button type="button" className="gw-icon-btn" onClick={onClose} aria-label={t('language.close')}>
            ×
          </button>
        </div>
        <label className="gw-visually-hidden" htmlFor="gw-language-search">
          {t('language.search')}
        </label>
        <input
          id="gw-language-search"
          className="gw-input"
          type="search"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder={t('language.search')}
          autoComplete="off"
          autoFocus
        />
        <ul className="gw-language-list">
          {list.map((item) => (
            <li key={item.code}>
              <button
                type="button"
                className={`gw-language-item${item.code === locale ? ' is-active' : ''}`}
                onClick={() => choose(item)}
                lang={item.code}
                dir={item.dir}
              >
                <span>{item.nativeName}</span>
                <span className="gw-language-code">{item.code.toUpperCase()}</span>
              </button>
            </li>
          ))}
          {list.length === 0 ? <li className="gw-empty">{t('language.noResult')}</li> : null}
        </ul>
      </div>
    </div>
  );
}
