import { useEffect, useRef, useState } from 'react';
import { Map as MlMap, Marker, NavigationControl, setWorkerUrl, type MapMouseEvent } from 'maplibre-gl';
import workerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?url';
import 'maplibre-gl/dist/maplibre-gl.css';
import { useI18n } from '../i18n/I18nProvider';
import { locate } from './geo';
import type { GeoPoint } from './validation';

// MapLibre 6 loads its worker from a sibling file. Vite emits that file through
// the ?url import, so the map works in the web build and inside Tauri.
setWorkerUrl(workerUrl);

const STYLE_URL = 'https://tiles.openfreemap.org/styles/liberty';
const WORLD_CENTER: [number, number] = [10, 25];

interface Props {
  label: string;
  value: GeoPoint | null;
  onChange: (point: GeoPoint) => void;
}

function formatPoint(template: string, point: GeoPoint): string {
  return template
    .replace('{lat}', point.lat.toFixed(5))
    .replace('{lon}', point.lon.toFixed(5));
}

export default function MapPicker({ label, value, onChange }: Props) {
  const { t } = useI18n();
  const containerRef = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<MlMap | null>(null);
  const markerRef = useRef<Marker | null>(null);
  const onChangeRef = useRef(onChange);
  const valueRef = useRef(value);
  const loadedRef = useRef(false);
  const [loaded, setLoaded] = useState(false);
  const [mapError, setMapError] = useState(false);
  const [locating, setLocating] = useState(false);
  const [gpsProblem, setGpsProblem] = useState<'denied' | 'error' | null>(null);

  useEffect(() => {
    onChangeRef.current = onChange;
    valueRef.current = value;
  }, [onChange, value]);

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
      const marker = new Marker({ draggable: true });
      marker.setLngLat([value.lon, value.lat]).addTo(map);
      marker.on('dragend', () => {
        const position = marker.getLngLat();
        onChangeRef.current({ lat: position.lat, lon: position.lng });
      });
      markerRef.current = marker;
    } else {
      markerRef.current.setLngLat([value.lon, value.lat]);
    }
  }, [value]);

  const handleLocate = async () => {
    setLocating(true);
    setGpsProblem(null);
    try {
      const result = await locate();
      if (result.ok) {
        const point: GeoPoint = { lat: result.lat, lon: result.lon };
        onChangeRef.current(point);
        mapRef.current?.flyTo({ center: [point.lon, point.lat], zoom: 15 });
      } else {
        setGpsProblem(result.reason === 'denied' ? 'denied' : 'error');
      }
    } finally {
      setLocating(false);
    }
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
