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

export async function updateChecklist(id: string, data: Partial<ChecklistCreate> & { type_code?: string; is_active?: boolean; sections?: any[]; dependencies?: any[] }) {
  const response = await api.put<Checklist>(`/checklists/${id}`, data);
  return response.data;
}

export async function activateChecklist(id: string) {
  const response = await api.post<Checklist>(`/checklists/${id}/activate`);
  return response.data;
}

export async function deleteChecklist(id: string) {
  await api.delete(`/checklists/${id}`);
}

// Safety rules
export async function getSafetyRules(params?: { skip?: number; limit?: number; is_active?: boolean }) {
  const response = await api.get<any>('/checklists/safety-rules/', { params });
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

export async function getSafetyRuleById(id: string) {
  const response = await api.get(`/checklists/safety-rules/${id}`);
  return response.data;
}

export async function createSafetyRule(data: { name: string; code: string; description?: string | null; is_active?: boolean; order_index?: number }) {
  const response = await api.post('/checklists/safety-rules', data);
  return response.data;
}

export async function updateSafetyRule(id: string, data: Partial<{ name: string; code: string; description: string | null; is_active: boolean; order_index: number }>) {
  const response = await api.put(`/checklists/safety-rules/${id}`, data);
  return response.data;
}

export async function deleteSafetyRule(id: string) {
  await api.delete(`/checklists/safety-rules/${id}`);
}
