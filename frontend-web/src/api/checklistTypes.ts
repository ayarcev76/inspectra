import api from './client';
import type { ChecklistTypeEntity } from '@/types/checklist';

export async function getChecklistTypes(params?: { skip?: number; limit?: number; is_active?: boolean }) {
  const response = await api.get<any>('/checklist-types/', { params });
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

export async function getChecklistTypeById(id: string) {
  const response = await api.get<ChecklistTypeEntity>(`/checklist-types/${id}`);
  return response.data;
}

export async function createChecklistType(data: { code: string; name: string; description?: string; is_active?: boolean; order_index?: number }) {
  const response = await api.post<ChecklistTypeEntity>('/checklist-types', data);
  return response.data;
}

export async function updateChecklistType(id: string, data: Partial<{ code: string; name: string; description: string; is_active: boolean; order_index: number }>) {
  const response = await api.put<ChecklistTypeEntity>(`/checklist-types/${id}`, data);
  return response.data;
}

export async function deleteChecklistType(id: string) {
  await api.delete(`/checklist-types/${id}`);
}
