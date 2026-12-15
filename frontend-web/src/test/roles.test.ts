import { describe, expect, it } from 'vitest';
import { getVisibleNavItems } from '@/components/AppLayout';

describe('видимость административных разделов по ролям', () => {
  it('admin видит пользователей и настройки', () => {
    const labels = getVisibleNavItems(['admin']).map((item) => item.label);
    expect(labels).toContain('Пользователи');
    expect(labels).toContain('Настройки');
  });

  it('inspector/coordinator не видят административные разделы', () => {
    for (const role of ['inspector', 'coordinator', 'scheduler']) {
      const labels = getVisibleNavItems([role]).map((item) => item.label);
      expect(labels).not.toContain('Пользователи');
      expect(labels).not.toContain('Настройки');
      expect(labels).toContain('Инспекции');
    }
  });
});
