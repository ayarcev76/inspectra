import api from './client';
import { Inspection, InspectionCreate } from '@/types/inspection';

export async function getInspections(params?: { status?: string; search?: string; page?: number; limit?: number }) {
  const response = await api.get<any>('/inspections/', { params });
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

export async function getInspectionById(id: string) {
  const response = await api.get<Inspection>(`/inspections/${id}`);
  return response.data;
}

export async function createInspection(data: InspectionCreate) {
  const response = await api.post<Inspection>('/inspections', data);
  return response.data;
}

export async function updateInspection(id: string, data: Partial<InspectionCreate>) {
  const response = await api.put<Inspection>(`/inspections/${id}`, data);
  return response.data;
}

export async function deleteInspection(id: string) {
  await api.delete(`/inspections/${id}`);
}
