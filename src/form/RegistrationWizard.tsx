import { lazy, Suspense, useEffect, useState } from 'react';
import { useI18n } from '../i18n/I18nProvider';
import type { Page1Form, Page2Form } from './validation';
import { EMPTY_PAGE2, EMPTY_PAGE4 } from './validation';
import { EMPTY_PAGE1 } from './validation';
import { saveDraft, type RegistrationDraft } from './draft';

const RegistrationPage1 = lazy(() => import('./RegistrationPage1'));
const RegistrationPage2 = lazy(() => import('./RegistrationPage2'));
const RegistrationPage4 = lazy(() => import('./RegistrationPage4'));

interface Props {
  onBack: () => void;
}

export default function RegistrationWizard({ onBack }: Props) {
  const { t } = useI18n();
  const [page, setPage] = useState<1 | 2 | 4>(1);
  const [draft, setDraft] = useState<RegistrationDraft>({
    page1: EMPTY_PAGE1,
    page2: EMPTY_PAGE2,
    page4: EMPTY_PAGE4,
  });

  useEffect(() => {
    void saveDraft(draft).catch(() => undefined);
  }, [draft]);

  const fallback = (
    <main className="gw-main">
      <p className="gw-empty" role="status">
        {t('common.loading')}
      </p>
    </main>
  );

  if (page === 1) {
    return (
      <Suspense fallback={fallback}>
        <RegistrationPage1
          initialValue={draft.page1}
          onBack={onBack}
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
          onNext={(form: Page2Form) => {
            setDraft((prev) => ({ ...prev, page2: form }));
            setPage(4);
          }}
        />
      </Suspense>
    );
  }

  return (
    <Suspense fallback={fallback}>
      <RegistrationPage4
        initialValue={draft.page4}
        countryIso2={draft.page1.country}
        onBack={() => setPage(2)}
      />
    </Suspense>
  );
}