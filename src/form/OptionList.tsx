import { useId, useMemo, useState } from 'react';
import { normalizeSearch, type Option } from './data';

interface Props {
  label: string;
  options: readonly Option[];
  value: string | null;
  onChange: (id: string) => void;
  searchPlaceholder: string;
  noResultText: string;
  error?: string | undefined;
  emptyText?: string | undefined;
}

/** Inline searchable single-select list, used for category, job and sub-job. */
export function OptionList({ label, options, value, onChange, searchPlaceholder, noResultText, error, emptyText }: Props) {
  const [query, setQuery] = useState('');
  const baseId = useId();
  const labelId = `${baseId}-label`;
  const errorId = `${baseId}-error`;

  const filtered = useMemo(() => {
    const q = normalizeSearch(query);
    if (!q) return options;
    return options.filter((option) => normalizeSearch(option.label).includes(q));
  }, [options, query]);

  return (
    <div className="gw-field">
      <span className="gw-field-label" id={labelId}>
        {label}
      </span>
      {options.length > 0 ? (
        <>
          <input
            className="gw-input"
            type="search"
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            placeholder={searchPlaceholder}
            aria-label={searchPlaceholder}
            autoComplete="off"
          />
          {filtered.length > 0 ? (
            <div
              className="gw-option-list"
              role="group"
              aria-labelledby={labelId}
              aria-describedby={error ? errorId : undefined}
            >
              {filtered.map((option) => {
                const active = option.id === value;
                return (
                  <button
                    key={option.id}
                    type="button"
                    className={`gw-option${active ? ' is-active' : ''}`}
                    aria-pressed={active}
                    onClick={() => onChange(option.id)}
                  >
                    {option.icon ? (
                      <span className="gw-option-icon" aria-hidden="true">
                        {option.icon}
                      </span>
                    ) : null}
                    <span className="gw-option-label">{option.label}</span>
                    {active ? (
                      <span className="gw-option-check" aria-hidden="true">
                        ✓
                      </span>
                    ) : null}
                  </button>
                );
              })}
            </div>
          ) : (
            <p className="gw-empty">{noResultText}</p>
          )}
        </>
      ) : (
        <p className="gw-empty">{emptyText ?? noResultText}</p>
      )}
      {error ? (
        <p className="gw-error" id={errorId} role="alert">
          {error}
        </p>
      ) : null}
    </div>
  );
}
