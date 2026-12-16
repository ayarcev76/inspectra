import api from './client';
import type {
  ContractorOrganization,
  ContractorOrganizationCreate,
  ContractorOrganizationUpdate,
} from '@/types/contractor';

export async function getContractors(active_only = true) {
  const response = await api.get<ContractorOrganization[]>('/contractors/', {
    params: { active_only },
  });
  return response.data;
}

export async function createContractor(data: ContractorOrganizationCreate) {
  const response = await api.post<ContractorOrganization>('/contractors/', data);
  return response.data;
}

export async function updateContractor(id: string, data: ContractorOrganizationUpdate) {
  const response = await api.put<ContractorOrganization>(`/contractors/${id}`, data);
  return response.data;
}

export async function deleteContractor(id: string) {
  await api.delete(`/contractors/${id}`);
}
