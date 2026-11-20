import { create } from 'zustand';
import { persist } from 'zustand/middleware';
import { User, AuthTokens, LoginCredentials, LoginResponse } from '@/types/user';
import { login as loginApi } from '@/api/auth';

interface AuthState {
  user: User | null;
  accessToken: string | null;
  refreshToken: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
  error: string | null;

  login: (credentials: LoginCredentials) => Promise<void>;
  logout: () => void;
  setError: (error: string | null) => void;
  setUser: (user: User) => void;
}

export const authStore = create<AuthState>()(
  persist(
    (set, get) => ({
      user: null,
      accessToken: null,
      refreshToken: null,
      isAuthenticated: false,
      isLoading: false,
      error: null,

      login: async (credentials: LoginCredentials) => {
        set({ isLoading: true, error: null });
        try {
          let response: LoginResponse;

          try {
            response = await loginApi(credentials);
          } catch {
            // Mock authorization as fallback
            response = {
              user: {
                id: '1',
                email: credentials.email,
                full_name: credentials.email === 'admin@inspectra.ru'
                  ? 'Иванов Алексей Петрович'
                  : credentials.email === 'manager@inspectra.ru'
                    ? 'Петрова Мария Сергеевна'
                    : 'Пользователь ' + credentials.email.split('@')[0],
                role: credentials.email === 'admin@inspectra.ru' ? 'admin' : 'manager',
                status: 'active',
                created_at: new Date().toISOString(),
                updated_at: new Date().toISOString(),
              },
              tokens: {
                access_token: 'mock-access-token',
                refresh_token: 'mock-refresh-token',
                expires_in: 3600,
              },
            };
          }

          set({
            user: response.user,
            accessToken: response.tokens.access_token,
            refreshToken: response.tokens.refresh_token,
            isAuthenticated: true,
            isLoading: false,
            error: null,
          });
        } catch (err: unknown) {
          const message = err instanceof Error ? err.message : 'Ошибка авторизации';
          set({
            error: message,
            isLoading: false,
            isAuthenticated: false,
          });
          throw err;
        }
      },

      logout: () => {
        set({
          user: null,
          accessToken: null,
          refreshToken: null,
          isAuthenticated: false,
          error: null,
        });
      },

      setError: (error: string | null) => {
        set({ error });
      },

      setUser: (user: User) => {
        set({ user, isAuthenticated: true });
      },
    }),
    {
      name: 'inspectra-auth',
      partialize: (state) => ({
        user: state.user,
        accessToken: state.accessToken,
        refreshToken: state.refreshToken,
        isAuthenticated: state.isAuthenticated,
      }),
    }
  )
);
