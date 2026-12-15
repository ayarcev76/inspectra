import { beforeEach, describe, expect, it, vi } from 'vitest';

const loginMock = vi.fn();
const logoutMock = vi.fn();

vi.mock('@/api/auth', () => ({
  login: (...args: unknown[]) => loginMock(...args),
  logout: (...args: unknown[]) => logoutMock(...args),
  refreshToken: vi.fn(),
}));

const STORAGE_KEY = 'inspectra-auth';

function base64Url(value: string): string {
  return btoa(value).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function tokenWithExp(exp: number): string {
  return `${base64Url('{"alg":"HS256"}')}.${base64Url(JSON.stringify({ exp }))}.sig`;
}

const user = {
  id: 'u-1',
  email: 'admin@test.com',
  full_name: 'Администратор',
  is_active: true,
  created_at: '2026-01-01',
  updated_at: '2026-01-01',
  roles: ['admin'],
  user_roles: [],
};

describe('authStore', () => {
  beforeEach(() => {
    vi.resetModules();
    localStorage.clear();
    loginMock.mockReset();
    logoutMock.mockReset();
  });

  it('сохраняет сессию при входе и очищает её при выходе', async () => {
    loginMock.mockResolvedValue({
      access_token: tokenWithExp(Math.floor(Date.now() / 1000) + 3600),
      refresh_token: 'refresh-1',
      user,
    });
    logoutMock.mockResolvedValue(undefined);

    const { authStore } = await import('@/stores/authStore');
    await authStore.getState().login({ email: user.email, password: 'secret' });

    const state = authStore.getState();
    expect(state.isAuthenticated).toBe(true);
    expect(state.user?.email).toBe(user.email);
    expect(JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}').refreshToken).toBe('refresh-1');

    await state.logout();
    expect(authStore.getState().isAuthenticated).toBe(false);
    expect(localStorage.getItem(STORAGE_KEY)).toBeNull();
    expect(logoutMock).toHaveBeenCalledWith('refresh-1');
  });

  it('не сбрасывает сессию с истёкшим access, если есть refresh', async () => {
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        user,
        accessToken: tokenWithExp(1),
        refreshToken: 'refresh-valid',
        isAuthenticated: true,
      })
    );

    const { authStore } = await import('@/stores/authStore');
    const state = authStore.getState();
    expect(state.isAuthenticated).toBe(true);
    expect(state.refreshToken).toBe('refresh-valid');
  });

  it('сбрасывает сессию, если access истёк и refresh отсутствует', async () => {
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        user,
        accessToken: tokenWithExp(1),
        refreshToken: null,
        isAuthenticated: true,
      })
    );

    const { authStore } = await import('@/stores/authStore');
    const state = authStore.getState();
    expect(state.isAuthenticated).toBe(false);
    expect(localStorage.getItem(STORAGE_KEY)).toBeNull();
  });
});
