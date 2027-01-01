import { useEffect, useMemo, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import { searchCountries, type CountryOption } from './data';

interface Props {
  options: readonly CountryOption[];
  selected: string | null;
  onSelect: (iso2: string) => void;
  onClose: () => void;
}

/** Mounted only while open, so the search box starts empty every time. */
export function CountryDialog({ options, selected, onSelect, onClose }: Props) {
  const { t } = useI18n();
  const [query, setQuery] = useState('');
  const list = useMemo(() => searchCountries(query, options), [query, options]);

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [onClose]);

  return (
    <div className="gw-modal-backdrop" onClick={onClose}>
      <div
        className="gw-modal"
        role="dialog"
        aria-modal="true"
        aria-label={t('form.country.label')}
        onClick={(event) => event.stopPropagation()}
      >
        <div className="gw-modal-head">
          <h2>{t('form.country.label')}</h2>
          <button type="button" className="gw-icon-btn" onClick={onClose} aria-label={t('form.country.close')}>
            ×
          </button>
        </div>
        <label className="gw-visually-hidden" htmlFor="gw-country-search">
          {t('form.country.search')}
        </label>
        <input
          id="gw-country-search"
          className="gw-input"
          type="search"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder={t('form.country.search')}
          autoComplete="off"
          autoFocus
        />
        <ul className="gw-language-list">
          {list.map((country) => (
            <li key={country.iso2}>
              <button
                type="button"
                className={`gw-language-item gw-country-item${country.iso2 === selected ? ' is-active' : ''}`}
                onClick={() => {
                  onSelect(country.iso2);
                  onClose();
                }}
              >
                <span className="gw-country-flag" aria-hidden="true">
                  {country.flag}
                </span>
                <span className="gw-country-names">
                  <span className="gw-country-item-name">{country.name}</span>
                  {country.nativeName !== country.name ? (
                    <span className="gw-country-native" dir="auto">
                      {country.nativeName}
                    </span>
                  ) : null}
                </span>
                <span className="gw-country-dial" dir="ltr">
                  {country.dialCode}
                </span>
              </button>
            </li>
          ))}
          {list.length === 0 ? <li className="gw-empty">{t('form.country.noResult')}</li> : null}
        </ul>
      </div>
    </div>
  );
}
