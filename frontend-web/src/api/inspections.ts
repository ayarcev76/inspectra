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

export type InspectionReportFormat = 'pdf' | 'docx';

export async function downloadInspectionReport(
  id: string,
  format: InspectionReportFormat
): Promise<{ blob: Blob; filename: string | null }> {
  const response = await api.get(`/inspections/${id}/report`, {
    params: { format },
    responseType: 'blob',
    timeout: 120000,
  });
  const disposition = response.headers?.['content-disposition'] as string | undefined;
  let filename: string | null = null;
  if (disposition) {
    const utf8Match = /filename\*=UTF-8''([^;]+)/i.exec(disposition);
    const plainMatch = /filename="?([^";]+)"?/i.exec(disposition);
    if (utf8Match) {
      try {
        filename = decodeURIComponent(utf8Match[1]);
      } catch {
        filename = utf8Match[1];
      }
    } else if (plainMatch) {
      filename = plainMatch[1];
    }
  }
  return { blob: response.data as Blob, filename };
}

export async function startInspection(id: string) {
  const response = await api.post<Inspection>(`/inspections/${id}/start`);
  return response.data;
}
