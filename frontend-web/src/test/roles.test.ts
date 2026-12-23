import { describe, expect, it } from 'vitest';
import { getVisibleNavItems } from '@/components/AppLayout';

describe('видимость административных разделов по ролям', () => {
  it('admin видит пользователей и настройки', () => {
    const labels = getVisibleNavItems(['admin']).map((item) => item.label);
    expect(labels).toContain('Пользователи');
    expect(labels).toContain('Настройки');
  });

  it('inspector/manager/contractor не видят административные разделы', () => {
    for (const role of ['inspector', 'manager', 'contractor']) {
      const labels = getVisibleNavItems([role]).map((item) => item.label);
      expect(labels).not.toContain('Пользователи');
      expect(labels).not.toContain('Настройки');
      expect(labels).toContain('Инспекции');
    }
  });

  it('inspector и contractor не видят разделы «Организация» и «Чек-листы»', () => {
    for (const role of ['inspector', 'contractor']) {
      const labels = getVisibleNavItems([role]).map((item) => item.label);
      expect(labels).not.toContain('Организация');
      expect(labels).not.toContain('Чек-листы');
    }
  });

  it('admin и manager видят «Организация» и «Чек-листы»', () => {
    for (const role of ['admin', 'manager']) {
      const labels = getVisibleNavItems([role]).map((item) => item.label);
      expect(labels).toContain('Организация');
      expect(labels).toContain('Чек-листы');
    }
  });
});
