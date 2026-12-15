import { create } from 'zustand';
import { User, LoginCredentials } from '@/types/user';
import { login as loginApi, logout as logoutApi } from '@/api/auth';
import { queryClient } from '@/lib/queryClient';

const STORAGE_KEY = 'inspectra-auth';

/** Decode JWT payload without verification (best-effort, no crypto). */
function decodeJwtPayload(token: string): { exp?: number } | null {
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    // Base64url decode the middle part
    let b64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    while (b64.length % 4) b64 += '=';
    const payload = JSON.parse(atob(b64));
    return { exp: payload.exp };
  } catch {
    return null;
  }
}

interface AuthState {
  user: User | null;
  accessToken: string | null;
  refreshToken: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
  error: string | null;

  login: (credentials: LoginCredentials) => Promise<void>;
  logout: () => Promise<void>;
  setError: (error: string | null) => void;
  setUser: (user: User) => void;
  setTokens: (tokens: { access_token: string; refresh_token: string }) => void;
}

const INITIAL_STATE = {
  user: null as User | null,
  accessToken: null as string | null,
  refreshToken: null as string | null,
  isAuthenticated: false,
  isLoading: false,
  error: null as string | null,
};

function loadFromStorage() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return INITIAL_STATE;
    const parsed = JSON.parse(raw);
    if (parsed.isAuthenticated && parsed.accessToken && parsed.user) {
      // Проверяем TTL access-токена. Если он истёк, но refresh-токен есть,
      // сессию не сбрасываем: первый же 401 обновит пару токенов через interceptor.
      const payload = decodeJwtPayload(parsed.accessToken);
      const accessExpired = !!(payload?.exp && payload.exp < Date.now() / 1000);
      if (accessExpired && !parsed.refreshToken) {
        localStorage.removeItem(STORAGE_KEY);
        return INITIAL_STATE;
      }
      return {
        user: parsed.user,
        accessToken: parsed.accessToken,
        refreshToken: parsed.refreshToken,
        isAuthenticated: parsed.isAuthenticated,
        isLoading: false,
        error: null,
      };
    }
  } catch {
    localStorage.removeItem(STORAGE_KEY);
  }
  return INITIAL_STATE;
}

function saveToStorage(state: Partial<AuthState>) {
  try {
    localStorage.setItem(
      STORAGE_KEY,
      JSON.stringify({
        user: state.user,
        accessToken: state.accessToken,
        refreshToken: state.refreshToken,
        isAuthenticated: state.isAuthenticated,
      })
    );
  } catch {
    // ignore
  }
}

export const authStore = create<AuthState>()((set, get) => {
  // Синхронное восстановление из localStorage
  const stored = loadFromStorage();
  set(stored);

  return {
    ...stored,

    setTokens: (tokens: { access_token: string; refresh_token: string }) => {
      set((state) => {
        const next = {
          ...state,
          accessToken: tokens.access_token,
          refreshToken: tokens.refresh_token,
        };
        saveToStorage(next);
        return next;
      });
    },

    login: async (credentials: LoginCredentials) => {
      set({ isLoading: true, error: null });
      try {
        const response = await loginApi(credentials);
        // Сбрасываем кэш данных предыдущего пользователя, чтобы не показывать
        // чужие/устаревшие данные (ключи запросов не привязаны к пользователю).
        queryClient.clear();
        const nextState = {
          user: { ...response.user, user_roles: response.user.user_roles ?? [] },
          accessToken: response.access_token,
          refreshToken: response.refresh_token,
          isAuthenticated: true,
          isLoading: false,
          error: null,
        };
        set(nextState);
        saveToStorage(nextState);
      } catch (err: unknown) {
        const message = err instanceof Error ? err.message : 'Ошибка авторизации';
        set({ error: message, isLoading: false, isAuthenticated: false });
        throw err;
      }
    },

    logout: async () => {
      const refreshToken = get().refreshToken;
      if (refreshToken) {
        try {
          await logoutApi(refreshToken);
        } catch {
          // ignore
        }
      }
      localStorage.removeItem(STORAGE_KEY);
      queryClient.clear();
      set(INITIAL_STATE);
    },

    setError: (error: string | null) => {
      set({ error });
    },

    setUser: (user: User) => {
      set((state) => {
        const next = { ...state, user, isAuthenticated: true };
        saveToStorage(next);
        return next;
      });
    },
  };
});
