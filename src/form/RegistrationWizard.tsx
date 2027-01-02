import { lazy, Suspense, useEffect, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { Page1Form, Page2Form, Page4Form, Page5Form, Page6Form, Page7Form, Page8Form, Page9Form } from './validation';
import {
  EMPTY_PAGE1,
  EMPTY_PAGE2,
  EMPTY_PAGE4,
  EMPTY_PAGE5,
  EMPTY_PAGE6,
  EMPTY_PAGE7,
  EMPTY_PAGE8,
  EMPTY_PAGE9,
  isEmployed,
} from './validation';
import { loadDraft, saveDraft, type RegistrationDraft } from './draft';

const RegistrationPage1 = lazy(() => import('./RegistrationPage1'));
const RegistrationPage2 = lazy(() => import('./RegistrationPage2'));
const RegistrationPage3 = lazy(() => import('./RegistrationPage3'));
const RegistrationPage4 = lazy(() => import('./RegistrationPage4'));
const RegistrationPage5 = lazy(() => import('./RegistrationPage5'));
const RegistrationPage6 = lazy(() => import('./RegistrationPage6'));
const RegistrationPage7 = lazy(() => import('./RegistrationPage7'));
const RegistrationPage8 = lazy(() => import('./RegistrationPage8'));
const RegistrationPage9 = lazy(() => import('./RegistrationPage9'));

interface Props {
  onBack: () => void;
}

type Page = 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9;

export default function RegistrationWizard({ onBack }: Props) {
  const { t } = useI18n();
  const [page, setPage] = useState<Page>(1);
  const [draft, setDraft] = useState<RegistrationDraft>({
    page1: EMPTY_PAGE1,
    page2: EMPTY_PAGE2,
    page4: EMPTY_PAGE4,
    page5: EMPTY_PAGE5,
    page6: EMPTY_PAGE6,
    page7: EMPTY_PAGE7,
    page8: EMPTY_PAGE8,
    page9: EMPTY_PAGE9,
  });
  const [page7Notice, setPage7Notice] = useState<string | null>(null);
  const [loaded, setLoaded] = useState(false);

  useEffect(() => {
    void loadDraft()
      .then((d) => {
        if (d) {
          setDraft({ ...d, page5: d.page5 ?? EMPTY_PAGE5, page6: d.page6 ?? EMPTY_PAGE6 });
          // Always start at page 1 when re-entering. Fields stay prefilled,
          // so the user can move forward/back freely through completed pages.
          if (d.page9?.photoDataUrl) {
            onBack();
            return;
          }
          setPage(1);
        }
      })
      .catch(() => undefined)
      .finally(() => setLoaded(true));
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    if (!loaded) return;
    void saveDraft(draft).catch(() => undefined);
  }, [draft, loaded]);

  const fallback = (
    <main className="gw-main">
      <p className="gw-empty" role="status">
        {t('common.loading')}
      </p>
    </main>
  );

  if (!loaded) {
    return fallback;
  }

  if (page === 1) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage1
          initialValue={draft.page1}
          onBack={onBack}
          onChange={(form: Page1Form) => {
            setDraft((prev) => ({ ...prev, page1: form }));
          }}
          onNext={(form: Page1Form) => {
            setDraft((prev) => ({ ...prev, page1: form }));
            setPage(2);
          }}
        />
      </Suspense>
    );
  }

  if (page === 2) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage2
          initialValue={draft.page2}
          country={draft.page1.country}
          onBack={() => setPage(1)}
          onChange={(form: Page2Form) => {
            setDraft((prev) => ({ ...prev, page2: form }));
          }}
          onNext={(form: Page2Form) => {
            setDraft((prev) => ({ ...prev, page2: form }));
            setPage(3);
          }}
        />
      </Suspense>
    );
  }

  const referenceFaceUrl = draft.page2.documents.find((d) => d.isReferenceFace)?.previewUrl ?? null;

  if (page === 3) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage3
          referenceFaceDataUrl={referenceFaceUrl}
          onBack={() => setPage(2)}
          onNext={() => {
            setPage(4);
          }}
        />
      </Suspense>
    );
  }

  if (page === 4) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage4
          initialValue={draft.page4}
          countryIso2={draft.page1.country}
          onBack={() => setPage(3)}
          onChange={(form: Page4Form) => {
            setDraft((prev) => ({ ...prev, page4: form }));
          }}
          onNext={(form: Page4Form) => {
            setDraft((prev) => ({ ...prev, page4: form }));
            setPage(5);
          }}
        />
      </Suspense>
    );
  }

  if (page === 5) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage5
          initialValue={draft.page5}
          employed={isEmployed(draft.page1)}
          onBack={() => setPage(4)}
          onChange={(form: Page5Form) => {
            setDraft((prev) => ({ ...prev, page5: form }));
          }}
          onNext={(form: Page5Form) => {
            setDraft((prev) => ({ ...prev, page5: form }));
            setPage(6);
          }}
        />
      </Suspense>
    );
  }

  if (page === 6) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage6
          initialValue={draft.page6}
          onBack={() => setPage(5)}
          onChange={(form: Page6Form) => {
            setDraft((prev) => ({ ...prev, page6: form }));
          }}
          onNext={(form: Page6Form) => {
            setDraft((prev) => ({ ...prev, page6: form }));
            setPage(7);
          }}
        />
      </Suspense>
    );
  }

  if (page === 7) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage7
          initialValue={draft.page7}
          notice={page7Notice}
          onBack={() => setPage(6)}
          onNext={(form: Page7Form) => {
            setDraft((prev) => ({ ...prev, page7: form }));
            setPage7Notice(null);
            setPage(8);
          }}
        />
      </Suspense>
    );
  }

  if (page === 8) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage8
          initialValue={draft.page8}
          phrase={draft.page7.mnemonic}
          onBack={() => setPage(7)}
          onForgot={() => {
            setPage7Notice(t('form.page8.forgotMessage'));
            setPage(7);
          }}
          onNext={(form: Page8Form) => {
            setDraft((prev) => ({ ...prev, page8: form }));
            setPage(9);
          }}
        />
      </Suspense>
    );
  }

  return (
    <Suspense fallback={fallback}>
      <RegistrationPage9
        initialValue={draft.page9}
        onBack={() => setPage(8)}
        onComplete={(form: Page9Form) => {
          setDraft((prev) => ({ ...prev, page9: form }));
          onBack();
        }}
      />
    </Suspense>
  );
}