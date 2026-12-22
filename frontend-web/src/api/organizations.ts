import api from './client';
import type { Organization, OrganizationCreate, OrganizationUpdate, OrganizationTreeItem } from '@/types/organization';

// ── Organization endpoints ──────────────────────────────────────────

export async function getOrganizations(active_only = true) {
  const response = await api.get<Organization[]>('/organizations/', {
    params: { active_only },
  });
  return response.data;
}

export async function getOrganizationById(id: string) {
  const response = await api.get<Organization>(`/organizations/${id}`);
  return response.data;
}

export async function getOrganizationsTree() {
  const response = await api.get<OrganizationTreeItem[]>('/organizations/tree');
  return response.data;
}

export async function createOrganization(data: OrganizationCreate) {
  const response = await api.post<Organization>('/organizations/', data);
  return response.data;
}

export async function updateOrganization(id: string, data: OrganizationUpdate) {
  const response = await api.put<Organization>(`/organizations/${id}`, data);
  return response.data;
}

export async function deleteOrganization(id: string) {
  await api.delete(`/organizations/${id}`);
}

// ── Enterprise endpoints ────────────────────────────────────────────

export interface EnterpriseItem {
  id: string;
  name: string;
  address: string | null;
  is_active: boolean;
  organization_id: string | null;
}

export interface DepartmentItem {
  id: string;
  name: string;
  enterprise_id: string;
  parent_id: string | null;
  order_index: number;
  is_active: boolean;
}

export async function getEnterprisesList() {
  const response = await api.get<EnterpriseItem[]>('/enterprises/');
  return response.data;
}

export async function getEnterprises(organizationId: string) {
  const response = await api.get<EnterpriseItem[]>(`/organizations/${organizationId}/enterprises`);
  return response.data;
}

export async function createEnterprise(organizationId: string, data: { name: string; address?: string | null }) {
  const response = await api.post<EnterpriseItem>(`/organizations/${organizationId}/enterprises`, data);
  return response.data;
}

export async function updateEnterprise(id: string, data: { name?: string; address?: string | null; is_active?: boolean }) {
  const response = await api.put<EnterpriseItem>(`/organizations/enterprises/${id}`, data);
  return response.data;
}

export async function deleteEnterprise(id: string) {
  await api.delete(`/organizations/enterprises/${id}`);
}

// ── Department endpoints ────────────────────────────────────────────

export async function getDepartments(enterpriseId: string) {
  const response = await api.get<DepartmentItem[]>(`/organizations/enterprises/${enterpriseId}/departments`);
  return response.data;
}

export async function createDepartment(enterpriseId: string, data: { name: string; parent_id?: string | null; order_index?: number }) {
  const response = await api.post<DepartmentItem>(`/organizations/enterprises/${enterpriseId}/departments`, data);
  return response.data;
}

export async function updateDepartment(id: string, data: { name?: string; order_index?: number; is_active?: boolean }) {
  const response = await api.put<DepartmentItem>(`/organizations/departments/${id}`, data);
  return response.data;
}

export async function deleteDepartment(id: string) {
  await api.delete(`/organizations/departments/${id}`);
}
