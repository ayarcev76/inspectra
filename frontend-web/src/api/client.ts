import axios, { AxiosRequestConfig, InternalAxiosRequestConfig } from 'axios';
import { authStore } from '@/stores/authStore';
import { refreshToken } from '@/api/auth';

/**
 * Флаг: не рефрешим токен, если сам запрос — это уже /auth/refresh.
 * Также защищает от нескольких concurrent refresh-запросов.
 */
let isRefreshing = false;
/** Очередь ожидающих запросов, пока идёт refresh */
let failedQueue: Array<{
  resolve: (value?: unknown) => void;
  reject: (reason?: unknown) => void;
}> = [];

/**
 * Обрабатывает очередь запросов, которые упали из-за просроченного токена.
 * Либо резолвит их с обновлённым ответом, либо режектит.
 */
function processQueue(error: Error | null, token: string | null = null): void {
  failedQueue.forEach((prom) => {
    if (error) {
      prom.reject(error);
    } else {
      prom.resolve(token);
    }
  });
  failedQueue = [];
}

type ApiErrorBody = {
  error?: string | { code?: string; message?: string; details?: unknown };
  detail?: string | Array<unknown>;
  message?: string;
};

/**
 * Приводит сообщение об ошибке к единому виду.
 * Бэкенд отдаёт {"error": {"code", "message", "status", "details"}},
 * но старые ответы и сторонние ошибки могут содержать detail/message.
 */
export function normalizeApiError(error: unknown): unknown {
  if (typeof error !== 'object' || error === null) return error;
  const data = (error as { response?: { data?: ApiErrorBody } }).response?.data;
  if (!data) return error;

  const apiError = data.error;
  const message =
    (typeof apiError === 'object' && typeof apiError?.message === 'string' && apiError.message) ||
    (typeof data.detail === 'string' && data.detail) ||
    (typeof apiError === 'string' && apiError) ||
    (typeof data.message === 'string' && data.message);

  if (message && error instanceof Error) {
    error.message = message;
  }
  return error;
}


/** Текст ошибки для показа пользователю (учитывает единый формат бэкенда). */
export function getApiErrorMessage(error: unknown, fallback = 'Произошла ошибка'): string {
  const normalized = normalizeApiError(error);
  if (normalized instanceof Error && normalized.message) {
    return normalized.message;
  }
  return fallback;
}

/** Обновляет access token через refresh token. */
async function refreshAccessToken(): Promise<string | null> {
  const currentRefreshToken = authStore.getState().refreshToken;
  if (!currentRefreshToken) {
    return null;
  }

  try {
    const response = await refreshToken(currentRefreshToken);
    authStore.getState().setTokens({
      access_token: response.access_token,
      refresh_token: response.refresh_token,
    });
    return response.access_token;
  } catch {
    // Refresh провалился — выбрасываем на логин
    authStore.getState().logout();
    window.location.href = '/login';
    return null;
  }
}

const api = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api/v1',
  timeout: 15000,
  headers: {
    'Content-Type': 'application/json',
  },
});

api.interceptors.request.use(async (config: InternalAxiosRequestConfig) => {
  const token = authStore.getState().accessToken;
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

api.interceptors.response.use(
  (response) => response,
  async (error) => {
    const originalRequest: AxiosRequestConfig & { _retry?: boolean } = error.config;

    // Если 401 и это не уже повторный запрос — пробуем refresh
    if (error.response?.status === 401 && !originalRequest._retry) {
      // Не рефрешим, если запрос к самому auth/refresh
      if (originalRequest.url?.includes('/auth/refresh')) {
        authStore.getState().logout();
        window.location.href = '/login';
        return Promise.reject(normalizeApiError(error));
      }

      if (isRefreshing) {
        // Кто-то уже рефрешит — добавляем в очередь
        return new Promise((resolve, reject) => {
          failedQueue.push({ resolve, reject });
        })
          .then((token) => {
            if (originalRequest.headers) {
              originalRequest.headers.Authorization = `Bearer ${token}`;
            }
            return api(originalRequest);
          })
          .catch((err) => Promise.reject(err));
      }

      originalRequest._retry = true;
      isRefreshing = true;

      try {
        const newToken = await refreshAccessToken();
        processQueue(null, newToken);

        if (newToken) {
          if (originalRequest.headers) {
            originalRequest.headers.Authorization = `Bearer ${newToken}`;
          }
          return api(originalRequest);
        }
      } catch (refreshError) {
        // refresh провалился — processQueue уже вызвали с ошибкой через logout
        processQueue(refreshError as Error, null);
        return Promise.reject(normalizeApiError(error));
      } finally {
        isRefreshing = false;
      }
    }

    return Promise.reject(normalizeApiError(error));
  }
);

export default api;
