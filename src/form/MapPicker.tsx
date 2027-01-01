import { useEffect, useRef, useState } from 'react';
import { Map as MlMap, Marker, NavigationControl, setWorkerUrl, type MapMouseEvent } from 'maplibre-gl';
import workerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?url';
import 'maplibre-gl/dist/maplibre-gl.css';
import { useI18n } from '../i18n/I18nProvider';
import { locate, openLocationSettings } from './geo';
import type { GeoPoint } from './validation';

// MapLibre 6 loads its worker from a sibling file. Vite emits that file through
// the ?url import, so the map works in the web build and inside Tauri.
setWorkerUrl(workerUrl);

const STYLE_URL = 'https://tiles.openfreemap.org/styles/liberty';
const WORLD_CENTER: [number, number] = [10, 25];

type PinVariant = 'home' | 'work';

interface Props {
  label: string;
  value: GeoPoint | null;
  onChange: (point: GeoPoint) => void;
  variant?: PinVariant;
}

function formatPoint(template: string, point: GeoPoint): string {
  return template
    .replace('{lat}', point.lat.toFixed(5))
    .replace('{lon}', point.lon.toFixed(5));
}

const PIN_COLORS: Record<PinVariant, { top: string; bottom: string }> = {
  home: { top: '#3b82f6', bottom: '#00309b' },
  work: { top: '#1fbf8f', bottom: '#0a6b52' },
};

function pinIconSvg(variant: PinVariant): string {
  if (variant === 'work') {
    return (
      '<path d="M15.2 12.4v-1.1c0-1 .8-1.8 1.8-1.8h4c1 0 1.8.8 1.8 1.8v1.1" fill="none" stroke="#0a6b52" stroke-width="2" stroke-linecap="round"/>' +
      '<rect x="11.4" y="12.2" width="15.2" height="10.6" rx="2.2" fill="#0a6b52"/>' +
      '<rect x="11.4" y="16.3" width="15.2" height="1.5" fill="#ffffff" opacity="0.9"/>' +
      '<rect x="17.7" y="16" width="2.6" height="2.6" rx="0.8" fill="#ffffff"/>'
    );
  }
  return '<path d="M19 10.4 26.2 16.9H24.2V23.2H20.5V19H17.5V23.2H13.8V16.9H11.8Z" fill="#00309b"/>';
}

function createPinElement(variant: PinVariant, label: string): HTMLDivElement {
  const colors = PIN_COLORS[variant];
  const gradientId = `gw-pin-${variant}-gradient`;
  const element = document.createElement('div');
  element.className = `gw-pin gw-pin-${variant}`;
  element.title = label;
  element.innerHTML =
    `<svg xmlns="http://www.w3.org/2000/svg" width="38" height="48" viewBox="0 0 38 48" aria-hidden="true">` +
    `<defs><linearGradient id="${gradientId}" x1="0" y1="0" x2="0" y2="1">` +
    `<stop offset="0" stop-color="${colors.top}"/><stop offset="1" stop-color="${colors.bottom}"/>` +
    `</linearGradient></defs>` +
    `<ellipse cx="19" cy="45.2" rx="8.5" ry="2.6" fill="rgba(0,0,0,0.28)"/>` +
    `<path d="M19 2C10.7 2 4 8.6 4 17c0 10.6 13 26.2 13.5 26.8a1.9 1.9 0 0 0 3 0C21 43.2 34 27.6 34 17 34 8.6 27.3 2 19 2z" ` +
    `fill="url(#${gradientId})" stroke="#ffffff" stroke-width="2.5"/>` +
    `<circle cx="19" cy="17" r="9.6" fill="#ffffff"/>` +
    pinIconSvg(variant) +
    `</svg>`;
  return element;
}

