import { useEffect, useRef } from 'react';

/**
 * Обновляет данные страницы при возврате к вкладке/окну и из bfcache.
 * Начальная загрузка на монтировании выполняется существующими эффектами.
 */
export function useRefreshOnFocus(refresh: () => void | Promise<void>) {
  const refreshRef = useRef(refresh);
  refreshRef.current = refresh;

  useEffect(() => {
    let lastRun = 0;
    const trigger = () => {
      const now = Date.now();
      if (now - lastRun < 300) return;
      lastRun = now;
      void refreshRef.current();
    };
    const onVisibility = () => {
      if (document.visibilityState === 'visible') trigger();
    };
    const onPageShow = (event: PageTransitionEvent) => {
      if (event.persisted) trigger();
    };
    window.addEventListener('focus', trigger);
    document.addEventListener('visibilitychange', onVisibility);
    window.addEventListener('pageshow', onPageShow);
    return () => {
      window.removeEventListener('focus', trigger);
      document.removeEventListener('visibilitychange', onVisibility);
      window.removeEventListener('pageshow', onPageShow);
    };
  }, []);
}
