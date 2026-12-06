import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { settingsApi, type SystemSetting } from '@/api/settings';

const settingsKeys = {
  all: ['settings'] as const,
  lists: () => [...settingsKeys.all, 'list'] as const,
  detail: (key: string) => [...settingsKeys.all, 'detail', key] as const,
};

/** Получить все настройки */
export function useSettings() {
  return useQuery({
    queryKey: settingsKeys.lists(),
    queryFn: () => settingsApi.getAll().then((r) => r.data),
  });
}

/** Получить одну настройку по ключу */
export function useSetting(key: string) {
  return useQuery({
    queryKey: settingsKeys.detail(key),
    queryFn: () => settingsApi.get(key).then((r) => r.data),
    enabled: !!key,
  });
}

/** Обновить одну настройку */
export function useUpdateSetting() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ key, value }: { key: string; value: boolean | number | string }) =>
      settingsApi.update(key, value),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: settingsKeys.all });
    },
  });
}

/** Обновить несколько настроек */
export function useUpdateSettingsBulk() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (updates: Array<{ key: string; value: boolean | number | string }>) =>
      settingsApi.updateBulk(updates),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: settingsKeys.all });
    },
  });
}