export default function MapPicker({ label, value, onChange, variant = 'home' }: Props) {
  const { t } = useI18n();
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<MlMap | null>(null);
  const markerRef = useRef<Marker | null>(null);
  const variantRef = useRef(variant);
  const onChangeRef = useRef(onChange);
  const valueRef = useRef(value);
  const loadedRef = useRef(false);
  const locatingRef = useRef(false);
  const waitingForGpsRef = useRef(false);
  const retryTimerRef = useRef<number | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [mapError, setMapError] = useState(false);
  const [locating, setLocating] = useState(false);
  const [gpsProblem, setGpsProblem] = useState<'denied' | 'disabled' | 'error' | null>(null);

  const handleLocateRef = useRef<() => Promise<void>>(async () => {});

  useEffect(() => {
    variantRef.current = variant;
    onChangeRef.current = onChange;
    valueRef.current = value;
  }, [onChange, value, variant]);

  useEffect(() => {
    const container = containerRef.current;
    if (!container) return;
    let map: MlMap;
    try {
      const start = valueRef.current;
      map = new MlMap({
        container,
        style: STYLE_URL,
        center: start ? [start.lon, start.lat] : WORLD_CENTER,
        zoom: start ? 14 : 1.4,
        attributionControl: false,
      });
    } catch {
      window.setTimeout(() => setMapError(true), 0);
      return;
    }
    mapRef.current = map;
    map.addControl(new NavigationControl({ showCompass: false }), 'top-right');
    const timeout = window.setTimeout(() => {
      if (!loadedRef.current) setMapError(true);
    }, 12000);
    map.on('load', () => {
      loadedRef.current = true;
      setLoaded(true);
      setMapError(false);
    });
    map.on('error', () => {
      if (!loadedRef.current) setMapError(true);
    });
    map.on('click', (event: MapMouseEvent) => {
      onChangeRef.current({ lat: event.lngLat.lat, lon: event.lngLat.lng });
    });
    return () => {
      window.clearTimeout(timeout);
      map.remove();
      mapRef.current = null;
      markerRef.current = null;
    };
  }, []);

  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    if (!value) {
      markerRef.current?.remove();
      markerRef.current = null;
      return;
    }
    if (!markerRef.current) {
      const marker = new Marker({
        element: createPinElement(variantRef.current, label),
        anchor: 'bottom',
        draggable: true,
      });
      marker.setLngLat([value.lon, value.lat]).addTo(map);
      marker.on('dragend', () => {
        const position = marker.getLngLat();
        onChangeRef.current({ lat: position.lat, lon: position.lng });
      });
      markerRef.current = marker;
    } else {
      markerRef.current.setLngLat([value.lon, value.lat]);
    }
  }, [value, label]);

  // After the user comes back from the phone's location settings screen,
  // try to get the position again automatically.
  useEffect(() => {
    const onReturn = () => {
      if (!waitingForGpsRef.current) return;
      if (document.visibilityState === 'hidden') return;
      waitingForGpsRef.current = false;
      if (retryTimerRef.current !== null) window.clearTimeout(retryTimerRef.current);
      retryTimerRef.current = window.setTimeout(() => {
        void handleLocateRef.current();
      }, 500);
    };
    document.addEventListener('visibilitychange', onReturn);
    window.addEventListener('focus', onReturn);
    return () => {
      document.removeEventListener('visibilitychange', onReturn);
      window.removeEventListener('focus', onReturn);
      if (retryTimerRef.current !== null) window.clearTimeout(retryTimerRef.current);
    };
  }, []);

  const handleLocate = async () => {
    if (locatingRef.current) return;
    locatingRef.current = true;
    setLocating(true);
    setGpsProblem(null);
    try {
      const result = await locate();
      if (result.ok) {
        const point: GeoPoint = { lat: result.lat, lon: result.lon };
        onChangeRef.current(point);
        mapRef.current?.flyTo({ center: [point.lon, point.lat], zoom: 15 });
      } else {
        setGpsProblem(result.reason);
      }
    } finally {
      locatingRef.current = false;
      setLocating(false);
    }
  };

  useEffect(() => {
    handleLocateRef.current = handleLocate;
  });

  const handleOpenGpsSettings = async () => {
    const opened = await openLocationSettings();
    if (opened) waitingForGpsRef.current = true;
  };

  return (
    <div className="gw-field">
      <span className="gw-field-label">{label}</span>
      <p className="gw-hint">{t('form.page5.mapHint')}</p>
      <div className="gw-map-wrap">
        <div ref={containerRef} className="gw-map" role="region" aria-label={label} />
        {!loaded && !mapError ? <div className="gw-map-overlay">{t('form.page5.loadingMap')}</div> : null}
        {mapError ? (
          <div className="gw-map-overlay gw-map-error" role="alert">
            {t('form.page5.mapError')}
          </div>
        ) : null}
        <span className="gw-map-attribution">© OpenStreetMap</span>
      </div>
      {value ? (
        <p className="gw-hint" dir="ltr">
          {formatPoint(t('form.page5.selected'), value)}
        </p>
      ) : null}
      <div className="gw-map-actions">
        <button type="button" className="gw-btn" onClick={() => void handleLocate()} disabled={locating}>
          {locating ? t('form.page5.locating') : t('form.page5.useGps')}
        </button>
        {gpsProblem === 'disabled' ? (
          <>
            <p className="gw-error" role="alert">
              {t('form.page5.gpsDisabled')}
            </p>
            <button type="button" className="gw-btn gw-btn-primary" onClick={() => void handleOpenGpsSettings()}>
              {t('form.page5.turnOnGps')}
            </button>
          </>
        ) : null}
        {gpsProblem === 'denied' ? (
          <>
            <p className="gw-error" role="alert">
              {t('form.page5.gpsDenied')}
            </p>
            <button type="button" className="gw-btn" onClick={() => void handleLocate()} disabled={locating}>
              {t('form.page5.gpsRetry')}
            </button>
          </>
        ) : null}
        {gpsProblem === 'error' ? (
          <p className="gw-error" role="alert">
            {t('form.page5.gpsError')}
          </p>
        ) : null}
      </div>
    </div>
  );
}
