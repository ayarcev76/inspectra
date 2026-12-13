import api from './client';
import { User } from '@/types/user';

export interface PaginatedUsersResponse {
  total: number;
  skip: number;
  limit: number;
  items: User[];
}

export async function getUsers(params?: { skip?: number; limit?: number }) {
  const response = await api.get<PaginatedUsersResponse>('/users/', { params });
  return response.data;
}

export async function getUserById(id: string) {
  const response = await api.get<User>(`/users/${id}`);
  return response.data;
}

export async function getMyProfile() {
  const response = await api.get<User>('/users/me');
  return response.data;
}

export async function updateMyProfile(data: { full_name?: string; email?: string; phone?: string; manager_email?: string }) {
  const response = await api.put<User>('/users/me', data);
  return response.data;
}

export async function changePassword(data: { current_password: string; new_password: string }) {
  const response = await api.post('/users/me/change-password', data);
  return response.data;
}

export interface UserRoleScope {
  role: string;
  scope_level: string;
  enterprise_id: string | null;
  organization_id: string | null;
  department_id: string | null;
}

export async function createUser(data: { full_name: string; email: string; password: string; roles?: UserRoleScope[] }) {
  const response = await api.post<User>('/users/', data);
  return response.data;
}

export async function updateUser(id: string, data: { full_name?: string; email?: string; roles?: UserRoleScope[] }) {
  const response = await api.put<User>(`/users/${id}`, data);
  return response.data;
}

export async function deleteUser(id: string) {
  await api.delete(`/users/${id}`);
}
