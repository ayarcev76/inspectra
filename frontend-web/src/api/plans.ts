import api from './client';

export type ChecklistType =
  | 'repair'
  | 'hot_work'
  | 'work_at_height'
  | 'gas_dangerous'
  | 'earth_work'
  | 'lifting'
  | 'electrical'
  | 'workspace';

export type InspectionStatus =
  | 'draft'
  | 'in_progress'
  | 'completed'
  | 'submitted'
  | 'archived';

export interface MonthlyPlanItem {
  id: string;
  plan_id: string;
  checklist_type: ChecklistType;
  planned_count: number;
}

export interface MonthlyPlan {
  id: string;
  year: number;
  month: number;
  status: InspectionStatus;
  created_at: string;
  items: MonthlyPlanItem[];
}

export interface MonthlyPlanCreate {
  year: number;
  month: number;
  items: Array<{
    checklist_type: ChecklistType;
    planned_count: number;
  }>;
}

// --- API ---

export async function getPlans(year?: number, month?: number) {
  const response = await api.get<MonthlyPlan[]>('/inspections/plans/', {
    params: { year, month },
  });
  return response.data;
}

export async function getPlanById(id: string) {
  const response = await api.get<MonthlyPlan>(`/inspections/plans/${id}`);
  return response.data;
}

export async function createPlan(data: MonthlyPlanCreate) {
  const response = await api.post<MonthlyPlan>('/inspections/plans/', data);
  return response.data;
}

export async function deletePlan(id: string) {
  await api.delete(`/inspections/plans/${id}`);
}

// =================== ASSIGNMENTS ===================

export interface InspectionAssignment {
  id: string;
  inspection_id: string | null;
  inspector_id: string;
  enterprise_id: string;
  department_id: string | null;
  checklist_type: ChecklistType;
  planned_count: number;
  completed_count: number;
  status: InspectionStatus;
  month: number;
  year: number;
  created_at: string;
}

export interface AssignmentCreate {
  inspector_id: string;
  enterprise_id: string;
  department_id?: string;
  checklist_type: ChecklistType;
  planned_count: number;
  month: number;
  year: number;
}

export interface AssignmentUpdate {
  planned_count?: number;
  completed_count?: number;
  status?: InspectionStatus;
}

// --- API ---

export async function getAssignments(
  params?: { month?: number; year?: number; inspector_id?: string; skip?: number; limit?: number }
) {
  const response = await api.get<any>('/inspections/assignments/', { params });
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

export async function createAssignment(data: AssignmentCreate) {
  const response = await api.post<InspectionAssignment>('/inspections/assignments/', data);
  return response.data;
}

export async function updateAssignment(id: string, data: AssignmentUpdate) {
  const response = await api.patch<InspectionAssignment>(`/inspections/assignments/${id}`, data);
  return response.data;
}

export async function deleteAssignment(id: string) {
  await api.delete(`/inspections/assignments/${id}`);
}

// --- Users ---

export async function getUsers() {
  const response = await api.get<any>('/users/');
  const data = response.data;
  if (!data) return [];
  return Array.isArray(data) ? data : (data.items || []);
}

// --- Enterprises ---

export async function getEnterprises() {
  const response = await api.get<any[]>('/inspections/enterprises/');
  return response.data;
}

export async function getDepartments(enterprise_id?: string) {
  const response = await api.get<any[]>('/inspections/departments/', { params: { enterprise_id } });
  return response.data;
}
