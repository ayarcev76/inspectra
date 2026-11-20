import api from './client';
import { User } from '@/types/user';

export async function getUsers() {
  const response = await api.get<User[]>('/users');
  return response.data;
}

export async function getUserById(id: string) {
  const response = await api.get<User>(`/users/${id}`);
  return response.data;
}

export async function createUser(data: Partial<User>) {
  const response = await api.post<User>('/users', data);
  return response.data;
}

export async function updateUser(id: string, data: Partial<User>) {
  const response = await api.put<User>(`/users/${id}`, data);
  return response.data;
}

export async function deleteUser(id: string) {
  await api.delete(`/users/${id}`);
}
