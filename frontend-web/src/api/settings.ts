import api from './client';

export interface SystemSetting {
  id: string;
  key: string;
  value: boolean | number | string | object;
  setting_type: 'boolean' | 'integer' | 'string' | 'json';
  created_at: string | null;
  updated_at: string | null;
}

export const settingsApi = {
  /** Получить все настройки */
  getAll: () => api.get<SystemSetting[]>('/settings/all'),

  /** Получить одну настройку */
  get: (key: string) => api.get<SystemSetting>(`/settings/${key}`),

  /** Обновить одну настройку */
  update: (key: string, value: boolean | number | string) =>
    api.put<SystemSetting>(`/settings/${key}`, { value }),

  /** Обновить несколько настроек */
  updateBulk: (updates: Array<{ key: string; value: boolean | number | string }>) =>
    api.patch<SystemSetting[]>('/settings/bulk', updates),
};
