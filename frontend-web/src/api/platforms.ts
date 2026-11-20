import api from './client';
import type { Enterprise, SubDepartment } from '@/types/platform';

// Enterprise endpoints
export async function getEnterprises(active_only = true) {
  const response = await api.get<Enterprise[]>('/platforms/enterprises/', {
    params: { active_only },
  });
  return response.data;
}

export async function getEnterpriseById(id: string) {
  const response = await api.get<Enterprise>(`/platforms/enterprises/${id}`);
  return response.data;
}

export async function createEnterprise(data: { name: string; address?: string }) {
  const response = await api.post<Enterprise>('/platforms/enterprises/', data);
  return response.data;
}

export async function updateEnterprise(id: string, data: { name?: string; address?: string }) {
  const response = await api.put<Enterprise>(`/platforms/enterprises/${id}`, data);
  return response.data;
}

// SubDepartment endpoints
export async function getDepartments(params?: { enterprise_id?: string; active_only?: boolean }) {
  const response = await api.get<SubDepartment[]>('/platforms/departments/', { params });
  return response.data;
}

export async function getDepartmentsTree(enterprise_id: string) {
  const response = await api.get<SubDepartment[]>(`/platforms/departments/tree`, {
    params: { enterprise_id },
  });
  return response.data;
}

export async function createDepartment(data: {
  enterprise_id: string;
  parent_id?: string;
  name: string;
  order_index?: number;
}) {
  const response = await api.post<SubDepartment>('/platforms/departments/', data);
  return response.data;
}
