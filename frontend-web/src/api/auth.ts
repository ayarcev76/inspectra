import api from './client';
import { LoginCredentials, LoginResponse } from '@/types/user';

export async function login(credentials: LoginCredentials) {
  const response = await api.post<LoginResponse>('/auth/login', credentials);
  return response.data;
}

export async function refreshToken(refreshToken: string) {
  const response = await api.post<LoginResponse>('/auth/refresh', { refresh_token: refreshToken });
  return response.data;
}

export async function logout(refreshToken: string) {
  await api.post('/auth/logout', { refresh_token: refreshToken });
}
