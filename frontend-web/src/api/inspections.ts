import api from './client';
import { Inspection, InspectionCreate, ChecklistQuestions, AnswerSaveResponse, AnswerSaveRequest } from '@/types/inspection';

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
  const response = await api.post<Inspection>('/inspections/', data);
  return response.data;
}

export async function updateInspection(id: string, data: Partial<InspectionCreate>) {
  const response = await api.patch<Inspection>(`/inspections/${id}`, data);
  return response.data;
}

export async function deleteInspection(id: string) {
  await api.delete(`/inspections/${id}`);
}

export async function deleteAllInspections(): Promise<{ deleted: number }> {
  const response = await api.delete<{ deleted: number }>('/inspections/all');
  return response.data;
}

// === Checklist Filler API ===

export async function getChecklistQuestions(inspectionId: string, checklistId: string) {
  const response = await api.get<ChecklistQuestions>(
    `/inspections/${inspectionId}/checklists/${checklistId}/questions`
  );
  return response.data;
}

export async function saveChecklistAnswers(
  checklistId: string,
  answers: AnswerSaveRequest['answers']
) {
  const payload: AnswerSaveRequest = {
    inspection_checklist_id: checklistId,
    answers,
  };
  const response = await api.post<AnswerSaveResponse>(
    `/inspections/checklists/${checklistId}/answers`,
    payload
  );
  return response.data;
}

export async function completeInspection(id: string) {
  const response = await api.post<Inspection>(`/inspections/${id}/complete`);
  return response.data;
}

export async function startInspection(id: string) {
  const response = await api.post<Inspection>(`/inspections/${id}/start`);
  return response.data;
}
