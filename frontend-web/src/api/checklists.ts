import api from './client';
import { Checklist, ChecklistCreate } from '@/types/checklist';

export async function getChecklists(params?: { skip?: number; limit?: number; is_active?: boolean }) {
  const response = await api.get<any>('/checklists/', { params });
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

export async function getChecklistById(id: string) {
  const response = await api.get<Checklist>(`/checklists/${id}`);
  return response.data;
}

export async function createChecklist(data: ChecklistCreate) {
  const response = await api.post<Checklist>('/checklists', data);
  return response.data;
}

export async function updateChecklist(id: string, data: Partial<ChecklistCreate>) {
  const response = await api.put<Checklist>(`/checklists/${id}`, data);
  return response.data;
}

export async function deleteChecklist(id: string) {
  await api.delete(`/checklists/${id}`);
}
